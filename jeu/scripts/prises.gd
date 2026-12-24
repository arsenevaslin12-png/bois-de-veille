class_name Prises
extends Node
## Ce que la bête fait d'un homme : le saisir, le jeter, lui arracher un bras, le traîner,
## ou le tirer sous la neige. L'hôte décide ; chaque machine rejoue la même scène au même instant.
const DUREE := {empoigne = 3.1, arrache = 3.6, croque = 2.9, neige = 30., traine = 24., fracasse = 2.5, ecartele = 2.4}
const LACHE := {empoigne = 2.24, arrache = 2.50, croque = 2.24, fracasse = 1.98, ecartele = 1.66}
const VIF := {empoigne = 1.45, arrache = 1.45, croque = 1.30, fracasse = 1.05, ecartele = 1.05} # il ne prend pas son temps
const SURSIS := 3.1        # le temps qu'on a pour en sortir, ou pour que quelqu'un te tienne
const FOND := 3.0          # la bête est loin dessous : on ne la voit jamais
const SECOUSSES := [.42, .95, 1.55, 2.25]
var P: Partie
var cours := {}            # joueur -> la scène en cours
var corps := {}            # joueur -> son corps malmené
var manque := {}           # joueur -> bras arraché, pas encore soigné
var garrot := {}
var recousu := {}
var bras := {}             # joueur -> {noeud, porteur}
var _e := false
var _traces := 0.
var delai := 0.            # entre deux embuscades

func installer(p: Partie) -> void:
	P = p
	name = "Prises"
func vider() -> void:
	for c in corps.values(): c.eteindre()
	for c in cours.values(): if c.has("lueur") and is_instance_valid(c.lueur): c.lueur.queue_free()
	cours = {}
	corps = {}
	manque = {}
	garrot = {}
	recousu = {}
	for b in bras.values(): if is_instance_valid(b.noeud): b.noeud.queue_free()
	bras = {}
	for r in _restes: if is_instance_valid(r): r.queue_free()
	_restes = []
	delai = 60.
func tient(id: int) -> bool: return corps.has(id)
func sous() -> bool: # le corps entier de la bête est sous la neige
	for c in cours.values(): if c.genre == "neige": return true
	return false
func genre() -> String:
	for c in cours.values(): return c.genre
	return ""

# ---------- Décisions (hôte)
func saisir(g: String, j: Joueur, cote := 1.) -> bool:
	if not P.hote() or cours.size() or corps.has(j.id) or j.mort or P.ski.tombe(j.id): return false
	if g != "traine" and not j.vivant(): return false
	if g == "arrache" and manque.has(j.id): g = "empoigne"
	var w := P.wendigo
	var o := w.global_position
	var cap := w.rotation.y
	if g == "neige": o = j.global_position
	if P.en_ligne(): _debut.rpc(g, j.id, o, cap, cote)
	else: _debut(g, j.id, o, cap, cote)
	return true

@rpc("authority", "call_local", "reliable")
func _debut(g: String, id: int, o: Vector3, cap: float, cote: float) -> void:
	var j: Joueur = P.joueurs.get(id)
	if not j: return
	var w := P.wendigo
	if P.ski.chausse(id) and P.hote(): P.executer("ski", [-2], j)
	cours[id] = {genre = g, t = 0., cote = cote, effort = 0., fait = {}, suite = ""}
	corps[id] = preload("res://scripts/corps_pris.gd").new()
	corps[id].prendre(self, j, g)
	if P.hote():
		w.passer("prise", DUREE[g])
		w.v = 0.
		w.visible = true
		if g == "neige":
			w.global_position = o
			w.rotation.y = cap
			w.corps3d.enfonce = FOND
			w.corps3d.modele.position.y = -FOND
			w.corps3d.geste = ""
		elif g != "traine": w.corps3d.faire(g + ("_d" if g == "empoigne" and cote < 0. else ""), .10, float(VIF.get(g, 1.)))
	if g == "neige":
		var ou := j.global_position
		P.neige.kick(ou + Vector3.UP * .2, Vector3(0, 1.8, 0), 30)
		Effets.gerbe(P, ou + Vector3.UP * .2, Vector3.UP, "neige", .9)
		Sons.jouer("croute", ou, 3., 1., 45.)
		_creuser(ou, .40, .34)
	else: Sons.jouer("bete_grogne", w.global_position + Vector3.UP * 1.6, 5., .9, 60.)
	if j.local:
		j.armes.visible = false
		P.veille.camera.taper(.9)

func _une(c: Dictionary, nom: String, quand: float) -> bool: # chaque moment n'arrive qu'une fois
	if c.t < quand or c.fait.has(nom): return false
	c.fait[nom] = true
	return true

func actualiser(dt: float) -> void:
	delai -= dt
	for id in cours.keys():
		var j: Joueur = P.joueurs.get(id)
		if not j:
			cours.erase(id)
			corps.erase(id)
			continue
		var c: Dictionary = cours[id]
		c.t += dt * float(VIF.get(c.genre, 1.))
		if j.local: _se_debattre(j, c, dt)
		_moments(j, c, dt)
		if P.hote() and cours.has(id): _mener(j, c, dt)
	for id in corps.keys():
		var j: Joueur = P.joueurs.get(id)
		if not j: corps.erase(id)
		elif corps[id].fini:
			corps[id].eteindre()
			corps.erase(id)
			_debout(j)
	_soins(dt)

func _se_debattre(j: Joueur, c: Dictionary, dt: float) -> void:
	var limites := {neige = SURSIS, croque = 1.42, arrache = 1.95}
	var peut: bool = limites.has(c.genre) and c.suite == "" and j.vivant() and c.t < limites[c.genre]
	if not peut:
		j.action = {}
		j.progres = 0.
		return
	var e := Input.is_physical_key_pressed(KEY_E) or P.auto_e and int(c.t * 14.) % 2 == 0
	if e and not _e: c.effort += .12 if c.genre == "neige" else .17
	_e = e
	c.effort = maxf(0., c.effort - dt * .22)
	j.action = {tx = "Te débattre (E, vite)", k = "", d = 1.}
	j.progres = minf(c.effort, 1.)
	if c.effort >= 1. and not c.has("dit"):
		c.dit = true
		if P.hote(): _degage(j.id)
		else: _degage.rpc_id(1, j.id)

@rpc("any_peer", "reliable")
func _degage(id: int) -> void:
	var qui := multiplayer.get_remote_sender_id()
	if not P.hote() or qui != 0 and qui != id or not cours.has(id) or cours[id].suite != "": return
	lacher(id, true)

## La bête lâche prise : on s'est débattu, ou quelqu'un a tiré.
func lacher(id: int, debattu := false) -> void:
	if not P.hote() or not cours.has(id): return
	if cours[id].genre == "neige":
		if cours[id].suite == "": _annoncer(id, "libre")
		return
	_annoncer(id, "tombe")
	cours.erase(id)
	var w := P.wendigo
	w.corps3d.faire(w.corps3d.varier("touche"), .08)
	w.passer("guette", 2.6 if debattu else 1.8)
	P.cri("bete_cri", w.global_position)

func _annoncer(id: int, quoi: String) -> void:
	if P.en_ligne(): _suite.rpc(id, quoi)
	else: _suite(id, quoi)

@rpc("authority", "call_local", "reliable")
func _suite(id: int, quoi: String) -> void:
	var j: Joueur = P.joueurs.get(id)
	if not j: return
	if cours.has(id) and quoi not in ["bras", "deux"]:
		cours[id].suite = quoi
		cours[id].t_suite = cours[id].t
	if not corps.has(id): return
	var o := j.global_position
	match quoi:
		"libre":
			corps[id].liberer()
			Sons.jouer("croute", o, 2., 1., 40.)
			P.neige.kick(o + Vector3.UP * .2, Vector3.UP * 2., 18)
		"tombe":
			corps[id].lancer(Vector3(0, .4, 0))
			if not P.hote(): cours.erase(id)
		"bras": _arracher(j, corps[id].main_monde("l"))
		"tete": _decapiter(j)
		"deux": _couper_en_deux(j)
		"fin":
			if corps[id].phase == "pris": corps[id].liberer()
			if not P.hote(): cours.erase(id)

func _finir(id: int) -> void:
	if cours.has(id) and cours[id].has("lueur") and is_instance_valid(cours[id].lueur): cours[id].lueur.queue_free()
	_annoncer(id, "fin")
	cours.erase(id)

func _mener(j: Joueur, c: Dictionary, dt: float) -> void:
	var w := P.wendigo
	var h: RandomNumberGenerator = w.corps3d.hasard
	w.veut_leve = 0. if c.genre == "neige" else 1.
	w.leve = w.veut_leve
	match c.genre:
		"empoigne", "arrache", "croque", "fracasse", "ecartele":
			if c.t < .24: # un pas glissé pour que la victime soit juste entre ses mains
				var vers := j.global_position - w.global_position
				vers.y = 0.
				w.rotation.y = lerp_angle(w.rotation.y, atan2(vers.x, vers.z), 1. - exp(-dt * 16.))
				var ou := j.global_position - vers.normalized() * 1.16
				ou.y = w.sol(ou.x, ou.z)
				w.global_position = w.global_position.lerp(ou, 1. - exp(-dt * 13.))
			if c.genre == "empoigne":
				if _une(c, "serre", 1.32): P.blesser_joueur(j, 9.)
			elif c.genre == "arrache":
				if _une(c, "bras_", 2.03):
					_annoncer(j.id, "bras")
					P.blesser_joueur(j, 34.)
			elif c.genre == "fracasse":
				if _une(c, "sol1_", .82): P.blesser_joueur(j, 30.)
				if _une(c, "sol2_", 1.48): P.blesser_joueur(j, 34.)
			elif c.genre == "ecartele":
				if _une(c, "deux_", 1.12):
					_annoncer(j.id, "deux")
					P.blesser_joueur(j, 400.)
			elif _une(c, "mord", 1.46): P.blesser_joueur(j, 400.)
			if c.t >= DUREE[c.genre] - .05:
				_finir(j.id)
				w.passer("guette", 2.4)
				if h.randf() < .55: w.passer("fuit", 7.) # il frappe, puis il disparaît
		"neige": _mener_neige(j, c, h)
		"traine":
			if j.mort or j.terre <= 0.:
				_finir(j.id)
				w.passer("fuit", 8.)
				return
			j.terre = maxf(j.terre, 12.)
			if not c.has("but"): _choisir_taniere(w, c)
			w.vit = 6.
			w.regard = c.but + Vector3.UP
			w.aller(c.but, dt, 1.9)
			var reste := Vector2(c.but.x - w.global_position.x, c.but.z - w.global_position.z).length()
			if reste < 2.2 or c.t > DUREE.traine:
				var n: int = c.faille
				_finir(j.id)
				if reste < 2.2 and n >= 0: P.separe.emporter(j.id, n)
				w.passer("fuit", 7.)

func _mener_neige(j: Joueur, c: Dictionary, h: RandomNumberGenerator) -> void:
	var w := P.wendigo
	w.global_position = j.global_position
	if c.suite == "" and c.t > SURSIS:
		_annoncer(j.id, "dessous")
		c.main = P.debout().any(func(x): return x != j and x.global_position.distance_to(j.global_position) < 2.8) or h.randf() < .5
	elif c.suite == "dessous":
		var u: float = c.t - c.t_suite
		if c.main and not manque.has(j.id) and u > .16 and _une(c, "bras_", 0.): _annoncer(j.id, "bras")
		if u > 2.3 and _une(c, "fin_", 0.):
			var seul: bool = P.joueurs.size() < 2
			if j.vie < 40. and not seul or j.vie < 25.: P.blesser_joueur(j, 400.)
			else:
				P.blesser_joueur(j, 22.)
				P.separe.emporter(j.id, w.corps3d.hasard.randi() % 3)
		if u > 2.5: _apres_neige(j, h)
	elif c.suite == "libre":
		if _une(c, "partie", 0.): P.blesser_joueur(j, 9.)
		if c.t > c.t_suite + .9: _apres_neige(j, h)

func _apres_neige(j: Joueur, h: RandomNumberGenerator) -> void:
	_finir(j.id)
	delai = h.randf_range(150., 260.)
	P.wendigo.passer("absent", h.randf_range(14., 26.)) # on ne sait plus où il est
	P.wendigo.calme = 18.

func _choisir_taniere(w: Wendigo, c: Dictionary) -> void:
	c.faille = -1
	var pres := 90.
	for n in Grottes.FAILLES.size():
		var s: Array = Grottes.FAILLES[n]
		var o := Vector3(s[0], P.monde.sol(s[0], s[1]), s[1]) + Vector3(0, 0, 1.6).rotated(Vector3.UP, s[2])
		if o.distance_to(w.global_position) < pres:
			pres = o.distance_to(w.global_position)
			c.faille = n
			c.but = o
	if c.faille < 0:
		var amis := P.debout()
		var loin: Vector3 = w.global_position - (amis[0].global_position if amis.size() else Vector3.ZERO)
		loin.y = 0.
		c.but = w.global_position + loin.normalized() * 26.

# ---------- Ce que tout le monde voit et entend
func _moments(j: Joueur, c: Dictionary, dt: float) -> void:
	var o: Vector3 = j.global_position
	var w := P.wendigo
	var av := w.global_basis.z.normalized()
	if c.genre in ["empoigne", "arrache", "croque", "fracasse", "ecartele"] and _une(c, "souffle", .20):
		Sons.jouer("impact_chair", o + Vector3.UP, 5., 1., 40.)
		Sons.jouer("douleur", o + Vector3.UP, 3., 1., 60.)
	match c.genre:
		"empoigne":
			if _une(c, "gueule", 1.20):
				Sons.jouer("bete_cri", w.corps3d.bouche(), 7., .82, 110.)
				Effets.nuage(P, w.corps3d.bouche(), .45, Color(.85, .88, .93, .16), av * 1.8, 12)
				if j.local:
					P.veille.camera.taper(.8)
					P.veille.camera.salir(.55)
			if _une(c, "jette", LACHE.empoigne):
				corps[j.id].lancer(w.global_basis.x.normalized() * -float(c.cote) * 8.2 + av * 2.2 + Vector3.UP * 2.7)
				Sons.jouer("bete_bond", o, 3., 1., 50.)
				if j.local: P.veille.camera.taper(1.)
		"arrache":
			if _une(c, "craque1", 1.20):
				Sons.jouer("os", o + Vector3.UP, 0., 1., 30.)
				Sons.jouer("douleur", o + Vector3.UP, 5., .92, 80.)
			if _une(c, "craque2", 1.62):
				Sons.jouer("os", o + Vector3.UP, 4., 1., 40.)
				Sons.jouer("sangle", o + Vector3.UP, 0., .7, 25.)
			if _une(c, "pose", LACHE.arrache): corps[j.id].lancer(av * 1.5 + Vector3.UP * .4)
			if _une(c, "jette_bras", 3.30): _lacher_bras(j.id, w.global_basis * Vector3(-3.5, 2.2, -1.5))
		"croque":
			if _une(c, "ouvre", .98): Sons.jouer("bete_souffle", w.corps3d.bouche(), 5., .8, 40.)
			if _une(c, "mord_", 1.46):
				Sons.jouer("bete_mange", o + Vector3.UP, 7., .8, 50.)
				Sons.jouer("os", o + Vector3.UP, 6., 1., 50.)
				Effets.explosion(P, w.corps3d.bouche(), av + Vector3.DOWN * .2, .95)
				if j.local: P.interface.trou_noir(.35)
			if _une(c, "secoue_", 1.70):
				Effets.giclure(P, w.corps3d.bouche(), w.global_basis.x, 1.)
				Sons.jouer("chair", o + Vector3.UP, 5., 1., 40.)
			if _une(c, "pose", LACHE.croque): corps[j.id].lancer(av * 1.2 + Vector3.UP * .3)
		"fracasse":
			for i in 2:
				if _une(c, "sol%d" % i, [.82, 1.48][i]): # la tête la première
					var ou: Vector3 = corps[j.id].tete_monde() if corps.has(j.id) else o
					ou.y = P.monde.sol(ou.x, ou.z) + P.monde.neige(ou.x, ou.z) + .12
					Sons.jouer("corps", ou, 9., 1., 70.)
					Sons.jouer("os", ou, 7., 1., 60.)
					P.neige.kick(ou, Vector3.UP * 4., 60)
					Effets.nuage(P, ou + Vector3.UP * .3, 1., Color(.92, .94, .98, .34), Vector3.UP * 2., 14)
					Effets.explosion(P, ou, w.global_basis.x * (-1. if i == 0 else 1.) * .5 + Vector3.UP, .55 + .35 * i, i == 1)
					_creuser(ou, .5, .3)
					if i == 0: Sons.jouer("hurlement", ou, 6., 1., 120.)
					if P.moi.global_position.distance_to(ou) < 22.: P.veille.camera.taper(.75 if not j.local else 1.)
			if _une(c, "leve", 1.75): Sons.jouer("bete_cri", w.corps3d.bouche(), 7., 1., 120.)
			if _une(c, "lache", LACHE.fracasse):
				corps[j.id].lancer(av * 11. + Vector3.UP * 3.6)
				Sons.jouer("bete_bond", o, 3., 1., 50.)
		"ecartele":
			if _une(c, "tend", .55): Sons.jouer("dechire_l", o + Vector3.UP, 2., 1., 50.)
			if _une(c, "crie", .62): Sons.jouer("hurlement", o + Vector3.UP * 1.6, 9., 1., 150.)
			if _une(c, "craque", .92): Sons.jouer("os", o + Vector3.UP, 6., 1., 60.)
			if _une(c, "jette_", LACHE.ecartele): corps[j.id].lancer(w.global_basis.x.normalized() * 2.4 + av * 1.2 + Vector3.UP * .8)
			if _une(c, "rugit", 1.24): Sons.jouer("bete_cri", w.corps3d.bouche(), 9., 1., 150.)
		"neige":
			var haut := Vector3(o.x, P.monde.sol(o.x, o.z) + P.monde.neige(o.x, o.z) * .8, o.z)
			for i in SECOUSSES.size():
				if c.suite == "" and _une(c, "tire%d" % i, SECOUSSES[i]):
					Sons.jouer("croute", haut, 1. + i, 1., 45.)
					Sons.jouer("hurlement" if i > 0 else "douleur", haut + Vector3.UP * .6, 1. + i * 1.5, 1., 90.)
					P.neige.kick(haut, Vector3.UP * 1.4, 16)
					_creuser(o, .42 + i * .04, .36)
					Effets._gouttes(P, haut, Vector3.UP, 20 + i * 24, 2.4 + i * .7)
					Effets.tache(P, haut + Vector3(randf_range(-.4, .4), 0, randf_range(-.4, .4)), .16 + .10 * i, 0., 0., "e")
					if j.local:
						P.veille.camera.taper(.45 + i * .1)
						P.veille.camera.salir(.35)
			if c.suite == "dessous":
				var u: float = c.t - c.t_suite
				if _une(c, "chair", 0.):
					Sons.jouer("chair", haut, 6., 1., 60.)
					Sons.jouer("hurlement", haut + Vector3.UP * .5, 7., 1., 140.)
					Effets.explosion(P, haut + Vector3.UP * .15, Vector3(randf_range(-.4, .4), 1., randf_range(-.4, .4)), .8)
					if j.local:
						P.veille.camera.taper(1.)
						P.interface.coup(50.)
				if u > .44 and _une(c, "parti", 0.):
					Sons.jouer("croute", haut, 7., 1., 70.)
					P.neige.kick(haut, Vector3.UP * 3.4, 40)
					Effets.explosion(P, haut + Vector3.UP * .05, Vector3.UP, 1.25)
					_trou_rouge(haut)
					if j.local: P.interface.trou_noir(0.)
				if u > .62: _lueur(j, c, haut, u - .62, dt)
		"traine":
			_traces += dt
			if _traces > .16 and corps.has(j.id):
				_traces = 0.
				var ici: Vector3 = corps[j.id].bassin_monde()
				P.neige.add_footprint(Vector3(ici.x, P.monde.sol(ici.x, ici.z), ici.z), w.rotation.y, .24, .30, .13)
				if randf() < .5: P.pistes.indice("sang", ici, randf() * TAU)

func _arracher(j: Joueur, ou: Vector3) -> void:
	if manque.has(j.id): return
	manque[j.id] = true
	garrot.erase(j.id)
	recousu.erase(j.id)
	var b := j.corps.couper("l")
	add_child(b)
	if bras.has(j.id) and is_instance_valid(bras[j.id].noeud): bras[j.id].noeud.queue_free()
	bras[j.id] = {noeud = b, porteur = 0, tenu = true}
	Effets.explosion(P, j.corps.os_monde("upperarm_l"), (ou - j.corps.os_monde("spine_03")).normalized() + Vector3.UP * .3, .85)
	_pulser(j)
	Sons.jouer("chair", ou, 8., 1., 60.)
	Sons.jouer("os", ou, 6., 1., 60.)
	Sons.jouer("hurlement", ou, 7., 1., 140.)
	if j.local:
		j.armes.choisir("lampe")
		P.veille.camera.taper(1.)
		P.interface.coup(60.)
	if P.cours_neige(j.id): _lacher_bras(j.id, Vector3(randf_range(-.6, .6), 1.6, randf_range(-.6, .6))) # c'est tout ce qui reste dehors

func _pulser(j: Joueur) -> void: # l'épaule se vide au rythme du coeur, de moins en moins fort
	for i in 9:
		await get_tree().create_timer(.10 + .36 * float(i > 0), true, false).timeout
		if not P.en_jeu or not is_instance_valid(j) or not manque.has(j.id) or garrot.has(j.id): return
		var o := j.corps.os_monde("upperarm_l")
		var d := (o - j.corps.os_monde("spine_03")).normalized()
		var f := 1. - i * .085
		Effets._gouttes(P, o + d * .08, d + Vector3.UP * .35, int(46 * f), 3.4 * f)
		for k in 2: Effets.tache(P, o + d * randf_range(.15, 1.1) * f + Vector3(randf_range(-.2, .2), 0., randf_range(-.2, .2)), randf_range(.12, .34) * f, .22)

func _couper_en_deux(j: Joueur) -> void:
	var o: Vector3 = corps[j.id].bassin_monde() + Vector3.UP * .12
	var w := P.wendigo
	var bas_ := j.corps.trancher()
	add_child(bas_)
	_restes.append(bas_)
	bas_.set_meta("tenu", true)
	Effets.explosion(P, o, w.global_basis.z.normalized() + Vector3.DOWN * .15, 1.5)
	Effets.explosion(P, o, Vector3.UP, .8)
	Sons.jouer("chair", o, 11., 1., 90.)
	Sons.jouer("dechire_l", o, 8., 1., 70.)
	Sons.jouer("os", o, 9., 1., 80.)
	for i in 3: get_tree().create_timer(.25 + i * .3).timeout.connect(func(): if is_instance_valid(j): Effets._gouttes(P, j.corps.os_monde("spine_01"), Vector3.DOWN, 70, 2.4); Effets.tache(P, j.corps.os_monde("spine_01"), .5, .2, 0., "f"))
	if j.local:
		P.interface.coup(90.)
		P.interface.trou_noir(.85)

var _restes: Array[Node3D] = []
func _creuser(o: Vector3, r: float, fond: float) -> void:
	for i in 6:
		var a := i * TAU / 6.
		P.neige.add_footprint(Vector3(o.x + cos(a) * r * .45, P.monde.sol(o.x, o.z), o.z + sin(a) * r * .45), a, r * .62, r * .62, fond)

func _trou_rouge(o: Vector3) -> void: # la croûte retombe en blocs autour d'un puits rouge
	var g := Node3D.new()
	add_child(g)
	g.global_position = o
	_restes.append(g)
	while _restes.size() > 6: _restes.pop_front().queue_free()
	var puits := Decal.new()
	puits.texture_albedo = load("res://tex/sang_f1.png")
	puits.texture_orm = load("res://tex/sang_f1_orm.png")
	puits.modulate = Color(.32, .25, .25, 1.)
	puits.size = Vector3(1.9, 1.4, 1.9)
	g.add_child(puits)
	for i in 5: Effets.tache(P, o + Vector3(randf_range(-1., 1.), 0., randf_range(-1., 1.)), randf_range(.25, .7), 0., 1.)
	var h := RandomNumberGenerator.new()
	h.seed = int(o.x * 31. + o.z * 17.)
	for i in 30:
		var b := MeshInstance3D.new()
		b.mesh = Avalanche.bloc(P.boules._mat)
		b.material_override = P.boules._mat
		var a := h.randf() * TAU
		var r := h.randf_range(.46, .60) if i < 18 else h.randf_range(.65, 1.5)
		var k := h.randf_range(1.6, 3.6) if i < 18 else h.randf_range(.5, 1.6)
		var q_ := Vector3(cos(a) * r, 0., sin(a) * r)
		q_.y = P.monde.sol(o.x + q_.x, o.z + q_.z) + P.monde.neige(o.x + q_.x, o.z + q_.z) * .82 - o.y
		b.position = q_
		b.rotation = Vector3(h.randf(), h.randf(), h.randf()) * TAU
		b.scale = Vector3(k * h.randf_range(.7, 1.4), k * .62, k)
		g.add_child(b)

func _lueur(j: Joueur, c: Dictionary, haut: Vector3, u: float, dt: float) -> void:
	# Sa lampe est restée allumée. On la voit passer sous la neige, s'éloigner, puis plus rien.
	if not c.has("lueur"):
		var l := OmniLight3D.new()
		l.light_color = Color(1., .80, .52)
		l.omni_range = 1.7
		l.omni_attenuation = 1.6
		add_child(l)
		c.lueur = l
		c.cap = float(j.id * 53 % 360) * .0174 + haut.x
	var l: OmniLight3D = c.lueur
	if u > 2.1:
		l.queue_free()
		c.erase("lueur")
		c.fait["parti2"] = true
		return
	if c.fait.has("parti2"): return
	var d := Vector3(sin(c.cap), 0., cos(c.cap)) * 4.4 * u
	var o := haut + d
	o.y = P.monde.sol(o.x, o.z) + P.monde.neige(o.x, o.z) + .16
	l.global_position = o
	l.light_energy = 0. if j.local else 2.4 * smoothstep(2.1, 1.2, u) * (1. if sin(u * 41.) * sin(u * 17.) < .55 else .15)
	c.sil = float(c.get("sil", 0.)) - dt
	if c.sil < 0.:
		c.sil = .17
		P.neige.kick(o, Vector3.UP * .9, 5)
		Sons.jouer("croute", o, -9., 1., 30.)

func _lacher_bras(id: int, v: Vector3) -> void:
	if not bras.has(id) or not is_instance_valid(bras[id].noeud): return
	var b: RigidBody3D = bras[id].noeud
	bras[id].tenu = false
	b.freeze = false
	b.linear_velocity = v
	b.angular_velocity = Vector3(6., 3., 8.)

func _decapiter(j: Joueur) -> void:
	var o: Vector3 = corps[j.id].tete_monde()
	j.corps.sans_tete()
	Effets.explosion(P, o, Vector3.UP, 1.1)
	Sons.jouer("os", o, 8., 1., 70.)
	Sons.jouer("chair", o, 8., 1., 70.)
	if j.local: P.interface.trou_noir(.10)

func _debout(j: Joueur) -> void:
	j.action = {}
	j.progres = 0.
	j.corps.rotation = Vector3(0, PI, 0)
	j.corps.chevilles = true
	if j.local:
		j.armes.visible = true
		j.corps.vue_complete(false)
		j.corps.montrer_tete(true)

# ---------- Après
func _soins(dt: float) -> void:
	var c := P.wendigo.corps3d if P.wendigo else null
	for r in _restes: # les jambes pendent à son poing jusqu'à ce qu'il les jette
		if is_instance_valid(r) and r is RigidBody3D and r.get_meta("tenu", false) and c:
			var main: Vector3 = P.wendigo.global_transform * c.p[c.id.mainD]
			if genre() != "ecartele" or cours.values()[0].t > LACHE.ecartele:
				r.set_meta("tenu", false)
				r.freeze = false
				r.linear_velocity = -P.wendigo.global_basis.x * 3. + Vector3.UP * 2.
				r.angular_velocity = Vector3(3., 2., 6.)
			else:
				var ax: Vector3 = (main - P.wendigo.global_transform * c.p[c.id.mainG]).normalized()
				r.global_transform = Transform3D(Basis(P.wendigo.global_basis.z.normalized().cross(ax).normalized(), -ax, P.wendigo.global_basis.z.normalized()).orthonormalized(), main)
	for id in bras:
		var b: Dictionary = bras[id]
		if not is_instance_valid(b.noeud): continue
		if b.tenu and c: # dans la main de la bête
			var w := P.wendigo
			var i: int = c.id.mainD
			b.noeud.freeze = true
			b.noeud.global_transform = Transform3D(Basis(w.global_basis.get_rotation_quaternion() * c.q[i] * c.rq[i].inverse()) * Basis(Vector3.FORWARD, PI * .5), w.global_transform * c.p[i].lerp(c.p[c.id.doigt1bD], .72) + Vector3.DOWN * c.enfonce)
		elif b.porteur and P.joueurs.has(b.porteur):
			var j: Joueur = P.joueurs[b.porteur]
			b.noeud.freeze = true
			b.noeud.global_transform = j.tete.global_transform * Transform3D(Basis(Vector3(.3, 1., 0.).normalized(), 2.2), Vector3(-.34, -.42, -.52)) if j.local else j.global_transform * Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(-.35, 1.0, -.25))
	for id in manque:
		var j: Joueur = P.joueurs.get(id)
		if not j or garrot.has(id) or j.mort: continue
		if j.local and j.vivant() and not corps.has(id):
			j.vie = maxf(0., j.vie - dt * .55)
			if j.vie <= 0.: P.demander("tombe", [])
		if randf() < dt * 1.6: Effets.goutte(P, j.corps.moignon())

func actions(j: Joueur, aj: Callable) -> void:
	for id in cours:
		var x: Joueur = P.joueurs.get(id)
		if x and x != j and cours[id].genre == "neige" and cours[id].suite == "": aj.call(x.global_position, 2.7, "Tenir " + x.nom, "tenir", [id], 2.4)
	for id in manque:
		if garrot.has(id): continue
		var x: Joueur = P.joueurs.get(id)
		if x and x != j and x.vivant(): aj.call(x.global_position, 2., "Serrer un garrot à " + x.nom, "garrot", [id], 2.6)
	for id in bras:
		var b: Dictionary = bras[id]
		if b.tenu or b.porteur or not is_instance_valid(b.noeud): continue
		var x: Joueur = P.joueurs.get(id)
		aj.call(b.noeud.global_position, 2., "Ramasser ton bras" if id == j.id else "Ramasser le bras de " + (x.nom if x else "?"), "bras", [id], .8)
	if P.lieux.dedans(j.global_position) == "": return
	for id in manque:
		var x: Joueur = P.joueurs.get(id)
		if x and x != j and garrot.has(id) and bras.has(id) and bras[id].porteur == j.id: aj.call(x.global_position, 2.4, "Recoudre le bras de " + x.nom, "recoudre", [id], 6.)

func action_propre(j: Joueur) -> Dictionary: # rien d'autre sous la main : on s'occupe de soi
	if not manque.has(j.id): return {}
	if not garrot.has(j.id): return {tx = "Te faire un garrot", k = "garrot", a = [j.id], d = 3.4}
	if bras.has(j.id) and bras[j.id].porteur == j.id and P.lieux.dedans(j.global_position) != "": return {tx = "Te recoudre le bras", k = "recoudre", a = [j.id], d = 7.}
	return {}
func demander(k: String, a: Array, j: Joueur) -> bool: # hôte
	if k not in ["garrot", "bras", "recoudre", "tenir"]: return false
	var id: int = a[0] if a.size() and a[0] is int else 0
	if k == "tenir": # à deux, on est plus fort que ce qui tire
		if cours.has(id) and cours[id].genre == "neige" and P.joueurs.has(id) and P.joueurs[id].global_position.distance_to(j.global_position) < 3.4: lacher(id, true)
		return true
	var x: Joueur = P.joueurs.get(id)
	if not x or not manque.has(id): return true
	if k == "bras" and (not bras.has(id) or bras[id].porteur or bras[id].tenu): return true
	if k != "bras" and x.global_position.distance_to(j.global_position) > 3.2: return true
	if k == "recoudre" and (not garrot.has(id) or not bras.has(id) or bras[id].porteur != j.id): return true
	if P.en_ligne(): _soin.rpc(k, id, j.id)
	else: _soin(k, id, j.id)
	return true

@rpc("authority", "call_local", "reliable")
func _soin(k: String, id: int, qui: int) -> void:
	var x: Joueur = P.joueurs.get(id)
	var j: Joueur = P.joueurs.get(qui)
	if not x or not j: return
	match k:
		"garrot":
			garrot[id] = true
			Sons.jouer("sangle", x.global_position + Vector3.UP, -2., .9, 15.)
			x.corps.bander(true)
		"bras":
			bras[id].porteur = qui
			Sons.jouer("chair", j.global_position, -10., 1.2, 8.)
		"recoudre":
			bras[id].noeud.queue_free()
			bras.erase(id)
			manque.erase(id)
			garrot.erase(id)
			recousu[id] = true
			x.corps.recoudre("l")
			x.vie = minf(100., x.vie + 45.)
			Sons.jouer("tissu", x.global_position + Vector3.UP, -2., .8, 15.)
