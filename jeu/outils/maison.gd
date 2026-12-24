extends RefCounted
## Le bois du chalet : sol, murs, plafond, de jour et de nuit, puis dehors.
func tester(E: Node) -> void:
	var P: Partie = E.P
	P.interface.visible = false
	P.interface.grain = 0.
	P.interface.teinte = 0.
	var g: Node3D = P.lieux.L.meules.noeud
	P.moi.armes.visible = false
	for q in [["salle", Vector3(-3.6, 0, -.9), Vector3(.6, .7, -6.6), 11.], ["sol", Vector3(-.4, 0, -1.2), Vector3(-1.6, 0., -4.2), 11.], ["poele", Vector3(-.2, 0, -5.0), Vector3(-.5, .3, -7.4), 11.], ["mur", Vector3(-2.6, 0, -5.4), Vector3(-4.4, 1.3, -7.), 11.], ["soir", Vector3(-3.4, 0, -6.6), Vector3(1., .9, -.6), 20.5], ["dehors", Vector3(5.5, -1.1, 9.5), Vector3(-.5, 1.3, 0.), 11.]]:
		E.heure(q[3])
		var a: Vector3 = g.global_transform * (q[1] as Vector3)
		var b: Vector3 = g.global_transform * (q[2] as Vector3)
		if q[0] == "dehors": a.y = P.monde.sol(a.x, a.z)
		var d := b - (a + Vector3.UP * 1.64)
		await E.placer(a, atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		await E.attendre(1.)
		await E.photo("maison-" + q[0])
