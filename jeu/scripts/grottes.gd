class_name Grottes
extends Node3D
## Le dessous de la vallée : une salle gelée, un lac, une cathédrale, une tanière et une vieille mine.
## Le réseau est construit à l'écart (x > 500). On y entre par une faille, on en ressort par une autre.
const ORIGINE := Vector3(600., 60., 0.)
# x, z, azimut de l'ouverture ; même ordre que SORTIES
const FAILLES := [[71.6, -113.88, 1.378], [66.04, 115.02, -2.667], [-53.14, -3.93, 1.848]]
const RAYON := 3.4
const SORTIES := [[Vector3(3.3, 6.35, 4.0), PI * .25], [Vector3(10., 4.4, 55.9), PI * .60], [Vector3(68.9, 3.55, 44.), -PI * .5]]
const NOMS := ["la faille gelée", "le trou aux racines", "la vieille galerie"]
static var moi: Grottes
var p: Partie
var nx := 0
var nz := 0
var pas := .15
var S := PackedFloat32Array()
var H := PackedFloat32Array()
var plan := {}
var env := Environment.new()
var dedans := false
var voile: ColorRect
var points := {}       # graphe de passage pour la bête : nom -> [position, voisins]
var goutte := 3.
var lueurs: Array[OmniLight3D] = []
var chasse := preload("res://scripts/grotte_chasse.gd").new()

static func dans(o: Vector3) -> bool: return o.x > 500.

static func creuser(m) -> void: # une petite terrasse devant chaque faille, avant la création du terrain
	for n in FAILLES.size():
		var s: Array = FAILLES[n]
		var h: float = m.sol(s[0], s[1])
		m.c.sites["faille%d" % n] = [s[0], s[1]]
		m.c.rayons["faille%d" % n] = RAYON
		var r := 14
		for z in range(-r, r + 1):
			for x in range(-r, r + 1):
				var d := Vector2(x, z).length() * .5
				var i := int(420 + s[0] * 2 + x) + 841 * int(420 + s[1] * 2 + z)
				m.H[i] = lerpf(m.H[i], h, 1. - smoothstep(RAYON * .8, RAYON + 2.4, d))
		for z in range(-r, r + 1):
			for x in range(-r, r + 1):
				var i := int(420 + s[0] * 2 + x) + 841 * int(420 + s[1] * 2 + z)
				m.gradient[2 * i] = .5 * (m.H[i + 1] - m.H[i - 1])
				m.gradient[2 * i + 1] = .5 * (m.H[i + 841] - m.H[i - 841])
		for i in int(m.c.narbres):
			var d := Vector2(m.A[6 * i] - s[0], m.A[6 * i + 2] - s[1]).length()
			if d < RAYON + .4: m.absents[i] = true
			elif d < RAYON + 3.: m.A[6 * i + 1] = m.sol(m.A[6 * i], m.A[6 * i + 2]) - .06

func _case(x: float, z: float) -> int:
	return clampi(roundi((z - ORIGINE.z) / pas), 0, nz - 1) * nx + clampi(roundi((x - ORIGINE.x) / pas), 0, nx - 1)
func sol(x: float, z: float) -> float:
	var u := clampf((x - ORIGINE.x) / pas, 0., nx - 1.001)
	var v := clampf((z - ORIGINE.z) / pas, 0., nz - 1.001)
	var k := int(v) * nx + int(u)
	var a := u - int(u)
	var b := v - int(v)
	var l := [S[k], S[k + 1], S[k + nx], S[k + nx + 1]]
	var m: float = maxf(maxf(l[0], l[1]), maxf(l[2], l[3]))
	if m < -50.: return ORIGINE.y - 40.
	for i in 4: if l[i] < -50.: l[i] = m
	return ORIGINE.y + lerpf(lerpf(l[0], l[1], a), lerpf(l[2], l[3], a), b)
func plafond(x: float, z: float) -> float: # hauteur libre
	var k := _case(x, z)
	return 0. if S[k] < -50. else H[k] - S[k]
func bloque(x: float, z: float, marge: float) -> bool:
	for a in 8: if plafond(x + cos(a * PI / 4.) * marge, z + sin(a * PI / 4.) * marge) < .8: return true
	return plafond(x, z) < .8
func eau(x: float, z: float) -> float:
	var l: Array = plan.lac
	return ORIGINE.y + float(plan.eau) if Vector2((x - ORIGINE.x - l[0]) / l[2], (z - ORIGINE.z - l[1]) / l[3]).length() < 1.08 else -1e9

func installer(partie: Partie) -> void:
	moi = self
	p = partie
	chasse.g = self
	plan = JSON.parse_string(FileAccess.get_file_as_string("res://carte/grotte.json"))
	var f := FileAccess.open("res://carte/grotte.bin", FileAccess.READ)
	nx = f.get_32()
	nz = f.get_32()
	var morceaux := f.get_32()
	f.get_32()
	pas = f.get_float()
	f.get_float()
	f.get_float()
	S = f.get_buffer(nx * nz * 4).to_float32_array()
	H = f.get_buffer(nx * nz * 4).to_float32_array()
	var mat := _roche(false)
	var corps := StaticBody3D.new()
	corps.set_meta("matiere", "pierre")
	corps.position = ORIGINE
	add_child(corps)
	for m in _mailles(f, morceaux):
		var x := MeshInstance3D.new()
		x.mesh = m
		x.material_override = mat
		x.position = ORIGINE
		add_child(x)
		var c := CollisionShape3D.new()
		c.shape = m.create_trimesh_shape()
		corps.add_child(c)
	f.close()
	_entrees()
	_graphe()
	_decor()
	_lumieres()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.42, .52, .66)
	env.ambient_light_energy = .035
	env.tonemap_mode = p.ciel.env.tonemap_mode
	env.tonemap_exposure = p.ciel.env.tonemap_exposure
	env.tonemap_white = p.ciel.env.tonemap_white
	env.ssao_enabled = p.ciel.env.ssao_enabled
	env.ssao_intensity = 2.5
	env.ssr_enabled = true
	env.glow_enabled = true
	env.glow_intensity = .5
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = .0065
	env.volumetric_fog_albedo = Color(.80, .86, .92)
	env.volumetric_fog_length = 34.
	env.volumetric_fog_ambient_inject = .1

func _mailles(f: FileAccess, n: int) -> Array[ArrayMesh]:
	var l: Array[ArrayMesh] = []
	for k in n:
		var ns := f.get_32()
		var ni := f.get_32()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(ns * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = f.get_buffer(ns * 12).to_vector3_array()
		var o := f.get_buffer(ns * 4)
		var c := PackedColorArray()
		c.resize(ns)
		for i in ns: c[i] = Color8(o[i * 4], o[i * 4 + 1], o[i * 4 + 2], o[i * 4 + 3])
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		l.append(m)
	return l

func _roche(dehors: bool) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load("res://ombres/grotte.gdshader")
	for q in [["roche", "falaise_granit"], ["fond", "eboulis"]]:
		s.set_shader_parameter(q[0], load("res://tex/%s.jpg" % q[1]))
		s.set_shader_parameter(q[0] + "_n", load("res://tex/%s_n.jpg" % q[1]))
	s.set_shader_parameter("dehors", 1. if dehors else 0.)
	return s

func _entrees() -> void:
	var f := FileAccess.open("res://carte/grotte_bouches.bin", FileAccess.READ)
	var l := _mailles(f, f.get_32())
	var mat := _roche(true)
	var noir := StandardMaterial3D.new()
	noir.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	noir.albedo_color = Color(.004, .005, .007)
	noir.disable_fog = true
	for n in 3:
		var s: Array = FAILLES[n]
		var g := Node3D.new()
		add_child(g)
		g.position = Vector3(s[0], p.monde.sol(s[0], s[1]) - .04, s[1])
		g.rotation.y = s[2]
		_abords(g, n)
		if n == 1: # plus de coque : de vrais blocs écroulés sous une souche arrachée
			_trou(g, noir)
			continue
		var x := MeshInstance3D.new()
		x.mesh = l[n]
		x.material_override = mat
		g.add_child(x)
		var c := StaticBody3D.new()
		c.set_meta("matiere", "pierre")
		var k := CollisionShape3D.new()
		k.shape = l[n].create_trimesh_shape()
		c.add_child(k)
		g.add_child(c)
		var q := MeshInstance3D.new() # le noir du fond
		var b := QuadMesh.new()
		b.size = Vector2(3., 3.2)
		q.mesh = b
		q.material_override = noir
		q.position = Vector3(0, .9, -1.86)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(q)
		if n == 0: _glacons(g, [Vector3(-.75, 2.02, 1.02), Vector3(.8, 2.05, 1.0)], 11, .55, 3)
		else:
			var bois := Outils.pbr("vieuxbois", .6, Color(.62, .55, .47))
			for z in [.95, -.35]:
				for a in [-1., 1.]: Outils.boite(g, Vector3(.21, 2.3, .21), Vector3(a * .98, 1.0, z), bois, true).rotation.z = a * .05
				Outils.boite(g, Vector3(2.45, .23, .24), Vector3(0, 2.12, z), bois)
			for i in 5: Outils.boite(g, Vector3(.19, .045, 1.5), Vector3(-.8 + i * .4, 2.26, .3), bois)

func _bloc(g: Node3D, nom: String, o: Vector3, rot: Vector3, e: Vector3, neige := .55) -> void:
	var m := Outils.modele(nom)
	g.add_child(m)
	m.position = o
	m.rotation = rot
	m.scale = e
	Outils.habiller(m, neige, false, Color(.50, .54, .60))
	Outils.solides(m)
func _abords(g: Node3D, n: int) -> void: # des blocs au pied : l'entrée sort de la pente, elle n'est plus posée dessus
	var r := RandomNumberGenerator.new()
	r.seed = 40 + n
	for i in 9:
		var s := 1. if i % 2 else -1.
		var q := Vector3(s * r.randf_range(2.1, 4.6), 0, r.randf_range(-2.4, 2.2))
		var v := g.to_global(q)
		q.y = p.monde.sol(v.x, v.z) - g.global_position.y - .18
		var k := r.randf_range(.45, 1.15)
		_bloc(g, ["namaqualand_boulder_04", "namaqualand_boulder_02", "boulder_01"][i % 3], q, Vector3(r.randf_range(-.2, .2), r.randf() * TAU, r.randf_range(-.2, .2)), Vector3(k, k * r.randf_range(.7, 1.1), k))
func _trou(g: Node3D, noir: Material) -> void:
	for b in [[Vector3(-1.95, -.25, .15), Vector3(0, .4, .16), Vector3(1.25, 1.5, 1.4)], [Vector3(2.0, -.3, .0), Vector3(0, 2.5, -.14), Vector3(1.3, 1.45, 1.35)],
			[Vector3(.15, 1.62, -.75), Vector3(.12, 1.2, .05), Vector3(1.75, .85, 1.35)], [Vector3(-1.5, .9, -1.9), Vector3(0, 3.4, 0), Vector3(1.6, 1.3, 1.5)], [Vector3(1.6, .7, -2.1), Vector3(0, 5.1, 0), Vector3(1.6, 1.4, 1.5)]]:
		_bloc(g, "namaqualand_boulder_04", b[0], b[1], b[2], .6)
	for t in [["root_cluster_01", Vector3(.1, 2.25, .55), Vector3(1.25, 0., .1), .60], ["root_cluster_01", Vector3(-.75, 2.15, .35), Vector3(1.5, .5, -.2), .48], ["root_cluster_01", Vector3(.95, 2.1, .4), Vector3(1.4, -.6, .25), .50], ["pine_roots", Vector3(0, 2.3, .2), Vector3(.5, .3, 0), 1.3]]:
		var o := Outils.modele(t[0])
		g.add_child(o)
		o.position = t[1]
		o.rotation = t[2]
		o.scale = Vector3.ONE * float(t[3])
	var tr := Outils.modele("dead_tree_trunk_02") # l'arbre dont la souche a ouvert le trou
	g.add_child(tr)
	tr.position = Vector3(1.4, 2.75, -1.2)
	tr.rotation = Vector3(.1, .75, .32)
	tr.scale = Vector3.ONE * 1.25
	Outils.habiller(tr, .5)
	for z in [-.25, -.8]:
		var q := MeshInstance3D.new()
		var b := QuadMesh.new()
		b.size = Vector2(3.2, 2.7)
		q.mesh = b
		q.material_override = noir
		q.position = Vector3(0, .95, z)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(q)

func _glacons(g: Node3D, ligne: Array, n: int, l: float, graine: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = graine
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(.66, .82, .92, .62)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	mat.roughness = .06
	mat.metallic_specular = .7
	mat.rim_enabled = true
	mat.rim = .5
	var c := CylinderMesh.new()
	c.top_radius = 1.
	c.bottom_radius = .02
	c.height = 1.
	c.radial_segments = 9
	c.rings = 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = c
	mm.instance_count = n
	for i in n:
		var h := r.randf_range(.25, 1.) * l
		mm.set_instance_transform(i, Transform3D(Basis().rotated(Vector3.UP, r.randf() * TAU).scaled_local(Vector3(.035 + .03 * h, h, .035 + .03 * h)), (ligne[0] as Vector3).lerp(ligne[1], (i + r.randf() * .7) / n) + Vector3(0, -h * .5 + .04, r.randf_range(-.08, .08))))
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.material_override = mat
	g.add_child(o)

func local_(x: float, z: float, dy := 0.) -> Vector3:
	var o := ORIGINE + Vector3(x, 0, z)
	return Vector3(o.x, sol(o.x, o.z) + dy, o.z)

func _decor() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 71
	# le lac noir
	var l: Array = plan.lac
	var e := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(l[2] * 2.5, l[3] * 2.5)
	pl.subdivide_width = 24
	pl.subdivide_depth = 24
	e.mesh = pl
	var me := StandardMaterial3D.new()
	me.albedo_color = Color(.004, .010, .012, .95)
	me.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	me.roughness = .025
	me.metallic_specular = .62
	me.normal_enabled = true
	var br := NoiseTexture2D.new()
	br.as_normal_map = true
	br.seamless = true
	br.bump_strength = 1.2
	br.noise = FastNoiseLite.new()
	me.normal_texture = br
	me.normal_scale = .05
	me.uv1_scale = Vector3(3, 3, 3)
	e.material_override = me
	e.position = ORIGINE + Vector3(l[0], plan.eau, l[1])
	add_child(e)
	# glaçons de la salle gelée
	for i in 22:
		var a := r.randf() * TAU
		var q := local_(9.5 + cos(a) * r.randf_range(1.5, 4.6), 10.5 + sin(a) * r.randf_range(1.5, 5.6))
		var haut := plafond(q.x, q.z)
		if haut < 2.6: continue
		var n := Node3D.new()
		add_child(n)
		n.position = q + Vector3.UP * (haut + .05)
		_glacons(n, [Vector3(-.45, 0, 0), Vector3(.45, 0, .15)], 8, minf(1.5, haut - 2.1), i + 50)
	# ossements : la tanière en déborde, le boyau en garde quelques-uns
	var f := FileAccess.open("res://carte/grotte_os.bin", FileAccess.READ)
	var os_ := _mailles(f, f.get_32())
	var mo := ShaderMaterial.new()
	mo.shader = load("res://ombres/os.gdshader")
	mo.set_shader_parameter("teinte", Vector3(.56, .48, .36))
	mo.set_shader_parameter("sang", .25)
	for k in 4:
		var nb: int = [150, 210, 120, 11][k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = os_[k]
		mm.instance_count = nb
		for i in nb:
			var tas := i % 5
			var c: Vector2 = [Vector2(59.6, 11.4), Vector2(54.2, 12.2), Vector2(60.2, 16.4), Vector2(56.6, 14.), Vector2(47., 21.8)][tas]
			var a := r.randf() * TAU
			var d := absf(r.randfn(0., .85 if tas < 3 else 1.9 if tas == 3 else .35))
			var o := local_(c.x + cos(a) * d, c.y + sin(a) * d, .03 + maxf(0., .42 - d * .42) * r.randf() * float(tas < 3))
			var b := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randfn(0., .35) + (PI * .5 if k == 1 else 0.)) * Basis(Vector3.BACK, r.randfn(0., .4))
			mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * r.randf_range(.75, 1.25)), o))
		var x := MultiMeshInstance3D.new()
		x.multimesh = mm
		x.material_override = mo
		add_child(x)
	# la mine : cadres, rails, wagonnet renversé, caisses
	var bois := Outils.pbr("vieuxbois", .6, Color(.58, .51, .43))
	var fer := Outils.pbr("", 1., Color(.21, .16, .13), .7)
	var g := Node3D.new()
	add_child(g)
	g.position = ORIGINE
	for i in 9:
		var x := 49.2 + i * 2.05
		var y := local_(x, 44.).y - ORIGINE.y
		var casse := i in [3, 6]
		for a in [-1., 1.]:
			var poteau := Outils.boite(g, Vector3(.19, 2.25, .19), Vector3(x, y + 1.08, 44. + a * 1.16), bois, true)
			poteau.rotation = Vector3(a * .06, r.randf() * .2, r.randfn(0., .04))
		var t := Outils.boite(g, Vector3(.21, .21, 2.62), Vector3(x, y + 2.2 - (.32 if casse else 0.), 44.), bois)
		t.rotation.x = r.randfn(0., .02) + (.24 if casse else 0.)
	for a in [-1., 1.]:
		for i in 9:
			var x := 48.4 + i * 2.1
			var y := local_(x + 1., 44.).y - ORIGINE.y
			Outils.boite(g, Vector3(2.12, .07, .05), Vector3(x + 1., y + .06, 44. + a * .36), fer).rotation.z = atan2(local_(x + 2., 44.).y - local_(x, 44.).y, 2.)
	for i in 26: Outils.boite(g, Vector3(.15, .06, 1.15), Vector3(48.7 + i * .72, local_(48.7 + i * .72, 44.).y - ORIGINE.y + .015, 44.), bois).rotation.y = r.randfn(0., .06)
	for q in [["wooden_crate_02", 63.2, 44.9, .4, 1.], ["wooden_barrels_01", 58.1, 43.05, 1.2, .9], ["inter_metal_toolbox", 61.3, 43.2, 2.1, 1.], ["wooden_axe_03", 59.6, 44.95, .8, 1.], ["metal_jerrycan", 64., 43.1, .3, .9], ["inter_corde", 62.2, 44.85, 0., 1.]]:
		var o := Outils.modele(q[0])
		add_child(o)
		o.position = local_(q[1], q[2])
		o.rotation.y = q[3]
		o.scale = Vector3.ONE * float(q[4])
	# pierres numérisées, tombées des plafonds ou prises dans les parois
	var pierres := FileAccess.get_file_as_bytes("res://carte/grotte_roches.bin").to_float32_array()
	for i in pierres.size() / 8:
		var k := i * 8
		var o := Outils.modele(PIERRES[int(pierres[k + 7])])
		add_child(o)
		o.position = ORIGINE + Vector3(pierres[k], pierres[k + 1], pierres[k + 2])
		o.rotation = Vector3(pierres[k + 5], pierres[k + 4], pierres[k + 6])
		for m in Outils.mailles(o):
			var grand := m.get_aabb().get_longest_axis_size() * m.scale.x
			o.scale = Vector3.ONE * pierres[k + 3] * 1.7 / maxf(.05, grand)
			m.visibility_range_end = 24. + 30. * pierres[k + 3]
			m.lod_bias = 4.
			m.material_override = _pierre(m)

const PIERRES := ["namaqualand_boulder_04", "namaqualand_boulder_02", "namaqualand_boulder_05", "namaqualand_boulder_06", "rock_07", "rock_09"]
var _pierres := {}
func _pierre(m: MeshInstance3D) -> ShaderMaterial: # le relief du relevé, la couleur de la grotte
	var b := m.mesh.surface_get_material(0) as BaseMaterial3D
	if not _pierres.has(b):
		var s := ShaderMaterial.new()
		s.shader = load("res://ombres/pierre_grotte.gdshader")
		s.set_shader_parameter("roche", b.albedo_texture)
		s.set_shader_parameter("roche_n", b.normal_texture)
		_pierres[b] = s
	return _pierres[b]

func _lueur(o: Vector3, c: Color, r: float, e: float, ombre := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	add_child(l)
	l.position = o
	l.omni_range = r
	l.light_energy = e
	l.light_color = c
	l.shadow_enabled = ombre
	l.distance_fade_enabled = true
	l.distance_fade_begin = 30.
	l.distance_fade_length = 8.
	l.set_meta("e", e)
	lueurs.append(l)
	return l

var puits := SpotLight3D.new()
func _lumieres() -> void:
	# La glace laisse filtrer le jour ; la cathédrale a un puits de lumière où tombe la neige.
	_lueur(local_(8.2, 7.6, 3.3), Color(.42, .74, 1.), 8.5, 1.5)
	_lueur(local_(12., 13.2, 2.9), Color(.36, .66, 1.), 6.5, .9)
	add_child(puits)
	puits.position = local_(25.2, 46.6, 0.) + Vector3.UP * 10.2
	puits.rotation.x = -PI * .5
	puits.spot_range = 15.
	puits.spot_angle = 13.
	puits.spot_angle_attenuation = .7
	puits.light_color = Color(.70, .84, 1.)
	puits.shadow_enabled = true
	puits.light_volumetric_fog_energy = 16.
	var n := GPUParticles3D.new()
	n.amount = 90
	n.lifetime = 9.
	n.preprocess = 9.
	n.visibility_aabb = AABB(Vector3(-2, -12, -2), Vector3(4, 13, 4))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = .5
	m.gravity = Vector3(0, -.10, 0)
	m.initial_velocity_min = .5
	m.initial_velocity_max = .9
	m.direction = Vector3.DOWN
	m.spread = 7.
	m.turbulence_enabled = true
	m.turbulence_noise_strength = .35
	n.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * .028
	var t := StandardMaterial3D.new()
	t.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	t.albedo_texture = Outils.rond()
	t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	t.albedo_color = Color(.95, .97, 1., .9)
	q.material = t
	n.draw_pass_1 = q
	add_child(n)
	n.position = puits.position - Vector3.UP * .8
	var la := Outils.modele("vintage_oil_lamp")
	add_child(la)
	la.position = local_(62.6, 43.25, .02)
	_lueur(la.position + Vector3.UP * .22, Color(1., .62, .30), 6., 1.1, true)

func _graphe() -> void: # milieu des passages, tous les deux mètres, reliés de proche en proche
	var l: Array[Vector3] = []
	for k in plan.chemins:
		var c: Array = plan.chemins[k].points
		for i in c.size() - 1:
			var a := Vector2(c[i][0], c[i][1])
			var b := Vector2(c[i + 1][0], c[i + 1][1])
			for j in maxi(1, ceili(a.distance_to(b) / 1.6)): var q := a.lerp(b, j / float(maxi(1, ceili(a.distance_to(b) / 1.6)))); l.append(local_(q.x, q.y))
		l.append(local_(c[-1][0], c[-1][1]))
	for k in plan.salles:
		var s: Array = plan.salles[k]
		for i in 9:
			var a := i * TAU / 8.
			var d := 0. if i == 8 else .56
			l.append(local_(s[0] + cos(a) * s[3] * d, s[1] + sin(a) * s[4] * d))
	var bons: Array[Vector3] = []
	for o in l: if plafond(o.x, o.z) > .95 and eau(o.x, o.z) < o.y + .35: bons.append(o)
	for i in bons.size(): points[i] = [bons[i], []]
	for i in bons.size():
		for j in range(i + 1, bons.size()):
			var d := bons[i].distance_to(bons[j])
			if d < 5.2 and (d < .3 or libre(bons[i], bons[j])):
				points[i][1].append(j)
				points[j][1].append(i)

func libre(a: Vector3, b: Vector3) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / .25))
	for i in n + 1:
		var o := a.lerp(b, i / float(n))
		if plafond(o.x, o.z) < .95 or eau(o.x, o.z) > sol(o.x, o.z) + .5: return false
	return true

func chemin(a: Vector3, b: Vector3) -> Array[Vector3]: # plus court passage, en largeur
	var da := -1
	var db := -1
	for i in points:
		if da < 0 or points[i][0].distance_squared_to(a) < points[da][0].distance_squared_to(a): da = i
		if db < 0 or points[i][0].distance_squared_to(b) < points[db][0].distance_squared_to(b): db = i
	var cout := {da: 0.}
	var de := {}
	var file := [da]
	while file.size():
		var m := 0
		for i in file.size(): if cout[file[i]] < cout[file[m]]: m = i
		var i: int = file.pop_at(m)
		if i == db: break
		for j: int in points[i][1]:
			var c: float = cout[i] + points[i][0].distance_to(points[j][0])
			if c < cout.get(j, INF):
				cout[j] = c
				de[j] = i
				if j not in file: file.append(j)
	var l: Array[Vector3] = []
	if not cout.has(db): return l
	var k := db
	while k != da:
		l.push_front(points[k][0])
		k = de[k]
	return l

# ---------- Passer de la neige à la pierre
func devant(n: int) -> Vector3:
	var s: Array = FAILLES[n]
	var o := Vector3(s[0], 0, s[1]) + Vector3(0, 0, 2.3).rotated(Vector3.UP, s[2])
	o.y = p.monde.sol(o.x, o.z) + .05
	return o
func fond(n: int) -> Vector3:
	var o: Vector3 = ORIGINE + SORTIES[n][0]
	o.y = sol(o.x, o.z) + .05
	return o
func actions(j: Joueur, aj: Callable) -> void:
	for n in FAILLES.size():
		if dans(j.global_position): aj.call(fond(n), 1.9, "Remonter à la surface", "grotte", [n, 0], 1.1)
		else:
			var s: Array = FAILLES[n]
			aj.call(Vector3(s[0], p.monde.sol(s[0], s[1]), s[1]) + Vector3(0, 0, .5).rotated(Vector3.UP, s[2]), 2.4, "Entrer dans " + NOMS[n], "grotte", [n, 1], 1.4)
func demander(j: Joueur, a: Array) -> void: # hôte
	if a.size() != 2 or int(a[0]) not in [0, 1, 2]: return
	var ici := fond(a[0]) if int(a[1]) == 0 else devant(a[0])
	if j.global_position.distance_to(ici) > 5.: return
	p.rpc_tous("_grotte", [j.id, int(a[0]), int(a[1])])
func passer(id: int, n: int, entre: int) -> void:
	var j: Joueur = p.joueurs.get(id)
	if not j: return
	Sons.jouer("choc_pierre", j.global_position, -10., .8, 25.)
	if not j.local: return
	if voile == null:
		voile = ColorRect.new()
		voile.set_anchors_preset(Control.PRESET_FULL_RECT)
		voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.interface.add_child(voile)
	voile.color = Color(0, 0, 0, 0)
	var t := create_tween()
	t.tween_property(voile, "color:a", 1., .55)
	t.tween_callback(func():
		j.global_position = fond(n) if entre else devant(n)
		j.rotation.y = (SORTIES[n][1] + PI if entre else FAILLES[n][2] + PI)
		j.velocity = Vector3.ZERO
		_ambiance(entre == 1))
	t.tween_interval(.35)
	t.tween_property(voile, "color:a", 0., .9)

func _ambiance(oui: bool) -> void:
	if oui == dedans: return
	dedans = oui
	p.moi.cam.environment = env if oui else null
	p.ciel.soleil.visible = not oui
	p.ciel.lune.visible = not oui
	for n in [p.monde, p.lieux, p.veille, p.neige, p.hiver]: if n is Node3D: n.visible = not oui # rien de la surface ne doit traverser la roche

func actualiser(dt: float) -> void:
	if not p.moi: return
	_ambiance(dans(p.moi.global_position))
	if p.hote(): chasse.penser(dt)
	if not dedans: return
	var jour := 1. - p.ciel.nuit()
	puits.light_energy = lerpf(5., 22., jour)
	for i in 2: lueurs[i].light_energy = float(lueurs[i].get_meta("e")) * lerpf(.35, 1., jour)
	var t := Time.get_ticks_msec() * .001
	lueurs[2].light_energy = 1.1 * (.8 + .2 * sin(t * 9.) * sin(t * 5.3))
	goutte -= dt
	if goutte < 0.:
		goutte = randf_range(1.6, 6.)
		var o := p.moi.global_position + Vector3(randf_range(-9., 9.), 1., randf_range(-9., 9.))
		if plafond(o.x, o.z) > 1.: Sons.jouer("goutte" if randf() < .86 else "eboulement", o, -13., randf_range(.8, 1.2), 24.)
