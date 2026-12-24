extends Node3D
## Les coordonnées des trois scans sont en mètres, leur paroi photographiée regarde +Z.
## Les faces de collision allégées sont distinctes des niveaux de détail visuels.
const SCANS := ["falaise_granit", "falaise_dalles", "falaise_strates"]
const BLOCS := ["namaqualand_boulder_04", "namaqualand_boulder_06", "namaqualand_boulder_02", "namaqualand_boulder_05"]
const CELLULE := 8.
var _monde
var _rng := RandomNumberGenerator.new()
var _roches := []
var _grille := {}
var _corps := StaticBody3D.new()
var _lots := {}
var _barres := PackedVector2Array()
var nb_blocs := 0
var nb_cailloux := 0

func installer(m, _li) -> void:
	_monde = m
	_rng.seed = 225187
	name = "Affleurements"
	_corps.name = "Pierre"
	_corps.collision_layer = 1
	_corps.set_meta("matiere", "pierre")
	add_child(_corps)
	for nom in SCANS + BLOCS:
		_charger(nom)
	# Chercher d'abord au-dessus des lieux fréquentés, puis près du torrent et en plein bois.
	var camp: Array = m.c.sites.camp
	var origine := Vector2(camp[0], camp[1])
	var points := []
	for i in 56:
		var rayon := Vector2.RIGHT.rotated(TAU * i / 56.)
		_proposer(points, origine + rayon * _rng.randf_range(14., 23.), -rayon, 2.8)
	_choisir(points, 3, 14.)
	points.clear()
	for route in m.c.routes:
		var liste: Array = route[1]
		for i in range(2, liste.size()-2, 4):
			var axe := (_xz(liste[i+2]) - _xz(liste[i-2])).normalized()
			for cote in [-1.,1.]:
				var vers: Vector2 = axe.orthogonal() * cote
				var distance := _rng.randf_range(6.5, 14.) + (3.3 if route[0] == "route" else 0.)
				_proposer(points, _xz(liste[i]) + vers * distance, -vers, 1.65)
	_choisir(points, 29, 19.)
	points.clear()
	var eau: Array = m.c.ruisseau
	for i in range(3, eau.size()-3, 4):
		var axe := (_xz(eau[i+3]) - _xz(eau[i-3])).normalized()
		for cote in [-1.,1.]:
			var vers: Vector2 = axe.orthogonal() * cote
			_proposer(points, _xz(eau[i]) + vers * _rng.randf_range(5.5,9.), -vers, 1.7)
	_choisir(points, 39, 15.5)
	points.clear()
	for i in 1480:
		_proposer(points, Vector2(_rng.randf_range(-196.,196.),_rng.randf_range(-196.,196.)), Vector2.ZERO, 0.)
	_choisir(points, 73, 24.)
	# Les blocs erratiques s'arrêtent dans les ruptures de pente, parfois loin des parois.
	var objectif := nb_blocs + 118
	for i in 620:
		if nb_blocs >= objectif:
			break
		var p := Vector2(_rng.randf_range(-198.,198.),_rng.randf_range(-198.,198.))
		if m.pente(p.x,p.y) < .24 or bloque(p.x,p.y,2.4):
			continue
		_bloc(p, _rng.randi_range(3,4), _rng.randf_range(2.5,5.7), _rng.randf_range(0.,TAU), true)
	_afficher_lots()

func _charger(nom: String) -> void:
	var scene := Outils.modele(nom)
	var maille: Mesh = Outils.mailles(scene)[0].mesh
	var scan := nom in SCANS
	var materiau := ShaderMaterial.new()
	materiau.shader = load("res://ombres/falaise.gdshader")
	var forme: Shape3D
	if scan:
		materiau.set_shader_parameter("scan", _monde.tx(nom))
		materiau.set_shader_parameter("relief", _monde.tx(nom + "_n"))
		var peau := ConcavePolygonShape3D.new()
		peau.backface_collision = true
		peau.set_faces(_monde.lire(nom + ".bin").to_vector3_array())
		forme = peau
	else:
		var source := maille.surface_get_material(0) as BaseMaterial3D
		materiau.set_shader_parameter("scan", source.albedo_texture)
		materiau.set_shader_parameter("relief", source.normal_texture)
		forme = maille.create_convex_shape(true, true)
	materiau.set_shader_parameter("roche", _monde.tx("roche"))
	materiau.set_shader_parameter("grains", load("res://tex/grains.png"))
	materiau.set_shader_parameter("lichen", _monde.tx("lichen"))
	materiau.set_shader_parameter("cristal", _monde.tx("neige_n"))
	materiau.set_shader_parameter("fermeture", scan)
	materiau.set_shader_parameter("gain", 1.94 if nom == "falaise_strates" else .95 if scan else .81)
	_roches.append({maille = maille, mat = materiau, forme = forme, boite = maille.get_aabb()})
	scene.free()

func _xz(a: Array) -> Vector2:
	return Vector2(a[0], a[1])

func _hauteur(p: Vector2) -> float:
	return _monde.sol(p.x,p.y)

func _proposer(liste: Array, p: Vector2, aval: Vector2, attrait: float) -> void:
	if maxf(absf(p.x),absf(p.y)) > 198.:
		return
	var voie: Vector4 = _monde.voie(p.x,p.y)
	if absf(voie.x) < 6. or voie.y < 3.8 or voie.z < 2.8:
		return
	var dx := Vector2(2.4,0.)
	var dz := Vector2(0.,2.4)
	var gradient := Vector2(_hauteur(p-dx)-_hauteur(p+dx),_hauteur(p-dz)-_hauteur(p+dz))
	var chute := gradient.length()
	if chute < (1.25 if attrait > 2. else 2.15):
		return
	var d := gradient.normalized()
	var regard := aval.dot(d)
	if regard < -.18:
		return
	var note := minf(6.6,chute) + attrait * regard + _rng.randf_range(-1.,1.)
	liste.append([note, p, d, chute])

func _choisir(liste: Array, cible: int, pas: float) -> void:
	liste.sort_custom(func(a, b): return a[0] > b[0])
	for q in liste:
		if _barres.size() >= cible:
			return
		var p: Vector2 = q[1]
		var d: Vector2 = q[2]
		var libre := true
		for centre in _barres:
			if p.distance_squared_to(centre) < pas*pas:
				libre = false
				break
		if not libre:
			continue
		var chute: float = q[3]
		var premier := _rng.randi_range(0,2) if chute > 3.4 else 0
		for k in [premier,0]:
			var h := clampf(chute * _rng.randf_range(.85,1.10) + 1.85, 3.9, 8.6)
			var boite: AABB = _roches[k].boite
			var e := clampf(h / boite.end.y, .54, 1.38 if k == 0 else 1.04)
			if k == 0 and premier == 0:
				e *= _rng.randf_range(.83,1.06)
			var demi := Vector2(boite.size.x,boite.size.z) * (.5*e)
			if not _libre(p,d,demi):
				continue
			_paroi(p,d,k,e,demi)
			break

func _libre(p: Vector2, d: Vector2, demi: Vector2) -> bool:
	# La voie est échantillonnée sur tout le périmètre et au centre de l'emprise.
	var rayon := demi.length()
	if maxf(absf(p.x),absf(p.y)) + rayon > 208.:
		return false
	for nom in _monde.c.sites:
		var r: float = _monde.c.rayons[nom] + rayon + .7
		if _xz(_monde.c.sites[nom]).distance_squared_to(p) < r*r:
			return false
	for pont in _monde.c.ponts:
		if _xz(pont).distance_to(p) < 5.4 + rayon:
			return false
	if not _hors_voie(p):
		return false
	var a := d.orthogonal()*demi.x
	var b := d*demi.y
	var nx := ceili(demi.x*1.6)
	var nz := ceili(demi.y*1.6)
	for i in nx + 1:
		var q := p + a * (-1. + 2.*i/nx)
		if not _hors_voie(q + b) or not _hors_voie(q - b):
			return false
	for i in range(1,nz):
		var q := p + b * (-1. + 2.*i/nz)
		if not _hors_voie(q + a) or not _hors_voie(q - a):
			return false
	return true

func _hors_voie(p: Vector2) -> bool:
	var v: Vector4 = _monde.voie(p.x,p.y)
	return absf(v.x) > 4.65 and v.y > 2.05 and v.z > .57

func _paroi(p: Vector2, d: Vector2, k: int, e: float, demi: Vector2) -> void:
	var tangent := d.orthogonal()
	var azimut := atan2(d.x,d.y)
	var h: float = _roches[k].boite.end.y * e
	var pied := p + d * demi.y * .60
	var y := minf(_hauteur(p) - h * .29, _hauteur(pied) - h * .14)
	# Une moitié de l'épaisseur reste prise dans le versant, même sur une arête très étroite.
	y = maxf(y, _hauteur(p) - h * .76)
	var t := Transform3D(Basis(Vector3.UP,azimut).scaled(Vector3.ONE*e), Vector3(p.x,y,p.y))
	var face := MeshInstance3D.new()
	face.mesh = _roches[k].maille
	face.material_override = _roches[k].mat
	face.layers = 2
	face.transform = t
	face.visibility_range_end = 210.
	face.lod_bias = .72
	add_child(face)
	_solide(t,k,p,d,demi)
	_barres.append(p)
	# Blocs de même famille et tablier d'éclats au pied de la paroi.
	var taille := _rng.randf_range(.35,.68)*h
	for i in _rng.randi_range(2,5):
		var u := _rng.randf_range(-1.06,1.06)
		var a := p + tangent * demi.x * u + d * demi.y * _rng.randf_range(.39,1.12)
		_bloc(a, _rng.randi_range(3,5), taille*_rng.randf_range(.55,1.1), azimut+_rng.randf_range(-.7,.7), true)
	var gravier := _rng.randi_range(4,6)
	for i in _rng.randi_range(9,24):
		var u := _rng.randf_range(-1.12,1.12)
		var dist := _rng.randf_range(.7,1.65)
		var a := p + tangent * demi.x * u + d * demi.y * dist
		var largeur := clampf(_rng.randf_range(.32,1.37)/dist, .28, 1.48)
		_bloc(a,gravier,largeur,azimut+_rng.randf_range(-1.4,1.4),largeur > 1.04)

func _bloc(p: Vector2, k: int, largeur: float, angle: float, solide: bool) -> void:
	var boite: AABB = _roches[k].boite
	var t := largeur / maxf(boite.size.x,boite.size.z)
	var d := Vector2(sin(angle),cos(angle))
	var demi := Vector2(boite.size.x,boite.size.z) * (.5*t)
	if not _libre(p,d,demi):
		return
	var hauteur := boite.size.y*t
	var enfoui := _rng.randf_range(.22,.40)
	var pente: float = _monde.pente(p.x,p.y)
	# Le jeu de trois pierres est un scan ouvert sur un socle plat.
	# Il reste au fond des cuvettes. Les blocs entiers, eux, mordent dans le talus.
	if (k == 5 and pente > .19) or (k == 3 and pente > .78) or pente > 1.24:
		return
	if k == 5:
		enfoui = .42
	var bas := _hauteur(p)
	for axe in [d*demi.y,d.orthogonal()*demi.x]:
		bas = minf(bas,minf(_hauteur(p+axe*.8),_hauteur(p-axe*.8)))
	var surface := _hauteur(p)
	var y := surface - hauteur * enfoui + minf(.07,_monde.neige(p.x,p.y)*.42)
	if k == 5 or k == 3:
		y = minf(y,bas-hauteur*.12)
	else:
		y -= minf(hauteur*.25,(surface-bas)*.52)
	if y + hauteur < surface + .12:
		return
	var base := Basis(Vector3.UP,angle).scaled(Vector3.ONE*t)
	var centre := boite.get_center()
	var xform := Transform3D(base, Vector3(p.x,y,p.y) - base * Vector3(centre.x,boite.position.y,centre.z))
	var case := Vector3i(floori(p.x/32.),floori(p.y/32.),k)
	if not _lots.has(case):
		_lots[case] = []
	_lots[case].append(xform)
	if solide:
		_solide(xform,k,p,d,demi)
		nb_blocs += 1
	else:
		nb_cailloux += 1

func _afficher_lots() -> void:
	for case in _lots:
		var k: int = case.z
		var groupe := MultiMesh.new()
		groupe.transform_format = MultiMesh.TRANSFORM_3D
		groupe.mesh = _roches[k].maille
		groupe.instance_count = _lots[case].size()
		for i in groupe.instance_count:
			groupe.set_instance_transform(i,_lots[case][i])
		var affichage := MultiMeshInstance3D.new()
		affichage.multimesh = groupe
		affichage.layers = 2
		affichage.material_override = _roches[k].mat
		affichage.visibility_range_end = 124. if k <= 4 else 80.
		affichage.lod_bias = .57
		add_child(affichage)
	_lots.clear()

func _solide(t: Transform3D, k: int, p: Vector2, d: Vector2, demi: Vector2) -> void:
	var forme := CollisionShape3D.new()
	forme.shape = _roches[k].forme
	forme.transform = t
	_corps.add_child(forme)
	# Index spatial des volumes fermés pour la faune, indépendamment du rendu à distance.
	var r := demi.length() + 2.5
	var rect := [p,d,demi]
	for ix in range(floori((p.x-r)/CELLULE),floori((p.x+r)/CELLULE)+1):
		for iz in range(floori((p.y-r)/CELLULE),floori((p.y+r)/CELLULE)+1):
			var cle := Vector2i(ix,iz)
			if not _grille.has(cle):
				_grille[cle] = []
			_grille[cle].append(rect)

func bloque(x: float, z: float, marge: float = .5) -> bool:
	var cle := Vector2i(floori(x/CELLULE),floori(z/CELLULE))
	if not _grille.has(cle):
		return false
	for rect in _grille[cle]:
		var delta: Vector2 = Vector2(x,z) - rect[0]
		var axe: Vector2 = rect[1]
		var demi: Vector2 = rect[2]
		if absf(delta.dot(axe)) <= demi.y+marge and absf(delta.cross(axe)) <= demi.x+marge:
			return true
	return false
