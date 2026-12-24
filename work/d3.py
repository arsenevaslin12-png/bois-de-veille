from ed import ed
ed('scripts/wendigo_corps.gd',('''		if enfonce != vise:
			enfonce = vise
			modele.position.y = -vise
''','''		enfonce = vise
		modele.position.y = -vise
'''))
ed('scripts/humain.gd',('	if not sans: sk.set_bone_pose_scale(id.head, Vector3.ONE * (1. if oui else .001))\n','	if not sans: sk.set_bone_pose_scale(id.neck_01, Vector3.ONE * (1. if oui else .001))\n'))
ed('scripts/corps_pris.gd',('Vector3.DOWN * 1.36','Vector3.DOWN * 1.47'),
('				but = w.corps3d.bouche() + Vector3.UP * .12\n','				but = w.corps3d.bouche() + Vector3.UP * .22\n				o += (o - but).normalized() * .10 + Vector3.UP * .05 # le recul du cou\n'),
('	regard = regard.slerp(','	o += (regard * Vector3.FORWARD) * .07\n	regard = regard.slerp('))
ed('scripts/camera_corps.gd',('	m.set_shader_parameter("choc", choc)\n','	if P.prises.tient(j.id): bete *= .22 # au moment où il te tient, il faut voir\n	m.set_shader_parameter("choc", choc)\n'))
ed('scripts/effets.gd',('for i in int(9 * force):','for i in int(7 * force):'),('randf_range(.10, .42) * force, u * .8)','randf_range(.05, .26) * force, u * .8)'))
ed('outils/prises.gd',('					x.cible_p = x.global_position\n','''					if P.prises.tient(2) and P.prises.corps[2].phase == "vol": # ce que ferait la machine du copain
						var cp = P.prises.corps[2]
						var vv: Vector3 = cp.vol + Vector3.DOWN * 12.5 * cp.t
						x.cible_p = x.global_position + vv / 60.
						x.cible_p.y = maxf(x.cible_p.y, cp._sol(x.cible_p))
						x.global_position = x.cible_p
					else: x.cible_p = x.global_position
'''),('l * 3.4 + Vector3.UP * .6','l * (3.4 if g != "traine" else -3.4) + Vector3.UP * .9'))
