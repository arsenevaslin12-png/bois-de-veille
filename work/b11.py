from ed import ed
ed('scripts/encolure.gd',
('{cerf = [.83, .675, .37, .025], loup = [.30, .26, .20], renard = [.30, .26], sanglier = [.39, .17], lievre = [.36, .20]}','{cerf = [.40, .26, .14, .0], loup = [.30, .24, .12], renard = [.34, .10], sanglier = [.22, .08], lievre = [.34, .10]}\nconst FACE := {cerf = 1.02, loup = .95, renard = 1., sanglier = .80, lievre = .85} # inclinaison du chanfrein quand le museau est au sol'),
('		var mieux := -INF\n','		var mieux := -INF\n		var haut: Vector3 = (b.modele.global_transform.affine_inverse() * sk.global_transform).basis.inverse() * Vector3.UP\n		var plafond := haut.dot(sk.get_bone_global_rest(tete).origin)\n'),
('					if poids < .6: continue\n','					if poids < .6 or haut.dot(v[i]) > plafond: continue\n'),
('corr * calme * (.5 if k == 0 else .5 / maxf(1., os.size() - 1.))','corr * calme * (.6 if k == 0 else .4 / maxf(1., os.size() - 1.))'),
('* Basis(Vector3.RIGHT, -.16 * f[0] * (1. - f[f.size() - 1]) - .5 * coup))\n','''* Basis(Vector3.RIGHT, -.5 * coup))
	# Le chanfrein garde un angle naturel : le cou descend, la tête ne se replie pas sous le poitrail.
	var bas_: float = f[f.size() - 1] * calme
	if bas_ > .02:
		var g := sk.global_transform * sk.get_bone_global_pose(tete)
		var nez := b.global_basis.inverse() * (g * pointe - g.origin)
		var pente := atan2(-nez.y, Vector2(nez.x, nez.z).length() * signf(nez.z + .001))
		post._incliner(sk, tete, Basis(Vector3.RIGHT, clampf(float(FACE[b.espece]) - pente, -1.3, 1.) * bas_))
'''),
('		corr = clampf(corr + clampf(haut - .015, -.25, .25) * dt * 7., -.55, .55)\n','		corr = clampf(corr + clampf(haut - .015, -.25, .25) * dt * 7. / maxf(.4, float(b.S.l)), -.6, 1.15)\n'))
