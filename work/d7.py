from ed import ed
ed('scripts/pelage.gd',('const COUCHES := 13\n','const COUCHES := [30, 12]     # de tout près, puis à quelques mètres\nconst SEUILS := [5.5, 19.]\n'),
('		if o.y < .07:','		if espece == "loup": l = lerpf(l, .012, smoothstep(.49, .56, o.z) * smoothstep(.70, .77, o.y))\n		if o.y < .07:'),
('	a[Mesh.ARRAY_COLOR] = null\n',''),
('''		var avant: ShaderMaterial
		var b := m.mesh.surface_get_material(0) as BaseMaterial3D
		for k in range(COUCHES, 0, -1):
			var s := ShaderMaterial.new()
			s.shader = load("res://ombres/pelage.gdshader")
			s.set_shader_parameter("couche", float(k) / COUCHES)
			s.set_shader_parameter("couleur", b.albedo_texture)
			s.set_shader_parameter("teinte", Vector3(b.albedo_color.r, b.albedo_color.g, b.albedo_color.b))
			s.set_shader_parameter("finesse", g[0])
			s.set_shader_parameter("raide", g[1])
			s.set_shader_parameter("pointe", g[2])
			s.next_pass = avant
			avant = s
		_mats[espece] = avant
	var f := MeshInstance3D.new()
	f.name = "Pelage"
	f.mesh = _peaux[espece]
	f.skin = m.skin
	f.material_override = _mats[espece]
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.visibility_range_end = 17.
	f.extra_cull_margin = .3
	m.get_parent().add_child(f)
	f.transform = m.transform
	f.skeleton = f.get_path_to(sk)
''','''		var b := m.mesh.surface_get_material(0) as BaseMaterial3D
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
'''))
ed('scripts/bete.gd',('		if m.name == "Pelage": continue\n','		if m.name.begins_with("Pelage"): continue\n'))
ed('scripts/encolure.gd',('m.name == "Pelage"','m.name.begins_with("Pelage")'))
s=open('../jeu/ombres/pelage.gdshader',encoding='utf8').read()
for a,b in [("uniform vec3 teinte=vec3(1.);","uniform vec3 teinte=vec3(1.); uniform float peinte=0.;"),("varying vec3 r; varying float lg;","varying vec3 r; varying float lg; varying vec3 vc;"),("r=CUSTOM0.xyz;lg=CUSTOM0.w;","r=CUSTOM0.xyz;lg=CUSTOM0.w;vc=mix(vec3(1.),COLOR.rgb,peinte);"),("texture(couleur,UV).rgb*teinte;","texture(couleur,UV).rgb*teinte*vc;"),("mix(.36,1.,smoothstep(0.,.75,couche))","mix(.46,1.10,smoothstep(0.,.75,couche))")]: assert s.count(a)==1,a; s=s.replace(a,b)
open('../jeu/ombres/pelage.gdshader','w',encoding='utf8',newline='\n').write(s)
