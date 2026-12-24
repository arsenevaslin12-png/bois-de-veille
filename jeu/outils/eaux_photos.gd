extends RefCounted
## L'eau sous trois lumières : torrent, chute, source chaude, étang gelé.
func lancer(e) -> void:
	var P: Partie = e.P
	P.interface.visible = false
	for m in Outils.mailles(P.moi.armes): m.visible = false
	var c := Camera3D.new()
	e.add_child(c)
	c.fov = 52.
	c.current = true
	P.set_process(false)
	P.moi.set_physics_process(false)
	var l: Array = P.monde.c.ruisseau
	var chute := 0
	var mieux := 0.
	for i in range(4, l.size() - 4):
		var d: float = l[i - 1][2] - l[i + 1][2]
		if d > mieux: mieux = d; chute = i
	for q in [["torrent", 138, 10.], ["torrent2", 272, 9.], ["chute", chute, 11.]]:
		var a: Array = l[q[1]]
		var b: Array = l[q[1] + 4]
		var o := Vector3(a[0], a[2], a[1])
		var d := (Vector3(b[0], b[2], b[1]) - o) * Vector3(1, 0, 1)
		d = d.normalized()
		e.heure(q[2])
		var s := d.cross(Vector3.UP)
		var ou := o + d * 4.6 + s * 1.6
		c.global_position = Vector3(ou.x, maxf(P.monde.sol(ou.x, ou.z), Vector3(b[0], b[2], b[1]).y) + 1.35, ou.z)
		c.look_at(o - d * 1.5 + Vector3.UP * .1)
		P.moi.global_position = ou
		P.monde.suivre(ou)
		for i in 30: await e.get_tree().process_frame
		await e.photo("ea-" + q[0])
	for q in [["source", P.eaux.SOURCE, 17.1, 4.6], ["etang", P.eaux.LAC, 10., 6.2], ["etang-bas", P.eaux.LAC, 16.6, 5.2]]:
		e.heure(q[2])
		var o: Vector3 = q[1]
		var note := 1e9
		var ou := Vector3.ZERO
		for i in 24:
			var a: Vector3 = o + Vector3.BACK.rotated(Vector3.UP, i * TAU / 24.) * float(q[3])
			var y := P.monde.sol(a.x, a.z)
			var n: float = absf(y - o.y) + P.troncs(a, 1.5).size() * 3.
			if n < note: note = n; ou = Vector3(a.x, maxf(y, o.y) + (1.6 if q[0] != "etang-bas" else .8), a.z)
		c.global_position = ou
		c.look_at(o)
		P.moi.global_position = ou
		P.monde.suivre(ou)
		for i in 30: await e.get_tree().process_frame
		await e.photo("ea-" + q[0])
