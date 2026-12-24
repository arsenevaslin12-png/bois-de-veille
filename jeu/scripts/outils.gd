class_name Outils
## Petites aides communes : modèles, matières, sons.
static var _mats := {}
static func modele(n: String) -> Node3D: return (load("res://modeles/%s.glb" % n) as PackedScene).instantiate()
static func mailles(n: Node, l: Array[MeshInstance3D] = []) -> Array[MeshInstance3D]:
	if n is MeshInstance3D: l.append(n)
	for e in n.get_children(): mailles(e, l)
	return l
static func enneiger(m: Material, force: float, plante := false, teinte := Color.WHITE, roche := false) -> ShaderMaterial:
	var k := [m, force, plante, teinte, roche]; if _mats.has(k): return _mats[k]
	var s := ShaderMaterial.new(); s.shader = load("res://ombres/objet.gdshader"); var b := m as BaseMaterial3D
	if b:
		if b.albedo_texture: s.set_shader_parameter("tex", b.albedo_texture)
		if b.normal_texture: s.set_shader_parameter("nor", b.normal_texture)
		s.set_shader_parameter("teinte", b.albedo_color * teinte); s.set_shader_parameter("rug", clampf(b.roughness, .5, 1.))
	s.set_shader_parameter("grains", load("res://tex/grains.png")); s.set_shader_parameter("lichen", load("res://tex/lichen.jpg")); s.set_shader_parameter("roche", roche); s.set_shader_parameter("neige", force); s.set_shader_parameter("plante", plante); _mats[k] = s; return s
static func habiller(n: Node, force: float, plante := false, teinte := Color.WHITE) -> void:
	for m in mailles(n): for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, enneiger(m.mesh.surface_get_material(i), force, plante, teinte))
static func pbr(t: String, e := 1., c := Color.WHITE, r := .9, n := 1.) -> StandardMaterial3D:
	var k := [t, e, c, r, n]; if _mats.has(k): return _mats[k]
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r
	if t != "": m.albedo_texture = load("res://tex/%s.jpg" % t); m.normal_enabled = true; m.normal_texture = load("res://tex/%s_n.jpg" % t); m.normal_scale = n; m.uv1_scale = Vector3(e, e, e)
	_mats[k] = m; return m
## Une vraie planche photographiée par pièce de bois (voir boiserie.gdshader).
const JOINTS := {lames = [[2, 279, 512, 761, 970, 1179, 1426, 1634, 1844, 2050], 1.5], madrier = [[127, 440, 697, 998, 1314, 1636, 1885, 2175], 1.35]}
static func boiserie(t: String, reglages: Dictionary) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load("res://ombres/boiserie.gdshader")
	for q in [["tex", ""], ["nor", "_n"], ["arm", "_arm"]]: s.set_shader_parameter(q[0], load("res://tex/%s%s.jpg" % [t, q[1]]))
	s.set_shader_parameter("grains", load("res://tex/grains.png"))
	var j := PackedFloat32Array()
	for y: int in JOINTS[t][0]: j.append(y / 2048.)
	s.set_shader_parameter("nb", j.size() - 1)
	while j.size() < 10: j.append(1.)
	s.set_shader_parameter("joints", j)
	s.set_shader_parameter("tuile", JOINTS[t][1])
	for k in reglages: s.set_shader_parameter(k, reglages[k])
	return s
static func boite(p: Node, t: Vector3, o: Vector3, m: Material, solide := false) -> MeshInstance3D:
	var b := MeshInstance3D.new(); var q := BoxMesh.new(); q.size = t; b.mesh = q; b.material_override = m; b.position = o; p.add_child(b)
	if solide: var s := StaticBody3D.new(); var c := CollisionShape3D.new(); var f := BoxShape3D.new(); f.size = t; c.shape = f; s.add_child(c); s.set_meta("matiere", "bois"); b.add_child(s)
	return b
static func solide(p: Node3D, t: Vector3, o: Vector3, rot := Vector3.ZERO, matiere := "bois") -> void:
	var s := StaticBody3D.new(); var c := CollisionShape3D.new(); var f := BoxShape3D.new(); f.size = t; c.shape = f; s.add_child(c); s.position = o; s.rotation = rot; s.set_meta("matiere", matiere); p.add_child(s)
static func solides(n: Node, sauf := []) -> void: # collisions exactes, d'après la forme
	for m in mailles(n):
		var f := PackedVector3Array()
		for i in m.mesh.get_surface_count():
			var mt := m.mesh.surface_get_material(i); if mt and sauf.any(func(x): return x in mt.resource_name): continue
			var a := m.mesh.surface_get_arrays(i); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix = a[Mesh.ARRAY_INDEX]
			if ix: for q in ix: f.append(v[q])
			else: f.append_array(v)
		if f.is_empty(): continue
		var s := StaticBody3D.new(); var c := CollisionShape3D.new(); var t := ConcavePolygonShape3D.new(); t.backface_collision = true; t.set_faces(f); c.shape = t; s.add_child(c); s.set_meta("matiere", "bois"); m.add_child(s)
## Trois langues de feu simulées, décalées dans le temps, un lit de braises et quelques étincelles.
static func flammes(p: Node3D, o: Vector3, taille := 1., lumiere := 3.) -> Node3D:
	var g := Node3D.new()
	g.position = o
	p.add_child(g)
	for k in 3:
		var f := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(.70, 1.32)
		q.center_offset = Vector3(0, .61, 0)
		f.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://ombres/flamme.gdshader")
		m.set_shader_parameter("planche", load("res://tex/flammes.png"))
		m.set_shader_parameter("decalage", [.0, .37, .71][k] + randf() * .2)
		m.set_shader_parameter("vitesse", [27., 23., 31.][k])
		m.set_shader_parameter("force", [1., .62, .55][k])
		f.material_override = m
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.scale = Vector3.ONE * taille * [1., .74, .60][k]
		f.position = Vector3([0., .10, -.11][k], -.06, [0., .05, .07][k]) * taille
		f.extra_cull_margin = 1.
		g.add_child(f)
	var b := MeshInstance3D.new()
	var lit := PlaneMesh.new()
	lit.size = Vector2.ONE * .62 * taille
	b.mesh = lit
	b.position.y = -.05 * taille
	var mb := ShaderMaterial.new()
	mb.shader = load("res://ombres/braise.gdshader")
	mb.set_shader_parameter("grains", load("res://tex/grains.png"))
	b.material_override = mb
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(b)
	# Peu d'étincelles, fines, portées par l'air chaud.
	var e := GPUParticles3D.new()
	e.amount = 9
	e.lifetime = 1.9
	e.randomness = .8
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = .13 * taille
	m.direction = Vector3.UP
	m.spread = 20.
	m.initial_velocity_min = .8 * taille
	m.initial_velocity_max = 2. * taille
	m.gravity = Vector3(0, .35, 0)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 1.4
	m.turbulence_noise_scale = 1.8
	var gr := GradientTexture1D.new()
	var gd := Gradient.new()
	gd.set_color(0, Color(1., .72, .30))
	gd.set_color(1, Color(.5, .04, 0., 0.))
	gr.gradient = gd
	m.color_ramp = gr
	e.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * .009
	var t := StandardMaterial3D.new()
	t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	t.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	t.vertex_color_use_as_albedo = true
	t.albedo_color = Color(5, 2.6, 1.)
	t.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = t
	e.draw_pass_1 = q
	g.add_child(e)
	var l := OmniLight3D.new()
	l.name = "Lum"
	l.light_color = Color(1., .66, .37)
	l.omni_range = 10. * taille
	l.light_energy = lumiere
	l.shadow_enabled = true
	l.shadow_caster_mask = 1
	l.position.y = .55 * taille
	l.light_volumetric_fog_energy = .55
	g.add_child(l)
	return g
static var _rond: GradientTexture2D
static func rond() -> Texture2D:
	if not _rond: _rond = GradientTexture2D.new(); _rond.fill = GradientTexture2D.FILL_RADIAL; _rond.fill_from = Vector2(.5, .5); _rond.fill_to = Vector2(.5, .0); var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(.5, Color(1, 1, 1, .42)); _rond.gradient = g; _rond.width = 64; _rond.height = 64
	return _rond
static func fumee(p: Node3D, o: Vector3, haut := 4., taille := 1.2, n := 26, c := Color(.55, .57, .62, .20)) -> GPUParticles3D:
	var f := GPUParticles3D.new(); f.amount = n; f.lifetime = haut * 1.6; f.position = o; f.preprocess = 5; f.visibility_aabb = AABB(Vector3(-9, -1, -9), Vector3(18, 16, 18)); var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 7; m.initial_velocity_min = .6; m.initial_velocity_max = 1.; m.gravity = Vector3(.22, .05, .1); m.damping_min = .05; m.damping_max = .1; m.angle_max = 360; m.angular_velocity_max = 14
	var cu := CurveTexture.new(); var k := Curve.new(); k.add_point(Vector2(0, .22)); k.add_point(Vector2(1, 1)); cu.curve = k; m.scale_curve = cu; var gr := GradientTexture1D.new(); var gd := Gradient.new(); gd.set_color(0, Color(c, 0)); gd.set_color(1, Color(c, 0)); gd.add_point(.15, c); gr.gradient = gd; m.color_ramp = gr; f.process_material = m
	var q := QuadMesh.new(); q.size = Vector2(taille, taille); var t := StandardMaterial3D.new(); t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; t.vertex_color_use_as_albedo = true; t.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; t.albedo_texture = rond(); t.roughness = 1.; t.proximity_fade_enabled = true; q.material = t; f.draw_pass_1 = q; p.add_child(f); return f
