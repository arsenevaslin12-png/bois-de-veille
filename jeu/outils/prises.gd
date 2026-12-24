extends RefCounted
## Chaque prise jouée en entier, vue de côté puis par les yeux de la victime. Un second trappeur sert de cobaye.
var P: Partie
var e
var cam: Camera3D
var R
func _debut(quoi: String, moi_: bool) -> Joueur:
	var S: Array = R.clairiere(15., 5, 2.4, 1.5, .5)
	var j: Joueur = P.moi
	if not moi_: j = P.joueurs[2]
	var o: Vector3 = R.sol(S[1])
	j.global_position = o
	j.cible_p = o
	j.velocity = Vector3.ZERO
	j.vie = 100.
	j.terre = 0.
	j.mort = false
	P.monde.suivre(o)
	var w := P.wendigo
	w.visible = true
	w.vie = 260.
	w.hauteur = 0.
	w.leve = 1.
	w.v = 0.
	w.rotation.y = atan2(S[0].x - S[1].x, S[0].z - S[1].z) + 1.2
	w.global_position = R.sol(o - w.global_basis.z.normalized() * 2.2)
	w.passer("guette", 9.)
	j.rotation.y = w.rotation.y + .3
	j.cible_r = j.rotation.y
	for i in 20:
		P.moi.set_physics_process(true)
		await e.get_tree().process_frame
	print("PRISES ", quoi, " ", P.prises.saisir(quoi, j, 1.))
	return j
func lancer(e_) -> void:
	e = e_
	P = e.P
	e.heure(16.)
	P.interface.visible = false
	R = load("res://outils/recit_film.gd").new()
	R.P = P
	for b in P.betes: b.queue_free()
	P.betes.clear()
	var x := Joueur.new() # un copain, comme chez un invité
	x.partie = P
	x.id = 2
	x.nom = "Sofiane"
	x.variante = 1
	x.couleur = Partie.COULEURS[1]
	P.add_child(x)
	P.joueurs[2] = x
	cam = Camera3D.new()
	cam.fov = 46.
	e.add_child(cam)
	var quoi := str(P.arg.get("quoi", "empoigne,arrache,neige,croque,traine")).split(",")
	P.interface.grain = 0.
	for g in quoi:
		for moi_ in [false, true]:
			if g in ["croque", "traine", "ecartele"] and moi_: continue
			P.prises.vider()
			P.prises.manque = {}
			for i in P.prises.corps.keys(): P.prises.corps.erase(i)
			x.visible = not moi_
			if g == "traine": x.terre = 45.
			P.moi.global_position = R.sol(Vector3(R.clairiere(15., 5, 2.4, 1.5, .5)[0]))
			var j: Joueur = await _debut(g, moi_)
			if g == "traine":
				j.terre = 45.
				P.prises.saisir("traine", j)
			cam.current = not moi_
			if moi_: j.cam.current = true
			var t := 0.
			var n := 0
			var fin: float = {neige = 6.6, ecartele = 3.6, fracasse = 4.4, traine = 5.}.get(g, 5.)
			while t < fin and P.en_jeu:
				await e.get_tree().physics_frame
				t += 1. / 60.
				if not moi_:
					if P.prises.tient(2) and P.prises.corps[2].phase == "vol": # ce que ferait la machine du copain
						var cp = P.prises.corps[2]
						var vv: Vector3 = cp.vol + Vector3.DOWN * 12.5 * cp.t
						x.cible_p = x.global_position + vv / 60.
						x.cible_p.y = maxf(x.cible_p.y, cp._sol(x.cible_p))
						x.global_position = x.cible_p
					else: x.cible_p = x.global_position
					var c := x.global_position.lerp(P.wendigo.global_position, .4) + Vector3.UP * .9
					var l := P.wendigo.global_basis.x.normalized()
					cam.global_position = c + l * (3.4 if g != "traine" else -3.4) + Vector3.UP * .9
					cam.look_at(c)
				if t > n * fin / 12.:
					await e.photo("pr-%s-%s-%02d" % [g, "moi" if moi_ else "vu", n])
					n += 1
			print("PRISES ", g, " fini : vie ", snappedf(j.vie, .1), " bras ", P.prises.manque.has(j.id), " tenu ", P.prises.tient(j.id), " etat ", P.wendigo.etat, " sol ", snappedf(j.global_position.y - P.monde.sol(j.global_position.x, j.global_position.z), .01))
			if not P.en_jeu: return
