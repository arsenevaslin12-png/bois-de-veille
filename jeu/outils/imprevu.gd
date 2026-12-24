extends RefCounted
## Chaque façon d'attaquer, l'esquive du fusil et l'embuscade sous la neige, à 60 images/s.
func lancer(e) -> void:
	var P: Partie = e.P
	var w := P.wendigo
	var j := P.moi
	e.heure(23.)
	P.set_process(false)
	j.set_physics_process(false)
	var R = load("res://outils/recit_film.gd").new()
	R.P = P
	var S: Array = R.clairiere(20., 31, 2.6, 1.4, .5)
	var sauts := 0
	var h := RandomNumberGenerator.new()
	h.seed = 4
	for cas in ["droit", "zigzag", "feinte", "bond", "revers", "fusil", "arc", "pas de côté", "enfoui"]:
		var touches := 0
		var etats := {}
		var esq := 0
		var duree := 0.
		for k in 5:
			P.prises.vider()
			P.prises.corps = {}
			j.corps.recoudre("l")
			j.vie = 1000.
			j.terre = 0.
			j.mort = false
			j.invul = 0.
			j.global_position = R.sol(S[0])
			j.pitch = 0.
			j.lampe_on = true
			j.armes.cour = "fusil" if cas == "fusil" else "arc" if cas == "arc" else "lampe"
			j.cartouches = 5
			var b: Vector3 = S[1]
			w.sens.oublier()
			w.sens.repousses = 0
			w.sens.retenue = 0.
			w.gene = 0.
			w.vie = 260.
			w.frappe = 0.
			w.visible = true
			w.hauteur = 0.
			w.leve = 0.
			w.v = 0.
			w.vol = {}
			w.corps3d.geste = ""
			w.global_position = Vector3(b.x, w.sol(b.x, b.z), b.z)
			w.rotation.y = atan2(j.global_position.x - b.x, j.global_position.z - b.z)
			j.rotation.y = atan2(-(b.x - j.global_position.x), -(b.z - j.global_position.z))
			w.plan_force = cas if cas in w.PLANS else ""
			w.cible = j
			w.esquives = 0
			if cas == "enfoui":
				var T: Array = R.clairiere(15., 5, 2.4, 1.5, .5)
				j.global_position = R.sol(T[0])
				w.global_position = R.sol(T[1])
				w.etat = "enfoui"
				w.t = 60.
				w.corps3d.enfonce = .6
			else:
				w.cadence = 0.
				w.sens._prendre(j.global_position, "vue", j.id)
				w.sens.vision = true
				w.passer("charge", 9.)
			var vie := 1000.
			for i in 900:
				var dt := 1. / 60.
				P.vivants.horloge += dt
				j.lampe_on = cas != "fusil" and cas != "enfoui"
				if cas in ["fusil", "arc"]: j.rotation.y = lerp_angle(j.rotation.y, atan2(-(w.global_position.x - j.global_position.x), -(w.global_position.z - j.global_position.z)), .25)
				if cas == "pas de côté" and w.etat in ["plonge", "frappe"]: j.global_position += w.global_basis.x * 3.4 * dt
				if cas == "enfoui" and i > 120: j.global_position = R.sol(j.global_position.move_toward(w.global_position, 2.4 * dt)) if w.etat == "enfoui" else j.global_position
				j.invul -= dt
				if i % 20 == 0: P.bruit(j.global_position, 20.)
				for q in P.bruits: q[2] -= dt
				P.bruits = P.bruits.filter(func(q): return q[2] > 0.)
				w.gene = 0. if cas != "fusil" else w.gene
				var la := w.global_position
				w.penser(dt)
				if not w.visible: break
				w.bouger(dt)
				P.prises.actualiser(dt)
				if P.prises.tient(j.id): P.prises.corps[j.id].piloter(dt)
				if la.distance_to(w.global_position) > .45 and w.etat != "prise" and w.visible: sauts += 1
				etats[w.etat] = etats.get(w.etat, 0) + 1
				if j.vie < vie: touches += 1; vie = j.vie
				if not j.vivant(): print("à terre")
				duree += dt
				if i % 120 == 0: await e.get_tree().process_frame
			esq += w.esquives
			if cas == "enfoui": print("ENFOUI fin ", w.etat, " d ", snappedf(j.global_position.distance_to(w.global_position), .1), " neige ", snappedf(P.monde.neige(j.global_position.x, j.global_position.z), .01), " enfonce ", snappedf(w.corps3d.enfonce, .01), " vivant ", j.vivant(), " debout ", P.debout().size())
		print("IMPREVU ", cas, " : touché ", touches, " fois en 5 essais, esquives ", esq, ", états ", etats)
		if cas in ["bond", "droit"]: e.verification(touches > 0, cas + " peut toucher")
		if cas == "fusil": e.verification(esq >= 1, "il esquive quand on le vise au fusil")
		if cas == "enfoui": e.verification(etats.has("prise"), "il tire quelqu'un sous la neige")
	print("IMPREVU savoir ", w.savoir, " sauts ", sauts)
	e.verification(sauts == 0, "aucun saut de position")
