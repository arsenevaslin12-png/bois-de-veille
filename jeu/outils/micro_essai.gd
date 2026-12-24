extends SceneTree
## Deux copies du jeu, une vraie phrase (voix de synthèse) à la place du micro.
## L'invité enregistre ce qu'il entend, pour vérifier que l'on comprend les mots.
class Conducteur extends Node:
	var action := ""
	var finie := false
	@rpc("authority", "reliable")
	func commander(o: String) -> void: action = o
	@rpc("any_peer", "reliable")
	func accuse() -> void: finie = true

var P: Partie
var M: Micro
var c := Conducteur.new()
var prise := AudioEffectCapture.new()
var rates := 0
var role := ""
var sortie := ""
var id := 0
var base := Vector3.ZERO

func _initialize() -> void: executer.call_deferred()
func ok(v: bool, t: String) -> bool:
	print(("OK   " if v else "RATÉ ") + t)
	if not v: rates += 1
	return v
func att(f: Callable, s := 12.) -> bool:
	var fin := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fin:
		if f.call(): return true
		await process_frame
	return false
func touche(k: Key, p: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = p
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func executer() -> void:
	P = load("res://principal.tscn").instantiate()
	root.add_child(P)
	c.name = "Banc"
	root.add_child(c)
	if not await att(func(): return P.interface and P.interface.prete, 100.):
		quit(2)
		return
	role = P.arg["micro-essai"]
	sortie = P.arg["sortie"]
	P.arg.reseau = role
	M = P.interface.micro
	ok(M.mode == Micro.COUPE and AudioServer.get_bus_index("Entree") < 0, "micro fermé au lancement")
	var n := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(n, "Oreille")
	prise.buffer_length = 9.
	AudioServer.add_bus_effect(n, prise)
	M.bus_direct = "Oreille"
	P.interface.voix.bus_sortie = "Oreille"
	if role == "hote": await hote()
	else: await invite()
	M.regler(Micro.COUPE)
	M.vider()
	P.interface.voix.fermer()
	await Sons.terminer_essai()
	print("BILAN ", role, " erreurs=", rates)
	quit(1 if rates else 0)

func placer() -> void:
	P.set_process(false)
	for j: Joueur in P.joueurs.values(): j.set_physics_process(false)
	base = P.lieux.L.meules.p + Vector3.UP * 40.
	for j: Joueur in P.joueurs.values():
		j.position = base
		j.rotation = Vector3.ZERO

func ordre(a: String, s := 14.) -> void:
	c.finie = false
	c.commander.rpc_id(id, a)
	ok(await att(func(): return c.finie, s), "invité : " + a)

func hote() -> void:
	if not ok(P.creer(), "partie ouverte"): return
	if not ok(await att(func(): return P.salon.size() == 2, 60.), "deux copies reliées"): return
	id = P.salon[1][0]
	var w := AudioStreamWAV.load_from_file(P.arg["phrase"])
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = int(w.get_length() * w.mix_rate)
	M.source_essai = w
	P.lancer()
	placer()
	P.wendigo.visible = false
	await create_timer(1.).timeout
	var a: Joueur = P.joueurs[id]
	await ordre("ecouter:coupe:4")
	M.regler(Micro.OUVERT)
	ok(await att(func(): return M.emet, 6.), "micro ouvert : la voix part")
	for q in [["proche", 4.], ["loin", 27.], ["dehors", 60.]]:
		a.position = base + Vector3.FORWARD * q[1]
		await create_timer(.3).timeout
		ok(M.destinataires().has(id) == (q[1] < 34.), "envoi limité à portée, %d m" % q[1])
		await ordre("ecouter:%s:%d" % [q[0], q[1]])
	P.moi.accroupi = true
	a.position = base + Vector3.FORWARD * 15.
	ok(M.destinataires().is_empty(), "accroupi, on chuchote : rien à 15 m")
	P.moi.accroupi = false
	a.position = base + Vector3.FORWARD * 60.
	M.regler(Micro.TOUCHE)
	await create_timer(.5).timeout
	ok(not M.emet, "mode touche : rien ne part sans appuyer")
	await touche(KEY_X, true)
	ok(await att(func(): return M.emet, 6.), "X appuyé : la voix part")
	await touche(KEY_X, false)
	ok(await att(func(): return not M.emet, 2.), "X relâché : silence")
	await touche(KEY_Z, true)
	ok(await att(func(): return M.radio and M.emet, 4.), "talkie ouvert")
	await ordre("ecouter:talkie:60")
	P.wendigo.visible = true
	P.wendigo.position = P.moi.position + Vector3.RIGHT * 12.
	await ordre("ecouter:talkie-bete:60")
	P.wendigo.visible = false
	var mine: Vector3 = P.lieux.L.galerie.dedans
	var ici := P.moi.position
	P.moi.position = mine
	await create_timer(.3).timeout
	ok(P.lieux.dedans(mine) == "galerie" and not M.radio, "pas de réseau dans la mine")
	P.moi.position = ici
	await touche(KEY_Z, false)
	ok(M.extraits.is_empty() and M._phrase.is_empty(), "sans accord, aucune phrase gardée")
	var v := P.interface.voix
	v.choisir(true)
	M.regler(Micro.OUVERT)
	ok(await att(func(): return M.extraits.size() >= 2, 25.), "avec accord, phrases en mémoire")
	ok(int(v.phrases.get(1, 0)) == M.extraits.size(), "l'hôte ne reçoit que leur nombre")
	M.regler(Micro.COUPE)
	ok(M.extraits.is_empty(), "micro coupé : phrases effacées")
	M.regler(Micro.OUVERT)
	await att(func(): return M.extraits.size() >= 2, 25.)
	M._source.stop() # se taire, sans rien effacer
	await create_timer(1.).timeout
	var avant := M.extraits.size()
	base = P.lieux.L.meules.porte + Vector3.UP # le leurre part du sol
	P.moi.position = base + Vector3.UP * 300.
	a.position = base
	P.ciel.heure = 22.
	P.wendigo.visible = true
	P.wendigo.cible = a
	P.wendigo.position = a.position + Vector3.RIGHT * 18.
	c.commander.rpc_id(id, "ecouter:imitation:18")
	c.finie = false
	await create_timer(.4).timeout
	v.hasard.seed = 5
	v.tenter_leurrer()
	ok(v.nombre == 1 and M.extraits.size() == avant - 1, "la bête prend une phrase, une seule fois")
	ok(await att(func(): return c.finie), "invité : imitation entendue")
	v.choisir(false)
	ok(M.extraits.is_empty() and not v.phrases.has(1), "accord retiré : tout est effacé")
	v.choisir(true)
	P.interface.menu.visible = true
	P.interface.pause()
	await process_frame
	ok(P.interface.menu.get_node_or_null("ChoixMicro") != null and P.interface.menu.find_children("*", "HSlider", true, false).any(func(c): return c.accessibility_name == "Voix"), "réglages du micro dans la pause")
	P.interface.reprendre()
	P.rpc_tous("_fin", [false, ""])
	ok(await att(func(): return not P.en_jeu), "fin de partie")
	ok(M.extraits.is_empty() and M._haut.is_empty() and not v.accord, "fin de partie : aucune voix, aucun accord")
	c.commander.rpc_id(id, "fini")
	await create_timer(1.).timeout
	P.quitter()

func invite() -> void:
	P.chercher()
	if not ok(await att(func(): return P.trouvees.has("127.0.0.1"), 60.), "partie trouvée"): return
	P.rejoindre("127.0.0.1")
	if not ok(await att(func(): return P.en_jeu, 40.), "la partie commence"): return
	placer()
	while await att(func(): return c.action != "", 60.):
		var q := c.action.split(":")
		c.action = ""
		if q[0] == "fini":
			ok(M._haut.is_empty() and M.extraits.is_empty(), "invité : aucune voix gardée")
			return
		var hote_: Joueur = P.joueurs[1]
		hote_.position = base
		P.moi.position = base + Vector3.FORWARD * float(q[2])
		if q[1] == "imitation":
			base = P.lieux.L.meules.porte + Vector3.UP
			hote_.position = base + Vector3.UP * 300.
			P.moi.position = base
		P.wendigo.visible = q[1] == "talkie-bete"
		if P.wendigo.visible: P.wendigo.position = base + Vector3.RIGHT * 12.
		await create_timer(.5).timeout
		prise.clear_buffer()
		await create_timer(4.6).timeout
		var f := prise.get_buffer(prise.get_frames_available())
		var s := 0.
		var b := PackedByteArray()
		b.resize(f.size() * 2)
		for i in f.size():
			s += f[i].length_squared()
			b.encode_s16(i * 2, int(clampf((f[i].x + f[i].y) * .5, -1., 1.) * 32000.))
		var db := linear_to_db(maxf(1e-7, sqrt(s / maxf(1., 2. * f.size()))))
		print("Entendu %-12s %.1f dB" % [q[1], db])
		var muet: bool = q[1] in ["coupe", "dehors"]
		ok(db < -90. if muet else db > -62., "%s : %s" % [q[1], "rien" if muet else "on entend"])
		if not muet:
			var w := AudioStreamWAV.new()
			w.format = AudioStreamWAV.FORMAT_16_BITS
			w.mix_rate = int(AudioServer.get_mix_rate())
			w.data = b
			w.save_to_wav("%s/entendu-%s.wav" % [sortie, q[1]])
		c.accuse.rpc_id(1)
	ok(false, "ordre de l'hôte non reçu")
