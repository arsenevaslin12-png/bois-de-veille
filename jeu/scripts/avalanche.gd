class_name Avalanche
extends Node3D
## La plaque lâche. Un « woumf », une fissure, deux secondes, puis toute la pente descend.
## Elle part sous un skieur trop rapide ou un coup de feu. Elle emporte tout le monde, la bête aussi.
const AVERTIT := 2.1
var P: Partie
var chemin := PackedVector3Array()
var t := -1.
var s := 0.              # distance parcourue par le front
var v := 0.
var fin := 0.
var pris := {}
var _repos := 150.
var _tic := 0.
var _nuage: GPUParticles3D
var _souffle: GPUParticles3D
var _blocs: GPUParticles3D
var _depot: MultiMeshInstance3D
var _son: AudioStreamPlayer3D
var _dernier := 0

func installer(p: Partie) -> void:
	P = p
	name = "Avalanche"
	_nuage = _particules(230, 3.4, 5.4, Color(.93, .95, .99, .80), 1.3)
	_souffle = _particules(90, 5.2, 10.5, Color(.88, .92, .97, .34), 3.2)
	_blocs = GPUParticles3D.new()
	_blocs.amount = 240
	_blocs.lifetime = 1.5
	_blocs.emitting = false
	_blocs.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(6.2, .35, 2.4)
	m.direction = Vector3(0, .55, 1)
	m.spread = 26.
	m.initial_velocity_min = 5.
	m.initial_velocity_max = 13.
	m.gravity = Vector3(0, -9.8, 0)
	m.angular_velocity_min = -500.
	m.angular_velocity_max = 500.
	m.particle_flag_rotate_y = true
	m.scale_min = .5
	m.scale_max = 2.9
	_blocs.process_material = m
	add_child(_blocs)
	_depot = MultiMeshInstance3D.new()
	add_child(_depot)
	_son = AudioStreamPlayer3D.new()
	_son.unit_size = 26.
	_son.max_distance = 260.
	_son.add_to_group("sources_audio")
	add_child(_son)

func _particules(n: int, vie: float, taille: float, c: Color, monte: float) -> GPUParticles3D:
	var f := GPUParticles3D.new()
	f.amount = n
	f.lifetime = vie
	f.emitting = false
	f.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(6.5, .8, 3.)
	m.direction = Vector3(0, .5, 1)
	m.spread = 34.
	m.initial_velocity_min = 2.
	m.initial_velocity_max = 9.
	m.damping_min = 1.8
	m.damping_max = 3.4
	m.gravity = Vector3(0, monte * .5, 0)
	m.angle_min = -180.
	m.angle_max = 180.
	m.angular_velocity_min = -26.
	m.angular_velocity_max = 26.
	m.scale_min = .55
	m.scale_max = 1.3
	var k := Curve.new()
	k.add_point(Vector2(0, .22))
	k.add_point(Vector2(.35, .75))
	k.add_point(Vector2(1, 1))
	var ct := CurveTexture.new()
	ct.curve = k
	m.scale_curve = ct
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0., .08, .5, 1.])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, .6), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	f.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * taille
	var a := StandardMaterial3D.new()
	a.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	a.billboard_keep_scale = true
	a.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	a.vertex_color_use_as_albedo = true
	a.albedo_texture = load("res://tex/poudreuse.png")
	a.albedo_color = c
	a.roughness = 1.
	a.metallic_specular = 0.
	a.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	a.proximity_fade_enabled = true
	a.proximity_fade_distance = 1.6
	a.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	a.distance_fade_min_distance = .4
	a.distance_fade_max_distance = 2.4
	q.material = a
	f.draw_pass_1 = q
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
	return f

func vider() -> void:
	t = -1.
	chemin = PackedVector3Array()
	pris = {}
	_repos = 150.
	for f in [_nuage, _souffle, _blocs]: f.emitting = false
	_depot.multimesh = null
	_son.stop()

static var _bloc: ArrayMesh
static func bloc(m: Material) -> ArrayMesh: # une motte cassée, pas une bille
	if _bloc:
		if m and _bloc.surface_get_material(0) == null: _bloc.surface_set_material(0, m)
		return _bloc
	var s := SphereMesh.new()
	s.radius = .055
	s.height = .11
	s.radial_segments = 9
	s.rings = 5
	var a := s.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var h := FastNoiseLite.new()
	h.frequency = 9.
	h.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in ix:
		var p := v[i]
		var q := p * (1. + .95 * h.get_noise_3dv(p * 1.2))
		for d in [Vector3(.6, .7, .3), Vector3(-.8, .3, .5), Vector3(.2, -.6, -.8), Vector3(-.3, .5, -.8)]: # des faces de rupture
			var n: Vector3 = d.normalized()
			q -= n * maxf(0., q.dot(n) - .036)
		st.set_uv(Vector2(p.x, p.z) * 4.)
		st.add_vertex(q)
	st.generate_normals()
	st.generate_tangents()
	if m: st.set_material(m)
	_bloc = st.commit()
	return _bloc

func active() -> bool: return t >= 0.

# ---------- La pente
func _bas(o: Vector3) -> Vector2:
	var m := P.monde
	return -Vector2(m.sol(o.x + 2., o.z) - m.sol(o.x - 2., o.z), m.sol(o.x, o.z + 2.) - m.sol(o.x, o.z - 2.)) / 4.
func tracer(o: Vector3) -> PackedVector3Array: # d'où elle part au-dessus de lui, et par où elle passe
	var a := o
	for i in 34:
		var g := _bas(a)
		if g.length() < .20: break
		var q := a - Vector3(g.x, 0, g.y).normalized()
		if maxf(absf(q.x), absf(q.z)) > 195. or not P.lieux.libre(q.x, q.z, 9.): break
		a = q
	var l := PackedVector3Array()
	var d := Vector2.ZERO
	var plat := 0.
	for i in 130:
		a.y = P.monde.sol(a.x, a.z)
		l.append(a)
		var g := _bas(a)
		d = (d * .82 + g).limit_length(1.) if d != Vector2.ZERO else g
		if g.length() < .13: plat += 1.
		else: plat = 0.
		if plat > 9. or d.length() < .02 or P.monde.eau(a.x, a.z) > -1e8 or absf(P.monde.voie(a.x, a.z).z) < 2. or not P.lieux.libre(a.x, a.z, 5.): break
		a += Vector3(d.x, 0, d.y).normalized()
		if maxf(absf(a.x), absf(a.z)) > 200.: break
	return l

func declencher(o: Vector3) -> bool: # hôte
	if active(): return false
	var l := tracer(o)
	if l.size() < 34 or l[0].y - l[-1].y < 9.: return false
	_repos = 330.
	if P.en_ligne(): _partir.rpc(l)
	else: _partir(l)
	return true

@rpc("authority", "call_local", "reliable")
func _partir(l: PackedVector3Array) -> void:
	if l.size() < 20 or l.size() > 200: return
	chemin = l
	t = 0.
	s = 0.
	v = 3.
	pris = {}
	_dernier = 0
	var o := l[0]
	var ax := _axe(0.)
	var cote := ax.cross(Vector3.UP).normalized()
	Sons.jouer("croute", o, 9., .42, 160.)
	Sons.jouer("croute", l[mini(12, l.size() - 1)], 5., .60, 120.)
	for i in range(-7, 7): # la fissure court d'un bord à l'autre
		var a := o + cote * i + ax * sin(i * 1.7) * .35
		var b := o + cote * (i + 1) + ax * sin((i + 1) * 1.7) * .35
		P.neige.add_capsule(Vector3(a.x, P.monde.sol(a.x, a.z), a.z), Vector3(b.x, P.monde.sol(b.x, b.z), b.z), .16, .34, .1)
	if P.moi and P.moi.global_position.distance_to(o) < 60.: P.veille.camera.taper(.35)

func _axe(d: float) -> Vector3:
	var i := clampi(int(d), 0, chemin.size() - 2)
	return (chemin[i + 1] - chemin[i]).normalized()
func _lieu(d: float) -> Vector3:
	var i := clampi(int(d), 0, chemin.size() - 2)
	return chemin[i].lerp(chemin[i + 1], clampf(d - i, 0., 1.))

func actualiser(dt: float) -> void:
	if not active():
		if P.hote(): _surveiller(dt)
		return
	t += dt
	if t < AVERTIT: return
	var bout := float(chemin.size() - 2)
	if s < bout:
		var pente := -_axe(s).y
		v = clampf(v + (9.8 * pente * .95 - .9 - v * v * .010) * dt, 2.5, 21.)
		if bout - s < 14.: v = minf(v, 2. + (bout - s) * .9)
		s = minf(bout, s + v * dt)
		fin = 0.
	else: fin += dt
	var o := _lieu(s)
	var ax := _axe(s)
	var coule := s < bout
	var b := Basis.looking_at(-ax, Vector3.UP)
	for f in [_nuage, _souffle, _blocs]:
		f.emitting = coule
		f.global_transform = Transform3D(b, o + Vector3.UP * .5)
	if _blocs.draw_pass_1 == null:
		_blocs.draw_pass_1 = bloc(P.boules._mat)
	if not _son.playing and coule:
		_son.stream = Sons.moi.flux("gronde" if Sons.existe("gronde") else "avalanche")
		_son.play()
	_son.global_position = o
	_son.volume_db = lerpf(-6., 9., smoothstep(2., 14., v)) - fin * 9.
	if P.moi:
		var d := P.moi.global_position.distance_to(o)
		if coule and d < 55. and fmod(t, .14) < dt: P.veille.camera.taper(clampf(.42 - d * .007, .05, .42))
	while _dernier < int(s): # les arbres secoués, la trace labourée
		_dernier += 1
		var i := _lieu(_dernier)
		var cote := _axe(_dernier).cross(Vector3.UP).normalized()
		if P.moi and i.distance_to(P.moi.global_position) < 24.:
			for k in 3:
				var q := i + cote * randf_range(-5.5, 5.5)
				P.neige.add_footprint(Vector3(q.x, P.monde.sol(q.x, q.z), q.z), randf() * TAU, .9, 1.3, .12)
		if _dernier % 3 == 0:
			for a in P.troncs(i, 7.):
				if a.z > .10 and randf() < .3:
					P.foret.tomber(Vector3(a.x, i.y + 5., a.y))
					if randf() < .4: Sons.jouer("choc_tronc", Vector3(a.x, i.y + 1., a.y), 2., .7, 70.)
	if coule: _emporter(dt, o, ax)
	if fin > .1 and _depot.multimesh == null: _deposer(o, ax)
	if fin > 6.:
		t = -1.
		_son.stop()

func dans(p: Vector3) -> bool:
	if not active() or t < AVERTIT: return false
	var o := _lieu(s)
	var ax := _axe(s)
	var d := (p - o) * Vector3(1, 0, 1)
	var l := d.dot(ax * Vector3(1, 0, 1))
	return l < 1.6 and l > -8. and (d - ax * l).length() < 6.4 and absf(p.y - o.y) < 5.

func _emporter(dt: float, _o: Vector3, ax: Vector3) -> void:
	var j := P.moi
	if j and not j.mort and not Grottes.dans(j.global_position) and P.lieux.dedans(j.global_position) == "" and dans(j.global_position):
		if not pris.has(j.id) and not P.prises.tient(j.id) and j.vivant():
			if P.en_ligne(): _happer.rpc(j.id)
			else: _happer(j.id)
			j.blesser(26., "")
			P.veille.camera.salir(1.)
		if pris.has(j.id) and P.prises.corps.has(j.id): # il roule avec elle
			var c = P.prises.corps[j.id]
			c.t = minf(c.t, .16)
			c.phase = "vol"
			var but := ax * (v * .92) + Vector3.UP * (1.1 + 1.6 * sin(t * 6.))
			j.velocity = j.velocity.lerp(but, 1. - exp(-dt * 4.))
			c.vol = j.velocity
	if P.hote() and is_instance_valid(P.wendigo) and P.wendigo.visible and P.wendigo.etat not in ["mort", "grotte"] and not pris.has(-1) and dans(P.wendigo.global_position):
		pris[-1] = true
		P.wendigo.toucher(70.)
	if P.hote():
		for b in P.betes:
			if not b.mort and dans(b.global_position): b.toucher(9999., ax, b.global_position + Vector3.UP * .5)

@rpc("any_peer", "call_local", "reliable")
func _happer(id: int) -> void:
	var qui := multiplayer.get_remote_sender_id()
	if qui != 0 and qui != id: return
	var j: Joueur = P.joueurs.get(id)
	if not j: return
	pris[id] = true
	if P.ski.chausse(id) and P.hote(): P.executer("ski", [-2], j)
	P.ski.corps.erase(id)
	var c = preload("res://scripts/corps_pris.gd").new()
	c.prendre(P.prises, j, "avalanche")
	P.prises.corps[id] = c
	c.lancer(_axe(s) * v + Vector3.UP * 3.)
	c.roule = true
	if j.local: j.armes.visible = false
	Sons.jouer("douleur", j.global_position, 3., 1., 80.)
	Sons.jouer("corps" if Sons.existe("corps") else "choc_mou", j.global_position, 5., .8, 50.)

func _deposer(o: Vector3, ax: Vector3) -> void: # des blocs entassés au pied de la pente
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bloc(P.boules._mat)
	mm.instance_count = 260
	var h := RandomNumberGenerator.new()
	h.seed = int(o.x * 13. + o.z * 7.)
	var cote := ax.cross(Vector3.UP).normalized()
	for i in 260:
		var q := o + cote * h.randfn(0., 3.2) - ax * absf(h.randfn(0., 6.5)) + ax * 1.5
		var k := h.randf_range(1.5, 4.) if i > 40 else h.randf_range(4., 11.)
		q.y = P.monde.sol(q.x, q.z) + P.monde.neige(q.x, q.z) * .8 + k * .008
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(h.randf(), h.randf(), h.randf()) * TAU).scaled(Vector3(k * h.randf_range(.7, 1.4), k * .75, k)), q))
	_depot.multimesh = mm
	_depot.material_override = P.boules._mat

# ---------- Ce qui la fait partir (hôte)
func _surveiller(dt: float) -> void:
	_repos -= dt
	_tic -= dt
	if _tic > 0. or _repos > 0. or not P.en_jeu: return
	_tic = .5
	for b in P.bruits:
		if b[1] > 90. and P.monde.pente(b[0].x, b[0].z) > .32 and P.monde.neige(b[0].x, b[0].z) > .18 and randf() < .16 and declencher(b[0]): return
	for j: Joueur in P.debout():
		var o := j.global_position
		if Grottes.dans(o) or P.lieux.dedans(o) != "" or not P.ski.chausse(j.id): continue
		if Vector2(j.velocity.x, j.velocity.z).length() > 8.5 and P.monde.pente(o.x, o.z) > .30 and P.monde.neige(o.x, o.z) > .18 and randf() < .045 and declencher(o): return
