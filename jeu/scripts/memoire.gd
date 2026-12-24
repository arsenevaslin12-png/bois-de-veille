class_name Memoire
extends Node3D
## L'hiver de la station. Une avalanche a coupé la route, trente et une personnes sont restées en haut.
## Quelques-unes sont encore là, assises où elles se sont arrêtées. Personne n'explique rien : tout est à trouver.
var P: Partie
var morts: Array[Humain] = []
static var _givre: ShaderMaterial

func installer(p: Partie) -> void:
	P = p
	name = "Memoire"
	var s = p.secte
	s.BILLETS = [
		"Avalanche, 11 février.\nLa route n'existe plus.",
		"Trente et un vivants.\nPlus rien à manger.",
		"On a tiré au sort.\nLouis a eu l'air soulagé.",
		"Louis nous parle encore.\nCe n'est plus sa voix.",
		"Tant qu'il mange,\nil nous laisse dormir.",
		"Des skieurs reviennent\nchaque hiver. Merci."]
	for t in s.find_children("*", "Label3D", true, false): # les trois premiers billets sont déjà posés dans la clairière
		var v: Label3D = t
		var i := ANCIENS.find(v.text)
		if i >= 0: v.text = s.BILLETS[i]
	var gare: Dictionary = p.lieux.L.gare
	var g := Transform3D(Basis(Vector3.UP, gare.a if gare.has("a") else 0.), gare.p)
	# Le machiniste, assis contre le mur de la gare, sa lettre sur les genoux.
	var o := _pres_du_mur(gare.porte + Vector3(2.6, 0., -.6))
	_mort(o, (gare.p - o) * Vector3(1, 0, 1) * -1., 2, .85)
	_papier(o + Vector3.UP * (.03 + p.monde.neige(o.x, o.z) * .9) + (gare.p - o).normalized().cross(Vector3.UP) * .55, 3)
	# Deux qui sont partis à pied et se sont arrêtés sous un sapin, dos à dos.
	var r: Array = p.monde.c.routes[4][1]
	var m := Vector3(r[52][0] + 3.4, 0., r[52][1] + 2.)
	m.y = p.monde.sol(m.x, m.z)
	_mort(m, Vector3(.4, 0, 1), 0, 1.)
	_mort(m + Vector3(-.1, 0, -.62), Vector3(-.2, 0, -1), 3, 1.)
	_papier(m + Vector3(.72, .06 + p.monde.neige(m.x, m.z), .5), 4)
	var c: Array = p.grottes.plan.salles.cathedrale if p.grottes else [24., 48.]
	if p.grottes:
		var q := p.grottes.local_(c[0] + 2.6, c[1] - 1.4)
		_papier(q + Vector3.UP * .03, 5)
		_mort(q + Vector3(.7, 0, .3), Vector3(-1, 0, -.4), 1, .35)
const ANCIENS := ["L’ocre sur la porte,\nça part à la neige.", "Deux cuissots au col.\nAu matin, les os étaient nets.", "La bête ne descend plus.\nPorter la viande aux portes."]

func _pres_du_mur(o: Vector3) -> Vector3: return Vector3(o.x, P.monde.sol(o.x, o.z), o.z)

func _papier(o: Vector3, i: int) -> void:
	var d := preload("res://scripts/secte_decor.gd").new()
	d.s = P.secte
	var g := Node3D.new()
	add_child(g)
	g.global_position = o
	d._billet(g, Vector3.ZERO, o.x, i)

func _mort(o: Vector3, face: Vector3, variante: int, givre: float) -> void:
	var h := Humain.new(Color(.30, .33, .36), Color(0, 0, 0, 0), variante)
	add_child(h)
	h.global_position = o + Vector3.UP * (.02 + (P.monde.neige(o.x, o.z) * .5 if not Grottes.dans(o) else 0.))
	h.rotation.y = atan2(face.x, face.z)
	h.chevilles = false
	h.poings.l = .7
	h.poings.r = .7
	h.poser(0., .5, "", 0., 0., false)
	h.force_update_transform()
	# Assis par terre, genoux ramenés, bras serrés, la tête tombée sur la poitrine.
	var d := Vector3(0., .13, -.10) - h.p[h.id.pelvis]
	for i in range(h.id.pelvis, h.p.size()): h.p[i] += d
	h.figer()
	h.tourner("pelvis", Quaternion(Vector3.RIGHT, -.22))
	h.figer()
	h.tourner("spine_01", Quaternion(Vector3.RIGHT, .26))
	h.figer()
	h.tourner("spine_03", Quaternion(Vector3.RIGHT, .34) * Quaternion(Vector3.BACK, .06 * (variante - 1)))
	h.figer()
	for i in 2:
		var s := 1. - 2. * i
		var c: String = ["l", "r"][i]
		h.deux_os("thigh_" + c, "calf_" + c, "foot_" + c, Vector3(.15 * s, .10, .50 + .13 * float(i == variante % 2)), Vector3(.12 * s, 1., .5))
		h.figer()
		h.deux_os("upperarm_" + c, "lowerarm_" + c, "hand_" + c, h.p[h.id.spine_03] + Vector3(-.05 * s, -.20 - .05 * i, .26), Vector3(.9 * s, -.8, -.1))
		h.figer()
	h.tourner("head", Quaternion(Vector3.RIGHT, .52) * Quaternion(Vector3.BACK, .16 * (1. if variante % 2 else -1.)))
	h.ecrire()
	if not _givre:
		_givre = ShaderMaterial.new()
		_givre.shader = load("res://ombres/givre.gdshader")
	morts.append(h)
	if DisplayServer.get_name() == "headless": return
	for m in Outils.mailles(h.modele):
		m.material_overlay = _givre
		m.set_instance_shader_parameter("force", givre)
		m.visibility_range_end = 60.
