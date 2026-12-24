class_name GlisseCorps
extends RefCounted
## Le skieur vu de l'extérieur. Tout part des skis : les pieds y sont fixés, le bassin plonge à
## l'intérieur du virage, le buste reste face à la pente, les bras équilibrent.
## Réglé sur la mesure d'une skieuse de slalom filmée en course : genou extérieur vers 145°, intérieur vers 70°,
## jambes couchées jusqu'à 55° sous un buste qui n'en penche que 30, mains à 85 cm l'une de l'autre.
## Repère du squelette : +Z devant, +X à gauche, y = 0 à la surface de la neige.
var S: Ski
var cap := 0.
var tourne := 0.       # vitesse de rotation des skis, lissée
var pli := 0.          # inclinaison dans le virage
var dpli := 0.
var flex := .2
var trav := 0.         # dérapage : skis en travers
var chasse := 0.       # skis en triangle à basse vitesse
var pousse := 1.       # 0 à 1, double poussée des bâtons
var pas := 0.          # montée en canard
var montee := 0.
var air := 0.
var amorti := 0.
var va := 0.
var plante := [1., 1.]
var signe := 1.
var frein := false
var bas := false
var t := randf() * 9.
var skis: Array[Transform3D] = [Transform3D(), Transform3D()]
var batons: Array[Transform3D] = [Transform3D(), Transform3D()]
var chute := {}        # {genre, t, fin, cap, r, lance}
const ETALE := 1.17

## py, pz : bassin. a : bascule du corps, s : dos, h : tête. Pieds et mains gauche puis droite.
const ARBRE := [
	[0., .78, -.42, .25, .35, -.1, Vector3(.13, .12, -.36), Vector3(-.13, .12, -.30), Vector3(.40, 1.0, .10), Vector3(-.40, 1.0, .10)],
	[.07, .90, .0, .02, -.18, -.45, Vector3(.16, .12, .02), Vector3(-.16, .12, .05), Vector3(.44, 1.42, .30), Vector3(-.44, 1.42, .30)],
	[.17, .95, .05, -.10, .12, .30, Vector3(.30, .32, .34), Vector3(-.32, .42, .36), Vector3(.30, 1.52, .48), Vector3(-.30, 1.60, .46)],
	[.52, .84, .03, -.06, .10, .42, Vector3(.27, .20, .28), Vector3(-.29, .24, .30), Vector3(.30, 1.26, .46), Vector3(-.30, 1.34, .44)],
	[.82, .74, -.26, -.52, -.12, .10, Vector3(.17, .12, .06), Vector3(-.15, .12, .10), Vector3(.58, 1.38, .02), Vector3(-.62, 1.50, .06)],
	[1.05, .24, -.80, -1.46, -.05, .25, Vector3(.20, .52, .06), Vector3(-.18, .66, .02), Vector3(.86, .52, -1.12), Vector3(-.88, .58, -1.06)],
	[1.17, .10, -.88, -1.56, .0, -.12, Vector3(.24, .20, .04), Vector3(-.22, .28, .02), Vector3(.80, .06, -1.22), Vector3(-.84, .06, -1.18)],
	[1.29, .15, -.89, -1.50, .10, .16, Vector3(.24, .26, .03), Vector3(-.23, .22, .02), Vector3(.78, .15, -1.24), Vector3(-.80, .16, -1.20)],
	[1.44, .10, -.90, -1.55, .02, .0, Vector3(.25, .11, .03), Vector3(-.24, .11, .02), Vector3(.78, .06, -1.26), Vector3(-.82, .06, -1.20)],
	[2.35, .10, -.90, -1.55, .02, -.04, Vector3(.25, .11, .03), Vector3(-.24, .11, .02), Vector3(.78, .06, -1.26), Vector3(-.80, .06, -1.22)],
	[2.70, .11, -.90, -1.45, .16, .55, Vector3(.24, .11, -.02), Vector3(-.21, .11, -.12), Vector3(.60, .06, -1.22), Vector3(-.50, .30, -.90)],
	[3.25, .15, -.88, -.42, .42, .20, Vector3(.21, .11, -.12), Vector3(-.18, .11, -.30), Vector3(.40, .07, -1.18), Vector3(-.36, .07, -1.12)],
	[3.70, .34, -.78, .52, .46, -.20, Vector3(.18, .12, -.44), Vector3(-.15, .12, -.52), Vector3(.34, .10, -.30), Vector3(-.22, .55, -.38)],
	[4.20, .72, -.60, .42, .30, -.10, Vector3(.15, .12, -.58), Vector3(-.14, .12, -.56), Vector3(.27, .62, -.32), Vector3(-.25, .66, -.36)],
	[4.65, .93, -.57, .02, .05, .02, Vector3(.13, .12, -.57), Vector3(-.13, .12, -.55), Vector3(.27, .84, -.50), Vector3(-.27, .84, -.50)],
]

func lancer(genre: String, c: float, rayon := .25) -> void:
	chute = {genre = genre, t = 0., cap = c, r = rayon, fin = 4.65 if genre == "arbre" else 4.75, bruits = []}

func _os(h: Humain, n: String) -> Vector3: return h.p[h.id[n]]
func _tourner(h: Humain, n: String, r: Quaternion) -> void:
	h.figer()
	h.tourner(n, r)

func _jambe(h: Humain, c: String, cheville: Vector3, sol: Basis, genou: Vector3) -> void:
	h.deux_os("thigh_" + c, "calf_" + c, "foot_" + c, cheville, genou)
	h.figer()
	var i: int = h.id["foot_" + c]
	h.tourner("foot_" + c, sol.get_rotation_quaternion() * h.sk.get_bone_global_rest(i).basis.get_rotation_quaternion() * h.q[i].inverse())

## Une image du skieur. Renvoie faux quand la chute est finie.
func poser(j: Joueur, dt: float) -> void:
	t += dt
	var h := j.corps
	var M := S.P.monde
	h.poings.l = 1.
	h.poings.r = 1.
	h.chevilles = false
	h.poser(0., dt)
	if not chute.is_empty():
		_tomber(j, h, dt)
		return
	var v := j.velocity
	var vit := Vector2(v.x, v.z).length()
	var c := cap
	if j.local: c = S.cap
	elif vit > 1.4: c = lerp_angle(cap, atan2(-v.x, -v.z), 1. - exp(-dt * 9.))
	else: c = lerp_angle(cap, j.rotation.y, 1. - exp(-dt * 5.))
	tourne = lerpf(tourne, wrapf(c - cap, -PI, PI) / maxf(dt, .001), 1. - exp(-dt * 9.))
	cap = c
	var o := j.global_position
	var sol := M.sol(o.x, o.z)
	var ne := M.neige(o.x, o.z) * .97 + .012
	var vole := 1. if o.y - sol > .45 else 0.
	if air > .5 and vole == 0.: amorti = clampf(-va * .055, .05, .42)
	air = move_toward(air, vole, dt * 6.)
	va = v.y
	amorti = move_toward(amorti, 0., dt * .75)
	var vise := clampf(atan(vit * tourne / 9.8) * 1.38, -.96, .96) * (1. - air)
	var avant := pli
	pli = lerpf(pli, vise, 1. - exp(-dt * 6.5))
	dpli = lerpf(dpli, absf(pli - avant) / maxf(dt, .001), 1. - exp(-dt * 8.))
	if absf(pli) > .06 and signf(pli) != signe:
		signe = signf(pli)
		if vit > 4.: plante[0 if signe > 0. else 1] = 0.
	for k in 2: plante[k] = minf(1., plante[k] + dt * 2.6)
	if j.local: frein = S.freine
	else: frein = false
	trav = lerpf(trav, 1.12 * signe if frein and vit > 3.2 else 0., 1. - exp(-dt * 6.))
	chasse = lerpf(chasse, 1. if frein and vit <= 3.2 and vit > .3 else 0., 1. - exp(-dt * 7.))
	montee = lerpf(montee, 1. if j.local and S.grimpe else 0., 1. - exp(-dt * 6.))
	if montee > .05: pas += dt * 1.15
	bas = j.accroupi
	var vk := clampf(vit / 14., 0., 1.)
	var recherche := .74 if bas and vit > 2. else .30 + .16 * vk + .20 * absf(pli) + .014 * sin(t * 21.) * vk
	flex = lerpf(flex, recherche - minf(dpli * .075, .21), 1. - exp(-dt * 7.))
	pousse = minf(1., pousse + dt * 1.35)

	# --- les skis
	var g := S.pente(o)
	var n := Vector3(-g.x, 1., -g.y).normalized().lerp(Vector3.UP, air).normalized()
	var yaw := cap + PI
	h.rotation.y = yaw - j.rotation.y
	h.position = Vector3(0., (o.y if vole > 0. else sol + ne) - o.y, 0.)
	h.force_update_transform()
	var inv := h.sk.global_transform.affine_inverse()
	var chev: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var semelle: Array[Basis] = [Basis(), Basis()]
	for k in 2:                                      # 0 : gauche, 1 : droite
		var s := 1. - 2. * k
		var leve := maxf(0., sin((pas + .5 * k) * TAU)) * montee
		var ang := cap + trav + s * (-.30 * chasse + .40 * montee)
		var f := Vector3(-sin(ang), 0., -cos(ang))
		f = (f - n * f.dot(n)).normalized()
		var gauche := n.cross(f).normalized()
		var cote := Vector3(-cos(cap), 0., sin(cap))
		var dv := Vector3(-sin(cap), 0., -cos(cap))
		var q := o + cote * s * (.150 + .11 * chasse + .05 * montee + .055 * absf(pli)) + dv * (.15 * s * -pli - .03 + leve * .16)
		q.y = o.y + .02 if vole > 0. else M.sol(q.x, q.z) + M.neige(q.x, q.z) * .97 + .012
		q.y += leve * .17
		var bord := pli * .78 + trav * .33 - s * .20 * chasse
		var haut := (n * cos(bord) + gauche * sin(bord)).normalized()
		var b := Basis(haut.cross(f).normalized(), haut, f)
		if air > 0.: b = Basis(b.x, -.16 * air) * b
		skis[k] = Transform3D(b, q)
		var l := inv * skis[k]
		semelle[k] = l.basis.orthonormalized()
		chev[k] = l.origin + semelle[k].y * (h.rest("foot_l").y + .028)

	# --- le bassin
	var nl := (inv.basis * n).normalized()
	var axe := Vector3.UP.lerp(nl, .60).normalized()
	axe = (axe + Vector3(tan(pli) * .80, 0., 0.)).normalized()
	var mil := (chev[0] + chev[1]) * .5
	var plein := h.jambe * (.955 - .20 * absf(pli)) + h.rest("pelvis").y - h.rest("thigh_l").y
	var plie := clampf(flex + amorti + .22 * _coup() + .12 * absf(trav) + .24 * chasse, .04, .84)
	var haut_b := plein * (1. - .50 * plie)
	var cible := mil + axe * haut_b + Vector3(0., 0., -.24 * plie + .02) + Vector3(0., .10 * air, 0.)
	var d := cible - _os(h, "pelvis")
	for i in range(h.id.pelvis, h.p.size()): h.p[i] += d
	var face := clampf(wrapf(j.rotation.y - cap, -PI, PI) * .5, -.5, .5) if j.local else 0.
	_tourner(h, "pelvis", Quaternion(Vector3.UP, trav * .55) * Quaternion(Vector3.BACK, -pli * .44) * Quaternion(Vector3.RIGHT, .16 + .40 * plie))
	for k in 2:
		var s := 1. - 2. * k
		var cc: String = ["l", "r"][k]
		_jambe(h, cc, chev[k], semelle[k], (semelle[k].z + Vector3(.16 * s + pli * .4, .10, 0.)).normalized())

	# --- le buste, à contre-virage
	var coup := _coup()
	var penche := .20 + .62 * plie + .62 * coup + (.34 if bas and vit > 2. else 0.) - .18 * air
	_tourner(h, "spine_01", Quaternion(Vector3.UP, -trav * .62 - pli * .30 + face * .5) * Quaternion(Vector3.BACK, pli * .34) * Quaternion(Vector3.RIGHT, penche * .42))
	_tourner(h, "spine_03", Quaternion(Vector3.BACK, pli * .16) * Quaternion(Vector3.RIGHT, penche * .34))
	var regard := Quaternion(Vector3.UP, clampf(face * 1.4 + tourne * .20, -.85, .85)) * Quaternion(Vector3.BACK, -pli * .10) * Quaternion(Vector3.RIGHT, .10 + .10 * vk)
	h.q[h.id.neck_01] = h.q[h.id.neck_01].slerp(regard, .55)
	h.q[h.id.head] = regard
	h.figer()

	# --- les bras et les bâtons
	var buste := _os(h, "spine_03")
	var oeuf := smoothstep(.45, .70, flex) if bas else 0.
	for k in 2:
		var s := 1. - 2. * k
		var cc: String = ["l", "r"][k]
		var fr := Vector3(sin(t * 1.7 + k * 2.) * .5, sin(t * 2.3 + k), 0.) * .018 * (1. + vk)
		var m := buste + Vector3((.385 + .05 * vk) * s, -.27 - pli * s * .20, .37 + .10 * maxf(0., pli * s)) + fr
		var dir := Vector3((.46 + .16 * vk) * s, -.62, -.58 - .34 * vk)
		m = m.lerp(buste + Vector3(.10 * s, -.10, .42), oeuf)
		dir = dir.lerp(Vector3(.05 * s, -.10, -1.), oeuf)
		m += Vector3(.24 * s, .20, -.12) * air
		dir = dir.lerp(Vector3(.5 * s, -.8, -.35), air)
		# planté du bâton au changement de carre
		var u: float = plante[k]
		var pl := sin(PI * u) if u < 1. else 0.
		m += Vector3(-.03 * s, .06, .17) * pl
		dir = dir.lerp(Vector3(.06 * s, -1., .30), pl * .9)
		# double poussée : devant, planté, derrière, retour
		if pousse < 1.:
			var a := smoothstep(0., .14, pousse)
			var p := smoothstep(.14, .50, pousse)
			var r := smoothstep(.58, 1., pousse)
			var devant := buste + Vector3(.27 * s, .02, .52)
			var arriere := buste + Vector3(.30 * s, -.52, -.26)
			var w := a * (1. - r)
			m = m.lerp(devant.lerp(arriere, p), w)
			dir = dir.lerp(Vector3(.05 * s, -1., .10 - 1.35 * p), w)
		if montee > .02:
			m += Vector3(0., .05, .17) * sin((pas + .5 * k + .5) * TAU) * montee
			dir = dir.lerp(Vector3(.10 * s, -1., -.25), montee)
		m += Vector3(.16 * s, .10, 0.) * absf(trav)
		dir = dir.normalized()
		h.saisir(cc, m, -dir, Vector3(-.30 * s, -.12, .94))
		h.figer()
		_baton(h, k, dir)
	h.ecrire()

func _coup() -> float: # flexion du buste pendant la poussée
	return smoothstep(.12, .46, pousse) * (1. - smoothstep(.56, .98, pousse)) if pousse < 1. else 0.

func _baton(h: Humain, k: int, dir: Vector3) -> void:
	var cc: String = ["l", "r"][k]
	var paume := _os(h, "hand_" + cc).lerp(_os(h, "middle_01_" + cc), .82) + Vector3(0., -.015, .02)
	var y := -dir.normalized()
	var x := y.cross(Vector3.BACK).normalized()
	batons[k] = h.sk.global_transform * Transform3D(Basis(x, y, x.cross(y)), paume + y * .03)

func _cles(T: float) -> Array:
	var i := 0
	while i < ARBRE.size() - 2 and T > ARBRE[i + 1][0]: i += 1
	var a: Array = ARBRE[i]
	var b: Array = ARBRE[i + 1]
	var u := clampf((T - a[0]) / (b[0] - a[0]), 0., 1.)
	# La chute accélère, le reste démarre et finit en douceur.
	u = u * u if a[0] >= .5 and a[0] < 1.1 else u if a[0] < .1 else u * u * (3. - 2. * u)
	var r := [T]
	for q in range(1, a.size()): r.append(lerp(a[q], b[q], u))
	return r

func _tomber(j: Joueur, h: Humain, dt: float) -> void:
	chute.t += dt
	var T: float = chute.t
	var M := S.P.monde
	var o := j.global_position
	var roule: bool = chute.genre != "arbre"
	h.rotation.y = chute.cap + PI - j.rotation.y
	h.force_update_transform()
	var k: Array
	var tour := 0.
	if roule and T < 1.27:
		# Une culbute : le corps passe par-dessus les skis et finit sur le dos.
		var u := T / 1.27
		tour = TAU - 1.55
		var a := tour * (u + .10 * sin(u * PI))
		var haut := .28 + .46 * (1. - u) * absf(cos(a * .5)) + .20 * sin(u * PI)
		var q := Quaternion(Vector3.RIGHT, a)
		var c := Vector3(0., haut, lerpf(-.5, -.90, u))
		var bat := sin(T * 17.) * .16
		k = [T, haut, c.z, a, .55 * (1. - u), .35 * (1. - u), c + q * Vector3(.20, -.52 + bat, .20), c + q * Vector3(-.17, -.60 - bat, -.05), c + q * Vector3(.62, .62 + bat, .12), c + q * Vector3(-.58, .70 - bat, .20)]
		for i in range(6, 10): k[i].y = maxf(k[i].y, .06)
	else: k = _cles(T - .10 + (0. if not roule else 0.))
	if roule and T >= 1.27: k = _cles(T)
	var sol := M.sol(o.x, o.z)
	var ne := M.neige(o.x, o.z)
	var couche := clampf(1. - (k[1] - .12) / .6, 0., 1.)
	h.position = Vector3(0., sol + ne * lerpf(.75, .62, couche) - o.y, 0.)
	h.force_update_transform()
	var inv := h.sk.global_transform.affine_inverse()
	# Le corps épouse la pente quand il est couché.
	var g := S.pente(o)
	var nl := (inv.basis * Vector3(-g.x, 1., -g.y)).normalized()
	var plan := Quaternion(Vector3.UP, nl)
	var hug: float = chute.r
	var pts: Array[Vector3] = [k[6], k[7], k[8], k[9]]
	if not roule and T < .62: # bras et jambes de part et d'autre du tronc
		for i in 4:
			var s := 1. if i % 2 == 0 else -1.
			pts[i].x += s * (hug - .16) * (1. if i > 1 else .8) * smoothstep(.05, .17, T)
			pts[i].z += (hug - .10) * smoothstep(.05, .17, T)
	for i in 4: pts[i] = plan * pts[i]
	var bassin: Vector3 = plan * Vector3(0., k[1], k[2])
	var d := bassin - _os(h, "pelvis")
	for i in range(h.id.pelvis, h.p.size()): h.p[i] += d
	var a := Quaternion.IDENTITY.slerp(plan, couche) * Quaternion(Vector3.RIGHT, k[3])
	_tourner(h, "pelvis", a)
	_tourner(h, "spine_01", Quaternion(a * Vector3.RIGHT, k[4] * .55))
	_tourner(h, "spine_03", Quaternion(a * Vector3.RIGHT, k[4] * .45))
	var tete := Quaternion(a * Vector3.RIGHT, k[5])
	_tourner(h, "head", tete)
	for i in 2:
		var s := 1. - 2. * i
		var cc: String = ["l", "r"][i]
		h.deux_os("thigh_" + cc, "calf_" + cc, "foot_" + cc, pts[i], (a * Vector3(.22 * s, .05, 1.)).normalized())
		h.figer()
		var f: int = h.id["foot_" + cc]
		var au_sol := 1. - couche
		var r := h.sk.get_bone_global_rest(f).basis.get_rotation_quaternion()
		var libre := a * Quaternion(Vector3.RIGHT, .35) * r
		h.tourner("foot_" + cc, libre.slerp(r, au_sol) * h.q[f].inverse())
		h.deux_os("upperarm_" + cc, "lowerarm_" + cc, "hand_" + cc, pts[2 + i], (a * Vector3(.5 * s, -.6, -.5)).normalized())
		h.figer()
	var ferme := 1. if T > .05 and T < .6 and not roule else .35
	h.poings.l = ferme
	h.poings.r = ferme
	h.ecrire()
	if T >= chute.fin: chute = {}
