extends RefCounted
## Les mains de près : chaque objet tenu, et l'arc bandé.
func tester(E: Node) -> void:
	var P: Partie = E.P
	E.heure(11.)
	P.interface.grain = 0.
	P.interface.teinte = 0.
	P.interface.visible = false
	var l: Dictionary = P.lieux.L.camp
	await E.placer(l.p + Vector3(6, 0, 9), .55)
	P.moi.a_fusil = true
	P.moi.reserve = 5
	for q in [["lampe", 0.], ["arc", 0.], ["arc", 1.], ["fusil", 0.], ["fusil", 2.]]:
		P.moi.armes.choisir(q[0])
		await E.attendre(1.)
		P.moi.tire = q[1] == 1.
		P.moi.vise = q[1] == 2.
		await E.attendre(1.3)
		await E.photo("main-%s-%d" % [q[0], q[1]])
		P.moi.tire = false
		P.moi.vise = false
	P.moi.armes.choisir("lampe")
	P.interface.micro.radio = true
	P.interface.micro.emet = true
	await E.attendre(1.2)
	await E.photo("main-talkie-0")
