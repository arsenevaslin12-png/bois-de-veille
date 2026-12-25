extends RefCounted
## Skier comme un joueur ordinaire : toujours tout droit, dans des directions au hasard, et noter chaque arrêt.
func lancer(e) -> void:
	var P: Partie = e.P
	e.heure(12.)
	for b in P.betes: b.queue_free()
	P.betes.clear()
	var h := RandomNumberGenerator.new()
	h.seed = 5
	var causes := {}
	var essais := 0
	var arrets := 0
	var perdu := 0.
	var total := 0.
	var chutes := 0
	var lieux := []
	while essais < int(P.arg.get("n", "40")):
		var q := Vector3(h.randf_range(-165, 165), 0, h.randf_range(-165, 165))
		if P.monde.interdit(q.x, q.z, .8) or not P.lieux.libre(q.x, q.z, 6.) or P.monde.eau(q.x, q.z) > -1e8 or P.monde.pente(q.x, q.z) > .5: continue
		essais += 1
		P.moi.global_position = Vector3(q.x, P.monde.sol(q.x, q.z) + .05, q.z)
		P.moi.velocity = Vector3.ZERO
		P.moi.vie = 100.
		P.moi.terre = 0.
		P.moi.souffle = 1.
		P.monde.suivre(P.moi.global_position)
		var g := P.ski.pente(q)
		# deux fois sur trois il part vers le bas, sinon n'importe où
		P.moi.rotation.y = (atan2(g.x, g.y) + h.randf_range(-.7, .7)) if h.randf() < .66 else h.randf() * TAU
		if not P.ski.chausse(1): P.ski._paire(0, 1, q, 0.)
		P.ski.cap = P.moi.rotation.y
		P.auto_dir = Vector2(0, -1)
		var lent := 0.
		var note := false
		var avant := P.moi.global_position
		for i in 60 * 12:
			await e.get_tree().physics_frame
			P.moi.vie = 100.
			P.moi.invul = 1.
			total += 1. / 60.
			if P.ski.tombe(1) or not P.ski.chausse(1):
				chutes += 1
				break
			var v := (P.moi.global_position - avant).length() * 60.
			avant = P.moi.global_position
			lent = lent + 1. / 60. if v < .5 else 0.
			if lent > .8: perdu += 1. / 60.
			if lent > .8 and not note:
				note = true
				arrets += 1
				var o := P.moi.global_position
				var f := Vector3(-sin(P.ski.cap), 0, -cos(P.ski.cap))
				var gg := P.ski.pente(o)
				var k := "rien"
				for c in P.moi.get_slide_collision_count():
					var s := P.moi.get_slide_collision(c)
					if absf(s.get_normal().y) < .75: k = "heurt " + str(s.get_collider().name).left(14) + " n.y %.1f" % s.get_normal().y
				if k == "rien": k = "montée" if gg.x * f.x + gg.y * f.z > .1 else "sol nu" if P.monde.neige(o.x, o.z) < .05 else "plat"
				causes[k] = causes.get(k, 0) + 1
				lieux.append([k, o.round(), snappedf(gg.x * f.x + gg.y * f.z, .01), snappedf(P.moi.souffle, .01)])
			if lent < .01: note = false
	P.auto_dir = Vector2.ZERO
	print("BLOQUE %d descentes, %d arrêts, %.0f %% du temps arrêté, %d chutes" % [essais, arrets, 100. * perdu / total, chutes])
	for k in causes: print("BLOQUE  ", k, " : ", causes[k])
	for l in lieux.slice(0, 14): print("BLOQUE  ", l)
