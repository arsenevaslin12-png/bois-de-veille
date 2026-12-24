extends "res://outils/garde_film.gd"
## « Le registre » : quatre amis arrivent au refuge. On les pèse, on les photographie, on les nourrit.
var veste: Node3D
var ragout: MeshInstance3D
var bague: MeshInstance3D
var fente: MeshInstance3D
var bras_: Node3D
var pos_a := Vector3.ZERO
var feu_ := AudioStreamPlayer.new()
const AMBIANCE := {
	gant = [[.4, "grince_arbre", 7., -5., 2.], [2.9, "grince_arbre", -9., 4., 0.], [7.5, "corneille", 14., 12., 0.]],
	table = [[.8, "grince", 3., 2., -8.]],
	grenier = [[1.0, "grince", 2., -2., -6.], [4.4, "grince", -2., 1., -9.], [9.8, "grince", 1., 2., -5.]],
	matin = [[.9, "mesange", 8., 6., -6.], [4.4, "grince", 2., 2., -9.], [7.9, "mesange", -8., 7., -8.]],
	jeudi = [[.3, "mesange", 10., 8., 0.], [3.4, "mesange", -12., 8., -1.], [6.3, "grince_arbre", 8., -6., 0.]]}

func _plans() -> void:
	PLANS = [["saut", 2.6], ["saut2", 2.7], ["anselme", 8.4], ["coulee", 9.6], ["gant", 8.7], ["table", 11.4], ["dessus", 10.6], ["grenier", 16.0], ["dehors", 5.6], ["main", 7.4], ["dessous", 9.6], ["lampe", 12.6], ["blanc", 6.4], ["matin", 11.6], ["jeudi", 10.4], ["titre", 3.6]]
	ouvertures = ["saut", "anselme", "gant", "table", "dessus", "dessous", "lampe", "matin", "jeudi"]
	DIRES = {"anselme": [[2.4, 5.0, "Vous êtes quatre. C’est bien, quatre."]],
		"table": [[7.3, 9.9, "Mangez. Il faut peser lourd, ici."]],
		"jeudi": [[7.0, 9.2, "Vous êtes trois. C’est bien, trois."]]}
func c_(v: Vector3) -> Vector3: return P.combles.g.to_global(v)
func _robe(h: Humain, i: int) -> void:
	for q in [["veste", Joueur.VESTES], ["pantalon", Joueur.BAS], ["sac", Joueur.SACS]]:
		if h.tenue.has(q[0]): h.tenue[q[0]].material_override.set_shader_parameter("teinte", Vector3(q[1][i].r, q[1][i].g, q[1][i].b))
func _suivant() -> void:
	P.prises.vider()
	P.avalanche.vider()
	if amis.size(): for i in [2, 3, 4]:
		P.quotidien.sacs.erase(i)
		amis[i].vie = 100.
		amis[i].mort = false
	P.moi.vie = 100.
	P.moi.terre = 0.
	P.moi.nom = "Marc"
	P.combles.allumer(false)
	for x in [veste, ragout, bague, fente, bras_]: if is_instance_valid(x): x.visible = false
	super()
	if n < PLANS.size():
		rec.visible = PLANS[n][0] not in ["titre", "saut", "saut2", "coulee"]
func _process(dt: float) -> void:
	super(dt)
	if amis.is_empty() or not pret or n >= PLANS.size(): return
	Sons.moi.piece = PLANS[n][0] in ["table", "dessus", "grenier", "dessous", "matin"]
	P.combles.lampe.visible = PLANS[n][0] == "grenier"
	P.combles.haut.visible = PLANS[n][0] == "grenier"
	if PLANS[n][0] in ["table", "matin"]: for b in P.combles.bols: b.visible = true
	if fait.has("noir"): dit.text = ""
	var k: String = PLANS[n][0]
	rec.text = rec.text.replace("24/12", "31/12" if k == "jeudi" else "25/12" if k in ["lampe", "blanc", "matin"] else "24/12")
	if not feu_.is_inside_tree():
		P.add_child(feu_)
		feu_.stream = Sons.moi.flux("feu")
	if k in ["table", "dessus", "dessous", "matin"] and not feu_.playing: feu_.play()
	if k not in ["table", "dessus", "dessous", "matin"]: feu_.stop()
	feu_.volume_db = -19. if k != "matin" else -23.
	for q in AMBIANCE.get(k, []):
		if t > q[0] and une("amb%s" % q[0]): Sons.jouer(q[1], P.moi.global_position + Vector3(q[2], 4., q[3]), q[4], 1., 90.)
	if PLANS[n][0] in ["dessus", "dessous"]: # la nuit, il ne reste que le poêle
		for l in P.lieux.lampes:
			var x: OmniLight3D = l if l is OmniLight3D else l.get("noeud", l.get("l")) if l is Dictionary else null
			if x: x.light_energy *= .10 if PLANS[n][0] == "dessus" else .45
func _tirage(i: int, a: Vector3, b: Vector3) -> void:
	var x: ImageTexture = await P.derive.cliche_de(a, b)
	if x: P.combles.poser_tirage(i, x)
func _dedans(o_: Vector3, vers: Vector3, haut := 1.53) -> void: # dans le chalet, sur le plancher
	P.moi.global_position = c_(o_)
	P.monde.suivre(P.moi.global_position)
	P.moi.hauteur = haut
	P.moi.tete.position = Vector3(0, haut, -.06)
	var v := c_(vers) - P.moi.global_position
	P.moi.rotation.y = atan2(-v.x, -v.z)
	P.moi.pitch = 0.
	P.moi.cam.current = true
	P.moi.cam.fov = 72.
	P.moi.lampe_on = false
	P.moi.armes.visible = false
	P.moi.corps.visible = false
	filtre_bete.visible = false
func _siege(i: int, o_: Vector3, vers: Vector3) -> void:
	var x := _ami(i, c_(o_), c_(vers))
	x.global_position = c_(o_)
	x.cible_p = x.global_position
	var k := "film%d" % i
	P.quotidien.points[k] = {usage = "siege", pos = c_(o_ + Vector3.UP * .46), objet = null, lieu = "meules"}
	var e: Dictionary = P.quotidien.etat(x)
	e.assis = k
	e.assise = x.position
func _anselme_a(o_: Vector3, vers: Vector3, nuit := false) -> void:
	var a: Node3D = P.anselme.o
	a.visible = true
	a.costume(nuit)
	a.position = c_(o_)
	var v := c_(vers) - a.position
	a.rotation.y = atan2(v.x, v.z)
func _anime(a: Node3D, dt: float, geste := "", regard = null, v := 0.) -> void:
	a.geste(geste, false, false)
	var r: Vector3 = regard if regard != null else P.moi.tete.global_position
	var d := r - a.position
	a.marcher(v, dt, P.monde, 4., 0. if v > .1 else 1., clampf(atan2(-(d.y - 1.5), maxf(.4, Vector2(d.x, d.z).length())), -.4, .4), true, a.basis.inverse() * d)

func _plan_saut2(dt: float) -> void:
	P.moi.corps.vue_complete(true)
	super(dt)

# ---------- Il compte
func _plan_anselme(dt: float) -> void:
	if t < .05:
		_ami(2, c_(Vector3(4.6, 0, 14.0)), P.anselme.o.position)
		_ami(3, c_(Vector3(6.6, 0, 13.4)), P.anselme.o.position)
	if t > .6 and une("ph"): _tirage(0, sol(c_(Vector3(3.4, 0, 3.4)), 2.2), c_(Vector3(5.6, .4, 13.8)))
	if t > .8 and une("ph2"): _tirage(1, sol(c_(Vector3(11., 0, 9.)), 1.6), amis[3].global_position + Vector3.UP * 1.3)
	super(dt)

# ---------- La montagne en prend un
func _pose_coulee() -> void:
	super()
	_robe(P.moi.corps, 3)
func _plan_coulee(dt: float) -> void:
	var a = P.avalanche
	if t < 6.6: # d'abord il lui échappe
		super(dt)
		return
	if fait.has("fini"): return
	if not a.pris.has(1) or not fait.has("happe"):
		a.pris.erase(1)
		if t > 6.6 and une("happe"):
			P.ski._paire(0, 0, P.moi.global_position, 0.)
			P.ski.dehors = false
			P.ski.corps.erase(P.moi.id)
			P.moi.vie = 100.
			a._happer(1)
			P.moi.velocity = a._axe(a.s) * 10. + Vector3.UP * 4.
			fait["cam"] = cam.global_position
	var ax: Vector3 = a._axe(a.s)
	P.moi.vie = 100.
	P.moi.visible = true
	P.moi.corps.visible = true
	a.s = maxf(a.s, minf(float(fait.x) + 1.5, chemin.size() - 9.))
	fait.x = float(fait.x) + 8.5 * dt
	var l_: Vector3 = a._lieu(minf(float(fait.x), chemin.size() - 6.))
	var q := P.moi.global_position.lerp(Vector3(l_.x, sol(l_).y + .5 + .55 * absf(sin(t * 5.3)), l_.z), 1. - exp(-dt * 9.))
	P.moi.global_position = q
	if P.moi.velocity.y < -6.: P.moi.velocity.y = -6.
	if t > 7.7 and une("arbre"): # un sapin l'arrête. Pas entier.
		Effets.explosion(P, P.moi.corps.os_monde("spine_01"), ax, 1.25, false)
		Sons.jouer("os", q, 9., .8, 80.)
		Sons.jouer("choc_tronc", q, 8., .7, 80.)
	if t > 8.5 and une("arbre2"):
		Effets.explosion(P, P.moi.corps.os_monde("spine_01"), ax, .9, false)
		Sons.jouer("impact_chair", q, 7., .8, 80.)
	var v: Vector3 = sol(a._lieu(minf(float(fait.x) + 5.2, chemin.size() - 1.)) + ax.cross(Vector3.UP).normalized() * .9, 1.2)
	fait.cam = (fait.cam as Vector3).lerp(v, 1. - exp(-dt * 8.))
	_filme(fait.cam + bouge(4.), P.moi.corps.os_monde("spine_01"), 54.)
	cam.current = true
	if t > 9.1 and une("fini"):
		fait["noir"] = true
		P.avalanche.vider()
		P.prises.vider()
		_robe(P.moi.corps, 0)

# ---------- On cherche
func _pose_gant() -> void:
	P.ciel.heure = 18.8
	if S.size() < 3: S.append(R.clairiere(11., 57, 2.2, 1.5, .4))
	var a: Vector3 = S[2][0]
	var b: Vector3 = S[2][1]
	var d := (b - a).normalized()
	_au_sol(a, b)
	P.moi.lampe_on = true
	P.moi.armes.spot.light_color = Color(.50, .47, .42)
	P.moi.armes.spot.spot_angle = 44.
	fait["d"] = d
	var ou := sol(a + d * 4.7 + d.cross(Vector3.UP) * .9)
	fait["ou"] = ou
	_ami(2, ou + d * 1.9 + d.cross(Vector3.UP) * 1.5, ou, true)
	_ami(3, ou + d * 2.6 - d.cross(Vector3.UP) * 1.2, ou, true)
	amis[4].visible = true
	bras_ = amis[4].corps.couper("l")
	amis[4].visible = false
	P.add_child(bras_)
	bras_.global_position = Vector3(ou.x, P.monde.sol(ou.x, ou.z) + P.monde.neige(ou.x, ou.z) + .02, ou.z)
	bras_.rotation = Vector3(.25, 1.1, .32)
	fait["r"] = bras_.global_transform.basis.get_rotation_quaternion()
	fait["p"] = bras_.global_position
func _plan_gant(dt: float) -> void:
	var p: Vector3 = fait.p
	var d: Vector3 = fait.d
	var o_ := P.moi.global_position
	var r := (p - o_) * Vector3(1, 0, 1)
	if t < 4.6 and r.length() > .85:
		P.moi.global_position = sol(o_ + r.normalized() * minf(1.7, r.length()) * dt, .02)
		_pas(1.9)
	P.moi.tete.position.y = lerpf(1.53, .84, smoothstep(3.6, 4.7, t))
	for q in [4.9, 5.4, 5.8]: if t > q and une("n%s" % q): Sons.jouer("croute", p, -6., 1.3, 12.)
	_son("cr", 1.4, "corbeau", o_ + Vector3(20, 12, -14), -6., 90.)
	var u := smoothstep(6.05, 6.22, t)
	if t > 4.9 and t < 6.05: bras_.global_position = p + Vector3.UP * .05 * maxf(0., sin((t - 4.9) * 11.)) # il tire
	if t > 6.05 and une("vient"):
		Sons.jouer("dechire_l", p, -2., 1.3, 20.)
		Sons.jouer("croute", p, 2., .8, 20.)
		Effets._gouttes(P, p, Vector3.UP + d * -.3, 40, 2.4)
		Effets.nuage(P, p, .3, Color(.92, .94, .98, .5), Vector3.UP, 8, .7)
		P.moi.armes.cv += Vector3(5., 0., 2.)
	if t > 6.05:
		var cam_ := P.moi.cam.global_transform
		var but := cam_.origin - cam_.basis.z * .66 - cam_.basis.y * .06 - cam_.basis.x * .06
		bras_.global_position = p.lerp(but, u)
		var qu := (cam_.basis * Basis.from_euler(Vector3(.5, .4, 1.25 + .05 * sin(t * 6.)))).get_rotation_quaternion()
		bras_.global_transform.basis = Basis((fait.r as Quaternion).slerp(qu, u))
		if int(t * 5.) != int((t - dt) * 5.): Effets._gouttes(P, bras_.global_position - cam_.basis.x * .16, Vector3.DOWN, 3, .5)
	if t > 7.0 and une("lach"): amis[3].corps.exterieur.sursaut = 1.
	_moi(p + Vector3.UP * (.12 if t < 6.05 else .42), dt, 4.)
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 72. - 16. * smoothstep(4., 5.4, t), 1. - exp(-dt * 5.))
	if t > 8.3: fait["noir"] = true
	if t > 8.4 and une("rec"): amis[4].corps.recoudre("l")

# ---------- À table
func _accessoires() -> void:
	if is_instance_valid(veste): return
	var g_ := P.combles.g
	veste = Outils.modele("inter_veste")
	g_.add_child(veste)
	veste.position = Vector3(-2.15, 1.28, -6.0)
	veste.rotation.y = .5
	for m in Outils.mailles(veste):
		var k := StandardMaterial3D.new()
		k.albedo_color = Color(.46, .24, .05)
		k.roughness = .85
		m.material_override = k
	ragout = MeshInstance3D.new()
	var d := CylinderMesh.new()
	d.top_radius = .056
	d.bottom_radius = .05
	d.height = .012
	ragout.mesh = d
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(.10, .032, .014)
	m.roughness = .12
	m.metallic_specular = .7
	m.normal_enabled = true
	var b := NoiseTexture2D.new()
	b.as_normal_map = true
	b.bump_strength = 5.
	b.noise = FastNoiseLite.new()
	b.noise.frequency = .02
	m.normal_texture = b
	ragout.material_override = m
	g_.add_child(ragout)
	for i in 6:
		var x := MeshInstance3D.new()
		var mo := SphereMesh.new() # des morceaux mous, à moitié noyés
		mo.radius = .012
		mo.height = .016
		x.mesh = mo
		x.scale = Vector3(1.2, .8, .75) * (.8 + .1 * i)
		x.position = Vector3(.034, .001, 0).rotated(Vector3.UP, i * 1.3) * (.5 + .1 * i)
		x.rotation = Vector3(i, i * 2., 0)
		var c := StandardMaterial3D.new()
		c.albedo_color = Color(.115, .040, .018)
		c.normal_enabled = true
		c.normal_texture = b
		c.uv1_scale = Vector3.ONE * .4
		c.roughness = .22
		x.material_override = c
		ragout.add_child(x)
	bague = MeshInstance3D.new()
	var to := TorusMesh.new()
	to.inner_radius = .0085
	to.outer_radius = .0112
	bague.mesh = to
	var or_ := StandardMaterial3D.new()
	or_.albedo_color = Color(.95, .68, .25)
	or_.metallic = 1.
	or_.roughness = .18
	bague.material_override = or_
	g_.add_child(bague)
func _pose_table() -> void:
	P.ciel.heure = 20.1
	_accessoires()
	veste.visible = true
	ragout.visible = true
	var bol: Vector3 = P.combles.bols[2].position
	ragout.position = bol + Vector3.UP * .034
	bague.position = bol + Vector3(.006, .026, .008)
	bague.rotation = Vector3(1.1, .4, .3)
	_dedans(Vector3(.62, .05, -3.02), Vector3(-1.4, 0., -6.6), 1.17)
	_siege(2, Vector3(-.75, .05, -4.95), Vector3(-.1, 0., -3.9))
	_siege(3, Vector3(-1.15, .05, -3.35), Vector3(-.1, 0., -3.9))
	_anselme_a(Vector3(-1.1, .05, -6.0), Vector3(-1.4, 0, -7.2))
func _plan_table(dt: float) -> void:
	var a: Node3D = P.anselme.o
	P.moi.tete.position.y = 1.17
	var bol: Vector3 = ragout.global_position
	_anime(a, dt, "cuisine" if t < 2.8 else "", c_(Vector3(-1.4, 1., -7.2)) if t < 2.8 else null)
	for i in 7: if t > .5 + i * .25 and une("ph%d" % i): _tirage(i + 2, c_([Vector3(1.5, 2.5, -2.2), Vector3(-.3, 2.3, -2.6), Vector3(-.1, 1.9, -4.1), Vector3(-.2, 1.5, -3.6), Vector3(1.8, 2.5, -5.4), Vector3(-2.6, 2.4, -2.4), Vector3(.6, 2.4, -5.9)][i]), amis[[2, 3, 2, 3, 3, 2, 3][i]].corps.os_monde("head"))
	_son("f", .3, "poele", c_(Vector3(-1.4, .8, -7.)), -12., 14.)
	for q in [1.2, 2.6]: if t > q and une("m%s" % q): Sons.jouer("manger", amis[2].global_position + Vector3.UP, -12., 1., 10.)
	if t > 5.0 and une("tinte"): Sons.jouer("loquet", bol, -14., 1.8, 8.)
	bague.visible = t > 4.6
	bague.position.y = P.combles.bols[2].position.y + lerpf(.026, .047, smoothstep(4.6, 5.6, t))
	if t > 5.4 and une("vient"): _anselme_a(Vector3(1.05, .05, -4.35), Vector3(.62, 0, -3.02)) # il n'a pas fait de bruit
	var but := c_(Vector3(-1.2, 1.2, -6.2))
	if t > 1.6 and t < 3.2: but = veste.global_position + Vector3.UP * .1
	if t >= 3.2: but = bol
	if t > 6.6: but = a.position + Vector3.UP * lerpf(1.44, 1.35, smoothstep(7.4, 9.6, t))
	_moi(but, dt, 3.2 if t < 6.6 else 5.)
	var serre := smoothstep(3.4, 5.6, t) * (1. - smoothstep(6.5, 6.8, t))
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 70. - 50. * serre - 44. * smoothstep(7.0, 10.6, t), 1. - exp(-dt * 6.))
	if t > 11.0: fait["noir"] = true

# ---------- Au-dessus
func _pose_dessus() -> void:
	P.ciel.heure = 21.35
	_dedans(Vector3(-2.6, .05, -4.6), Vector3(-2.5, 0., -6.0), .42)
	P.moi.pitch = 1.1
	if not is_instance_valid(fente):
		fente = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(.030, .40)
		fente.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1., .62, .30)
		fente.material_override = m
		P.combles.g.add_child(fente)
		fente.position = Vector3(-2.45, 2.583, -5.35)
		fente.rotation = Vector3(PI * .5, .12, 0)
	fente.visible = true
	fait["b"] = c_(Vector3(-2.45, 2.58, -5.35))
func _plan_dessus(dt: float) -> void:
	var b: Vector3 = fait.b
	var a := c_(Vector3(3.4, 2.58, -2.0))
	var nb := 9
	var ou := a.lerp(b, clampf((t - 1.2) / 5.2, 0., 1.))
	for i in nb:
		if t > 1.2 + i * .62 and une("p%d" % i):
			var q := a.lerp(b, float(i) / (nb - 1))
			Sons.jouer("pas_bois", q, 3., .78, 18.)
			if i % 2: Sons.jouer("grince", q, -13., .8, 12.)
			Effets.nuage(P, q + Vector3.DOWN * .06, .10, Color(.46, .38, .28, .30), Vector3.DOWN * .5, 7, 1.9)
	var m: StandardMaterial3D = fente.material_override
	var l := 1. - .45 * smoothstep(1.4, .3, ou.distance_to(b)) if t < 6.8 else 0.
	if t > 9.05 and t < 9.17: l = 9.
	m.albedo_color = Color(1., .62, .30) * l if l < 2. else Color(9., 9., 10.)
	_son("cl", 7.0, "grince", b, -10., 10.)
	_son("ph", 9.02, "declic", b, 4., 12.)
	if t > 9.05 and une("fl"): # quelqu'un prend une photo
		var e := OmniLight3D.new()
		e.light_color = Color(.9, .95, 1.)
		e.light_energy = 9.
		e.omni_range = 5.
		P.add_child(e)
		e.global_position = b + Vector3.DOWN * .12
		get_tree().create_timer(.12).timeout.connect(e.queue_free)
	P.moi.tete.position.y = .42
	_moi(ou.lerp(b, .25), dt, 2.6)
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 74. - 34. * smoothstep(6.8, 9., t), 1. - exp(-dt * 3.))
	if t > 9.9: fait["noir"] = true

# ---------- Le registre
func _pose_grenier() -> void:
	P.ciel.heure = 21.5
	amis[4].mort = true
	P.combles.tenir()
	_dedans(Vector3(-2.3, 2.69, -1.7), Vector3(.5, 2.69, -4.2))
	P.moi.lampe_on = true
	P.moi.armes.spot.light_color = Color(.26, .25, .22)
	P.moi.armes.spot.spot_angle = 48.
	_anselme_a(Vector3(.14, 2.66, -5.16), Vector3(.5, 2.66, -2.), true)
	P.anselme.o.visible = false
func _plan_grenier(dt: float) -> void:
	var a: Node3D = P.anselme.o
	var x := P.combles
	var ph := [x.tirages[0], x.tirages[1], x.tirages[5]]
	var o_ := P.moi.global_position
	var va := c_(Vector3(-.55, 2.69, -3.35)) if t < 6.8 else c_(Vector3(.55, 2.69, -2.98))
	var v := (va - o_) * Vector3(1, 0, 1)
	if t > .9 and v.length() > .06:
		P.moi.global_position += v.normalized() * minf(1.05, v.length() * 2.) * dt
		if int(t * 1.6) != int((t - dt) * 1.6): Sons.jouer("pas_bois", o_, -7., .95, 12.)
	var but := c_(Vector3(.4, 3.7, -4.5))
	var champ := 70.
	if t > 2.4: but = ph[0].global_position; champ = 44.
	if t > 3.9: but = ph[1].global_position; champ = 34.
	if t > 5.2: but = ph[2].global_position; champ = 25.
	if t > 6.8: but = c_(Combles.LIVRE + Vector3(.112, 0, -.02)); champ = 62.
	if t > 8.2: champ = 25.
	if t > 9.6: but = c_(Combles.LIVRE + Vector3(.112, 0, .085)); champ = 15.
	P.moi.tete.position.y = lerpf(1.53, 1.12, smoothstep(7.4, 8.8, t) * (1. - smoothstep(12.2, 12.8, t)))
	a.visible = t > 6.
	if t > 11.9 and une("tissu"): Sons.jouer("nylon", a.position + Vector3.UP, 2., .7, 14.)
	if t > 12.3: but = a.position + Vector3.UP * 1.3; champ = 58. - 26. * smoothstep(12.9, 14.6, t)
	_anime(a, dt, "", null)
	if t > 13.3 and une("vac"): Sons.jouer("declic", null, -6.)
	P.moi.lampe_on = not (t > 13.3 and t < 13.42 or t > 13.6 and t < 13.7 or t > 14.75)
	if t > 14.75: x.lampe.visible = false
	if t > 14.95 and une("un"):
		a.position = a.position.lerp(Vector3(o_.x, a.position.y, o_.z), .5)
		Sons.jouer("pas_bois", a.position, 5., .7, 14.)
		Sons.jouer("impact_chair", null, -2., .7)
	if t > 15.1: P.moi.lampe_on = true; but = a.position + Vector3.UP * 1.36; champ = 50.
	if t > 15.42: fait["noir"] = true
	_moi(but, dt, 4.2 if t < 12.3 else 9.)
	P.moi.cam.fov = lerpf(P.moi.cam.fov, champ, 1. - exp(-dt * 4.))
	x.veilleuse.visible = t < 14.75

# ---------- Lina
func _pose_dehors() -> void:
	P.ciel.heure = 22.4
	P.combles.veilleuse.visible = true
	var l: Array = R.clairiere(12., 21, 3.6, 1.5, .5)
	var vers := ((l[0] as Vector3) - (l[1] as Vector3)).normalized()
	fait["o"] = sol(l[1])
	fait["vers"] = vers
	_au_sol(sol(l[1] + vers * 3.5), l[1])
	P.moi.lampe_on = true
	P.moi.armes.spot.light_color = Color(.95, .90, .82)
	P.moi.armes.spot.spot_angle = 40.
	var x := _ami(3, sol(l[1]), P.moi.global_position)
	x.rotation.y = x.cible_r
	w.visible = false
	w.global_position = sol(l[1] - vers * 9.)
	P.veille.camera.vider()
func _plan_dehors(dt: float) -> void:
	var x: Joueur = amis[3]
	var o_: Vector3 = fait.o
	var vers: Vector3 = fait.vers
	w.gene = 0.
	if t < 1.35: w.global_position = sol(o_ - vers * lerpf(11., 2., t / 1.35))
	if t > .55 and une("vu"):
		poser(sol(o_ - vers * 8.), atan2(vers.x, vers.z))
		w.v = 9.
	if t > .55 and t < 1.35:
		w.leve = 0.
		w.regard = x.global_position + Vector3.UP
	if t > 1.35 and une("prend"):
		w.global_position = sol(o_ - vers * 1.6)
		w.leve = 1.
		w.v = 0.
		w.rotation.y = atan2(vers.x, vers.z) + .7
		w.passer("guette", 9.)
		x.rotation.y = w.rotation.y
		P.prises.saisir("ecartele", x, 1.)
	if t > 1.35: w.bouger(dt)
	if P.prises.tient(3): x.cible_p = x.global_position
	_son("g", .3, "bete_pas", w.global_position, 5., 40.)
	var vise_ := x.global_position + Vector3.UP * 1.35 if t < 1.35 else w.global_position + Vector3.UP * 1.7
	if t < 1.: P.moi.global_position = sol(P.moi.global_position - vers * .8 * dt, .02)
	if t > 2.6: P.moi.global_position = sol(P.moi.global_position + vers * 2.4 * dt, .02); _pas(2.6)
	if t > 3.7 and P.prises.cours.is_empty(): # elle n'a pas fini
		if une("vient"):
			w.etat = "film"
			w.vol = {}
			Sons.jouer("bete_cri", w.global_position + Vector3.UP * 2., 6., .9, 90.)
		w.regard = P.moi.tete.global_position
		w.leve = move_toward(w.leve, 0., dt * 4.)
		var r := (P.moi.global_position - w.global_position) * Vector3(1, 0, 1)
		w.rotation.y = lerp_angle(w.rotation.y, atan2(r.x, r.z), 1. - exp(-dt * 9.))
		avance(minf(11., w.v + 16. * dt), dt)
		if r.length() < 1.9:
			fait["noir"] = true
			t = maxf(t, 5.2)
	_moi(vise_, dt, 6.)
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 58., 1. - exp(-dt * 3.))
	if t > 5.5: fait["noir"] = true

# ---------- Sofiane
func _pose_main() -> void:
	super()
	P.ciel.heure = 22.75
	P.veille.camera.vider()

# ---------- Sous le lit
func _pose_dessous() -> void:
	P.ciel.heure = 23.7
	_dedans(Vector3(-.15, .05, -4.3), Vector3(-.15, 0., 0.), .27)
	fait["l"] = []
	for i in 3:
		var h = P.secte.groupe[i]
		h.visible = true
		h.costume(true)
		h.position = c_(Vector3([-1.7, 1.3, .1][i], .05, [-.5, -.5, -.35][i]))
		fait.l.append(h)
func _plan_dessous(dt: float) -> void:
	P.moi.tete.position.y = .27
	var pl := [[Vector3(-1.5, .05, -2.5), .5], [Vector3(1.0, .05, -2.2), 1.5], [Vector3(-.15, .05, -2.75), 2.7]]
	for i in 3:
		var h: Node3D = fait.l[i]
		var but := c_(pl[i][0])
		var v := (but - h.position) * Vector3(1, 0, 1)
		var va := 0.
		if t > pl[i][1] and v.length() > .08:
			va = minf(1.0, v.length() * 2.)
			h.position += v.normalized() * va * dt
			h.rotation.y = rotate_toward(h.rotation.y, atan2(v.x, v.z), dt * 5.)
			if fmod(t + i * .2, .62) < dt: Sons.jouer("pas_bois", h.position, 1., .8, 14.)
		elif t > 6.4 and i == 2:
			var r := P.moi.global_position - h.position
			h.rotation.y = rotate_toward(h.rotation.y, atan2(r.x, r.z), dt * 2.4)
		_anime(h, dt, "dort" if i == 2 and t > 7.2 else "", P.moi.global_position if i == 2 and t > 6.4 else but + Vector3.UP * 1.5, va)
	_son("gr", 5.6, "grince", c_(Vector3(-.15, 0, -2.8)), -4., 12.)
	_son("ny", 7.1, "nylon", c_(Vector3(-.15, 1, -2.8)), 2., 12.)
	var f: Node3D = fait.l[2 if t > 3.4 else 1 if t > 2. else 0]
	_moi(f.position + Vector3.UP * lerpf(.16, .75, smoothstep(7.2, 8.4, t)), dt, 3.)
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 66. - 14. * smoothstep(6., 8.6, t), 1. - exp(-dt * 3.))
	if t > 9.0: fait["noir"] = true

func _pose_lampe() -> void:
	super()
	P.ciel.heure = 1.3

# ---------- Le coup de feu
func _pose_blanc() -> void:
	P.ciel.heure = 6.8
	P.avalanche.vider()
	P.avalanche.set_process(false)
	var i := mini(46, chemin.size() - 6)
	fait["i"] = i
	_au_sol(chemin[i], chemin[i - 12])
	P.moi.visible = true
	P.moi.corps.visible = false
	P.moi.a_fusil = true
	P.moi.cartouches = 5
	P.moi.armes.visible = true
	P.moi.armes.choisir("fusil")
	P.moi.vise = true
	P.moi.lampe_on = true
	P.veille.camera.vider()
	var d := (chemin[i] - chemin[i - 14]).normalized()
	poser(chemin[i - 17], atan2(d.x, d.z))
	w.leve = 1.
	w.regard = P.moi.tete.global_position
	fait["x"] = i - 17.
func _plan_blanc(dt: float) -> void:
	var a = P.avalanche
	var i: float = fait.i
	if t > 1.0 and une("tir"):
		P.moi.armes.tir_fusil()
		a._partir(chemin)
		a.t = 1.2
		a.s = 0.
		a.v = 9.
		a.pris[1] = true
		a.pris[-1] = true
	if t > 1.5 and t < 2.7: w.regard = chemin[0] + Vector3.UP * 3. # elle tourne la tête la première
	if t > 2.7:
		w.regard = P.moi.tete.global_position
		w.leve = move_toward(w.leve, 0., dt * 3.)
		fait.x = minf(float(fait.x) + dt * lerpf(3., 10., smoothstep(2.7, 4., t)), i - 2.2)
		var q: Vector3 = a._lieu(fait.x) if a.active() else chemin[int(fait.x)]
		var av := w.global_position
		w.global_position = Vector3(q.x, lerpf(av.y, w.sol(q.x, q.z), 1. - exp(-dt * 14.)), q.z)
		w.v = Vector2(q.x - av.x, q.z - av.z).length() / maxf(dt, .001)
		w.rotation.y = lerp_angle(w.rotation.y, atan2(q.x - av.x, q.z - av.z), 1. - exp(-dt * 6.))
	if t > 3.0 and t < 7. and a.active(): a.v = maxf(a.v, 13.5)
	if t > 3.7 and une("t2"): P.moi.armes.tir_fusil()
	var dd: float = i - a.s if a.active() else 99.
	if dd < 1.2 and une("dessus"):
		P.veille.camera.salir(1.)
		P.moi.armes.cv += Vector3(9., 3., 6.)
		Sons.jouer("croute", null, 6., .5)
	if fait.has("dessus"):
		P.moi.tete.rotation.z += dt * 7.
		fait["td"] = float(fait.get("td", 0.)) + dt
		if fait.td > .28: fait["noir"] = true
	_moi(w.global_position + Vector3.UP * 1.4 if t < 1.6 or t > 2.6 else chemin[4] + Vector3.UP * 4., dt, 5.)
	if fait.has("noir"): a.vider()

# ---------- Le matin
func _pose_matin() -> void:
	P.ciel.heure = 9.2
	_accessoires()
	for i in [2, 3, 4]: amis[i].mort = true
	P.combles.tenir(true)
	veste.visible = true
	ragout.visible = true
	ragout.position = P.combles.bols[2].position + Vector3.UP * .034
	_dedans(Vector3(.62, .05, -3.02), Vector3(-.7, 0., -4.6), 1.17)
	_anselme_a(Vector3(-.95, .05, -5.1), Vector3(.62, 0, -3.))
	if not fait.has("pg"):
		var pg := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(.216, .298)
		pg.mesh = q
		var m := StandardMaterial3D.new()
		m.albedo_texture = P.combles.vue.get_texture()
		m.roughness = 1.
		m.metallic_specular = 0.
		pg.material_override = m
		P.combles.g.add_child(pg)
		pg.position = Vector3(.14, 1.014, -3.47)
		pg.rotation = Vector3(-PI * .5, .16, 0)
		fait["pg"] = pg
func _plan_matin(dt: float) -> void:
	P.moi.tete.position.y = 1.17
	var a: Node3D = P.anselme.o
	_anime(a, dt, "", null)
	var bol: Node3D = P.combles.bols[2]
	var u := smoothstep(5.4, 6.6, t) * (1. - smoothstep(8.2, 8.9, t))
	if une("b0"): fait["b"] = bol.position
	bol.position = (fait.b as Vector3).lerp(P.combles.g.to_local(P.moi.cam.global_transform * Vector3(0, -.13, -.24)), u * .8)
	ragout.position = bol.position + Vector3.UP * .034
	for q in [6.6, 7.4]: if t > q and une("m%s" % q): Sons.jouer("manger", null, -5., .95)
	_son("h", 1.0, "poele", c_(Vector3(-1.4, .8, -7.)), -14., 14.)
	_son("po", 8.8, "loquet", bol.global_position, -12., 1.)
	var but: Vector3 = a.position + Vector3.UP * 1.4
	if t > 1.9: but = veste.global_position
	if t > 3.4: but = ragout.global_position
	if t > 5.4 and t < 8.3: but = a.position + Vector3.UP * 1.45
	if t > 8.6: but = (fait.pg as Node3D).global_position + (fait.pg as Node3D).global_basis.y * -.06
	_moi(but, dt, 2.6)
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 66. - 40. * smoothstep(8.9, 10.2, t), 1. - exp(-dt * 4.))
	if t > 11.2:
		bol.position = fait.b
		(fait.pg as Node3D).visible = false
		fait["noir"] = true

# ---------- Jeudi
func _pose_jeudi() -> void:
	P.ciel.heure = 14.8
	for i in [2, 3, 4]: amis[i].mort = false
	var x: Joueur = amis[4]
	_robe(x.corps, 0)
	var a = P.anselme
	pos_a = a._perron(1.)
	_ami(4, pos_a, c_(Vector3(6., 0, 16.)))
	x.global_position = pos_a
	x.cible_p = pos_a
	_ami(2, c_(Vector3(4.7, 0, 13.6)), pos_a)
	_ami(3, c_(Vector3(7.0, 0, 13.0)), pos_a)
	_robe(amis[2].corps, 3)
	_robe(amis[3].corps, 1)
	_au_sol(c_(Vector3(6.0, 0., 17.)), pos_a)
	P.moi.armes.visible = false
	P.combles.allumer(false)
func _plan_jeudi(dt: float) -> void:
	var x: Joueur = amis[4]
	P.moi.armes.visible = false
	if P.moi.global_position.distance_to(pos_a) > 2.9:
		P.moi.global_position = sol(P.moi.global_position + (pos_a - P.moi.global_position).normalized() * 1.5 * dt, .02)
		_pas(1.75)
	_marcher(amis[2], c_(Vector3(4.2, 0, 10.8)), 1.2, dt)
	_marcher(amis[3], c_(Vector3(6.4, 0, 10.6)), 1.2, dt)
	x.cible_r = atan2(-(P.moi.global_position.x - pos_a.x), -(P.moi.global_position.z - pos_a.z))
	x.corps.poings.r = .05
	if x.tenu: x.tenu.visible = false
	x.salue = smoothstep(1.2, 2.1, t) # il lève la main, comme l'autre l'avait levée
	_son("cb", 1.0, "corbeau", pos_a + Vector3(18, 14, -12), -4., 130.)
	if t > 4.4: P.combles.allumer(true)
	var but := pos_a + Vector3.UP * 1.45
	if t > 4.6 and t < 6.4: but = c_(Vector3(0, 3.6, 0))
	_moi(but, dt, 3.)
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 64. - 34. * smoothstep(6.6, 9.4, t), 1. - exp(-dt * 4.))
	if t > 9.9: fait["noir"] = true
