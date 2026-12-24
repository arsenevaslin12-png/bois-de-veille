from ed import ed
P='m.set_shader_parameter("dentelle",load("res://tex/croute.png"))\n'
ed('scripts/monde.gd',('	m.set_shader_parameter("vague",tx("neige_n"))\n','	m.set_shader_parameter("vague",tx("neige_n"))\n	m.set_shader_parameter("dentelle",load("res://tex/croute.png"))\n	m.set_shader_parameter("cristaux",load("res://tex/grains.png"))\n'))
ed('scripts/eaux.gd',('	m.set_shader_parameter("relief",Monde.tx("neige_n"))\n','	m.set_shader_parameter("relief",Monde.tx("neige_n"))\n	m.set_shader_parameter("dentelle",load("res://tex/croute.png"))\n	m.set_shader_parameter("cristaux",load("res://tex/grains.png"))\n'))
ed('scripts/ski.gd',
('	f.amount = 130\n	f.lifetime = .95\n','	f.amount = 300\n	f.lifetime = 1.25\n'),
('	m.initial_velocity_max = 2.4\n','	m.initial_velocity_max = 3.6\n	m.turbulence_enabled = true\n	m.turbulence_noise_strength = .7\n	m.turbulence_noise_scale = 2.2\n	m.turbulence_influence_min = .02\n	m.turbulence_influence_max = .10\n'),
('	m.scale_min = .35\n	m.scale_max = 1.25\n','	m.scale_min = .30\n	m.scale_max = 1.7\n'),
('.058 + minf(derape * .03, .16), minf(.13, ne), minf(.13, ne))','.036 + minf(derape * .03, .16), minf(.10 + (.05 if k * _pli() > .05 else 0.), ne), minf(.10 + (.05 if k * _pli() > .05 else 0.), ne))'),
('func _effets(j: Joueur','func _pli() -> float: return corps[P.moi.id].pli if P.moi and corps.has(P.moi.id) else 0.\nfunc _effets(j: Joueur'),
('	_cam.global_transform = Transform3D(b, p)\n','''	# Elle s'incline avec le virage, vibre avec la vitesse et plonge à la réception.
	var e: GlisseCorps = corps.get(j.id)
	if e and not chute:
		_roule = lerpf(_roule, clampf(e.pli * .20, -.13, .13), 1. - exp(-dt * 4.))
		var fort := clampf((vite - 6.) / 14., 0., 1.) * P.interface.mouvement
		var tt := Time.get_ticks_msec() * .001
		p += b.x * .012 * fort * sin(tt * 31.) + b.y * (.014 * fort * sin(tt * 43.) - .30 * e.amorti)
		b = b * Basis(Vector3.BACK, _roule + .004 * fort * sin(tt * 27.))
	else: _roule = lerpf(_roule, 0., 1. - exp(-dt * 4.))
	_cam.global_transform = Transform3D(b, p)
'''),
('var _hausse := 0.\n','var _hausse := 0.\nvar _roule := 0.\n'),
('clampf(vite * .9, 0., 15.)','clampf(vite * 1.15, 0., 22.)'),
('int(clampf(derape * 2.2, 3., 14.))','int(clampf(derape * 3., 4., 24.))'))
