extends Node
## « Sauvage » : la forêt, la bête et le dessous de la vallée, filmés dans le jeu. Son du jeu.
var PLANS := [["rafale", 5.4], ["harde", 5.4], ["flaire", 6.0], ["piste", 4.6], ["course", 3.6], ["epie", 8.6], ["grimpe", 5.0], ["saut", 3.4], ["glace", 4.2], ["cathedrale", 4.8], ["boyau", 7.4], ["titre", 2.6]]
var P: Partie
var R
var n := -1
var t := 0.
var pret := false
var w: Wendigo
var g: Grottes
var cam: Camera3D
var S := []
var arbre_a := {}
var harde: Array[Bete] = []
var noir := ColorRect.new()
var titre := Label.new()
var fait := {}
var seuls := []
var cap := 0.
var o := Vector3.ZERO
var cliches := false
var ouvertures := ["rafale", "glace"]

func _ready() -> void:
	process_priority = 90
	seed(12)
	P.interface.fige = true
	await get_tree().process_frame
	P.seul()
	for i in 20: await get_tree().process_frame
	P.set_process(false)
	P.interface.qualite = 3
	P.interface.regler()
	P.ciel.env.ssao_enabled = true
	P.interface.visible = false
	P.interface.mouvement = .15
	P.interface.grain = .30
	P.interface.teinte = .45
	P.moi.invul = 1e7
	P.moi.set_physics_process(false)
	P.ciel.vitesse = 0.
	P.get_node("Ambiance").set_process(false)
	cliches = P.arg.has("cliches")
	R = load("res://outils/recit_film.gd").new()
	R.P = P
	w = P.wendigo
	g = P.grottes
	cam = P.cam
	S = [R.clairiere(15., 5, 2.4, 1.5, .5), R.clairiere(20., 31, 2.6, 1.4, .5)]
	arbre_a = _tronc(4.3)
	print("LIEUX ", S, " ", arbre_a)
	for b in P.betes:
		if b.espece == "cerf" and harde.size() < 3: harde.append(b)
		else: b.visible = false
	var toile := CanvasLayer.new()
	toile.layer = 40
	add_child(toile)
	noir.color = Color.BLACK
	noir.size = get_viewport().get_visible_rect().size
	toile.add_child(noir)
	titre.text = "BOIS DE VEILLE"
	titre.add_theme_font_override("font", P.interface.police)
	titre.add_theme_font_size_override("font_size", 104)
	titre.size = noir.size
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titre.modulate.a = 0.
	toile.add_child(titre)
	seuls = P.arg.plans.split(",") if P.arg.has("plans") else []
	_suivant()
	pret = true

func sol(a: Vector3, h := 0.) -> Vector3: return Vector3(a.x, P.monde.sol(a.x, a.z) + P.monde.neige(a.x, a.z) * .5 + h, a.z)

func _tronc(dist: float) -> Dictionary: # un gros tronc bien visible depuis un point dégagé
	var h := RandomNumberGenerator.new()
	h.seed = 8
	var mieux := {}
	var note := -INF
	for e in 9000:
		var a := Vector3(h.randf_range(-160., 160.), 0, h.randf_range(-160., 160.))
		if P.monde.interdit(a.x, a.z, 1.2) or P.monde.pente(a.x, a.z) > .28 or not P.lieux.libre(a.x, a.z, 6.) or P.monde.neige(a.x, a.z) < .1: continue
		for q in P.troncs(a, dist + 1.):
			var d := Vector2(q.x - a.x, q.y - a.z).length()
			if q.z < .20 or absf(d - dist) > .8 or P.monde.pente(q.x, q.y) > .3: continue
			var b := sol(Vector3(q.x, 0, q.y))
			var v := (b - a) * Vector3(1, 0, 1)
			var derriere := sol(b + v.normalized() * (q.z + .55))
			if P.monde.interdit(derriere.x, derriere.z, .6) or absf(derriere.y - b.y) > .35 or absf(P.monde.sol(a.x, a.z) - b.y) > 1.: continue
			if R.arbres_sur(a, a + v * .86, 1.1) > 0 or R.couvert_par_sol(sol(a, 1.4), b + Vector3.UP * .35): continue
			var x: float = q.z * 12. + minf(R.arbres_sur(b, b + v.normalized() * 30., 9.), 22.) * .3
			if x > note: note = x; mieux = {vu = sol(a), pied = Vector3(q.x, P.monde.sol(q.x, q.y), q.y), rayon = q.z, place = derriere}
	return mieux

func une(k: String) -> bool:
	if fait.has(k): return false
	fait[k] = true
	return true
func voir(a: Vector3, b: Vector3, champ := 40.) -> void:
	cam.current = true
	P.moi.visible = false
	cam.global_position = a
	cam.look_at(b)
	cam.fov = champ
func bouge(k := 1.) -> Vector3: return Vector3(sin(t * 1.3) + .4 * sin(t * 3.1), sin(t * 1.7) + .3 * sin(t * 4.3), cos(t * 1.1)) * .012 * k
func poser(a: Vector3, c: float) -> void:
	w.global_position = Vector3(a.x, w.sol(a.x, a.z), a.z)
	w.rotation.y = c
	w.visible = true
	w.etat = "film"
	w.v = 0.
	w.leve = 0.
	w.hauteur = 0.
	w.bas = false
	w.nez = false
	w.en_l_air = false
	w.regard = Vector3.ZERO
	w.corps3d.geste = ""
	w.corps3d.jouer("attend", 0.)
	for i in 20: w.animer(.05)
func avance(v: float, dt: float) -> void:
	w.v = v
	var a := w.global_position + w.global_basis.z * v * dt
	w.global_position = Vector3(a.x, lerpf(w.global_position.y, w.sol(a.x, a.z), 1. - exp(-dt * 14.)), a.z)

func _suivant() -> void:
	n += 1
	while n < PLANS.size() and seuls.size() and PLANS[n][0] not in seuls: n += 1
	t = 0.
	fait.clear()
	if n >= PLANS.size():
		print("FIN")
		get_tree().quit()
		return
	print("PLAN ", PLANS[n][0], " image ", Engine.get_frames_drawn())
	for b in harde: b.visible = false
	w.visible = false
	P.moi.lampe_on = false
	P.moi.accroupi = false
	P.moi.visible = true
	call("_pose_" + PLANS[n][0])
	P.monde.suivre(cam.global_position if cam.current else P.moi.global_position)

func _process(dt: float) -> void:
	if not pret or n >= PLANS.size(): return
	var duree: float = PLANS[n][1]
	call("_plan_" + PLANS[n][0], dt)
	P.lieux.maj(P.ciel.nuit(), dt)
	P.vivants.actualiser(dt)
	P.grottes.actualiser(dt)
	P.foret.actualiser(dt)
	P.monde.suivre(cam.global_position if cam.current else P.moi.global_position)
	if w.visible: w.animer(dt)
	noir.color.a = maxf(1. - t / .22, 0.) if PLANS[n][0] in ouvertures else 1. if PLANS[n][0] == "titre" else 0.
	if PLANS[n][0] == "boyau": noir.color.a = smoothstep(duree - .12, duree - .04, t)
	if fait.has("noir"): noir.color.a = 1.
	t += dt
	if cliches and int(t * 1.6) != int((t - dt) * 1.6):
		get_viewport().get_texture().get_image().save_jpg("%s/%s-%d.jpg" % [P.arg.sortie, PLANS[n][0], int(t * 1.6)], .9)
	if t >= duree: _suivant()

# ---------- la forêt
func _pose_rafale() -> void:
	P.ciel.heure = 10.1
	P.foret.attente = 0.
	P.moi.global_position = sol(S[1][0])
	P.foret.r.seed = 4
func _plan_rafale(_dt: float) -> void:
	if P.foret.front > -1e5 and une("front"): P.foret.front = Vector2(S[1][0].x, S[1][0].z).dot(P.foret.sens) - 34.
	P.foret.force = 1.25
	var a: Vector3 = S[1][0]
	var b: Vector3 = S[1][1]
	voir(sol(a, 1.5) + (b - a).normalized() * t * .35 + bouge(), sol(b, 5.2) + bouge(2.), 52.)

func _pose_harde() -> void:
	P.ciel.heure = 9.2
	var b: Vector3 = S[0][1]
	cap = atan2(S[0][0].x - b.x, S[0][0].z - b.z)
	for i in harde.size():
		var c := harde[i]
		c.visible = true
		c.repos = false
		c.global_position = sol(b + Vector3([0., 2.6, -2.9][i], 0, [0., 1.7, 2.2][i]).rotated(Vector3.UP, cap))
		c.rotation.y = cap + [1.3, 1.9, .9][i]
		c.etat = "broute"
		c.t = 9.
		c.v = 0.
		c.chef = harde[0] if i else null
		c.sursaut = {}
	P.moi.global_position = sol(S[0][0])
func _plan_harde(dt: float) -> void:
	for c in harde:
		c.activite(9., 9.)
		if t < 2.2: c.t = 9.; c.vit = 0.
		else: c.penser(dt)
		c.bouger(dt)
	if t > 2.2 and une("alerte"):
		harde[0].signaler(sol(S[0][1]) + Vector3(-12, 0, -3).rotated(Vector3.UP, cap), true)
		Sons.jouer("branche", S[0][1] + Vector3(-12, 1, 0), 2., .8, 80.)
	var c := (harde[0].global_position + harde[1].global_position + harde[2].global_position) / 3.
	voir(sol(S[0][0], 1.25) + (S[0][1] - S[0][0]).normalized() * 5.5 + bouge(), c.lerp(sol(S[0][1]), .3) + Vector3.UP * .8, 40.)

# ---------- la bête
func _pose_flaire() -> void:
	P.ciel.heure = 16.9
	var b: Vector3 = S[0][1]
	cap = atan2(S[0][0].x - b.x, S[0][0].z - b.z)
	poser(b, cap - .75)
	w.leve = 1.
	w.corps3d.jouer("repos", 0.)
	for i in 10: w.animer(.05)
	P.moi.global_position = sol(S[0][0])
func _plan_flaire(_dt: float) -> void:
	w.leve = 1.
	if t > .5 and une("nez"): w.corps3d.faire("flaire", .4)
	for q in [1.55, 1.78, 1.97, 3.0, 3.2, 4.12]: if t > q and une("s%s" % q): Sons.jouer("bete_souffle", w.corps3d.bouche(), -13., 2.1, 30.)
	var d: Vector3 = (S[0][0] - S[0][1]).normalized()
	var a := sol(S[0][1] + d * (5.4 - t * .16), 1.75)
	voir(a + bouge(), w.global_position + Vector3.UP * (2.0 + .1 * smoothstep(1., 2., t)), 36.)

func _pose_piste() -> void:
	P.ciel.heure = 17.35
	var b: Vector3 = S[1][1]
	cap = atan2(S[1][0].x - b.x, S[1][0].z - b.z)
	poser(b + Vector3(sin(cap), 0, cos(cap)) * 4., cap + .35)
	w.nez = true
	P.moi.global_position = sol(S[1][0])
	for i in 7: P.neige.add_footprint(sol(w.global_position + w.global_basis.z * (1.2 + i * .72)) + w.global_basis.x * (.12 if i % 2 else -.12), w.rotation.y, .07, .16, .3)
func _plan_piste(dt: float) -> void:
	w.nez = true
	avance(1.15, dt)
	for q in [.6, 1.2, 1.9, 2.6, 3.4]: if t > q and une("s%s" % q): Sons.jouer("bete_souffle", w.corps3d.bouche(), -11., 1.8, 30.)
	var c := w.global_position + w.global_basis.z * .9
	var d := (w.global_basis.z * 1.3 + w.global_basis.x * 1.).normalized()
	var a := sol(c + d * 3.9, .62)
	a.y = clampf(a.y, w.global_position.y + .35, w.global_position.y + 1.15)
	voir(a + bouge(), c + Vector3.UP * .62, 38.)

func _pose_course() -> void:
	P.ciel.heure = 17.5
	var a: Vector3 = S[1][0]
	var b: Vector3 = S[1][1]
	cap = atan2(a.x - b.x, a.z - b.z)
	poser(b - Vector3(sin(cap), 0, cos(cap)) * 5., cap)
	P.moi.global_position = sol(a)
	Sons.jouer("bete_cri", w.global_position, 5., .72, 130.)
func _plan_course(dt: float) -> void:
	avance(lerpf(4., 8.4, smoothstep(0., .8, t)), dt)
	w.ouv = .7
	var d := (w.global_basis.x * 1. + w.global_basis.z * lerpf(.55, -.2, t / 3.6)).normalized()
	var a := w.global_position + d * 4.4
	voir(Vector3(a.x, clampf(P.monde.sol(a.x, a.z) + .5, w.global_position.y + .5, w.global_position.y + 1.5), a.z) + bouge(3.), w.global_position + w.global_basis.z * .5 + Vector3.UP * .95, 48.)

func _tronc_pose(nuit: float) -> void:
	P.ciel.heure = nuit
	w.arbre = arbre_a.pied
	w.rayon_tronc = arbre_a.rayon
	var v: Vector3 = arbre_a.vu - arbre_a.pied
	cap = atan2(v.x, v.z)
	poser(arbre_a.place, cap)
	w.arbre = arbre_a.pied
	w.rayon_tronc = arbre_a.rayon
	P.moi.global_position = sol(arbre_a.vu, .02)
func _pose_epie() -> void:
	_tronc_pose(18.75)
	w.leve = 1.
	w.cote = 1.
	P.moi.cam.current = true
	P.moi.lampe_on = true
	w.visible = false
func _moi(cible: Vector3, dt: float, k := 5.) -> void: # le joueur tourne la tête comme un joueur
	var v := cible - P.moi.tete.global_position
	P.moi.rotation.y = lerp_angle(P.moi.rotation.y, atan2(-v.x, -v.z) + .010 * sin(t * 1.4), 1. - exp(-dt * k))
	P.moi.pitch = lerpf(P.moi.pitch, atan2(v.y, Vector2(v.x, v.z).length()) + .008 * sin(t * 1.9), 1. - exp(-dt * k))
	P.moi.tete.rotation.x = P.moi.pitch
func _plan_epie(dt: float) -> void:
	var pied: Vector3 = arbre_a.pied
	var cote := Basis(Vector3.UP, cap) * Vector3.RIGHT
	if t < .05: P.moi.rotation.y = atan2(-(pied - P.moi.global_position).x, -(pied - P.moi.global_position).z) + .55
	# la lampe traîne à côté, revient, il se retire
	var ou := pied + cote * lerpf(1.7, .85, smoothstep(0., 3., t)) + Vector3.UP * 1.95
	if t > 5.3: ou = pied + cote * .55 + Vector3.UP * 2.35
	_moi(ou, dt, 2.2 if t < 5.3 else 7.)
	if t > .4 and une("entre"):
		w.visible = true
		w.etat = "epie"
		w.corps3d.faire("epie_entre", 0.)
		Sons.jouer("bois", pied + Vector3.UP * 1.6, -14., .8, 20.)
	w.regard = P.moi.tete.global_position
	if t > 6.5 and une("sort"):
		w.corps3d.faire("epie_sort", .08)
		Sons.jouer("bete_grogne", pied + Vector3.UP * 2., -4., .7, 40.)
	if t > 7.4: w.visible = false

func _pose_grimpe() -> void:
	_tronc_pose(18.4)
	w.leve = 1.
	w.hauteur = .05
	w.corps3d.jouer("grimpe", 0.)
func _plan_grimpe(dt: float) -> void:
	var avant := w.hauteur
	w.hauteur = minf(5.2, w.hauteur + dt * 1.6 * (.5 + .8 * maxf(0., sin(t * 5.4))))
	w.vitesse_montee = (w.hauteur - avant) / maxf(dt, .001)
	var v := Vector3(sin(cap), 0, cos(cap))
	w.global_position = arbre_a.pied - v * (float(arbre_a.rayon) + .50) + Vector3.UP * w.hauteur
	if int(t * 2.4) != int((t - dt) * 2.4):
		Sons.jouer("choc_bois", w.global_position + Vector3.UP * 1.5, -9., .7, 30.)
		if int(t * 2.4) % 4 == 1: P.foret.tomber(w.global_position + Vector3.UP * 4.4)
	if une("vue"):
		var m := 1e9
		for i in 24:
			var q := v.rotated(Vector3.UP, i * TAU / 24.)
			var a := sol(arbre_a.pied + q * 4.2, 1.5)
			var nt: float = absf(angle_difference(i * TAU / 24., 1.9)) + R.arbres_sur(a, arbre_a.pied, .5) * 3. + (4. if P.monde.interdit(a.x, a.z, .5) else 0.) + maxf(0., arbre_a.pied.y - a.y + 1.2) * 1.5
			if nt < m: m = nt; fait["d"] = q
	var d: Vector3 = fait.d
	voir(sol(arbre_a.pied + d * 4.2, 1.5) + bouge(), w.global_position + Vector3.UP * 1.25, 54.)

func _pose_saut() -> void:
	_tronc_pose(18.4)
	w.leve = 1.
	w.hauteur = 5.2
	w.corps3d.jouer("accroche", 0.)
	w.global_position.y += 5.2
	for i in 6: w.animer(.05)
func _plan_saut(dt: float) -> void:
	var v := Vector3(sin(cap), 0, cos(cap))
	var de: Vector3 = arbre_a.pied - v * (float(arbre_a.rayon) + .50) + Vector3.UP * 5.2
	var cote := v.rotated(Vector3.UP, 1.57)
	if une("ou"):
		var mieux := 1e9
		for i in 40: for d in [2.4, 3.2, 4.]:
			var q := sol(arbre_a.pied + v.rotated(Vector3.UP, i * TAU / 40.) * d, -.05)
			var nq: float = P.troncs(q, 2.4).size() * 2. + absf(q.y - arbre_a.pied.y) + (6. if P.monde.interdit(q.x, q.z, .8) else 0.) + d * .1
			for k in 24:
				var c := sol(q + Vector3.BACK.rotated(Vector3.UP, k * TAU / 24.) * 5., 1.05)
				var nt: float = nq + R.arbres_sur(c, q, 1.5) * 3. + (5. if P.monde.interdit(c.x, c.z, .5) else 0.) + absf(c.y - q.y - 1.) * 1.5 + (2. if (c - q).normalized().dot((arbre_a.pied - q).normalized()) > .2 else 0.)
				if nt < mieux: mieux = nt; fait["a"] = q; fait["d"] = c
		w.rotation.y = atan2(fait.d.x - fait.a.x, fait.d.z - fait.a.z)
	var a: Vector3 = fait.a
	if t < .55:
		w.global_position = de
		w.vitesse_montee = 0.
		o = de
	else:
		if une("saute"):
			w.hauteur = 0.
			w.etat = "film"
			w.en_l_air = true
			w.corps3d.faire("bond", .1)
			w.corps3d.rythme = .42 / 1.05
			w.corps3d.fin_geste = 2.2
		var u := minf(1., (t - .55) / 1.05)
		o = de.lerp(a, u)
		o.y = lerpf(de.y, a.y, u * u) + .9 * u * (1. - u)
		w.global_position = o
		w.leve = 0.
		if u >= 1. and une("impact"):
			w.en_l_air = false
			w.corps3d.rythme = 1.
			Sons.jouer("choc_mou", a, 8., .6, 60.)
			Sons.jouer("bete_cri", a, 6., .72, 100.)
			P.neige.kick(a + Vector3.UP * .2, Vector3.UP * 4., 60)
			for i in 3: P.foret.tomber(a + Vector3(randf_range(-1, 1), 3., randf_range(-1, 1)))
		w.ouv = smoothstep(1.6, 2.0, t)
	w.regard = cam.global_position
	var choc := maxf(0., 1. - absf(t - 1.66) * 4.) * .06
	voir(fait.d + bouge(1.) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * choc, o.lerp(a, .35) + Vector3.UP * 1.15, 52.)

# ---------- sous la terre, à la première personne
func _sous(x: float, z: float, vx: float, vz: float) -> void:
	P.moi.global_position = g.local_(x, z, .03)
	P.moi.rotation.y = atan2(-(vx - x), -(vz - z))
	P.moi.pitch = 0.
	P.moi.cam.current = true
	P.moi.lampe_on = true
func _marche(vers: Vector2, v: float, dt: float) -> void:
	var a := P.moi.global_position
	var c := g.local_(vers.x, vers.y)
	var d := Vector3(c.x - a.x, 0, c.z - a.z)
	if d.length() > .3: a += d.normalized() * v * dt
	a.y = lerpf(a.y, g.sol(a.x, a.z) + .02, 1. - exp(-dt * 9.))
	P.moi.global_position = a
	if int(t * v * .72) != int((t - dt) * v * .72): Sons.jouer("pas_pierre", a, -9., 1., 20.)
func _pose_glace() -> void:
	P.ciel.heure = 12.
	_sous(5.4, 6.2, 9.8, 12.)
func _plan_glace(dt: float) -> void:
	_marche(Vector2(9.6, 11.6), 1.2, dt)
	_moi(g.local_(11.5 - t * .5, 14.5, 1.9 + .8 * sin(t * .9)), dt, 2.)
func _pose_cathedrale() -> void: P.ciel.heure = 12.; _sous(20.6, 50.6, 25.2, 46.6)
func _plan_cathedrale(dt: float) -> void:
	_marche(Vector2(23.6, 48.2), .8, dt)
	_moi(g.local_(25.2, 46.6, 1.2 + 4.2 * smoothstep(.4, 3.4, t)), dt, 2.)
func _pose_boyau() -> void:
	P.ciel.heure = 12.
	_sous(41.2, 23.4, 46., 22.2)
	P.moi.accroupi = true
	P.moi.hauteur = 1.02
	P.moi.tete.position.y = 1.02
	w.etat = "film"
	w.visible = true
	w.bas = true
	w.leve = 0.
	w.hauteur = 0.
	w.corps3d.geste = ""
	w.global_position = g.local_(51., 18.1)
	o = w.global_position
	var l := g.chemin(w.global_position, g.local_(42.4, 22.4))
	fait["route"] = l
	w.rotation.y = atan2(l[0].x - o.x, l[0].z - o.z) if l.size() else 0.
func _plan_boyau(dt: float) -> void:
	var l: Array = fait.get("route", [])
	if t < .1: fait["route"] = g.chemin(w.global_position, g.local_(43.4, 21.9)); l = fait.route
	w.bas = true
	var v := .0 if t < .4 else lerpf(1.1, 2.7, smoothstep(3.8, 5.6, t))
	while l.size() and Vector2(l[0].x - o.x, l[0].z - o.z).length() < .7: l.pop_front()
	if l.size():
		w.tourner_vers(l[0], dt, 2.6)
		o += (Vector3(l[0].x - o.x, 0, l[0].z - o.z)).normalized() * v * dt
	else: v = 0.
	o.y = g.sol(o.x, o.z)
	w.global_position = o
	w.v = v
	w.regard = P.moi.tete.global_position
	w.ouv = smoothstep(4.6, 5.6, t)
	P.moi.lampe_on = not (t > 2.2 and t < 2.32 or t > 2.5 and t < 2.56)
	for q in [[.6, "os", -4.], [1.7, "bete_souffle", 0.], [3.9, "bete_grogne", 3.], [5.7, "bete_cri", 6.]]: if t > q[0] and une(q[1]): Sons.jouer(q[1], o + Vector3.UP * .5, q[2], .75, 60.)
	for i in 14: if t > 1. + i * .42 and une("g%d" % i): Sons.jouer("choc_pierre", o, -13., 1.1, 25.)
	_moi(g.local_(46.2, 22.2, .75).lerp(o + Vector3.UP * .6, smoothstep(2.4, 3.6, t)), dt, 3.)

func _pose_titre() -> void:
	P.moi.lampe_on = false
	noir.color.a = 1.
func _plan_titre(_dt: float) -> void:
	noir.color.a = 1.
	titre.modulate.a = smoothstep(.2, .9, t) * (1. - smoothstep(2.1, 2.6, t))
