extends Node
## Ce que la vallée fait entendre, par moments et à un endroit précis. Jamais de fond continu.
## Chaque son vient d'un vrai enregistrement (CREDITS). Tout se tait quand la bête approche.
var P: Partie
var r := RandomNumberGenerator.new()
var attente := {goutte = 4., jour = 12., nuit = 14., vent = 40., loin = 200., lac = 25., poele = 1., bete = 6., maison = 20.}
var joues := {}
var _echo := -1
var _eau: AudioStreamPlayer3D
var _eau_t := 0.

## Le torrent s'entend quand on en est tout près, au point le plus proche, et nulle part ailleurs.
func _torrent(o: Vector3, dt: float) -> void:
	if not is_instance_valid(_eau):
		_eau = AudioStreamPlayer3D.new()
		_eau.stream = Sons.moi.flux("ruisseau")
		if _eau.stream is AudioStreamMP3: _eau.stream.loop = true
		_eau.unit_size = 2.6
		_eau.max_distance = 19.
		_eau.volume_db = -60.
		_eau.add_to_group("sources_audio")
		add_child(_eau)
	_eau_t -= dt
	if _eau_t < 0.:
		_eau_t = .25
		var m := 1e9
		var q := Vector3.ZERO
		for a in P.monde.c.ruisseau:
			var d := Vector2(a[0] - o.x, a[1] - o.z).length_squared()
			if d < m: m = d; q = Vector3(a[0], a[2], a[1])
		_eau.set_meta("d", sqrt(m))
		_eau.global_position = q
		if m < 400. and not _eau.playing: _eau.play(r.randf() * 3.)
		elif m > 520. and _eau.playing: _eau.stop()
	var vise := -13. if float(_eau.get_meta("d", 99.)) < 19. and o.x < 500. and not P.silence else -60.
	_eau.volume_db = move_toward(_eau.volume_db, vise, dt * 34.)

func _process(dt: float) -> void:
	if not P.en_jeu or not P.moi or P.fini: 
		_piece("")
		return
	var o := P.moi.tete.global_position
	var ou := P.lieux.dedans(P.moi.global_position)
	_piece(ou)
	_torrent(o, dt)
	for k in attente: attente[k] -= dt
	var nu := P.ciel.nuit()
	var b := P.wendigo
	var proche: float = b.global_position.distance_to(o) if b and b.visible else INF
	if attente.bete <= 0. and proche < 42.:
		attente.bete = r.randf_range(6., 15.)
		# De loin elle gronde. De près on l'entend respirer, et ses os.
		var quoi: String = ["bete_grogne", "bete_souffle", "os"][r.randi() % 3] if proche < 16. else "bete_grogne"
		_dire(quoi, b.global_position + Vector3.UP * 1.5, {bete_grogne = -4., bete_souffle = 1., os = -3.}[quoi], {bete_grogne = .82, bete_souffle = .70, os = .85}[quoi], 60.)
	if P.silence or proche < 60.: return
	if attente.jour <= 0. and nu < .4 and ou != "galerie":
		attente.jour = r.randf_range(16., 44.)
		var q: Array = [["corbeau", 55., 14., 130.], ["ecureuil", 16., 5., 45.], ["mesange", 14., 6., 45.], ["pic", 40., 9., 110.], ["mesange", 20., 8., 50.], ["corbeau", 80., 22., 160.], ["lagopede", 45., 1., 90.], ["aigle", 90., 45., 200.]][r.randi() % 8]
		_dire(q[0], _autour(o, q[1], q[2]), -7., 1., q[3])
	if attente.nuit <= 0. and nu > .6 and ou != "galerie":
		attente.nuit = r.randf_range(28., 70.)
		var q: Array = [["grince", 18., 3., .55, 45.], ["renard_cri", 85., 1., 1., 170.], ["choc_mou", 9., 2., .7, 26.], ["grince", 26., 4., .45, 50.], ["loups_loin", 130., 6., 1., 260.], ["chouette", 38., 11., 1., 120.], ["chouette", 60., 13., .95, 150.], ["branche", 34., .5, .9, 80.]][r.randi() % 8]
		_dire(q[0], _autour(o, q[1], q[2]), -8., q[3], q[4])
	if attente.vent <= 0. and ou == "" and P.ciel.nuit() < 2.:
		attente.vent = r.randf_range(95., 190.)
		_dire("vent_arbres", _autour(o, 14., 11.), -15., 1., 60.)
	if attente.loin <= 0. and ou != "galerie":
		attente.loin = r.randf_range(420., 800.)
		_dire(["avalanche", "eboulement"][r.randi() % 2], _autour(o, 170., 40.), -9., .85, 420.)
	var lac := Vector3(95., P.monde.sol(95., 103.), 103.)
	if attente.lac <= 0. and o.distance_to(lac) < 95. and (nu > .3 or P.ciel.heure < 10.5):
		attente.lac = r.randf_range(45., 100.)
		_dire("lac", lac, -8., r.randf_range(.8, 1.), 120.)
	if ou == "galerie" and attente.goutte <= 0.:
		attente.goutte = r.randf_range(5., 14.)
		_dire("goutte", _autour(o, 6., 2.), -8., 1., 30.)
	if ou != "" and ou != "galerie" and ou != "abri":
		if attente.maison <= 0.:
			attente.maison = r.randf_range(50., 115.)
			_dire("vent_cabane" if r.randf() < .6 else "grince", _autour(o, 3.5, 1.5), -17., .8, 18.)
		if attente.poele <= 0.:
			attente.poele = 6.2
			for f in P.lieux.foyers:
				if f.feu > 0. and o.distance_to(f.pos) < 9.:
					_dire("poele", f.pos, -13., 1., 12.)
					break

func _autour(o: Vector3, d: float, h: float) -> Vector3:
	var a := r.randf() * TAU
	if o.x > 500.: return o + Vector3(cos(a) * d, minf(h, 1.5), sin(a) * d)
	var x := clampf(o.x + cos(a) * d, -204., 204.)
	var z := clampf(o.z + sin(a) * d, -204., 204.)
	return Vector3(x, P.monde.sol(x, z) + h, z)

func _dire(n: String, o: Vector3, db: float, ton: float, portee: float) -> void:
	joues[n] = int(joues.get(n, 0)) + 1
	Sons.jouer(n, o, db, ton, portee)

## Pierre et roche renvoient le son. Ailleurs, rien n'est ajouté.
func _piece(ou: String) -> void:
	var force: float = {galerie = .34, chapelle = .26, station = .07}.get(ou, 0.)
	if _echo < 0:
		if force == 0.: return
		var e := AudioEffectReverb.new()
		e.dry = 1.
		AudioServer.add_bus_effect(0, e)
		_echo = AudioServer.get_bus_effect_count(0) - 1
	var v: AudioEffectReverb = AudioServer.get_bus_effect(0, _echo)
	AudioServer.set_bus_effect_enabled(0, _echo, force > 0.)
	v.wet = force
	v.room_size = .82 if ou == "galerie" else .7
	v.damping = .35
