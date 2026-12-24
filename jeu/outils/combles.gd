extends RefCounted
## Les combles, vus par un joueur, et du dehors.
func lancer(e) -> void:
	var P: Partie = e.P
	e.heure(22.)
	P.interface.teinte = .4
	P.jour = 1
	var c := P.combles
	var g := c.g
	var gens := ["Sofiane", "Lina", "Yanis"]
	for i in 3:
		var x := Joueur.new()
		x.partie = P
		x.id = i + 2
		x.nom = gens[i]
		x.variante = i + 1
		P.add_child(x)
		P.joueurs[i + 2] = x
		x.global_position = g.to_global([Vector3(-.75, .05, -4.75), Vector3(3.2, .05, -5.6), Vector3(.45, .05, -3.)][i])
		x.cible_p = x.global_position
	P.moi.nom = "Marc"
	P.moi.global_position = g.to_global(Vector3(-2.2, .05, -3.))
	P.monde.suivre(P.moi.global_position)
	for i in 40: await e.get_tree().process_frame
	for i in 9:
		await c.tirer(g.to_global(Vector3(1.35 - (i % 3) * .7, 2.45, -5.2 + (i / 3) * 1.1)), P.joueurs[[2, 3, 4, 1][i % 4]].global_position + Vector3.UP * .9)
	P.joueurs[4].mort = true
	c.passer(1, 1)
	c.tenir()
	print("COMBLES dedans ", c.dedans(P.moi), " lieu ", P.lieux.dedans(P.moi.global_position))
	var vues := [[Vector3(-2.4, 1.55, -1.6), Vector3(.6, .9, -4.)], [Vector3(.2, 1.5, -3.1), Vector3(.6, 1.42, -4.24)], [Vector3(.6, 1.35, -3.05), Vector3(.62, .5, -3.56)], [Vector3(2.4, 1.5, -3.4), Vector3(-1., .9, -6.)], [Vector3(-1.2, 1.4, -3.2), Vector3(2., .4, -6.4)], [Vector3(-1., 1.4, -2.), Vector3(-3.3, .2, -4.5)]]
	var cam := Camera3D.new()
	e.add_child(cam)
	cam.fov = 66.
	for i in vues.size():
		cam.global_position = g.to_global(vues[i][0] + Vector3.UP * 2.64)
		cam.look_at(g.to_global(vues[i][1] + Vector3.UP * 2.64))
		cam.current = true
		for k in 14: await e.get_tree().process_frame
		await e.photo("co-%d" % i)
	c.passer(1, 0)
	c.allumer(true)
	for k in [[Vector3(4., 1.8, 13.), Vector3(0, 2.6, 0)], [Vector3(-2.3, 1.55, -2.), Vector3(.2, .9, -4.)]]:
		cam.global_position = g.to_global(k[0])
		cam.look_at(g.to_global(k[1]))
		for q in 20: await e.get_tree().process_frame
		await e.photo("co-%d" % (6 if k[0].z > 0 else 7))
	print("COMBLES bas ", P.moi.global_position - g.global_position, " ", P.lieux.dedans(P.moi.global_position))
