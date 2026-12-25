class_name Van
extends Node3D
## Le van de l'agence. Il monte les gardiens. Il redescend rarement avec eux.
## Chacun est assis dedans : la tête est libre, le corps ne l'est pas.
const OEIL := [Vector3(-.60, 1.79, .70), Vector3(-.10, 1.70, -.55), Vector3(.45, 1.70, -.60), Vector3(-.62, 1.70, -.70)]
const VITESSE := 4.7
var P: Partie
var pts := PackedVector3Array()
var cumul := PackedFloat32Array()
var s := 0.
var v := 0.
var chauffeur: Humain
var coureur: Humain
var arriere: Humain
var volant: Node3D
var roues := []
var main_: MeshInstance3D
var phares := []
var plafond: OmniLight3D
var affiche: MeshInstance3D
var regard := 0.             # 0 : la route. 1 : il nous regarde.
var course := {}             # {cote, avance, dist, v, t}
var moteur := AudioStreamPlayer3D.new()
var pneus := AudioStreamPlayer3D.new()
var _braque := 0.
var _cap := 0.
var _cap_av := INF
var _t := 0.
var _bosse := Vector3.ZERO

func installer(p: Partie) -> void:
	P = p
	name = "Van"
	var brut := []
	for q in P.monde.c.routes[0][1]: brut.append(Vector2(q[0], q[1]))
	for i in brut.size(): # la trace est lissée : un van ne prend pas les angles
		var m := Vector2.ZERO
		var n := 0
		for k in range(-6, 7):
			if i + k >= 0 and i + k < brut.size():
				m += brut[i + k]
				n += 1
		m /= n
		pts.append(Vector3(m.x, P.monde.sol(m.x, m.y), m.y))
		cumul.append(0. if i == 0 else cumul[i - 1] + Vector2(pts[i].x - pts[i - 1].x, pts[i].z - pts[i - 1].z).length())
	_construire()
	visible = false

func _mat(nom: String) -> Material:
	var m := StandardMaterial3D.new()
	var c := {varnish = [Color(.52, .53, .50), .42, .0], black_plastic = [Color(.028, .029, .031), .72, 0.], panel = [Color(.050, .050, .052), .80, 0.], sits_leather = [Color(.060, .058, .062), .88, 0.],
		interior = [Color(.20, .185, .165), .95, 0.], chrome = [Color(.55, .56, .57), .22, 1.], metal = [Color(.32, .33, .34), .38, .8], metal_dark = [Color(.05, .05, .05), .5, .7], wheel_rubber = [Color(.022, .022, .023), .93, 0.],
		brakes = [Color(.10, .09, .08), .7, .6], front_lamps = [Color(.9, .86, .7), .2, 0.], rearlights_white = [Color(.6, .6, .6), .3, 0.], brakelights_red = [Color(.28, .012, .010), .22, 0.], mirror_left = [Color(.62, .66, .70), .03, 1.], mirror_right = [Color(.62, .66, .70), .03, 1.]}
	var k: Array = c.get(nom.get_slice(".", 0), [Color(.3, .12, .02), .4, 0.])
	m.albedo_color = k[0]
	m.roughness = k[1]
	m.metallic = k[2]
	if nom.begins_with("glass"):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(.52, .58, .60, .07)
		m.roughness = .04
		m.metallic_specular = .6
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif nom.get_slice(".", 0) in ["varnish", "panel", "interior", "sits_leather", "black_plastic"]: # ni neuf ni propre
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * (1.3 if nom == "varnish" else 3.2)
		m.normal_enabled = true
		m.normal_texture = load("res://tex/%s_n.jpg" % ("laine" if nom in ["sits_leather", "interior"] else "granit" if ResourceLoader.exists("res://tex/granit_n.jpg") else "mur"))
		m.normal_scale = .55 if nom in ["sits_leather", "interior"] else .10
		var n := NoiseTexture2D.new()
		n.seamless = true
		n.width = 256
		n.height = 256
		n.noise = FastNoiseLite.new()
		n.noise.frequency = .012
		n.noise.fractal_octaves = 5
		var g := Gradient.new()
		g.set_color(0, Color(.80, .77, .72) if nom == "varnish" else Color(.60, .57, .53))
		g.set_color(1, Color(1.12, 1.12, 1.12))
		n.color_ramp = g
		m.albedo_texture = n
		if nom == "varnish":
			m.clearcoat_enabled = true
			m.clearcoat = .35
	return m

func _construire() -> void:
	var o := Outils.modele("van")
	add_child(o)
	var mats := {}
	for x in Outils.mailles(o):
		for i in x.mesh.get_surface_count():
			var nom: String = x.mesh.surface_get_material(i).resource_name
			if not mats.has(nom): mats[nom] = _mat(nom)
			x.set_surface_override_material(i, mats[nom])
		if x.name.begins_with("vitres"): x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if x.name.begins_with("volant"): volant = x
		if x.name.begins_with("roue"): roues.append(x)
	# le plancher et la cloison du fond : on ne voit pas la neige sous ses pieds
	var tole := Outils.pbr("", 1, Color(.055, .055, .058), .85)
	Outils.boite(self, Vector3(2.0, .04, 4.6), Vector3(0, .52, -.35), tole)
	Outils.boite(self, Vector3(1.96, 1.9, .03), Vector3(0, 1.5, -1.45), tole)
	var banc := Outils.boite(self, Vector3(1.8, .10, .42), Vector3(0, .98, -.72), Outils.pbr("laine", 2., Color(.10, .10, .12), .95))
	banc.name = "Banc"
	# ce qui traîne : le formulaire, le thermos, et un petit bois sculpté qui se balance
	var f := Outils.modele("inter_binder_notebook")
	add_child(f)
	f.position = Vector3(-.52, 1.44, 1.52)
	f.rotation.y = .3
	var th := Outils.modele("modified_thermos")
	add_child(th)
	th.position = Vector3(.10, 1.30, 1.18)
	th.scale = Vector3.ONE * .8
	affiche = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(.10, .024)
	affiche.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1., .42, .10)
	affiche.material_override = m
	add_child(affiche)
	affiche.position = Vector3(0, 1.505, 1.295)
	affiche.rotation = Vector3(-.12, PI, 0)
	# l'empreinte sur la vitre passager, invisible jusqu'au choc
	main_ = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(.27, .27)
	main_.mesh = qm
	var mm := StandardMaterial3D.new()
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_texture = load("res://tex/main_vitre.png")
	mm.roughness = .9
	mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	main_.material_override = mm
	add_child(main_)
	main_.position = Vector3(-.985, 1.70, .70)
	main_.rotation = Vector3(0, PI * .5, .16)
	main_.visible = false
	for x: float in [-.82, .82]:
		var l := SpotLight3D.new()
		l.position = Vector3(x, 1.20, 2.5)
		l.rotation = Vector3(-.10, PI, 0)
		l.spot_range = 34.
		l.spot_angle = 34.
		l.light_energy = 3.2
		l.light_color = Color(1., .93, .80)
		add_child(l)
		phares.append(l)
	plafond = OmniLight3D.new()
	plafond.position = Vector3(0, 1.62, 1.18)
	plafond.omni_range = 1.7
	plafond.light_energy = .16
	plafond.light_color = Color(1., .62, .35)
	add_child(plafond)
	chauffeur = _assis(Color(.075, .070, .060), 3)
	chauffeur.position = Vector3(.585, .62, .62)
	arriere = _assis(Color(.050, .078, .050), 1)
	arriere.position = Vector3(.42, .55, -.70)
	arriere.visible = false
	for a in [moteur, pneus]:
		add_child(a)
		a.position = Vector3(0, .9, 2.)
		a.max_distance = 90.
		a.add_to_group("sources_audio")

func _assis(veste: Color, variante: int) -> Humain:
	var h := Humain.new(Color.WHITE, Color(0, 0, 0, 0), variante)
	h.habiller(veste, Color(.045, .045, .050), Color.BLACK, false)
	h.chevilles = false
	add_child(h)
	return h
## Le même homme, sur la route puis au col : une chemise, pas de manteau.
static func homme() -> Humain:
	var h := Humain.new(Color(1.35, 1.30, 1.22), Color(0, 0, 0, 0), 2)
	h.name = "Paul"
	return h

func _pose_assis(h: Humain, dt: float, conduit: bool, vers: Vector3) -> void:
	h.poser(0., dt, "", 0., 0., false)
	var d := Vector3(0., .52, -.10) - h.p[h.id.pelvis]
	for i in range(h.id.pelvis, h.p.size()): h.p[i] += d
	h.figer()
	h.tourner("pelvis", Quaternion(Vector3.RIGHT, -.20))
	for c in ["l", "r"]:
		var g := 1. if c == "l" else -1.
		h.figer()
		h.deux_os("thigh_" + c, "calf_" + c, "foot_" + c, Vector3(.17 * g, .10, .62), Vector3(.10 * g, 1., .4))
	h.figer()
	h.poings.l = .85 if conduit else .3
	h.poings.r = .85 if conduit else .3
	if conduit: # à dix heures dix, et il corrige sans arrêt
		var m := h.to_local(volant.global_position)
		for c in ["l", "r"]:
			var g := 1. if c == "l" else -1.
			var a := g * .95 - _braque * .8
			var ou := m + Vector3(sin(a) * .185, cos(a) * .155, -.055 - cos(a) * .06)
			h.deux_os("upperarm_" + c, "lowerarm_" + c, "hand_" + c, ou, Vector3(.7 * g, -.8, -.2))
			h.figer()
	else:
		for c in ["l", "r"]:
			var g := 1. if c == "l" else -1.
			h.deux_os("upperarm_" + c, "lowerarm_" + c, "hand_" + c, Vector3(.13 * g, .74, .34), Vector3(.8 * g, -.6, -.3))
			h.figer()
	h.exterieur.suivre(h, vers, dt, .95)
	h.ecrire()

func lieu(x: float) -> Vector3:
	var i := clampi(cumul.bsearch(x) - 1, 0, pts.size() - 2)
	return pts[i].lerp(pts[i + 1], clampf((x - cumul[i]) / maxf(.01, cumul[i + 1] - cumul[i]), 0., 1.))
func sens(x: float) -> Vector3: return ((lieu(x + 1.6) - lieu(x - 1.6)) * Vector3(1, 0, 1)).normalized()
func arrivee() -> float: # le point de la route le plus proche de la gare
	var m := 0
	for i in pts.size(): if pts[i].distance_to(P.lieux.L.gare.p) < pts[m].distance_to(P.lieux.L.gare.p): m = i
	return cumul[m]

func partir(d: float) -> void:
	s = d
	v = VITESSE
	_t = 0.
	_cap_av = INF
	regard = 0.
	course = {}
	main_.visible = false
	visible = true
	for q in [[moteur, "motoneige", .52], [pneus, "glisse_longue", .55]]:
		q[0].stream = Sons.moi.flux(q[1])
		q[0].pitch_scale = q[2]
		q[0].play()
	_placer(0.)
func ranger() -> void:
	visible = false
	moteur.stop()
	pneus.stop()
	if is_instance_valid(coureur): coureur.queue_free()
	coureur = null

func rouler(veut: float, dt: float) -> void:
	_t += dt
	v = move_toward(v, veut, dt * (1.6 if veut > v else 2.4))
	s = minf(s + v * dt, cumul[-1] - 4.)
	_placer(dt)
	for q in [moteur, pneus]: if visible and not q.playing and q.stream: q.play()
	moteur.pitch_scale = .46 + v * .022 + .010 * sin(_t * 1.7)
	moteur.volume_db = -11.
	pneus.volume_db = lerpf(-60., -13., clampf(v / 4., 0., 1.))
	for r in roues: r.rotate_object_local(Vector3.RIGHT, v * dt / .37)
	volant.rotation.z = _braque * 1.6
	var oeil := P.moi.tete.global_position if P.moi else global_position
	var devant := chauffeur.to_global(Vector3(-.1, 1.2, 9.))
	_pose_assis(chauffeur, dt, true, chauffeur.global_basis.inverse() * (devant.lerp(oeil, smoothstep(0., 1., regard)) - chauffeur.global_position) if regard < .999 else chauffeur.global_basis.inverse() * (oeil - chauffeur.global_position))
	if arriere.visible: _pose_assis(arriere, dt, false, arriere.global_basis.inverse() * (chauffeur.global_position + Vector3.UP * 1.2 - arriere.global_position))
	_courir(dt)
func _placer(dt: float) -> void:
	var a := lieu(s + 1.9)
	var b := lieu(s - 1.9)
	for q in [a, b]: q.y = P.monde.sol(q.x, q.z)
	var f := (a - b).normalized()
	var o := (a + b) * .5
	var cote := Vector3.UP.cross(f).normalized()
	var g1 := P.monde.sol(o.x + cote.x * .9, o.z + cote.z * .9)
	var g2 := P.monde.sol(o.x - cote.x * .9, o.z - cote.z * .9)
	cote = (cote * 1.8 + Vector3.UP * clampf(g1 - g2, -.22, .22)).normalized()
	var haut := f.cross(cote).normalized()
	var c := atan2(f.x, f.z)
	if dt > 0.: _braque = lerpf(_braque, clampf(wrapf(atan2(sens(s + 5.).x, sens(s + 5.).z) - c, -PI, PI) * 1.6, -1., 1.) + .05 * sin(_t * 1.3), 1. - exp(-dt * 3.))
	var k := clampf(v / 4.5, 0., 1.)
	_bosse = Vector3(sin(_t * 9.1) + .6 * sin(_t * 15.7), sin(_t * 7.3) + .7 * sin(_t * 12.9 + 1.), sin(_t * 5.1)) * k
	var but := Transform3D(Basis(cote, haut, f).orthonormalized() * Basis.from_euler(Vector3(_bosse.x * .0032, 0, _bosse.y * .0048)), o + Vector3.UP * (.03 + _bosse.x * .007))
	global_transform = but if dt <= 0. else global_transform.interpolate_with(but, 1. - exp(-dt * 11.))
	_cap = global_rotation.y

## La tête du passager : la souris tourne le regard, le van emporte le reste.
func asseoir(j: Joueur, place: int, dt: float) -> void:
	var c := atan2(global_basis.z.x, global_basis.z.z) + PI
	if _cap_av == INF:
		j.rotation.y = c
		j.pitch = -.05
	else: j.rotation.y += wrapf(c - _cap_av, -PI, PI)
	_cap_av = c
	var e := clampf(wrapf(j.rotation.y - c, -PI, PI), -1.95, 1.95)
	j.rotation.y = c + e
	j.pitch = clampf(j.pitch, -.75, .55)
	var oeil := to_global(OEIL[place % 4] + Vector3(-.05 * sin(e), 0, .05 * cos(e)) + _bosse * .0035)
	j.tete.position = Vector3(0, 1.53, 0)
	j.tete.rotation = Vector3(j.pitch, 0, lerpf(j.tete.rotation.z, -global_rotation.z * cos(e) * .8, 1. - exp(-dt * 6.)))
	j.global_position = oeil - Vector3.UP * 1.53
	j.velocity = Vector3.ZERO

# ---------- Celui qui court
func lancer_course(avance: float, dist: float, vitesse: float) -> void:
	if not is_instance_valid(coureur):
		coureur = homme()
		P.add_child(coureur)
	course = {x = s + avance, dist = dist, v = vitesse, t = 0., pousse = 0.}
	coureur.visible = true
func arreter_course() -> void:
	course = {}
	if is_instance_valid(coureur): coureur.visible = false
func _courir(dt: float) -> void:
	if course.is_empty() or not is_instance_valid(coureur): return
	course.t += dt
	course.x += course.v * dt
	course.dist = maxf(1.75, course.dist - course.get("rentre", 0.) * dt)
	if course.get("loin", false): # il reste là où un trou entre les arbres le montre
		course.vu = float(course.get("vu", 0.)) - dt
		if course.vu <= 0.:
			course.vu = .35
			var oeil := to_global(OEIL[0])
			var mieux := -1.
			for av: float in [4., 7., 10., 13.]:
				var ff := sens(s + av).cross(Vector3.UP).normalized()
				for k: float in [18., 15.5, 13.5, 12.]:
					var z := lieu(s + av) + ff * k
					z.y = P.monde.sol(z.x, z.z) + 1.2
					if not P.derive._degage(oeil, z, z): continue
					var note := k * .10 - absf(k - course.dist) * .16 - absf(av - (course.x - s)) * .16 + 6.
					if note > mieux:
						mieux = note
						course.but = k
						course.dev = av
			course.net = mieux > 0.
		course.x += clampf(float(course.get("dev", 6.)) - (course.x - s), -1.6, 1.6) * dt
		course.dist = move_toward(course.dist, float(course.get("but", 16.)), dt * 3.2)
	var f := sens(course.x)
	var droite := f.cross(Vector3.UP).normalized()
	var q: Vector3 = lieu(course.x) + droite * float(course.dist) * float(course.get("signe", 1.))
	for a in P.troncs(q, 1.3): # il passe entre les troncs
		var e := Vector2(q.x - a.x, q.z - a.y)
		if e.length() < a.z + .55: q += Vector3(e.x, 0, e.y).normalized() * (a.z + .55 - e.length())
	var av := coureur.global_position
	q.y = P.monde.sol(q.x, q.z) + P.monde.neige(q.x, q.z) * .30
	if course.t > dt * 1.5: q = av.lerp(q, 1. - exp(-dt * 9.))
	coureur.global_position = q
	var d: Vector3 = (q - av) * Vector3(1, 0, 1)
	if course.get("fixe", false): # arrêté, il nous regarde arriver
		var z := global_position - q
		coureur.rotation.y = lerp_angle(coureur.rotation.y, atan2(z.x, z.z), 1. - exp(-dt * 4.))
	elif d.length() > .002 and course.t > .05: coureur.rotation.y = lerp_angle(coureur.rotation.y, atan2(d.x, d.z), 1. - exp(-dt * 8.))
	else: coureur.rotation.y = atan2(f.x, f.z)
	coureur.epaisseur = .12
	coureur.poser(clampf(d.length() / maxf(dt, .001), 0., 6.), dt, "", 0., .16)
	coureur.exterieur.suivre(coureur, coureur.global_basis.inverse() * (to_global(Vector3(-.6, 1.6, .7)) - q), dt, .55)
	if main_.visible and course.get("touche", 0.) > 0.: # la main reste collée tant qu'il tient l'allure
		coureur.figer()
		var bras := smoothstep(0., .12, float(course.touche)) * (1. - smoothstep(.55, .9, float(course.touche)))
		course.touche += dt
		var ou := coureur.to_local(to_global(main_.position + Vector3(-.02, 0, 0)))
		coureur.poings.l = 0.
		coureur.deux_os("upperarm_l", "lowerarm_l", "hand_l", coureur.p[coureur.id.hand_l].lerp(ou, bras), Vector3(.6, -.7, -.3))
	coureur.terrain(func(x: float, z: float) -> float: return P.monde.sol(x, z) + P.monde.neige(x, z) * .30)
	coureur.ecrire()
	if fmod(course.t, .31) < dt: P.neige.kick(q + Vector3.UP * .1, d.normalized() * -1.5 + Vector3.UP * 1.6, 7)
func frapper() -> void: # la paume, à plat, sur notre vitre
	main_.visible = true
	course.touche = .01
	Sons.jouer("tole", to_global(Vector3(-1., 1.7, .9)), 9., 1., 30.)
	Sons.jouer("impact_chair", to_global(Vector3(-1., 1.7, .9)), 2., 1.2, 30.)
	P.veille.camera.taper(.6)
