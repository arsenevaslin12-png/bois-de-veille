extends Node3D
## La forêt respire : des rafales passent d'un bout à l'autre, arbre après arbre, avec leur bruit.
## Les branches se déchargent de leur neige, l'air scintille par grand froid, et le passage
## de la bête secoue les arbres avant qu'on la voie. Rien n'est continu, rien n'est écrit à l'écran.
var p: Partie
var r := RandomNumberGenerator.new()
var attente := 14.
var front := -1e6      # position de la rafale le long de sa direction, en mètres
var sens := Vector2.RIGHT
var force := 0.
var vitesse := 13.
var souffle: AudioStreamPlayer3D
var decharge := 5.
var craque := 40.
var cristaux := GPUParticles3D.new()
var poudre: Array[GPUParticles3D] = []
var tour := 0
var secousse := 0.
var passes := {}
var dernier_paquet := -9999

func installer(partie: Partie) -> void:
	p = partie
	RenderingServer.global_shader_parameter_set("rafale", Vector4(1, 0, -1e6, 0))
	souffle = AudioStreamPlayer3D.new()
	souffle.max_distance = 120.
	souffle.unit_size = 16.
	add_child(souffle)
	for i in 14: poudre.append(_poudre())
	_cristaux()

func _poudre() -> GPUParticles3D: # une branche lâche sa neige : une masse, puis un voile qui dérive
	var n := GPUParticles3D.new()
	n.one_shot = true
	n.emitting = false
	n.amount = 170
	n.lifetime = 3.4
	n.explosiveness = .82
	n.visibility_aabb = AABB(Vector3(-6, -14, -6), Vector3(12, 16, 12))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(.95, .3, .95)
	m.direction = Vector3.DOWN
	m.spread = 25.
	m.initial_velocity_min = .2
	m.initial_velocity_max = 1.4
	m.gravity = Vector3(0, -2.6, 0)
	m.damping_min = .3
	m.damping_max = 1.6
	m.turbulence_enabled = true
	m.turbulence_noise_strength = .8
	m.scale_min = .25
	m.scale_max = 2.2
	var g := GradientTexture1D.new()
	var d := Gradient.new()
	d.set_color(0, Color(.93, .96, 1., .13))
	d.set_color(1, Color(.93, .96, 1., 0.))
	g.gradient = d
	m.color_ramp = g
	n.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * .20
	var t := StandardMaterial3D.new()
	t.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	t.albedo_texture = Outils.rond()
	t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	t.vertex_color_use_as_albedo = true
	t.roughness = 1.
	t.proximity_fade_enabled = true
	t.proximity_fade_distance = .4
	q.material = t
	n.draw_pass_1 = q
	add_child(n)
	return n

func _cristaux() -> void: # poussière de diamant : de la glace en suspension qui accroche le soleil
	cristaux.amount = 260
	cristaux.lifetime = 7.
	cristaux.preprocess = 7.
	cristaux.visibility_aabb = AABB(Vector3(-12, -6, -12), Vector3(24, 12, 24))
	cristaux.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(9, 3.2, 9)
	m.gravity = Vector3(0, -.05, 0)
	m.initial_velocity_min = .02
	m.initial_velocity_max = .16
	m.spread = 180.
	m.turbulence_enabled = true
	m.turbulence_noise_strength = .25
	cristaux.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * .011
	var s := ShaderMaterial.new()
	s.shader = Shader.new()
	s.shader.code = """shader_type spatial;render_mode unshaded,blend_add,cull_disabled,shadows_disabled;uniform float eclat=0.;varying float f;
void vertex(){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);float g=float(INSTANCE_ID)*12.9898;f=pow(max(0.,sin(TIME*(1.5+fract(g)*3.)+g)),14.);}
void fragment(){float d=length(UV-.5)*2.;ALBEDO=vec3(1.,.97,.90)*eclat*f*4.;ALPHA=smoothstep(1.,.1,d)*f*eclat;}"""
	q.material = s
	cristaux.draw_pass_1 = q
	add_child(cristaux)

func tomber(o: Vector3) -> void: # fait tomber la neige d'une branche
	var n := poudre[tour]
	tour = (tour + 1) % poudre.size()
	n.global_position = o
	n.restart()
	n.emitting = true
	var t := Time.get_ticks_msec()
	if t - dernier_paquet > 1700 and Sons.existe("neige_glisse"):
		dernier_paquet = t
		Sons.jouer("neige_glisse", o, -10., 1., 32.)

func _cime(a: Vector3) -> Vector3: # un point dans les branches, du côté de l'observateur
	var vers := Vector3(p.moi.global_position.x - a.x, 0, p.moi.global_position.z - a.y).normalized()
	return Vector3(a.x, p.monde.sol(a.x, a.y), a.y) + vers * r.randf_range(.8, 1.7) + Vector3.UP * r.randf_range(3.6, 7.)

func actualiser(dt: float) -> void:
	if not p.moi or Grottes.dans(p.moi.global_position):
		cristaux.visible = false
		return
	var o := p.moi.tete.global_position
	var air = p.vivants
	var nuit: float = p.ciel.nuit()
	# ---- rafales
	attente -= dt
	if attente <= 0.:
		attente = r.randf_range(38., 95.) * lerpf(1., .35, air.tempete)
		sens = Vector2(air.vent.x, air.vent.z).normalized().rotated(r.randfn(0., .25))
		vitesse = r.randf_range(10., 16.)
		force = r.randf_range(.55, 1.) * lerpf(1., 1.35, air.tempete)
		front = Vector2(o.x, o.z).dot(sens) - 95.
		passes.clear()
		if not p.silence and p.lieux.dedans(p.moi.global_position) == "":
			souffle.stream = Sons.moi.flux("vent_arbres") if Sons.moi else null
			souffle.volume_db = -16. + force * 6.
			souffle.pitch_scale = r.randf_range(.88, 1.06)
			if souffle.stream: souffle.play()
	if front > -1e5:
		front += vitesse * dt
		var ici := Vector2(o.x, o.z)
		var d := front - ici.dot(sens)
		RenderingServer.global_shader_parameter_set("rafale", Vector4(sens.x, sens.y, front, force))
		souffle.global_position = o + Vector3(sens.x, 0, sens.y) * clampf(d, -70., 70.) + Vector3.UP * 7.
		if d > -38. and d < 30.: # chaque arbre se décharge quand le front l'atteint
			for a in p.troncs(p.moi.global_position, 26.):
				if a.z < .10 or passes.has(a) or Vector2(a.x, a.y).dot(sens) > front: continue
				passes[a] = true
				if r.randf() < .48 * force: tomber(_cime(a))
		if d > 110.:
			front = -1e6
			RenderingServer.global_shader_parameter_set("rafale", Vector4(1, 0, -1e6, 0))
	# ---- une branche cède sous son propre poids
	decharge -= dt
	if decharge <= 0.:
		decharge = r.randf_range(7., 24.)
		var l := p.troncs(p.moi.global_position, 24.).filter(func(a): return a.z > .10 and Vector2(a.x - o.x, a.y - o.z).length() > 5.)
		if l.size():
			var a: Vector3 = l[r.randi() % l.size()]
			var c := _cime(a)
			tomber(c)
			if not p.silence: Sons.jouer("choc_mou", Vector3(c.x, p.monde.sol(c.x, c.z), c.z), -21., r.randf_range(.8, 1.2), 26.)
	# ---- le gel fait claquer un tronc au loin
	craque -= dt
	if craque <= 0.:
		craque = r.randf_range(55., 150.)
		if nuit > .35 and not p.silence:
			var a := r.randf() * TAU
			Sons.jouer("choc_tronc", o + Vector3(cos(a), .1, sin(a)) * r.randf_range(24., 55.), -9., r.randf_range(.7, .95), 90.)
	# ---- la bête : les arbres qu'elle frôle bougent avant elle
	secousse -= dt
	var w := p.wendigo
	if secousse <= 0. and w and w.visible and w.etat != "mort" and w.global_position.distance_to(o) < 48. and (w.v > 3. or absf(w.vitesse_montee) > .2):
		secousse = r.randf_range(.35, .9)
		for a in p.troncs(w.global_position, 2.6):
			if a.z > .09: tomber(_cime(a)); break
	# ---- cristaux dans le soleil, seulement par temps clair
	var h: float = p.ciel.heure
	var soleil := smoothstep(7.2, 8.6, h) * (1. - smoothstep(15.6, 17.2, h)) * (1. - float(air.tempete))
	cristaux.visible = soleil > .02 and p.lieux.dedans(p.moi.global_position) == ""
	if cristaux.visible:
		cristaux.global_position = o + Vector3.UP * .6
		(cristaux.draw_pass_1.surface_get_material(0) as ShaderMaterial).set_shader_parameter("eclat", soleil * .8)
