extends RefCounted
## Mesure la fluidité du Wendigo sur de vraies traques à 60 images/s :
## glissement des pattes posées, à-coups des articulations, variété des gestes.
const MESURES := ["bassin", "col2", "thorax", "cou2", "tete", "brasG", "brasD", "avantG", "avantD", "cuisseG", "cuisseD", "jambeG", "jambeD"]
func lancer(e) -> void:
	var P: Partie = e.P
	var w := P.wendigo
	var j := P.moi
	e.heure(23.)
	P.set_process(false)
	j.set_physics_process(false)
	j.invul = 1e9
	var c = w.corps3d
	var h := RandomNumberGenerator.new()
	h.seed = 5
	var glisse := 0.
	var pose := 0.
	var coups := 0
	var pires := {}
	var vus := {}
	var cout := 0
	var pire_cout := 0
	var images := 0
	var suite := []
	var causes := {}
	var tenus := {}
	var v_avant := 0.
	var secs := 0.
	var par_geste := {}
	var cas := 0
	for k in 8:
		var o := Vector3.ZERO
		for i in 400:
			o = Vector3(h.randf_range(-140., 140.), 0, h.randf_range(-140., 140.))
			if not P.monde.interdit(o.x, o.z, 1.) and P.lieux.libre(o.x, o.z, 22.) and P.troncs(o, 24.).size() > 14: break
		o.y = P.monde.sol(o.x, o.z)
		j.global_position = o
		j.lampe_on = k % 2 == 0
		w.visible = false
		w.etat = "absent"
		w.nuit_decidee = P.jour
		w.tactique = ["file", "affut", "arbre", "leurre"][k % 4]
		w.ancre = o
		w.repere = o
		w.approches = 0
		w.delai_flair = 0.
		w.apparaitre(30.)
		if not w.visible: continue
		var avant := {}
		var vit := {}
		var pattes := {}
		var clip := ""
		for i in 3000:
			var dt := 1. / 60.
			P.vivants.horloge += dt
			P.t_jeu += dt
			if i % 40 == 0: P.bruit(j.global_position, 14.)
			for b in P.bruits: b[2] -= dt
			P.bruits = P.bruits.filter(func(b): return b[2] > 0.)
			w.penser(dt)
			if not w.visible: break
			var t0 := Time.get_ticks_usec()
			w.bouger(dt)
			t0 = Time.get_ticks_usec() - t0
			cout += t0
			pire_cout = maxi(pire_cout, t0)
			images += 1
			if i > 0 and absf(w.v - v_avant) > 5.5 * dt: secs += dt
			v_avant = w.v
			if c.clip != clip:
				clip = c.clip
				vus[clip] = vus.get(clip, 0) + 1
				if k == 0: suite.append(clip)
			for n in MESURES:
				var q: Quaternion = c.q[c.id[n]]
				if avant.has(n):
					var v := q * (avant[n] as Quaternion).inverse()
					if v.w < 0.: v = -v
					var a := Vector3(v.x, v.y, v.z) * 2. / dt
					if vit.has(n) and a.distance_to(vit[n]) > 7.5:
						coups += 1
						var quand := "geste" if c.get("reste_t") and c.reste_t >= 0. else "cycle"
						if n.begins_with("cuisse") or n.begins_with("jambe") or n.begins_with("bras") or n.begins_with("avant"):
							var x: String = ("pied" if n.begins_with("cuisse") or n.begins_with("jambe") else "main") + n.right(1)
							if c.get("tenu"): quand += " pose" if c.lache_t[x] > .5 and c.tenu[x] and tenus.get(x, 9) < 3 else " tenu" if c.tenu[x] else " lache" if c.lache_t[x] < .05 else " vol"
						causes[quand] = causes.get(quand, 0) + 1
						var cle: String = clip + " " + n
						pires[cle] = pires.get(cle, 0) + 1
					vit[n] = a
				avant[n] = q
			if c.get("tenu"):
				for x in c.tenu: tenus[x] = tenus.get(x, 0) + 1 if c.tenu[x] else 0
			if w.hauteur > .01 or w.en_l_air or w.etat == "epie": pattes.clear(); continue
			for n in ["mainG", "mainD", "piedG", "piedD"]:
				var m: Vector3 = w.global_transform * c.p[c.id[n]]
				var bas: bool = c.p[c.id[n]].y - c.ecarts[n] < (.145 if n.begins_with("main") else .11)
				if bas and pattes.has(n):
					var g := Vector2(m.x - pattes[n].x, m.z - pattes[n].z).length()
					glisse += g
					var cg: String = clip + (" tenu" if c.get("tenu") and c.tenu[n] else " libre")
					par_geste[cg] = par_geste.get(cg, Vector2.ZERO) + Vector2(g, dt)
					pose += dt
				if bas: pattes[n] = m
				else: pattes.erase(n)
			if i % 600 == 0: await e.get_tree().process_frame
	var l := pires.keys()
	l.sort_custom(func(a, b): return pires[a] > pires[b])
	print("FLUIDE glissement ", snappedf(glisse / maxf(pose, .01) * 100., .1), " cm/s sur ", snappedf(pose, 1.), " s d'appui ; à-coups ", snappedf(coups / maxf(images / 3600., .01), .1), " par minute ; allure brusque ", snappedf(secs / (images / 60.) * 100., .1), " % du temps ; ", snappedf(vus.values().reduce(func(a, b): return a + b, 0) / (images / 3600.), .1), " changements par minute ; ", vus.size(), " gestes ; ", snappedf(cout / 1000. / maxi(1, images), .01), " ms par image, pire ", snappedf(pire_cout / 1000., .1))
	print("FLUIDE gestes ", vus)
	print("FLUIDE à-coups ", l.slice(0, 14).map(func(a): return "%s:%d" % [a, pires[a]]))
	for g in par_geste: par_geste[g] = "%d cm/s, %d s" % [par_geste[g].x / par_geste[g].y * 100., par_geste[g].y]
	print("FLUIDE pattes ", par_geste)
	print("FLUIDE causes ", causes)
	print("FLUIDE suite ", suite.slice(0, 60))
