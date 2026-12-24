extends RefCounted
## Sous terre il est chez lui : à quatre pattes, à plat ventre dans le boyau. Dans le noir il ne voit rien,
## mais il entend chaque pas. Une lampe allumée en ligne droite le guide aussi sûrement.
var g: Grottes
var active := false
var attente := 34.
var humeur := "rode"     # rode, ecoute, fonce, frappe, part
var t := 0.
var duree := 0.
var route: Array[Vector3] = []
var but := Vector3.INF
var recharge := 0.
var victime: Joueur
var touche := false
var gronde := 5.
var hasard := RandomNumberGenerator.new()

func _dessous() -> Array[Joueur]:
	var l: Array[Joueur] = []
	for j: Joueur in g.p.joueurs.values(): if j.vivant() and Grottes.dans(j.global_position): l.append(j)
	return l

func penser(dt: float) -> void:
	var w := g.p.wendigo
	if not w or w.etat == "mort" or w.etat == "film": return
	var l := _dessous()
	if active and w.etat != "grotte": quitter(); return
	if l.is_empty():
		if active:
			quitter()
			w.calme = minf(w.calme, 14.) # il ressort derrière eux si la nuit est tombée
		attente = maxf(attente, 22.)
		return
	if not active:
		if w.visible and w.etat != "absent": return
		attente -= dt
		if attente <= 0.: entrer(l[hasard.randi() % l.size()])
		return
	_vivre(l, dt)

func entrer(j: Joueur, ici := Vector3.INF) -> bool:
	var w := g.p.wendigo
	var choix := ici
	var note := INF
	if not choix.is_finite():
		for k in g.points:
			var o: Vector3 = g.points[k][0]
			var d := o.distance_to(j.global_position)
			if d < 15. or d > 38. or g.p.vue(j.global_position + Vector3.UP * 1.4, o + Vector3.UP): continue
			var n := absf(d - 22.) + hasard.randf() * 9.
			if n < note: note = n; choix = o
	if not choix.is_finite(): attente = 8.; return false
	active = true
	duree = hasard.randf_range(70., 130.)
	w.passer("grotte", 1.)
	w.global_position = choix
	w.hauteur = 0.
	w.leve = 0.
	w.v = 0.
	w.visible = true
	w.corps.collision_layer = 4
	humeur = "rode"
	but = j.global_position + Vector3(hasard.randfn(0., 7.), 0, hasard.randfn(0., 7.))
	route = g.chemin(choix, but)
	g.p.rpc_tous("_son", ["bete_grogne", choix, -2.])
	return true

func quitter() -> void:
	var w := g.p.wendigo
	active = false
	attente = hasard.randf_range(45., 95.)
	w.bas = false
	if w.etat != "mort":
		w.etat = "absent"
		w.visible = false
		w.corps.collision_layer = 0

func blesse() -> void:
	humeur = "part"
	t = 14.
	_loin()

func _loin() -> void:
	var w := g.p.wendigo
	var note := -INF
	for k in g.points:
		var o: Vector3 = g.points[k][0]
		var d := o.distance_to(w.global_position)
		for j in _dessous(): d = minf(d, o.distance_to(j.global_position) * 1.4)
		if d > note: note = d; but = o
	route = g.chemin(w.global_position, but)

func _percevoir(l: Array[Joueur]) -> Joueur:
	var w := g.p.wendigo
	var nez := w.global_position + Vector3.UP * .8
	for j in l: # la lampe, ou un corps tout proche
		var d := j.global_position.distance_to(nez)
		if g.p.veille.caches.has(j.id): continue
		if (d < 2.6 or j.lampe_on and d < 20.) and g.p.vue(nez, j.global_position + Vector3.UP * .8): return j
	var fort := 0.
	for b in g.p.bruits:
		if not Grottes.dans(b[0]): continue
		var d: float = nez.distance_to(b[0])
		if d < b[1] * 1.5 and b[1] / (d + 1.) > fort: # la roche porte les bruits
			fort = b[1] / (d + 1.)
			var flou := clampf(d * .10, 0., 2.5)
			but = (b[0] as Vector3) + Vector3(hasard.randfn(0., flou), 0, hasard.randfn(0., flou))
	if fort > 0. and humeur in ["rode", "ecoute"]:
		route = g.chemin(w.global_position, but)
		humeur = "fonce" if fort > 1.6 else "rode"
		t = 6.
	return null

func _vivre(l: Array[Joueur], dt: float) -> void:
	var w := g.p.wendigo
	t -= dt
	duree -= dt
	recharge -= dt
	gronde -= dt
	var vu := _percevoir(l) if humeur != "part" else null
	if vu and humeur != "frappe":
		if humeur != "fonce": g.p.rpc_tous("_son", ["bete_cri", w.global_position, -1.])
		humeur = "fonce"
		t = 4.
		but = vu.global_position
		if route.is_empty() or route[-1].distance_to(but) > 2.: route = g.chemin(w.global_position, but)
		w.regard = but + Vector3.UP * 1.3
		if w.global_position.distance_to(but) < 2.5 and recharge <= 0.:
			humeur = "frappe"
			victime = vu
			touche = false
			t = .95
			recharge = 3.2
			w.corps3d.faire("morsure" if w.bas else "frappe", .1)
	if gronde <= 0.:
		gronde = hasard.randf_range(4., 10.)
		g.p.rpc_tous("_son", [["bete_souffle", "bete_grogne", "os"][hasard.randi() % 3], w.global_position + Vector3.UP * .7, -3.])
	var vit := 0.
	match humeur:
		"rode":
			vit = 1.55
			if route.is_empty():
				humeur = "ecoute"
				t = hasard.randf_range(2.5, 6.)
		"ecoute":
			if t <= 0.:
				if duree <= 0.:
					humeur = "part"
					t = 20.
					_loin()
				else: # il ratisse, plutôt vers le dernier bruit
					var clefs: Array = g.points.keys()
					var meilleur := INF
					for i in 10:
						var o: Vector3 = g.points[clefs[hasard.randi() % clefs.size()]][0]
						var n := o.distance_to(l[0].global_position) * hasard.randf_range(.5, 1.5)
						if n < meilleur and o.distance_to(w.global_position) > 5.: meilleur = n; but = o
					route = g.chemin(w.global_position, but)
					humeur = "rode"
		"fonce":
			vit = 5.6
			if route.is_empty() or t < -3.:
				humeur = "ecoute"
				t = hasard.randf_range(2., 4.)
		"frappe":
			if is_instance_valid(victime):
				w.tourner_vers(victime.global_position, dt, 3.)
				if t < .36 and not touche:
					touche = true
					var v := victime.global_position - w.global_position
					if v.length() < 2.8 and w.global_basis.z.dot(v.normalized()) > .4 and victime.vivant(): g.p.blesser_joueur(victime, 34.)
			if t <= 0.:
				humeur = "part" if hasard.randf() < .6 else "ecoute"
				t = 12. if humeur == "part" else 2.
				if humeur == "part": _loin()
		"part":
			vit = 4.6
			if route.is_empty() or t <= 0.:
				var cache := true
				for j in l: if g.p.vue(j.global_position + Vector3.UP * 1.4, w.global_position + Vector3.UP * .8): cache = false
				if cache: quitter(); return
				humeur = "ecoute"
				t = 3.
	_bouger(vit, dt)

func _bouger(vit: float, dt: float) -> void:
	var w := g.p.wendigo
	var o := w.global_position
	while route.size() and Vector2(route[0].x - o.x, route[0].z - o.z).length() < .7: route.pop_front()
	var devant := w.global_basis.z
	var libre := minf(g.plafond(o.x, o.z), minf(g.plafond(o.x + devant.x * 1.2, o.z + devant.z * 1.2), g.plafond(o.x - devant.x * .8, o.z - devant.z * .8)))
	w.bas = libre > .5 and libre < (2.3 if w.bas else 2.05)
	if w.bas: vit = minf(vit, 2.1 if vit > 3. else 1.0)
	if route.size():
		w.tourner_vers(route[0], dt, 3.4 if vit > 3. else 2.2)
		var vers := Vector3(route[0].x - o.x, 0, route[0].z - o.z).normalized()
		vit *= clampf(devant.dot(vers), .12, 1.)
		if humeur != "fonce": w.regard = route[0] + Vector3.UP * .8
	else: vit = 0.
	w.v = lerpf(w.v, vit, 1. - exp(-dt * 5.))
	var dresse: bool = humeur == "ecoute" and libre > 3.3
	w.leve = move_toward(w.leve, 1. if dresse else 0., dt * .9)
	var n := o + devant * w.v * dt
	if route.size(): # rester au milieu du passage
		var vers := Vector3(route[0].x - o.x, 0, route[0].z - o.z).normalized()
		n = o + devant.lerp(vers, .55).normalized() * w.v * dt
	if g.plafond(n.x, n.z) < .7: n = o.move_toward(route[0] if route.size() else o, w.v * dt)
	n.y = lerpf(o.y, g.sol(n.x, n.z), 1. - exp(-dt * 12.))
	w.global_position = n
	w.animer(dt)
