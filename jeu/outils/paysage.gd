extends RefCounted
## Les mêmes points de vue à chaque essai, pour comparer neige, roche et forêt.
func tester(E: Node) -> void:
	var P: Partie = E.P
	P.interface.visible = false
	P.moi.armes.visible = false
	P.interface.grain = 0.
	P.interface.teinte = 0.
	for q in [["camp", 10., "camp", Vector3(6, 0, 9), .55, -.10], ["sol", 10., "camp", Vector3(9, 0, 13), 1.2, -.75], ["chalet", 9.2, "meules", Vector3(-9, 0, 15), 2.6, -.05],
		["col", 14., "col", Vector3(9, 0, 9), .8, -.06], ["scierie", 11., "scierie", Vector3(-14, 0, 6), 2., -.08], ["eau", 12., "scierie", Vector3(-30, 0, -14), .3, -.35],
		["poste", 16.8, "poste", Vector3(12, 0, 10), .9, -.05], ["nuit", 22., "camp", Vector3(6, 0, 9), .55, -.10]]:
		E.heure(q[1])
		await E.placer(P.lieux.L[q[2]].p + q[3], q[4], q[5])
		await E.attendre(1.4)
		await E.photo("vue-" + q[0])
	P.interface.visible = true
