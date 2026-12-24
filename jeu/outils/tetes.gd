extends RefCounted
## Chaque animal baisse la tête, mange, regarde. Le museau doit toucher la neige sans y entrer.
func lancer(e) -> void:
	var P: Partie = e.P
	e.heure(10.)
	P.set_process(false)
	P.moi.set_physics_process(false)
	P.interface.visible = false
	for m in Outils.mailles(P.moi.armes): m.visible = false
	var R = load("res://outils/recit_film.gd").new()
	R.P = P
	var S: Array = R.clairiere(15., 5, 2.4, 1.5, .5)
	P.moi.global_position = R.sol(S[0])
	var cam := Camera3D.new()
	e.add_child(cam)
	cam.fov = 36.
	cam.current = true
	for b in P.betes: b.visible = false
	for espece in ["cerf", "loup", "renard", "sanglier", "lievre"]:
		var b: Bete
		for x in P.betes: if x.espece == espece and not b: b = x
		b.global_position = R.sol(S[1])
		b.rotation.y = atan2(S[0].x - S[1].x, S[0].z - S[1].z) + 1.3
		P.moi.global_position = R.sol(S[1].lerp(S[0], .55))
		b.etat = "broute" if espece == "cerf" else "boit"
		b.sursaut = {}
		b.couché = 0.
		b.v = 0.
		b.vit = 0.
		b.repos = false
		b.activite(6., 6.)
		var taille := float(b.S.l)
		cam.global_position = b.global_position + (S[0] - S[1]).normalized() * (taille * 1.7 + .7) + Vector3.UP * (float(b.S.h) + .25)
		cam.look_at(b.global_position + Vector3.UP * float(b.S.h) * .75)
		P.monde.suivre(b.global_position)
		var ecarts := []
		var secousse := 0.
		var avant := Vector3.INF
		var va := Vector3.ZERO
		for i in 60 * 11:
			P.t_jeu += 1. / 60.
			b.t = 9. if i > 50 else .5
			b.montrer(1. / 60.)
			await e.get_tree().process_frame
			var n = b.posture.encolure
			var m: Vector3 = n.infos[0] if n.infos.size() else Vector3.ZERO
			if i == 400: print("TETES ", espece, " tête->museau ", b.global_basis.inverse() * (n.infos[0] - n.infos[1]), " corr ", n.infos[2])
			if i == 5: print("TETES ", espece, " levée : tête ", b.to_local(n.infos[1]), " museau ", b.to_local(n.infos[0]))
			if n.acte in ["arrache", "avance"] and i > 200: ecarts.append(m.y - preload("res://scripts/chute_bete.gd").surface(P.monde, m))
			if i % 66 == 60: await e.photo("te-%s-%d" % [espece, i / 66])
		ecarts.sort()
		if ecarts.size(): print("TETES ", espece, " museau médian ", snappedf(ecarts[ecarts.size() / 2] * 100., .1), " cm, extrêmes ", snappedf(ecarts[ecarts.size() / 20] * 100., .1), " à ", snappedf(ecarts[ecarts.size() * 19 / 20] * 100., .1), " pointe ", b.posture.encolure.pointe)
		b.visible = false
