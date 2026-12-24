extends RefCounted
## Le skieur image par image : sa vraie caméra, puis de près et de côté.
var P: Partie
var E: Node
var cam := Camera3D.new()
func suivre(cote: float, devant: float, haut: float, fov := 40.) -> void:
	var j := P.moi
	var c: float = P.ski.corps[j.id].cap if P.ski.corps.has(j.id) else j.rotation.y
	var f := Vector3(-sin(c), 0, -cos(c))
	var d := Vector3(-f.z, 0, f.x)
	var o := j.global_position + Vector3.UP * (.75 + P.monde.neige(j.global_position.x, j.global_position.z) * .9)
	cam.global_position = o + d * cote + f * devant + Vector3.UP * haut
	cam.global_position.y = maxf(cam.global_position.y, P.monde.sol(cam.global_position.x, cam.global_position.z) + .8)
	cam.look_at(o)
	cam.fov = fov
func pose(nom: String, cote: float, devant: float, haut: float) -> void:
	await E.photo("gl-%s-jeu" % nom)
	cam.current = true
	suivre(cote, devant, haut)
	await E.get_tree().process_frame
	suivre(cote, devant, haut)
	await E.photo("gl-" + nom)
	P.ski._cam.current = true
func depart(q: Array) -> void:
	if not P.ski.chausse(P.moi.id):
		for i in 400:
			if not P.ski.tombe(P.moi.id): break
			await E.attendre(.05)
		P.ski._paire(0, P.moi.id, P.moi.global_position, 0.)
	await E.placer(q[1] + Vector3.UP * .1, q[2], -.05)
	P.ski.cap = q[2]
	P.moi.velocity = Vector3.ZERO
	P.ski.corps[P.moi.id].cap = q[2]
func tester(e: Node) -> void:
	E = e
	P = E.P
	E.heure(10.)
	P.moi.invul = 1e7
	P.interface.visible = false
	P.veille.add_child(cam)
	var q: Array = load("res://outils/ski.gd").new().piste(P)
	var quoi: String = P.arg.get("quoi", "tout")
	if quoi in ["tout", "glisse"]:
		await depart(q)
		P.auto_dir = Vector2(0, -1)
		for i in 60:
			if P.ski.corps[P.moi.id].pousse < .35 and P.ski.corps[P.moi.id].pousse > .2: break
			await E.attendre(.016)
		await pose("pousse", 3.6, .6, .3)
		await E.attendre(1.6)
		await pose("droit", 3.2, 1.6, .3)
		P.auto_dir = Vector2.ZERO
		for s: float in [1., -1.]:
			P.auto_dir = Vector2(-s, 0)
			await E.attendre(.55)
			await pose("virage%d" % int(s), .3, 4., .4)
		P.auto_dir = Vector2(0, 1)
		await E.attendre(.35)
		await pose("arret", 1.5, 3.6, .4)
		await depart(q)
		P.moi.accroupi = true
		P.moi.velocity = Vector3(-sin(q[2]), 0, -cos(q[2])) * 9.
		P.auto_dir = Vector2.ZERO
		await E.attendre(.7)
		await pose("oeuf", 3.4, 1., .2)
		P.moi.accroupi = false
		await depart(q)
		P.moi.velocity = Vector3(-sin(q[2]) * 7., 5., -cos(q[2]) * 7.)
		await E.attendre(.42)
		await pose("saut", 3.6, 1., .2)
		await depart([0, q[1], q[2] + PI])
		P.auto_dir = Vector2(0, -1)
		await E.attendre(1.3)
		await pose("montee", 2.6, -2.6, .3)
		P.auto_dir = Vector2.ZERO
	if quoi in ["tout", "arbre", "roule"]:
		for genre in (["arbre", "roule"] if quoi == "tout" else [quoi]):
			var o: Vector3 = q[1]
			var c: float = q[2]
			var mieux := 1e9
			for a in range(-14, 15):
				for b in range(-14, 15):
					for k in P.troncs(q[1] + Vector3(a * 8, 0, b * 8), 4.):
						var g := P.ski.pente(Vector3(k.x, 0, k.y))
						if absf(k.x) > 180. or absf(k.y) > 180. or g.length() > .34 or P.monde.neige(k.x, k.y) < .12 or k.z < .14: continue
						var u := atan2(g.x, g.y)
						var dep := Vector3(k.x + sin(u) * 4., 0, k.y + cos(u) * 4.)
						if P.monde.interdit(dep.x, dep.z, 1.) or P.troncs(dep, 1.6).size() > 0 or P.troncs(Vector3(k.x, 0, k.y), 1.8).size() > 1: continue
						var n := absf(g.length() - .18)
						if n < mieux: mieux = n; o = dep; c = u
			o.y = P.monde.sol(o.x, o.z)
			print("arbre à ", mieux, " ", o, " pieds ", P.moi.corps.rest("foot_l"), " bassin ", P.moi.corps.rest("pelvis"), " jambe ", P.moi.corps.jambe)
			await depart([0, o, c])
			if genre == "arbre": P.moi.velocity = Vector3(-sin(c), 0, -cos(c)) * 10.
			else: P.ski.tomber.call_deferred(P.moi, 8.); P.moi.velocity = Vector3(-sin(c), 0, -cos(c)) * 4.
			for i in 200:
				if P.ski.tombe(P.moi.id): break
				await E.attendre(.016)
			cam.current = true
			var t0 := 0.
			print("genre ", P.ski.corps[P.moi.id].chute.get("genre", "aucun"))
			for t: float in [.05, .17, .45, .75, .95, 1.2, 1.5, 2.2, 2.75, 3.2, 3.6, 4.1]:
				while P.ski.tombe(P.moi.id) and P.ski.corps[P.moi.id].chute.t < t:
					suivre(3.4, -.5, .5, 50.)
					await E.get_tree().process_frame
				await E.photo("ch-%s-%04d" % [genre, int(t * 1000)])
				if t in [.17, 1.2]:
					P.ski._cam.current = true
					await E.photo("ch-%s-%04d-jeu" % [genre, int(t * 1000)])
					cam.current = true
			while P.ski.tombe(P.moi.id): await E.attendre(.05)
			P.ski._cam.current = false
			P.moi.cam.current = true
