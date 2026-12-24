extends RefCounted
## Le vrai poil des animaux, posé par-dessus la peau quand on s'approche. Une fabrication par espèce, partagée.
const COUCHES := [30, 12]     # de tout près, puis à quelques mètres
const SEUILS := [5.5, 19.]
const LONG := {
	cerf = {corps = .017, cou = .050, tete = .007, patte = .009, queue = .020, oreille = .005},
	biche = {corps = .015, cou = .019, tete = .006, patte = .008, queue = .018, oreille = .005},
	loup = {corps = .044, cou = .068, tete = .013, patte = .012, queue = .062, oreille = .006},
	renard = {corps = .034, cou = .042, tete = .011, patte = .009, queue = .060, oreille = .005},
	sanglier = {corps = .034, cou = .046, tete = .013, patte = .010, queue = .012, oreille = .008},
	lievre = {corps = .019, cou = .019, tete = .009, patte = .008, queue = .020, oreille = .004}}
const REGLAGE := {cerf = [400., .15, Vector3(1.16, 1.10, 1.02)], biche = [430., .15, Vector3(1.14, 1.10, 1.03)], loup = [330., .0, Vector3(1.30, 1.28, 1.25)], renard = [380., .0, Vector3(1.22, 1.10, .98)], sanglier = [250., .45, Vector3(2.1, 1.75, 1.42)], lievre = [560., .0, Vector3(1.20, 1.20, 1.20)]}
static var _peaux := {}
static var _mats := {}

static func _genre(n: String) -> String:
	if n.begins_with("head_0"): return "nu" # les bois
	if "ear" in n or "oreille" in n: return "oreille"
	if n in ["head", "tete"] or "jaw" in n or "machoire" in n: return "tete"
	if "neck" in n or n == "cou": return "cou"
	if "tail" in n or "queue" in n: return "queue"
	if "Lwr" in n or "Horselink" in n or "Foot" in n or "jambe" in n or "pied" in n: return "patte"
	if "Toe" in n: return "nu"
	return "corps"

static func _fabriquer(m: MeshInstance3D, sk: Skeleton3D, modele: Node3D, espece: String) -> ArrayMesh:
	var a := m.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var bo = a[Mesh.ARRAY_BONES]
	var w = a[Mesh.ARRAY_WEIGHTS]
	var nb: int = bo.size() / v.size()
	var longs := {}
	for i in m.skin.get_bind_count():
		var n := m.skin.get_bind_name(i)
		if n == "": n = sk.get_bone_name(m.skin.get_bind_bone(i))
		longs[i] = float(LONG[espece].get(_genre(n), 0.))
	# Repère du modèle au repos, commun à tous les sommets.
	var os0 := sk.find_bone(m.skin.get_bind_name(0)) if m.skin.get_bind_name(0) != "" else m.skin.get_bind_bone(0)
	var x := (modele.global_transform.affine_inverse() * sk.global_transform) * sk.get_bone_global_rest(os0) * m.skin.get_bind_pose(0)
	var inv := x.basis.inverse()
	var c := PackedFloat32Array()
	var ta := PackedFloat32Array()
	c.resize(v.size() * 4)
	ta.resize(v.size() * 4)
	for i in v.size():
		var o := x * v[i]
		var n := (x.basis * no[i]).normalized()
		var l := 0.
		for k in nb: l += float(w[i * nb + k]) * float(longs[int(bo[i * nb + k])])
		if espece == "loup": l = lerpf(l, .012, smoothstep(.49, .56, o.z) * smoothstep(.70, .77, o.y))
		if espece == "cerf": l *= 1. - smoothstep(1.585, 1.64, o.y)
		if o.y < .07: l *= smoothstep(.035, .07, o.y)
		if espece == "sanglier": l *= 1. + 1.1 * smoothstep(.70, .86, o.y) * smoothstep(.12, .0, absf(o.x))
		var peigne := Vector3(0., -.45, -1.) if o.y > .35 * (1. if espece in ["cerf", "biche"] else .5) else Vector3(0., -1., -.15)
		peigne = peigne - n * peigne.dot(n)
		peigne = (inv * peigne).normalized() if peigne.length() > .05 else (inv * Vector3.DOWN).normalized()
		for k in 3: c[i * 4 + k] = o[k]
		c[i * 4 + 3] = l
		for k in 3: ta[i * 4 + k] = peigne[k]
		ta[i * 4 + 3] = 1.
	a[Mesh.ARRAY_CUSTOM0] = c
	a[Mesh.ARRAY_TANGENT] = ta
	a[Mesh.ARRAY_TEX_UV2] = null
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return r

static func poser(m: MeshInstance3D, sk: Skeleton3D, modele: Node3D, espece: String) -> void:
	if not m.skin or DisplayServer.get_name() == "headless": return
	if not _peaux.has(espece):
		_peaux[espece] = _fabriquer(m, sk, modele, espece)
		var g: Array = REGLAGE[espece]
		var b := m.mesh.surface_get_material(0) as BaseMaterial3D
		_mats[espece] = []
		for nb: int in COUCHES:
			var avant: ShaderMaterial = null
			for k in range(nb, 0, -1):
				var s := ShaderMaterial.new()
				s.shader = load("res://ombres/pelage.gdshader")
				s.set_shader_parameter("couche", float(k) / nb)
				s.set_shader_parameter("couleur", b.albedo_texture)
				s.set_shader_parameter("teinte", Vector3(b.albedo_color.r, b.albedo_color.g, b.albedo_color.b))
				s.set_shader_parameter("peinte", 1. if b.vertex_color_use_as_albedo else 0.)
				s.set_shader_parameter("finesse", g[0])
				s.set_shader_parameter("raide", g[1])
				s.set_shader_parameter("pointe", g[2])
				s.next_pass = avant
				avant = s
			_mats[espece].append(avant)
	for q in 2:
		var f := MeshInstance3D.new()
		f.name = "Pelage" if q == 0 else "PelageLoin"
		f.mesh = _peaux[espece]
		f.skin = m.skin
		f.material_override = _mats[espece][q]
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.visibility_range_begin = 0. if q == 0 else SEUILS[0]
		f.visibility_range_end = SEUILS[q]
		f.extra_cull_margin = .3
		m.get_parent().add_child(f)
		f.transform = m.transform
		f.skeleton = f.get_path_to(sk)
