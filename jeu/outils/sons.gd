extends RefCounted
## Chaque nom demandé dans le code a un fichier, et l'ambiance reste ponctuelle.
func tester(E: Node) -> void:
	var P: Partie = E.P
	var noms := {}
	var re := RegEx.create_from_string("(?:Sons\\.jouer|_dire)\\(\"([a-z_0-9]+)\"")
	for f in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd"): continue
		for m in re.search_all(FileAccess.get_file_as_string("res://scripts/" + f)): noms[m.get_string(1)] = f
	for n in ["corbeau", "ecureuil", "lagopede", "aigle", "renard_cri", "loups_loin", "avalanche", "eboulement", "vent_cabane", "pas_bois", "pas_pierre", "pas_terre", "choc_pierre", "choc_metal", "choc_mou", "porte_ferme"]: noms[n] = "liste"
	var faux := 0
	for n in noms:
		if n == "pas_neige_" or n == "pas_plancher_": continue
		if not Sons.existe(n):
			faux += 1
			print("RATÉ  son absent : ", n, " (", noms[n], ")")
	print("OK    ", noms.size() - faux, " noms trouvés")
	var a: Node = P.get_node("Ambiance")
	a.r.seed = 4
	P.wendigo.visible = false
	for q in [["jour", 10.], ["nuit", 23.]]:
		a.joues.clear()
		E.heure(q[1])
		P.ciel.maj()
		for i in 6000: a._process(.1) # dix minutes
		var total: int = a.joues.values().reduce(func(x, y): return x + y, 0)
		print("%s  %s : %d sons en dix minutes %s" % ["OK  " if total > 8 and total < 60 else "RATÉ", q[0], total, a.joues])
	P.silence = true
	a.joues.clear()
	for i in 6000: a._process(.1)
	print("OK    silence respecté" if a.joues.is_empty() else "RATÉ  bruit pendant le silence")
	P.silence = false
