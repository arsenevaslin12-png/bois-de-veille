extends RefCounted
## Le trajet en van, puis le dernier. --partie=retour pour l'épilogue.
func lancer(e) -> void:
	var P: Partie = e.P
	var H := P.histoire
	P.arg["reponse"] = ""
	P.interface.teinte = .35
	var retour: bool = P.arg.get("partie", "") == "retour"
	if retour:
		H.van.ranger()
		H.scene = ""
		H.finir()
	var t0 := P.t_jeu
	if P.arg.get("partie", "") == "fin": # seulement les vingt dernières secondes
		await e.get_tree().process_frame
		H.van.s = 188.
		H.t = 40.
		H._tr = 22.
		H.attend[1] = "personne"
		for k in ["c1", "c2", "clac", "main", "su0", "su1", "tr0", "tr1", "tr2", "tr3", "tr4"]: H.fait[k] = true
		H.fait["tm"] = 14.
		H.van.main_.visible = true
		for i in 60 * 16:
			await e.get_tree().process_frame
			if i % 75 == 0:
				await e.photo("vf-%02d" % (i / 75))
				if H.van.course.size(): print("VAN reste %.0f, homme à %.0f m, dégagé %s" % [H.van.arrivee() - H.van.s, H.van.coureur.global_position.distance_to(P.moi.global_position), P.derive._degage(P.moi.tete.global_position, H.van.coureur.global_position + Vector3.UP * 1.2, H.van.coureur.global_position)])
		return
	var liste := [[1.0, 0.], [6., 0.], [9.8, 0.], [15., -.9], [20.9, .8], [23., .8], [24.8, 0.]] if retour else [[2.5, 0.], [8.6, 0.], [11.5, 0.], [16., .75], [20.6, .8], [22., .7], [24., 0.], [26.4, -.95], [27.6, -.95], [28.6, -1.0], [30., -.95], [31.4, -.95], [33., -.9], [34.6, -1.2], [36., -1.35], [37., -1.4], [37.5, -1.4], [37.9, -1.4], [38.4, -1.4], [39.4, -1.3], [46., .35], [47.5, .3], [49., .2], [51., .1], [54., 0.]]
	var n := 0
	var repondu := false
	var vu := 0.
	while n < liste.size():
		await e.get_tree().process_frame
		var t: float = H.t
		if t > (22.4 if retour else 22.2) and not repondu:
			repondu = true
			P.arg["reponse"] = "1"
		elif repondu and H._tr > 0.: P.arg["reponse"] = ""
		if H.van.course.get("loin", false) and P.derive._degage(P.moi.tete.global_position, H.van.coureur.global_position + Vector3.UP * 1.2, H.van.coureur.global_position): vu += e.get_process_delta_time()
		var c := atan2(H.van.global_basis.z.x, H.van.global_basis.z.z) + PI
		P.moi.rotation.y = lerp_angle(P.moi.rotation.y, c + liste[n][1], .06)
		if not H.van.course.is_empty() and is_instance_valid(H.van.coureur) and n < 21:
			var v: Vector3 = H.van.coureur.global_position + Vector3.UP * 1.3 - P.moi.tete.global_position
			P.moi.rotation.y = lerp_angle(P.moi.rotation.y, atan2(-v.x, -v.z), .12)
			P.moi.pitch = lerpf(P.moi.pitch, atan2(v.y, Vector2(v.x, v.z).length()), .12)
		if t >= liste[n][0]:
			await e.photo("va-%s%02d" % ["r" if retour else "", n])
			if not H.van.course.is_empty(): print("VAN t %.1f coureur à %.1f m, avance %.1f" % [t, H.van.course.dist, H.van.course.x - H.van.s])
			n += 1
	if retour:
		while not P.fini and P.t_jeu - t0 < 60.: await e.get_tree().process_frame
		print("VAN épilogue fini ", P.fini, " en %.0f s" % (P.t_jeu - t0))
		return
	while H.n == 0 and P.t_jeu - t0 < 110.: await e.get_tree().process_frame
	print("VAN aperçu au loin %.1f s" % vu)
	print("VAN arrivé après %.0f s, étape %s, attendu par « %s », à %.0f m de la gare" % [P.t_jeu - t0, H.id(), H.attend.get(1, "?"), P.moi.global_position.distance_to(P.lieux.L.gare.p)])
	for k in 2:
		await e.get_tree().create_timer(2.2).timeout
		await e.photo("va-z%d" % k)
