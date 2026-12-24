from ed import ed
ed('scripts/wendigo.gd',
('	var y:=partie.monde.sol(x,z)\n','	var y:=partie.monde.sol(x,z)+partie.monde.neige(x,z)*.62 # la neige tassée le porte : ses pieds restent visibles\n'))
ed('scripts/wendigo_corps.gd',
('func animer(dt: float) -> void:\n	if dt <= 0.: return\n','''static func _h21(x: float, z: float) -> float: # le même hasard que l'ombreur des arbres
	var h := ((int(x) & 0xFFFFFFFF) * 1597334677 + (int(z) & 0xFFFFFFFF) * 3812015801) & 0xFFFFFFFF
	h = ((h ^ (h >> 16)) * 2246822519) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 3266489917) & 0xFFFFFFFF
	return float(h ^ (h >> 16)) / 4294967296.

var _arbre_vu := Vector3.INF
var _pousse := Vector2.ZERO
func fut(h: float) -> Vector3: # les troncs sont courbes : où est l'écorce à cette hauteur
	if w.arbre != _arbre_vu:
		_arbre_vu = w.arbre
		_pousse = Vector2(_h21(w.arbre.x, w.arbre.z) - .5, _h21(w.arbre.z + 17., w.arbre.x + 17.) - .5)
	h = maxf(0., h)
	var k := .45 * smoothstep(.04, 3.8, h) + .053 * h + .27 * sin(h * .68) * smoothstep(0., 2., h)
	return w.arbre + Vector3(_pousse.x * k, 0., _pousse.y * k)

func animer(dt: float) -> void:
	if dt <= 0.: return
'''),
('		var axe := w.to_local(w.arbre)\n','		var bas_ := w.global_position.y - w.arbre.y\n'),
('			var but := Vector3(axe.x, o.y, axe.z) + r / l * (w.rayon_tronc + l - R0)\n','			var axe := w.to_local(fut(bas_ + o.y))\n			var but := Vector3(axe.x, o.y, axe.z) + r / l * (w.rayon_tronc + l - R0)\n'))
ed('outils/sauvage_film.gd',
('	w.global_position = Vector3(a.x, P.monde.sol(a.x, a.z), a.z)\n	w.rotation.y = c','	w.global_position = Vector3(a.x, w.sol(a.x, a.z), a.z)\n	w.rotation.y = c'),
('lerpf(w.global_position.y, P.monde.sol(a.x, a.z), 1. - exp(-dt * 14.))','lerpf(w.global_position.y, w.sol(a.x, a.z), 1. - exp(-dt * 14.))'),
('	t += dt\n	if cliches','	if fait.has("noir"): noir.color.a = 1.\n	t += dt\n	if cliches'))
ed('outils/fauve_film.gd',
('["debout", 4.9]','["debout", 4.0]'),('	P.ciel.heure = 16.75\n','	P.ciel.heure = 8.75\n'),('	P.ciel.heure = 17.2\n','	P.ciel.heure = 15.9\n'),
('		if fait.f > .66: noir.color.a = 1.; w.visible = false','		if fait.f > .64: fait["noir"] = true'),
('	if r > 2.7 and t > .35: avance(minf(6.3','	if r > 2.3 and t > .35: avance(minf(6.0'),('if r < 4.6 and une("frappe")','if r < 4.0 and une("frappe")'),
('''	var b: Vector3 = S[1][1]
	cap = atan2(S[1][0].x - b.x, S[1][0].z - b.z)
	poser(b - Vector3(sin(cap), 0, cos(cap)) * 7., cap)
	w.v = 7.''','''	var b: Vector3 = S[0][1]
	cap = atan2(S[0][0].x - b.x, S[0][0].z - b.z)
	poser(b - Vector3(sin(cap), 0, cos(cap)) * 3., cap)
	w.v = 7.'''),
('	P.ciel.heure = 17.35\n	var b','	P.ciel.heure = 9.1\n	var b'),
('	P.moi.global_position = sol(S[1][0])\n	fait["a"] = w.global_position\n','''	P.moi.global_position = sol(S[0][0])
	var f := Vector3(sin(cap), 0, cos(cap)) # le côté le plus dégagé
	var m := 1e9
	for s in [-1., 1.]:
		var nt := 0.
		for k in 9:
			var a := w.global_position + f * k * 2.4
			var q := a + f.cross(Vector3.UP) * s * 4.8
			nt += maxf(0., P.monde.sol(q.x, q.z) + .4 - P.monde.sol(a.x, a.z)) * 3. + R.arbres_sur(sol(q, 1.2), sol(a, .8), .6) * 2.
		if nt < m: m = nt; fait["cote"] = s
'''),
('	var cote := f.cross(Vector3.UP)\n	var p: Vector3 = fait.vise + cote * 4.6','	var cote: Vector3 = f.cross(Vector3.UP) * float(fait.cote)\n	var p: Vector3 = fait.vise + cote * 4.8'),
('	p.y = clampf(P.monde.sol(p.x, p.z) + 1., w.global_position.y + .9, w.global_position.y + 1.8)\n','	p.y = maxf(P.monde.sol(p.x, p.z) + P.monde.neige(p.x, p.z) + .55, w.global_position.y + 1.05)\n'))
