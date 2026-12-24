extends RefCounted
## La coulée vue d'en bas, de côté, puis avec un joueur sur son passage.
func lancer(e) -> void:
	var P: Partie = e.P
	var j := P.moi
	e.heure(14.)
	P.interface.visible = false
	var A = P.avalanche
	var mieux := []
	var h := RandomNumberGenerator.new()
	h.seed = 3
	var note := 0.
	var R = load("res://outils/recit_film.gd").new()
	R.P = P
	for i in 260:
		var o := Vector3(h.randf_range(-170, 170), 0, h.randf_range(-170, 170))
		if P.monde.pente(o.x, o.z) < .3 or P.monde.interdit(o.x, o.z, 1.5) or not P.lieux.libre(o.x, o.z, 12.): continue
		var l: PackedVector3Array = A.tracer(o)
		if l.size() < 45: continue
		var arbres := 0.
		for q in range(0, l.size(), 6): arbres += P.troncs(l[q], 4.).size()
		var n := (l[0].y - l[-1].y) - arbres * 1.2
		if n > note or mieux.is_empty():
			note = n
			mieux = [o, l]
	var l: PackedVector3Array = mieux[1]
	print("AVALANCHE longueur ", l.size(), " dénivelé ", snappedf(l[0].y - l[-1].y, .1))
	var pied := mini(l.size() - 4, 52)
	var cam := Camera3D.new()
	cam.fov = 62.
	e.add_child(cam)
	for cas in ["vue", "pris"]:
		A.vider()
		j.vie = 100.
		j.global_position = R.sol(l[pied - 12] if cas == "pris" else l[pied] + (l[1] - l[0]).cross(Vector3.UP).normalized() * 14., .05)
		P.monde.suivre(l[pied])
		for i in 12: await e.get_tree().physics_frame
		A._partir(l)
		if cas == "vue":
			cam.current = true
			var p: Vector3 = R.autour(l[pied - 10] + Vector3.UP * 1.5, 13., 20., 2.6)
			cam.global_position = p
			cam.look_at(l[pied - 18] + Vector3.UP * 2.)
		else: j.cam.current = true
		var n := 0
		var plus := 0.
		var depart := j.global_position
		for i in 900:
			await e.get_tree().physics_frame
			plus = maxf(plus, A.v)
			if i % 45 == 0 and i > 100 and n < 12:
				await e.photo("ava-%s-%02d" % [cas, n])
				n += 1
			if not A.active(): break
		print("AVALANCHE ", cas, " vitesse ", snappedf(plus, .1), " m/s, vie ", snappedf(j.vie, .1), ", emporté sur ", snappedf(depart.distance_to(j.global_position), .1), " m, tenu ", P.prises.tient(j.id), ", sol ", snappedf(j.global_position.y - P.monde.sol(j.global_position.x, j.global_position.z), .01))
		if cas == "pris":
			e.verification(j.vie < 100. and depart.distance_to(j.global_position) > 5., "la coulée emporte le joueur")
			e.verification(j.vivant() and not P.prises.tient(j.id), "il s'en sort")
