class_name Sons
extends Node
## Un enregistrement ponctuel à un endroit. Aucun bruit de fond continu.
static var moi: Sons
var cache := {}
var en_fermeture := false
var piece := false # celui qui écoute est dans une maison
func _init() -> void: moi = self
## Un nom sans fichier désigne une famille : pas_bois_1, pas_bois_2… On ne rejoue pas deux fois le même.
var familles := {}
var derniers := {}
static func _fichier(n: String) -> String:
	for e in ["ogg", "mp3"]: if ResourceLoader.exists("res://sons/%s.%s" % [n, e]): return "res://sons/%s.%s" % [n, e]
	return ""
func variante(n: String) -> String:
	if not familles.has(n):
		var k := 0
		if _fichier(n) == "":
			while _fichier("%s_%d" % [n, k + 1]) != "": k += 1
		familles[n] = k
	var total: int = familles[n]
	if total == 0: return n
	var i := randi_range(1, total)
	if total > 1 and i == int(derniers.get(n, 0)): i = i % total + 1
	derniers[n] = i
	return "%s_%d" % [n, i]
static func existe(n: String) -> bool: return moi != null and _fichier(moi.variante(n)) != ""
func flux(n: String) -> AudioStream:
	n = variante(n)
	if not cache.has(n): cache[n] = load(_fichier(n))
	return cache[n]
func _ready() -> void: # un plafond : plusieurs sons forts ne grésillent plus
	var l := AudioEffectHardLimiter.new()
	l.ceiling_db = -.8
	AudioServer.add_bus_effect(0, l)
	# Le lieu s'entend : l'air sourd de la forêt enneigée, une pièce en bois, la roche.
	for b in [["Dehors", .30, .85, .07, 45., .10], ["Loin", .82, .90, .34, 90., .22], ["Piece", .26, .60, .15, 14., .12], ["Grotte", .92, .28, .40, 70., .10]]:
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, b[0])
		AudioServer.set_bus_send(i, "Master")
		var r := AudioEffectReverb.new()
		r.room_size = b[1]
		r.damping = b[2]
		r.wet = b[3]
		r.dry = 1.
		r.predelay_msec = b[4]
		r.hipass = b[5]
		r.spread = .9
		AudioServer.add_bus_effect(i, r)
var recents := {}
func _doublon(n: String, ou) -> bool: # deux fois le même bruit au même instant : une bouillie
	var t := Time.get_ticks_msec()
	var c := n + (str((ou as Vector3).snapped(Vector3.ONE * 2.)) if ou is Vector3 else "")
	if t - int(recents.get(c, -999)) < 45: return true
	recents[c] = t
	if recents.size() > 200: recents.clear()
	return false
## Le son précis s'il existe, sinon celui qui s'en approche.
static func ou(n: String, sinon_: String) -> String: return n if existe(n) else sinon_
static func jouer(n: String, ou = null, db := 0., ton := 1., portee := 40.) -> void:
	if not moi or not moi.is_inside_tree() or moi.en_fermeture or not existe(n): return
	if moi._doublon(n, ou): return
	var vue := moi.get_viewport().get_camera_3d()
	var oreille := vue.global_position if vue else Vector3.ZERO
	var dans := "Grotte" if Grottes.dans(oreille) else "Piece" if moi.piece else "Dehors"
	var p: Node
	if ou is Vector3:
		var q := AudioStreamPlayer3D.new()
		var d := oreille.distance_to(ou)
		q.max_distance = portee * 1.15
		q.unit_size = portee * .15
		q.panning_strength = 1.25
		q.attenuation_filter_db = -30.
		q.attenuation_filter_cutoff_hz = clampf(17000. * exp(-d / 46.), 1500., 17000.)
		q.bus = "Loin" if dans == "Dehors" and d > 17. else dans
		if vue and d > 1.5 and d < 90.: # derrière un mur ou un rocher : sourd et plus faible
			var c := moi.get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(oreille, (ou as Vector3) + (oreille - (ou as Vector3)).normalized() * .6, 1))
			if not c.is_empty() and (c.position as Vector3).distance_to(ou) > 1.:
				q.attenuation_filter_cutoff_hz = minf(q.attenuation_filter_cutoff_hz, 1500.)
				db -= 4.5
		p = q
	else:
		p = AudioStreamPlayer.new()
		p.bus = dans
	p.stream = moi.flux(n)
	p.volume_db = db
	p.pitch_scale = ton * randf_range(.965, 1.035)
	moi.add_child(p)
	if ou is Vector3: p.global_position = ou
	p.add_to_group("sources_audio")
	p.play()
	p.finished.connect(p.queue_free)
## La simulation accélérée peut se terminer au milieu de plusieurs sons.
## Laisser le serveur audio consommer les demandes d’arrêt avant de détruire la scène.
static func terminer_essai() -> void:
	if not moi or not moi.is_inside_tree(): return
	moi.en_fermeture = true
	var scene := moi.get_tree()
	for voix in scene.get_nodes_in_group("sources_audio"):
		voix.stop()
		voix.stream = null
	moi.cache.clear()
	var limite := Time.get_ticks_msec()+220
	for i in 200:
		await scene.process_frame
		if i>=3 and Time.get_ticks_msec()>=limite: break
