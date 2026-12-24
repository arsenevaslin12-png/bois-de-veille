extends SceneTree
## Deux scènes complètes, chaque pilote en mode Dummy. Sortie mesurée après
## spatialisation, y compris derrière une cloison. Aucune entrée physique.
class Conducteur extends Node:
	var action := ""
	var finie := false
	@rpc("authority", "reliable")
	func commander(ordre: String) -> void: action = ordre
	@rpc("any_peer", "reliable")
	func accuse() -> void: finie = true

var P: Partie
var commande := Conducteur.new()
var compteur := 0
var mesure := AudioEffectCapture.new()
var role := ""
var id := 0
var base := Vector3.ZERO

func _initialize() -> void:
	executer.call_deferred()

func verif(fait: bool, texte: String) -> bool:
	print(("OK   " if fait else "RATÉ ") + texte)
	if not fait: compteur += 1
	return fait

func attendre(condition: Callable, limite := 12.) -> bool:
	var fin := Time.get_ticks_msec() + int(limite * 1000)
	while Time.get_ticks_msec() < fin:
		if condition.call(): return true
		await process_frame
	return false

func executer() -> void:
	P = load("res://principal.tscn").instantiate()
	root.add_child(P)
	commande.name = "Banc"
	root.add_child(commande)
	if not await attendre(func(): return P.interface and P.interface.prete, 100.):
		quit(2)
		return
	role = P.arg["controle-voix"]
	P.arg.reseau = role
	var v := P.interface.voix
	verif(not v.accord and P.interface.micro.mode == Micro.COUPE and AudioServer.get_bus_index("Entree") < 0, "Micro fermé et imitation refusée par défaut")
	# Seuls les appels passent par cette voie de mesure. Le son de la forêt reste indépendant.
	var i := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(i, "MesureAppels")
	mesure.buffer_length = 3.
	AudioServer.add_bus_effect(i, mesure)
	v.bus_sortie = AudioServer.get_bus_name(i)
	if role == "hote": await hote()
	else: await invite()
	v.fermer()
	await Sons.terminer_essai()
	AudioServer.remove_bus(i)
	print("BILAN ", role, " erreurs=", compteur, " • sons prédéfinis, micro fermé")
	quit(1 if compteur else 0)

func ordre(action: String) -> void:
	commande.finie = false
	commande.commander.rpc_id(id, action)
	verif(await attendre(func(): return commande.finie), "Confirmation invitée – " + action)

func placer() -> void:
	P.set_process(false)
	for j: Joueur in P.joueurs.values():
		j.set_physics_process(false)
	base = P.lieux.L.meules.p + Vector3.UP * 40.
	P.moi.position = base
	P.moi.rotation = Vector3.ZERO
	P.moi.tete.rotation = Vector3.ZERO

func niveau() -> float:
	var n := mesure.get_frames_available()
	if n == 0: return -150.
	var somme := 0.
	for e in mesure.get_buffer(n): somme += e.length_squared()
	return linear_to_db(maxf(.0000001, sqrt(somme / (2. * n))))

func tester_appel(distance: float, avec_mur: bool) -> float:
	P.joueurs[id].position = base + Vector3.FORWARD * distance
	var mur: StaticBody3D
	if avec_mur:
		mur = StaticBody3D.new()
		var forme := CollisionShape3D.new()
		var boite := BoxShape3D.new()
		boite.size = Vector3(3., 4., .2)
		forme.shape = boite
		mur.add_child(forme)
		P.add_child(mur)
		mur.position = base + Vector3(0., 1.5, -distance * .5)
	await physics_frame
	await physics_frame
	verif(P.vue(P.moi.tete.global_position, P.joueurs[id].tete.global_position) != avec_mur, "Trajet acoustique conforme à la géométrie")
	mesure.clear_buffer()
	await ordre("siffler")
	await create_timer(.27).timeout
	var v := P.interface.voix
	var lecteur: AudioStreamPlayer3D = v.sources.get(id)
	verif(lecteur and lecteur.playing and lecteur.get_playback_position() > .01, "Lecture en progression à %.0f m" % distance)
	if lecteur: verif((lecteur.bus == v.bus_mur) == avec_mur, "Filtrage correspondant à la cloison")
	await create_timer(1.35).timeout
	var db := niveau()
	print("Mesure sortie – distance=%.0f m, cloison=%s, niveau=%.2f dBFS" % [distance, avec_mur, db])
	if mur: mur.queue_free()
	await create_timer(1.).timeout
	return db

func hote() -> void:
	if not verif(P.creer(), "Écoute sur 127.0.0.1"): return
	if not verif(await attendre(func(): return P.salon.size() == 2, 60.), "Deux copies connectées"): return
	id = P.salon[1][0]
	P.lancer()
	placer()
	var v := P.interface.voix
	if not verif(await attendre(func(): return v.accords.has(id)), "Choix reçu par l'hôte"): return
	verif(not v.accords[id], "Refus individuel reçu")
	P.interface.pause()
	await process_frame
	var curseurs := P.interface.menu.find_children("*", "HSlider", true, false).filter(func(c): return c.accessibility_name in ["Grain", "Filtre caméra"])
	verif(curseurs.size() == 2, "Grain et filtre réglables dans la pause")
	if curseurs.size() == 2:
		curseurs[0].value = 0.
		curseurs[1].value = .7
		verif(is_zero_approx(P.interface.grain) and is_equal_approx(P.interface.teinte, .7), "Grain coupé et teinte réglée indépendamment")
		curseurs[1].value = 0.
		verif(is_zero_approx(P.interface.teinte), "Teinte coupée")
	P.interface.reprendre()
	var proche := await tester_appel(3., false)
	var loin := await tester_appel(23., false)
	var cloison := await tester_appel(3., true)
	verif(proche > -65. and loin > -100. and proche > loin + 7., "Atténuation réellement mixée avec la distance")
	verif(cloison > -110. and proche > cloison + 7., "Atténuation réellement mixée derrière le mur")
	verif(v.appels.is_empty(), "Aucun appel imitable après refus")
	P.rpc_tous("_fin", [false, ""])
	if not verif(await attendre(func(): return not P.en_jeu), "Retour à l'écran de fin"): return
	verif(v.accords.is_empty() and v.sources.is_empty() and v.derniers.is_empty(), "Choix et appels effacés en fin de partie")
	await ordre("accepter")
	P.lancer()
	placer()
	if not verif(await attendre(func(): return v.accords.get(id, false)), "Accord distinct avant la deuxième manche"): return
	P.moi.position = P.lieux.L.meules.porte + Vector3.UP
	P.joueurs[id].position = P.moi.position + Vector3.FORWARD * 3.
	await ordre("siffler")
	verif(await attendre(func(): return v.appels.has(id)), "Sifflement éligible après accord")
	await create_timer(2.6).timeout
	P.ciel.heure = 22.
	P.wendigo.visible = true
	P.wendigo.etat = "guette"
	P.wendigo.cible = P.moi
	P.wendigo.position = P.moi.position + Vector3.RIGHT * 18.
	v.attente = 0.
	verif(await attendre(func(): return v.nombre == 1, 3.), "Imitation déclenchée de nuit par la phase de guet")
	if v.sources.has(id):
		var l: AudioStreamPlayer3D = v.sources[id]
		verif(l.position.distance_to(P.moi.position) > 14. and l.position.x < P.moi.position.x and l.pitch_scale < 1., "Source déplacée à l'opposé du Wendigo, tonalité infléchie")
	else: verif(false, "Source du leurre introuvable")
	verif(v.appels.is_empty(), "Appel consommé après imitation")
	await ordre("entendu")
	for k in 5: v.tenter_leurrer()
	verif(v.nombre == 3, "Plafond de trois leurres par manche, repli sans nouvelle prise")
	await ordre("siffler")
	verif(await attendre(func(): return v.appels.has(id)), "Nouvel appel présent avant déconnexion")
	commande.commander.rpc_id(id, "partir")
	verif(await attendre(func(): return not P.joueurs.has(id), 25.), "Départ de l'invité")
	verif(not v.appels.has(id) and not v.sources.has(id) and not v.accords.has(id), "Appel, lecteur et choix de l'invité effacés")
	P.quitter()
	P.seul()
	placer()
	verif(v.nombre == 0 and not v.accord and v.appels.is_empty(), "Aucun événement ni accord repris en solo")
	P.interface.pause()
	verif(paused, "La pause solo arrête la simulation")
	var touche := InputEventKey.new()
	touche.pressed = true
	touche.keycode = KEY_ESCAPE
	P.interface._input(touche)
	verif(not paused and P.interface.page == "jeu", "Échap rend la main en solo")
	paused = false
	P.moi.position = P.lieux.L.meules.porte + Vector3.UP
	P.wendigo.cible = P.moi
	P.wendigo.position = P.moi.position + Vector3.RIGHT * 18.
	P.wendigo.visible = true
	P.wendigo.etat = "guette"
	v.attente = 0.
	P.ciel.heure = 12.
	await create_timer(.15).timeout
	verif(v.nombre == 0, "Aucun leurre lancé de jour")
	P.ciel.heure = 22.
	verif(await attendre(func(): return v.nombre == 1, 3.), "Repli nocturne en solo")
	verif(v.sources.has(0) and v.dernier_bruit in v.REPLIS, "Son familier embarqué choisi sans donnée vocale")
	P.quitter()

func invite() -> void:
	P.chercher()
	if not verif(await attendre(func(): return P.trouvees.has("127.0.0.1"), 60.), "Partie retrouvée en boucle locale"): return
	P.rejoindre("127.0.0.1")
	var v := P.interface.voix
	if not verif(await attendre(func(): return P.en_jeu, 40.), "Première manche"): return
	placer()
	while await attendre(func(): return commande.action != "", 36.):
		var action := commande.action
		commande.action = ""
		match action:
			"siffler":
				var touche := InputEventKey.new()
				touche.physical_keycode = KEY_T
				touche.pressed = true
				var deja := v.sources.size()
				P.interface._input(touche)
				verif(v.sources.size() == deja, "La touche T ne siffle plus")
				v.siffler() # le trajet du son reste mesuré avec cet appel interne
			"accepter":
				if not verif(await attendre(func(): return not P.en_jeu), "Fin reçue"): return
				verif(not v.accord and not v.actif and v.sources.is_empty(), "Aucun choix ni lecteur conservé")
				var b := P.interface.menu.get_node_or_null("ChoixAppels")
				if not verif(b != null, "Option individuelle de revanche"): return
				b.pressed.emit()
				verif(v.accord, "Choix par le bouton")
			"entendu":
				verif(v.nombre == 1, "Même événement côté invité")
			"partir":
				verif(v.nombre == 3, "Plafond confirmé côté invité")
				P.quitter()
				verif(not v.actif and not v.accord and v.sources.is_empty(), "Purge locale à la sortie")
				return
		commande.accuse.rpc_id(1)
		if action == "accepter":
			if not verif(await attendre(func(): return P.en_jeu), "Deuxième manche"): return
			placer()
	verif(false, "Ordre hôte non reçu")
