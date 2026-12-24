extends RefCounted
## Une mise à mort vue de près, toutes les huit images.
func lancer(e) -> void:
	var P: Partie = e.P
	P.interface.visible = false
	P.interface.teinte = .55
	e.heure(float(P.arg.get("heure", "16.2")))
	for b in P.betes: b.queue_free()
	P.betes.clear()
	var R = load("res://outils/recit_film.gd").new()
	R.P = P
	var S: Array = R.clairiere(12., int(P.arg.get("graine", "21")), 3.6, 1.5, .5)
	var x := Joueur.new()
	x.partie = P
	x.id = 2
	x.nom = "Sofiane"
	x.variante = int(P.arg.get("qui", "2"))
	P.add_child(x)
	P.joueurs[2] = x
	var o: Vector3 = R.sol(S[1])
	var vers: Vector3 = ((S[0] - S[1]) * Vector3(1, 0, 1)).normalized()
	P.moi.global_position = R.sol(S[0])
	P.moi.visible = false
	P.monde.suivre(o)
	var cam := Camera3D.new()
	cam.fov = 46.
	e.add_child(cam)
	var w := P.wendigo
	for g in str(P.arg.get("quoi", "fracasse,ecartele")).split(","):
		P.prises.vider()
		w.visible = true
		w.vie = 260.
		w.hauteur = 0.
		w.leve = 1.
		w.v = 0.
		x.global_position = o
		x.cible_p = o
		x.vie = 100.
		w.rotation.y = atan2(vers.x, vers.z) + .9
		w.global_position = R.sol(o - w.global_basis.z.normalized() * 1.7)
		w.passer("guette", 9.)
		x.rotation.y = w.rotation.y
		x.cible_r = x.rotation.y
		var c: Vector3 = R.sol(o + vers * float(P.arg.get("loin", "3.4")), 1.7)
		cam.current = true
		cam.global_position = c
		cam.look_at(o + Vector3.UP * 1.35)
		for i in 25: await e.get_tree().process_frame
		P.prises.saisir(g, x, 1.)
		var n := 0
		for i in 200:
			await e.get_tree().physics_frame
			if P.prises.tient(2) and P.prises.corps[2].phase == "vol":
				var cp = P.prises.corps[2]
				x.cible_p = x.global_position + (cp.vol + Vector3.DOWN * 12.5 * cp.t) / 60.
				x.cible_p.y = maxf(x.cible_p.y, cp._sol(x.cible_p))
				x.global_position = x.cible_p
			else: x.cible_p = x.global_position
			P.moi.tete.global_position = c
			if i % int(P.arg.get("pas", "8")) == 0 and n < 24:
				await e.photo("go-%s-%02d" % [g, n])
				n += 1
