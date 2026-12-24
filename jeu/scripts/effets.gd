class_name Effets
## Gerbes de neige, copeaux, fumée de tir, douilles, objets physiques.
static func gerbe(p: Node, o: Vector3, n: Vector3, matiere := "neige", force := 1.) -> void:
	var f := GPUParticles3D.new(); f.one_shot = true; f.explosiveness = .95; f.amount = int(26 * force) + 6; f.lifetime = 1.1; var m := ParticleProcessMaterial.new(); m.direction = n; m.spread = 38; m.initial_velocity_min = .8 * force; m.initial_velocity_max = 3.2 * force; m.gravity = Vector3(0, -7, 0); m.scale_min = .4; m.scale_max = 1.5; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = .05; m.angle_max = 360; m.damping_min = .6; m.damping_max = 1.6
	var q := QuadMesh.new(); var t := StandardMaterial3D.new(); t.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; t.roughness = 1.
	if matiere == "neige": q.size = Vector2(.05, .05); t.albedo_texture = Outils.rond(); t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; t.albedo_color = Color(.93, .96, 1., .9)
	elif matiere == "sang": q.size = Vector2(.035, .035); t.albedo_texture = Outils.rond(); t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; t.albedo_color = Color(.22, .012, .01, .9)
	elif matiere == "pierre": q.size = Vector2(.02, .02); t.albedo_color = Color(.4, .39, .37)
	else: q.size = Vector2(.012, .05); t.albedo_color = Color(.45, .31, .18)
	q.material = t; f.process_material = m; f.draw_pass_1 = q; f.emitting = true; p.add_child(f); f.global_position = o; f.finished.connect(f.queue_free)
	if matiere == "neige" and force > .7: nuage(p, o, .5 * force, Color(.92, .95, 1., .34))
static func nuage(p: Node, o: Vector3, taille: float, c: Color, v := Vector3(0, .4, 0), n := 7, vie := 1.8) -> void:
	var f := GPUParticles3D.new(); f.one_shot = true; f.explosiveness = .9; f.amount = n; f.lifetime = vie; var m := ParticleProcessMaterial.new(); m.direction = v.normalized() if v.length() > .01 else Vector3.UP; m.spread = 32; m.initial_velocity_min = v.length() * .4; m.initial_velocity_max = v.length() * 1.2; m.gravity = Vector3(.1, .12, 0); m.damping_min = 1.; m.damping_max = 2.4; m.angle_max = 360; m.angular_velocity_min = -22.; m.angular_velocity_max = 22.; m.scale_min = .6; m.scale_max = 1.3
	var cu := CurveTexture.new(); var k := Curve.new(); k.add_point(Vector2(0, .35)); k.add_point(Vector2(1, 1)); cu.curve = k; m.scale_curve = cu; var g := GradientTexture1D.new(); var d := Gradient.new(); d.set_color(0, c); d.set_color(1, Color(c, 0)); g.gradient = d; m.color_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(taille, taille) * 2.0; var t := StandardMaterial3D.new(); t.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; t.vertex_color_use_as_albedo = true; t.albedo_texture = load("res://tex/fumee.png"); t.roughness = 1.; t.proximity_fade_enabled = true; t.proximity_fade_distance = .45; q.material = t
	f.process_material = m; f.draw_pass_1 = q; f.emitting = true; p.add_child(f); f.global_position = o; f.finished.connect(f.queue_free)
static var _feux: Array = []
static func _feu(tex: String) -> StandardMaterial3D:
	var t := StandardMaterial3D.new()
	t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	t.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	t.cull_mode = BaseMaterial3D.CULL_DISABLED
	t.albedo_texture = load(tex)
	t.albedo_color = Color(2.6, 2.1, 1.5)
	t.disable_fog = true
	return t
## Un coup de chevrotine : une langue de feu le temps d'une image, des grains de poudre qui brûlent, puis la fumée qui reste.
static func tir(p: Partie, o: Vector3, d: Vector3, arme: Node3D) -> void:
	if _feux.is_empty(): _feux = [_feu("res://tex/eclair.png")]
	var g := Node3D.new()
	(arme if arme else p).add_child(g)
	g.global_position = o
	g.global_basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < .95 else Vector3.RIGHT) * Basis(Vector3.BACK, randf() * TAU)
	for i in 4:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * (.52 if i == 0 else .26) * randf_range(.85, 1.25)
		if i > 0: q.size.x = randf_range(.80, 1.25)
		m.mesh = q
		m.material_override = _feux[0]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(m)
		if i > 0: # les langues partent dans l'axe du canon
			m.basis = Basis(Vector3.BACK, i * PI / 3.) * Basis(Vector3.UP, PI * .5)
			m.position = Vector3(0, 0, -q.size.x * .36)
	p.get_tree().create_timer(.045).timeout.connect(g.queue_free)
	var f := GPUParticles3D.new() # poudre encore rouge
	f.one_shot = true
	f.explosiveness = .96
	f.amount = 34
	f.lifetime = .42
	var m := ParticleProcessMaterial.new()
	m.direction = d
	m.spread = 13.
	m.initial_velocity_min = 5.
	m.initial_velocity_max = 21.
	m.damping_min = 14.
	m.damping_max = 30.
	m.gravity = Vector3(0, -3., 0)
	m.scale_min = .4
	m.scale_max = 1.4
	m.particle_flag_align_y = true
	var q := CapsuleMesh.new()
	q.radius = .0032
	q.height = .045
	q.radial_segments = 4
	q.rings = 1
	var t := StandardMaterial3D.new()
	t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	t.albedo_color = Color(3.4, 1.5, .45)
	q.material = t
	f.process_material = m
	f.draw_pass_1 = q
	f.emitting = true
	p.add_child(f)
	f.global_position = o
	f.finished.connect(f.queue_free)
	p.get_tree().create_timer(.055).timeout.connect(func(): # la fumée n'apparaît qu'une fois la flamme éteinte
		nuage(p, o + d * .35, .20, Color(.55, .54, .53, .40), d * 6.5, 14)
		nuage(p, o + d * 1.0, .46, Color(.52, .52, .52, .17), d * 2.6 + Vector3.UP * .25, 12))
	var sol_ := p.monde.sol(o.x, o.z)
	if o.y - sol_ < 1.9 and p.monde.neige(o.x, o.z) > .04 and not Grottes.dans(o): # le souffle balaie la poudreuse
		var ici := o + d * 1.3
		p.neige.kick(Vector3(ici.x, p.monde.sol(ici.x, ici.z) + .12, ici.z), d * 2.4 + Vector3.UP * 1.2, 26)
	for i in 3: # un filet de fumée sort encore du canon
		p.get_tree().create_timer(.25 + .32 * i).timeout.connect(func():
			if is_instance_valid(arme) and arme.is_inside_tree() and arme.is_visible_in_tree(): nuage(p, arme.global_transform * Vector3(0, .06, -.52), .07, Color(.70, .70, .70, .16), Vector3(0, .35, 0), 4))
static func eclabousse(p: Partie, o: Vector3, elan: Vector3, force: float) -> void: # couronne de gouttes, puis une brume froide
	for c in 2:
		var f := GPUParticles3D.new()
		f.one_shot = true
		f.explosiveness = .9
		f.amount = int((70 if c == 0 else 26) * force) + 6
		f.lifetime = .95
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		m.emission_ring_axis = Vector3.UP
		m.emission_ring_radius = .16 + .10 * force
		m.emission_ring_inner_radius = .05
		m.emission_ring_height = .02
		m.direction = (Vector3.UP * (1.5 if c == 0 else 2.6) + Vector3(elan.x, 0., elan.z).limit_length(3.) * .22).normalized()
		m.spread = 44. if c == 0 else 18.
		m.radial_velocity_min = .4 * force
		m.radial_velocity_max = 1.7 * force
		m.initial_velocity_min = 1.1 * force + .5
		m.initial_velocity_max = (3.6 if c == 0 else 4.8) * force + .8
		m.gravity = Vector3(0, -9.8, 0)
		m.scale_min = .4
		m.scale_max = 1.7
		m.particle_flag_align_y = true
		var q := CapsuleMesh.new()
		q.radius = .007 if c == 0 else .011
		q.height = .030 if c == 0 else .075
		q.radial_segments = 6
		q.rings = 2
		q.material = _eau()
		f.process_material = m
		f.draw_pass_1 = q
		f.emitting = true
		p.add_child(f)
		f.global_position = o
		f.finished.connect(f.queue_free)
	nuage(p, o + Vector3.UP * .15, .42 * force, Color(.80, .86, .92, .15), Vector3(elan.x * .15, 1.1 * force, elan.z * .15), 8)
static func egoutte(p: Partie, o: Vector3, elan: Vector3) -> void:
	var f := GPUParticles3D.new()
	f.one_shot = true
	f.explosiveness = .1
	f.amount = 16
	f.lifetime = .7
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = .06
	m.direction = Vector3.DOWN
	m.spread = 12.
	m.initial_velocity_min = .1
	m.initial_velocity_max = .5
	m.gravity = Vector3(0, -9.8, 0)
	m.scale_min = .4
	m.scale_max = 1.1
	m.particle_flag_align_y = true
	var q := CapsuleMesh.new()
	q.radius = .006
	q.height = .026
	q.radial_segments = 5
	q.rings = 1
	q.material = _eau()
	f.process_material = m
	f.draw_pass_1 = q
	f.emitting = true
	p.add_child(f)
	f.global_position = o + elan * .02
	f.finished.connect(f.queue_free)
static var _mat_eau: StandardMaterial3D
static func _eau() -> StandardMaterial3D:
	if not _mat_eau:
		_mat_eau = StandardMaterial3D.new()
		_mat_eau.albedo_color = Color(.62, .72, .78, .55)
		_mat_eau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_eau.roughness = .04
		_mat_eau.metallic_specular = .9
		_mat_eau.rim_enabled = true
		_mat_eau.rim = .8
	return _mat_eau
static var _sang: ShaderMaterial
static func _gouttes(p: Node, o: Vector3, d: Vector3, n: int, v: float) -> void:
	var f := GPUParticles3D.new()
	f.one_shot = true
	f.explosiveness = .82
	f.amount = int(n * 1.7) + 1
	f.lifetime = 1.5
	var m := ParticleProcessMaterial.new()
	m.direction = d
	m.spread = 34.
	m.initial_velocity_min = v * .35
	m.initial_velocity_max = v
	m.gravity = Vector3(0, -9.8, 0)
	m.damping_min = .2
	m.damping_max = .9
	m.scale_min = .35
	m.scale_max = 1.5
	m.particle_flag_align_y = true
	var q := CapsuleMesh.new()
	q.radius = .0048
	q.height = .030
	q.radial_segments = 6
	q.rings = 2
	var t := StandardMaterial3D.new()
	t.albedo_color = Color(.34, .012, .010)
	t.roughness = .12
	t.metallic_specular = .7
	q.material = t
	f.process_material = m
	f.draw_pass_1 = q
	f.emitting = true
	p.add_child(f)
	f.global_position = o
	f.finished.connect(f.queue_free)
static func giclure(p: Partie, o: Vector3, d: Vector3, force := 1.) -> void:
	Sons.jouer("gicle", o, -4., 1., 25.)
	d = d.normalized()
	_gouttes(p, o, d, int(70 * force), 4.6 * force)
	nuage(p, o, .16 * force, Color(.24, .012, .01, .30), d * 1.6, 6)
	for i in int(7 * force): # chaque tache est à l'endroit où la goutte serait tombée
		var v := (d + Vector3(randf_range(-.5, .5), randf_range(-.2, .5), randf_range(-.5, .5))) * randf_range(1.2, 4.2) * force
		var h := maxf(.1, o.y - p.monde.sol(o.x, o.z))
		var u := (v.y + sqrt(maxf(0., v.y * v.y + 19.6 * h))) / 9.8
		tache(p, o + Vector3(v.x, 0., v.z) * u, randf_range(.05, .26) * force, u * .8)
static func goutte(p: Partie, o: Vector3) -> void:
	_gouttes(p, o, Vector3.DOWN, 3, .8)
	tache(p, o + Vector3(randf_range(-.12, .12), 0, randf_range(-.12, .12)), randf_range(.05, .13), .4)
static var _taches: Array[Decal] = []
static var _tex := {}
static func _sang_tex(n: String) -> Array:
	if not _tex.has(n): _tex[n] = [load("res://tex/%s.png" % n), load("res://tex/%s_n.png" % n), load("res://tex/%s_orm.png" % n)]
	return _tex[n]
## Une trace de sang. sorte : e (éclat), j (jet), f (flaque), t (traînée). cap oriente les jets et les traînées.
static func tache(p: Partie, o: Vector3, r: float, attente := 0., duree := 0., sorte := "", cap := INF) -> void:
	if sorte == "": sorte = "f" if r > .30 and randf() < .35 else "e"
	var t := _sang_tex("sang_%s%d" % [sorte, 1 + randi() % int({e = 4, j = 2, f = 2, t = 1}[sorte])])
	var k: float = {e = 2.1, j = 1.5, f = 1.35, t = 1.2}[sorte]
	var d := Decal.new()
	d.texture_albedo = t[0]
	d.texture_normal = t[1]
	d.texture_orm = t[2]
	d.modulate = Color(1., 1., 1., 0.)
	d.size = Vector3(r * 2. * k, .8, r * 2. * k)
	d.normal_fade = .12
	d.distance_fade_enabled = true
	d.distance_fade_begin = 34.
	d.distance_fade_length = 10.
	p.rn.add_child(d)
	d.global_position = Vector3(o.x, p.monde.sol(o.x, o.z) + p.monde.neige(o.x, o.z) * .8, o.z) if not Grottes.dans(o) and p.lieux.dedans(o) == "" else o
	d.rotation.y = randf() * TAU if cap == INF else cap
	d.create_tween().tween_property(d, "modulate:a", 1., .05).set_delay(attente)
	if duree > 0.: return # celles-ci restent
	_taches = _taches.filter(func(x): return is_instance_valid(x))
	_taches.append(d)
	if _taches.size() > 110: _taches.pop_front().queue_free()
## Sur l'écorce ou un mur : le jet s'y écrase et coule.
static func plaquer(p: Partie, de: Vector3, dir: Vector3, r: float) -> void:
	var t := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + dir.normalized() * 4.5, 1))
	if t.is_empty() or absf((t.normal as Vector3).y) > .7: return
	var x := _sang_tex("sang_e%d" % (1 + randi() % 4))
	var d := Decal.new()
	d.texture_albedo = x[0]
	d.texture_normal = x[1]
	d.texture_orm = x[2]
	d.size = Vector3(r * 2., .9, r * 2.6)
	d.modulate = Color(.72, .62, .62)
	d.distance_fade_enabled = true
	d.distance_fade_begin = 30.
	p.rn.add_child(d)
	var n: Vector3 = t.normal
	d.global_transform = Transform3D(Basis(n.cross(Vector3.UP).normalized(), n, n.cross(Vector3.UP).normalized().cross(n)), t.position)
	_taches.append(d)

static var _gib: ArrayMesh
static var _gib_mat: ShaderMaterial
static func _morceau() -> ArrayMesh:
	if _gib: return _gib
	var a := Avalanche.bloc(null).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size(): v[i] = v[i] * Vector3(1.5, .62, .85)
	a[Mesh.ARRAY_VERTEX] = v
	_gib = ArrayMesh.new()
	_gib.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _gib
## Tout part d'un coup : lambeaux, os, gouttes, brume chaude, duvet de la doudoune, et ce que ça laisse partout.
static func explosion(p: Partie, o: Vector3, d: Vector3, force := 1., duvet := true) -> void:
	d = d.normalized()
	Sons.jouer("explose", o, 5. + 4. * minf(force, 1.2), 1., 80.)
	_gouttes(p, o, d + Vector3.UP * .35, int(190 * force), 7.4 * force)
	_gouttes(p, o, Vector3.UP + d * .3, int(120 * force), 4.4 * force)
	nuage(p, o, .13 * force, Color(.050, .0015, .0012, .85), d * 4.2, 26, .42) # brume fine, partie en une demi-seconde
	nuage(p, o + d * .25, .26 * force, Color(.060, .003, .0025, .42), d * 2.4 + Vector3.UP * .2, 18, .75)
	_filets(p, o, d, int(16 * force))
	for i in 3: # le sang est chaud, l'air est à moins quinze : ça fume
		p.get_tree().create_timer(.5 + i * .7).timeout.connect(func(): nuage(p, Vector3(o.x, p.monde.sol(o.x, o.z) + .35, o.z) + Vector3(randf_range(-.5, .5), 0, randf_range(-.5, .5)), .34, Color(.82, .80, .80, .10), Vector3(0, .55, 0), 5))
	if not _gib_mat:
		_gib_mat = ShaderMaterial.new()
		_gib_mat.shader = load("res://ombres/chair.gdshader")
	for i in int(15 * force):
		var r := RigidBody3D.new()
		r.mass = .3
		r.collision_layer = 8
		r.collision_mask = 1
		r.continuous_cd = true
		r.linear_damp = .25
		var c := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = .03
		c.shape = s
		r.add_child(c)
		var m := MeshInstance3D.new()
		m.mesh = _morceau()
		m.material_override = _gib_mat
		m.scale = Vector3.ONE * randf_range(.35, 1.25) * (1.4 if i < 3 else 1.)
		r.add_child(m)
		p.rn.add_child(r)
		r.global_position = o + Vector3(randf_range(-.15, .15), randf_range(-.1, .1), randf_range(-.15, .15))
		r.linear_velocity = (d * randf_range(1.5, 7.) + Vector3(randf_range(-2.6, 2.6), randf_range(1., 5.2), randf_range(-2.6, 2.6))) * force
		r.angular_velocity = Vector3(randf_range(-18, 18), randf_range(-18, 18), randf_range(-18, 18))
		var v := r.linear_velocity
		var h := maxf(.1, o.y - p.monde.sol(o.x, o.z))
		var u := (v.y + sqrt(v.y * v.y + 19.6 * h)) / 9.8
		if i % 2 == 0: tache(p, o + Vector3(v.x, 0, v.z) * u * .94, randf_range(.06, .16), u, 0., "e")
		p.get_tree().create_timer(75.).timeout.connect(r.queue_free)
	tache(p, o, .75 * force, .04, 0., "f")
	for i in int(9 * force):
		var a := d.rotated(Vector3.UP, randfn(0., .75)) * randf_range(.7, 4.2) * force
		tache(p, o + a, randf_range(.22, .62) * force, a.length() * .07, 0., "e" if i % 3 else "j", atan2(-a.z, a.x))
	for i in 5: plaquer(p, o + Vector3.UP * randf_range(-.3, .5), d.rotated(Vector3.UP, randf_range(-1.1, 1.1)) + Vector3.UP * randf_range(-.1, .25), randf_range(.35, .8) * force)
	if duvet: plumes(p, o, d, int(70 * force))
	if p.moi and p.moi.tete.global_position.distance_to(o) < 4.6: p.veille.camera.ensanglanter(clampf(1.25 - p.moi.tete.global_position.distance_to(o) * .22, .2, 1.))

## Des cordes de sang : longues, tordues, elles retombent en arc.
static func _filets(p: Node, o: Vector3, d: Vector3, n: int) -> void:
	var f := GPUParticles3D.new()
	f.one_shot = true
	f.explosiveness = .97
	f.amount = maxi(n, 4)
	f.lifetime = 1.15
	f.trail_enabled = true
	f.trail_lifetime = .055
	f.visibility_aabb = AABB(Vector3(-6, -4, -6), Vector3(12, 9, 12))
	var m := ParticleProcessMaterial.new()
	m.direction = d + Vector3.UP * .45
	m.spread = 38.
	m.initial_velocity_min = 2.6
	m.initial_velocity_max = 8.4
	m.gravity = Vector3(0, -9.8, 0)
	m.scale_min = .5
	m.scale_max = 1.5
	f.process_material = m
	var r := TubeTrailMesh.new()
	r.radius = .008
	r.radial_steps = 6
	r.sections = 5
	r.section_length = .03
	var k := Curve.new()
	k.add_point(Vector2(0, .25))
	k.add_point(Vector2(.3, 1.))
	k.add_point(Vector2(.7, .5))
	k.add_point(Vector2(1, .05))
	r.curve = k
	var t := StandardMaterial3D.new()
	t.albedo_color = Color(.30, .010, .008)
	t.roughness = .12
	t.metallic_specular = .7
	t.use_particle_trails = true
	r.material = t
	f.draw_pass_1 = r
	f.emitting = true
	p.add_child(f)
	f.global_position = o
	f.finished.connect(f.queue_free)

static var _duvet: QuadMesh
static func plumes(p: Node, o: Vector3, d: Vector3, n: int) -> void: # la doudoune se vide : le duvet monte et retombe longtemps
	if not _duvet:
		_duvet = QuadMesh.new()
		_duvet.size = Vector2(.034, .046)
		var t := StandardMaterial3D.new()
		t.albedo_texture = load("res://tex/plume.png")
		t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		t.cull_mode = BaseMaterial3D.CULL_DISABLED
		t.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		t.roughness = 1.
		t.vertex_color_use_as_albedo = true
		_duvet.material = t
	var f := GPUParticles3D.new()
	f.one_shot = true
	f.explosiveness = .88
	f.amount = n
	f.lifetime = 6.5
	f.visibility_aabb = AABB(Vector3(-6, -4, -6), Vector3(12, 9, 12))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = .18
	m.direction = d + Vector3.UP * .9
	m.spread = 52.
	m.initial_velocity_min = 1.2
	m.initial_velocity_max = 5.2
	m.damping_min = 2.6
	m.damping_max = 4.2
	m.gravity = Vector3(0, -.42, 0)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = .7
	m.turbulence_noise_scale = 2.2
	m.angle_min = -180.
	m.angle_max = 180.
	m.angular_velocity_min = -120.
	m.angular_velocity_max = 120.
	m.particle_flag_rotate_y = true
	m.scale_min = .6
	m.scale_max = 1.9
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0., .55, 1.])
	g.colors = PackedColorArray([Color(1, 1, 1), Color(.86, .42, .38), Color(1, 1, 1)])
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_initial_ramp = gt
	f.process_material = m
	f.draw_pass_1 = _duvet
	f.emitting = true
	p.add_child(f)
	f.global_position = o
	f.finished.connect(f.queue_free)
static func matiere_de(c: Object) -> String:
	var n := c as Node
	while n:
		if n.has_meta("matiere"): return n.get_meta("matiere")
		n = n.get_parent()
	return "neige"
static func douille(p: Node, o: Vector3, v: Vector3) -> void:
	var r := RigidBody3D.new(); r.mass = .02; r.continuous_cd = true; r.collision_layer = 8; r.collision_mask = 1; var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .011; s.height = .07; c.shape = s; r.add_child(c); var m := MeshInstance3D.new(); var y := CylinderMesh.new(); y.top_radius = .0105; y.bottom_radius = .0105; y.height = .066; m.mesh = y; m.material_override = Outils.pbr("", 1, Color(.45, .03, .03), .45); r.add_child(m); var b := MeshInstance3D.new(); var z := CylinderMesh.new(); z.top_radius = .0112; z.bottom_radius = .0118; z.height = .016; b.mesh = z; var l := Outils.pbr("", 1, Color(.75, .55, .22), .3); l.metallic = .9; b.material_override = l; b.position.y = -.026; r.add_child(b)
	p.add_child(r); r.global_position = o; r.linear_velocity = v; r.angular_velocity = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20)); p.get_tree().create_timer(40.).timeout.connect(r.queue_free)
