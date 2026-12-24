extends "res://outils/fauve_film.gd"
## « Bois de Veille » : la vallée entière, filmée dans le jeu. La bête est jouée par sa vraie intelligence.
var marcheur: Humain
var descente := []

func _ready() -> void:
	PLANS = [["aube", 5.0], ["bottes", 5.4], ["torrent", 4.4], ["broute", 7.0], ["harde", 4.8], ["loup", 4.0], ["etang", 4.4], ["camp", 5.0], ["ski", 11.0], ["veille", 15.9], ["griffe", 4.2], ["guet", 10.2], ["fusil", 11.5], ["neige", 8.6], ["boyau", 7.2], ["debout", 4.0], ["titre", 3.0]]
	ouvertures = ["aube", "ski", "guet", "boyau"]
	await super._ready_univers()

func _pose_bottes() -> void: # un trappeur marche, la caméra au ras de la neige
	P.ciel.heure = 9.3
	marcheur = Humain.new(Color(.62, .30, .20), Color(0, 0, 0, 0), 1)
	P.add_child(marcheur)
	var a: Vector3 = S[0][1]
	var d: Vector3 = (S[0][0] - S[0][1]).normalized().rotated(Vector3.UP, .55)
	fait["d"] = d
	marcheur.position = sol(a - d * 3.2)
	marcheur.rotation.y = atan2(d.x, d.z)
	marcheur.epaisseur = .3
	for i in 40: marcheur.poser(1.35, 1. / 60.)
	P.moi.global_position = sol(a)
	P.neige.clear()
func _plan_bottes(dt: float) -> void:
	var d: Vector3 = fait.d
	marcheur.position += d * 1.35 * dt
	marcheur.position.y = P.monde.sol(marcheur.position.x, marcheur.position.z) + P.monde.neige(marcheur.position.x, marcheur.position.z) * .34
	marcheur.epaisseur = P.monde.neige(marcheur.position.x, marcheur.position.z)
	marcheur.poser(1.35, dt)
	marcheur.terrain(func(x: float, z: float) -> float: return P.monde.sol(x, z) + P.monde.neige(x, z) * .34)
	marcheur.ecrire()
	var n := floori(marcheur.ph * 2.)
	for k in 2:
		var f: Vector3 = marcheur.pieds[k]
		var avant: Vector3 = fait.get("p%d" % k, f)
		fait["p%d" % k] = f
		var e := P.monde.neige(f.x, f.z)
		var fond := clampf(1. - (f.y - .03 - P.monde.sol(f.x, f.z)) / maxf(.05, e), 0., 1.) * .42
		if int(t * 60.) % 6 == 0 and cliches: print("BOTTE ", k, " fond ", snappedf(fond, .01), " v ", snappedf(Vector2(f.x - avant.x, f.z - avant.z).length() / maxf(dt, .001), .01), " f ", f, " sol ", snappedf(P.monde.sol(f.x, f.z), .01), " e ", snappedf(e, .01))
		if fond > .02 and Vector2(f.x - avant.x, f.z - avant.z).length() / maxf(dt, .001) < .9: P.empreinte(f, marcheur.rotation.y, "botte" if k == 1 else "botte_g", minf(fond, .19))
	if n != int(fait.get("n", n)):
		Sons.jouer("pas_neige", marcheur.position, 1., 1., 24.)
		P.neige.kick(marcheur.pieds[n % 2] + Vector3.UP * .1, d * .9 + Vector3.UP * .9, 9)
	fait["n"] = n
	var c := d.cross(Vector3.UP)
	# De trois quarts arrière : on voit la semelle quitter la neige et l'empreinte rester.
	var ou: Vector3 = marcheur.position - d * lerpf(1.5, 2.5, smoothstep(0., 5., t)) + c * lerpf(.95, .55, smoothstep(0., 5., t))
	voir(sol(ou, lerpf(.62, 1.0, smoothstep(0., 5., t))) + bouge(.6), marcheur.position - d * .35 + Vector3.UP * lerpf(.10, .28, smoothstep(1., 5., t)), 42.)

func _pose_broute() -> void:
	if marcheur: marcheur.queue_free(); marcheur = null
	_pose_harde()
	for c in harde: c.rotation.y += .5
func _plan_broute(dt: float) -> void: # de près : ils cherchent, arrachent, mâchent
	for c in harde:
		c.activite(4., 4.)
		c.etat = "broute"
		c.t = 9.
		c.vit = 0.
		c.bouger(dt)
	var b := harde[0]
	var v: Vector3 = (S[0][0] - b.global_position) * Vector3(1, 0, 1)
	voir(sol(b.global_position + v.normalized().rotated(Vector3.UP, .35) * (3.4 - t * .07), .95) + bouge(.7), b.global_position + b.global_basis.z * 1.05 + Vector3.UP * .72, 36.)

func _pose_loup() -> void:
	P.ciel.heure = 16.4
	for x in P.betes: if x.espece == "loup" and not fait.has("l"): fait["l"] = x
	var l: Bete = fait.l
	var b: Vector3 = S[0][1]
	cap = atan2(S[0][0].x - b.x, S[0][0].z - b.z)
	l.visible = true
	l.repos = false
	l.global_position = sol(b - Vector3(sin(cap + 1.1), 0, cos(cap + 1.1)) * 4.)
	l.rotation.y = cap + 1.1
	l.v = 0.
	P.moi.global_position = sol(b)
func _plan_loup(dt: float) -> void:
	var l: Bete = fait.l
	l.activite(5., 5.)
	l.etat = "piste"
	l.t = 5.
	l.but = l.global_position + Vector3(sin(cap + 1.1), 0, cos(cap + 1.1)) * 6.
	l.vit = 1.5 if t < 3. else 0.
	l.regard = 0. if t < 3. else lerpf(l.regard, -.7, dt * 5.)
	if t > 3.: l.etat = "guette"; l.alerte_source = cam.global_position
	l.bouger(dt)
	if l.visible and t > 4.4: l.visible = true
	voir(sol(S[0][1] + (S[0][0] - S[0][1]).normalized() * 3.2, .62) + bouge(.7), l.global_position + Vector3.UP * .5, 38.)

func _pose_etang() -> void:
	for x in P.betes: if x.espece == "loup": x.visible = false
	P.ciel.heure = 9.8
	var o: Vector3 = P.eaux.LAC
	var note := 1e9
	for i in 36:
		var a := o + Vector3.BACK.rotated(Vector3.UP, i * TAU / 36.) * 6.4
		var y := P.monde.sol(a.x, a.z)
		var nt: float = absf(y - o.y) + P.troncs(a, 2.4).size() * 3. + (0. if P.lieux.libre(a.x, a.z, 1.) else 2.)
		if nt < note: note = nt; fait["a"] = Vector3(a.x, maxf(y, o.y), a.z)
	P.moi.global_position = fait.a
	Sons.jouer("lac", o, 0., .95, 120.)
func _plan_etang(_dt: float) -> void:
	var o: Vector3 = P.eaux.LAC
	voir((fait.a as Vector3).lerp(o, .05 + .035 * t) + Vector3.UP * (1.25 - .08 * t) + bouge(.7), o + Vector3(0, .05, 0), 50.)

# ---------- le ski : la vraie glisse, la vraie caméra du jeu
func _piste() -> Array:
	var h := RandomNumberGenerator.new()
	h.seed = 12
	var m := P.monde
	var mieux := [-1., Vector3.ZERO, 0.]
	for k in 2600:
		var o := Vector3(h.randf_range(-170., 170.), 0, h.randf_range(-170., 170.))
		if m.interdit(o.x, o.z, 1.2) or m.neige(o.x, o.z) < .16 or not P.troncs(o, 1.6).is_empty(): continue
		var g: Vector2 = P.ski.pente(o)
		if g.length() < .12: continue
		var c := atan2(g.x, g.y)
		var c0 := c
		var y := m.sol(o.x, o.z)
		var note := 0.
		for s in 46:
			var bon := false
			for q in [0., .18, -.18, .36, -.36]:
				var f := Vector3(-sin(c + q), 0, -cos(c + q))
				var a := o + f * 1.8
				var y2 := m.sol(a.x, a.z)
				if maxf(absf(a.x), absf(a.z)) > 185. or y2 > y + .05 or m.interdit(a.x, a.z, 1.) or not P.troncs(a, 1.4).is_empty() or m.neige(a.x, a.z) < .1 or m.voie(a.x, a.z).z < 1.6: continue
				if get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(a.x, y2 + 2.2, a.z), Vector3(a.x, y2 + .5, a.z), 1)).size(): continue
				note += clampf((y - y2) * 2., 0., 1.4) + .3
				y = y2
				o = a
				c += q * .8
				bon = true
				break
			if not bon: break
		if note > mieux[0]:
			var d := Vector3(0, 0, 0)
			mieux = [note, o, c0]
			mieux.append(k)
	return mieux
func _pose_ski() -> void:
	P.ciel.heure = 10.4
	var h := RandomNumberGenerator.new()
	h.seed = 12
	var q := _piste()
	var dep := Vector3.ZERO
	for k in int(q[3]) + 1: # le même tirage redonne le point de départ
		dep = Vector3(h.randf_range(-170., 170.), 0, h.randf_range(-170., 170.))
	print("PISTE ", q, " ", dep)
	P.moi.global_position = sol(dep, .2)
	P.moi.rotation.y = q[2]
	P.moi.visible = true
	P.ski._paire(0, P.moi.id, dep, 0.)
	P.ski.cap = q[2]
	P.moi.velocity = Vector3(-sin(q[2]), 0, -cos(q[2])) * 5.
	R._ligne = q[2]
	R.img = 0
	P.moi.set_physics_process(true)
	P.moi.bouge = true
	P.auto_dir = Vector2(0, -1)
	P.ski._pivot = Vector3.INF
func _plan_ski(dt: float) -> void:
	R.img += 1
	R.tracer(dt)
	P.auto_dir = Vector2(0, -1) if t < 9.6 else Vector2(0, 1)
	P.moi.pitch = -.05
	if t > 10.9: _fin_ski()
func _fin_ski() -> void:
	if not une("fin"): return
	P.auto_dir = Vector2.ZERO
	P.ski._paire(0, 0, P.moi.global_position, 0.)
	P.moi.set_physics_process(false)
	P.ski._vue(P.moi, false)
	P.ski.corps.erase(P.moi.id)
	P.moi.corps.chevilles = true
	P.moi.corps.rotation = Vector3(0, PI, 0)
	P.moi.corps.position = Vector3(0, 0, .17)
	for i in 30: P.moi.corps.poser(0., .05)
	P.moi.corps.ecrire()

func _pose_debout() -> void:
	super()
	P.moi.hauteur = 1.64
	P.moi.tete.position.y = 1.64
	P.moi.corps.visible = false
func _pose_boyau() -> void:
	super()
	P.moi.corps.visible = false
func _pose_veille() -> void:
	super()

# ---------- le fusil : la bête est libre, seule la main du joueur est écrite
func _libre(ou: Vector3, etat: String) -> void:
	w.etat = etat
	w.vol = {}
	w.vie = 1e6
	w.gene = 0.
	w.sens.oublier()
	w.sens.retenue = 0.
	w.sens.coups = 4
	w.cadence = 0.
	w.frappe = 0.
	w.nuit_decidee = P.jour
	w.tactique = "file"
	w.sens._prendre(ou, "vue", P.moi.id)
	w.sens.vision = true
	w.cible = P.moi
	w.corps3d.vu.clear()
func _pose_fusil() -> void:
	P.ciel.heure = 18.35
	var b: Vector3 = S[0][1]
	var a: Vector3 = S[0][0]
	cap = atan2(a.x - b.x, a.z - b.z)
	poser(b - Vector3(sin(cap), 0, cos(cap)) * 5., cap)
	P.moi.global_position = sol(a, .02)
	P.moi.rotation.y = cap
	P.moi.cam.current = true
	P.moi.visible = true
	P.moi.armes.visible = true
	P.moi.a_fusil = true
	P.moi.cartouches = 5
	P.moi.armes.choisir("fusil")
	P.moi.lampe_on = true
	P.moi.vise = true
	w.plan_force = "zigzag"
	_libre(P.moi.global_position, "guette")
	w.passer("charge", 9.)
	w.reflexe = .35
	w.corps3d.hasard.seed = 21
func _plan_fusil(dt: float) -> void:
	P.vivants.horloge += 0.
	w.gene = 0.
	w.sens.retenue = 0.
	if t < 10.6: w.penser(dt)
	w.bouger(dt)
	if w.etat not in ["charge", "esquive", "plonge", "guette", "recule", "avertit", "frappe"]:
		_libre(P.moi.global_position, "guette")
		w.passer("charge", 9.)
	if t > 6.5: w.plan_force = "bond"
	_moi(w.global_position + Vector3.UP * 1.05, dt, 5.5 if w.etat != "esquive" else 2.6)
	for q in [1.9, 4.4, 7.2]:
		if t > q and w.etat != "plonge" and une("tir%s" % q): P.moi.armes.tir_fusil()
	var r := w.global_position.distance_to(P.moi.global_position)
	if t > 4.5 and not fait.has("noir") and (w.etat == "plonge" and w.vol.get("t", 0.) > .58 or w.etat == "frappe" and w.t < .56) and r < 4.2:
		fait["noir"] = true
		Sons.jouer("choc_mou", P.moi.tete.global_position, 7., .7, 40.)
		t = maxf(t, float(PLANS[n][1]) - .7)

func _pose_neige() -> void: # des bois dépassent de la poudreuse. Ce ne sont pas des branches.
	P.ciel.heure = 17.6
	var a: Vector3 = S[0][0]
	var b: Vector3 = S[0][1]
	cap = atan2(a.x - b.x, a.z - b.z)
	poser(b, cap)
	w.etat = "enfoui"
	w.corps3d.enfonce = .60
	w.corps3d.modele.position.y = -.60
	w.corps3d.jouer("enfoui", 0.)
	P.moi.vise = false
	P.moi.armes.choisir("lampe")
	P.moi.lampe_on = true
	P.moi.global_position = sol(b.lerp(a, .62), .02)
	P.moi.rotation.y = cap - .35
	P.moi.cam.current = true
func _plan_neige(dt: float) -> void:
	var but: Vector3 = w.global_position
	var v := (but - P.moi.global_position) * Vector3(1, 0, 1)
	if v.length() > 2.6 and t < 6.:
		P.moi.global_position = sol(P.moi.global_position + v.normalized() * 1.15 * dt, .02)
		if int(t * 1.7) != int((t - dt) * 1.7): Sons.jouer("pas_neige", P.moi.global_position, -5., 1., 20.)
	_moi(but + Vector3.UP * (.35 if not fait.has("j") else 1.9) + v.cross(Vector3.UP).normalized() * (.9 * maxf(0., 1. - t / 3.5)), dt, 2. if not fait.has("j") else 8.)
	if (v.length() <= 2.7 or t > 5.8) and une("j"):
		fait["tj"] = t
		w.corps3d.enfonce = .60
		w.etat = "jaillit"
		w.t = 1.4
		w.vol = {t = 0., touche = true}
		w.leve = 1.
		w.corps3d.faire("jaillit", .05)
		P._gerbe_neige(w.global_position)
		Sons.jouer("bete_cri", w.global_position + Vector3.UP * 2., 8., .76, 120.)
		P.moi.armes.cv += Vector3(5., 1., 3.)
	if fait.has("j"):
		w.leve = 1.
		w.ouv = 1.
		w.regard = P.moi.tete.global_position
		if t - float(fait.tj) > 1.7: fait["noir"] = true
