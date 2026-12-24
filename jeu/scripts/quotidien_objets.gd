extends Node3D
## Les objets ajoutés par une partie restent indépendants des lots statiques.
## Une lampe coupée reste physiquement sur sa table.
var p: Partie
var lampes := {}
var ajouts := {}
var torches_vues := {}
var initial := {}

func preparer_lampe(id: String, o: Vector3, n: Node3D) -> void:
	var lumiere: Light3D = n as Light3D
	if n and not lumiere:
		var enfants := n.find_children("*","Light3D",true,false)
		if not enfants.is_empty(): lumiere = enfants[0]
	if not lumiere:
		var lampe := OmniLight3D.new()
		lampe.light_color = Color("ffc085")
		lampe.light_energy = .83
		lampe.omni_range = 3.8
		lampe.distance_fade_enabled = true
		lampe.distance_fade_begin = 20.
		lampe.distance_fade_length = 8.
		add_child(lampe)
		lampe.global_position = o+Vector3.UP*.16
		lumiere = lampe
	lampes[id] = lumiere
	initial[id] = lumiere.visible

func vider(points: Dictionary) -> void:
	for id in points:
		var pt: Dictionary = points[id]
		if pt.usage in ["ration","pomme","bois","corde","pile"] and is_instance_valid(pt.objet) and initial.has(id):
			pt.objet.visible = initial[id]
		if lampes.has(id): lampes[id].visible = initial[id]
	for a in ajouts.values(): a.queue_free()
	ajouts.clear()
	for id in torches_vues.keys(): _retirer_torche(id)

func _planche(b: Dictionary) -> Node3D:
	var g := Node3D.new()
	add_child(g)
	g.global_transform = Transform3D(b.g.global_basis,b.points.porte)
	var taille := 1.83 if b.nom in ["poste","tour"] else 1.74
	var mat := Outils.pbr("planches",.76,Color(.72,.53,.37))
	var acier := Outils.pbr("",1.,Color(.19,.18,.17),.52)
	for s in [-1,1]:
		var o := Vector3(0,0,.123*s if b.nom in ["poste","tour"] else -.106+.123*s)
		if b.nom not in ["poste","tour"]: o.x -= .241
		var planche := Outils.boite(g,Vector3(taille,.18,.045),o,mat)
		planche.rotation.z = .12*s
		for cote in [-1,1]:
			for h in [-1,1]:
				var tete := MeshInstance3D.new()
				var clou := CylinderMesh.new()
				clou.radial_segments = 8
				clou.top_radius = .012
				clou.bottom_radius = .013
				clou.height = .008
				tete.mesh = clou
				tete.material_override = acier
				tete.position = Vector3((taille*.5-.061)*cote,h*.052,.023*s)
				tete.rotation.x = PI*.5
				planche.add_child(tete)
	return g

func _lacet(d: Dictionary) -> Node3D:
	var g := Node3D.new()
	add_child(g)
	g.global_transform = Transform3D(Basis(Vector3.UP,d.cap),d.pos)
	var pieu := p.survie.rondin(g,Vector3(0,-.08,0),Vector3(-.03,.47,.02),.023)
	pieu.visibility_range_end = 48.
	var fil := Outils.pbr("",1.,Color(.5,.39,.23))
	var anneau := MeshInstance3D.new()
	var tore := TorusMesh.new()
	tore.inner_radius = .115
	tore.outer_radius = .126
	tore.rings = 18
	tore.ring_segments = 5
	anneau.mesh = tore
	anneau.rotation.x = PI*.5
	anneau.material_override = fil
	anneau.position = Vector3(.135,.18,0)
	anneau.visibility_range_end = 32.
	g.add_child(anneau)
	for i in 4:
		var noeud := MeshInstance3D.new()
		noeud.mesh = tore
		noeud.scale = Vector3(.22,.31,.22)
		noeud.position = Vector3(-.012,.192+i*.006,.006)
		noeud.material_override = fil
		noeud.visibility_range_end = 12.
		g.add_child(noeud)
	return g

func _filets(o: Vector3, poisson: bool) -> Node3D:
	var g := Node3D.new()
	add_child(g)
	g.global_position = o
	for i in 3:
		var tranche := MeshInstance3D.new()
		var maille := SphereMesh.new()
		maille.radial_segments = 8
		maille.rings = 4
		tranche.mesh = maille
		tranche.position = Vector3(.069*(i-1),-.096+.017*i,0.)
		tranche.rotation.z = (i-1)*.063
		tranche.scale = Vector3(.052,.17,.025)
		tranche.material_override = Outils.pbr("",1.,Color(.8,.42,.23) if poisson else Color(.37,.105,.061),.65)
		tranche.visibility_range_end = 16.
		g.add_child(tranche)
	return g

func appliquer(points: Dictionary, usages: Dictionary, portes: Dictionary, collets: Dictionary, sechoirs: Dictionary) -> void:
	var actifs := {}
	for id in points:
		var pt: Dictionary = points[id]
		match pt.usage:
			"lampe":
				if lampes.has(id): lampes[id].visible = not usages.has(id)
			"ration","pomme","bois","corde","pile":
				if not is_instance_valid(pt.objet): continue
				if not initial.has(id): initial[id] = pt.objet.visible
				pt.objet.visible = initial[id] and not usages.has(id)
			"table":
				if not usages.has(id): continue
				actifs[id] = true
				if ajouts.has(id): continue
				var n := Outils.modele("russian_food_cans_01")
				add_child(n)
				n.global_position = pt.pos
				ajouts[id] = n
			"sechoir":
				if not sechoirs.has(id): continue
				actifs[id] = true
				if not ajouts.has(id): ajouts[id] = _filets(pt.pos,sechoirs[id].poisson)
	for nom in portes:
		if not p.veille.sites.has(nom): continue
		var b: Dictionary = p.veille.sites[nom]
		b.ouvert = portes[nom]=="cassee"
		if b.ouvert: continue
		var cle: String = "planches/"+nom
		actifs[cle] = true
		if not ajouts.has(cle): ajouts[cle] = _planche(b)
	for i in collets:
		var cle := "collet/%d"%i
		actifs[cle] = true
		if not ajouts.has(cle): ajouts[cle] = _lacet(collets[i])
	for cle in ajouts.keys():
		if not actifs.has(cle):
			ajouts[cle].queue_free()
			ajouts.erase(cle)

func _retirer_torche(id: int) -> void:
	var a: Dictionary = torches_vues[id]
	if is_instance_valid(a.noeud): a.noeud.queue_free()
	for n in a.masques:
		if is_instance_valid(n): n.visible = true
	torches_vues.erase(id)

func _creer_torche(j: Joueur) -> void:
	var g := Node3D.new()
	var masques := []
	if j.local:
		for n in j.armes.lampe.get_children():
			if n is Node3D and n.visible:
				masques.append(n)
				n.visible = false
		j.armes.lampe.add_child(g)
		g.rotation = Vector3(-.24,.05,-.13)
		g.position = Vector3(.05,-.01,-.08)
		var main := j.armes.main(false)
		g.add_child(main)
		main.tenir("arc",Vector3.ZERO,Vector3.UP,Vector3(-.34,0,-1),Vector3(.34,-.53,.73))
	else:
		j.add_child(g)
		g.position = Vector3(.28,1.14,-.49)
		g.rotation.x = -.3
	p.survie.rondin(g,Vector3(0,-.19,0),Vector3(0,.27,0),.021)
	var tissu := Outils.pbr("laine",2.,Color(.33,.205,.117))
	for i in 7:
		var bande := MeshInstance3D.new()
		var tour := TorusMesh.new()
		tour.inner_radius = .012
		tour.outer_radius = .047+cos(i*.9)*.004
		tour.rings = 12
		tour.ring_segments = 6
		bande.mesh = tour
		bande.material_override = tissu
		bande.position.y = .191+.014*i
		bande.rotation.z = sin(i*.51)*.12
		g.add_child(bande)
	var flammes := Outils.flammes(g,Vector3(0,.285,0),.34,1.22)
	var lum: OmniLight3D = flammes.get_node("Lum")
	lum.shadow_enabled = false
	for a in Outils.mailles(g): a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	torches_vues[j.id] = {noeud=g,masques=masques}

func torches(sacs: Dictionary) -> void:
	for id in torches_vues.keys():
		if not p.joueurs.has(id) or not sacs.has(id) or sacs[id].torche<=0.: _retirer_torche(id)
	for id in sacs:
		if not p.joueurs.has(id) or sacs[id].torche<=0.: continue
		var j: Joueur = p.joueurs[id]
		if not torches_vues.has(id): _creer_torche(j)
		var n: Node3D = torches_vues[id].noeud
		n.visible = not j.rondins and j.vivant() and (j.local or j.arme_vue=="lampe")
