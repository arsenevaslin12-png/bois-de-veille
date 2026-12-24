class_name Gant
extends Node3D
## Une main gantée articulée. La prise de chaque objet a été fermée phalange par phalange
## jusqu'au contact (travail/mains). Ici on place la paume sur l'objet et on mélange les prises.
## Main au repos : doigts vers +Z, pouce vers +Y, paume vers +X. La gauche est son reflet.
const PRISES := { # point tenu et axe de l'objet, dans la main droite
	lampe = [Vector3(.0487, 0, .083), Vector3(0, .978, .208)],
	arc = [Vector3(.0457, 0, .083), Vector3(0, .970, .242)],
	pompe = [Vector3(.0517, 0, .087), Vector3(0, .766, .643)],
	crosse = [Vector3(.0477, 0, .082), Vector3(0, .961, .276)],
	corde = [Vector3(.0321, .0098, .0972), Vector3(0, 1, 0)],
	talkie = [Vector3(.0422, .006, .088), Vector3(0, .669, .743)],
	repos = [Vector3(.03, 0, .08), Vector3(0, 1, 0)],
}
static var _poses := {}
var gauche := false
var prise := ""
var sk: Skeleton3D
var manche: MeshInstance3D
var _bras := -1
var _coude := Vector3.BACK # direction de l'avant-bras voulue, dans le repère du parent

func _init(a_gauche: bool, drap: Color) -> void:
	gauche = a_gauche
	var m := Outils.modele("main")
	add_child(m)
	sk = m.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	if _poses.is_empty():
		for n in ap.get_animation_list():
			var a := ap.get_animation(n)
			var p := {}
			for i in a.get_track_count():
				if a.track_get_type(i) == Animation.TYPE_ROTATION_3D: p[String(a.track_get_path(i)).get_slice(":", 1)] = a.rotation_track_interpolate(i, 0.)
			_poses[n] = p
	ap.free()
	_bras = sk.find_bone("avant_bras")
	for x in Outils.mailles(m):
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if "Manche" in x.name: manche = x
		for i in x.mesh.get_surface_count():
			var b := x.mesh.surface_get_material(i) as BaseMaterial3D
			if b and "Drap" in b.resource_name:
				var d := ShaderMaterial.new()
				d.shader = load("res://ombres/manche.gdshader")
				d.set_shader_parameter("teinte", Vector3(drap.r, drap.g, drap.b))
				d.set_shader_parameter("pas", 6.2)
				x.set_surface_override_material(i, d)

## Ferme la main sur une prise. k mélange avec la main ouverte.
func fermer(n: String, k := 1.) -> void:
	prise = n
	var p: Dictionary = _poses[n]
	var r: Dictionary = _poses.repos
	for b in p:
		var i := sk.find_bone(b)
		if i >= 0: sk.set_bone_pose_rotation(i, p[b] if k >= 1. else (r.get(b, p[b]) as Quaternion).slerp(p[b], k))

## o : point tenu, axe : vers le pouce, doigts : sens du poignet vers les doigts,
## coude : du poignet vers le coude. Le tout dans le repère du parent.
func tenir(n: String, o: Vector3, axe: Vector3, doigts: Vector3, coude: Vector3) -> void:
	if prise != n: fermer(n)
	var g: Array = PRISES[n]
	var pt: Vector3 = g[0]
	var a: Vector3 = g[1]
	var miroir := Basis.from_scale(Vector3(-1, 1, 1))
	if gauche:
		pt = miroir * pt
		a = miroir * a
	var f := (Vector3.BACK - a * a.z).normalized()
	var A := axe.normalized()
	var F := (doigts - A * doigts.dot(A)).normalized()
	var b := Basis(A, F, A.cross(F)) * Basis(a, f, a.cross(f)).transposed()
	transform = Transform3D(b * miroir if gauche else b, o - b * pt)
	# Le poignet plie, la manche suit, sans jamais se casser.
	var d := (transform.basis.inverse() * coude).normalized()
	var q := Quaternion(Vector3.FORWARD, d)
	var ang := q.get_angle()
	if ang > 1.15: q = Quaternion.IDENTITY.slerp(q, 1.15 / ang)
	var rest := sk.get_bone_rest(_bras).basis.get_rotation_quaternion()
	var parent := sk.get_bone_global_rest(sk.get_bone_parent(_bras)).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(_bras, parent.inverse() * q * parent * rest)
