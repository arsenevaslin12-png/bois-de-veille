extends "res://outils/sauvage_film.gd"
## « Fauve » : les nouveaux mouvements, filmés dans le jeu. Aucune image retouchée.
var gens := []
var virage := []

func _ready() -> void:
	PLANS = [["aube", 5.6], ["torrent", 4.6], ["harde", 5.2], ["camp", 5.4], ["veille", 15.9], ["griffe", 4.6], ["virage", 5.2], ["guet", 10.4], ["debout", 4.0], ["titre", 2.6]]
	ouvertures = ["aube", "guet"]
	await super()
func _ready_univers() -> void: await super._ready()

func _pose_aube() -> void:
	P.ciel.heure = 8.35
	P.foret.attente = 0.
	P.moi.global_position = sol(S[1][0])
func _plan_aube(_dt: float) -> void:
	if P.foret.front > -1e5 and une("front"): P.foret.front = Vector2(S[1][0].x, S[1][0].z).dot(P.foret.sens) - 30.
	P.foret.force = 1.1
	var a: Vector3 = S[1][0]
	var b: Vector3 = S[1][1]
	voir(sol(a, 1.25 + t * .12) + (b - a).normalized() * t * .42 + bouge(), sol(b, 4.4) + bouge(2.), 50.)

func _pose_torrent() -> void:
	P.ciel.heure = 9.6
	var mieux := 1e9
	var h := RandomNumberGenerator.new()
	h.seed = 3
	for i in 5000: # un bief dégagé, vu dans l'axe du courant
		var a := Vector3(h.randf_range(-170., 170.), 0, h.randf_range(-170., 170.))
		if P.monde.voie(a.x, a.z).z > .25: continue
		for k in 8:
			var d := Vector3.BACK.rotated(Vector3.UP, k * TAU / 8.)
			var n1 := 0.
			for s in 7:
				var q := a + d * (2.5 + s * 2.)
				n1 += P.monde.voie(q.x, q.z).z
			var c := a - d * 1.5
			var nt: float = n1 + R.arbres_sur(sol(c, 1.3), sol(a + d * 12., 1.), .9) * 4. + absf(P.monde.sol(a.x + d.x * 12., a.z + d.z * 12.) - P.monde.sol(a.x, a.z)) * .8
			if nt < mieux: mieux = nt; fait["a"] = a; fait["d"] = d
	print("TORRENT ", fait.a, " ", mieux)
	P.moi.global_position = sol(fait.a)
func _plan_torrent(_dt: float) -> void:
	var a: Vector3 = fait.a
	var d: Vector3 = fait.d
	voir(sol(a - d * (1.2 - t * .28), 1.05) + bouge(), sol(a + d * 9., .3), 46.)

func _pose_camp() -> void:
	P.ciel.heure = 15.9
	var f: Dictionary = P.lieux.foyers[0]
	for x in P.lieux.foyers: if x.pos.distance_to(P.lieux.L.camp.p) < f.pos.distance_to(P.lieux.L.camp.p): f = x
	f.feu = 900.
	fait["feu"] = f.pos
	var m := 1e9
	for i in 24:
		var q := sol(f.pos + Vector3.BACK.rotated(Vector3.UP, i * TAU / 24.) * 5.2, 1.45)
		var nt: float = R.arbres_sur(q, f.pos, .6) * 3. + absf(q.y - 1.45 - f.pos.y) * 2. + (6. if P.monde.interdit(q.x, q.z, .4) else 0.) + (0. if P.lieux.libre(q.x, q.z, 1.) else 1.5)
		if nt < m: m = nt; fait["cam"] = q
	var v: Vector3 = fait.cam - f.pos
	for i in 3:
		var h := Humain.new([Color(.62, .30, .20), Color(.30, .40, .34), Color(.55, .47, .30)][i], Color(0, 0, 0, 0), i)
		P.add_child(h)
		var a: float = atan2(v.x, v.z) + [1.35, -1.25, 2.75][i]
		h.position = sol(f.pos + Vector3(sin(a), 0, cos(a)) * [1.45, 1.5, 1.75][i], -.05)
		h.rotation.y = atan2(f.pos.x - h.position.x, f.pos.z - h.position.z) + [.12, -.18, .1][i]
		h.exterieur.manie = ["pieds", "derriere", "epaules"][i]
		h.exterieur.manie_t = [-.3, -1.6, -2.4][i]
		gens.append(h)
	P.moi.global_position = sol(fait.cam)
func _plan_camp(dt: float) -> void:
	for i in gens.size():
		var h: Humain = gens[i]
		if h.exterieur.manie == "" and une("m%d" % i):
			h.exterieur.manie = ["nuque", "etire", "poids"][i]
			h.exterieur.manie_t = 0.
		h.poser(0., dt)
		h.ecrire()
	var c: Vector3 = fait.cam
	voir(c.lerp(fait.feu + Vector3.UP * 1.2, .05 + t * .018) + bouge(), fait.feu + Vector3.UP * 1.0, 46.)

func _vers(a: Vector3, dt: float, k := 2.6) -> void:
	w.tourner_vers(a, dt, k)
	w.tourne_n = 2

func _pose_veille() -> void: # un seul plan, sans coupe : tous les passages d'un geste à l'autre
	for h in gens: h.queue_free()
	gens.clear()
	P.ciel.heure = 8.75
	var b: Vector3 = S[0][1]
	cap = atan2(S[0][0].x - b.x, S[0][0].z - b.z)
	poser(b, cap + 1.9)
	P.moi.global_position = sol(S[0][0])
	w.corps3d.vu.clear()
	w.tourne_v = 0.
func _plan_veille(dt: float) -> void:
	var c := cam.global_position
	var d: Vector3 = (S[0][0] - S[0][1]).normalized()
	if t > .3 and une("ecoute"): w.corps3d.faire("ecoute", .3)
	if t > 4.0 and t < 5.9: _vers(w.global_position + d * 5., dt, 2.0)
	w.leve = move_toward(w.leve, 1. if t > 6.0 and t < 12.2 else 0., dt * (.75 if t < 9. else 1.7))
	if t > 7.7 and une("craque"): w.corps3d.faire("craque", .3)
	if t > 9.15 and une("os"): Sons.jouer("os", w.corps3d.bouche(), 0., .8, 40.)
	if t > 10.6 and une("cri"):
		w.corps3d.faire("cri_b", .2)
		Sons.jouer("bete_cri", w.corps3d.bouche(), 5., .78, 120.)
	w.ouv = 1. if t > 11. and t < 12. else 0.
	if t > 13.35 and une("elan"):
		w.corps3d.faire("elan", .14)
		P.neige.kick(w.global_position + Vector3.UP * .2, w.global_basis.z * -2.5 + Vector3.UP * 2., 30)
	var v := 0. if t < 13.68 else lerpf(3.2, 8.2, smoothstep(13.7, 14.9, t))
	if t > 13.7:
		_vers(w.global_position + (d + d.cross(Vector3.UP) * .42) * 6., dt, 2.4)
	avance(v, dt)
	w.regard = c if t > 4.2 else sol(S[0][1]) + Vector3(9, 1, 2)
	for q in [1.2, 2.6, 5.4, 9.8]: if t > q and une("s%s" % q): Sons.jouer("bete_souffle", w.corps3d.bouche(), -10., 1.5, 30.)
	var a := lerpf(-.42, .30, smoothstep(0., 13., t))
	var p := sol(S[0][1] + d.rotated(Vector3.UP, a) * lerpf(5.9, 4.7, smoothstep(0., 11., t)), 1.35)
	p.y = clampf(p.y, w.global_position.y + 1.0 if t < 13. else -1e3, w.global_position.y + 1.9 if t < 13. else 1e3)
	if une("cible"): fait["vise"] = w.global_position + Vector3.UP * 1.
	fait.vise = (fait.vise as Vector3).lerp(w.global_position + Vector3.UP * lerpf(.95, 1.55, smoothstep(.2, 1., w.leve)), 1. - exp(-dt * (3. if t < 13. else 9.)))
	voir(p + bouge(), fait.vise, 44.)

func _pose_griffe() -> void:
	_tronc_pose(17.3)
	w.leve = 1.
	var v := Vector3(sin(cap), 0, cos(cap))
	w.global_position = sol(arbre_a.pied - v * (float(arbre_a.rayon) + 1.25), -.05)
	w.corps3d.jouer("repos", 0.)
	for i in 8: w.animer(.04)
	w.corps3d.vu.clear()
func _plan_griffe(_dt: float) -> void:
	if t > .35 and une("g"): w.corps3d.faire("gratte", .25)
	for q in [.95, 1.45, 1.95, 2.45]:
		if t > q and une("b%s" % q):
			Sons.jouer("branche", arbre_a.pied + Vector3.UP * 1.8, -1., .85, 40.)
			Effets.gerbe(P, arbre_a.pied + Vector3.UP * (2.0 - (q - .95) * .2) - Vector3(sin(cap), 0, cos(cap)) * float(arbre_a.rayon), Vector3.UP, "neige", .5)
			if q == 1.45: P.foret.tomber(arbre_a.pied + Vector3.UP * 5.)
	var c: Vector3 = arbre_a.pied - Vector3(sin(cap), 0, cos(cap)) * .8
	if une("vue"):
		var m := 1e9
		for i in 24:
			var q := Vector3.BACK.rotated(Vector3.UP, i * TAU / 24.)
			var a := sol(c + q * 4.4, 1.5)
			var nt: float = absf(absf(angle_difference(i * TAU / 24., cap)) - 1.5) * 1.6 + R.arbres_sur(a, c, .5) * 3. + (4. if P.monde.interdit(a.x, a.z, .5) else 0.) + absf(a.y - 1.5 - arbre_a.pied.y) * 1.2
			if nt < m: m = nt; fait["d"] = q
	voir(sol(c + (fait.d as Vector3) * (4.4 - t * .12), 1.45) + bouge(), c + Vector3.UP * 1.65, 46.)

func _pose_virage() -> void:
	P.ciel.heure = 9.1
	var b: Vector3 = S[0][1]
	cap = atan2(S[0][0].x - b.x, S[0][0].z - b.z)
	poser(b - Vector3(sin(cap), 0, cos(cap)) * 3., cap)
	w.v = 7.
	w.corps3d.vu.clear()
	w.tourne_v = 0.
	P.moi.global_position = sol(S[0][0])
	var f := Vector3(sin(cap), 0, cos(cap)) # le côté le plus dégagé
	var m := 1e9
	for s in [-1., 1.]:
		var nt := 0.
		for k in 9:
			var a := w.global_position + f * k * 2.4
			var q: Vector3 = a + f.cross(Vector3.UP) * float(s) * 4.8
			nt += maxf(0., P.monde.sol(q.x, q.z) + .4 - P.monde.sol(a.x, a.z)) * 3. + R.arbres_sur(sol(q, 1.2), sol(a, .8), .6) * 2.
		if nt < m: m = nt; fait["cote"] = s
	Sons.jouer("bete_grogne", w.global_position, 3., .8, 90.)
func _plan_virage(dt: float) -> void:
	# il slalome, coupe, freine des quatre pattes et se retourne vers la caméra
	var f := Vector3(sin(cap), 0, cos(cap))
	var fin := t > 2.75
	if not fin: _vers(w.global_position + f.rotated(Vector3.UP, .95 * sin(t * 2.5)) * 6., dt, 3.4)
	elif t > 3.9: _vers(cam.global_position, dt, 2.2)
	avance(7.6 if t < 2.3 else lerpf(w.v, 0., 1. - exp(-dt * 4.6)), dt)
	w.vit = 7. if t < 2.3 else 0.
	if t > 2.42 and une("neige"): P.neige.kick(w.global_transform * Vector3(0, .15, 1.1), w.global_basis.z * 3.5 + Vector3.UP * 2.4, 60)
	w.regard = cam.global_position if t > 3.6 else w.global_position + f * 9. + Vector3.UP
	if une("cible"): fait["vise"] = w.global_position + Vector3.UP
	fait.vise = (fait.vise as Vector3).lerp(w.global_position + w.global_basis.z * .6 + Vector3.UP * .9, 1. - exp(-dt * 10.))
	var cote: Vector3 = f.cross(Vector3.UP) * float(fait.cote)
	var p: Vector3 = fait.vise + cote * 4.8 + f * lerpf(1.2, 2.6, smoothstep(0., 3., t))
	p.y = maxf(P.monde.sol(p.x, p.z) + P.monde.neige(p.x, p.z) + 1.0, w.global_position.y + 1.75)
	if une("cam"): cam.global_position = p
	voir(cam.global_position.lerp(p, 1. - exp(-dt * 6.)) + bouge(1.), fait.vise, 46.)

func _pose_guet() -> void:
	_tronc_pose(19.4)
	w.leve = 1.
	w.cote = 1.
	P.moi.cam.current = true
	P.moi.lampe_on = true
	w.visible = false
	w.corps3d.vu.clear()
func _plan_guet(dt: float) -> void:
	var pied: Vector3 = arbre_a.pied
	var cote := Basis(Vector3.UP, cap) * Vector3.RIGHT
	if t < .05: P.moi.rotation.y = atan2(-(pied - P.moi.global_position).x, -(pied - P.moi.global_position).z) + .5
	# en haut à droite, puis plus rien, puis en bas à gauche
	var ou := pied + cote * lerpf(1.6, .8, smoothstep(0., 2.2, t)) + Vector3.UP * 1.95
	if t > 4.3: ou = pied + Vector3.UP * 1.7
	if t > 6.3: ou = pied - cote * .55 + Vector3.UP * 1.15
	_moi(ou, dt, 2.4)
	w.regard = P.moi.tete.global_position
	if t > .2 and une("a"):
		w.visible = true
		w.etat = "epie"
		w.corps3d.faire("epie_entre", 0.)
		Sons.jouer("bois", pied + Vector3.UP * 1.6, -14., .8, 20.)
	if t > 4.1 and une("b"):
		w.corps3d.faire("epie_sort", .1)
		Sons.jouer("bete_souffle", pied + Vector3.UP * 2., -5., 1., 40.)
	if t > 4.85 and une("c"):
		w.cote = -1.
		w.corps3d.faire("epieb_entre_d", .3)
	if t > 9.1 and une("d"):
		w.corps3d.faire("epieb_sort_d", .1)
		Sons.jouer("bete_grogne", pied + Vector3.UP, -3., .7, 40.)
	if t > 9.85: w.visible = false

func _pose_debout() -> void:
	P.ciel.heure = 20.
	var b: Vector3 = S[0][1]
	var a: Vector3 = S[0][0]
	cap = atan2(a.x - b.x, a.z - b.z)
	poser(b - Vector3(sin(cap), 0, cos(cap)) * 3., cap)
	w.leve = 1.
	w.corps3d.jouer("repos", 0.)
	for i in 8: w.animer(.04)
	w.corps3d.vu.clear()
	P.moi.global_position = sol(a, .02)
	P.moi.rotation.y = cap
	P.moi.cam.current = true
	P.moi.lampe_on = true
	Sons.jouer("bete_cri", w.global_position, 6., .74, 130.)
func _plan_debout(dt: float) -> void:
	w.leve = 1.
	var r := Vector2(w.global_position.x - P.moi.global_position.x, w.global_position.z - P.moi.global_position.z).length()
	w.ouv = .8
	if r > 2.3 and t > .35: avance(minf(6.0, w.v + dt * 7.), dt)
	else: avance(lerpf(w.v, 0., 1. - exp(-dt * 9.)), dt)
	if r < 4.0 and une("frappe"): w.corps3d.faire("frappe_b", .16)
	w.regard = P.moi.tete.global_position
	P.moi.lampe_on = not (t > 1.0 and t < 1.07 or t > 1.25 and t < 1.29)
	_moi(w.global_position + Vector3.UP * lerpf(1.6, 2.1, smoothstep(9., 3., r)), dt, 6.)
	if fait.has("frappe"):
		fait["f"] = float(fait.get("f", 0.)) + dt
		if fait.f > .60 and une("coup"): Sons.jouer("choc_mou", P.moi.tete.global_position, 9., .7, 40.)
		if fait.f > .64: fait["noir"] = true
