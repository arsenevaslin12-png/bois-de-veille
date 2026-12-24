extends RefCounted
## Mesure les va-et-vient : inversions avance/recule vers la proie, marche arrière, à-coups de vitesse.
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
	for cas in ["lampe", "fusil", "fuite"]:
		var tours := 0
		var arriere := 0.
		var coups := 0
		var arrets := 0
		var duree := 0.
		var suite := {}
		for k in 6:
			P.prises.vider()
			P.prises.corps = {}
			P.prises.delai = 1e6
			w.griffes_seules = true
			j.vie = 1e6
			j.terre = 0.
			j.mort = false
			j.global_position = R.sol(S[0])
			j.lampe_on = true
			j.armes.cour = "fusil" if cas == "fusil" else "lampe"
			j.cartouches = 5
			var b: Vector3 = S[1]
			w.sens.oublier()
			w.sens.repousses = 0
			w.sens.retenue = 0.
			w.gene = 0.
			w.vie = 1e6
			w.frappe = 0.
			w.visible = true
			w.hauteur = 0.
			w.leve = 0.
			w.v = 0.
			w.vol = {}
			w.plan_force = ""
			w.corps3d.hasard.seed = 40 + k
			w.sens.hasard.seed = 70 + k
			w.global_position = Vector3(b.x, w.sol(b.x, b.z), b.z)
			w.rotation.y = atan2(j.global_position.x - b.x, j.global_position.z - b.z)
			w.sens._prendre(j.global_position, "vue", j.id)
			w.cible = j
			w.passer("charge", 9.)
			var pas := []
			var depuis := 0.
			var av := w.global_position
			var va := 0.
			var trace := ""
			var dernier := ""
			var immobile := 0.
			for i in 1500:
				var dt := 1. / 60.
				P.t_jeu += dt
				P.vivants.horloge += dt
				j.invul = 0.
				j.rotation.y = lerp_angle(j.rotation.y, atan2(-(w.global_position.x - j.global_position.x), -(w.global_position.z - j.global_position.z)), .12)
				if cas == "fuite":
					var d := (j.global_position - w.global_position) * Vector3(1, 0, 1)
					var o := j.global_position + d.normalized().rotated(Vector3.UP, .5 * sin(i * .012)) * 3.6 * dt
					if not P.monde.interdit(o.x, o.z, .5): j.global_position = R.sol(o)
					j.rotation.y = atan2(-d.x, -d.z)
				if i % 20 == 0: P.bruit(j.global_position, 20.)
				for q in P.bruits: q[2] -= dt
				P.bruits = P.bruits.filter(func(q): return q[2] > 0.)
				w.penser(dt)
				if not w.visible: break
				w.bouger(dt)
				var dep := (w.global_position - av) * Vector3(1, 0, 1)
				av = w.global_position
				var vv := dep.length() / dt
				if dep.dot(w.global_basis.z) / dt < -.35: arriere += dt
				if absf(vv - va) > 1.6:
					coups += 1
					suite["coup " + dernier + ">" + w.etat + ":" + w.corps3d.geste] = suite.get("coup " + dernier + ">" + w.etat + ":" + w.corps3d.geste, 0) + 1
				va = vv
				depuis += dt
				if i % 6 == 0:
					pas.append(w.global_position)
					if pas.size() > 13:
						var d1: Vector3 = pas[-7] - pas[-13]
						var d2: Vector3 = pas[-1] - pas[-7]
						if d1.length() > .5 and d2.length() > .5 and d1.normalized().dot(d2.normalized()) < -.25 and depuis > 1.:
							tours += 1
							depuis = 0.
							suite["demi " + w.etat] = suite.get("demi " + w.etat, 0) + 1
				if vv < .25 and w.etat not in ["epie", "cache"]:
					immobile += dt
					if immobile > .25 and immobile - dt <= .25:
						arrets += 1
						suite["arret " + w.etat + ":" + w.corps3d.geste] = suite.get("arret " + w.etat + ":" + w.corps3d.geste, 0) + 1
				else: immobile = 0.
				duree += dt
				if w.etat != dernier:
					dernier = w.etat
					trace += "%s@%.1f " % [dernier.left(6), i * dt]
				if i % 120 == 0: await e.get_tree().process_frame
			if k < 3: print("ALLURE ", cas, " ", trace)
		print("ALLURE BILAN ", cas, " demi-tours<2,2s ", tours, " | marche arrière ", snappedf(arriere, .1), " s | à-coups ", coups, " | arrêts ", arrets, " | ", snappedf(duree, 1.), " s ", suite)
	P.prises.delai = 0.
	w.griffes_seules = false
