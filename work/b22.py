from ed import ed
ed('scripts/foret_vivante.gd',('	if Sons.existe("neige_glisse"): Sons.jouer("neige_glisse", o, -9., 1., 32.)\n','	var t := Time.get_ticks_msec()\n	if t - dernier_paquet > 1700 and Sons.existe("neige_glisse"):\n		dernier_paquet = t\n		Sons.jouer("neige_glisse", o, -10., 1., 32.)\n'),
('var passes := {}\n','var passes := {}\nvar dernier_paquet := -9999\n'))
ed('scripts/ambiance.gd',
('var _echo := -1\n','''var _echo := -1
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
'''),
('	_piece(ou)\n	for k','	_piece(ou)\n	_torrent(o, dt)\n	for k'))
