class_name Micro
extends Node
## Les voix des joueurs : proximité, talkie, et ce que la bête en retient.
## Rien ne quitte le réseau local, rien n'est écrit sur le disque. Le micro reste
## fermé tant que le joueur ne l'a pas choisi. Les extraits imitables ne vivent que
## dans la mémoire de celui qui a parlé, et seulement s'il l'a accepté.
const HZ := 16000
const TRAME := 480            # 30 ms, tient dans un seul paquet
const PORTEE := 34.
const CHUCHOTE := 9.          # accroupi
const GARDES := 6
enum { COUPE, TOUCHE, OUVERT }
var I: Interface
var P: Partie
var mode := COUPE
var volume := 1.
var emet := false             # quelque chose part en ce moment
var radio := false            # par le talkie
var occupe_par := 0           # qui tient la fréquence
var niveau := 0.
var extraits: Array[PackedByteArray] = []
var attendu := {}             # leurre annoncé par l'hôte
var source_essai: AudioStream # remplace le micro dans les essais
var bus_direct: StringName = &"Master"

var _source: AudioStreamPlayer
var _prise: AudioEffectCapture
var _file := PackedFloat32Array()
var _acc := 0.; var _phase := 0.; var _hp := 0.; var _av := 0.
var _fond := .004; var _gain := 1.; var _traine := 0.
var _phrase := PackedByteArray(); var _tours := 0; var _muets := 0
var _haut := {}               # id -> lecteurs
var _occupe_t := -9999
var _parle_t := 0.
var _murs := 0.
var _main: Node3D; var _leve := 0.
var _autres := {}             # id -> talkie porté à la bouche

func installer(i: Interface) -> void:
	I = i
	P = i.partie
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_disconnected.connect(oublier)
	multiplayer.server_disconnected.connect(vider)

# ---------- Réglages
func texte_mode() -> String:
	return "Micro   " + ["coupé", "touche X", "ouvert"][mode]

func regler(m: int) -> void:
	mode = m
	if mode == COUPE:
		_fermer()
		vider_extraits()
	else: _ouvrir()

func reglages(retour: Callable) -> void:
	var b := I.bouton(texte_mode(), func():
		regler((mode + 1) % 3)
		retour.call(), 23)
	b.name = "ChoixMicro"
	if mode == COUPE: return
	# La barre bouge quand on parle : on sait tout de suite si le micro marche.
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	var fond := ColorRect.new()
	fond.color = Color(1, 1, 1, .18)
	fond.custom_minimum_size = Vector2(220, 4)
	fond.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var barre := ColorRect.new()
	barre.color = Color(1, 1, 1, .9)
	barre.size = Vector2(0, 4)
	fond.add_child(barre)
	m.add_child(fond)
	I.menu.add_child(m)
	var maj := func(): barre.size.x = 220. * clampf(niveau * 6., 0., 1.)
	get_tree().process_frame.connect(maj)
	fond.tree_exiting.connect(func(): get_tree().process_frame.disconnect(maj))

func _ouvrir() -> void:
	if _source: return
	var n := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(n, "Entree")
	AudioServer.set_bus_mute(n, true) # on ne s'entend pas soi-même
	_prise = AudioEffectCapture.new()
	_prise.buffer_length = .5
	AudioServer.add_bus_effect(n, _prise)
	_source = AudioStreamPlayer.new()
	_source.stream = source_essai if source_essai else AudioStreamMicrophone.new()
	_source.bus = &"Entree"
	add_child(_source)
	_source.play()

func _fermer() -> void:
	if _source:
		_source.stop()
		_source.stream = null
		_source.queue_free()
	_source = null
	_prise = null
	var n := AudioServer.get_bus_index(&"Entree")
	if n > 0: AudioServer.remove_bus(n)
	_file.clear()
	emet = false
	radio = false
	niveau = 0.

func vider_extraits() -> void:
	extraits.clear()
	_phrase.clear()
	_tours = 0
	_muets = 0
	annoncer()

func oublier(id: int) -> void:
	if _haut.has(id):
		for q in _haut[id].values():
			q.l.stop()
			q.l.queue_free()
		_haut.erase(id)
	if _autres.has(id):
		if is_instance_valid(_autres[id]): _autres[id].queue_free()
		_autres.erase(id)
	if attendu.get("id", 0) == id: attendu = {}
	if occupe_par == id: occupe_par = 0

## Fin de partie : plus aucune voix nulle part.
func vider() -> void:
	for id in _haut.keys() + _autres.keys(): oublier(id)
	extraits.clear()
	_phrase.clear()
	_tours = 0
	_muets = 0
	attendu = {}
	occupe_par = 0
	if is_instance_valid(_main): _main.visible = false # part avec le joueur

func _exit_tree() -> void:
	vider()
	_fermer()

# ---------- Prise de son
func actif() -> bool: return P.en_jeu and P.moi != null and I.page in ["jeu", "pause", "vote"]
func capte(j: Joueur) -> bool: return P.lieux.dedans(j.global_position) != "galerie" # la roche coupe les ondes
func tient(t: Key) -> bool: return Input.is_physical_key_pressed(t)

func _process(dt: float) -> void:
	if Time.get_ticks_msec() - _occupe_t > 260: occupe_par = 0
	_placer(dt)
	_lever(dt)
	if not _source: return
	if actif():
		var veut := tient(KEY_Z) and I.page == "jeu" and P.moi.vivant() and P.moi.armes.tend < .1
		var avant := radio
		radio = veut and capte(P.moi) and (occupe_par == 0 or avant)
		if radio and not avant: _souffle_local()
	else: radio = false
	_lire()
	while _file.size() >= TRAME:
		var t := _file.slice(0, TRAME)
		_file = _file.slice(TRAME)
		_trame(t)
	if emet and P.en_ligne() or emet and P.en_jeu:
		_parle_t -= dt
		if _parle_t <= 0.:
			_parle_t = .5
			if P.hote(): _bruit(P.moi.id, radio)
			else: _parle.rpc_id(1, radio)

## Moyenne exacte vers 16 kHz, sans repliement gênant pour la parole.
func _lire() -> void:
	var dispo := _prise.get_frames_available()
	if dispo == 0: return
	var pas := float(HZ) / AudioServer.get_mix_rate()
	for e in _prise.get_buffer(dispo):
		var x := (e.x + e.y) * .5
		if _phase + pas < 1.:
			_acc += x * pas
			_phase += pas
			continue
		var reste := 1. - _phase
		var y := _acc + x * reste
		_phase = pas - reste
		_acc = x * _phase
		_hp = .97 * (_hp + y - _av) # coupe le grondement du micro
		_av = y
		_file.append(_hp)

func _trame(t: PackedFloat32Array) -> void:
	var s := 0.
	for x in t: s += x * x
	var r := sqrt(s / TRAME)
	niveau = maxf(r * _gain, niveau * .82)
	_fond = lerpf(_fond, r, .2 if r < _fond else .004)
	var parole := r > maxf(.005, _fond * 2.6)
	if parole: _gain = lerpf(_gain, clampf(.11 / maxf(r, .001), .5, 9.), .04)
	_traine = .3 if parole else _traine - float(TRAME) / HZ
	var ouvre := radio or (tient(KEY_X) if mode == TOUCHE else _traine > 0.)
	emet = actif() and ouvre and (P.moi.vivant() or P.moi.mort or P.moi.terre > 0.)
	if not emet:
		_clore()
		return
	var b := PackedByteArray()
	b.resize(TRAME * 2)
	for i in TRAME: b.encode_s16(i * 2, int(clampf(t[i] * _gain, -1., 1.) * 32000.))
	_retenir(b, parole)
	if P.en_ligne():
		for id in destinataires(): _voix.rpc_id(id, radio, b)

func portee() -> float: return CHUCHOTE if P.moi.accroupi else PORTEE

## On n'envoie qu'à ceux qui peuvent entendre. Les morts parlent entre eux et écoutent.
func destinataires() -> Array:
	var l := []
	for j: Joueur in P.joueurs.values():
		if j == P.moi: continue
		if I.page == "vote": l.append(j.id)
		elif P.moi.mort:
			if j.mort: l.append(j.id)
		elif radio and capte(j): l.append(j.id)
		elif j.mort or j.tete.global_position.distance_to(P.moi.tete.global_position) < portee(): l.append(j.id)
	return l

# ---------- Ce que la bête peut reprendre, gardé ici et nulle part ailleurs
func _retenir(b: PackedByteArray, parole: bool) -> void:
	if not I.voix.accord or P.moi.mort or I.page != "jeu": return
	if _phrase.is_empty() and not parole: return
	_phrase.append_array(b)
	_tours += 1
	_muets = 0 if parole else _muets + 1
	if _muets >= 11 or _tours >= 95: _clore()

func _clore() -> void:
	var utile := _tours - _muets
	if utile >= 18 and I.voix.accord:
		extraits.append(_phrase.slice(0, (utile + 2) * TRAME * 2))
		if extraits.size() > GARDES: extraits.pop_front()
		annoncer()
	_phrase = PackedByteArray()
	_tours = 0
	_muets = 0

## L'hôte apprend seulement combien de phrases existent, jamais leur contenu.
func annoncer() -> void:
	if not P.en_jeu or not P.moi: return
	if P.hote(): I.voix.phrases[P.moi.id] = extraits.size()
	else: _nombre.rpc_id(1, extraits.size())

@rpc("any_peer", "reliable")
func _nombre(n: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if P.hote() and P.joueurs.has(id): I.voix.phrases[id] = clampi(n, 0, GARDES)

## Annoncé à tous par l'hôte. Celui qui a parlé fournit alors la phrase, une seule fois.
func leurre(id: int, point: Vector3, par_radio: bool) -> void:
	attendu = {id = id, point = point, radio = par_radio, t = Time.get_ticks_msec()}
	if id != P.moi.id or not I.voix.accord or extraits.is_empty(): return
	var b: PackedByteArray = extraits.pop_at(randi() % extraits.size())
	annoncer()
	if P.en_ligne(): _extrait.rpc(b)
	_rejouer(b)

@rpc("any_peer", "reliable", "call_remote", 3)
func _extrait(b: PackedByteArray) -> void:
	if multiplayer.get_remote_sender_id() != attendu.get("id", 0): return
	_rejouer(b)

func _rejouer(b: PackedByteArray) -> void:
	if attendu.is_empty() or not actif() or b.size() % 2 or b.size() > 98 * TRAME * 2: return
	var a := attendu
	attendu = {}
	if Time.get_ticks_msec() - int(a.t) > 5000: return
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = HZ
	s.data = b
	var l: Node
	if a.radio and capte(P.moi):
		l = AudioStreamPlayer.new()
		l.bus = _bus_radio()
	else:
		l = AudioStreamPlayer3D.new()
		l.max_distance = 70.
		l.unit_size = 9.
		l.attenuation_filter_cutoff_hz = 3600.
		l.bus = I.voix._cloison() if not P.vue(P.moi.tete.global_position, a.point) else bus_direct
	l.name = "Leurre"
	l.stream = s
	l.pitch_scale = .955 # à peine trop grave
	l.volume_db = linear_to_db(maxf(volume, .001))
	add_child(l)
	if l is AudioStreamPlayer3D: l.global_position = a.point
	l.add_to_group("sources_audio")
	l.finished.connect(l.queue_free)
	l.play()

# ---------- Réception
@rpc("any_peer", "unreliable_ordered", "call_remote", 2)
func _voix(par_radio: bool, b: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not actif() or not P.joueurs.has(id) or b.size() != TRAME * 2: return
	if P.joueurs[id].mort and not P.moi.mort and I.page != "vote": return
	if par_radio:
		if not capte(P.moi): par_radio = false
		else:
			occupe_par = id
			_occupe_t = Time.get_ticks_msec()
	var q := _lecteur(id, "radio" if par_radio else "vote" if I.page == "vote" else "voix")
	var g: AudioStreamGeneratorPlayback = q.l.get_stream_playback()
	if not g: return
	var t := Time.get_ticks_msec()
	var brouille := brouillage(id) if par_radio else 0.
	if t - int(q.t) > 150: # reprise : 70 ms d'avance contre les à-coups du Wi-Fi
		var v := PackedVector2Array()
		v.resize(mini(1120, g.get_frames_available()))
		if par_radio: for i in v.size(): v[i] = Vector2.ONE * randf_range(-.05, .05)
		g.push_buffer(v)
	q.t = t
	if par_radio and randf() < brouille * .4: return
	if g.get_frames_available() < TRAME: return
	var f := PackedVector2Array()
	f.resize(TRAME)
	for i in TRAME:
		var x := b.decode_s16(i * 2) / 32768.
		if par_radio: x = x * (1. - brouille * .45) + randf_range(-1., 1.) * (.008 + brouille * .11)
		f[i] = Vector2(x, x)
	g.push_buffer(f)

## Loin, ou la bête tout près : ça grésille. C'est un avertissement.
func brouillage(id: int) -> float:
	var j: Joueur = P.joueurs[id]
	var k := clampf((j.global_position.distance_to(P.moi.global_position) - 190.) / 160., 0., .6)
	var w := P.wendigo
	if w and w.visible:
		var d := minf(w.global_position.distance_to(P.moi.global_position), w.global_position.distance_to(j.global_position))
		k = maxf(k, clampf((38. - d) / 30., 0., .9))
	return k

func _lecteur(id: int, genre: String) -> Dictionary:
	if not _haut.has(id): _haut[id] = {}
	if _haut[id].has(genre): return _haut[id][genre]
	var l: Node
	if genre == "voix":
		l = AudioStreamPlayer3D.new()
		l.max_distance = PORTEE
		l.unit_size = 4.5
		l.attenuation_filter_cutoff_hz = 7000.
		l.bus = bus_direct
	else:
		l = AudioStreamPlayer.new()
		l.bus = _bus_radio() if genre == "radio" else bus_direct
	var s := AudioStreamGenerator.new()
	s.mix_rate = HZ
	s.buffer_length = .32
	l.stream = s
	add_child(l)
	if l is AudioStreamPlayer3D: l.global_position = P.joueurs[id].tete.global_position
	l.volume_db = linear_to_db(maxf(volume, .001))
	l.play()
	_haut[id][genre] = {l = l, t = 0}
	return _haut[id][genre]

func _placer(dt: float) -> void:
	_murs -= dt
	for id in _haut:
		for genre in _haut[id]:
			var l = _haut[id][genre].l
			l.volume_db = linear_to_db(maxf(volume, .001))
			if genre != "voix" or not P.joueurs.has(id) or not P.moi: continue
			var o: Vector3 = P.joueurs[id].tete.global_position
			l.global_position = o
			if _murs <= 0.:
				var ferme: bool = o.distance_to(P.moi.tete.global_position) > .3 and not P.vue(P.moi.tete.global_position, o)
				var b: StringName = I.voix._cloison() if ferme else bus_direct
				if l.bus != b: l.bus = b
	if _murs <= 0.: _murs = .2

func _bus_radio() -> StringName:
	if AudioServer.get_bus_index(&"Talkie") < 0:
		var n := AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(n, "Talkie")
		AudioServer.set_bus_send(n, bus_direct)
		var bas := AudioEffectHighPassFilter.new()
		bas.cutoff_hz = 420.
		var haut := AudioEffectLowPassFilter.new()
		haut.cutoff_hz = 2900.
		var sature := AudioEffectDistortion.new()
		sature.mode = AudioEffectDistortion.MODE_OVERDRIVE
		sature.drive = .22
		sature.post_gain = -2.
		for e in [bas, sature, haut]: AudioServer.add_bus_effect(n, e)
	return &"Talkie"

func _souffle_local() -> void:
	Sons.jouer("declic", null, -12, 1.5); Sons.jouer("talkie", null, -20)

# ---------- La forêt entend aussi
@rpc("any_peer", "reliable")
func _parle(par_radio: bool) -> void:
	if P.hote(): _bruit(multiplayer.get_remote_sender_id(), par_radio)

func _bruit(id: int, par_radio: bool) -> void:
	var j: Joueur = P.joueurs.get(id)
	if not j or j.mort: return
	P.bruit(j.global_position, 6. if j.accroupi else 18.)
	if not par_radio: return
	for a: Joueur in P.joueurs.values(): # le talkie des autres parle tout haut
		if a != j and a.vivant() and capte(a): P.bruit(a.global_position, 9.)

# ---------- Le talkie en main
func _lever(dt: float) -> void:
	var but := 1. if radio else .75 if occupe_par and P.moi and P.moi.vivant() and P.moi.armes.cour == "lampe" else 0.
	_leve = move_toward(_leve, but, dt * 5.)
	if not P.moi or not P.en_jeu: return
	if _leve <= 0.:
		if is_instance_valid(_main): _main.visible = false
		return
	if not is_instance_valid(_main):
		_main = Node3D.new()
		var t := Outils.modele("talkie")
		t.name = "Talkie"
		_main.add_child(t)
		var g := P.moi.armes.main(true)
		_main.add_child(g)
		g.tenir("talkie", Vector3(0, .052, -.002), Vector3.UP, Vector3(1, .1, 0), Vector3(-.35, -.80, .45))
		for m in Outils.mailles(_main): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		P.moi.cam.add_child(_main)
	_main.visible = I.page == "jeu"
	var k := smoothstep(0., 1., _leve)
	_main.position = Vector3(-.21, -.52, -.40).lerp(Vector3(-.145, -.185, -.36), k)
	_main.rotation = Vector3(-.5, .3, .2).lerp(Vector3(-.12, .42, -.10), k)

## Appelé par le corps des autres joueurs avant d'écrire sa pose.
func geste(j: Joueur) -> void:
	var t: Node3D = _autres.get(j.id)
	var parle := occupe_par == j.id and j.vivant() and not j.rondins
	if not parle:
		if t: t.visible = false
		return
	if not is_instance_valid(t):
		t = Outils.modele("talkie")
		j.add_child(t)
		_autres[j.id] = t
	t.visible = true
	var o := Vector3(.10, 1.50 if not j.accroupi else 1.09, .27)
	j.corps.poings.l = .8
	j.corps.saisir("l", o, Vector3.UP, Vector3(-.4, .5, -.6))
	t.position = Vector3(-o.x, o.y - .05, -o.z)
	t.rotation = Vector3(-.25, .2, .12)

# ---------- Témoin
func dessiner(h: Hud) -> void:
	if mode == COUPE and not occupe_par: return
	var o := Vector2(h.size.x - 60., 60.)
	if mode != COUPE:
		var c := Color(.96, .28, .20) if emet else Color(1, 1, 1, .38)
		h.draw_circle(o + Vector2(0, -7), 6., c)
		h.draw_rect(Rect2(o + Vector2(-6, -7), Vector2(12, 9)), c)
		h.draw_circle(o + Vector2(0, 2), 6., c)
		h.draw_arc(o + Vector2(0, 1), 10., 0., PI, 16, c, 2.2, true)
		h.draw_line(o + Vector2(0, 11), o + Vector2(0, 16), c, 2.2, true)
	var qui: String = "Talkie" if radio else P.joueurs[occupe_par].nom if occupe_par and P.joueurs.has(occupe_par) else ""
	if qui != "": h.ecrire(o + Vector2(-240, 6), qui, 21, Color(1, 1, 1, .9), HORIZONTAL_ALIGNMENT_RIGHT, 215)
