extends RefCounted
func lancer(e) -> void:
	var P: Partie = e.P
	e.heure(11.)
	P.interface.teinte = 0.
	for z in P.reperes.zones:
		await e.placer(Vector3(z[1], 0, z[2]), 1.2, 0.)
		for k in 14: await e.get_tree().process_frame
		await e.photo("zo-%s" % str(z[0]).to_lower().replace(" ", "_").replace("'", "_"))
	var n := 0
	for g in P.reperes.get_children():
		var o: Vector3 = g.position + Vector3(2.4, 0, 2.4)
		await e.placer(o, PI * .25, .12)
		for k in 14: await e.get_tree().process_frame
		await e.photo("zp-%d" % n)
		n += 1
	for i in 3:
		var s: Array = Grottes.FAILLES[i]
		for d in [6.5, 12.]:
			var o := Vector3(s[0], 0, s[1]) + Vector3(0, 0, d).rotated(Vector3.UP, s[2])
			await e.placer(o, s[2], -.02)
			for k in 14: await e.get_tree().process_frame
			await e.photo("zf-%d-%d" % [i, int(d)])
