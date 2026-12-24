extends RefCounted
## Dix traques sur un joueur qui marche en forêt la nuit : combien de fois et combien de temps chaque comportement apparaît.
func lancer(e) -> void:
	var P: Partie = e.P
	var w := P.wendigo
	var j := P.moi
	e.heure(23.)
	P.set_process(false)
	j.set_physics_process(false)
	j.invul = 1e9
	var temps := {}
	var fois := {}
	var h := RandomNumberGenerator.new()
	h.seed = 3
	var arrets := 0
	for k in 10:
		var o := Vector3.ZERO
		for i in 400:
			o = Vector3(h.randf_range(-140., 140.), 0, h.randf_range(-140., 140.))
			if not P.monde.interdit(o.x, o.z, 1.) and P.lieux.libre(o.x, o.z, 22.) and P.troncs(o, 24.).size() > 14: break
		o.y = P.monde.sol(o.x, o.z)
		j.global_position = o
		j.lampe_on = k % 2 == 0
		var d := Vector3(sin(k * 1.7), 0, cos(k * 1.7))
		w.visible = false
		w.etat = "absent"
		w.nuit_decidee = P.jour
		w.tactique = ["file", "affut", "arbre", "leurre", "file"][k % 5]
		w.ancre = o
		w.repere = o
		w.approches = 0
		w.delai_flair = 0.
		w.apparaitre(34.)
		if not w.visible: continue
		var avant := ""
		for i in 1500: # cent cinquante secondes
			P.vivants.horloge += .1
			P.t_jeu += .1
			var pas := j.global_position + d * .16
			if P.monde.interdit(pas.x, pas.z, .6) or not P.troncs(pas, .5).is_empty() or not P.lieux.libre(pas.x, pas.z, 6.): d = d.rotated(Vector3.UP, .7)
			elif int(i / 90) % 3 != 2: j.global_position = Vector3(pas.x, P.monde.sol(pas.x, pas.z), pas.z)
			if i % 6 == 0: P.bruit(j.global_position, 14.)
			for b in P.bruits: b[2] -= .1
			P.bruits = P.bruits.filter(func(b): return b[2] > 0.)
			var la := w.global_position
			var vu := w.visible
			w.penser(.1)
			if w.visible: w.bouger(.1)
			if vu and w.visible and la.distance_to(w.global_position) > 2.6: arrets += 1
			temps[w.etat] = temps.get(w.etat, 0.) + .1
			if w.etat != avant: fois[w.etat] = fois.get(w.etat, 0) + 1
			avant = w.etat
			if i % 300 == 0: await e.get_tree().process_frame
	for k in temps: temps[k] = snappedf(temps[k], 1.)
	print("TRAQUE secondes ", temps)
	print("TRAQUE fois ", fois, " sauts de position ", arrets)
	e.verification(fois.get("epie", 0) >= 6 and fois.get("flaire", 0) >= 2 and arrets == 0, "il guette, flaire et se déplace sans à-coup")
