extends Node3D
## Pierriers : la roche nue des talus se délite. Chaque coulée part d'un bloc à demi enfoui
## et s'éparpille vers l'aval, du plus gros au plus petit. Même tirage chez tous les joueurs.
const PAS := 34.
const FAMILLES := ["rock_moss_set_01", "rock_moss_set_02", "rock_07", "rock_09", "namaqualand_boulder_06", "namaqualand_boulder_05"]
var nombre := 0
var places := []

func installer(m: Monde, li: Lieux) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 71207
	var formes := []
	for nom in FAMILLES:
		var o := Outils.modele(nom)
		for x in Outils.mailles(o):
			var a := x.mesh.get_aabb()
			formes.append({m = x.mesh, c = a.get_center(), t = maxf(a.size.x, a.size.z), mat = Outils.enneiger(x.mesh.surface_get_material(0), .75, false, Color(.80, .80, .82), true), f = null})
		o.free()
	var corps := StaticBody3D.new()
	corps.set_meta("matiere", "pierre")
	add_child(corps)
	var lots := {}
	var coulees := 0
	for essai in 14000:
		if coulees >= 900: break
		var x := r.randf_range(-203., 203.)
		var z := r.randf_range(-203., 203.)
		var p := m.pente(x, z)
		if p < .40 or p > 1.25 or not libre(m, li, x, z, 1.6): continue
		coulees += 1
		places.append(Vector3(x, m.sol(x, z), z))
		var aval := Vector2(m.sol(x - 1.2, z) - m.sol(x + 1.2, z), m.sol(x, z - 1.2) - m.sol(x, z + 1.2)).normalized()
		var cote := aval.orthogonal()
		var famille := r.randi_range(0, formes.size() - 1)
		var maitre := .8 + 2.3 * pow(r.randf(), 1.7)
		for k in r.randi_range(9, 24):
			var u := pow(r.randf(), 1.4)
			var taille := maitre if k == 0 else maitre * lerpf(.55, .13, sqrt(u)) * r.randf_range(.6, 1.2)
			if taille < .09: continue
			var o := Vector2(x, z) + aval * (u * 6.4 + maitre * .5 + r.randfn(0., .3)) + cote * r.randfn(0., .45 + u * 1.5) if k else Vector2(x, z)
			if not libre(m, li, o.x, o.y, taille * .5 + .25): continue
			var i := (famille + (r.randi_range(0, 2) if k < 4 else 0)) % formes.size()
			var q: Dictionary = formes[i]
			var e: float = taille / q.t
			var n := Vector3(m.sol(o.x - .4, o.y) - m.sol(o.x + .4, o.y), .8, m.sol(o.x, o.y - .4) - m.sol(o.x, o.y + .4)).normalized()
			var b := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-.35, .35))
			var pose := Vector3(o.x, m.sol(o.x, o.y) + m.neige(o.x, o.y) * .55 + taille * .17, o.y)
			var t := Transform3D(b.scaled(Vector3.ONE * e), pose) * Transform3D(Basis(), -q.c)
			var cle := Vector4i(floori(o.x / PAS), floori(o.y / PAS), i, int(taille > .45))
			if not lots.has(cle): lots[cle] = []
			lots[cle].append(t)
			nombre += 1
			if taille > .62:
				if not q.f: q.f = q.m.create_convex_shape(true, true)
				var s := CollisionShape3D.new()
				s.shape = q.f
				s.transform = t
				corps.add_child(s)
	for cle in lots:
		var g := MultiMesh.new()
		g.transform_format = MultiMesh.TRANSFORM_3D
		g.mesh = formes[cle.z].m
		g.instance_count = lots[cle].size()
		for i in g.instance_count: g.set_instance_transform(i, lots[cle][i])
		var a := MultiMeshInstance3D.new()
		a.multimesh = g
		a.layers = 2
		a.material_override = formes[cle.z].mat
		a.visibility_range_end = 105. if cle.w else 42.
		a.visibility_range_end_margin = 4.
		if not cle.w: a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.lod_bias = .8
		add_child(a)
	print("Pierriers : ", coulees, " coulées, ", nombre, " pierres")

func libre(m: Monde, li: Lieux, x: float, z: float, marge: float) -> bool:
	if maxf(absf(x), absf(z)) > 204.: return false
	var v := m.voie(x, z)
	return absf(v.x) > 3.6 + marge and v.y > .9 + marge and v.z > .8 + marge and li.libre(x, z, 1. + marge) and not m.falaises.bloque(x, z, .1)
