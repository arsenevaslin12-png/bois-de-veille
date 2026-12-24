extends RefCounted
## Les trappeurs de face et de dos : repos, marche, course, bras tendus.
func tester(E: Node) -> void:
	var P: Partie = E.P
	E.heure(11.)
	P.interface.visible = false
	P.interface.grain = 0.
	P.interface.teinte = 0.
	P.moi.armes.visible = false
	var o: Vector3 = P.lieux.L.camp.p + Vector3(6, 0, 9)
	await E.placer(o, .55)
	var cam := Camera3D.new()
	P.add_child(cam)
	cam.fov = 34.
	cam.current = true
	var l := []
	for i in 6:
		var h := Humain.new(Color(.55, .12, .10) * 2., Color(0, 0, 0, 0), i % 4)
		h.habiller(Joueur.VESTES[i % 4], Joueur.BAS[i % 4], Joueur.SACS[i % 4])
		P.add_child(h)
		h.position = o + Vector3(-2.6 + 1.05 * i, 0, -4)
		h.position.y = P.monde.sol(h.position.x, h.position.z) + P.monde.neige(h.position.x, h.position.z)
		l.append(h)
	for vue in 2:
		for k in 70:
			for i in 6:
				var h: Humain = l[i]
				h.rotation.y = PI * vue
				h.poser([0., 1.3, 3.2, 5., 0., 0.][i], 1. / 60., "froid" if i == 5 else "")
				if i == 4: h.saisir("r", Vector3(-.24, 1.2, .40), Vector3.UP, Vector3(.3, .2, .9)); h.saisir("l", Vector3(.2, 1.25, .45), Vector3.UP, Vector3(-.4, .2, .8))
				h.ecrire()
			cam.global_position = o + Vector3(0, 1.45 + l[0].position.y - o.y, 3.2)
			cam.look_at(o + Vector3(0, l[0].position.y - o.y + 1.1, -4))
			await E.get_tree().process_frame
		await E.photo("corps-%d" % vue)
	for h in l: h.queue_free()
	P.moi.cam.current = true
