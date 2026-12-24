extends "res://outils/univers_film.gd"
## « Quatre caméras » : ce qu'on a retrouvé sur leurs poitrines, et entre les deux, ce que la bête regardait.
## Tout est joué par le jeu : ses prises, ses animations, ses effets. Rien n'est ajouté au montage.
const NOMS := {1: "MARC", 2: "SOFIANE", 3: "LINA", 4: "YANIS"}
const VUES := {boules = 1, skieur = 4, anselme = 1, pendue = 3, main = 1, jetee = 3, reveil = 4, boyau = 4, feux = 1, fusil = 1}
const BETE := ["pov_guet", "pov_course", "pov_repas"]
var amis := {}
var rec := Label.new()
var filtre_bete := ColorRect.new()
var filtre_perdu := ColorRect.new()
var oeil := Vector3.ZERO
var regard_ := Quaternion.IDENTITY
var coeur := 0.
var brule: ShaderMaterial

func _plans() -> void:
	PLANS = [["boules", 9.0], ["skieur", 7.2], ["anselme", 5.0], ["pov_guet", 8.2], ["pendue", 7.0], ["main", 9.0], ["pov_course", 5.6], ["jetee", 6.8], ["reveil", 5.0], ["boyau", 7.4], ["feux", 8.6], ["pov_repas", 7.0], ["fusil", 14.0], ["titre", 3.2]]
	ouvertures = ["boules", "anselme", "pov_guet", "pendue", "reveil", "feux", "pov_repas"]

func _ready() -> void:
	_plans()
	brule = ShaderMaterial.new()
	var s := Shader.new()
	s.code = "shader_type spatial;render_mode blend_add,unshaded,depth_draw_never;void fragment(){float f=pow(1.-abs(dot(NORMAL,VIEW)),1.6);ALBEDO=vec3(1.,.16,.02)*(.16+.75*f)*(.8+.2*sin(TIME*7.));}"
	brule.shader = s
	await _ready_univers()
	for i in [2, 3, 4]:
		var x := Joueur.new()
		x.partie = P
		x.id = i
		x.nom = NOMS[i].capitalize()
		x.variante = i - 1
		x.couleur = Partie.COULEURS[i - 1]
		P.add_child(x)
		P.joueurs[i] = x
		amis[i] = x
		x.visible = false
		x.set_physics_process(false)
	P.interface.teinte = .85
	P.interface.mouvement = .5
	var toile: CanvasLayer = noir.get_parent()
	for f in [[filtre_bete, "regard"], [filtre_perdu, "parasite"]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://ombres/%s.gdshader" % f[1])
		f[0].material = m
		f[0].size = noir.size
		f[0].visible = false
		toile.add_child(f[0])
		toile.move_child(f[0], 0)
	rec.add_theme_font_override("font", P.interface.police)
	rec.add_theme_font_size_override("font_size", 33)
	rec.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .6))
	rec.position = Vector2(74, 56)
	toile.add_child(rec)
	n = -1
	_suivant()

func _ami(i: int, o_: Vector3, vers: Vector3, lampe := false) -> Joueur:
	var x: Joueur = amis[i]
	x.visible = true
	x.set_physics_process(true)
	x.global_position = sol(o_)
	x.cible_p = x.global_position
	x.cible_r = atan2(-(vers.x - o_.x), -(vers.z - o_.z))
	x.rotation.y = x.cible_r
	x.lampe_on = lampe
	x.arme_vue = "lampe"
	x.pitch = 0.
	return x
func _marcher(x: Joueur, vers: Vector3, v: float, dt: float) -> void:
	var d := (vers - x.cible_p) * Vector3(1, 0, 1)
	if d.length() < .15: return
	x.cible_p = sol(x.cible_p + d.normalized() * minf(v * dt, d.length()))
	x.cible_r = atan2(-d.x, -d.z)
func _ranger() -> void:
	for x: Joueur in amis.values():
		x.visible = false
		x.set_physics_process(false)
		x.global_position = Vector3(190, 0, 190)
		x.cible_p = x.global_position
	P.prises.vider()
	P.moi.corps.recoudre("l")
	P.moi.corps.bander(false)
	P.moi.set_physics_process(false)
	P.moi.velocity = Vector3.ZERO
	P.moi.armes.visible = true
	P.moi.armes.rotation = Vector3.ZERO
	P.moi.armes.position = Vector3.ZERO
	P.moi.armes.choisir("lampe")
	P.moi.armes.spot.light_color = Color(1., .95, .86)
	P.moi.armes.spot.spot_angle = 27.
	P.moi.vise = false
	P.moi.viseur = Vector2.ZERO
	P.moi.corps.visible = true
	P.moi.corps.montrer_tete(true)
	P.moi.corps.vue_complete(false)
	P.moi.hauteur = 1.53
	P.moi.tete.position = Vector3(0, 1.53, -.06)
	P.moi.tete.rotation = Vector3.ZERO
	P.anselme.o.visible = false
	w.bas = false
	w.corps3d.enfonce = 0.
	w.corps3d.modele.position.y = 0.
	for m in Outils.mailles(w.corps3d.modele): m.visible = true
	w.corps3d.cache_tete = false
	P.veille.camera.vider()
	for h in P.secte.groupe: h.visible = false
	for x in _chauds: if is_instance_valid(x): x.material_overlay = null
	_chauds = []
func _suivant() -> void:
	if amis.is_empty(): return
	_ranger()
	super()
	if n >= PLANS.size(): return
	var k: String = PLANS[n][0]
	filtre_bete.visible = k in BETE
	filtre_perdu.visible = false
	rec.visible = VUES.has(k)
	P.interface.teinte = .85 if VUES.has(k) else 0.
	filtre_bete.material.set_shader_parameter("ferme", 0.)
	if k in BETE: _yeux_bete()

var _chauds := []
func _chauffer(x: Node) -> void: # les vivants brûlent dans ses yeux
	for m in Outils.mailles(x):
		if not m.name.begins_with("Pelage") and not "bois" in str(m.name).to_lower() and not "antler" in str(m.name).to_lower():
			m.material_overlay = brule
			_chauds.append(m)
func _yeux_bete() -> void:
	P.moi.visible = false
	for m in Outils.mailles(w.corps3d.modele): if m != w.corps3d.corps_m: m.visible = false
	oeil = w.global_transform * w.corps3d.p[w.corps3d.id.tete]
	coeur = 0.
func _par_ses_yeux(cible: Vector3, dt: float, champ := 84., avant := .30, k := 9.) -> void:
	var c := w.corps3d
	var te: int = c.id.tete
	var d := (w.global_basis * (c.q[te] * c.rq[te].inverse() * Vector3(0, -.06, 1.))).normalized()
	var o_ := w.global_transform * c.p[te] + d * avant + Vector3.UP * .05
	oeil = oeil.lerp(o_, 1. - exp(-dt * 16.)) if oeil.distance_to(o_) < 2. else o_
	var b := Basis.looking_at((cible - oeil).normalized(), Vector3.UP).get_rotation_quaternion()
	if une("regard_"): regard_ = b
	regard_ = regard_.slerp(b, 1. - exp(-dt * k))
	cam.current = true
	cam.near = .16
	cam.global_transform = Transform3D(Basis(regard_), oeil)
	cam.fov = champ
	var m: ShaderMaterial = filtre_bete.material
	coeur += dt * lerpf(1.1, 2.6, clampf(w.v / 9., 0., 1.))
	m.set_shader_parameter("vitesse", clampf((w.v - 2.) / 8., 0., 1.))
	m.set_shader_parameter("pouls", pow(maxf(0., sin(coeur * TAU)), 6.))
	if int(coeur) != int(coeur - dt * 1.1): Sons.jouer("coeur", oeil, -9., .7, 20.)

func _process(dt: float) -> void:
	if amis.is_empty() or not pret or n >= PLANS.size(): return
	P.t_jeu += dt
	P.prises.actualiser(dt)
	P.boules.actualiser(dt)
	P.remous.actualiser(dt)
	P.carnage.actualiser(dt)
	super(dt)
	if n >= PLANS.size(): return
	P.veille._film()
	var k: String = PLANS[n][0]
	if k == "main": P.veille.bande.set_shader_parameter("parasites", .10 if t < 6. else .3)
	if k in ["pov_course", "pov_repas"]: P.moi.global_position = sol(w.global_position - w.global_basis.z.normalized() * 3.)
	if VUES.has(k):
		var h: float = P.ciel.heure
		if k == "fusil": h = .2
		if k == "boyau": h = 23.63
		rec.text = "%s REC   CAM %d  %s   24/12  %02d:%02d:%02d" % ["●" if fmod(t, 1.) < .6 else "  ", VUES[k], NOMS[VUES[k]], int(h), int(fmod(h, 1.) * 60.), int(t) + 7]
	if fait.has("perdu"):
		filtre_perdu.visible = true
		filtre_perdu.material.set_shader_parameter("force", smoothstep(0., .05, t - float(fait.perdu)))
		rec.text = "SIGNAL PERDU"
func _perdre() -> void:
	if fait.has("perdu"): return
	fait["perdu"] = t
	t = maxf(t, float(PLANS[n][1]) - .85)
	fait["perdu"] = t
	Sons.jouer("talkie", null, 3., .8)

# ---------- 16 h. Ils jouent.
func _pose_boules() -> void:
	P.ciel.heure = 15.7
	var a: Vector3 = S[0][0]
	var b: Vector3 = S[0][1]
	var d := (b - a).normalized()
	var c := d.cross(Vector3.UP)
	P.moi.global_position = sol(a, .02)
	P.moi.rotation.y = atan2(-d.x, -d.z)
	P.moi.cam.current = true
	_ami(2, a + d * 3.4 + c * .35, a)
	_ami(3, a + d * 4.6 - c * 1.7, a)
	_ami(4, a + d * 6.4 + c * 2.2, a)
	fait["d"] = d
	fait["c"] = c
func _boule(de: int, o_: Vector3, but: Vector3, v := 14.) -> void:
	var d := but - o_
	var tps := Vector2(d.x, d.z).length() / v
	P.boules._partir(de, o_, Vector3(d.x / tps, d.y / tps + 4.9 * tps, d.z / tps))
	Sons.jouer("tissu", o_, -4., 1.4, 20.)
func _plan_boules(dt: float) -> void:
	var a: Vector3 = S[0][0]
	var d: Vector3 = fait.d
	var c: Vector3 = fait.c
	P.moi.lampe_on = false
	P.moi.armes.visible = false
	var tete := P.moi.tete.global_position
	if t > .7 and une("1"): _boule(1, tete + d * .5 - Vector3.UP * .1, amis[2].global_position + Vector3.UP * 1.62)
	if t > 1.35 and t < 2.4: amis[2].pitch = -.5 * sin((t - 1.35) * 3.)
	if t > 2.7 and une("2"): _boule(2, amis[2].global_position + Vector3.UP * 1.5 - d * .4, tete + Vector3(0, -.05, 0))
	if t > 2.9 and une("2b"): amis[2].corps.exterieur.sursaut = .8
	if t > 3.2: _marcher(amis[3], a + d * 4.4 + c * 2.4, 4.2, dt)
	if t > 4.1 and une("3"): _boule(1, tete + d * .5, amis[3].global_position + Vector3.UP * 1.3 + c * .7)
	if t > 4.9: _marcher(amis[4], a + d * 2.7 + c * .7, 4.6, dt)
	if t > 5.6 and une("4"): _boule(3, amis[3].global_position + Vector3.UP * 1.5 - d * .3, amis[4].global_position + Vector3.UP * 1.5)
	if t > 6.6 and une("5"): _boule(4, amis[4].global_position + Vector3.UP * 1.5 - d * .4, tete, 11.)
	if t > 7.2 and une("6"):
		P.veille.camera.salir(.7)
		P.veille.camera.taper(.5)
	var qui: Joueur = amis[2] if t < 3.5 else amis[3] if t < 5.0 else amis[4]
	if t < 3.3: amis[2].cible_r = atan2(d.x, d.z)
	_moi(qui.global_position + Vector3.UP * 1.35, dt, 4.2)

# ---------- 16 h 20. La descente, puis l'arbre.
func _pose_skieur() -> void:
	_pose_ski()
	P.ciel.heure = 16.3
	P.moi.corps.visible = true
	fait["dep"] = P.moi.global_position
func _plan_skieur(dt: float) -> void:
	if not fait.has("poste") and t < 6.: # la caméra attend plus bas, posée sur le bord
		R.img += 1
		R.tracer(dt)
		P.auto_dir = Vector2(0, -1)
	elif t < 3.7: R.img += 1; R.tracer(dt)
	var o_ := P.moi.global_position
	var f := Vector3(-sin(P.ski.cap), 0, -cos(P.ski.cap))
	if t > 1.2 and une("poste"):
		fait["ou"] = sol(o_ + f * 15. + f.cross(Vector3.UP) * 2.3, .75)
	if not fait.has("ou"): voir(sol(o_ - f * 5. + f.cross(Vector3.UP) * 1.6, 1.5) + bouge(), o_ + Vector3.UP * .9, 58.)
	else:
		var p: Vector3 = fait.ou
		voir(p + bouge(1.4), o_ + Vector3.UP * .8, clampf(16. / maxf(1.5, p.distance_to(o_)) * 14., 30., 64.) if t < 3.2 else clampf(rad_to_deg(2. * atan(1.7 / maxf(1., p.distance_to(o_)))), 9., 64.))
	P.moi.visible = true
	if t > 3.75 and une("chute"):
		P.auto_dir = Vector2.ZERO
		P.ski.tomber(P.moi, 9.)
	if t > 4.7 and une("rit"): Sons.jouer("rire_1", null, -5.)
	if t > 7.0: _fin_ski()

# ---------- Il y avait déjà quelqu'un.
func _pose_anselme() -> void:
	_fin_ski()
	P.ciel.heure = 16.9
	var x = P.anselme
	var ici: Vector3 = x._perron(1.)
	x.o.costume(false)
	x.o.visible = true
	x.o.position = ici
	var l: Transform3D = (P.lieux.L.meules.noeud as Node3D).global_transform
	var ou := l * Vector3(6.4, 0., 14.6)
	P.moi.global_position = sol(ou, .02)
	x.o.rotation.y = atan2(ou.x - ici.x, ou.z - ici.z)
	P.moi.rotation.y = atan2(-(ici.x - ou.x), -(ici.z - ou.z))
	P.moi.cam.current = true
	_ami(2, l * Vector3(5.0, 0., 9.6), ici)
func _plan_anselme(dt: float) -> void:
	var x = P.anselme
	P.moi.armes.visible = false
	var v: Vector3 = P.moi.global_position + Vector3.UP * 1.5 - x.o.position
	x.o.geste("ordonne" if t > .8 and t < 3.0 else "", false, false)
	x.o.marcher(0., dt, P.monde, 20., 1., 0., true, x.o.basis.inverse() * v)
	P.moi.global_position = sol(P.moi.global_position + (x.o.position - P.moi.global_position).normalized() * .8 * dt, .02)
	if int(t * 1.6) != int((t - dt) * 1.6): Sons.jouer("pas_neige", P.moi.global_position, -7., 1., 20.)
	_moi(x.o.position + Vector3.UP * 1.45, dt, 3.)

# ---------- La bête, déjà, les regarde.
func _pose_pov_guet() -> void:
	P.ciel.heure = 18.6
	var f: Dictionary = P.lieux.foyers[0]
	for x in P.lieux.foyers: if x.pos.distance_to(P.lieux.L.camp.p) < f.pos.distance_to(P.lieux.L.camp.p): f = x
	f.feu = 900.
	fait["feu"] = f.pos
	var m := 1e9
	for a in P.troncs(f.pos, 24.):
		if a.z < .15: continue
		var pied := Vector3(a.x, P.monde.sol(a.x, a.y), a.y)
		var d := ((f.pos as Vector3) - pied) * Vector3(1, 0, 1)
		if d.length() < 10.: continue
		var place: Vector3 = pied - d.normalized() * (a.z + .52)
		var tete: Vector3 = pied + d.normalized().cross(Vector3.UP) * .6 + Vector3.UP * 2.
		var nt: float = R.arbres_sur(tete, f.pos, .7) * 4. + absf(pied.y - f.pos.y - 1.) + absf(d.length() - 14.) * .3 + (8. if R.couvert_par_sol(tete, f.pos + Vector3.UP * .8) else 0.) + (5. if P.monde.interdit(place.x, place.z, .5) else 0.)
		if nt < m:
			m = nt
			fait["pied"] = pied
			fait["r"] = a.z
			fait["place"] = place
	var pied_: Vector3 = fait.pied
	poser(fait.place, atan2(f.pos.x - pied_.x, f.pos.z - pied_.z))
	w.arbre = pied_
	w.rayon_tronc = fait.r
	w.leve = 1.
	w.cote = -1.
	w.etat = "epie"
	w.corps3d.guet_bas = false
	w.corps3d.faire("epie_entre_d", 0.)
	for i in 3:
		var q: Vector3 = f.pos + Vector3(1.6, 0, 0).rotated(Vector3.UP, i * 2.1 + .7)
		_chauffer(_ami(i + 2, q, f.pos).corps)
func _plan_pov_guet(dt: float) -> void:
	var f: Vector3 = fait.feu
	w.regard = f + Vector3.UP
	if w.corps3d.geste == "": w.etat = "epie"
	_par_ses_yeux(f + Vector3.UP * .8 + Vector3(sin(t * .7) * .5, 0, 0), dt, lerpf(72., 27., smoothstep(2.4, 7., t)), .22, 3.)
	filtre_bete.material.set_shader_parameter("gain", 1.5)
	filtre_bete.material.set_shader_parameter("ferme", maxf(smoothstep(.5, .0, t), pow(maxf(0., 1. - absf(t - 4.6) * 9.), 2.)))
	for q in [.8, 3.1, 5.6]: if t > q and une("s%s" % q): Sons.jouer("bete_souffle", oeil, -4., .75, 20.)
	if t > 6.6 and une("tourne"): amis[3].cible_r += 2.6 # l'une d'eux se retourne

# ---------- 21 h. Ce qui est dans l'arbre.
func _pose_pendue() -> void:
	P.ciel.heure = 21.2
	for b in P.carnage.anciennes: if is_instance_valid(b) and b.has_meta("hissee"): fait["b"] = b
	var b: Bete = fait.b
	b.visible = true
	var pied: Vector3 = b.get_meta("hissee")
	fait["pied"] = pied
	var m := 1e9
	for i in 24:
		var q := sol(pied + Vector3.BACK.rotated(Vector3.UP, i * TAU / 24.) * 8.)
		var v := (b.global_transform * (b.modele.transform * (b.chute.centre as Vector3)) - pied) * Vector3(1, 0, 1)
		var nt: float = R.arbres_sur(q + Vector3.UP * 1.5, pied + Vector3.UP * 3., .8) * 4. + absf(q.y - pied.y) + (6. if P.monde.interdit(q.x, q.z, .6) else 0.) - (q - pied).normalized().dot(v.normalized()) * 2.
		if nt < m: m = nt; fait["ou"] = q
	P.moi.global_position = sol(fait.ou, .02)
	P.moi.rotation.y = atan2(-(pied.x - fait.ou.x), -(pied.z - fait.ou.z)) + .3
	P.moi.pitch = -.35
	P.moi.lampe_on = true
	P.moi.cam.current = true
func _plan_pendue(dt: float) -> void:
	var b: Bete = fait.b
	var pied: Vector3 = fait.pied
	var haut: Vector3 = b.global_transform * (b.modele.transform * (b.chute.centre as Vector3))
	if t < 3.6: P.moi.global_position = sol(P.moi.global_position + (pied - P.moi.global_position).normalized() * 1.25 * dt, .02)
	if t < 3.6 and int(t * 1.7) != int((t - dt) * 1.7): Sons.jouer("pas_neige", P.moi.global_position, -5., 1., 20.)
	for q in [2.2, 3.1, 3.9, 4.6]:
		if t > q and une("g%s" % q):
			Effets._gouttes(P, pied + Vector3.UP * 2.9, Vector3.DOWN, 2, .3)
			Effets.tache(P, pied, .10, .7)
			Sons.jouer("goutte", pied, -2., .8, 20.)
	_moi((pied + Vector3.UP * .1).lerp(haut, smoothstep(3.7, 4.8, t)), dt, 2.6)
	if t > 4.7 and une("souffle"): Sons.jouer("essouffle", null, -4., 1.05)

# ---------- 22 h. La main.
func _pose_main() -> void:
	P.ciel.heure = 21.9
	if S.size() < 3: S.append(R.clairiere(11., 57, 2.2, 1.5, .4))
	var a: Vector3 = S[2][0]
	var b: Vector3 = S[2][1]
	var d := (b - a).normalized()
	fait["d"] = d
	print("MAIN ", a, " ", b)
	P.moi.global_position = sol(a + d * .4, .02)
	P.moi.rotation.y = atan2(-d.x, -d.z)
	P.moi.lampe_on = true
	P.moi.cam.current = true
	_ami(2, a + d * 2.7, b, true)
	P.moi.armes.spot.light_color = Color(.36, .34, .31)
	P.moi.armes.spot.spot_angle = 40.
	w.visible = false
	w.global_position = sol(b)
	w.corps3d.hasard.seed = 5
func _plan_main(dt: float) -> void:
	var x: Joueur = amis[2]
	var d: Vector3 = fait.d
	w.gene = 0.
	if t < 2.0:
		_marcher(x, S[2][1] + d * 5., 1.4, dt)
		P.moi.global_position = sol(P.moi.global_position + d * 1.4 * dt, .02)
	elif t > 2.7:
		var but := x.global_position + d * .5 - d.cross(Vector3.UP) * 1.9
		var v := (but - P.moi.global_position) * Vector3(1, 0, 1)
		if v.length() > .1: P.moi.global_position = sol(P.moi.global_position + v.normalized() * minf(1.35, v.length()) * dt, .02)
	if t > 2.7: P.moi.cam.fov = lerpf(P.moi.cam.fov, 60., 1. - exp(-dt * 8.))
	if t < 2.6 and int(t * 1.7) != int((t - dt) * 1.7): Sons.jouer("pas_neige", P.moi.global_position, -5., 1., 20.)
	if t > 2.05 and une("prend"):
		x.cible_p = x.global_position
		w.etat = "rode"
		P.prises.saisir("neige", x)
		P.moi.armes.cv += Vector3(2., .5, 1.)
	if P.prises.cours.has(2): # l'essentiel : le bras, pas la tête
		if P.prises.cours[2].suite == "saisit": P.prises.cours[2].tete = false
	if P.prises.tient(2): x.cible_p = x.global_position
	if w.visible: w.bouger(dt)
	if P.prises.manque.has(2) and t > 8.0: _perdre()
	if P.prises.manque.has(2) and une("cri"):
		P.moi.armes.cv += Vector3(3., -1., 2.)
		P.veille.camera.salir(.35)
	var ou := x.global_position + Vector3.UP * (1.3 if t < 2.2 else .35)
	if P.prises.tient(2) and P.prises.corps[2].bas > .5: ou = x.global_position + d * .95 + Vector3.UP * .2
	_moi(ou, dt, 3.4 if t < 2.1 else 6.)

# ---------- Ce qu'elle voit quand elle court.
func _pose_pov_course() -> void:
	P.ciel.heure = 22.1
	var l := []
	for g_ in range(60, 90): # un couloir de trente mètres sans rocher ni tronc
		var e: Array = R.clairiere(30., g_, 1.9, 1.3, .9)
		var ok := (e[0] as Vector3).length() > 1.
		for i in 31: if P.monde.interdit(lerpf(e[0].x, e[1].x, i / 30.), lerpf(e[0].z, e[1].z, i / 30.), 1.): ok = false
		if ok:
			l = e
			break
	if l.is_empty(): l = S[1]
	print("COURSE ", l)
	var a: Vector3 = l[0]
	var b: Vector3 = l[1]
	var d := (a - b).normalized()
	P.moi.global_position = sol(b)
	P.monde.suivre(b)
	poser(b, atan2(d.x, d.z))
	w.v = 5.
	w.corps3d.vu.clear()
	fait["d"] = d
	var x := _ami(3, a, a + d * 5.)
	_chauffer(x.corps)
	Sons.jouer("bete_grogne", w.global_position, 0., .8, 60.)
func _plan_pov_course(dt: float) -> void:
	var x: Joueur = amis[3]
	var but := x.global_position
	var r := w.global_position.distance_to(but)
	w.vit = 9.
	_vers(but + (fait.d as Vector3).cross(Vector3.UP) * 1.8 * sin(t * 2.3) * clampf((r - 5.) / 12., 0., 1.), dt, 3.)
	if r > 1.7: avance(lerpf(5., 9.2, smoothstep(0., 1.4, t)), dt)
	else: w.v = 0.
	w.regard = but + Vector3.UP * 1.3
	w.ouv = smoothstep(9., 3., r)
	if r < 11.: x.cible_r = atan2(-(w.global_position.x - but.x), -(w.global_position.z - but.z)) # elle se retourne, trop tard
	if r < 5. and une("cri"): Sons.jouer("bete_cri", oeil, 5., .8, 80.)
	if r < 5.: x.corps.exterieur.sursaut = 1.
	_par_ses_yeux(but + Vector3.UP * lerpf(1.0, 1.45, smoothstep(9., 2., r)), dt, lerpf(78., 98., smoothstep(0., 2., t)), .62, 8.)
	filtre_bete.material.set_shader_parameter("gain", 1.45)
	if r < 1.75 and une("fin"): t = maxf(t, float(PLANS[n][1]) - .03)

# ---------- 22 h. Lina.
func _pose_jetee() -> void:
	P.ciel.heure = 22.1
	var a: Vector3 = S[1][0]
	var b: Vector3 = S[1][1]
	var d := (b - a).normalized()
	P.moi.global_position = sol(a, .05)
	P.moi.rotation.y = atan2(-d.x, -d.z)
	P.moi.lampe_on = true
	P.moi.cam.current = true
	P.moi.set_physics_process(true)
	P.moi.bouge = false
	poser(a + d * 2.3, atan2(-d.x, -d.z))
	w.leve = 1.
	w.corps3d.vu.clear()
	w.corps3d.jouer("repos", 0.)
	w.corps3d.hasard.seed = 3
	w.etat = "guette"
	P.prises.saisir("empoigne", P.moi, 1.)
func _plan_jetee(dt: float) -> void:
	w.gene = 0.
	if P.prises.cours.is_empty(): # elle a fini : elle regarde, puis s'en va
		w.etat = "film"
		w.veut_leve = 1. if t < 4.9 else 0.
		w.leve = move_toward(w.leve, w.veut_leve, dt * 1.4)
		if t > 5.4:
			w.vit = 4.
			w.tourner_vers(w.global_position + (S[1][1] - S[1][0]), dt, 3.)
			avance(lerpf(w.v, 4., dt * 3.), dt)
		w.regard = P.moi.tete.global_position
	else: w.bouger(dt)
	if t > 6.1: _perdre()

# ---------- Yanis, dessous.
func _pose_reveil() -> void:
	P.ciel.heure = 23.4
	var f := g.fond(2)
	P.moi.global_position = f
	var c: Array = g.plan.chemins.sortie_mine.points
	var q := g.local_(c[0][0], c[0][1])
	P.moi.global_position = f.lerp(q, .35)
	P.moi.global_position.y = g.sol(P.moi.global_position.x, P.moi.global_position.z) + .02
	P.moi.rotation.y = atan2(-(f.x - P.moi.global_position.x), -(f.z - P.moi.global_position.z)) + 1.2
	P.moi.pitch = -.6
	P.moi.cam.current = true
	P.moi.corps.visible = false
	P.moi.hauteur = .9
	P.moi.tete.position.y = .7
	fait["f"] = P.separe._decals[5].global_position
	fait["bas"] = P.moi.global_position
	P.moi.armes.spot.spot_angle = 60.
func _plan_reveil(dt: float) -> void:
	P.moi.lampe_on = t > .9 and not (t > 1.05 and t < 1.2 or t > 1.5 and t < 1.56)
	if t > .85 and une("clic"): Sons.jouer("declic", null, -4., 1.2)
	if t > .2 and une("souffle"): Sons.jouer("essouffle", null, -2., .95)
	P.moi.tete.position.y = lerpf(.7, 1.45, smoothstep(1.6, 3., t))
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 58., 1. - exp(-dt * 2.))
	_moi(fait.f + Vector3.UP * .3 if t > 1.9 else (fait.bas as Vector3) + Vector3(.6, .1, .8), dt, 1.7)
	if t > 3.6 and une("os"): Sons.jouer("os", P.moi.global_position + Vector3(4, 0, 4), -2., .7, 40.)

# ---------- 23 h. Ils sont tous là.
func _pose_feux() -> void:
	P.ciel.heure = 23.2
	var s = P.secte
	var feu: Vector3 = s.feux[0].global_position
	for f in s.feux: f.visible = true
	fait["feu"] = feu
	for i in s.groupe.size():
		var h = s.groupe[i]
		h.visible = true
		h.costume(true)
		h.position = P.anselme._sol(feu + Vector3(0, 0, 1.75).rotated(Vector3.UP, i * TAU / 7.))
		h.rotation.y = atan2(feu.x - h.position.x, feu.z - h.position.z)
	var a = P.anselme.o
	a.visible = true
	a.costume(true)
	a.position = P.anselme._sol(feu + Vector3(0, 0, 1.75).rotated(Vector3.UP, 6. * TAU / 7.))
	a.rotation.y = atan2(feu.x - a.position.x, feu.z - a.position.z)
	var m := 1e9
	for i in 36:
		var q := sol(feu + Vector3.BACK.rotated(Vector3.UP, i * TAU / 36.) * 5.7)
		var nt: float = R.arbres_sur(q + Vector3.UP * 1.2, feu, .35) * 4. + absf(q.y - feu.y) * 1.5 + (5. if P.monde.interdit(q.x, q.z, .5) else 0.) + (4. if R.couvert_par_sol(q + Vector3.UP * 1.1, feu + Vector3.UP * .6) else 0.)
		if nt < m: m = nt; fait["ou"] = q
	P.moi.global_position = sol(fait.ou, .02)
	P.moi.rotation.y = atan2(-(feu.x - fait.ou.x), -(feu.z - fait.ou.z))
	P.moi.cam.current = true
	P.moi.corps.visible = false
	P.moi.tete.position.y = 1.05
	s._voix.global_position = feu + Vector3.UP
	s._voix.play()
func _plan_feux(dt: float) -> void:
	var feu: Vector3 = fait.feu
	P.moi.armes.visible = t > 7.0
	P.moi.lampe_on = t > 7.0
	if t > 7.0 and une("clic"):
		Sons.jouer("declic", null, -2., 1.)
		P.moi.armes.spot.light_color = Color(.6, .56, .5)
	var tous: Array = P.secte.groupe + [P.anselme.o]
	var vu := t > 5.3 # une branche craque : ils se tournent ensemble
	if vu and une("branche"):
		Sons.jouer("branche", P.moi.global_position, 2., 1., 30.)
		P.secte._voix.stop()
	for i in tous.size():
		var h = tous[i]
		h.geste("prie" if not vu else "", false, false)
		var vers: Vector3 = (P.moi.tete.global_position if vu else feu + Vector3.UP) - h.position
		if vu and t > 5.45 + .03 * i: h.rotation.y = lerp_angle(h.rotation.y, atan2(vers.x, vers.z), 1. - exp(-dt * 7.))
		h.marcher(0., dt, P.monde, 30., 1., 0. if not vu else -.1, vu, h.basis.inverse() * vers)
	for f in P.secte.feux:
		var l: OmniLight3D = f.get_node("Lum")
		l.light_energy = float(l.get_meta("base")) * (1. + .1 * sin(t * 11.3) + .05 * cos(t * 17.))
	if t > 7.2 and une("os"):
		P.anselme.o.habits.masque.visible = false # l'un d'eux enlève son crâne. On le connaît.
		Sons.jouer("os", P.anselme.o.position + Vector3.UP * 1.5, 0., 1.2, 25.)
	_moi((feu + Vector3.UP * .95).lerp(P.anselme.o.position + Vector3.UP * 1.55, smoothstep(6., 7., t)), dt, 3.)
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 80. - 38. * smoothstep(6., 7.4, t), 1. - exp(-dt * 6.))
	if t > 8.3: fait["noir"] = true

# ---------- Elle mange. Une lumière, au loin.
func _pose_pov_repas() -> void:
	P.secte._voix.stop()
	P.ciel.heure = 23.6
	var a: Vector3 = S[0][0]
	var b: Vector3 = S[0][1]
	var d := (a - b).normalized()
	for x in P.carnage.anciennes:
		if is_instance_valid(x) and x.espece == "cerf" and not x.has_meta("hissee") and not fait.has("proie"): fait["proie"] = x
	var c: Bete = fait.proie
	fait["ici"] = c.global_transform
	var centre := c.lieu()
	P.moi.global_position = sol(b)
	P.monde.suivre(b)
	c.global_position += sol(b) - Vector3(centre.x, P.monde.sol(centre.x, centre.z) + P.monde.neige(centre.x, centre.z) * .5, centre.z)
	poser(b - d * 2.3, atan2(d.x, d.z))
	_chauffer(c) # encore tiède
	w.etat = "depece"
	w.corps3d.jouer("mange", 0.)
	w.corps3d.vu.clear()
	Effets.giclure(P, sol(b, .3), Vector3.UP, 1.2)
	var x := _ami(4, a + d * 2., b)
	_chauffer(x.corps)
	x.visible = false
func _plan_pov_repas(dt: float) -> void:
	var b := sol(S[0][1], .25)
	var x: Joueur = amis[4]
	w.regard = b
	var leve := smoothstep(3.9, 4.7, t)
	if t > 3.6 and une("son"): Sons.jouer("branche", x.global_position, 6., 1., 90.)
	if t > 3.8: x.visible = true; _marcher(x, S[0][0], 1.1, dt)
	if t > 4. and une("tete"):
		w.etat = "film"
		w.corps3d.jouer("attend", .4)
	for q in [.4, 1.3, 2.3, 3.1]:
		if t > q and une("m%s" % q):
			Sons.jouer("bete_mange", b, 2., .85, 30.)
			Effets._gouttes(P, b + Vector3.UP * .2, Vector3.UP, 10, 1.6)
	_par_ses_yeux(b.lerp(x.global_position + Vector3.UP * 1.3, leve) + Vector3(sin(t * 5.) * .05, 0, 0) * (1. - leve), dt, lerpf(76., 34., smoothstep(4.8, 6.6, t)), .56, 5.)
	filtre_bete.material.set_shader_parameter("gain", 1.15)
	if t > 5.6 and une("grogne"): Sons.jouer("bete_grogne", oeil, 3., .7, 50.)
	if t > 6.95: (fait.proie as Bete).global_transform = fait.ici

# ---------- Minuit. Marc a encore cinq cartouches.
func _pose_fusil() -> void:
	super()
	P.ciel.heure = 19.0
	P.moi.set_physics_process(true)
	P.moi.bouge = false
	w.griffes_seules = false
	w.vie = 1e6
func _plan_fusil(dt: float) -> void:
	if not P.prises.tient(1):
		if t > 6.6: w.griffes_seules = false
		else: w.griffes_seules = true
		P.moi.vise = t < 9.
		w.gene = 0.
		w.sens.retenue = 0.
		w.penser(dt)
		w.bouger(dt)
		if w.etat == "prise": return
		if w.etat not in ["charge", "esquive", "plonge", "guette", "recule", "avertit", "frappe"]:
			_libre(P.moi.global_position, "guette")
			w.passer("charge", 9.)
		var r := w.global_position.distance_to(P.moi.global_position)
		_moi(w.global_position + Vector3.UP * 1.05, dt, 5.5 if w.etat != "esquive" else 2.6)
		for q in [1.7, 4.0, 6.2]: if t > q and w.etat != "plonge" and une("tir%s" % q): P.moi.armes.tir_fusil()
		if t > 6.6 and r < 2.7 and w.etat in ["charge", "guette", "avertit", "frappe"] and une("bras"):
			w.etat = "guette"
			w.vol = {}
			P.prises.saisir("arrache", P.moi)
	else:
		w.bouger(dt)
		if P.prises.manque.has(1) and une("arrache"): fait["ta"] = t
		if fait.has("ta") and t > float(fait.ta) + 1.5: _perdre()

func _pose_boyau() -> void:
	super()
	P.moi.armes.spot.spot_angle = 34.
func _plan_boyau(dt: float) -> void:
	if une("avance"):
		for i in 45: # elle est déjà en route
			super(1. / 30.)
			t += 1. / 30.
	super(dt)
