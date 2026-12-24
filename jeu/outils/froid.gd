extends RefCounted
func tester(E: Node) -> void:
	var P: Partie = E.P
	P.interface.visible = false
	P.moi.armes.visible = false
	E.heure(11.)
	var o: Vector3 = P.lieux.L.camp.p + Vector3(6, 0, 9)
	await E.placer(o, .55, -.1)
	for k in 3:
		var h := Humain.new(Color(1.65, .53, .2), Color(.88, .68, .08), k)
		P.add_child(h)
		var a := P.moi.global_transform * Vector3(-1.4 + 1.4 * k, 0, -3.2)
		h.global_position = Vector3(a.x, P.monde.sol(a.x, a.z), a.z)
		h.rotation.y = .55 + PI * .5 * k
		for i in 60 * (k + 1): h.poser(0., .05, ["froid", "froid", ""][k], .13, .14)
		h.ecrire()
	await E.attendre(1.)
	await E.photo("froid")
