extends Node
## Deux copies du jeu : ce que l'une subit, l'autre doit le voir.
var P: Partie
func ok(n: String, b: bool) -> void:
	print(("OK     " if b else "RATÉ   ") + n)
func att(c: Callable, s := 12.) -> bool:
	var t := 0.
	while t < s:
		if c.call(): return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return c.call()
func _ready() -> void:
	var hote: bool = P.arg["reseau"] == "hote"
	await get_tree().create_timer(1.).timeout
	if hote:
		P.mon_nom = "Marc"
		P.creer()
		ok("un invité est là", await att(func(): return P.salon.size() == 2, 60.))
		await get_tree().create_timer(1.).timeout
		P.lancer()
		await get_tree().create_timer(3.).timeout
		P.ciel.heure = 21.
		var R = load("res://outils/recit_film.gd").new()
		R.P = P
		var S: Array = R.clairiere(15., 5, 2.4, 1.5, .5)
		P.moi.global_position = R.sol(S[0]) + Vector3.UP * .1
		var id: int = P.joueurs.keys().filter(func(k): return k != 1)[0]
		var j: Joueur = P.joueurs[id]
		_placer.rpc_id(id, R.sol(S[1]) + Vector3.UP * .1)
		await get_tree().create_timer(2.).timeout
		var w := P.wendigo
		for g in ["empoigne", "fracasse", "arrache", "neige"]:
			w.visible = true
			w.leve = 1.
			w.global_position = R.sol(j.global_position + Vector3(2.2, 0, 0))
			w.passer("guette", 5.)
			ok(g + " : prise décidée", P.prises.saisir(g, j, 1.))
			ok(g + " : je le vois tenu", await att(func(): return P.prises.tient(id), 2.))
			ok(g + " : il est relâché", await att(func(): return not P.prises.tient(id) and P.prises.cours.is_empty(), 12.))
			if g == "arrache":
				ok("bras manquant chez moi", P.prises.manque.has(id))
				ok("garrot vu chez moi", await att(func(): return P.prises.garrot.has(id), 14.))
			_soigner.rpc_id(id)
			await get_tree().create_timer(1.).timeout
		w.passer("absent", 90.)
		P.separe.emporter(id, 0)
		ok("mon copain est sous terre", await att(func(): return Grottes.dans(j.cible_p), 12.))
		ok("les trois sorties sont bouchées", not P.separe.bouche.has(false))
		var s: Array = Grottes.FAILLES[1]
		P.moi.global_position = Vector3(s[0], P.monde.sol(s[0], s[1]) + .2, s[1]) + Vector3(0, 0, 2.).rotated(Vector3.UP, s[2])
		await get_tree().create_timer(.5).timeout
		P.demander("creuser", [1])
		ok("la bonne faille s'ouvre", await att(func(): return not P.separe.bouche[1], 3.))
		ok("il est ressorti", await att(func(): return not Grottes.dans(j.cible_p) and not P.separe.perdus.has(id), 20.))
		P.jour = 1
		_au_chalet.rpc_id(id)
		ok("combles : il est monté", await att(func(): return P.combles.dedans(j), 12.))
		P.prises.saisir("ecartele", j, 1.)
		ok("écartelé : il meurt chez moi", await att(func(): return j.mort or j.terre > 0., 8.))
		P.combles.tenir()
		print("REGISTRE ", P.combles.gens())
		await get_tree().create_timer(2.).timeout
	else:
		P.mon_nom = "Lina"
		P.chercher()
		ok("partie trouvée", await att(func(): return P.trouvees.size() > 0, 60.))
		P.rejoindre(P.trouvees.keys()[0] if P.trouvees.size() else "127.0.0.1")
		ok("la partie commence", await att(func(): return P.en_jeu, 60.))
		for g in ["empoigne", "fracasse", "arrache", "neige"]:
			ok(g + " : je suis pris", await att(func(): return P.prises.tient(P.moi.id), 30.))
			ok(g + " : la bête joue le geste", await att(func(): return P.wendigo.corps3d.clip.begins_with({empoigne = "empoigne", fracasse = "fracasse", arrache = "arrache", neige = "main_"}[g]), 2.))
			ok(g + " : je me relève", await att(func(): return not P.prises.tient(P.moi.id), 12.))
			if g == "arrache":
				ok("j'ai perdu un bras", P.prises.manque.has(P.moi.id))
				P.auto_e = true
				ok("je me fais un garrot", await att(func(): return P.prises.garrot.has(P.moi.id), 12.))
				P.auto_e = false
		ok("je me réveille sous terre", await att(func(): return Grottes.dans(P.moi.global_position), 20.))
		ok("on a creusé pour moi", await att(func(): return not P.separe.bouche[1], 20.))
		P.moi.global_position = P.grottes.fond(1)
		await get_tree().create_timer(.6).timeout
		P.demander("grotte", [1, 0])
		ok("dehors", await att(func(): return not Grottes.dans(P.moi.global_position), 6.))
		await get_tree().create_timer(15.).timeout
	get_tree().quit()
@rpc("any_peer", "reliable")
func _au_chalet() -> void:
	P.jour = 1
	P.moi.global_position = P.combles.g.to_global(Combles.BAS)
	await get_tree().create_timer(.8).timeout
	P.demander("combles", [1])
	ok("combles : je suis monté", await att(func(): return P.combles.dedans(P.moi), 4.))
@rpc("any_peer", "reliable")
func _placer(o: Vector3) -> void: P.moi.global_position = o
@rpc("any_peer", "reliable")
func _soigner() -> void:
	P.moi.vie = 100.
	P.moi.invul = 0.
