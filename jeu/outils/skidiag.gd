extends RefCounted
func lancer(E) -> void:
	var P: Partie = E.P
	E.heure(10.)
	P.moi.invul = 1e7
	var S := P.ski
	S._paire(0, P.moi.id, P.moi.global_position, 0.)
	var q: Array = load("res://outils/ski.gd").new().piste(P)
	await E.placer(q[1] + Vector3.UP * .3, q[2], -.18)
	S.cap = q[2]
	P.auto_dir = Vector2(0, -1)
	for i in 45:
		await E.attendre(.1)
		var j := P.moi
		var c := []
		for k in j.get_slide_collision_count():
			var x := j.get_slide_collision(k)
			if absf(x.get_normal().y) < .8: c.append([x.get_collider().name, x.get_collider().get_parent().name, x.get_normal()])
		if i % 3 == 0 or c.size(): print("SKI ", snappedf(i * .1, .1), " ", j.global_position, " v ", snappedf(S.vite * 3.6, .1), " neige ", snappedf(P.monde.neige(j.global_position.x, j.global_position.z), .01), " pente ", S.pente(j.global_position), " ", c)
