extends RefCounted
## Le feu de près, de jour et de nuit, puis avec et sans le filtre de caméra.
func tester(E: Node) -> void:
	var P: Partie = E.P
	P.interface.visible = false
	P.moi.armes.visible = false
	P.interface.grain = 0.
	P.interface.teinte = 0.
	var f: Vector3 = P.lieux.foyers[0].pos
	for q in P.lieux.foyers: if q.pos.distance_to(P.lieux.L.camp.p) < 4.: f = q.pos
	for q in [["jour", 11., 2.3], ["nuit", 22.5, 2.6], ["loin", 21., 7.]]:
		E.heure(q[1])
		var o: Vector3 = f + Vector3(sin(.7), 0, cos(.7)) * q[2]
		await E.placer(o, .7, -.42 if q[2] < 5. else -.12)
		await E.attendre(1.5)
		await E.photo("feu-" + q[0])
	P.interface.visible = true
