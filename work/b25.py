from ed import ed
ed('scripts/humain.gd',('func ecrire() -> void:\n','''## La tige de la botte suit le mollet : au-delà d'un certain pli, c'est le talon qui se lève.
var chevilles := true
var _tige := {}
func _bottes() -> void:
	for n in ["l", "r"]:
		var f: int = id["foot_" + n]
		var c: int = id["calf_" + n]
		if not _tige.has(n):
			var g := sk.get_bone_global_rest(f)
			_tige[n] = g.basis.get_rotation_quaternion().inverse() * (g.origin - sk.get_bone_global_rest(c).origin).normalized()
		var mollet := (p[f] - p[c]).normalized()
		var tige: Vector3 = q[f] * (_tige[n] as Vector3)
		var a := tige.angle_to(mollet)
		if a < .34: continue
		figer()
		tourner("foot_" + n, Quaternion(tige.cross(mollet).normalized(), (a - .34) * .92))
func ecrire() -> void:
	if chevilles: _bottes()
'''))
ed('scripts/glisse_corps.gd',('	h.poings.l = 1.\n	h.poings.r = 1.\n	h.poser(0., dt)\n','	h.poings.l = 1.\n	h.poings.r = 1.\n	h.chevilles = false\n	h.poser(0., dt)\n'))
ed('scripts/ski.gd',('			corps.erase(j.id)\n			j.corps.rotation','			corps.erase(j.id)\n			j.corps.chevilles = true\n			j.corps.rotation'))
