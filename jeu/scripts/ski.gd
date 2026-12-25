class_name Ski
extends Node3D
## Le ski de randonnée. La pente fait avancer, les carres font tourner, la vitesse se perd
## en freinant ou dans la neige profonde. On regarde là où on veut aller, les skis suivent.
## Personne ne calcule la glisse des autres : chacun la sienne, l'hôte attribue les paires.
const VMAX := 23.
var P: Partie
var paires := []           # {o, cap, qui, noeud}
var pieds := {}            # joueur -> noeud des deux skis
var cap := 0.
var vite := 0.
var en_air := 0.
var _pousse := 0.
var _appel := -9.
var haut_max := 0.
var _bruit := 0.
var _gerbe := 0.
var _trace := Vector3.INF
var chutes := 0
var freine := false
var grimpe := false
var corps := {}            # joueur -> GlisseCorps
var dehors := false        # on filme le joueur de l'extérieur
var _cam := Camera3D.new()
var _pivot := Vector3.INF
var _recul := 3.3
var _poudre := {}
var _vols := []            # skis et bâtons éjectés

func tombe(id: int) -> bool: return corps.has(id) and not corps[id].chute.is_empty()

func installer(p: Partie) -> void:
	P = p
	name = "Skis"
	_cam.near = .08
	_cam.far = 14000.
	add_child(_cam)

func vider() -> void:
	for q in paires: q.noeud.queue_free()
	for n in pieds.values(): n.queue_free()
	for n in _poudre.values(): n.queue_free()
	paires = []
	pieds = {}
	corps = {}
	_poudre = {}
	_vols = []
	dehors = false

## Une paire par joueur, plantées en rang devant le refuge.
func debut() -> void:
	vider()
	for i in maxi(1, P.joueurs.size()):
		var l: Dictionary = P.lieux.L.meules
		var porte: Vector3 = l.porte
		var dehors := porte - (l.dedans as Vector3)
		dehors.y = 0.
		dehors = dehors.normalized() if dehors.length() > .1 else Vector3.BACK
		var o: Vector3 = porte + dehors.cross(Vector3.UP) * (1.9 + i * .62) + dehors * .7
		_planter(Vector3(o.x, P.monde.sol(o.x, o.z), o.z), atan2(dehors.x, dehors.z))

func _planter(o: Vector3, c: float) -> void:
	var n := Node3D.new()
	add_child(n)
	for k in 2:
		n.add_child(Outils.modele("ski"))
		n.add_child(Outils.modele("baton"))
	paires.append({o = o, cap = c, qui = 0, noeud = n})
	_poser(paires.size() - 1)

## Au-delà de 50, le cap dit que la paire est tombée : elle gît à plat dans la neige.
func _poser(i: int) -> void:
	var q: Dictionary = paires[i]
	var n: Node3D = q.noeud
	n.visible = q.qui == 0
	var couche: bool = q.cap > 50.
	n.position = q.o + Vector3.UP * P.monde.neige(q.o.x, q.o.z) * .4
	n.rotation.y = 0. if couche else q.cap
	for k in 2:
		var s: Node3D = n.get_child(k * 2)
		var b: Node3D = n.get_child(k * 2 + 1)
		if not couche:
			s.transform = Transform3D(Basis.from_euler(Vector3(-PI * .5 + .10, 0, .05 * (1 - 2 * k))), Vector3(.10 * (2 * k - 1), .62, 0))
			b.transform = Transform3D(Basis.from_euler(Vector3(.10, 0, .10 * (2 * k - 1))), Vector3(.24 * (2 * k - 1), 1.02, .06))
			continue
		for m in 2:
			var a: float = q.cap + k * 2.1 + m * 1.3
			var o: Vector3 = q.o + Vector3(cos(a * 3.), 0, sin(a * 3.)) * (.35 + .55 * k + .3 * m)
			var g := pente(o)
			var nn := Vector3(-g.x, 1., -g.y).normalized()
			var f := Vector3(sin(a), 0, cos(a))
			f = (f - nn * f.dot(nn)).normalized()
			var base := Basis(nn.cross(f).normalized(), nn, f)
			var p := Vector3(o.x, P.monde.sol(o.x, o.z) + P.monde.neige(o.x, o.z) * .92, o.z)
			if m == 0: s.global_transform = Transform3D(base * Basis(Vector3.BACK, .5 * k), p)
			else: b.global_transform = Transform3D(base * Basis(Vector3.RIGHT, PI * .5), p + nn * .02 - f * .5)

func chausse(id: int) -> bool:
	for q in paires: if q.qui == id: return true
	return false

func actions(j: Joueur, aj: Callable) -> void:
	if chausse(j.id) or tombe(j.id) or j.rondins > 0 or j.porte != "": return
	for i in paires.size():
		if paires[i].qui == 0: aj.call(paires[i].o, 1.9, "Chausser les skis", "ski", [i], 1.1)

func demande(j: Joueur, i: int) -> void: # hôte
	if i < 0:
		for k in paires.size():
			if paires[k].qui == j.id:
				if i == -2: _tous(k, 0, j.global_position + Vector3(randf_range(-1.1, 1.1), 0, randf_range(-1.1, 1.1)), 100. + randf() * TAU)
				else: _tous(k, 0, j.global_position + j.global_transform.basis.x * .8, j.rotation.y + PI)
	elif i < paires.size() and paires[i].qui == 0 and not chausse(j.id) and paires[i].o.distance_to(j.global_position) < 4.: _tous(i, j.id, paires[i].o, paires[i].cap)

func _tous(i: int, qui: int, o: Vector3, c: float) -> void:
	if P.en_ligne(): _paire.rpc(i, qui, o, c)
	else: _paire(i, qui, o, c)

@rpc("authority", "call_local", "reliable")
func _paire(i: int, qui: int, o: Vector3, c: float) -> void:
	if i < 0 or i >= paires.size(): return
	var avant: int = paires[i].qui
	paires[i].qui = qui
	if qui == 0:
		paires[i].o = Vector3(o.x, P.monde.sol(o.x, o.z), o.z)
		paires[i].cap = c
	_poser(i)
	var id := qui if qui else avant
	if not P.joueurs.has(id): return
	var j: Joueur = P.joueurs[id]
	Sons.jouer("fixation", j.global_position, -5., 1., 14.)
	get_tree().create_timer(.62).timeout.connect(func(): if P.en_jeu: Sons.jouer("fixation", j.global_position, -7., .96, 14.))
	if qui:
		if not pieds.has(id):
			var n := Node3D.new()
			add_child(n)
			for k in 2:
				var s := Outils.modele("ski")
				s.name = "S%d" % k
				n.add_child(s)
			pieds[id] = n
			for k in 2: n.add_child(Outils.modele("baton"))
			var f := _neige_soulevee()
			add_child(f)
			_poudre[id] = f
		pieds[id].visible = true
		corps[id] = GlisseCorps.new()
		corps[id].S = self
		corps[id].cap = j.rotation.y
		if j.local:
			j.armes.choisir("lampe")
			cap = j.rotation.y
			vite = 0.
			en_air = 0.
			_trace = Vector3.INF
			j.accroupi = false
	elif pieds.has(id):
		pieds[id].visible = false
		_poudre[id].emitting = false
		if c > 50. and corps.has(id):
			var e: GlisseCorps = corps[id]
			for k in 2:
				_vols.append([paires[i].noeud.get_child(k * 2), e.skis[k], t_vol(), 0.])
				_vols.append([paires[i].noeud.get_child(k * 2 + 1), e.batons[k], t_vol(), 0.])
			for q in _vols: if q[3] == 0.: q.append(q[0].global_transform)

## Un joueur parti rend sa paire là où il était.
func oublier(id: int) -> void:
	for i in paires.size():
		if paires[i].qui == id:
			var j: Joueur = P.joueurs.get(id)
			_paire(i, 0, j.global_position if j else paires[i].o, 0.)
	if pieds.has(id):
		pieds[id].queue_free()
		pieds.erase(id)
		_poudre[id].queue_free()
		_poudre.erase(id)
	corps.erase(id)

static func t_vol() -> float: return randf_range(.75, 1.15)

func _neige_soulevee() -> GPUParticles3D:
	var f := GPUParticles3D.new()
	f.amount = 300
	f.lifetime = 1.25
	f.local_coords = false
	f.emitting = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(.16, .03, .5)
	m.direction = Vector3(0, .75, 1)
	m.spread = 26.
	m.initial_velocity_min = .7
	m.initial_velocity_max = 3.6
	m.turbulence_enabled = true
	m.turbulence_noise_strength = .7
	m.turbulence_noise_scale = 2.2
	m.turbulence_influence_min = .02
	m.turbulence_influence_max = .10
	m.gravity = Vector3(0, -3.4, 0)
	m.damping_min = 1.
	m.damping_max = 2.4
	m.scale_min = .30
	m.scale_max = 1.7
	var k := Curve.new()
	k.add_point(Vector2(0, .30))
	k.add_point(Vector2(1, 1.))
	var ct := CurveTexture.new()
	ct.curve = k
	m.scale_curve = ct
	var d := Gradient.new()
	d.set_color(0, Color(.93, .95, .98, .50))
	d.set_color(1, Color(.93, .95, .98, 0.))
	var g := GradientTexture1D.new()
	g.gradient = d
	m.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(.46, .46)
	var s := StandardMaterial3D.new()
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.vertex_color_use_as_albedo = true
	s.albedo_texture = Outils.rond()
	s.roughness = 1.
	q.material = s
	f.process_material = m
	f.draw_pass_1 = q
	return f

func pente(o: Vector3) -> Vector2:
	var m := P.monde
	return Vector2(m.sol(o.x + .7, o.z) - m.sol(o.x - .7, o.z), m.sol(o.x, o.z + .7) - m.sol(o.x, o.z - .7)) / 1.4

## Remplace la marche. av : x tourner, y avancer ou freiner.
func glisser(j: Joueur, av: Vector2, ok: bool, dt: float) -> void:
	var o := j.global_position
	var sol := j.is_on_floor() or o.y - P.monde.sol(o.x, o.z) < .10
	var g := pente(o)
	var ne := P.monde.neige(o.x, o.z)
	freine = av.y > .2 and sol
	grimpe = ok and av.y < -.2 and sol and vite < 2.6 and -(g.x * -sin(cap) + g.y * -cos(cap)) < -.10
	j.rotation.y -= av.x * dt * 1.25
	var ecart := wrapf(j.rotation.y - cap, -PI, PI)
	var vh := Vector3(j.velocity.x, 0, j.velocity.z)
	var taux := lerpf(2.8, 1.15, clampf(vh.length() / 15., 0., 1.)) * (1. if sol else .22)
	cap += clampf(ecart * 3.4, -taux, taux) * dt
	var f := Vector3(-sin(cap), 0, -cos(cap))
	var droit := vh.dot(f)
	var cote := vh - f * droit
	var descend := -(g.x * f.x + g.y * f.z)
	if sol:
		if en_air > .22: _reception(j, g, vh)
		en_air = 0.
		haut_max = 0.
		var mu := lerpf(.075, lerpf(.020, .046, smoothstep(.15, .42, ne)), smoothstep(.0, .06, ne)) # la neige tassée des sentiers freine un peu, elle ne cloue plus
		if P.lieux.dedans(o) != "": mu = 1.
		var train := (.0021 if j.accroupi else .0036) * droit * droit
		var a := 9.81 * descend / (1. + descend * descend)
		var frein := mu * 9.81 + train + (8.5 if av.y > .2 and droit > .4 else 0.)
		if absf(droit) < .35 and absf(a) < frein: droit = move_toward(droit, 0., dt * 3.)
		else: droit = droit + a * dt - signf(droit) * minf(frein * dt, absf(droit))
		# Les carres mordent : ce qui part de travers est freiné et soulève la neige.
		var travers := cote.length()
		cote = cote.move_toward(Vector3.ZERO, (15. if ne >= .05 else 30.) * dt)
		droit -= signf(droit) * minf(absf(droit), travers * .55 * dt)
		_pousse -= dt
		if ok and av.y < -.2 and _pousse <= 0. and j.souffle > .06:
			var fort := Input.is_physical_key_pressed(KEY_SHIFT) or P.auto_court
			if descend < -.10: # en montée, pas de canard
				droit = maxf(droit, 1.9 if fort else 1.35)
				_pousse = .46
				Sons.jouer("pas_neige", o, -13., .9, 18.)
			elif droit < (6.8 if fort else 4.6):
				droit += 1.75 if fort else 1.25
				_pousse = .74 if fort else .95
				if corps.has(j.id): corps[j.id].pousse = 0.
				j.souffle -= .035 if fort else .012
				Sons.jouer("choc_mou", o, -16., 1.5, 14.)
		if ok and av.y < -.2: droit = maxf(droit, minf(2.3, droit + 7. * dt)) # Z avance toujours
		elif ok and av.y > .2 and droit < .4: droit = maxf(-1.5, droit - 5. * dt) # S à l'arrêt : on recule pour se dégager
		droit = clampf(droit, -2.5, VMAX)
		_effets(j, travers, droit, av.y > .2, ne, dt)
		vh = f * droit + cote
		j.velocity = Vector3(vh.x, g.x * vh.x + g.y * vh.z, vh.z)
		if ok and Input.is_physical_key_pressed(KEY_SPACE) and j.souffle > .1:
			j.velocity.y += 3.6
			j.souffle -= .05
			_appel = P.t_jeu
	else:
		en_air += dt
		j.velocity.y -= 10.6 * dt # un rien plus léger que la réalité : on a le temps de se voir voler
		if en_air > .35 and en_air - dt <= .35: Sons.jouer("nylon", null, -9., 1.2)
		haut_max = maxf(haut_max, o.y - P.monde.sol(o.x, o.z))
	j.floor_snap_length = .42 if vh.length() < 5. or en_air < .02 and descend > .12 and vh.length() < 7. else 0.
	vite = vh.length()
	var avant := Vector2(j.velocity.x, j.velocity.z).length()
	j.move_and_slide()
	var apres := Vector2(j.velocity.x, j.velocity.z).length()
	for i in j.get_slide_collision_count():
		if absf(j.get_slide_collision(i).get_normal().y) < .45 and avant > 7. and avant - apres > 4.5:
			tomber(j, avant - apres)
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
		var garde := maxf(avant * lerpf(.985, .90, -face), 2.1 if ok and av.y < -.2 else 0.)
		j.velocity = Vector3(t.x * garde, j.velocity.y, t.z * garde)
		j.global_position += nh * .015
		if avant > 3.: Sons.jouer("derape", o, -10., 1.1, 20.)
		break

func _reception(j: Joueur, g: Vector2, vh: Vector3) -> void:
	var choc := absf(minf(0., j.velocity.y - (g.x * vh.x + g.y * vh.z)))
	var travers := absf(wrapf(atan2(-vh.x, -vh.z) - cap, -PI, PI)) if vh.length() > 5. else 0.
	# La poudreuse amortit : plus elle est profonde, plus on peut tomber de haut.
	var ne := P.monde.neige(j.global_position.x, j.global_position.z)
	if choc > lerpf(9.5, 13.5, smoothstep(.10, .35, ne)) or travers > 1.05: tomber(j, maxf(choc, vh.length() * .7))
	else:
		j.plonge_de(minf(choc * .13, 1.))
		if choc > 4.:
			Effets.nuage(P, j.global_position + Vector3.UP * .3, .5 + choc * .07, Color(.92, .95, 1., .26), vh * .25 + Vector3.UP * 1.2, 14)
			P.veille.camera.taper(minf(.7, choc * .07))
			P.veille.camera.salir(minf(.5, choc * .05))
		P.neige.kick(j.global_position + Vector3.UP * .2, Vector3.UP * 1.2 + vh * .2, int(6 + choc * 2.))
		Sons.jouer("croute", j.global_position, -9. + minf(choc, 9.), 1.1, 26.)

## Un tronc en face : on se le prend de plein fouet. Sinon, culbute.
func tomber(j: Joueur, choc: float) -> void:
	if tombe(j.id): return
	chutes += 1
	var o := j.global_position
	var genre := "roule"
	var c := cap
	var r := .25
	var pres := 1.25
	for q in P.troncs(o, 2.2):
		var d := Vector2(q[0] - o.x, q[1] - o.z)
		if d.length() - q[2] < pres:
			pres = d.length() - q[2]
			genre = "arbre"
			r = q[2]
			c = atan2(-d.x, -d.y)
			var pied := Vector2(q[0], q[1]) - d.normalized() * (r + .24)
			o = Vector3(pied.x, P.monde.sol(pied.x, pied.y), pied.y)
	if P.en_ligne(): _chute.rpc(j.id, genre, c, r, o)
	else: _chute(j.id, genre, c, r, o)
	j.blesser(clampf((choc - 4.) * 4., 3., 55.), "")
	P.demander("ski", [-2])

@rpc("any_peer", "call_local", "reliable")
func _chute(id: int, genre: String, c: float, r: float, o: Vector3) -> void:
	var qui := multiplayer.get_remote_sender_id()
	if qui != 0 and qui != id: return
	if not P.joueurs.has(id) or not corps.has(id): return
	var j: Joueur = P.joueurs[id]
	corps[id].lancer(genre, c, clampf(r, .08, .6))
	if genre == "arbre":
		j.global_position = o
		j.velocity = Vector3.ZERO
		Sons.jouer("choc_tronc", o + Vector3.UP, 2., .8, 45.)
		Sons.jouer("corps", o + Vector3.UP, 3., 1., 30.)
	else: Sons.jouer("corps", o, 3., 1., 30.)
	P.neige.kick(o + Vector3.UP * .4, Vector3.UP * 2., 26)
	if j.local:
		P.veille.camera.taper(1.)
		P.veille.camera.salir(.5)
		if not P.en_ligne() and genre == "arbre" and P.arg.is_empty(): # l'image se fige un souffle au moment du choc
			Engine.time_scale = .12
			get_tree().create_timer(.09, true, false, true).timeout.connect(func(): Engine.time_scale = 1.)

var _cogne := 0.
## À pied, en pleine course : le tronc arrête net et se secoue.
func cogner(j: Joueur, perdu: float) -> void:
	var o := j.global_position
	var t := Time.get_ticks_msec() * .001
	if perdu < 2.6 or t - _cogne < 1.5 or P.troncs(o, .95).is_empty(): return
	_cogne = t
	Sons.jouer("choc_tronc", o + Vector3.UP * 1.4, 0., .9, 40.)
	Sons.jouer("corps", o + Vector3.UP * 1.4, -2., 1.05, 20.)
	j.armes.cv += Vector3(4.2, randf_range(-1.5, 1.5), randf_range(-2., 2.))
	P.veille.camera.taper(.75)
	P.veille.camera.salir(.4)
	j.plonge_de(.8)
	var av := -j.global_transform.basis.z
	for k in 3: Effets.nuage(P, o + av * .5 + Vector3(randf_range(-1., 1.), randf_range(3.4, 5.), randf_range(-1., 1.)), .7, Color(.94, .96, .99, .55), Vector3(0, -2.4, 0), 10)
	if P.hote(): P.bruit(o, 26.)

func choc_arbre(o: Vector3, choc: float) -> void:
	if P.en_ligne(): _choc_arbre.rpc(o, choc)
	else: _choc_arbre(o, choc)
@rpc("any_peer", "call_local", "reliable")
func _choc_arbre(o: Vector3, choc: float) -> void:
	Sons.jouer("choc_tronc", o + Vector3.UP, clampf(choc - 4., 0., 6.), .8, 50.)
	Sons.jouer("impact_chair", o + Vector3.UP, 3., 1., 30.)
	for k in 4: Effets.nuage(P, o + Vector3(randf_range(-1.2, 1.2), randf_range(3., 5.5), randf_range(-1.2, 1.2)), .7, Color(.88, .91, .96, .34), Vector3(0, -2.4, 0), 11)

## Le corps finit sa course tout seul.
func choir(j: Joueur, dt: float) -> void:
	var e: GlisseCorps = corps[j.id]
	vite = 0.
	freine = false
	grimpe = false
	if e.chute.genre == "arbre": return
	var g := pente(j.global_position)
	var vh := Vector3(j.velocity.x, 0, j.velocity.z)
	vh -= Vector3(g.x, 0, g.y) * 3.5 * dt * (1. if e.chute.t < 1.4 else 0.)
	vh = vh.move_toward(Vector3.ZERO, dt * (4.5 if e.chute.t < 1.2 else 12.))
	j.velocity = Vector3(vh.x, minf(g.x * vh.x + g.y * vh.z, 0.) - 3. * dt, vh.z)
	j.floor_snap_length = .5
	j.move_and_slide()

## Ce que la chute fait à la neige et aux oreilles, au bon moment.
func _suites(j: Joueur, e: GlisseCorps) -> void:
	var T: float = e.chute.t
	var av := Vector3(-sin(e.chute.cap), 0, -cos(e.chute.cap))
	var o := j.global_position
	var quand := func(x: float) -> bool:
		if T < x or e.chute.bruits.has(x): return false
		e.chute.bruits.append(x)
		return true
	if e.chute.genre == "arbre":
		var tronc: Vector3 = o + av * (e.chute.r + .24)
		if quand.call(.10): # l'arbre se secoue et lâche sa neige
			for k in 5: Effets.nuage(P, tronc + Vector3(randf_range(-1.4, 1.4), randf_range(4.2, 6.5), randf_range(-1.4, 1.4)), .75, Color(.70, .72, .76, .34), Vector3(0, -2.6, 0), 12)
			Sons.jouer("branche", tronc + Vector3.UP * 4., -4., .8, 30.)
		if quand.call(1.12):
			P.neige.kick(o - av * .9 + Vector3.UP * .25, Vector3.UP * 1.7, 26)
			Effets.nuage(P, o - av * .9 + Vector3.UP * .2, .55, Color(.70, .72, .76, .26), Vector3(0, 1., 0), 9)
			Sons.jouer("corps", o, 1., 1., 30.)
			_empreinte(o - av * .1, o - av * 1.6)
		if quand.call(1.42): # le paquet de neige arrive sur la figure
			for k in 3: P.neige.kick(o - av * (.5 + .5 * k) + Vector3.UP * .5, Vector3(0, -1.5, 0), 22)
			Effets.nuage(P, o - av * 1.1 + Vector3.UP * .7, .7, Color(.70, .72, .76, .26), Vector3(0, -.6, 0), 12)
			Sons.jouer("corps", o, 4., .95, 35.)
			if j.local: P.veille.camera.salir(.6)
	else:
		for x: float in [.18, .45, .74, 1.02]:
			if quand.call(x):
				P.neige.kick(o + Vector3.UP * .2, Vector3.UP * 1.6 + j.velocity * .3, 24)
				Effets.nuage(P, o + Vector3.UP * .3, .6, Color(.70, .72, .76, .26), Vector3(0, .9, 0), 8)
				Sons.jouer("corps", o, -1., 1., 30.)
				_empreinte(o - av * .4, o + av * .4)
	if quand.call(2.7): Sons.jouer("tissu", o, -4., .9, 15.)
	if quand.call(3.4): Sons.jouer("pas_neige", o, -6., .85, 18.)

func _empreinte(a: Vector3, b: Vector3) -> void:
	P.neige.add_capsule(Vector3(a.x, P.monde.sol(a.x, a.z), a.z), Vector3(b.x, P.monde.sol(b.x, b.z), b.z), .26, .22, .24)

## Appelé par le joueur à la place de sa marche. Vrai tant que la glisse ou la chute mène le corps.
func animer(j: Joueur, dt: float) -> bool:
	var actif := j.vivant() and corps.has(j.id) and (chausse(j.id) or tombe(j.id))
	if j.local: _vue(j, actif)
	if not actif:
		if corps.has(j.id) and not chausse(j.id):
			corps.erase(j.id)
			j.corps.chevilles = true
			j.corps.rotation = Vector3(0, PI, 0)
		return false
	var e: GlisseCorps = corps[j.id]
	var chutait := tombe(j.id)
	if not j.local:
		if j.tenu: j.tenu.visible = false
		if j.hache_vue: j.hache_vue.hide()
	if chutait: _suites(j, e)
	e.poser(j, dt)
	if chutait and not tombe(j.id): # debout, un pas derrière l'endroit du choc
		var av := Vector3(-sin(e.cap), 0, -cos(e.cap))
		if j.local:
			j.global_position -= av * .57
			j.velocity = Vector3.ZERO
	if j.local and is_instance_valid(_cam): _filmer(j, dt)
	return true

func _vue(j: Joueur, oui: bool) -> void:
	if oui == dehors: return
	dehors = oui
	j.corps.vue_complete(oui)
	if oui:
		_pivot = Vector3.INF
		_cam.current = true
	elif _cam.current: j.cam.current = true

var _hausse := 0.
var _roule := 0.
func _libre(j: Joueur, b: Basis, loin: float) -> float:
	var c := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_pivot, _pivot + b.z * (loin + .5), 1, [j.get_rid()]))
	return loin if c.is_empty() else _pivot.distance_to(c.position) - .5

## Derrière et au-dessus. Elle suit sans secousse, évite les troncs et reste hors de la neige.
func _filmer(j: Joueur, dt: float) -> void:
	var o := j.global_position
	var but := o + Vector3.UP * (1.30 + P.monde.neige(o.x, o.z) * .8)
	if _pivot == Vector3.INF: _pivot = but
	var suit := _pivot.lerp(but, 1. - exp(-dt * 16.))
	suit.y = lerpf(_pivot.y, but.y, 1. - exp(-dt * 9.))
	_pivot = suit
	var chute := tombe(j.id)
	var yaw := j.rotation.y + (.62 if chute else 0.)
	var loin := 3.7 if chute else 3.05 + clampf(vite * .08, 0., 1.3)
	var tangage := clampf(-.33 + j.pitch * .85, -1.15, .40) - (.10 if chute else 0.)
	# En descente, la pente est dans le dos : la caméra passe au-dessus au lieu de coller à la nuque.
	var monte := 0.
	while monte < .75 and _libre(j, Basis.from_euler(Vector3(tangage - monte, yaw, 0.)), loin) < loin * .92: monte += .15
	_hausse = lerpf(_hausse, monte, 1. - exp(-dt * (5. if monte > _hausse else 1.6)))
	tangage = maxf(-1.25, tangage - _hausse)
	var b := Basis.from_euler(Vector3(tangage, yaw, 0.))
	if _cam.global_position.distance_to(_pivot) < 12. and chute: b = Basis(_cam.global_basis.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), 1. - exp(-dt * 3.)))
	var libre := maxf(1.9, _libre(j, b, loin))
	_recul = libre if libre < _recul else lerpf(_recul, libre, 1. - exp(-dt * 3.))
	var p := _pivot + b.z * _recul + Vector3.UP * .30
	p.y = maxf(p.y, P.monde.sol(p.x, p.z) + P.monde.neige(p.x, p.z) + .55)
	# Elle s'incline avec le virage, vibre avec la vitesse et plonge à la réception.
	var e: GlisseCorps = corps.get(j.id)
	if e and not chute:
		_roule = lerpf(_roule, clampf(e.pli * .20, -.13, .13), 1. - exp(-dt * 4.))
		var fort := clampf((vite - 6.) / 14., 0., 1.) * P.interface.mouvement
		var tt := Time.get_ticks_msec() * .001
		p += b.x * .012 * fort * sin(tt * 31.) + b.y * (.014 * fort * sin(tt * 43.) - .30 * e.amorti)
		b = b * Basis(Vector3.BACK, _roule + .004 * fort * sin(tt * 27.))
	else: _roule = lerpf(_roule, 0., 1. - exp(-dt * 4.))
	_cam.global_transform = Transform3D(b, p)
	_cam.fov = lerpf(_cam.fov, 66. + 11. * P.interface.teinte + clampf(vite * 1.15, 0., 22.), 1. - exp(-dt * 4.))

var _son: AudioStreamPlayer3D
func _glisse_continue(j: Joueur, derape: float) -> void:
	if not is_instance_valid(_son):
		_son = AudioStreamPlayer3D.new()
		_son.stream = Sons.moi.flux("glisse_longue")
		(_son.stream as AudioStreamMP3).loop = true
		_son.unit_size = 5.
		_son.max_distance = 30.
		_son.volume_db = -60.
		_son.add_to_group("sources_audio")
		add_child(_son)
		_son.play(randf() * 6.)
	_son.global_position = j.global_position
	_son.set_meta("vu", Time.get_ticks_msec())
	var fort := clampf(vite / 13., 0., 1.)
	_son.volume_db = lerpf(_son.volume_db, -60. if fort < .05 else lerpf(-26., -10., fort) + minf(derape * 1.4, 5.), .16)
	_son.pitch_scale = lerpf(_son.pitch_scale, .80 + .34 * fort - minf(derape * .03, .12), .12)

func _pli() -> float: return corps[P.moi.id].pli if P.moi and corps.has(P.moi.id) else 0.
func _effets(j: Joueur, travers: float, droit: float, frein: bool, ne: float, dt: float) -> void:
	var o := j.global_position
	_gerbe -= dt
	_bruit -= dt
	var derape := travers + (absf(droit) * .30 if frein else 0.)
	if derape > 1.1 and _gerbe <= 0. and ne > .05:
		_gerbe = .07
		var dir := j.velocity.normalized() * minf(vite * .35, 4.) + Vector3.UP * minf(derape * .5, 2.4)
		P.neige.kick(o + Vector3.UP * (ne + .05), dir, int(clampf(derape * 3., 4., 24.)))
	_glisse_continue(j, derape)
	if vite > 1.2 and _bruit <= 0.:
		_bruit = .34
		if P.hote(): P.bruit(o, 7. + vite)
	if _trace == Vector3.INF or o.distance_to(_trace) > .24:
		if _trace != Vector3.INF and ne > .03 and o.distance_to(_trace) < 2.:
			var r := Vector3(cos(cap), 0, -sin(cap))
			for k: float in [-1., 1.]:
				var a := _trace + r * .12 * k
				var b := o + r * .12 * k
				P.neige.add_capsule(Vector3(a.x, P.monde.sol(a.x, a.z), a.z), Vector3(b.x, P.monde.sol(b.x, b.z), b.z), .036 + minf(derape * .03, .16), minf(.10 + (.05 if k * _pli() > .05 else 0.), ne), minf(.10 + (.05 if k * _pli() > .05 else 0.), ne))
		_trace = o

func _process(dt: float) -> void:
	if is_instance_valid(_son) and (not P or not P.en_jeu or Time.get_ticks_msec() - int(_son.get_meta("vu", 0)) > 90): _son.volume_db = move_toward(_son.volume_db, -60., dt * 140.)
	if not P or not P.en_jeu: return
	for v in _vols:
		if not is_instance_valid(v[0]): continue
		v[3] = minf(1., v[3] + dt / v[2])
		var u: float = v[3]
		var a: Transform3D = v[1]
		var b: Transform3D = v[4]
		var o := a.origin.lerp(b.origin, u) + Vector3.UP * 4. * u * (1. - u) * 1.15
		var r := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u) * Quaternion(Vector3.RIGHT, TAU * (1. - u) * u * 2.)
		v[0].global_transform = Transform3D(Basis(r), o)
		if u >= 1.:
			v[0].global_transform = b
			P.neige.kick(b.origin, Vector3.UP, 6)
	_vols = _vols.filter(func(v): return v[3] < 1.)
	for id in pieds:
		if not pieds[id].visible or not corps.has(id): continue
		var e: GlisseCorps = corps[id]
		for k in 2:
			pieds[id].get_child(k).global_transform = e.skis[k]
			pieds[id].get_child(k + 2).global_transform = e.batons[k]
		var j: Joueur = P.joueurs.get(id)
		if not j: continue
		# La poudreuse vole derrière les carres.
		var f: GPUParticles3D = _poudre[id]
		var v := j.vitesse_sol()
		var o := j.global_position
		var fort := clampf((v - 2.5) / 11., 0., 1.) * .55 + absf(e.pli) * clampf(v / 7., 0., 1.) + absf(e.trav) * clampf(v / 4., 0., 1.)
		f.emitting = fort > .05 and e.air < .3 and P.monde.neige(o.x, o.z) > .06
		f.amount_ratio = clampf(fort, .08, 1.)
		f.global_transform = Transform3D(Basis(Vector3.UP, e.cap), e.skis[0].origin.lerp(e.skis[1].origin, .5) + Vector3(sin(e.cap), .04, cos(e.cap)) * .5)
