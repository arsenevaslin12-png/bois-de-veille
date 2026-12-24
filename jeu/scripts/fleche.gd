class_name Fleche
extends Node3D
## Une flèche : vraie trajectoire, se plante dans ce qu'elle touche et vibre.
var partie: Partie
var de: Joueur
var nom := ""
var v := Vector3.ZERO
var plantee := false
var t := 0.
var vib := 0.
var base := Basis()
func tige(r0: float, r1: float, h: float, z: float, m: Material) -> void:
	var b := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r0
	c.bottom_radius = r1
	c.height = h
	b.mesh = c
	b.rotation.x = -PI / 2
	b.position.z = z
	b.material_override = m
	add_child(b)
func _ready() -> void:
	tige(.0042, .0042, .76, .36, Outils.pbr("vieuxbois", 1, Color(1.3, 1., .7)))
	tige(0., .008, .05, -.04, Outils.pbr("", 1, Color(.1, .11, .13), .3))
	for i in 3:
		var n := Node3D.new()
		var f := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(.11, .026)
		f.mesh = q
		f.rotation.y = PI / 2
		f.position = Vector3(0, .017, .64)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(.75, .70, .60) if i else Color(.6, .1, .07)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		f.material_override = m
		n.rotation.z = i * TAU / 3.
		n.add_child(f)
		add_child(n)
func partir(o: Vector3, d: Vector3, f: float) -> void:
	global_position = o
	v = d * lerpf(22., 72., f)
	orienter()
func orienter() -> void:
	if v.length() > .5: look_at(global_position + v, Vector3.UP if absf(v.normalized().y) < .98 else Vector3.RIGHT)
func finir() -> void:
	partie.fleches.erase(self)
	queue_free()
func _physics_process(dt: float) -> void:
	t += dt
	if plantee:
		if vib > 0.:
			vib = maxf(0., vib - dt * 2.4)
			transform.basis = base * Basis(Vector3.RIGHT, sin(t * 95.) * .035 * vib * vib)
		return
	v.y -= 9.8 * dt
	v *= 1. - .05 * dt
	var a := global_position
	var b := a + v * dt
	var sauf: Array[RID] = []
	if is_instance_valid(de): sauf.append(de.get_rid())
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1 | 2 | 4 | 8, sauf))
	if h.is_empty():
		global_position = b
		orienter()
		if t > 9.: finir()
		return
	var c: Object = h.collider
	global_position = h.position
	if c.has_meta("bete") or c is Joueur:
		Effets.gerbe(partie, h.position, h.normal, "sang", .7)
		Sons.jouer("chair", h.position, 0., .95, 45.)
		if partie.hote(): partie.degats(c, 38. * clampf(v.length() / 50., .35, 1.1), v.normalized(), h.position)
		finir()
		return
	var m := Effets.matiere_de(c)
	plantee = true
	vib = 1. if m == "bois" else .3
	base = transform.basis
	Sons.jouer({bois = "impact_fleche", pierre = "choc_pierre", metal = "choc_metal"}.get(m, "choc_mou"), h.position, 0. if m == "bois" else -5., 1., 45.)
	Effets.gerbe(partie, h.position, h.normal, m, .6)
	global_position += v.normalized() * (.05 if m == "bois" else .02 if m == "pierre" else .22)
