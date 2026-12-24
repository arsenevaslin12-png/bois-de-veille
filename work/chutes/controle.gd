extends SceneTree
# Contrôle sur les vrais maillages déformés, indépendamment des cibles IK.
const Chute := preload("res://scripts/chute_bete.gd")
const N := 24
const ESPECES := ["cerf","sanglier","loup","renard","lievre","biche"]
var gr := RandomNumberGenerator.new()
var p: Partie
var csv: FileAccess
var erreurs := 0

func _initialize() -> void:
	call_deferred("_tester")

func _sol_de_la_vallee() -> void:
	# Reproduire le chargement des données du monde, y compris les emprises
	# de la garde de nuit, sans allouer le rendu ni la simulation entière.
	var m:=p.monde
	m.c=JSON.parse_string(m.lire("carte.json").get_string_from_utf8())
	m.H=m.lire("sol.bin").to_float32_array()
	m.couvert_sol=m.lire("litiere.bin")
	m.V=m.lire("voie.bin").to_float32_array()
	m.A=m.lire("arbres.bin").to_float32_array()
	m.gradient=m.lire("pente.bin").to_float32_array()
	preload("res://scripts/emprises.gd").installer(m)

func _tester() -> void:
	gr.seed = 22122026
	p = Partie.new()
	_sol_de_la_vallee()
	csv = FileAccess.open(OS.get_cmdline_user_args()[0]+"/chutes.csv",FileAccess.WRITE)
	csv.store_csv_line(["espece","n","x","z","cap_rad","pente_deg","impact_x","impact_y","impact_z","angle_flanc_deg","avant_g_m","avant_d_m","arriere_g_m","arriere_d_m","min_bois_m","flanc","pose_us"])
	var args := OS.get_cmdline_user_args()
	var lots := ESPECES if args.size()==1 else Array(args.slice(1))
	for e in lots:
		await _lot(e)
	csv.close()
	print("BILAN ",N*lots.size()," morts, ",erreurs," hors tolérances.")
	_liberer_banc()
	quit(1 if erreurs else 0)

func _liberer_banc() -> void:
	# Ces enfants sont créés au chargement, mais ajoutés à l'arbre seulement
	# dans une partie complète. Le banc minimal en reste propriétaire.
	p.secte._voix.free()
	p.eaux.insectes.free()
	p.quotidien.decor.free()
	p.fenetres.debris.free()
	p.monde.corps.free()
	p.ciel.soleil.free()
	p.ciel.lune.free()
	for n in p.get_property_list():
		if n.type == TYPE_OBJECT and (n.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			var obj = p.get(n.name)
			if is_instance_valid(obj) and obj is Node and obj.get_parent()==null: obj.free()
	p.free()

func _terrain(min_pente: float,max_pente: float) -> Vector3:
	for n in 5000:
		var x := gr.randf_range(-187.,187.)
		var z := gr.randf_range(-187.,187.)
		var h := p.monde.sol(x,z)
		var pente := p.monde.pente(x,z)
		if pente >= min_pente and pente < max_pente: return Vector3(x,h,z)
	assert(false,"Classe de pente introuvable")
	return Vector3.ZERO

func _lot(e: String) -> void:
	var betes: Array[Bete] = []
	var tirs := []
	var durees := []
	for i in N:
		var pente := [.0,.13,.32,.54][i%4] as float
		var point := _terrain(pente, [.10,.28,.50,.78][i%4])
		var b := Bete.new(p,"cerf" if e=="biche" else e,point)
		b.biche = e=="biche"
		root.add_child(b)
		var cap := gr.randf_range(-PI,PI)
		b.rotation.y = cap
		b.jouer(["idle","marche","fuite"][i%3])
		b.ap.advance(gr.randf_range(.1,.8))
		if i%3==2: b.activite(160.,160.)
		var tir := b.global_basis*Vector3(gr.randf_range(.3,1.)*(-1 if i%2 else 1),gr.randf_range(-.57,.25),gr.randf_range(-1.,1.)).normalized()*gr.randf_range(1.4,5.4)
		var cible := b.to_global(Vector3(0,b.S.h*gr.randf_range(.82,1.3),b.S.l*gr.randf_range(-.42,.42)))
		betes.append(b)
		tirs.append(tir)
		var t := Time.get_ticks_usec()
		b.tomber(tir,cible)
		durees.append(Time.get_ticks_usec()-t)
	await create_timer(1.17).timeout
	var appuis := _sommets(betes[0])
	var angle_max := .0
	var min_contact := INF
	var max_contact := -INF
	var bois := INF
	var pentes := []
	var flancs := [0,0]
	var nb := 0
	for i in N:
		var b := betes[i]
		var pose = b.chute
		assert(b.mort and pose.termine and not b.ap.is_playing() and b.corps.collision_layer == 0)
		var sk := b.sk
		var bassin := sk.global_transform * sk.get_bone_global_pose(pose.id_bassin) * sk.get_bone_global_rest(pose.id_bassin).affine_inverse()
		var centre := b.modele.global_transform * (pose.centre as Vector3)
		var dx: Vector3 = Vector3.RIGHT*b.S.l*.18
		var dz: Vector3 = Vector3.BACK*b.S.l*.18
		var n := Vector3(Chute.surface(p.monde,centre-dx)-Chute.surface(p.monde,centre+dx),dx.length()*2.,Chute.surface(p.monde,centre-dz)-Chute.surface(p.monde,centre+dz)).normalized()
		var angle := rad_to_deg(acos(clampf(absf(n.dot(bassin.basis.x.normalized())),0.,1.)))
		var contacts := _contacts(b,appuis)
		var sols := contacts.slice(0,4)
		var pente := rad_to_deg(atan(p.monde.pente(b.position.x,b.position.z)))
		pentes.append(pente)
		flancs[int(pose.cote>0.)] += 1
		var tir: Vector3 = tirs[i]
		var row := [e,i,b.position.x,b.position.z,b.rotation.y,pente,tir.x,tir.y,tir.z,angle,sols[0],sols[1],sols[2],sols[3],contacts[4] if e=="cerf" else "",pose.cote,durees[i]]
		csv.store_csv_line(PackedStringArray(row))
		angle_max = maxf(angle_max,angle)
		min_contact = minf(min_contact,sols.min())
		max_contact = maxf(max_contact,sols.max())
		bois = minf(bois,contacts[4])
		if angle > 15. or sols.max() > .04 or sols.min() < -.04 or contacts[4] < 0. or (e == "cerf" and not is_finite(contacts[4])):
			nb += 1
			print("hors limite ",e," ",i," pente ",snappedf(pente,.1)," flanc ",snappedf(angle,.1)," appuis ",contacts)
		b.free()
	erreurs += nb
	print("%s %d chutes, %d/%d flancs, pentes %.1f–%.1f°, écart bassin max %.1f°, appuis min/max %.1f/%.1f cm, bois min %s, calcul max %.2f ms, %d écarts." % [e,N,flancs[0],flancs[1],pentes.min(),pentes.max(),angle_max,min_contact*100,max_contact*100,"%.1f cm"%(bois*100) if e=="cerf" else "—",durees.max()/1000.,nb])

# Indexer une fois par espèce les sommets de l'extrémité des quatre membres,
# ainsi que tous ceux des bois. Conversion via la matrice inverse de liaison.
func _sommets(b: Bete) -> Array:
	var liste := []
	var sk := b.sk
	for mesh in Outils.mailles(b.modele):
		if not mesh.skin: continue
		var noms := []
		var init := []
		var ids := []
		for j in mesh.skin.get_bind_count():
			var nom := mesh.skin.get_bind_name(j)
			var i := sk.find_bone(nom) if nom != "" else mesh.skin.get_bind_bone(j)
			noms.append(sk.get_bone_name(i))
			ids.append(i)
			init.append(b.modele.global_transform.affine_inverse()*sk.global_transform*sk.get_bone_global_rest(i)*mesh.skin.get_bind_pose(j))
		for surf in mesh.mesh.get_surface_count():
			var a := mesh.mesh.surface_get_arrays(surf)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ind: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var count := ind.size()/v.size()
			for k in v.size():
				var point := Vector3.ZERO
				var dominant := -1
				var best := .0
				for h in count:
					var j := count*k+h
					if w[j] > best:
						dominant = ind[j]
						best = w[j]
					point += (init[ind[j]]*v[k])*w[j]
				var nom: String = noms[dominant]
				var groupe := -1
				if b.espece == "cerf" and not b.biche and nom.begins_with("head_") and point.y>1.61:
					groupe = 4
				elif point.y < float({"cerf":.077,"loup":.059,"sanglier":.075,"renard":.048,"lievre":.026}[b.espece]):
					if nom.begins_with("front") or nom.begins_with("rear"):
						groupe = (0 if nom.begins_with("front") else 2)+(1 if nom.ends_with(".R") else 0)
					elif nom.begins_with("pied") or nom.begins_with("jambe"):
						groupe = int(nom.right(1))^1
				if groupe == -1: continue
				var poids := []
				for h in count:
					var j := count*k+h
					if w[j] > .0:
						poids.append([ids[ind[j]],mesh.skin.get_bind_pose(ind[j])*v[k],w[j]])
				liste.append([groupe,poids])
	return liste

func _contacts(b: Bete,liste: Array) -> Array:
	var minimas := [INF,INF,INF,INF,INF]
	var etat := []
	for i in b.sk.get_bone_count(): etat.append(b.sk.global_transform*b.sk.get_bone_global_pose(i))
	for info in liste:
		var pt := Vector3.ZERO
		var masse := .0
		for influence in info[1]:
			pt += (etat[influence[0]]*influence[1])*influence[2]
			masse += influence[2]
		pt /= masse
		minimas[info[0]] = minf(minimas[info[0]],pt.y-Chute.surface(p.monde,pt))
	return minimas
