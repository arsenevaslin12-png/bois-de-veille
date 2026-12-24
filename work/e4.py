from ed import ed
p='../jeu/ombres/veille.gdshader'; s=open(p,encoding='utf8').read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:70]); s=s.replace(a,b)
r("uniform float gain=0.;     // bruit du capteur dans le noir","uniform float gain=0.;     // bruit du capteur dans le noir\nuniform vec2 cisaille=vec2(0.); // le capteur lit ligne par ligne : un coup de tête penche l'image\nuniform float eclat=0.;    // coup de feu en plein objectif")
r("	float casse=max(","	uv.x+=cisaille.x*(uv.y-.5)*teinte;\n	uv.y=.5+(uv.y-.5)*(1.+cisaille.y*teinte);\n	float casse=max(")
r("float k=.30*teinte;","float k=.46*teinte;")
r("float ca=teinte*.011*r2+choc*.012;","float ca=teinte*.017*r2+choc*.012;")
r("c+=halo*halo*.17*teinte;","c+=halo*halo*.26*teinte;\n		c+=eclat*(vec3(1.,.82,.52)*.42+halo*1.1);")
r("c*=1.-teinte*(.62*smoothstep(.50,1.06,r)+.10*smoothstep(.1,.6,r));","c*=1.-teinte*(.80*smoothstep(.52,1.02,r)+.12*smoothstep(.1,.6,r));")
open(p,'w',encoding='utf8',newline='\n').write(s)
ed('scripts/camera_corps.gd',('var flou := 0.\n','var flou := 0.\nvar eclat := 0.\nvar cis := Vector2.ZERO\nvar _regard := Vector2.INF\n'),
('func salir(k: float)','func eblouir() -> void: # la flamme brûle l\'image, puis l\'exposition met un moment à revenir\n	eclat = 1.\n	if lumiere > 0.: lumiere = minf(1.8, lumiere * 1.5 + .45)\nfunc salir(k: float)'),
('	flou = move_toward(flou, 0., dt * 1.9)\n','''	flou = move_toward(flou, 0., dt * 1.9)
	eclat = move_toward(eclat, 0., dt * 13.)
	var e := j.cam.global_basis.get_euler()
	if _regard.is_finite() and dt > .001:
		var vr := Vector2(angle_difference(_regard.x, e.y), angle_difference(_regard.y, e.x)) / dt
		cis = cis.lerp(Vector2(clampf(vr.x * .020, -.085, .085), clampf(vr.y * .014, -.05, .05)), 1. - exp(-dt * 30.))
	_regard = Vector2(e.y, e.x)
	m.set_shader_parameter("cisaille", cis)
	m.set_shader_parameter("eclat", eclat)
'''),
('exp(-dt * 1.5))','exp(-dt * 1.15))'),('.62), .55, 2.1))','.70), .48, 2.6))'))
ed('scripts/joueur.gd',
('var tenu: Node3D; var tenu_nom','var viseur := Vector2.ZERO # la caméra est sur la poitrine : la main vise, le buste suit\nvar tenu: Node3D; var tenu_nom'),
('rotation.y -= e.relative.x * k; pitch = clampf(pitch - e.relative.y * k, -1.45, 1.40);','rotation.y -= e.relative.x * k; var avant := pitch; pitch = clampf(pitch - e.relative.y * k, -1.45, 1.40); viseur += Vector2(-e.relative.x * k, pitch - avant);'),
('	var ph := corps.ph * TAU; var am := 0. if glisse','	viseur = (viseur * exp(-dt * lerpf(5.4, 15., armes.visee))).limit_length(.20) * (1. if partie.interface.teinte > .05 else 0.)\n	armes.rotation = Vector3(viseur.y, viseur.x, -viseur.x * .35); armes.position = Vector3(-viseur.x * .16, viseur.y * .12, 0.)\n	var ph := corps.ph * TAU; var am := 0. if glisse'),
('tete.rotation = Vector3(pitch + sin(ph * 2.) * .006 * am + armes.cr.x * .55 + fr, armes.cr.y * .4, cos(ph)','tete.rotation = Vector3(pitch - viseur.y + sin(ph * 2.) * .006 * am + armes.cr.x * .55 + fr, armes.cr.y * .4 - viseur.x, cos(ph)'),
('.34 if terre > 0. else 1.64;','.34 if terre > 0. else 1.53;'),
('	var b := cam.global_transform; partie.tir(','	var b := Transform3D(Basis.from_euler(Vector3(pitch + armes.cr.x * .55, rotation.y + armes.cr.y * .4, 0.)), cam.global_position); partie.tir('),
('		if n % 2 == 0: Sons.jouer("tissu"','		if local and not partie.ski.dehors: # le harnais encaisse chaque pas : un petit heurt sec, jamais un balancement\n			var k_ := (.55 if court else .24) * partie.interface.mouvement * clampf(partie.interface.teinte, 0., 1.)\n			armes.cv += Vector3(-.55, randf_range(-.25, .25), .75 if n % 2 else -.75) * k_\n		if n % 2 == 0: Sons.jouer("tissu"'))
ed('scripts/armes.gd',('eclair.light_energy = 14.; J.tirer("fusil", 1.); J.partie.veille.camera.taper(.42)','eclair.light_energy = 34.; J.tirer("fusil", 1.); J.partie.veille.camera.taper(.55); J.partie.veille.camera.eblouir()'),
('Effets.nuage(J.partie, bout, .30, Color(.75, .74, .72, .42), -global_transform.basis.z * 3.4, 12); Sons.jouer("fusil", null, 3.)','Effets.tir(J.partie, bout, -fusil.global_transform.basis.z.normalized(), fusil); Sons.jouer("fusil", null, 4.); _echo()'),
('func recharger() -> void:\n','func _echo() -> void: # la vallée répond deux fois\n	for q in [[.42, -17., .80], [.95, -24., .70]]:\n		await get_tree().create_timer(q[0]).timeout\n		if J.partie.en_jeu: Sons.jouer("fusil", null, q[1], q[2])\nfunc recharger() -> void:\n'),
('eclair.light_energy - dt * 190.','eclair.light_energy - dt * 420.'))
ed('scripts/partie.gd',('		Effets.nuage(self, o + d * .6, .3, Color(.75, .74, .72, .4), d * 3., 10)\n','		Effets.tir(self, o + d * .75 + Vector3.DOWN * .12, d, null)\n'),
('func pas_bete(o: Vector3, r: float, larg: float, lon: float, v: float, genre := "") -> void:\n','func pas_bete(o: Vector3, r: float, larg: float, lon: float, v: float, genre := "") -> void:\n	if monde.eau(o.x, o.z) > -1e8:\n		if genre != "wendigo" and moi and o.distance_to(moi.global_position) < 28.:\n			remous.toucher(o, clampf(.22 + larg * 2.4 + v * .03, .2, .8), Vector3(sin(r), 0., cos(r)) * v)\n			Sons.jouer(Sons.ou("pas_eau", "plouf"), o, -8., 1.1, 30.)\n		return\n'))
ed('scripts/effets.gd',('t.albedo_texture = Outils.rond(); t.roughness = 1.; t.proximity_fade_enabled = true; t.proximity_fade_distance = .3;','t.albedo_texture = load("res://tex/fumee.png"); t.roughness = 1.; t.proximity_fade_enabled = true; t.proximity_fade_distance = .45;'),
('m.angle_max = 360;','m.angle_max = 360; m.angular_velocity_min = -22.; m.angular_velocity_max = 22.;'),('q.size = Vector2(taille, taille) * 1.6;','q.size = Vector2(taille, taille) * 2.0;'),
('static func eclabousse(','''static var _feux: Array = []
static func _feu(tex: String) -> StandardMaterial3D:
	var t := StandardMaterial3D.new()
	t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	t.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	t.cull_mode = BaseMaterial3D.CULL_DISABLED
	t.albedo_texture = load(tex)
	t.albedo_color = Color(2.6, 2.1, 1.5)
	t.disable_fog = true
	return t
## Un coup de chevrotine : une langue de feu le temps d'une image, des grains de poudre qui brûlent, puis la fumée qui reste.
static func tir(p: Partie, o: Vector3, d: Vector3, arme: Node3D) -> void:
	if _feux.is_empty(): _feux = [_feu("res://tex/eclair.png")]
	var g := Node3D.new()
	(arme if arme else p).add_child(g)
	g.global_position = o
	g.global_basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < .95 else Vector3.RIGHT) * Basis(Vector3.BACK, randf() * TAU)
	for i in 4:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * (.36 if i == 0 else .20) * randf_range(.85, 1.25)
		if i > 0: q.size.x = randf_range(.62, .95)
		m.mesh = q
		m.material_override = _feux[0]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(m)
		if i > 0: # les langues partent dans l'axe du canon
			m.basis = Basis(Vector3.BACK, i * PI / 3.) * Basis(Vector3.UP, PI * .5)
			m.position = Vector3(0, 0, -q.size.x * .36)
	p.get_tree().create_timer(.045).timeout.connect(g.queue_free)
	var f := GPUParticles3D.new() # poudre encore rouge
	f.one_shot = true
	f.explosiveness = .96
	f.amount = 34
	f.lifetime = .42
	var m := ParticleProcessMaterial.new()
	m.direction = d
	m.spread = 13.
	m.initial_velocity_min = 5.
	m.initial_velocity_max = 21.
	m.damping_min = 14.
	m.damping_max = 30.
	m.gravity = Vector3(0, -3., 0)
	m.scale_min = .4
	m.scale_max = 1.4
	m.particle_flag_align_y = true
	var q := CapsuleMesh.new()
	q.radius = .0032
	q.height = .045
	q.radial_segments = 4
	q.rings = 1
	var t := StandardMaterial3D.new()
	t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	t.albedo_color = Color(3.4, 1.5, .45)
	q.material = t
	f.process_material = m
	f.draw_pass_1 = q
	f.emitting = true
	p.add_child(f)
	f.global_position = o
	f.finished.connect(f.queue_free)
	nuage(p, o + d * .25, .26, Color(.62, .61, .60, .46), d * 6.5, 16)
	nuage(p, o + d * .9, .55, Color(.58, .58, .58, .20), d * 2.6 + Vector3.UP * .25, 12)
	var sol_ := p.monde.sol(o.x, o.z)
	if o.y - sol_ < 1.9 and p.monde.neige(o.x, o.z) > .04 and not Grottes.dans(o): # le souffle balaie la poudreuse
		var ici := o + d * 1.3
		p.neige.kick(Vector3(ici.x, p.monde.sol(ici.x, ici.z) + .12, ici.z), d * 2.4 + Vector3.UP * 1.2, 26)
	for i in 3: # un filet de fumée sort encore du canon
		p.get_tree().create_timer(.25 + .32 * i).timeout.connect(func():
			if is_instance_valid(arme) and arme.is_inside_tree() and arme.is_visible_in_tree(): nuage(p, arme.global_transform * Vector3(0, .06, -.52), .07, Color(.70, .70, .70, .16), Vector3(0, .35, 0), 4))
static func eclabousse('''))
t=open('../jeu/outils/gros_plans.gd',encoding='utf8').read()
t+='''func tir() -> void: # vu par le joueur, avec le filtre
	P.set_process(true)
	P.moi.visible = true
	P.interface.visible = true
	P.moi.set_physics_process(true)
	for m in Outils.mailles(P.moi.armes): m.visible = not m.name.begins_with("PRISE")
	P.moi.cam.current = true
	P.moi.a_fusil = true
	P.moi.cartouches = 5
	for h in [16.2, 21.4]:
		e.heure(h)
		var S := clairiere(5)
		var d: Vector3 = S[1] - S[0]
		await e.placer(S[0], atan2(-d.x, -d.z), -.05)
		P.moi.armes.choisir("fusil")
		await e.attendre(1.5)
		P.moi.armes.tir_fusil()
		for i in 6:
			await e.get_tree().process_frame
			if i < 2: await RenderingServer.frame_post_draw
			var im := P.get_viewport().get_texture().get_image()
			im.save_png("%s/e-gp-tir-%d-%d.png" % [P.arg.sortie, int(h), i])
			if i > 1: await e.attendre(.07 * i)
func eau() -> void:
	e.heure(10.)
	var w := P.wendigo
	P.set_process(false)
	var l: Array = P.monde.c.ruisseau
	var a: Array = l[272]
	var b: Array = l[278]
	var o := Vector3(a[0], a[2], a[1])
	var d := ((Vector3(b[0], b[2], b[1]) - o) * Vector3(1, 0, 1)).normalized()
	var c := d.cross(Vector3.UP)
	for passe in 2:
		w.visible = true
		w.etat = "film"
		w.leve = 0. if passe == 0 else 1.
		w.vit = 6.5 if passe == 0 else 1.
		w.v = w.vit
		w.global_position = o - c * (5.5 if passe == 0 else 2.6)
		w.rotation.y = atan2(c.x, c.z)
		var ou := o + d * 4.6 + c * .4
		for i in 130:
			var h := P.monde.eau(w.global_position.x, w.global_position.z)
			w.veut_leve = w.leve
			w.bouger(1. / 60.)
			P.remous.actualiser(1. / 60.)
			viser(Vector3(ou.x, maxf(P.monde.sol(ou.x, ou.z), b[2]) + 1.5, ou.z), o + Vector3.UP * .5, 58.)
			await e.get_tree().process_frame
			if i % 16 == 15: await e.photo("gp-eau-%d-%02d" % [passe, i / 16])
	w.visible = false
'''
open('../jeu/outils/gros_plans.gd','w',encoding='utf8',newline='\n').write(t)
