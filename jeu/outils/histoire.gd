extends RefCounted
## Jouer l'histoire du début à la fin, sans rien sauter, en photographiant chaque moment.
var P: Partie
var e
var i := 0
func _photo(nom: String) -> void:
	await e.photo("hi-%02d-%s" % [i, nom])
	i += 1
func _attendre(s: float) -> void:
	var a := P.t_jeu
	while P.t_jeu - a < s: await e.get_tree().process_frame
func _aller(q: Vector3, recul: Vector3) -> void:
	var o := q + recul
	P.moi.global_position = Vector3(o.x, maxf(q.y - 1.2, P.monde.sol(o.x, o.z)) + .1 if P.lieux.dedans(q) == "" else q.y - .9, o.z)
	P.moi.velocity = Vector3.ZERO
	P.monde.suivre(P.moi.global_position)
	_regarder(q)
	for k in 12: await e.get_tree().physics_frame
	_regarder(q)
func _regarder(q: Vector3) -> void:
	var v := q - P.moi.tete.global_position
	P.moi.rotation.y = atan2(-v.x, -v.z)
	P.moi.pitch = atan2(v.y, Vector2(v.x, v.z).length())
func _faire(max_: float) -> bool: # tenir E jusqu'à ce que l'étape change
	var n: int = P.histoire.n
	P.auto_e = true
	var a := P.t_jeu
	while P.histoire.n == n and P.t_jeu - a < max_: await e.get_tree().process_frame
	P.auto_e = false
	print("HISTOIRE ", n, " ", Histoire.ETAPES[n][0], " : ", "ok" if P.histoire.n != n else "BLOQUÉ, action « %s »" % P.moi.action.get("tx", P.moi.action), "  %.1f s, %.1f h" % [P.t_jeu - a, P.ciel.heure])
	return P.histoire.n != n
func _peser(k: String) -> void:
	var c := P.combles.g
	P.moi.global_position = c.to_global(Histoire.BALANCE + Vector3(.75, 0, 0))
	_regarder(P.histoire.cadran.global_position)
	await _attendre(.4)
	await _faire(6.)
	await _attendre(.8)
	await _photo("pesee" + k)
	await _attendre(3.)
func lancer(essai) -> void:
	e = essai
	P = e.P
	var H := P.histoire
	var c := P.combles.g
	P.interface.teinte = .4
	H.van.ranger()
	H.attend[1] = "une sœur"
	H.charger({n = 1})
	P.ciel.heure = 9.
	await _aller(c.to_global(Vector3(-.4, 1.2, -2.6)), Vector3.ZERO)
	P.moi.global_position = c.to_global(Vector3(-.2, .05, -2.4))
	await _faire(4.)
	P.moi.global_position = c.to_global(Vector3(1.0, .05, -3.0))
	_regarder(c.to_global(Histoire.RADIO))
	await _attendre(.5)
	await _photo("radio")
	await _faire(5.)
	await _attendre(3.)
	await _photo("mireille")
	for k in ["1"]: await _peser(k)
	var b: Vector3 = H.billot.global_position
	await _aller(b + Vector3.UP * .5, c.global_basis.x * 1.3)
	await _photo("billot")
	P.auto_e = true
	await _attendre(4.6)
	var q: Vector3 = P.anselme.o.position
	print("HISTOIRE derrière : ", P.anselme.o.visible, " à ", q.distance_to(P.moi.global_position))
	P.auto_e = false
	await _attendre(.5)
	_regarder(q + Vector3.UP * 1.45)
	await _attendre(.12)
	await _photo("dos")
	await _attendre(1.2)
	await _photo("dos2")
	_regarder(b + Vector3.UP * .5)
	await _faire(9.)
	for k in [["fusible", "scierie"], ["pose1", "gare"]]:
		var o: Array = H.objectif()
		await _aller(o[1], (P.lieux.L[k[1]].dedans - o[1]).normalized() * .8 * Vector3(1, 0, 1) if k[1] != "gare" else Vector3(0, .3, -1.))
		if k[1] == "gare": P.moi.global_position = o[1] + Vector3(0, .3, -1.)
		_regarder(o[1])
		await _attendre(.4)
		await _photo(k[0])
		await _faire(9.)
	await _attendre(20.)
	print("HISTOIRE soir, heure ", P.ciel.heure)
	await _photo("soir")
	P.moi.global_position = c.to_global(Vector3(1.0, .05, -3.0))
	_regarder(c.to_global(Histoire.TABLE))
	await _faire(4.)
	await _attendre(.6)
	await _photo("table")
	await _faire(5.)
	await _attendre(5.)
	P.moi.global_position = c.to_global(Histoire.LIT + Vector3(-1.2, -.5, .3))
	_regarder(c.to_global(Histoire.LIT))
	await _attendre(.4)
	await _photo("lit")
	await _faire(5.)
	await _attendre(4.25)
	await _photo("reveil")
	await _attendre(3.)
	await _photo("nuit")
	P.moi.global_position = c.to_global(Combles.BAS)
	_regarder(c.to_global(Combles.BAS + Vector3(-.6, 1.4, 0)))
	await _attendre(.4)
	await _photo("echelle")
	await _faire(6.)
	await _attendre(.6)
	await _photo("combles")
	P.moi.global_position = c.to_global(Vector3(.5, 2.69, -2.7))
	_regarder(c.to_global(Combles.LIVRE))
	await _attendre(.4)
	await _faire(5.)
	await _attendre(.6)
	await _photo("registre")
	await _attendre(1.2)
	P.combles.feuille.visible = false
	await _attendre(.5)
	_regarder(P.anselme.o.position + Vector3.UP * 1.3)
	await _attendre(.5)
	await _photo("manteaux")
	await _attendre(.85)
	await _photo("manteaux2")
	await _attendre(9.)
	await _peser("2")
	print("HISTOIRE matin, jour ", P.jour, " heure ", P.ciel.heure, " dedans ", P.lieux.dedans(P.moi.global_position))
	await _photo("matin")
	P.moi.global_position = c.to_global(Vector3(1.0, .05, -3.0))
	_regarder(c.to_global(Histoire.RADIO))
	await _attendre(.4)
	await _faire(5.)
	await _attendre(.5)
	P.moi.global_position = P.lieux.vers("col", Vector3(-.5, .05, -2.4))
	P.monde.suivre(P.moi.global_position)
	await _attendre(.8)
	_regarder(H.paul.global_position + Vector3.UP * 1.4)
	await _attendre(.5)
	await _photo("paul")
	await _faire(5.)
	await _attendre(2.5)
	_regarder(H.paul.global_position + Vector3.UP * 1.4)
	await _attendre(.4)
	await _photo("paul2")
	for k in ["courroie", "enferme", "pose2"]:
		var o: Array = H.objectif()
		P.moi.global_position = P.lieux.vers("col", Vector3(.45, .05, -2.0)) if k == "courroie" else P.lieux.L.col.porte + Vector3(0, .3, 0) if k == "enferme" else o[1] + Vector3(0, .3, -1.)
		P.monde.suivre(P.moi.global_position)
		_regarder(o[1])
		await _attendre(.4)
		await _faire(9.)
	await _attendre(.6)
	var t: Vector3 = P.lieux.L.gare.treuil
	for k in 3:
		_regarder(t + Vector3(0, .8, 6).rotated(Vector3.UP, 2.1 + k * 1.1))
		await _attendre(.4)
		await _photo("cercle%d" % k)
	_regarder(t)
	await _attendre(.4)
	await _faire(9.)
	print("HISTOIRE cable ", P.cable, " veilleurs ", H.veilleurs.size(), " bête ", P.wendigo.etat, " ", P.wendigo.visible, " rencontres ", P.rencontres.vues)
	for k in 400:
		P.moi.vie = 100.
		P.moi.invul = 9.
		if P.fini or H.scene == "epilogue": break
		await _attendre(.5)
	print("HISTOIRE scène ", H.scene, " fini ", P.fini)
	await e.get_tree().create_timer(4.).timeout
	await _photo("fin")
