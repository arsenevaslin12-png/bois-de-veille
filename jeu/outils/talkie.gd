extends RefCounted
## Le talkie vu par celui qui parle, puis chez un autre joueur.
func tester(E: Node) -> void:
	var P: Partie = E.P
	var M := P.interface.micro
	E.heure(10.5)
	var l: Dictionary = P.lieux.L.camp
	await E.placer(l.p + Vector3(6, 0, 9), .55)
	M.mode = Micro.TOUCHE
	M.radio = true
	M.emet = true
	for arme in ["lampe", "arc"]:
		P.moi.armes.choisir(arme)
		await E.attendre(1.2)
		await E.photo("talkie-" + arme)
	P.moi.armes.choisir("lampe")
	var j := Joueur.new()
	j.partie = P
	j.id = 2
	j.nom = "Lina"
	j.couleur = Partie.COULEURS[1]
	j.variante = 1
	var o := P.moi.global_position - P.moi.global_transform.basis.z * 1.9
	j.position = Vector3(o.x, P.monde.sol(o.x, o.z) + .05, o.z)
	j.rotation.y = P.moi.rotation.y + PI - .35
	j.cible_p = j.position
	j.cible_r = j.rotation.y
	P.add_child(j)
	P.joueurs[2] = j
	M.radio = false
	M.emet = false
	M.occupe_par = 2
	M._occupe_t = Time.get_ticks_msec() + 60000
	await E.attendre(1.5)
	await E.photo("talkie-autre")
