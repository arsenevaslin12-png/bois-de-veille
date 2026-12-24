extends RefCounted
## Gros plans de contrôle, avec le corps tel qu'il est en jeu : --quoi=betes,tronc,tunnels,secte
var P: Partie
var e
var cam: Camera3D
func viser(o: Vector3, c: Vector3, f := 40.) -> void:
	cam.global_position = o
	cam.look_at(c)
	cam.fov = f
	P.moi.global_position = Vector3(c.x, P.monde.sol(c.x, c.z), c.z) + Vector3(0, 0, 0) if not Grottes.dans(c) else c
	P.monde.suivre(c)
func lancer(e_) -> void:
	e = e_
	P = e.P
	P.set_process(false)
	P.moi.set_physics_process(false)
	P.moi.visible = false
	P.interface.visible = false
	for m in Outils.mailles(P.moi.armes): m.visible = false
	cam = Camera3D.new()
	e.add_child(cam)
	cam.current = true
	e.heure(10.)
	for q in str(P.arg.get("quoi", "betes,tronc,tunnels,secte")).split(","): await call(q)
func clairiere(g: int) -> Array:
	var R = load("res://outils/recit_film.gd").new()
	R.P = P
	var S: Array = R.clairiere(15., g, 2.4, 1.5, .5)
	return [R.sol(S[0]), R.sol(S[1])]
func betes() -> void:
	var S := clairiere(5)
	for b in P.betes: b.visible = false
	for espece in ["cerf", "biche", "loup", "renard", "sanglier", "lievre"]:
		var b: Bete
		for x in P.betes: if (x.espece == espece and not x.biche or espece == "biche" and x.biche) and not b: b = x
		if not b: continue
		b.visible = true
		b.global_position = S[1]
		b.rotation.y = atan2(S[0].x - S[1].x, S[0].z - S[1].z) + 1.45
		b.sursaut = {}
		b.repos = false
		b.couché = 0.
		var l := float(b.S.l)
		var vers: Vector3 = (S[0] - S[1]).normalized()
		for phase in ["debout", "mange", "marche"]:
			b.etat = "va" if phase == "marche" else "guette" if phase == "debout" else "broute" if b.espece == "cerf" else "boit"
			b.vit = 0. if phase != "marche" else float(b.S.marche)
			for i in 260:
				P.t_jeu += 1. / 60.
				b.t = 9. if phase == "mange" else .5
				if phase == "marche":
					b.v = float(b.S.marche)
					var o := b.global_position + b.global_basis.z.normalized() * b.v / 60.
					o.y = P.monde.sol(o.x, o.z)
					b.global_position = o
				else: b.v = 0.
				if i % 20 == 0: b.activite(4., 4.)
				b.montrer(1. / 60.)
				viser(b.global_position + vers * (l * 1.5 + .7) + Vector3.UP * (float(b.S.h) + .25), b.global_position + Vector3.UP * float(b.S.h) * .8, 42.)
				await e.get_tree().process_frame
				if i in [150, 255]: await e.photo("gp-%s-%s-%d" % [espece, phase, i])
			b.global_position = S[1]
		b.etat = "guette"
		for i in 90:
			P.t_jeu += 1. / 60.
			b.v = 0.
			b.montrer(1. / 60.)
			await e.get_tree().process_frame
		viser(b.global_position + (vers.rotated(Vector3.UP, 1.1)) * (l * .9 + .55) + Vector3.UP * (float(b.S.h) + .55), b.posture.encolure.infos[1], 34.)
		for i in 40: await e.get_tree().process_frame
		await e.photo("gp-%s-visage" % espece)
		b.visible = false
func tronc() -> void:
	var w := P.wendigo
	var S := clairiere(5)
	w.visible = true
	w.global_position = S[0]
	var vus := 0
	for a in P.troncs(S[0], 17.):
		if a.z < .15 or vus > 2: continue
		var pied := Vector3(a.x, w.sol(a.x, a.y), a.y)
		var vers := Vector3(S[0].x - a.x, 0, S[0].z - a.y).normalized()
		w.arbre = pied
		w.rayon_tronc = a.z
		var place: Vector3 = pied + vers * (a.z + .52)
		place.y = w.sol(place.x, place.z)
		w.global_position = place
		w.rotation.y = atan2(-vers.x, -vers.z)
		for mode in ["epie", "epieb"]:
			w.etat = "epie"
			w.corps3d.guet_bas = mode == "epieb"
			w.cote = 1.
			w.leve = 1.
			w.corps3d.faire(mode + "_entre", .1)
			for i in 200:
				w.t = 9.
				w.regard = pied - vers * 9. + Vector3.UP * 1.6
				w.corps3d.oisif = 9.
				w.animer(1. / 60.)
				var h := 1.5 if mode == "epie" else 1.
				viser(pied - vers.rotated(Vector3.UP, .75) * 2.6 + Vector3.UP * (h + .3), pied + Vector3.UP * h, 48.)
				await e.get_tree().process_frame
			await e.photo("gp-tronc-%d-%s-a" % [vus, mode])
			viser(pied - vers * 1.9 + Vector3.UP * (1.7 if mode == "epie" else 1.2), pied + Vector3.UP * (1.5 if mode == "epie" else 1.), 50.)
			await e.img(4)
			await e.photo("gp-tronc-%d-%s-f" % [vus, mode])
			viser(pied + vers.rotated(Vector3.UP, 1.3) * 2.6 + Vector3.UP * 1.9, pied + Vector3.UP * 1.3, 48.)
			await e.img(4)
			await e.photo("gp-tronc-%d-%s-b" % [vus, mode])
		w.etat = "grimpe"
		w.hauteur = 3.
		w.vitesse_montee = 0.
		w.global_position = pied + vers * (a.z + .50) + Vector3.UP * 3.
		for i in 120:
			w.animer(1. / 60.)
			await e.get_tree().process_frame
		viser(pied + vers.rotated(Vector3.UP, 1.2) * 3.4 + Vector3.UP * 4.2, pied + vers * .3 + Vector3.UP * 4.1, 58.)
		await e.img(4)
		await e.photo("gp-tronc-%d-grimpe" % vus)
		w.hauteur = 0.
		vus += 1
	w.visible = false
func tunnels() -> void:
	var g := P.grottes
	P.moi.visible = false
	cam.environment = g.env
	var l := SpotLight3D.new()
	cam.add_child(l)
	l.spot_range = 26.
	l.spot_angle = 34.
	l.light_energy = 7.
	l.shadow_enabled = true
	l.light_energy = 3.2
	l.position = Vector3(.2, -.25, -.1)
	var n := 0
	for k in g.plan.chemins:
		var c: Array = g.plan.chemins[k].points
		for u in [.25, .62]:
			var i := int(u * (c.size() - 1))
			var a := g.local_(c[i][0], c[i][1])
			var b := g.local_(c[mini(i + 3, c.size() - 1)][0], c[mini(i + 3, c.size() - 1)][1])
			if a.distance_to(b) < .5: b = a + Vector3(1, 0, 0)
			cam.global_position = a + Vector3.UP * minf(1.55, g.plafond(a.x, a.z) * .62)
			cam.look_at(b + Vector3.UP * minf(1.3, g.plafond(b.x, b.z) * .5) + (b - a).normalized())
			cam.fov = 78.
			P.moi.global_position = a
			await e.img(6)
			await e.photo("gp-tunnel-%02d-%s" % [n, k])
			n += 1
	for k in g.plan.salles:
		var s: Array = g.plan.salles[k]
		var a := g.local_(s[0] - s[3] * .55, s[1] - s[4] * .4)
		cam.global_position = a + Vector3.UP * 1.6
		cam.look_at(g.local_(s[0] + s[3] * .3, s[1] + s[4] * .2) + Vector3.UP * 1.4)
		P.moi.global_position = a
		await e.img(6)
		await e.photo("gp-tunnel-%02d-%s" % [n, k])
		n += 1
	l.queue_free()
	cam.environment = null
func secte() -> void:
	var s = P.secte
	var S := clairiere(5)
	var d: Vector3 = (S[0] - S[1]).normalized()
	for nuit in [false, true]:
		e.heure(12. if not nuit else 17.2)
		for i in s.groupe.size():
			var o = s.groupe[i]
			var c := d.cross(Vector3.UP)
			var ou: Vector3 = S[1] + c * (i - 2.5) * 1.15
			ou.y = P.monde.sol(ou.x, ou.z)
			o.position = ou
			o.rotation.y = atan2(d.x, d.z)
			o.visible = true
			o.costume(nuit)
			for k in 40: o.marcher(0. if i % 2 else .8, .033, P.monde, 9., 0., 0., false)
		viser(S[1] + d * 5.2 + Vector3.UP * 1.5, S[1] + Vector3.UP * .95, 52.)
		await e.img(6)
		await e.photo("gp-secte-%s-groupe" % ("nuit" if nuit else "jour"))
		for i in [0, 2, 4]:
			var o = s.groupe[i]
			viser(o.position + d.rotated(Vector3.UP, .5) * 1.5 + Vector3.UP * 1.65, o.position + Vector3.UP * 1.45, 40.)
			await e.img(5)
			await e.photo("gp-secte-%s-%d" % ["nuit" if nuit else "jour", i])
func carnage() -> void:
	await e.attendre(4.)
	for i in P.carnage.anciennes.size():
		var b: Bete = P.carnage.anciennes[i]
		var o := b.lieu()
		if b.has_meta("hissee"): o = b.global_transform * (b.modele.transform * (b.chute.centre as Vector3))
		for q in 2:
			var a := i * 1.3 + q * 2.2
			viser(o + Vector3(sin(a), .55 if not b.has_meta("hissee") else -.35, cos(a)) * (2.6 if q == 0 else 1.5) * (1. if not b.has_meta("hissee") else 1.6), o, 44.)
			await e.img(8)
			await e.photo("gp-carnage-%d-%d" % [i, q])
func tir() -> void: # vu par le joueur, avec le filtre
	P.set_process(true)
	P.moi.visible = true
	P.interface.visible = true
	P.moi.set_physics_process(true)
	for m in Outils.mailles(P.moi.armes): m.visible = not m.name.begins_with("PRISE")
	P.moi.cam.current = true
	P.moi.a_fusil = true
	P.moi.cartouches = 5
	for h in [16.2, 21.4]:
		e.heure(h)
		var S := clairiere(5)
		var d: Vector3 = S[1] - S[0]
		await e.placer(S[0], atan2(-d.x, -d.z), -.05)
		P.moi.armes.choisir("fusil")
		await e.attendre(1.5)
		P.moi.armes.tir_fusil()
		for i in 6:
			await e.get_tree().process_frame
			if i < 2: await RenderingServer.frame_post_draw
			var im := P.get_viewport().get_texture().get_image()
			im.save_png("%s/e-gp-tir-%d-%d.png" % [P.arg.sortie, int(h), i])
			if i > 1: await e.attendre(.07 * i)
func eau() -> void:
	e.heure(10.)
	var w := P.wendigo
	P.set_process(false)
	var l: Array = P.monde.c.ruisseau
	var gue := 272
	var note := 1e9
	for i in range(10, l.size() - 10):
		var q := Vector2(l[i][0], l[i][1])
		var dd := (Vector2(l[i + 3][0], l[i + 3][1]) - q).normalized().orthogonal()
		var x := absf(l[i + 2][2] - l[i - 2][2]) * 3.
		for k in [-6., -4., -2.5, 2.5, 4., 6.]: x += absf(P.monde.sol(q.x + dd.x * k, q.y + dd.y * k) - l[i][2]) + (3. if P.troncs(Vector3(q.x + dd.x * k, 0, q.y + dd.y * k), 1.).size() else 0.)
		if x < note: note = x; gue = i
	print("GUE ", gue, " ", note)
	var a: Array = l[gue]
	var b: Array = l[gue + 6]
	var o := Vector3(a[0], a[2], a[1])
	var d := ((Vector3(b[0], b[2], b[1]) - o) * Vector3(1, 0, 1)).normalized()
	var c := d.cross(Vector3.UP)
	for passe in 2:
		w.visible = true
		w.etat = "film"
		w.leve = 0. if passe == 0 else 1.
		w.vit = 6.5 if passe == 0 else 1.
		w.v = w.vit
		w.global_position = o + c * (6. if passe == 0 else 2.0)
		w.rotation.y = atan2(-c.x, -c.z)
		var ou := o + d * 5.2 - c * .6
		for i in 130:
			var h := P.monde.eau(w.global_position.x, w.global_position.z)
			w.veut_leve = w.leve
			w.bouger(1. / 60.)
			P.remous.actualiser(1. / 60.)
			viser(Vector3(ou.x, maxf(P.monde.sol(ou.x, ou.z), b[2]) + 1.5, ou.z), o + Vector3.UP * .5, 58.)
			await e.get_tree().process_frame
			if i % 16 == 15: await e.photo("gp-eau-%d-%02d" % [passe, i / 16])
	w.visible = false
func memoire() -> void:
	for i in P.memoire.morts.size():
		var h: Humain = P.memoire.morts[i]
		var f := h.global_basis.z.normalized()
		if Grottes.dans(h.global_position): continue
		viser(h.global_position + f.rotated(Vector3.UP, .5) * 1.9 + Vector3.UP * 1.0, h.global_position + Vector3.UP * .45, 48.)
		await e.img(8)
		await e.photo("gp-memoire-%d" % i)
	var a = P.anselme
	e.heure(11.)
	a.o.position = a._perron(1.)
	a.o.visible = true
	a.regard = a.o.position + Vector3(2, 1.5, 3)
	for i in 80: a.o.marcher(0., .033, P.monde, 9., 1., 0., true, Vector3(0, 0, 3))
	var d: Vector3 = a.o.global_basis.z.normalized()
	viser(a.o.position + d.rotated(Vector3.UP, -.4) * 2. + Vector3.UP * 1.6, a.o.position + Vector3.UP * 1.25, 50.)
	await e.img(8)
	await e.photo("gp-memoire-anselme")
