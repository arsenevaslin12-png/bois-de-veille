class_name Carnage
extends Node3D
## Ce que la bête laisse derrière elle : des carcasses ouvertes, une traînée, parfois une biche hissée dans un arbre.
## Les renards, les loups et les corneilles viennent finir. Les plus vieilles sont là avant toi, à moitié reprises par la neige.
const COTES := {cerf = [Vector3(.085, 1.02, .02), 1.25], biche = [Vector3(.085, 1.02, .02), 1.12], loup = [Vector3(0., .66, .10), .82], sanglier = [Vector3(0., .56, .10), .95], renard = [Vector3(.10, .42, .05), .45], lievre = [Vector3(0., .20, .02), .30]}
var P: Partie
var anciennes: Array[Bete] = []
var ouvertes := {}
var _os: Mesh
var _goutte := 0.
static var _mat_os: ShaderMaterial
static var _chairs := {}

func installer(p: Partie) -> void:
	P = p
	name = "Carnage"
func vider() -> void:
	for b in anciennes: if is_instance_valid(b): b.queue_free()
	anciennes = []
	ouvertes = {}

## Trois scènes anciennes, les mêmes pour tous, près des sentiers mais jamais dessus.
func debut() -> void:
	if P.arg.has("essai") and not P.arg.essai in ["gros_plans", "carnage", "vivante"]: return
	var r := RandomNumberGenerator.new()
	r.seed = 1224
	var faits := 0
	for q in [["cerf", false, 1, 80], ["biche", true, 2, 60], ["sanglier", false, 3, 96], ["biche", false, 6, 70]]:
		var route: Array = P.monde.c.routes[q[2]][1]
		for e in 60:
			var i: int = clampi(int(q[3]) + r.randi_range(-22, 22), 2, route.size() - 3)
			var o := Vector3(route[i][0] + r.randf_range(-7., 7.), 0., route[i][1] + r.randf_range(-7., 7.))
			o.y = P.monde.sol(o.x, o.z)
			var vo := P.monde.voie(o.x, o.z)
			if vo.w < .3 or P.monde.pente(o.x, o.z) > .4 or not P.lieux.libre(o.x, o.z, 12.): continue
			if q[1]:
				var gros := P.troncs(o, 7.).filter(func(a): return a.z > .19)
				if gros.is_empty(): continue
				_ancienne(q[0], o, r, gros[0])
			elif P.troncs(o, 1.5).is_empty(): _ancienne(q[0], o, r, Vector3.ZERO)
			else: continue
			faits += 1
			break

func _ancienne(genre: String, o: Vector3, r: RandomNumberGenerator, tronc: Vector3) -> void:
	var b := Bete.new(P, "cerf" if genre == "biche" else genre, o)
	b.biche = genre == "biche"
	add_child(b)
	b.rotation.y = r.randf() * TAU
	anciennes.append(b)
	b.tomber(Vector3(r.randf_range(-1., 1.), 0., 1.), o + Vector3(.2, .8, 0.))
	b.vide = true
	for m in Outils.mailles(b): m.visibility_range_end = minf(70., m.visibility_range_end) if m.visibility_range_end > 0. else 70.
	await get_tree().create_timer(2.2).timeout
	if not is_instance_valid(b): return
	ouvrir(b, .8)
	if tronc != Vector3.ZERO: hisser(b, tronc)
	else: _souiller(b.lieu(), 1.6, 9, r.randi())

func _souiller(o: Vector3, rayon: float, n: int, graine: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = graine
	for i in n:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * rayon
		Effets.tache(P, o + Vector3(sin(a) * d, 0, cos(a) * d), r.randf_range(.12, .5) * (1.2 - d / rayon * .7), 0., 1e9)

static func _chair_de(espece: String) -> ShaderMaterial:
	if not _chairs.has(espece):
		var s := ShaderMaterial.new()
		s.shader = load("res://ombres/entrailles.gdshader")
		var c: Array = COTES[espece]
		s.set_shader_parameter("centre", c[0] as Vector3 + Vector3(0, -.10, -.04) * float(c[1]))
		s.set_shader_parameter("rayon", .26 * float(c[1]))
		_chairs[espece] = s
	return _chairs[espece]

## Le flanc ouvert : la chair, puis les côtes qui dépassent.
func ouvrir(b: Bete, force := 1.) -> void:
	if ouvertes.has(b) or not is_instance_valid(b): return
	ouvertes[b] = true
	if DisplayServer.get_name() == "headless": return
	var espece := "biche" if b.biche else b.espece
	var c: Array = COTES[espece]
	for m in Outils.mailles(b.modele):
		if m.name.begins_with("Pelage"): m.set_instance_shader_parameter("plaie", Vector4(c[0].x, c[0].y - .10 * c[1], c[0].z - .04 * c[1], .26 * c[1]))
	var peau: MeshInstance3D = b.modele.find_child("Pelage", true, false)
	if peau:
		var x := MeshInstance3D.new()
		x.name = "Plaie"
		x.mesh = peau.mesh
		x.skin = peau.skin
		x.material_override = _chair_de(espece)
		x.visibility_range_end = 40.
		peau.get_parent().add_child(x)
		x.transform = peau.transform
		x.skeleton = x.get_path_to(b.sk)
	if not _os:
		var f := FileAccess.open("res://carte/grotte_os.bin", FileAccess.READ)
		_os = P.grottes._mailles(f, f.get_32())[1]
		_mat_os = ShaderMaterial.new()
		_mat_os.shader = load("res://ombres/os.gdshader")
		_mat_os.set_shader_parameter("teinte", Vector3(.55, .42, .32))
		_mat_os.set_shader_parameter("sang", .9)
	var thorax: int = b.chute.thorax if b.chute else 0
	var a := BoneAttachment3D.new()
	b.sk.add_child(a)
	a.bone_idx = thorax
	var repos: Transform3D = b.chute.repos * b.sk.get_bone_global_rest(thorax)
	var r := RandomNumberGenerator.new()
	r.seed = int(b.maison.x * 10.)
	for cote in [-1., 1.]:
		for i in 6:
			if r.randf() < .18: continue
			var n := MeshInstance3D.new()
			n.mesh = _os
			n.material_override = _mat_os
			a.add_child(n)
			var o: Vector3 = (c[0] as Vector3) + Vector3(.035 * cote, .05, .17 - .068 * i) * float(c[1])
			var ba := Basis(Vector3.UP, PI * .5 * cote + r.randfn(0., .10)) * Basis(Vector3.RIGHT, .55 + r.randfn(0., .12)) * Basis(Vector3.BACK, r.randfn(0., .10))
			n.transform = repos.affine_inverse() * Transform3D(ba.scaled(Vector3.ONE * float(c[1]) * r.randf_range(1.14, 1.42) * lerpf(.8, 1., force)), o)
			n.visibility_range_end = 45.

## Il garde ses proies hors de portée des loups : tête en bas, à quatre mètres, contre un tronc.
func hisser(b: Bete, tronc: Vector3) -> void:
	var pied := Vector3(tronc.x, P.monde.sol(tronc.x, tronc.y), tronc.y)
	var vers := (b.global_position - pied) * Vector3(1, 0, 1)
	vers = vers.normalized() if vers.length() > .1 else Vector3.BACK
	var w := P.wendigo
	var ancien: Vector3 = w.arbre
	w.arbre = pied
	var h := 4.3
	var axe: Vector3 = w.corps3d.fut(h) + Vector3.UP * h
	w.arbre = ancien
	var centre: Vector3 = b.modele.transform * (b.chute.centre as Vector3)
	# Le corps couché sur le flanc se dresse le long de l'arbre, la croupe en haut.
	var ba := Basis.looking_at(-vers, Vector3.UP) * Basis(Vector3.RIGHT, PI * .5)
	b.global_transform = Transform3D(ba, axe + vers * (tronc.z + .20) - ba * centre)
	b.set_meta("hissee", pied + vers * (tronc.z + .3))
	_souiller(pied + vers * (tronc.z + .35), .9, 12, int(tronc.x * 7.))
	var corde := Outils.modele("inter_corde") if false else null
	if corde: add_child(corde)

@rpc("authority", "call_local", "reliable")
func _depouiller(i: int, hisse: bool, tronc: Vector3) -> void:
	if i < 0 or i >= P.betes.size(): return
	var b := P.betes[i]
	ouvrir(b)
	_souiller(b.lieu(), 1.3, 8, i * 13 + P.jour)
	if hisse: hisser(b, tronc)
func depouiller(b: Bete) -> void: # hôte, après son repas
	var i := P.betes.find(b)
	if i < 0: return
	var gros := P.troncs(b.lieu(), 6.).filter(func(a): return a.z > .19)
	var hisse: bool = gros.size() > 0 and b.espece == "cerf" and P.wendigo.corps3d.hasard.randf() < .5
	if P.en_ligne(): _depouiller.rpc(i, hisse, gros[0] if hisse else Vector3.ZERO)
	else: _depouiller(i, hisse, gros[0] if hisse else Vector3.ZERO)

func actualiser(dt: float) -> void:
	_goutte -= dt
	if _goutte > 0. or not P.moi: return
	_goutte = randf_range(.5, 1.6)
	for b in ouvertes:
		if is_instance_valid(b) and b.has_meta("hissee") and P.moi.global_position.distance_to(b.global_position) < 22.:
			var o: Vector3 = b.get_meta("hissee")
			Effets._gouttes(P, o + Vector3.UP * 3.0, Vector3.DOWN, 1, .3)
			Sons.jouer("goutte", o, -17., .8, 9.)
