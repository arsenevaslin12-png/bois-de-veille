extends Node
## Les leurres : sons livrés avec le jeu, sifflements, ou une phrase d'un joueur qui l'a accepté.
## Le micro lui-même est dans micro.gd. L'hôte ne connaît que le nombre de phrases disponibles.
const REPLIS := ["voix_hache", "porte_ouvre", "branche"]
const TONS := [.90, .98, 1.06, 1.14]
const PORTEE := 38.
var partie: Partie
var accord := false
var actif := false
var accords := {}
var appels := {}
var derniers := {}
var sources := {}
var phrases := {}
var nombre := 0
var attente := 0.
var dernier_bruit := ""
var hasard := RandomNumberGenerator.new()
var bus_sortie: StringName = &"Master"
var bus_mur: StringName = &"DerriereCloison"

func installer(p: Partie) -> void:
	partie = p
	multiplayer.peer_disconnected.connect(oublier)
	multiplayer.server_disconnected.connect(fermer)
	process_mode = Node.PROCESS_MODE_PAUSABLE

func debut() -> void:
	if actif: fermer()
	actif = true
	nombre = 0
	dernier_bruit = ""
	attente = hasard.randf_range(45., 100.)
	if partie.en_ligne() and partie.joueurs.size() > 1: choisir(accord)

## Se change à tout moment. Un refus efface aussitôt les phrases gardées.
func choisir(accepte: bool) -> void:
	accord = accepte
	if not accord: partie.interface.micro.vider_extraits()
	if not actif: return
	if partie.hote(): _noter(partie.moi.id, accord)
	else: _choix.rpc_id(1, accord)

func _noter(id: int, accepte: bool) -> void:
	accords[id] = accepte
	if not accepte:
		appels.erase(id)
		phrases.erase(id)

@rpc("any_peer", "reliable")
func _choix(accepte: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if partie.hote() and actif and partie.joueurs.has(id): _noter(id, accepte)

func oublier(id: int) -> void:
	appels.erase(id)
	accords.erase(id)
	phrases.erase(id)
	derniers.erase(id)
	if sources.has(id):
		var l: AudioStreamPlayer3D = sources[id]
		l.stop()
		l.stream = null
		l.queue_free()
		sources.erase(id)

func fermer() -> void:
	actif = false
	accord = false
	for id in sources.keys(): oublier(id)
	derniers.clear()
	appels.clear()
	accords.clear()
	phrases.clear()
	var i := AudioServer.get_bus_index(bus_mur)
	if i > 0: AudioServer.remove_bus(i)

func _exit_tree() -> void:
	fermer()

func siffler() -> void:
	if not actif or not partie.moi or not partie.moi.vivant() or partie.interface.page != "jeu": return
	if partie.hote(): _signal(1)
	else: _demander.rpc_id(1)

@rpc("any_peer", "reliable")
func _demander() -> void:
	if partie.hote(): _signal(multiplayer.get_remote_sender_id())

func _signal(id: int) -> void:
	var j: Joueur = partie.joueurs.get(id)
	if not actif or not j or not j.vivant(): return
	var t := Time.get_ticks_msec()
	if t - int(derniers.get(id, -3000)) < 2400: return
	derniers[id] = t
	if accords.get(id, false): appels[id] = t
	var point := j.tete.global_position
	partie.bruit(point, PORTEE)
	if partie.en_ligne(): _appel.rpc(id, point)
	else: _appel(id, point)

@rpc("authority", "call_local", "reliable")
func _appel(id: int, point: Vector3) -> void:
	if not actif or not partie.joueurs.has(id): return
	_jouer(id, point, "voix_sifflet", TONS[partie.joueurs[id].variante], false)

func _physics_process(dt: float) -> void:
	if not actif or not partie.en_jeu or partie.fini: return
	if partie.hote() and nombre < 3:
		attente -= dt
		var b := partie.wendigo
		if attente <= 0. and partie.ciel.nuit() > .68 and b and b.visible and b.etat in ["rode", "guette", "tourne"]:
			tenter_leurrer()

func tenter_leurrer() -> void:
	if not actif or not partie.hote() or nombre >= 3: return
	attente = 5.
	var cible: Joueur = partie.wendigo.cible
	if not is_instance_valid(cible) or not cible.vivant(): cible = partie.moi
	if not cible or not cible.vivant(): return
	var face := cible.position - partie.wendigo.position
	face.y = 0.
	if face.length_squared() < .01: return
	# Pendant que la bête guette, le son part de l'autre côté du joueur.
	var point := cible.position + face.normalized().rotated(Vector3.UP, hasard.randf_range(-1., 1.)) * hasard.randf_range(15., 23.)
	if absf(point.x) > 202. or absf(point.z) > 202.: return
	point.y = partie.monde.sol(point.x, point.z) + 1.45
	if point.distance_to(cible.position) > 33.: return
	var choix := []
	for id in appels:
		if accords.get(id, false) and partie.joueurs.has(id) and Time.get_ticks_msec() - int(appels[id]) > 2200:
			choix.append(id)
	var id: int = choix[hasard.randi() % choix.size()] if not choix.is_empty() else 0
	var bruits := REPLIS.duplicate()
	bruits.erase(dernier_bruit)
	var bruit: String = bruits[hasard.randi() % bruits.size()]
	# Une vraie phrase passe avant tout, de préférence celle d'un autre que la victime.
	var bavards := phrases.keys().filter(func(q): return int(phrases[q]) > 0 and accords.get(q, false) and partie.joueurs.has(q))
	var autres := bavards.filter(func(q): return q != cible.id)
	if not bavards.is_empty():
		id = (autres if not autres.is_empty() else bavards).pick_random()
		# Dans le talkie, la voix n'a pas de direction : c'est là qu'elle trompe le mieux.
		bruit = "phrase_radio" if not autres.is_empty() and hasard.randf() < .35 else "phrase"
	dernier_bruit = bruit
	attente = hasard.randf_range(138., 238.)
	if partie.en_ligne(): _leurre.rpc(id, point, bruit)
	else: _leurre(id, point, bruit)
	if id: appels.erase(id)

## La bête choisit l'endroit elle-même. Faux s'il n'y a aucune phrase à reprendre.
func appeler_de(point: Vector3) -> bool:
	var l := phrases.keys().filter(func(q): return int(phrases[q]) > 0 and accords.get(q, false) and partie.joueurs.has(q))
	if not actif or nombre >= 3 or l.is_empty(): return false
	if partie.en_ligne(): _leurre.rpc(l.pick_random(), point, "phrase")
	else: _leurre(l.pick_random(), point, "phrase")
	return true

@rpc("authority", "call_local", "reliable")
func _leurre(id: int, point: Vector3, bruit: String) -> void:
	if not actif or nombre >= 3 or bruit not in REPLIS + ["phrase", "phrase_radio"]: return
	if id != 0 and (not partie.joueurs.has(id) or (id == partie.moi.id and not accord)): return
	nombre += 1
	if bruit.begins_with("phrase"):
		partie.interface.micro.leurre(id, point, bruit == "phrase_radio")
		return
	var ton := .956 * float(TONS[partie.joueurs[id].variante]) if id else .956
	_jouer(id, point, bruit, ton, true)

func _cloison() -> StringName:
	if AudioServer.get_bus_index(bus_mur) < 0:
		var i := AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(i, bus_mur)
		AudioServer.set_bus_send(i, bus_sortie)
		var filtre := AudioEffectLowPassFilter.new()
		filtre.cutoff_hz = 1300.
		filtre.resonance = .5
		AudioServer.add_bus_effect(i, filtre)
	return bus_mur

func _jouer(id: int, point: Vector3, bruit: String, ton: float, leurre: bool) -> void:
	var a := partie.moi.tete.global_position
	var distance := a.distance_to(point)
	var rayon := 68. if leurre else PORTEE
	if distance >= rayon: return
	var ferme := distance > .25 and not partie.vue(a, point)
	if sources.has(id):
		var ancien: AudioStreamPlayer3D = sources[id]
		ancien.stop()
		ancien.queue_free()
	var l := AudioStreamPlayer3D.new()
	l.stream = Sons.moi.flux(bruit)
	l.bus = _cloison() if ferme else bus_sortie
	l.pitch_scale = ton
	l.unit_size = 12. if leurre else 4.
	l.max_distance = rayon
	l.volume_db = (3. if bruit == "voix_hache" else -2.) - (9. if ferme else 0.)
	add_child(l)
	l.global_position = point
	sources[id] = l
	l.finished.connect(func():
		if sources.get(id) == l: sources.erase(id)
		l.queue_free())
	l.add_to_group("sources_audio")
	l.play()
