extends RefCounted
## Les défauts signalés par Max le 25/12, vérifiés un par un.
func lancer(e) -> void:
	var P: Partie = e.P
	var pas := func(n: int): for i in n: await e.get_tree().physics_frame
	e.heure(11.)
	print("RETOURS skis : ", P.ski.paires.size(), " paire(s) pour ", P.joueurs.size(), " joueur(s)")
	# la secte en plein jour
	var s = P.secte
	var o: Vector3 = Vector3.INF
	for i in 40:
		var q: Vector3 = s.camp + Vector3(0, 0, 9.5).rotated(Vector3.UP, i * .7)
		if not P.monde.interdit(q.x, q.z, .5) and P.vue(q + Vector3.UP * 1.5, s.camp + Vector3.UP): o = q; break
	await e.placer(o, atan2(-(s.camp.x - o.x), -(s.camp.z - o.z)), 0.)
	await pas.call(240)
	var tournes := 0
	var d0 := 0.
	for g in s.groupe:
		var v: Vector3 = (P.moi.global_position - g.position).normalized()
		if g.basis.z.dot(v) > .8: tournes += 1
		d0 += g.position.distance_to(P.moi.global_position)
	print("RETOURS secte : ", tournes, "/6 nous regardent, dit ", s._dit)
	P.moi.rotation.y += PI
	await pas.call(300)
	var d1 := 0.
	for g in s.groupe: d1 += g.position.distance_to(P.moi.global_position)
	print("RETOURS secte, dos tourné : distance moyenne %.1f puis %.1f m" % [d0 / 6., d1 / 6.])
	# le corbeau
	await e.placer(P.lieux.L.gare.p + Vector3(-9, 0, -14), .4, 0.)
	var b: Dictionary = P.petite_faune.animaux[0]
	var oeil := P.moi.tete.global_position
	var d := (-P.moi.global_basis.z + Vector3.UP * .3).normalized()
	b.etat = "perche"
	b.noeud.visible = true
	b.noeud.global_position = oeil + d * 14.
	P._faire_tir(P.moi, "fusil", oeil, d, 1., 3)
	print("RETOURS corbeau : tombés ", P.petite_faune._chutes.size(), ", reste ", b.etat)
	await pas.call(150)
	var c = P.petite_faune._chutes[0].n.global_position if P.petite_faune._chutes.size() else Vector3.ZERO
	print("RETOURS corbeau au sol : %.2f m au-dessus" % (c.y - P.monde.sol(c.x, c.z)))
	# des bêtes sur la route
	var r = P.rencontres
	r.P = P
	var vues := 0
	for l in ["gare", "scierie", "col"]:
		await e.placer(P.lieux.L[l].porte + (P.lieux.L[l].porte - P.lieux.L[l].p).normalized() * 9., 1.3, 0.)
		r._t = 0.
		var avant: int = r.vues
		for i in 4:
			r._t = 0.
			r.actualiser(.1)
			if r.vues > avant: break
		var vue := false
		for i in 20 * 60:
			await e.get_tree().physics_frame
			if i % 20 == 0: for x in P.betes: if not x.mort and x.global_position.distance_to(P.moi.global_position) < 52. and P.voit_joueur(x.global_position + Vector3.UP): vue = true
			if vue: break
		vues += int(vue)
		print("RETOURS bêtes près de ", l, " : envoyées ", r.vues - avant, ", aperçues ", vue, " ", P.betes.filter(func(x): return x.global_position.distance_to(P.moi.global_position) < 60.).map(func(x): return [x.espece, x.etat, int(x.global_position.distance_to(P.moi.global_position))]))
	e.heure(10.)
	P.quotidien._dormir(P.moi)
	print("RETOURS sieste : il est %.1f h" % P.ciel.heure)
