extends RefCounted
## Traverse tout le réseau à pied, vérifie les largeurs, les entrées et la chasse, et photographie chaque lieu.
var erreurs := 0
func verifier(ok: bool, texte: String) -> void:
	print("GROTTES ", "OK " if ok else "ECHEC ", texte)
	if not ok: erreurs += 1
func lancer(e) -> void:
	var P: Partie = e.P
	var g := P.grottes
	var j := P.moi
	e.heure(13.)
	verifier(g.points.size() > 60, "graphe de %d points" % g.points.size())
	for a in 3:
		for b in range(a + 1, 3):
			var c := g.chemin(g.fond(a), g.fond(b))
			verifier(c.size() > 4, "passage de la sortie %d à la sortie %d, %d étapes" % [a, b, c.size()])
	for n in ["boyau", "crevasse", "descente", "corridor", "mine", "galerie_basse"]:
		var c: Array = g.plan.chemins[n].points
		var mini_ := INF
		for i in c.size() - 1:
			for k in 12:
				var q := Vector2(c[i][0], c[i][1]).lerp(Vector2(c[i + 1][0], c[i + 1][1]), k / 12.)
				mini_ = minf(mini_, g.plafond(600. + q.x, q.y))
		verifier(mini_ > 1.14, "%s : plafond le plus bas %.2f m" % [n, mini_])
	for n in 3:
		await e.placer(g.devant(n), Grottes.FAILLES[n][2], .04)
		j.global_position += Vector3(0, 0, 3.6).rotated(Vector3.UP, Grottes.FAILLES[n][2])
		j.global_position.y = P.monde.sol(j.global_position.x, j.global_position.z) + .05
		await e.photo("gr-entree%d" % n)
		j.global_position = g.devant(n)
		j.rotation.y = Grottes.FAILLES[n][2]
		await e.attendre(.4)
		var a: Dictionary = P.actions(j)
		verifier(a.get("k", "") == "grotte", "action devant l'entrée %d : %s" % [n, a.get("tx", "rien")])
		P.demander("grotte", [n, 1])
		await e.attendre(1.6)
		verifier(Grottes.dans(j.global_position) and g.dedans, "entrée %d franchie" % n)
		verifier(absf(j.global_position.y - g.sol(j.global_position.x, j.global_position.z)) < .4, "pieds sur la pierre")
		if n < 2:
			P.demander("grotte", [n, 0])
			await e.attendre(1.6)
			verifier(not Grottes.dans(j.global_position) and not g.dedans, "retour à la surface %d" % n)
	j.lampe_on = true
	for q in [["glace", 4.8, 6., 9.8, 12.], ["glace2", 13., 14.4, 7., 7.5], ["descente", 13.6, 15.4, 19., 18.2], ["lac", 22.6, 21.4, 34., 27.], ["lac2", 39., 23.6, 28., 28.5], ["cathedrale", 27.4, 43.8, 24., 49.], ["cathedrale2", 18.8, 50.4, 26., 46.4], ["boyau", 41., 23.7, 46., 22.3], ["taniere", 52.8, 15.8, 59.6, 12.6], ["taniere2", 57., 17.2, 57., 11.6], ["crevasse", 56.2, 21., 54.4, 31.], ["mine", 49.6, 44.2, 62., 44.]]:
		var o := g.local_(q[1], q[2])
		var v := g.local_(q[3], q[4]) - o
		j.accroupi = q[0] == "boyau"
		j.global_position = o + Vector3.UP * .05
		j.rotation.y = atan2(-v.x, -v.z)
		j.pitch = .0 if q[0] != "cathedrale2" else .30
		j.velocity = Vector3.ZERO
		await e.attendre(.8)
		await e.photo("gr-" + q[0])
	# la bête : elle doit trouver un joueur qui marche, ramper dans le boyau, et passer à côté d'un joueur immobile dans le noir
	var w := P.wendigo
	P.ciel.vitesse = 0.
	j.vie = 100.
	j.invul = 1e9
	j.lampe_on = false
	j.global_position = g.local_(39.6, 24.6, .05)
	j.rotation.y = -PI * .5
	w.etat = "absent"
	w.visible = false
	verifier(g.chasse.entrer(j, g.local_(56., 14.)), "la bête apparaît dans sa tanière")
	P.bruit(j.global_position, 60.)
	var rampe := false
	var proche := INF
	var traverse := 0
	for i in 900:
		if i % 90 == 0: P.bruit(j.global_position, 40.)
		await e.get_tree().process_frame
		rampe = rampe or w.bas and w.corps3d.clip == "rampe"
		proche = minf(proche, w.global_position.distance_to(j.global_position))
		if w.visible and g.plafond(w.global_position.x, w.global_position.z) < .6: traverse += 1
		if rampe and w.visible and w.bas and w.global_position.distance_to(j.global_position) < 5.4 and not e.has_meta("vu"):
			e.set_meta("vu", 1)
			j.lampe_on = true
			j.accroupi = true
			j.look_at(Vector3(w.global_position.x, j.global_position.y, w.global_position.z))
			j.pitch = -.08
			for k in 3:
				for m in 12: await e.get_tree().process_frame
				j.look_at(Vector3(w.global_position.x, j.global_position.y, w.global_position.z))
				await e.photo("gr-rampe%d" % k)
			j.lampe_on = false
	verifier(rampe, "elle rampe dans le boyau")
	verifier(proche < 5., "un bruit l'attire, au plus près %.1f m" % proche)
	verifier(traverse == 0, "elle ne traverse pas la roche (%d images)" % traverse)
	print("GROTTES BILAN erreurs=", erreurs)
