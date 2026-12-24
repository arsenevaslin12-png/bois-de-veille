extends RefCounted
## Les empreintes de près : le joueur, le Wendigo, le cerf et le loup.
func lancer(e) -> void:
	var P: Partie = e.P
	e.heure(9.6)
	P.interface.visible = false
	for m in Outils.mailles(P.moi.armes): m.visible = false
	var R = load("res://outils/recit_film.gd").new()
	R.P = P
	var S: Array = R.clairiere(15., 5, 2.4, 1.5, .5)
	var d: Vector3 = (S[1] - S[0]).normalized()
	await e.placer(S[1] + d * 1.5, atan2(d.x, d.z) + PI + PI * .5, -.5)
	var j := P.moi
	P.auto_dir = Vector2(0, -1)
	for i in 130: await e.get_tree().physics_frame
	P.auto_dir = Vector2.ZERO
	var c := Camera3D.new()
	e.add_child(c)
	c.fov = 44.
	c.current = true
	var vue := func(o: Vector3, nom: String, h := 1.0) -> void:
		var l := o + d.cross(Vector3.UP) * .75 + Vector3.UP * h
		c.global_position = Vector3(l.x, P.monde.sol(o.x, o.z) + P.monde.neige(o.x, o.z) + h, l.z)
		c.look_at(Vector3(o.x, P.monde.sol(o.x, o.z) + P.monde.neige(o.x, o.z), o.z))
		for i in 6: await e.get_tree().process_frame
		await e.photo(nom)
	await vue.call(j.global_position - (-j.global_basis.z) * 1.6, "co-joueur", 1.15)
	P.set_process(false)
	var q: Vector3 = S[1] + d.cross(Vector3.UP) * 1.6
	for genre in ["wendigo", "cerf", "loup"]:
		q += d.cross(Vector3.UP) * .8
		for i in 5:
			var o: Vector3 = q + d * (i - 2) * (.75 if genre == "wendigo" else .42) + d.cross(Vector3.UP) * (.13 if i % 2 else -.13)
			P.pas_bete(o, atan2(d.x, d.z), .085, .15, 1., genre)
		for i in 4: await e.get_tree().process_frame
		await vue.call(q, "co-" + genre, .95 if genre == "wendigo" else .6)
