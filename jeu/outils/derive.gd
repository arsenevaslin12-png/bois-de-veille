extends RefCounted
func lancer(e) -> void:
	var P: Partie = e.P
	var j := P.moi
	var D = P.derive
	P.interface.visible = false
	for b in P.betes: b.visible = false
	var ok := 0
	var h := RandomNumberGenerator.new()
	h.seed = 9
	e.heure(16.4)
	for k in 400:
		var o := Vector3(h.randf_range(-150, 150), 0, h.randf_range(-150, 150))
		if P.monde.interdit(o.x, o.z, 1.) or not P.lieux.libre(o.x, o.z, 8.) or P.monde.eau(o.x, o.z) > -1e8: continue
		o.y = P.monde.sol(o.x, o.z) + .05
		j.global_position = o
		j.rotation.y = h.randf() * TAU
		j.tete.force_update_transform()
		P.monde.suivre(o)
		for i in 3: await e.get_tree().physics_frame
		if not D._choisir(j, 22., 38.): continue
		var q: Vector3 = D.get_meta("ici")
		D._montrer(q, atan2(o.x - q.x, o.z - q.z), false, D._cote)
		await e.get_tree().create_timer(.4).timeout
		await e.photo("der-%d-large" % ok)
		j.rotation.y = atan2(-(q.x - o.x), -(q.z - o.z))
		j.pitch = atan2(q.y + 1.2 - j.tete.global_position.y, Vector2(q.x - o.x, q.z - o.z).length())
		j.bouge = false
		await e.get_tree().create_timer(.7).timeout
		j.cam.fov = 16.
		await e.photo("der-%d-zoom" % ok)
		if D.cliche: D.cliche.get_image().save_png(str(P.arg.sortie) + "/e-der-%d-cliche.png" % ok)
		D._cacher()
		ok += 1
		if ok >= 3: break
	print("DERIVE placés ", ok)
	e.verification(ok >= 3, "il trouve où se tenir")
	D._epingler()
	var m: Dictionary = P.lieux.L.meules
	var d: Vector3 = ((m.porte - m.dedans) * Vector3(1, 0, 1)).normalized()
	D._venir(m.porte, d)
	if is_instance_valid(D._photo):
		var c := Camera3D.new()
		e.add_child(c)
		c.fov = 50.
		c.current = true
		for v in [[1.0, .0], [4.4, .5]]:
			c.global_position = D._photo.global_position + d * v[0] + Vector3.UP * v[1]
			c.look_at(D._photo.global_position)
			c.fov = 20. if v[0] < 2. else 55.
			await e.photo("der-mur-%d" % int(v[0]))
	e.verification(is_instance_valid(D._photo) or DisplayServer.get_name() == "headless", "la photo est au mur")
