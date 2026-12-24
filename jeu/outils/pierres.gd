extends RefCounted
func tester(E: Node) -> void:
	var P: Partie = E.P
	P.interface.visible = false
	P.moi.armes.visible = false
	E.heure(11.)
	for k in 6:
		var c: Vector3 = P.monde.pierriers.places[k * 37 + 5]
		var g := Vector2(P.monde.sol(c.x - 1, c.z) - P.monde.sol(c.x + 1, c.z), P.monde.sol(c.x, c.z - 1) - P.monde.sol(c.x, c.z + 1)).normalized()
		var o := c + Vector3(g.x, 0, g.y) * 9.
		await E.placer(o, atan2(-(c.x - o.x), -(c.z - o.z)), .02)
		await E.attendre(.8)
		await E.photo("pierre-%d" % k)
	P.interface.visible = true
