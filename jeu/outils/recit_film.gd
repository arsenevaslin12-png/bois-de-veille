extends Node
## « La première nuit » : une histoire de soixante-quinze secondes, tournée dans le jeu.
## Les plans à la première personne passent par les vraies commandes. Le son est celui du jeu.
const IPS := 30.
const PLANS := [["aube", 5.2], ["skis", 5.0], ["descente", 6.4], ["passage", 3.2], ["arbre", 6.2], ["chasse", 8.2], ["feu", 5.4], ["refuge", 5.2],
	["veilleurs", 8.6], ["marque", 3.6], ["bete", 8.2], ["fuite", 4.2], ["poursuite", 4.4], ["porte", 6.0], ["vitre", 9.6], ["titre", 3.4]]
var P: Partie
var n := 0
var img := 0
var pret := false
var noir := ColorRect.new()
var titre := Label.new()
var heure_l := Label.new()
var ami: Joueur
var garde: Humain
var bete: Bete
var harde := []
var pist := []
var o := Vector3.ZERO
var point := Vector3.ZERO
var scene_a := []
var scene_b := []
var cam: Camera3D
var bougie := OmniLight3D.new()
var seuls := []

func _ready() -> void:
	process_priority = 90
	seed(71)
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
	var filtre: bool = P.arg.get("filtre", "") == "1"
	P.interface.grain = .50 if filtre else 0.
	P.interface.teinte = .80 if filtre else 0.
	P.moi.invul = 1e7
	P.ciel.vitesse = 0.
	P.get_node("Ambiance").set_process(false)
	pist = load("res://outils/ski.gd").new().piste(P)
	scene_a = clairiere(9.5, 5, 1.9, .95, .12)
	scene_b = clairiere(14., 12, 1.7, 1.5, .2)
	print("LIEUX ", scene_a, scene_b)
	garde = Humain.new(Color(.62, .30, .20))
	P.add_child(garde)
	ami = Joueur.new()
	ami.partie = P
	ami.id = 2
	ami.nom = "Lina"
	ami.couleur = Partie.COULEURS[1]
	ami.variante = 2
	P.add_child(ami)
	P.joueurs[2] = ami
	P.add_child(bougie)
	bougie.light_color = Color(1., .60, .30)
	bougie.omni_range = 5.
	bougie.shadow_enabled = true
	for b in P.betes: _ranger(b)
	var toile := CanvasLayer.new()
	toile.layer = 40
	add_child(toile)
	noir.color = Color.BLACK
	noir.size = get_viewport().get_visible_rect().size
	toile.add_child(noir)
	for l: Label in [titre, heure_l]:
		l.add_theme_font_override("font", P.interface.police)
		toile.add_child(l)
	titre.text = "BOIS DE VEILLE"
	titre.add_theme_font_size_override("font_size", 104)
	titre.size = get_viewport().get_visible_rect().size
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titre.modulate.a = 0.
	heure_l.add_theme_font_size_override("font_size", 25)
	heure_l.position = Vector2(56, 824)
	cam = P.cam
	seuls = P.arg.plans.split(",") if P.arg.has("plans") else []
	n = -1
	_suivant()
	pret = true

# ---------- Repérages : des lieux dégagés, cherchés dans la vraie carte
func arbres_sur(a: Vector3, b: Vector3, marge: float) -> int:
	var m := P.monde
	var d := Vector2(b.x - a.x, b.z - a.z)
	var l := d.length()
	var u := d / maxf(l, .01)
	var vus := {}
	for s in range(0, int(l) + 5, 4):
		var c := Vector2(a.x, a.z) + u * s
		for i in range(-1, 2): for j in range(-1, 2):
			for k in m.cases.get(Vector2i(floori(c.x / 8.) + i, floori(c.y / 8.) + j), []):
				var q := Vector2(m.A[k * 6] - a.x, m.A[k * 6 + 2] - a.z)
				var av := q.dot(u)
				if av < -marge or av > l or absf(q.cross(u)) > marge: continue
				# Un arbre plus bas que le regard ne gêne pas.
				var cime: float = m.A[k * 6 + 1] + float(m.c.hauteurs[int(m.A[k * 6 + 5])]) * m.A[k * 6 + 3]
				if cime > lerpf(a.y, b.y, clampf(av / l, 0., 1.)) - .6: vus[k] = true
	return vus.size()
func couvert_par_sol(a: Vector3, b: Vector3) -> bool:
	for k in 24:
		var q := a.lerp(b, k / 24.)
		if P.monde.sol(q.x, q.z) + P.monde.neige(q.x, q.z) > q.y - .12: return true
	return false
## Rien de posé là : ni bloc, ni souche, ni branche solide.
func _nu(a: Vector3) -> bool:
	var h := P.monde.sol(a.x, a.z)
	for q in [Vector3.ZERO, Vector3(.7, 0, 0), Vector3(-.7, 0, 0), Vector3(0, 0, .7), Vector3(0, 0, -.7)]:
		var x := P.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(a.x, h + 7., a.z) + q, Vector3(a.x, h - 1.5, a.z) + q, 1))
		if x.is_empty() or absf(x.position.y - P.monde.sol(a.x + q.x, a.z + q.z)) > .25: return false
	return true
## Deux points face à face, sans rien entre eux, avec la forêt derrière le second.
func clairiere(dist: float, graine: int, libre := 2.2, oeil := 1.5, bas := .45) -> Array:
	var h := RandomNumberGenerator.new()
	h.seed = graine
	var mieux := [-1e9, Vector3.ZERO, Vector3.ZERO]
	for e in 14000:
		var a := Vector3(h.randf_range(-165., 165.), 0, h.randf_range(-165., 165.))
		if P.monde.interdit(a.x, a.z, 1.5) or P.monde.neige(a.x, a.z) < .12 or P.monde.pente(a.x, a.z) > .4: continue
		var c := h.randf() * TAU
		var b := a + Vector3(sin(c), 0, cos(c)) * dist
		if maxf(absf(b.x), absf(b.z)) > 180. or P.monde.interdit(b.x, b.z, 1.5) or P.monde.pente(b.x, b.z) > .3 or P.monde.neige(b.x, b.z) < .1: continue
		if P.monde.voie(b.x, b.z).z < 4. or not P.lieux.libre(b.x, b.z, 7.) or not P.lieux.libre(a.x, a.z, 4.): continue
		var ya := sol(a, oeil)
		var yb := sol(b, bas)
		if not _nu(a) or not _nu(b): continue
		if absf(ya.y - yb.y - 1.) > 2.6 or arbres_sur(a, b, libre) or couvert_par_sol(ya, yb): continue
		var fond := b + (b - a).normalized() * 34.
		var note := minf(arbres_sur(b, fond, 9.), 26.) - absf(ya.y - yb.y - 1.) * 3.
		if note > mieux[0]: mieux = [note, sol(a), sol(b)]
	return [mieux[1], mieux[2]]
## Le point de vue le plus libre autour d'un sujet.
func autour(c: Vector3, dmin: float, dmax: float, haut: float, marge := 2.6) -> Vector3:
	var mieux := [1e9, c + Vector3(dmax, haut, 0)]
	for k in 40: for d: float in [dmin, (dmin + dmax) * .5, dmax]:
		var a := TAU * k / 40.
		var q := sol(c + Vector3(sin(a), 0, cos(a)) * d, haut)
		if maxf(absf(q.x), absf(q.z)) > 200. or P.monde.interdit(q.x, q.z, .6): continue
		var n := arbres_sur(q, c, marge) * 10. + (30. if couvert_par_sol(q, c) else 0.) - d * .02
		if n < mieux[0]: mieux = [n, q]
	return mieux[1]
## Le skieur choisit la ligne la plus libre devant lui, comme le ferait un joueur.
var _ligne := 0.
func tracer(dt: float) -> void:
	if img % 5 == 0:
		var m := [-1e9, P.ski.cap]
		for k in range(-7, 8):
			var c: float = P.ski.cap + k * .11
			var f := Vector3(-sin(c), 0, -cos(c))
			var q := P.moi.global_position
			var y := q.y
			var note := -absf(k) * .35
			for s in 13:
				q += f * 1.6
				var h := P.monde.sol(q.x, q.z)
				if maxf(absf(q.x), absf(q.z)) > 190. or P.monde.interdit(q.x, q.z, 1.) or not P.troncs(Vector3(q.x, 0, q.z), 1.35).is_empty() or P.monde.voie(q.x, q.z).z < 1.4: break
				note += 1. + clampf((y - h) * 1.5, -1.6, .9) + (.0 if P.monde.neige(q.x, q.z) > .06 else -.7)
				y = h
			if note > m[0]: m = [note, c]
		_ligne = m[1]
	P.moi.rotation.y = lerp_angle(P.moi.rotation.y, _ligne, 1. - exp(-dt * 2.6))

## Un tronc isolé au bas d'une pente douce, de quoi prendre de l'élan.
func _trouver_arbre() -> void:
	var m := 1e9
	for a in range(-18, 19):
		for b in range(-18, 19):
			for k in P.troncs(pist[1] + Vector3(a * 8, 0, b * 8), 4.):
				if maxf(absf(k.x), absf(k.y)) > 175. or P.monde.neige(k.x, k.y) < .16 or k.z < .16 or k.z > .34: continue
				var g := P.ski.pente(Vector3(k.x, 0, k.y))
				if g.length() < .06 or g.length() > .32: continue
				var c := atan2(g.x, g.y)
				var d := Vector3(k.x + sin(c) * 10., 0, k.y + cos(c) * 10.)
				var libre := P.troncs(Vector3(k.x, 0, k.y), 2.2).size() <= 1
				for s in 5: libre = libre and P.troncs(d.lerp(Vector3(k.x, 0, k.y), s * .18), 1.3).is_empty() and not P.monde.interdit(d.x, d.z, 1.)
				if not libre or not _nu(d): continue
				var f := Vector3(-sin(c), 0, -cos(c))
				var cote := Vector3(-f.z, 0, f.x)
				var vue := sol(Vector3(k.x, 0, k.y) + cote * 3.6 - f * 1.4, 1.4)
				var n := arbres_sur(vue, sol(Vector3(k.x, 0, k.y) - f * .8, .9), .5) * 5. + (4. if not _nu(vue) else 0.) + absf(g.length() - .17)
				if n < m:
					m = n
					point = sol(d)
					_ligne = c
	print("ARBRE ", m, " ", point)

func _ranger(b: Bete) -> void:
	b.hide()
	b.repos = true
	b.ap.active = false
	b.position = Vector3(175., -25., 175.)

func sol(v: Vector3, h := 0.) -> Vector3: return Vector3(v.x, P.monde.sol(v.x, v.z) + P.monde.neige(v.x, v.z) * .6 + h, v.z)
func viser(a: Vector3, b: Vector3, champ: float) -> void:
	cam.look_at_from_position(a, b)
	cam.fov = champ
func dehors() -> void:
	cam = P.cam
	cam.near = .03
	cam.make_current()
	P.moi.armes.visible = false
func yeux(v: Vector3, cap: float, tang := 0.) -> void:
	P.ski._vue(P.moi, false)
	cam = P.moi.cam
	cam.make_current()
	P.moi.armes.visible = true
	P.moi.global_position = Vector3(v.x, maxf(v.y, P.monde.sol(v.x, v.z) + .05), v.z)
	P.moi.velocity = Vector3.ZERO
	P.moi.rotation.y = cap
	P.moi.pitch = tang
	P.monde.suivre(P.moi.global_position)
func cap_vers(a: Vector3, b: Vector3) -> float: return atan2(a.x - b.x, a.z - b.z)
func son(nom: String, ou = null, db := 0., ton := 1., portee := 60.) -> void: Sons.jouer(nom, ou, db, ton, portee)
func heure(h: float) -> void:
	P.ciel.heure = h
	P.ciel.maj()
	heure_l.text = "%02d:%02d" % [int(h), int(fmod(h, 1.) * 60.)]

func _suivant() -> void:
	n += 1
	while n < PLANS.size() and seuls.size() and PLANS[n][0] not in seuls: n += 1
	img = 0
	if n >= PLANS.size():
		pret = false
		print("FIN ", Engine.get_frames_drawn())
		get_tree().quit()
		return
	print("PLAN ", PLANS[n][0], " ", Engine.get_frames_drawn())
	P.auto_dir = Vector2.ZERO
	P.auto_e = false
	P.auto_court = false
	P.moi.tire = false
	P.moi.accroupi = false
	P.moi.lampe_on = false
	P.moi.armes.choisir("lampe")
	P.interface.micro.radio = false
	P.interface.micro.emet = false
	for i in P.ski.paires.size(): if P.ski.paires[i].qui: P.ski._paire(i, 0, P.ski.paires[i].o, P.ski.paires[i].cap)
	garde.hide()
	ami.hide()
	ami.lampe_on = false
	ami.cible_p = Vector3(170, P.monde.sol(170, 170), 170)
	ami.global_position = ami.cible_p
	bougie.hide()
	for b in harde: _ranger(b)
	harde.clear()
	P.wendigo.hide()
	P.wendigo.etat = "absent"
	P.secte.vider()
	ouvrir(PLANS[n][0])
	P.monde.suivre(cam.global_position if cam == P.cam else P.moi.global_position)

func ouvrir(k: String) -> void:
	var L := P.lieux.L
	match k:
		"aube":
			heure(7.75)
			dehors()
			o = P.veille.sites.tour.centre
			var m := 1e9
			for az in 72: for d: float in [24., 30., 38., 46.]:
				for h: float in [-4., 1., 6.]:
					var q := o + Vector3(sin(az * TAU / 72.) * d, h, cos(az * TAU / 72.) * d)
					if q.y < P.monde.sol(q.x, q.z) + 2.: continue
					var c := arbres_sur(q, o + Vector3.DOWN * 4., 3.2) * 10. + absf(h) * .3 - d * .05
					if c < m:
						m = c
						point = q
			print("TOUR ", m)
			son("vent_arbres", o, -7., 1., 90.)
			son("corbeau", o + Vector3(-20, 8, 10), -2., 1., 140.)
		"skis":
			heure(8.6)
			var q: Dictionary = P.ski.paires[0]
			var a: Vector3 = q.o + Vector3(sin(q.cap), 0, cos(q.cap)) * 3.4 + Vector3(.5, 0, 0)
			yeux(a, cap_vers(a, q.o), -.12)
		"descente", "fuite":
			heure(9.4 if k == "descente" else 23.2)
			yeux(pist[1] + Vector3.UP * .3, pist[2], -.17)
			P.ski._paire(1, P.moi.id, P.moi.global_position, 0.)
			P.ski.cap = pist[2]
			var f := Vector3(-sin(pist[2]), 0, -cos(pist[2]))
			P.moi.velocity = f * (2.5 if k == "descente" else 6.)
			P.moi.lampe_on = k == "fuite"
			P.auto_dir = Vector2(0, -1)
			P.auto_court = true
		"arbre":
			heure(10.2)
			_trouver_arbre()
			yeux(point + Vector3.UP * .1, _ligne, -.06)
			P.ski._paire(1, P.moi.id, P.moi.global_position, 0.)
			P.ski.cap = _ligne
			P.moi.velocity = Vector3(-sin(_ligne), 0, -cos(_ligne)) * 9.5
		"vitre":
			heure(23.6)
			var fen: Dictionary = P.fenetres.baies["meules/0"]
			var a: Vector3 = fen.centre - fen.normal * 2.3
			yeux(Vector3(a.x, fen.plancher + .02, a.z), atan2(-fen.normal.x, -fen.normal.z), .02)
			for f in P.lieux.foyers: f.feu = 0.
			P.moi.lampe_on = true
			P.wendigo.show()
			P.wendigo.entree.demarrer("meules/0", true)
			for i in 66: P.wendigo.entree.avancer(1. / IPS)
		"passage", "poursuite":
			heure(9.5 if k == "passage" else 23.25)
			dehors()
			P.ski._paire(2, 2, ami.global_position, 0.)
			ami.show()
			ami.lampe_on = k == "poursuite"
			_skieur(0., 0.)
		"chasse":
			heure(14.6)
			o = scene_a[1]
			var a: Vector3 = scene_a[0]
			yeux(a, cap_vers(a, o), -.03)
			P.moi.accroupi = true
			P.moi.fleches = 6
			P.moi.armes.choisir("arc")
			var av := (o - a).normalized()
			var lat := av.cross(Vector3.UP)
			for i in 3: _bete("cerf", i, o + [Vector3.ZERO, lat * 2.9 + av * 2., lat * -3.2 + av * 3.4][i], cap_vers(a, o) + [1.5, .6, -1.9][i])
		"feu":
			heure(18.45)
			dehors()
			o = L.camp.p
			for f in P.lieux.foyers: if f.pos.distance_to(L.camp.p) < 4.: o = f.pos
			garde.show()
			garde.global_position = sol(o + Vector3(-.25, 0, -1.75))
			garde.rotation.y = 0.
			son("poele", o, 2., 1., 30.)
		"refuge":
			heure(20.2)
			o = L.meules.dedans
			var c: Vector3 = L.meules.noeud.global_transform * Vector3(-.2, 0., -1.5)
			var f: Vector3 = L.meules.noeud.global_transform * Vector3(-1.4, .7, -6.9)
			yeux(c, cap_vers(c, f), -.04)
			son("poele", f, 0., 1., 20.)
			son("vent_cabane", c + Vector3(3, 2, 0), -9., 1., 20.)
		"veilleurs":
			heure(21.7)
			o = scene_b[1]
			var a: Vector3 = scene_b[0]
			yeux(a, cap_vers(a, o), -.04)
			var av := (o - a).normalized()
			var lat := av.cross(Vector3.UP)
			P.moi.lampe_on = true
			P.secte._changer(P.secte.VEILLE)
			for i in 6: P.secte.groupe[i].hide()
			for q in [[0, lat * -2.7 - av * 1.2], [3, lat * .4 + av * 1.6], [4, lat * 3.1]]:
				var g: Node3D = P.secte.groupe[q[0]]
				g.position = sol(o + q[1])
				g.rotation.y = atan2(a.x - g.position.x, a.z - g.position.z)
				g.show()
		"marque":
			heure(22.1)
			dehors()
			P.secte._appliquer(true, false)
			o = P.secte.signe.global_position
			bougie.show()
		"bete":
			heure(22.6)
			o = scene_b[1]
			var a: Vector3 = scene_b[0]
			yeux(a, cap_vers(a, o), 0.)
			P.moi.lampe_on = true
			var w := P.wendigo
			w.position = o
			w.rotation.y = cap_vers(a, o)
			w.tactique = "affut"
			w.nuit_decidee = P.jour
			w.visible = true
			w.calme = 0.
			w.cible = P.moi
			w.passer("guette", 5.4)
		"porte":
			heure(23.6)
			var g: Node3D = L.meules.noeud
			var c: Vector3 = g.global_transform * Vector3(-.4, 0., -4.2)
			yeux(c, cap_vers(c, g.global_transform * Vector3(0, 0, .3)), -.02)
			P.moi.lampe_on = true
		"titre": dehors()

func _bete(e: String, i: int, q: Vector3, c: float) -> void:
	var b: Bete = P.betes.filter(func(x): return x.espece == e and not x.mort)[i]
	b.show()
	b.repos = false
	b.activite(3., 3.)
	b.ap.active = true
	b.position = sol(q)
	b.maison = b.position
	b.rotation.y = c
	b.etat = "broute"
	b.t = 14.
	b.v = 0.
	b.vit = 0.
	b.dernier_pas = Vector3.INF
	b.cache_cap = Vector3.ZERO
	b.bouger(.15)
	harde.append(b)

## Une trajectoire de skieur le long de la même piste, avec deux virages.
func _trajet(d: float) -> Vector3:
	var f := Vector3(-sin(pist[2]), 0, -cos(pist[2]))
	var c := Vector3(f.z, 0, -f.x)
	return pist[1] + f * d + c * sin(d * .34) * .75
func _skieur(t: float, avance: float) -> void:
	var d := avance + t * 6.4 + t * t * .35
	var a := _trajet(d)
	ami.cible_p = Vector3(a.x, P.monde.sol(a.x, a.z), a.z)
	var b := _trajet(d + .8)
	ami.cible_r = cap_vers(a, b)
	ami.rotation.y = ami.cible_r
	if t == 0.: ami.global_position = ami.cible_p

func jouer(k: String, t: float, dt: float) -> void:
	var u := clampf(t / float(PLANS[n][1]), 0., 1.)
	var s := u * u * (3. - 2. * u)
	match k:
		"aube": viser(point.rotated(Vector3.UP, 0.) + (o - point) * .16 * s + Vector3(6. * s, -2. * s, 0), o + Vector3(0, -2.4, 0), 44.)
		"skis":
			var q: Dictionary = P.ski.paires[0]
			P.auto_dir = Vector2(0, -.72) if P.moi.global_position.distance_to(q.o) > 1.45 and t < 2.2 else Vector2.ZERO
			P.auto_e = t > 1.7 and t < 3.4 and not P.ski.chausse(P.moi.id)
			if P.ski.chausse(P.moi.id): P.moi.pitch = lerpf(P.moi.pitch, -.52 if t < 3.9 else -.1, 1. - exp(-dt * 3.4))
		"descente", "fuite":
			tracer(dt)
			P.moi.pitch = -.16 + .02 * sin(t * .8)
			if k == "fuite" and img == 40: son("bete_grogne", P.moi.global_position - _f() * 9., 2., .74, 80.)
			if k == "fuite" and img == 96: son("bois", P.moi.global_position - _f() * 6., 1., .7, 50.)
		"arbre":
			P.moi.pitch = -.05
			if t > .75:
				if cam != P.cam:
					cam = P.cam
					cam.make_current()
				var j := P.moi
				var f := Vector3(-sin(_ligne), 0, -cos(_ligne))
				var c := Vector3(-f.z, 0, f.x)
				var q := j.global_position + Vector3.UP * .85 - f * clampf(t - 1.6, 0., .7)
				var q2 := q + c * (3.7 - .1 * t) - f * .9 + Vector3.UP * .55
				q2.y = maxf(q2.y, P.monde.sol(q2.x, q2.z) + P.monde.neige(q2.x, q2.z) + .7)
				viser(q2, q, 46.)
		"vitre":
			var w := P.wendigo
			w.t = 20.
			if w.entree.id != "": w.entree.avancer(dt)
			w.animer(dt)
			P.moi.pitch = lerpf(P.moi.pitch, .03, .05)
			P.auto_dir = Vector2(0, .55) if t > 5.6 and t < 7. else Vector2.ZERO
		"passage":
			_skieur(t, .0)
			var p := _trajet(11.)
			if img == 0: point = autour(p, 3.4, 5.6, .75, 1.3)
			viser(point, ami.global_position + Vector3.UP * .85, 36.)
		"poursuite":
			_skieur(t, 4.)
			var w := P.wendigo
			w.visible = true
			var q := _trajet(maxf(0., 4. + t * 6.4 + t * t * .35 - 5.6 + t * .55))
			w.etat = "charge"
			w.vit = 7.8
			w.v = 7.8
			w.ouv = minf(1., t)
			w.rotation.y = pist[2] + PI
			var avant := w.position
			w.position = Vector3(q.x, P.monde.sol(q.x, q.z), q.z)
			if img == 0: avant = w.position
			w.animer(dt)
			if img % 11 == 0: son("choc_mou", w.position, -2., .55, 40.)
			if img == 20: son("bete_grogne", w.position, 4., .72, 80.)
			var a := _trajet(4. + t * 6.4 + t * t * .35 + 3.6)
			viser(sol(a + Vector3(cos(pist[2]), 0, -sin(pist[2])) * 1.1, .85), ami.global_position + Vector3.UP * 1. - _f() * 1.5, 56.)
		"chasse":
			var b: Bete = harde[0]
			var tete := b.position + Vector3.UP * 1.02 - P.moi.tete.global_position
			var dist := tete.length()
			if not b.mort:
				P.moi.rotation.y = lerp_angle(P.moi.rotation.y, atan2(-tete.x, -tete.z) + .004 * sin(t * 2.1), 1. - exp(-dt * 3.))
				P.moi.pitch = lerpf(P.moi.pitch, atan2(tete.y, Vector2(tete.x, tete.z).length()) + dist * .0016, 1. - exp(-dt * 3.))
			P.moi.tire = t > 1.6 and t < 4.4
			if t > 4.9 and not b.mort: b.toucher(200., _f(), b.position + Vector3.UP)
			for i in harde.size():
				var x: Bete = harde[i]
				if t > 4.6 and i: 
					if img == 139: x.signaler(P.moi.global_position, true)
				if not x.mort and t > 4.6: x.penser(dt)
				x.bouger(dt)
		"feu":
			garde.poser(0., dt, "froid", -.05, -.17)
			garde.ecrire()
			viser(o + Vector3(1.9 - .9 * s, .55 + .12 * s, 2.35 - .25 * s), o + Vector3(-.12, .62, -.6), 47.)
		"refuge":
			P.moi.rotation.y += dt * .035
			var r := t > 1.1
			P.interface.micro.radio = r
			P.interface.micro.emet = r
			if img == 33: son("declic", null, -8., 1.4)
			if img in [52, 88, 121]: son("voix_sifflet", P.moi.global_position + Vector3(.2, 1.2, -.3), -14., .8, 9.)
		"veilleurs":
			P.auto_dir = Vector2(0, -.42) if t < 4.4 else Vector2.ZERO
			P.moi.pitch = -.03 + .02 * sin(t)
			P.moi.rotation.y = cap_vers(scene_b[0], scene_b[1]) + .05 * sin(t * .8)
			if img == 6: son("chant_bas", o, 1., 1., 60.)
			var coupe := (t > 5.2 and t < 5.34) or (t > 5.55 and t < 6.5)
			P.moi.lampe_on = not coupe
			if img in [156, 167, 195]: son("declic", null, -9., 1.2)
			for i in [0, 3, 4]:
				var g: Node3D = P.secte.groupe[i]
				if t > 6. and i != 3: g.hide()
				if t > 6. and i == 3: g.position = sol(P.moi.global_position + _f() * 3.1)
				if not g.visible: continue
				g.rotation.y = atan2(P.moi.global_position.x - g.position.x, P.moi.global_position.z - g.position.z)
				g.geste("guette", false, false)
				g.marcher(0., dt, P.monde, g.position.distance_squared_to(P.moi.global_position), 1., .02, false)
			if img == 196: son("chair", P.moi.global_position, 3., .5, 20.)
		"marque":
			bougie.position = o + Vector3(.7, .15, 1.2)
			bougie.light_energy = 1.5 + .25 * sin(t * 13.) + .2 * sin(t * 7.)
			var g: Node3D = P.lieux.L.meules.noeud
			var z := g.global_transform.basis.z.normalized()
			bougie.position = o + z * 1.1 + Vector3.UP * .2
			viser(o + z * (1.12 - .42 * s) + Vector3.UP * .10 + g.global_transform.basis.x * -.12, o, 46.)
			if img == 12: son("grince", o, -4., .7, 20.)
		"bete":
			var w := P.wendigo
			# Penché comme un cerf, il se redresse, regarde, puis vient.
			w.visible = true
			w.cible = P.moi
			w.regard = P.moi.tete.global_position
			w.leve = smoothstep(1.9, 3.9, t) * (1. - smoothstep(5.7, 6.2, t))
			w.etat = "guette" if t < 5.8 else "charge"
			w.ouv = smoothstep(4.2, 5.4, t)
			w.v = 0. if t < 5.8 else 7.2
			w.vit = w.v
			var vers := P.moi.global_position - w.position
			vers.y = 0.
			w.rotation.y = lerp_angle(cap_vers(scene_b[0], scene_b[1]) + 1.2, atan2(vers.x, vers.z), smoothstep(1.2, 2.6, t))
			if t > 5.8 and vers.length() > 1.5: w.position += vers.normalized() * 7.2 * dt
			w.position.y = P.monde.sol(w.position.x, w.position.z) + P.monde.neige(w.position.x, w.position.z) * .4
			w.animer(dt)
			var v := w.position + Vector3.UP * (1.1 + .7 * w.leve) - P.moi.tete.global_position
			P.moi.rotation.y = lerp_angle(P.moi.rotation.y, atan2(-v.x, -v.z), 1. - exp(-dt * 2.6))
			P.moi.pitch = lerpf(P.moi.pitch, clampf(atan2(v.y, Vector2(v.x, v.z).length()), -.3, .3), 1. - exp(-dt * 2.6))
			if img == 40: son("bois", o, 2., .7, 50.)
			if img == 78: son("bete_grogne", o, 2., .75, 70.)
			if img == 160: son("brame", w.position, 6., .72, 120.)
			P.auto_dir = Vector2(0, .5) if t > 5.4 else Vector2.ZERO
		"porte":
			P.moi.pitch = -.02 + .008 * sin(t * 2.2)
			P.moi.lampe_on = t < 4.1 or (t > 5.05 and t < 5.75)
			var w := P.wendigo
			if t > 4.6:
				var g: Node3D = P.lieux.L.meules.noeud
				var q := g.global_transform * Vector3(-.05, 0., .75)
				w.visible = true
				w.etat = "guette"
				w.position = Vector3(q.x, P.moi.global_position.y - .02, q.z)
				w.rotation.y = atan2(P.moi.global_position.x - q.x, P.moi.global_position.z - q.z)
				w.leve = 1.
				w.v = 0.
				w.ouv = clampf((t - 5.1) * 2., 0., .8)
				w.regard = P.moi.tete.global_position
				w.animer(dt)
			if img == 151: son("bete_grogne", w.position, 6., .72, 40.)
			if img in [48, 60, 72]: son("choc_tronc", P.lieux.L.meules.porte, 3., .7, 30.)
			if img == 123: son("declic", null, -8., 1.1)
			if img == 98: son("voix_sifflet", P.lieux.L.meules.porte + Vector3(1.5, 1, 1), -2., .82, 30.)
		"titre":
			viser(sol(P.lieux.L.camp.p + Vector3(5, 0, 8), 1.6), P.lieux.L.camp.p, 50.)
			titre.modulate.a = smoothstep(.2, 1., t) * (1. - smoothstep(2.9, 3.5, t))

func _f() -> Vector3: return Vector3(-sin(P.moi.rotation.y), 0, -cos(P.moi.rotation.y)) if cam != P.cam else Vector3(-sin(pist[2]), 0, -cos(pist[2]))

func _process(_dt: float) -> void:
	if not pret: return
	var dt := 1. / IPS
	var k: String = PLANS[n][0]
	var t := img / IPS
	var d: float = PLANS[n][1]
	P.t_jeu += dt
	P.vivants.horloge += dt
	P.lieux.maj(P.ciel.nuit(), dt)
	if P.interface.teinte > 0.: P.veille._film()
	jouer(k, t, dt)
	P.monde.suivre(cam.global_position if cam == P.cam else P.moi.global_position)
	var ouvre := .16 if k in ["passage", "fuite", "poursuite", "marque"] else .45
	var ferme := .10 if k in ["descente", "bete", "fuite", "veilleurs"] else .35
	noir.color.a = 1. if k == "titre" else maxf(1. - smoothstep(0., ouvre, t), smoothstep(d - ferme, d - .02, t))
	heure_l.modulate.a = 0. if k in ["titre", "passage", "poursuite", "marque", "arbre"] else .85 * smoothstep(.3, .7, t) * (1. - smoothstep(2., 2.5, t))
	img += 1
	if P.arg.has("cliches") and img in [int(d * IPS * .35), int(d * IPS * .62), int(d * IPS * .88)]:
		RenderingServer.frame_post_draw.connect(_cliche.bind("%02d-%s-%d" % [n + 1, k, int(100. * img / (d * IPS))]), CONNECT_ONE_SHOT)
	if img >= int(d * IPS): _suivant()
func _cliche(nom: String) -> void: get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [P.arg.sortie, nom], .9)
