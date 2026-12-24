class_name CameraCorps
extends RefCounted
## Ce que vit la caméra de poitrine : l'exposition en retard, le froid, la neige, les coups.
var choc := 0.
var gouttes := 0.
var sang := 0.
var _graine := 0.
var lumiere := -1.
var flou := 0.
var eclat := 0.
var cis := Vector2.ZERO
var _regard := Vector2.INF
var _ph := 0.
var _dedans := false

func taper(k: float) -> void: choc = maxf(choc, minf(k, 1.))
func eblouir() -> void: # la flamme brûle l'image, puis l'exposition met un moment à revenir
	eclat = 1.
	if lumiere > 0.: lumiere = minf(1.8, lumiere * 1.5 + .45)
func salir(k: float) -> void: gouttes = maxf(gouttes, minf(k, 1.))
func ensanglanter(k: float) -> void:
	if k > sang: _graine = randf() * 90.
	sang = maxf(sang, minf(k, 1.))
func vider() -> void:
	sang = 0.
	choc = 0.
	gouttes = 0.
	flou = 0.
	lumiere = -1.

func vivre(P: Partie, m: ShaderMaterial, dt: float) -> void:
	var j := P.moi
	choc = move_toward(choc, 0., dt * 1.5)
	if not j or not P.en_jeu:
		for k in ["choc", "froid", "gouttes", "buee", "parasites", "flou"]: m.set_shader_parameter(k, 0.)
		m.set_shader_parameter("expo", 1.)
		return
	var dedans := P.lieux.dedans(j.global_position) != ""
	var nuit := P.ciel.nuit()
	var reel := lerpf(1., .20, nuit) * (.46 if dedans else 1.) + (.10 if j.lampe_on else 0.)
	if lumiere < 0.: lumiere = reel
	lumiere = lerpf(lumiere, reel, 1. - exp(-dt * 1.15))
	if dedans != _dedans: flou = 1.
	_dedans = dedans
	flou = move_toward(flou, 0., dt * 1.9)
	eclat = move_toward(eclat, 0., dt * 13.)
	var e := j.cam.global_basis.get_euler()
	if _regard.is_finite() and dt > .001:
		var vr := Vector2(angle_difference(_regard.x, e.y), angle_difference(_regard.y, e.x)) / dt
		cis = cis.lerp(Vector2(clampf(vr.x * .020, -.085, .085), clampf(vr.y * .014, -.05, .05)), 1. - exp(-dt * 30.))
	_regard = Vector2(e.y, e.x)
	m.set_shader_parameter("cisaille", cis)
	m.set_shader_parameter("eclat", eclat)
	var glisse: bool = P.ski.chausse(j.id)
	var ep := P.monde.neige(j.global_position.x, j.global_position.z)
	if not dedans and ep > .15 and (j.court or (glisse and P.ski.vite > 6.)): gouttes = minf(.42, gouttes + dt * .030) if gouttes < .42 else gouttes
	gouttes = move_toward(gouttes, 0., dt * (.10 if dedans else .045 if gouttes < .3 else .26))
	_ph += dt * lerpf(4.6, 1.7, j.souffle)
	var bete := 0.
	if is_instance_valid(P.wendigo) and P.wendigo.visible: bete = (1. - smoothstep(5., 26., P.wendigo.global_position.distance_to(j.global_position))) * (.45 if Grottes.dans(j.global_position) else 1.)
	if P.prises.tient(j.id): bete *= .22 # au moment où il te tient, il faut voir
	m.set_shader_parameter("choc", choc)
	m.set_shader_parameter("expo", clampf(pow(reel / maxf(lumiere, .02), .70), .48, 2.6))
	m.set_shader_parameter("flou", sin(flou * PI) * .5 if flou > 0. else 0.)
	m.set_shader_parameter("froid", smoothstep(52., 8., j.chaleur))
	m.set_shader_parameter("gouttes", gouttes)
	sang = move_toward(sang, 0., dt * .17)
	m.set_shader_parameter("sang", sang)
	m.set_shader_parameter("graine", _graine)
	m.set_shader_parameter("buee", (1. - smoothstep(.10, .55, j.souffle)) * maxf(0., sin(_ph)))
	m.set_shader_parameter("parasites", bete * .55)
	m.set_shader_parameter("gain", clampf(nuit * (.5 if dedans else 1.) + (.25 if dedans else 0.), 0., 1.))
