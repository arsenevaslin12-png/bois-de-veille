extends Node
## L'histoire à deux : chaque étape doit avancer chez les deux, qui que ce soit qui la fasse.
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
		var H := P.histoire
		var L := Histoire.ETAPES
		ok("histoire lancée", H.mene())
		for k in range(1, H.rang("paul") + 1):
			ok("étape %s chez moi" % L[k][0], await att(func(): return H.n >= k, 25.))
			if L[k][0] in ["soir", "mange"]: P.ciel.heure = 18.
			if L[k][0] in ["fusible", "pose1"]: # l'hôte porte et pose le fusible
				P._piece("fusible", 1, L[k][0] == "pose1", Vector3.ZERO) if not P.en_ligne() else P.rpc_tous("_piece", ["fusible", 0 if L[k][0] == "pose1" else 1, L[k][0] == "pose1", Vector3.ZERO])
		await get_tree().create_timer(6.).timeout
	else:
		P.mon_nom = "Lina"
		P.chercher()
		ok("partie trouvée", await att(func(): return P.trouvees.size() > 0, 60.))
		P.rejoindre(P.trouvees.keys()[0] if P.trouvees.size() else "127.0.0.1")
		ok("la partie commence", await att(func(): return P.en_jeu, 60.))
		var H := P.histoire
		var L := Histoire.ETAPES
		var c := P.combles.g
		await get_tree().create_timer(3.).timeout
		P.moi.global_position = c.to_global(Vector3(1., .05, -3.))
		for k in range(1, H.rang("paul") + 1):
			ok("étape %s chez moi" % L[k][0], await att(func(): return H.n >= k, 25.))
			await get_tree().create_timer(1.5).timeout
			match L[k][0]:
				"radio1", "pesee1", "bois", "mange", "dors", "pesee2", "radio2": P.demander("histoire", [L[k][0]])
				"pas":
					await get_tree().create_timer(6.).timeout
					P.moi.global_position = c.to_global(Combles.BAS)
					await get_tree().create_timer(.6).timeout
					P.demander("combles", [1])
				"registre":
					P.demander("combles", [2])
					await get_tree().create_timer(1.6).timeout
					P.combles.feuille.visible = false
			if L[k][0] == "pose1": P.moi.global_position = c.to_global(Vector3(1., .05, -3.))
		ok("réveillée le lendemain", await att(func(): return P.jour == 1, 14.))
	get_tree().quit()
