extends RefCounted
## Le corps d'un homme qu'on malmène : pendu, tiré, jeté, à terre, puis debout. Tout est calculé, rien n'est figé.
var P: Partie
var S: Prises
var j: Joueur
var genre := ""
var phase := "pris"      # pris, vol, gisant, releve
var t := 0.
var fini := false
var bas := 0.            # inclinaison vers le sol, 0 debout, 1 à plat ventre
var vbas := 0.
var vol := Vector3.ZERO
var attache := 0.
var bal := Vector2.ZERO  # balancement des jambes
var vbal := Vector2.ZERO
var avant := Vector3.INF
var bout := Vector3.INF   # la tête, au bout du fléau
var bout_v := Vector3.ZERO
var va := Vector3.ZERO
var regard := Quaternion.IDENTITY
var cogne := false
var pose := false
var ph := randf() * 9.
var torche: SpotLight3D  # la lampe pend au poignet, elle éclaire ce qu'elle peut
func prendre(s: Prises, joueur: Joueur, g: String) -> void:
	S = s
	P = s.P
	j = joueur
	genre = g
	if j.local:
		j.corps.vue_complete(true)
		j.corps.montrer_tete(false)
		regard = j.tete.global_basis.get_rotation_quaternion()
func eteindre() -> void:
	if is_instance_valid(torche): torche.queue_free()
func liberer() -> void:
	if phase == "releve": return
	phase = "releve" if j.vivant() else "gisant"
	t = 0.
func lancer(v: Vector3) -> void:
	phase = "vol"
	t = 0.
	vol = v
	j.velocity = v
func tete_monde() -> Vector3: return j.corps.os_monde("head")
func main_monde(c: String) -> Vector3: return j.corps.os_monde("hand_" + c)
func bassin_monde() -> Vector3: return j.corps.os_monde("pelvis")
func _sol(o: Vector3) -> float: return P.monde.sol(o.x, o.z) + (P.monde.neige(o.x, o.z) * .42 if not Grottes.dans(o) else 0.)

## Déplacement : chez la victime comme chez les témoins, la prise commande.
func piloter(dt: float) -> void:
	t += dt * (float(S.VIF.get(genre, 1.)) if phase == "pris" else 1.)
	var w := P.wendigo
	var c := w.corps3d
	match phase:
		"pris":
			if genre in ["empoigne", "arrache", "croque"]:
				var g := w.global_transform
				var milieu: Vector3 = g * (c.p[c.id.mainG] if genre == "arrache" else c.p[c.id.mainG].lerp(c.p[c.id.mainD], .5))
				if genre == "arrache": milieu += w.global_basis.x * -.21
				var but := milieu + Vector3.DOWN * 1.47 + w.global_basis.z.normalized() * .05
				attache = smoothstep(.12, .34, t)
				j.global_position = j.global_position.lerp(but, attache if t < .4 else 1.)
				j.rotation.y = lerp_angle(j.rotation.y, w.rotation.y, 1. - exp(-dt * 12.)) # face à elle
			elif genre == "fracasse": # pendu par les chevilles : le corps suit, en retard, comme un fléau
				var m: Vector3 = (w.global_transform * c.p[c.id.mainG]).lerp(w.global_transform * c.p[c.id.mainD], .5)
				if not bout.is_finite():
					bout = tete_monde()
					bout_v = Vector3.ZERO
				var n := maxi(1, ceili(dt / .006))
				for i in n:
					var h_ := dt / n
					bout_v += Vector3.DOWN * 9.8 * h_
					bout_v *= 1. - .7 * h_
					var avant_ := bout
					bout += bout_v * h_
					var lien := bout - m
					bout = m + lien.normalized() * 1.62
					var bas_ := _sol(bout) + .14
					if bout.y < bas_:
						bout.y = bas_
						bout_v *= .3
					bout_v = bout_v.lerp((bout - avant_) / h_, .86)
				attache = smoothstep(.10, .24, t)
				j.global_position = j.global_position.lerp(m, attache)
				j.rotation.y = lerp_angle(j.rotation.y, w.rotation.y + PI, 1. - exp(-dt * 12.))
			elif genre == "ecartele":
				attache = smoothstep(.12, .30, t)
				j.global_position = j.global_position.lerp(w.global_transform * c.p[c.id.mainG], attache)
				j.rotation.y = w.rotation.y
			elif genre == "traine":
				var m: Vector3 = w.global_transform * c.p[c.id.mainD]
				var arriere := j.global_position - m
				arriere.y = 0.
				arriere = arriere.normalized() if arriere.length() > .1 else -w.global_basis.z.normalized()
				var o := m + arriere * .52
				o.y = _sol(o)
				j.global_position = o
				j.rotation.y = lerp_angle(j.rotation.y, atan2(arriere.x, arriere.z), 1. - exp(-dt * 7.))
			j.velocity = Vector3.ZERO
		"vol":
			if j.local:
				j.velocity.y -= 12.5 * dt
				var elan := j.velocity
				j.floor_snap_length = 0.
				j.move_and_slide()
				for i in j.get_slide_collision_count():
					var n := j.get_slide_collision(i).get_normal()
					var choc := maxf(0., -elan.dot(n))
					if choc > 3.6:
						if absf(n.y) < .5: _cogner(choc)
						elif t > .15: _atterrir(choc)
			else: j.global_position = j.global_position.lerp(j.cible_p, 1. - exp(-dt * 14.))
			var haut := j.global_position.y - _sol(j.global_position)
			if t > .22 and (j.is_on_floor() if j.local else haut < .25) or t > 2.6: _toucher_terre()
		"gisant":
			if j.local:
				j.velocity = j.velocity.move_toward(Vector3(0, -3., 0), dt * 15.)
				j.floor_snap_length = .5
				j.move_and_slide()
			if t > 1.15 and j.vivant():
				phase = "releve"
				t = 0.
			elif t > 1.6: fini = not j.mort # à terre : on rend la main au jeu, qui attend les copains
		"releve":
			if j.local:
				j.velocity = Vector3(0, -2., 0)
				j.move_and_slide()
			if t > 1.05: fini = true

func _cogner(choc: float) -> void:
	if cogne: return
	cogne = true
	j.velocity *= .15
	j.invul = 0.
	j.blesser(clampf(choc * 2.1, 6., 26.), "")
	P.ski.choc_arbre(j.global_position, choc)

func _atterrir(choc: float) -> void:
	if pose: return
	pose = true
	j.invul = 0.
	j.blesser(clampf((choc - 2.) * 2.2, 3., 18.), "")

func _toucher_terre() -> void:
	phase = "gisant"
	t = 0.
	var o := j.global_position
	P.neige.kick(o + Vector3.UP * .2, Vector3.UP * 2.2 + vol * .15, 34)
	Effets.nuage(P, o + Vector3.UP * .3, .7, Color(.90, .93, .97, .22), Vector3.UP * .8 + vol * .1, 12)
	Sons.jouer("corps", o, 4., 1., 40.)
	var axe := Vector3(vol.x, 0., vol.z).normalized()
	for i in 5: P.neige.add_footprint(Vector3(o.x, P.monde.sol(o.x, o.z), o.z) + axe * .3 * (i - 2), atan2(vol.x, vol.z), .24, .26, .18)
	if j.local:
		P.veille.camera.taper(1.)
		P.veille.camera.salir(.8)

# ---------- La pose
func animer(dt: float) -> void:
	var h := j.corps
	ph += dt
	h.chevilles = false
	h.poings.l = .3
	h.poings.r = .3
	h.poser(0., dt, "", 0., 0., false)
	var o := j.global_position
	if avant.is_finite() and dt > 0.: # les jambes traînent derrière le mouvement
		var v := (o - avant) / dt
		if v.length() < 25.:
			var a := j.global_basis.inverse() * ((v - va) / dt).limit_length(60.)
			var pas := minf(dt, .03)
			vbal += (Vector2(-a.x, a.z) * .05 - bal * 26. - vbal * 3.4) * pas
			bal = (bal + vbal * pas).limit_length(.85)
			va = v
	avant = o
	match phase:
		"pris":
			if genre in ["empoigne", "arrache", "croque"]: _pendu(h)
			elif genre == "fracasse": _fleau(h)
			elif genre == "ecartele": _travers(h)
			elif genre == "traine": _traine(h)
			else: _enlise(h)
		"vol": _vole(h)
		"gisant": _au_sol(h, dt, false)
		"releve": _releve(h)
	h.ecrire()
	if j.local: _voir(h, dt)

func _bras(h: Humain, c: String, but: Vector3, coude: Vector3) -> void:
	if c == "l" and S.manque.has(j.id): return
	h.deux_os("upperarm_" + c, "lowerarm_" + c, "hand_" + c, but, coude.normalized())
	h.figer()
func _jambe(h: Humain, c: String, but: Vector3, genou: Vector3) -> void:
	h.deux_os("thigh_" + c, "calf_" + c, "foot_" + c, but, genou.normalized())
	h.figer()

func _pendu(h: Humain) -> void:
	h.position = Vector3.ZERO
	h.rotation = Vector3(-bal.y * .5, PI, bal.x * .5)
	h.force_update_transform()
	var k := attache
	var force := 1. - smoothstep(1.5, 2.3, t) * .5
	if genre == "croque": force *= 1. - smoothstep(1.46, 1.7, t)
	for i in 2: # les jambes battent l'air
		var c: String = ["l", "r"][i]
		var s := 1. - 2. * i
		var b := sin(ph * 9.5 + i * 2.4) * force
		var pied := h.p[h.id.pelvis] + Vector3(.13 * s + bal.x * .4, -.74 - .06 * b, .10 + .30 * b - bal.y * .5)
		_jambe(h, c, h.p[h.id["foot_" + c]].lerp(pied, k), Vector3(.15 * s, .1, 1.))
	var w := P.wendigo
	var inv := h.sk.global_transform.affine_inverse()
	for i in 2: # il s'agrippe aux poignets qui le tiennent
		var c: String = ["l", "r"][i]
		var m: Vector3 = inv * (w.global_transform * w.corps3d.p[w.corps3d.id["mainD" if c == "l" else "mainG"]])
		if genre == "arrache" and c == "l": _bras(h, "l", h.p[h.id.hand_l].lerp(m, k), Vector3.DOWN) # le bras tendu, tiré
		elif force > .3: _bras(h, c, h.p[h.id["hand_" + c]].lerp(m + Vector3(0, .03, 0), k), Vector3.DOWN + Vector3(1. - 2. * i, 0, 0))
	h.tourner("head", Quaternion(Vector3.RIGHT, -.35 * k * force + .6 * (1. - force)) * Quaternion(Vector3.UP, .25 * sin(ph * 6.) * force))

var prof := 0.
var roule := false
var tours := 0.
var ancres := {}
func _profondeur() -> float: # combien de lui est déjà sous la neige
	if not S.cours.has(j.id): return prof
	var c: Dictionary = S.cours[j.id]
	var x := .50 * smoothstep(0., .10, c.t)
	var plus := [.21, .17, .05, .05]
	for i in 4: x += plus[i] * smoothstep(0., .11, c.t - S.SECOUSSES[i])
	x -= minf(float(c.effort), 1.) * .30
	if c.suite == "dessous":
		var u: float = c.t - c.t_suite
		x += .26 * smoothstep(0., .07, u) + 1.6 * smoothstep(.40, .54, u) # il part en deux fois
	return x

func _enlise(h: Humain) -> void:
	# Planté dans la neige. Les mains s'appuient sur la croûte et restent où elles sont quand le corps descend.
	prof = _profondeur()
	var c: Dictionary = S.cours.get(j.id, {t = 9., suite = "", effort = 0.})
	var tt: float = c.t
	var peur := smoothstep(.20, .45, tt)
	var fort := 1. if c.suite == "dessous" else 0.
	for i in 4: fort = maxf(fort, exp(-absf(tt - S.SECOUSSES[i] - .06) * 6.))
	h.position = Vector3(0, -prof, 0)
	h.rotation = Vector3(.16 + .16 * peur + .10 * sin(ph * 2.1) + .20 * fort, PI, .07 * sin(ph * 1.7) + .10 * sin(ph * 9.) * fort)
	h.force_update_transform()
	h.figer()
	var inv := h.sk.global_transform.affine_inverse()
	var f := -j.global_basis.z.normalized()
	var d := j.global_basis.x.normalized()
	for i in 2:
		var s := 1. - 2. * i
		var n: String = ["l", "r"][i]
		var o := j.global_position + f * .40 - d * .40 * s
		o.y = P.monde.sol(o.x, o.z) + P.monde.neige(o.x, o.z) * .86 + .03
		var libre := o
		if i == 1 and fmod(tt, 1.1) < .42: # une main se tend vers quelqu'un
			libre = j.global_position + f * .62 + d * .22 + Vector3.UP * (1.50 - prof + .06 * sin(ph * 14.))
			ancres[n] = o
		else: # il griffe : la main accroche, traîne vers lui, repart plus loin
			var cycle := fmod(tt * (1.1 + peur * .9) + i * .5, 1.)
			var loin := f * lerpf(.34, -.10, smoothstep(.15, .95, cycle)) * (.4 + peur)
			libre = o + loin + Vector3.UP * .14 * sin(clampf(cycle / .18, 0., 1.) * PI) * peur
			ancres[n] = libre
		var but: Vector3 = inv * libre
		_bras(h, n, h.p[h.id["hand_" + n]].lerp(but, smoothstep(.03, .16, tt)), Vector3(s, -.15, -.5))
	h.tourner("head", Quaternion(Vector3.RIGHT, -.18 - .42 * peur - .35 * fort * peur) * Quaternion(Vector3.UP, .32 * sin(ph * 1.3) * (1. - fort)))

func _aligner(h: Humain, pieds: Vector3, tete_: Vector3, face: Vector3, k: float) -> void:
	var y := (tete_ - pieds).normalized()
	var x := y.cross(face).normalized() if absf(y.dot(face)) < .97 else y.cross(Vector3.RIGHT).normalized()
	var b := Basis(x, y, x.cross(y))
	var v := Transform3D(b, pieds)
	h.global_transform = h.global_transform.interpolate_with(v, k) if k < 1. else v
	h.force_update_transform()
	h.figer()
func _fleau(h: Humain) -> void:
	h.position = Vector3.ZERO
	h.rotation = Vector3(0, PI, 0)
	_aligner(h, j.global_position, bout, P.wendigo.global_basis.z.normalized(), attache)
	var f := clampf(bout_v.length() * .09, .15, 1.) # la vitesse arrache les bras vers l'extérieur
	for i in 2:
		var s := 1. - 2. * i
		_bras(h, ["l", "r"][i], h.p[h.id.neck_01] + Vector3((.22 + .30 * sin(ph * 7. + i * 2.)) * s, .10 + .52 * f, .16 * cos(ph * 6. + i)), Vector3(s, .2, -.3))
	_jambe(h, "l", h.p[h.id.pelvis] + Vector3(.10, -.80, .03), Vector3(.1, 0, 1.))
	_jambe(h, "r", h.p[h.id.pelvis] + Vector3(-.10, -.80, .03), Vector3(-.1, 0, 1.))
	h.tourner("head", Quaternion(Vector3.RIGHT, -.7 * f) * Quaternion(Vector3.UP, .5 * sin(ph * 8.) * f))
func _travers(h: Humain) -> void: # tenu par le cou et par les chevilles
	h.position = Vector3.ZERO
	h.rotation = Vector3(0, PI, 0)
	var w := P.wendigo
	var c := w.corps3d
	var g: Vector3 = w.global_transform * c.p[c.id.mainG]
	var d: Vector3 = w.global_transform * c.p[c.id.mainD]
	var u := (g - d).normalized()
	_aligner(h, g - u * 1.50, g, (w.global_basis.z.normalized() + Vector3.UP * .5).normalized(), attache)
	var vif := 1. - smoothstep(1.10, 1.5, t)
	for i in 2:
		var s := 1. - 2. * i
		_bras(h, ["l", "r"][i], h.p[h.id.neck_01] + Vector3((.40 + .12 * sin(ph * 11. + i * 2.)) * s, -.05 + .30 * sin(ph * 9. + i * 3.) * vif, .28 + .16 * cos(ph * 10. + i) * vif), Vector3(s, -.3, -.3))
	h.tourner("head", Quaternion(Vector3.RIGHT, -.55 * vif + .5 * (1. - vif)) * Quaternion(Vector3.UP, .4 * sin(ph * 9.) * vif))

func _traine(h: Humain) -> void: # sur le dos, une jambe tenue, l'autre et les bras griffent la neige
	h.position = Vector3(0, .10, 0)
	h.rotation = Vector3(-1.46, 0., .14 * sin(ph * 3.1))
	h.force_update_transform()
	h.figer()
	var w := P.wendigo
	_jambe(h, "r", h.sk.global_transform.affine_inverse() * (w.global_transform * w.corps3d.p[w.corps3d.id.mainD]), Vector3.BACK)
	_jambe(h, "l", h.p[h.id.pelvis] + Vector3(.24, -.60 + .10 * sin(ph * 5.), .22 + .16 * sin(ph * 5. + 1.)), Vector3(.3, 0, 1.))
	for i in 2:
		var s := 1. - 2. * i
		_bras(h, ["l", "r"][i], h.p[h.id.neck_01] + Vector3(.34 * s, .42 + .14 * sin(ph * 4.4 + i * 3.), -.06 + .10 * sin(ph * 4.4 + i * 3. + 1.)), Vector3(s, .2, .3))

func _au_sol(h: Humain, dt: float, tenu: bool) -> void:
	# À plat ventre : tenu, il bascule autour de ses chevilles ; jeté, il s'étale autour du bassin.
	var but := 0. if tenu and t < .15 else 1.
	var pas := minf(dt, .03)
	vbas += ((but - bas) * 62. - vbas * (9. if tenu else 13.)) * pas * (.35 + bas)
	bas = clampf(bas + vbas * pas, 0., 1.03)
	if not tenu: bas = lerpf(bas, 1., 1. - exp(-dt * 10.))
	var g := P.ski.pente(j.global_position)
	var f := -j.global_basis.z
	var montee := atan(g.x * f.x + g.y * f.z)
	h.position = Vector3(0, .16 * bas, 0. if tenu else .85)
	h.rotation = Vector3(bas * (1.50 + montee), PI, 0.)
	h.figer()
	var vif := 1. if tenu and j.vivant() else .12
	var tire := maxf(0., sin((t - .55) * TAU / .92)) if tenu and t > .55 else 0.
	for i in 2: # il rampe, il s'accroche à ce qu'il peut
		var s := 1. - 2. * i
		var c: String = ["l", "r"][i]
		var a := sin(ph * 5.2 + i * PI)
		var m: Vector3 = h.p[h.id.neck_01] + Vector3(.27 * s, .36 + .20 * a * vif - .12 * tire, .13 - .10 * maxf(0., cos(ph * 5.2 + i * PI)) * vif)
		_bras(h, c, h.p[h.id["hand_" + c]].lerp(m, minf(bas, 1.)), Vector3(s, -.3, -.2))
	_jambe(h, "r", h.p[h.id.foot_r] + Vector3(-.10, .16 + .14 * sin(ph * 7.) * vif, -.10 - .16 * maxf(0., sin(ph * 7. + .9)) * vif) * bas, Vector3(-.35, 0, 1.))
	h.tourner("head", Quaternion(Vector3.RIGHT, -.75 * bas * vif) * Quaternion(Vector3.UP, .4 * sin(ph * 2.2) * bas * vif))

func _vole(h: Humain) -> void:
	var u := clampf(t / .9, 0., 1.)
	var loc := j.global_basis.inverse() * vol
	h.position = Vector3(0, .35 * sin(u * PI), .85 * u)
	h.rotation = Vector3(u * 1.4, PI, clampf(-loc.x * .10, -.9, .9) * sin(u * PI))
	bas = .9 * u
	if roule: # pris dans la coulée, il tourne avec elle
		tours += clampf(vol.length() * .011, 0., .16)
		h.position = Vector3(0, .55, 0.)
		h.rotation = Vector3(tours, PI + tours * .23, sin(tours * .6) * .7)
	h.figer()
	for i in 2:
		var s := 1. - 2. * i
		var c: String = ["l", "r"][i]
		_jambe(h, c, h.p[h.id.pelvis] + Vector3(.22 * s, -.66 + .1 * sin(ph * 8. + i), .24 * sin(ph * 8. + i * 2.6)), Vector3(.2 * s, 0, 1.))
		_bras(h, c, h.p[h.id.neck_01] + Vector3(.48 * s, .10 + .16 * sin(ph * 7. + i * 2.), .22 + .1 * cos(ph * 7. + i)), Vector3(.4 * s, -.8, -.3))

func _releve(h: Humain) -> void: # les mains poussent, un genou, puis debout
	var u := clampf(t / 1.0, 0., 1.)
	var couche := minf(1., 1. - smoothstep(0., .62, u))
	var plie := sin(clampf((u - .15) / .85, 0., 1.) * PI)
	bas = minf(bas, couche)
	if genre == "neige": # il s'extrait à la force des bras
		couche = 0.
		if Grottes.dans(j.global_position): prof = 0.
		prof = lerpf(prof, 0., smoothstep(0., .8, u))
	h.position = Vector3(0, -(prof if genre == "neige" else 0.) + .16 * couche - .34 * plie * (1. - couche), .85 * couche)
	h.rotation = Vector3(couche * 1.45 + .34 * plie, PI, 0.)
	h.figer()
	_jambe(h, "r", h.p[h.id.foot_r] + Vector3(-.04, .34 * plie, -.18 * plie), Vector3(-.1, 0, 1.))
	_jambe(h, "l", h.p[h.id.foot_l] + Vector3(.05, .34 * plie, .20 * plie), Vector3(.1, 0, 1.))
	for i in 2:
		var s := 1. - 2. * i
		var c: String = ["l", "r"][i]
		_bras(h, c, h.p[h.id["hand_" + c]].lerp(h.p[h.id.neck_01] + Vector3(.24 * s, -.20, .46), maxf(couche, plie * .7)), Vector3(s, -.4, -.4))

func _eclairer(dt: float) -> void:
	if not is_instance_valid(torche):
		if not j.lampe_on: return
		torche = SpotLight3D.new()
		torche.spot_range = 24.
		torche.spot_angle = 40.
		torche.spot_angle_attenuation = .8
		torche.light_color = Color(1., .94, .85)
		torche.light_volumetric_fog_energy = .6
		torche.shadow_enabled = true
		P.add_child(torche)
	var saut := clampf(va.length() * .05, 0., .5)
	var o := j.tete.global_position + j.tete.global_basis * Vector3(.22, -.22, -.12)
	var but := Basis(regard) * Basis(Vector3.UP, .22 * sin(ph * 5.3) * (.25 + saut)) * Basis(Vector3.RIGHT, -.10 + .20 * sin(ph * 4.1 + 1.) * (.25 + saut))
	torche.global_transform = Transform3D(Basis(torche.global_basis.get_rotation_quaternion().slerp(but.get_rotation_quaternion(), 1. - exp(-dt * 9.))), o)
	torche.light_energy = 0. if not j.lampe_on or sin(ph * 23.) * sin(ph * 7.7) > .80 else 2.6

func _voir(h: Humain, dt: float) -> void: # la caméra est sur lui : elle subit, mais ne tourne jamais sur elle-même
	var w := P.wendigo
	var o := h.os_monde("head") + Vector3.UP * .04
	var f := -j.global_basis.z
	var but := o + f
	var vitesse := 7.
	match phase:
		"pris":
			if genre in ["empoigne", "arrache", "croque"]:
				but = w.corps3d.bouche() + Vector3.UP * .22
				o += (o - but).normalized() * .10 + Vector3.UP * .05 # le recul du cou
				if genre == "arrache" and t > 1.0 and t < 2.4: but = but.lerp(h.os_monde("hand_l"), .55)
			elif genre == "fracasse":
				but = o + (o - j.global_position).normalized() * 2. + Vector3.UP * .3
				vitesse = 9.
			elif genre == "ecartele":
				but = w.corps3d.bouche() if t < 1.12 else h.os_monde("pelvis") + Vector3.DOWN * .3
				o += Vector3.UP * .10
			elif genre == "traine": but = w.global_position + Vector3.UP * 1.3
			else: # devant soi, puis en bas à la première secousse, puis vers quelqu'un
				but = o + f * 2. - Vector3.UP * .5
				for x: Joueur in P.joueurs.values(): if x != j and x.global_position.distance_to(o) < 9.: but = x.global_position + Vector3.UP * 1.3
				if t > .3 and t < .8: but = j.global_position + f * .5
				o += f * .24 + Vector3.UP * .08
				vitesse = 5.
		"vol": but = o + vol.normalized() * 2. + Vector3.UP * .4
		"gisant":
			o += Vector3.UP * .14
			if w.visible: but = w.global_position + Vector3.UP * 1.4
			vitesse = 3.2
		"releve":
			but = w.global_position + Vector3.UP * 1.2 if w.visible and t < .5 and genre != "neige" else o + f * 2. + Vector3.UP * .1
			vitesse = 5.
	if not (phase == "pris" and genre == "neige" and prof > 1.6): o.y = maxf(o.y, _sol(o) + .16)
	var d := but - o
	if d.length() < .05 or absf(d.normalized().y) > .97: d += f * .35
	o += (regard * Vector3.FORWARD) * .07
	regard = regard.slerp(Basis.looking_at(d.normalized(), Vector3.UP).get_rotation_quaternion(), 1. - exp(-dt * vitesse))
	j.tete.global_transform = Transform3D(Basis(regard), o + Vector3(sin(ph * 31.), sin(ph * 27.), 0.) * .003 * clampf(va.length(), 0., 3.))
	_eclairer(dt)
	if phase == "releve":
		var e := j.tete.global_basis.get_euler()
		if t > .6: j.rotation.y = lerp_angle(j.rotation.y, e.y, .2)
		j.pitch = clampf(e.x, -.6, .6)
