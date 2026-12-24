extends Node3D
## Six adultes sur les squelettes des trappeurs. Le serveur fournit le geste,
## le port de la gibecière et la lampe. Seule la mise en scène est locale.
const TAILLES := [
	Vector3(.955,1.055,.946),Vector3(1.158,1.022,1.16),Vector3(.914,.947,.934),
	Vector3(1.023,1.083,1.018),Vector3(.965,.985,1.033),Vector3(.935,1.009,.963)]
const TEINTES := ["3b4038","4a443c","44444a","333d44","34312f","5c574c"]
const VISAGES := [0,1,2,3,3,0]
const ALLURES := ["furtif","","boite","furtif","froid",""]
const BUSTES := [.036,.119,.086,.173,-.027,.049]
var humain: Humain
var lanterne: Node3D
var lumiere: OmniLight3D
var retard := 0.
var rang := 0
var manteau: MeshInstance3D
var ombre_sol: Decal
var tache := ""
var eclat := false
var fardeau := false
var hache: Node3D
var bol: Node3D
var sac: MeshInstance3D
var masque: MeshInstance3D
var corps: MeshInstance3D
var niveau := -1
var tissus: Array = []
var formes: Array[ArrayMesh] = []
var noms_formes := [[],[],[]]
static var _invisible: StandardMaterial3D
var repos_actif := 0.
var mouvement := 0.
static var patrons := {}
static var matieres: Array[Material] = []
static var gants_proches: Array = []

# Trois mailles par patron, à ancrer sur la tête, les épaules et le poignet.
# Le fichier contient les positions, normales, UV, couleurs et indices déjà
# calculés dans work/secte/patrons.py. Rien à trianguler en cours de marche.
static func _lire_patron(i: int, n: int) -> Array:
	var cle := i*3+n
	if patrons.has(cle): return patrons[cle]
	if matieres.is_empty():
		for fiche in [
			["laine",Color(1.84,1.91,1.97),.97,.45],
			["vieuxbois",Color(2.39,2.75,3.03),.76,.64],
			["laine",Color(1.74,1.59,1.47),.78,.53],
			["",Color.WHITE,.91,.0],["",Color.WHITE,.38,.0]]:
			var mat: StandardMaterial3D = Outils.pbr(fiche[0],1.,fiche[1],fiche[2],fiche[3]).duplicate()
			mat.vertex_color_use_as_albedo = true
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			if matieres.size()==4: mat.metallic = .62
			matieres.append(mat)
	var fichier := FileAccess.open("res://modeles/habit_%d_%d.bin"%[i,n],FileAccess.READ)
	var taille := fichier.get_32()
	var donnees := fichier.get_buffer(fichier.get_length()-4).decompress(taille,FileAccess.COMPRESSION_DEFLATE)
	var flux := StreamPeerBuffer.new()
	flux.data_array = donnees
	var modeles := [ArrayMesh.new(),ArrayMesh.new(),ArrayMesh.new()]
	for _k in flux.get_u32():
		var modele: ArrayMesh = modeles[flux.get_u32()]
		var mat := matieres[flux.get_u32()]
		var points := flux.get_u32()
		var indices := flux.get_u32()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = donnees.slice(flux.get_position(),flux.get_position()+points*12).to_vector3_array()
		flux.seek(flux.get_position()+points*12)
		a[Mesh.ARRAY_NORMAL] = donnees.slice(flux.get_position(),flux.get_position()+points*12).to_vector3_array()
		flux.seek(flux.get_position()+points*12)
		a[Mesh.ARRAY_TEX_UV] = donnees.slice(flux.get_position(),flux.get_position()+points*8).to_vector2_array()
		flux.seek(flux.get_position()+points*8)
		a[Mesh.ARRAY_COLOR] = donnees.slice(flux.get_position(),flux.get_position()+points*16).to_color_array()
		flux.seek(flux.get_position()+points*16)
		a[Mesh.ARRAY_INDEX] = donnees.slice(flux.get_position(),flux.get_position()+indices*4).to_int32_array()
		flux.seek(flux.get_position()+indices*4)
		modele.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		modele.surface_set_material(modele.get_surface_count()-1,mat)
	patrons[cle] = modeles
	return modeles

static func _arrondir_mains(tab: Array) -> Array:
	# Soudure des coutures UV du gant, subdivision des phalanges puis lissage.
	# Les nouveaux sommets gardent au plus quatre influences du rig d'origine.
	if not gants_proches.is_empty(): return gants_proches
	var v := PackedVector3Array()
	var poids: Array[Dictionary] = []
	var table := {}
	var index := PackedInt32Array()
	var triangles: PackedInt32Array = tab[Mesh.ARRAY_INDEX]
	for j in triangles:
		var p: Vector3 = tab[Mesh.ARRAY_VERTEX][j]
		if not table.has(p):
			table[p] = v.size()
			v.append(p)
			var lien := {}
			for k in 4:
				var poids_os: float = tab[Mesh.ARRAY_WEIGHTS][4*j+k]
				if poids_os>.0001: lien[tab[Mesh.ARRAY_BONES][4*j+k]] = poids_os
			poids.append(lien)
		index.append(table[p])
	var milieux := {}
	var faces := PackedInt32Array()
	var voisins: Array[Dictionary] = []
	for j in v.size(): voisins.append({})
	for j in range(0,index.size(),3):
		var bord := []
		for k in 3:
			var a := index[j+k]
			var b := index[j+(k+1)%3]
			var cle := Vector2i(mini(a,b),maxi(a,b))
			if not milieux.has(cle):
				milieux[cle] = v.size()
				v.append((v[a]+v[b])*.5)
				var lien := {}
				for os in poids[a]: lien[os] = poids[a][os]*.5
				for os in poids[b]: lien[os] = lien.get(os,0.)+poids[b][os]*.5
				poids.append(lien)
				voisins.append({})
			bord.append(milieux[cle])
		for k in 3: faces.append_array([index[j+k],bord[k],bord[(k+2)%3]])
		faces.append_array(bord)
	for j in range(0,faces.size(),3):
		for k in 3:
			var a := faces[j+k]
			var b := faces[j+(k+1)%3]
			voisins[a][b] = true
			voisins[b][a] = true
	var lisse := v.duplicate()
	var normale := PackedVector3Array()
	normale.resize(v.size())
	var uv := PackedVector2Array()
	var os_gant := PackedInt32Array()
	var influence := PackedFloat32Array()
	for j in v.size():
		var centre := Vector3.ZERO
		for k in voisins[j]: centre += v[k]
		lisse[j] = v[j].lerp(centre/maxi(1,voisins[j].size()),.48)
		uv.append(Vector2(lisse[j].x+lisse[j].z,lisse[j].y)*4.)
		var lien := poids[j]
		var cles := lien.keys()
		cles.sort_custom(func(a,b): return lien[a]>lien[b])
		var somme := 0.
		for k in mini(cles.size(),4): somme += lien[cles[k]]
		for k in 4:
			os_gant.append(cles[k] if k<cles.size() else 0)
			influence.append(lien[cles[k]]/somme if k<cles.size() else 0.)
	for j in range(0,faces.size(),3):
		var a := lisse[faces[j]]
		var n := (lisse[faces[j+2]]-a).cross(lisse[faces[j+1]]-a)
		for k in 3: normale[faces[j+k]] += n
	for j in normale.size(): normale[j] = normale[j].normalized()
	gants_proches.resize(Mesh.ARRAY_MAX)
	gants_proches[Mesh.ARRAY_VERTEX] = lisse
	gants_proches[Mesh.ARRAY_NORMAL] = normale
	gants_proches[Mesh.ARRAY_TEX_UV] = uv
	gants_proches[Mesh.ARRAY_BONES] = os_gant
	gants_proches[Mesh.ARRAY_WEIGHTS] = influence
	gants_proches[Mesh.ARRAY_INDEX] = faces
	return gants_proches

func _coupe_corps() -> void:
	# La peau, les globes et les doigts restent animés. Deux visages ont une
	# nouvelle largeur de mâchoire et de pommettes, sans déplacer les orbites.
	corps = Outils.mailles(humain.modele)[0]
	var m := corps.mesh
	var laine := Outils.pbr("laine",3.,Color(TEINTES[rang])*1.48)
	var gants := Outils.pbr("laine",1.,Color(.57,.48,.41),.81,.29)
	var chausses := Outils.pbr("laine",2.,Color(.52,.46,.43),.95,.38).duplicate() as StandardMaterial3D
	chausses.vertex_color_use_as_albedo = true
	var peau := Outils.pbr("laine",1.3,Color(.39,.27,.198),.74,.35)
	var tete := Transform3D.IDENTITY
	for k in corps.skin.get_bind_count():
		if str(corps.skin.get_bind_name(k))=="head":
			tete = corps.skin.get_bind_pose(k)
			break
	for n in 3: formes.append(ArrayMesh.new())
	for k in m.get_surface_count():
		var mat := m.surface_get_material(k)
		var nom := mat.resource_name
		var tab := m.surface_get_arrays(k)
		var huit: bool = tab[Mesh.ARRAY_BONES].size()==tab[Mesh.ARRAY_VERTEX].size()*8
		if nom.begins_with("BV_"):
			if nom=="BV_Visage":
				mat = mat.duplicate() # le froid et la faim : teint gris, un peu cireux
				mat.albedo_color = mat.albedo_color*[Color(.86,.84,.82),Color(.92,.88,.84),Color(.80,.80,.80),Color(.95,.90,.88),Color(.84,.82,.82),Color(.78,.78,.79)][rang]
			elif "Corn" in nom:
				mat = mat.duplicate()
				mat.albedo_color *= Color(.71,.71,.70)
			if rang>=4:
				if "Pilosit" in nom: continue
				var points: PackedVector3Array = tab[Mesh.ARRAY_VERTEX]
				var inverse := tete.affine_inverse()
				for j in points.size():
					var v := tete*points[j]
					var poids := 1.-smoothstep(.012,.103,v.y)
					v.x *= 1.+poids*(-.167 if rang==4 else .126)
					v.z += poids*(.003 if rang==4 else -.007)
					v.y -= poids*(.004 if rang==4 else .008)
					points[j] = inverse*v
				tab[Mesh.ARRAY_VERTEX] = points
		elif "Ongle" in nom: continue # Gants fermés, pas d’ongles à travers le cuir.
		elif "Mains" in nom: mat = gants
		elif "Jean" in nom or "Semelle" in nom or "Botte" in nom or "Embout" in nom:
			mat = chausses if "Jean" in nom else peau
			var points: PackedVector3Array = tab[Mesh.ARRAY_VERTEX]
			var nuances := PackedColorArray()
			var tissu := PackedVector2Array()
			for sommet in points:
				var jambe := sommet.x-signf(sommet.x)*.137
				tissu.append(Vector2(atan2(jambe,sommet.z+.032)*.27,sommet.y*2.45))
				var boue := .68+.21*sin(sommet.y*37.+sommet.x*21.)+.08*cos(sommet.z*27.)
				nuances.append(Color(.43,.34,.29).lerp(Color.WHITE,smoothstep(-.73,-.32,sommet.y))*boue)
			tab[Mesh.ARRAY_TEX_UV] = tissu
			tab[Mesh.ARRAY_COLOR] = nuances
		elif "Carreau" in nom or "Biais" in nom or "Ourlet" in nom:
			mat = laine
		for n in 3:
			if n>=1 and ("Pilosit" in nom or "Ongle" in nom): continue
			if n==2 and (nom.begins_with("BV_") or nom in ["TR_Laiton","TR_Boucle","TR_Patine"]): continue
			var surface := _arrondir_mains(tab) if n==0 and nom=="TR_Mains" else tab
			formes[n].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if huit else 0)
			formes[n].surface_set_material(formes[n].get_surface_count()-1,mat)
			noms_formes[n].append(nom)
	for j in m.get_surface_count(): corps.set_surface_override_material(j,null)
	corps.visibility_range_end = 122.

func _niveau(n: int) -> void:
	if n==niveau: return
	niveau = n
	corps.mesh = formes[n]
	if not _invisible:
		_invisible = StandardMaterial3D.new()
		_invisible.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_invisible.albedo_color = Color(0,0,0,0)
	for k in formes[n].get_surface_count(): corps.set_surface_override_material(k,_invisible if nocturne==1 and noms_formes[n][k] in ["TR_Charbon","BV_Tricot","TR_Laine","TR_Goudron"] else null)
	if sac: sac.mesh = tissus[n][2]
	for m in [corps]+habits.values():
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if n==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func preparer(i: int) -> void:
	rang = i
	humain = Humain.new(Color(TEINTES[i]),Color.TRANSPARENT,VISAGES[i])
	# Le jour, de vieilles vestes d'hiver délavées, par-dessus le reste.
	humain.habiller([Color(.070,.074,.060),Color(.095,.082,.066),Color(.062,.066,.074),Color(.050,.060,.076),Color(.080,.072,.070),Color(.105,.098,.082)][i],[Color(.040,.038,.036),Color(.055,.048,.040),Color(.038,.040,.046)][i%3],Color(.06,.055,.045),false,false)
	for piece in humain.tenue.values(): piece.visibility_range_end = 62.
	add_child(humain)
	humain.scale = TAILLES[i]
	humain.poings.l=.39
	humain.poings.r=.43
	humain.ph = .18+.21*i
	humain.t = float(i)*2.12
	_coupe_corps()
	_vetir()
	if rang==1:
		sac = MeshInstance3D.new()
		add_child(sac)
		sac.visibility_range_end = 93.
	if rang in [0,2,3]: _allumer()
	hache = Outils.modele("wooden_axe_03")
	bol = Outils.modele("wooden_bowl_01")
	for outil in [hache,bol]:
		add_child(outil)
		for maille in Outils.mailles(outil): maille.visibility_range_end = 30.
	for n in 3: tissus.append(_lire_patron(i,n))
	_niveau(2)
	ombre_sol = Decal.new()
	ombre_sol.texture_albedo = Outils.rond()
	ombre_sol.cull_mask = 2
	ombre_sol.modulate = Color(.024,.016,.013,.78)
	ombre_sol.size = Vector3(.84,.9,.61)
	ombre_sol.position.y = .032
	ombre_sol.distance_fade_enabled = true
	ombre_sol.distance_fade_begin = 20.
	ombre_sol.distance_fade_length = 8.
	add_child(ombre_sol)
	geste("",i in [0,2],i==1)

var habits := {}
var nocturne := -1
static var _patron: Node3D
static var _poils: Array = []
static func _poil(m: ArrayMesh, l: float) -> ArrayMesh: # la peau de loup garde ses vrais poils
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c := PackedFloat32Array()
	var ta := PackedFloat32Array()
	for i in v.size():
		var d := (Vector3.DOWN-n[i]*Vector3.DOWN.dot(n[i])+Vector3(v[i].x,0.,v[i].z)*.35)
		d = (d-n[i]*d.dot(n[i])).normalized()
		c.append_array([v[i].x,v[i].y,v[i].z,l*(.7+.5*sin(v[i].x*23.+v[i].z*17.)*sin(v[i].y*19.))])
		ta.append_array([d.x,d.y,d.z,1.])
	a[Mesh.ARRAY_CUSTOM0] = c
	a[Mesh.ARRAY_TANGENT] = ta
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return r

static var _ajustes := {}
static func _ajuste(m: ArrayMesh) -> ArrayMesh: # le crâne épouse le visage
	if not _ajustes.has(m):
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size(): v[i] = Vector3(v[i].x*1.20,v[i].y+.004,v[i].z-.040)
		a[Mesh.ARRAY_VERTEX] = v
		var r := ArrayMesh.new()
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		_ajustes[m] = r
	return _ajustes[m]

static func _bure(c: Color) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load("res://ombres/bure.gdshader")
	s.set_shader_parameter("laine",load("res://tex/laine.jpg"))
	s.set_shader_parameter("laine_n",load("res://tex/laine_n.jpg"))
	s.set_shader_parameter("teinte",Vector3(c.r,c.g,c.b))
	return s

## Le jour, des gens du coin en vieux manteaux. La nuit, la cape, la peau de bête et le crâne.
func _vetir() -> void:
	if not _patron: _patron = Outils.modele("secte_habits")
	var sombres := [Color(.075,.062,.050),Color(.078,.074,.066),Color(.060,.060,.066),Color(.050,.058,.050),Color(.046,.045,.047),Color(.090,.082,.070)]
	var peaux := [Color(.30,.27,.24),Color(.21,.16,.12),Color(.42,.40,.38),Color(.16,.14,.13),Color(.11,.095,.09),Color(.34,.27,.20)]
	var os := ShaderMaterial.new()
	os.shader = load("res://ombres/os.gdshader")
	var ivoire: Color = [Color(.66,.58,.45),Color(.52,.45,.36),Color(.70,.66,.58),Color(.46,.39,.31),Color(.74,.66,.52),Color(.58,.50,.40)][rang]
	os.set_shader_parameter("teinte",Vector3(ivoire.r,ivoire.g,ivoire.b)*.60)
	for source in Outils.mailles(_patron):
		var nom := str(source.name)
		if nom=="bois" and rang!=4: continue
		var m := MeshInstance3D.new()
		m.name = "Habit_"+nom
		m.mesh = source.mesh
		m.skin = source.skin
		match nom:
			"cape","capuche": m.material_override = _bure(sombres[rang]*2.1)
			"pans":
				m.material_override = _bure(Color(TEINTES[rang])*.60)
				m.material_override.set_shader_parameter("givre",.22)
			"masque","bois":
				m.material_override = os
				m.mesh = _ajuste(source.mesh)
			"pelisse":
				if _poils.is_empty(): _poils.append(_poil(source.mesh,.052))
				m.mesh = _poils[0]
				var avant: ShaderMaterial = null
				for k in range(26,0,-1):
					var s := ShaderMaterial.new()
					s.shader = load("res://ombres/pelage.gdshader")
					s.set_shader_parameter("couche",k/26.)
					s.set_shader_parameter("teinte",Vector3(peaux[rang].r,peaux[rang].g,peaux[rang].b))
					s.set_shader_parameter("finesse",400.)
					s.set_shader_parameter("pointe",Vector3(1.12,1.10,1.06))
					s.next_pass = avant
					avant = s
				m.material_override = avant
		humain.sk.add_child(m)
		m.skeleton = m.get_path_to(humain.sk)
		m.visibility_range_end = 122. if nom!="pelisse" else 45.
		habits[nom] = m
	manteau = habits.cape
	masque = habits.masque
	costume(false)

func costume(nuit: bool) -> void:
	if nocturne==int(nuit): return
	nocturne = int(nuit)
	for n in habits: habits[n].visible = nuit and n!="pans" or false
	for n in ["veste","pantalon"]: if humain.tenue.has(n): humain.tenue[n].visible = not nuit
	niveau = -1

func _ancrer(os: String) -> MeshInstance3D:
	var attache := BoneAttachment3D.new()
	attache.bone_name = os
	humain.sk.add_child(attache)
	var n := MeshInstance3D.new()
	n.visibility_range_end = 122.
	attache.add_child(n)
	return n

func _allumer() -> void:
	lanterne = Node3D.new()
	add_child(lanterne)
	var n := Outils.modele("vintage_oil_lamp")
	n.scale = Vector3.ONE*.53
	n.position.y = -.385
	lanterne.add_child(n)
	for m in Outils.mailles(n): m.visibility_range_end = 66.
	var globe := MeshInstance3D.new()
	var bulbe := SphereMesh.new()
	bulbe.radius = .056
	bulbe.height = .118
	bulbe.radial_segments = 12
	bulbe.rings = 6
	globe.mesh = bulbe
	globe.position.y = -.188
	var ambre := StandardMaterial3D.new()
	ambre.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ambre.albedo_color = Color(1.,.70,.40)
	ambre.emission_enabled = true
	ambre.emission = Color(1.,.55,.20)
	ambre.emission_energy_multiplier = 3.7
	globe.material_override = ambre
	lanterne.add_child(globe)
	lumiere = OmniLight3D.new()
	lumiere.position.y = -.225
	lumiere.light_energy = .56
	lumiere.omni_range = 3.1
	lumiere.light_color = Color(1.,.68,.40)
	lumiere.light_volumetric_fog_energy = .81
	lanterne.add_child(lumiere)

func geste(action: String, lampe: bool, charge: bool) -> void:
	if tache!=action:
		mouvement = 0.
		repos_actif = 0.
		tache = action
	eclat = lampe and lanterne!=null and action not in ["bois","dort","repare","cuisine","prie"]
	fardeau = charge and sac!=null and action not in ["bois","dort","repare","cuisine","prie"]
	hache.visible = action=="bois"
	bol.visible = action=="cuisine"
	if lanterne: lanterne.visible = eclat
	if sac: sac.visible = fardeau
	humain.poings.l = .78 if fardeau or hache.visible else .25
	humain.poings.r = .84 if eclat or hache.visible else .16 if tache in ["ordonne","alerte","aide","marque"] else .41

func _veiller(k: float, regard: float, stop: bool) -> void:
	var t := humain.t
	var cran: float = [.016,.081,.096,.15,-.019,.129][rang]
	var lacet: float = [.27,.09,-.22,.16,.28,.18][rang]*sin(t*.72+rang)
	var penche: float = BUSTES[rang]
	var u := smoothstep(0.,.39,mouvement)*k
	match tache:
		"cuisine","repare","marque","aide","dort","prie":
			var bas := tache in ["cuisine","dort","repare","prie"]
			var geste_haut := 3.08+.135*sin(t*1.03)
			if bas: humain.lire(Humain.C.ramasse,geste_haut,.94*u)
			if tache=="repare": humain.lire(Humain.C.decoupe,t*.26,.27*u)
			if tache=="prie": humain.lire(Humain.C.froid,t*.11,.23*u)
			penche += (.33 if tache=="dort" else .13)*u
			cran += (.59 if tache=="dort" else .29)*u
			lacet *= .16
		"bois":
			humain.lire(Humain.C.buches,t*.43,.62*u)
			cran+=.29*u
		"cherche":
			humain.lire(Humain.C.froid,t*.23,.51*u)
			lacet = sin(t*1.88)*.54
			cran+=.24*u
		"ordonne","alerte": lacet = .11*sin(t*2.7)
	humain.pose_r.x *= 1.-u
	humain.pose_r.z *= 1.-u
	humain.fk(0.,penche)
	var q := Quaternion(Vector3.UP,lacet)*Quaternion(Vector3.RIGHT,cran+regard)
	if tache=="dort": q = Quaternion(Vector3.RIGHT,1.20+.041*sin(t*1.35))
	elif stop: q = Quaternion(Vector3.RIGHT,regard)
	var index: int = humain.id.head
	humain.q[index] = humain.q[index].slerp(q,1. if stop else k*.94)

func _fendre() -> void:
	# La tête de hache retombe vite, puis le manche remonte lentement. La
	# seconde main glisse le long du manche durant la descente.
	var phase := fposmod(humain.t*.49,1.)
	var effort := smoothstep(.49,.67,phase)*(1.-smoothstep(.76,.997,phase))
	var levee := smoothstep(.04,.49,phase)*(1.-effort)
	var angle := .62-.47*levee+1.31*effort
	var axe := Vector3(0.,cos(angle),sin(angle))
	var epaule: Vector3 = (humain.p[humain.id.upperarm_r]+humain.p[humain.id.upperarm_l])*.5
	var cible := epaule+Vector3(-.104,-.245+.466*levee-.206*effort,.445-.031*levee+.018*effort)
	var main_d := cible-axe*(.084+.044*levee)
	var main_g := cible+axe*(.068+.038*levee)
	var paume := Vector3(.66,-.22,.81)
	humain.saisir("r",main_d-Vector3(.06,0,.03),axe,paume)
	humain.saisir("l",main_g+Vector3(.06,0,-.03),-axe,paume*Vector3(-1,1,1))
	hache.rotation.x = angle
	var main: Vector3 = humain.p[humain.id.hand_r]+Vector3(.06,0,.03)+axe*(.084+.044*levee)
	var autre: Vector3 = humain.p[humain.id.hand_l]-Vector3(.06,0,-.03)-axe*(.068+.038*levee)
	hache.position = (main+autre)*.5*humain.scale+axe*.027

func _mains(stop: bool) -> void:
	var pas:=0. if stop else sin(humain.ph*TAU)*minf(1.,absf(humain.vis))
	var t:=humain.t
	var equilibre:=humain.epaisseur*minf(1.,absf(humain.vis))
	var gauche:=Vector3(.351+.32*equilibre,.861+.16*equilibre,.073+.148*pas)
	var droite:=Vector3(-.338-.32*equilibre,.86+.16*equilibre,.084-.148*pas)
	if fardeau: gauche = Vector3(.397,1.026+.023*cos(humain.ph*TAU),.217+.059*pas)
	if eclat: droite = Vector3(-.383,1.073+.024*cos(humain.ph*TAU),.298+.061*pas)
	if repos_actif>.1:
		var u:=repos_actif*minf(1.,mouvement*3.)
		match tache:
			"ordonne","alerte":
				# Le guetteur lève la paume. Le porteur protège sa poitrine.
				var paume:=Vector3(-.359+.114*sin(t*2.1),1.49+.15*cos(t*2.4),.546)
				if tache=="alerte":
					paume=Vector3(-.12,1.30,.278) if fardeau else Vector3(-.43,1.81+.045*cos(t*3.1),.406)
				droite = droite.lerp(paume,u)
			"aide","marque":
				droite = droite.lerp(Vector3(-.152+.09*sin(t*2.1),1.16+.135*cos(t*2.4),.595),u)
			"prie":
				var y:=humain.p[humain.id.spine_03].y+.101
				droite=Vector3(-.128,y,.275)
				gauche=Vector3(.107,y-.045,.277)
			"bois":
				_fendre()
				return
			"cuisine":
				var y:=humain.p[humain.id.spine_03].y-.236
				gauche=Vector3(.16,y,.43)
				droite=Vector3(.073+.092*sin(t*3.),y+.157,.455+.08*cos(t*3.))
			"dort":
				var y:=humain.p[humain.id.spine_03].y-.169
				gauche = Vector3(-.058,y,.472)
				droite = Vector3(.112,y+.046,.437)
			"repare": return
	if fardeau:
		humain.saisir("l",gauche,Vector3.RIGHT,Vector3(.06,-.96,.28))
	else:
		humain.deux_os("upperarm_l","lowerarm_l","hand_l",gauche,Vector3(.71,-.6,-.65))
	if eclat:
		humain.saisir("r",droite,Vector3.RIGHT,Vector3(-.05,-.76,.65))
	elif tache=="cuisine" and repos_actif>.3:
		humain.saisir("r",droite,Vector3.RIGHT,Vector3(.02,-.91,.37))
	elif tache in ["aide","ordonne","alerte","marque"] and repos_actif>.3:
		humain.saisir("r",droite,Vector3.UP,Vector3(-.19,.25,.96))
	else:
		humain.deux_os("upperarm_r","lowerarm_r","hand_r",droite,Vector3(-.76,-.57,-.6))

func marcher(vitesse: float, dt: float, monde: Monde, distance2: float, repos: float, regard: float, stop: bool, vers := Vector3.ZERO) -> void:
	retard += dt
	mouvement += dt
	if distance2>132.*132.:
		if lanterne: lanterne.position = Vector3(-.38,.83,.26)
		return
	var n:=0 if distance2<14.*14. else 1 if distance2<39.*39. else 2
	_niveau(n)
	var temps:=minf(retard,.27)
	# La longueur de foulée suit la stature du marcheur. Le boiteux retrouve
	# le pas de course lorsque la peur prend le dessus.
	var humeur: String = ALLURES[rang] if absf(vitesse)<1.76 else ""
	humain.epaisseur=monde.neige(position.x,position.z) if monde and n<2 else 0.
	humain.poser((-vitesse if tache=="recule" else vitesse)/humain.scale.y,temps,humeur,.05,BUSTES[rang],false)
	retard = 0.
	repos_actif = move_toward(repos_actif,clampf(repos,0.,1.),temps*4.)
	if repos_actif>.001 or stop: _veiller(repos_actif,regard,stop)
	if n<2 and vers.length_squared()>.04 and tache not in ["dort","bois","cuisine","repare","prie"]:
		humain.exterieur.suivre(humain,vers,temps,.94 if stop else .48)
	if n<2:
		# Une seule résolution des appuis, après le dernier changement de torse.
		humain.exterieur.appuis(humain)
	if n<2 and monde:
		humain.terrain(func(x: float,z: float) -> float: return monde.sol(x,z)+monde.neige(x,z)*.68)
	if (n<2 or eclat or fardeau) and (humain.exterieur.frisson<.1 or tache!="" or eclat or fardeau): _mains(stop)
	hache.visible = tache=="bois" and repos_actif>.1
	bol.visible = tache=="cuisine" and repos_actif>.1
	if bol.visible: bol.global_position = humain.os_monde("hand_l")+basis*Vector3(-.074,-.021,.067)
	humain.ecrire()
	if lanterne and eclat:
		lanterne.global_position = humain.os_monde("hand_r")+basis*Vector3(-.024,-.032,.053)
		lanterne.rotation.x = sin(humain.ph*TAU+.36)*.156*humain.vis
		lumiere.light_energy = .54+.054*cos(humain.t*13.8)
	if sac and fardeau:
		sac.global_position = humain.os_monde("hand_l")+basis*Vector3(.015,-.052,.008)
		sac.rotation.x = -.11*sin(humain.ph*TAU+.45)*humain.vis
