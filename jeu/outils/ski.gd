extends RefCounted
## Chausser, descendre, tourner, freiner, déchausser.
var rates := 0
func ok(v: bool, t: String) -> void:
	print(("OK    " if v else "RATÉ  ") + t)
	if not v: rates += 1
## La plus longue descente dégagée près d'un chemin.
func piste(P: Partie) -> Array:
	var m := P.monde
	var mieux := [0., Vector3.ZERO, 0.]
	for a in P.monde.c.routes:
		for i in range(0, a[1].size(), 3):
			var o := Vector2(a[1][i][0], a[1][i][1])
			for k in 16:
				var c := TAU * k / 16.
				var d := Vector2(-sin(c), -cos(c))
				var l := 0.
				var h := m.sol(o.x, o.y)
				while l < 70.:
					var q := o + d * (l + 1.5)
					if maxf(absf(q.x), absf(q.y)) > 195.: break
					var y := m.sol(q.x, q.y)
					if y > h - .05 or h - y > 1.4 or m.neige(q.x, q.y) < .06 or m.interdit(q.x, q.y, .9) or not P.troncs(Vector3(q.x, 0, q.y), 1.1).is_empty() or m.voie(q.x, q.y).z < 1.5: break
					h = y
					l += 1.5
				if l > mieux[0]: mieux = [l, Vector3(o.x, m.sol(o.x, o.y), o.y), c]
	return mieux
func tester(E: Node) -> void:
	var P: Partie = E.P
	E.heure(10.)
	P.moi.invul = 1e7
	var S := P.ski
	ok(S.paires.size() == 4, "quatre paires près des portes")
	await E.placer(S.paires[0].o + Vector3(.9, 0, .9), PI * .25)
	await E.photo("ski-rangees")
	P.auto_e = true
	await E.attendre(2.2)
	P.auto_e = false
	ok(S.chausse(P.moi.id), "skis chaussés avec E")
	var q := piste(P)
	print("piste de ", snappedf(q[0], .1), " m depuis ", q[1])
	await E.placer(q[1] + Vector3.UP * .3, q[2], -.18)
	S.cap = q[2]
	P.moi.velocity = Vector3.ZERO
	var depart := P.moi.global_position
	P.auto_dir = Vector2(0, -1)
	var vm := 0.
	for i in 5:
		await E.attendre(.9)
		vm = maxf(vm, S.vite)
		if i in [1, 3]: await E.photo("ski-%d" % i)
	print("vitesse max ", snappedf(vm * 3.6, .1), " km/h, distance ", snappedf(depart.distance_to(P.moi.global_position), .1), " m, chutes ", S.chutes)
	ok(vm > 5.5, "la pente fait accélérer")
	P.auto_dir = Vector2(0, 1)
	var t := 0.
	while S.vite > .6 and t < 6.:
		await E.attendre(.1)
		t += .1
	ok(t < 5., "arrêt au chasse-neige en %.1f s" % t)
	P.auto_dir = Vector2.ZERO
	# vitesses maximales sur vingt départs tirés au sort
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var ch0: int = S.chutes
	var coince := 0
	for n in 12:
		var x := r.randf_range(-170., 170.)
		var z := r.randf_range(-170., 170.)
		if P.monde.interdit(x, z, 1.) or P.monde.neige(x, z) < .1: continue
		if not S.chausse(P.moi.id): S._paire(0, P.moi.id, P.moi.global_position, 0.)
		var g := S.pente(Vector3(x, 0, z))
		await E.placer(Vector3(x, 0, z), atan2(g.x, g.y), -.1)
		S.cap = P.moi.rotation.y
		P.auto_dir = Vector2(0, -1)
		var v := 0.
		for i in 30:
			await E.attendre(.1)
			v = maxf(v, S.vite)
			if P.moi.global_position.y < P.monde.sol(P.moi.global_position.x, P.moi.global_position.z) - .4: coince += 1
		print("  descente %d : %.0f km/h%s" % [n, v * 3.6, "" if S.chausse(P.moi.id) else ", chute"])
	P.auto_dir = Vector2.ZERO
	ok(coince == 0, "jamais sous le sol")
	if not S.chausse(P.moi.id): S._paire(0, P.moi.id, P.moi.global_position, 0.)
	P.demander("ski", [-1])
	await E.attendre(.3)
	ok(not S.chausse(P.moi.id), "déchaussé avec K, skis plantés à côté")
	print("BILAN ski erreurs=", rates)
