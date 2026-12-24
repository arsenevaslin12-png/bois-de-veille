from ed import ed
ed('scripts/ski.gd',('''			tomber(j, avant - apres)
			break
''','''			tomber(j, avant - apres)
			return
	# Un rocher effleuré dévie les skis au lieu de les clouer sur place.
	for i in j.get_slide_collision_count():
		var nn := j.get_slide_collision(i).get_normal()
		if absf(nn.y) > .6: continue
		var nh := Vector3(nn.x, 0, nn.z).normalized()
		var face := f.dot(nh)
		if face > -.08: continue
		var t := f - nh * face
		if t.length() < .35: t = nh.cross(Vector3.UP) * (1. if f.dot(nh.cross(Vector3.UP)) >= 0. else -1.)
		t = (t.normalized() + nh * .22).normalized()
		cap = lerp_angle(cap, atan2(-t.x, -t.z), 1. - exp(-dt * 11.))
		var garde := maxf(avant * lerpf(.985, .90, -face), 1.1 if ok and av.y < -.2 else 0.)
		j.velocity = Vector3(t.x * garde, j.velocity.y, t.z * garde)
		j.global_position += nh * .015
		if avant > 3.: Sons.jouer("derape", o, -10., 1.1, 20.)
		break
'''))
