extends "res://outils/cameras_film.gd"
## « Une garde » : une journée qui commence bien. Tout est vu par un seul joueur, rien par la bête.
var dit := Label.new()
var chemin := PackedVector3Array()
var DIRES := {
	"anselme": [[2.6, 6.6, "Vous dormez toujours du même côté."], [7.0, 9.6, "Moi aussi, avant."]],
	"photo": [], "toc": [], "main": [[3.2, 5.4, "Sofiane : Mais aide-moi, au lieu de rire !"]],
	"cercle": [[4.2, 7.4, "On vous a gardé une place."]],
}

func _plans() -> void:
	PLANS = [["saut", 2.9], ["saut2", 3.6], ["coulee", 10.4], ["anselme", 10.2], ["bois", 15.5], ["photo", 7.0], ["toc", 15.0], ["main", 14.6], ["lampe", 14.6], ["cercle", 9.4], ["titre", 3.4]]
	ouvertures = ["saut", "anselme", "bois", "photo", "toc", "main", "lampe", "cercle"]

func _suivant() -> void:
	if amis.is_empty(): return
	if not dit.is_inside_tree():
		noir.get_parent().add_child(dit)
		dit.add_theme_font_override("font", P.interface.police)
		dit.add_theme_font_size_override("font_size", 34)
		dit.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .75))
		dit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		dit.offset_top = -120
		P.interface.qualite = 4
		P.interface.regler()
	P.moi.armes.spot.shadow_enabled = true
	super()
	P.interface.teinte = .62
	rec.visible = n < PLANS.size() and PLANS[n][0] not in ["titre", "saut", "coulee"]

func _process(dt: float) -> void:
	if amis.is_empty() or not pret or n >= PLANS.size(): return
	P.avalanche.actualiser(dt)
	Sons.moi.piece = PLANS[n][0] == "toc"
	super(dt)
	if n >= PLANS.size(): return
	if P.arg.has("dbg") and int(t) != int(t - dt):
		var c = P.moi.corps
		print("DBG ", PLANS[n][0], " ", snappedf(t, .1), " moi ", P.moi.global_position, " vis ", c.is_visible_in_tree(), " bassin ", c.os_monde("pelvis"), " cast ", c._vues[0].cast_shadow if c._vues.size() else -1, " pant ", c.tenue.pantalon.is_visible_in_tree(), " tient ", P.prises.tient(P.moi.id), " w ", w.visible, " ", w.etat, " ", w.global_position, " D ", P.derive.o.global_position if is_instance_valid(P.derive.o) else "", " cam ", get_viewport().get_camera_3d().global_position, " skel ", c.sk.global_transform.basis.get_scale())
	if PLANS[n][0] == "lampe": P.veille.bande.set_shader_parameter("parasites", .14 if t < 11. else .3)
	var h: float = P.ciel.heure
	rec.text = "%s REC   24/12   %02d:%02d" % ["●" if fmod(t, 1.) < .6 else "  ", int(h), int(fmod(h, 1.) * 60.)]
	dit.text = ""
	for q in DIRES.get(PLANS[n][0], []): if t > q[0] and t < q[1]: dit.text = q[2]
func _filme(a: Vector3, b: Vector3, champ: float) -> void:
	voir(a, b, champ)
	P.moi.visible = true
func _pas(v := 1.7, db := -6.) -> void:
	if int(t * v) != int((t - get_process_delta_time()) * v): Sons.jouer("pas_neige", P.moi.global_position, db, 1., 20.)
func _son(k: String, quand: float, nom: String, ou = null, db := 0., portee := 40.) -> void:
	if t > quand and une("s_" + k): Sons.jouer(nom, ou, db, 1., portee)
func _au_sol(o_: Vector3, vers: Vector3) -> void:
	P.moi.global_position = sol(o_, .02)
	P.monde.suivre(P.moi.global_position)
	P.moi.rotation.y = atan2(-(vers.x - o_.x), -(vers.z - o_.z))
	P.moi.cam.current = true
	P.moi.lampe_on = false

# ---------- On s'amuse
func _tremplin(k: int, elan: float) -> Vector3:
	var T: Array = JSON.parse_string(FileAccess.get_file_as_string("res://carte/tremplins.json"))
	var s: Array = T[k]
	var d := Vector3(sin(s[2]), 0, cos(s[2]))
	var o_ := Vector3(s[0], 0, s[1]) - d * 6.4
	P.moi.global_position = sol(o_, .06)
	P.monde.suivre(P.moi.global_position)
	P.moi.rotation.y = atan2(-d.x, -d.z)
	P.moi.visible = true
	P.ski._paire(0, P.moi.id, o_, 0.)
	P.ski.cap = P.moi.rotation.y
	P.moi.velocity = d * elan
	P.moi.set_physics_process(true)
	P.moi.bouge = true
	P.auto_dir = Vector2.ZERO
	P.ski._pivot = Vector3.INF
	fait["d"] = d
	fait["lip"] = sol(Vector3(s[0], 0, s[1]))
	P.moi.corps.visible = true
	return d
func _pose_saut() -> void:
	P.ciel.heure = 14.6
	_tremplin(int(P.arg.get("t1", "13")), 11.5)
	var dd: Vector3 = fait.d
	var note := INF
	for a_ in range(6, 16):
		for s in [-4.5, -3., -2., 2., 3., 4.5]:
			var q := sol((fait.lip as Vector3) + dd * a_ + dd.cross(Vector3.UP) * s, 1.1)
			var x: float = R.arbres_sur(q, (fait.lip as Vector3) + Vector3.UP * 1.6, 1.) * 5. + (4. if R.couvert_par_sol(q, (fait.lip as Vector3) + Vector3.UP * 1.3) else 0.) + (3. if P.monde.interdit(q.x, q.z, .5) else 0.) + absf(a_ - 9.) * .15 + absf(absf(s) - 3.) * .2
			if x < note:
				note = x
				fait["c"] = q
func _plan_saut(_dt: float) -> void:
	var d: Vector3 = fait.d
	if t < .12: P.moi.velocity = d * 11.5 + Vector3(0, P.moi.velocity.y, 0)
	if t < 2.6: P.moi.pitch = -.04
	var c: Vector3 = fait.c
	P.moi.visible = true
	P.moi.corps.visible = true
	_filme(c + bouge(.6), P.moi.global_position + Vector3.UP * .9, clampf(74. - c.distance_to(P.moi.global_position) * 1.4, 44., 74.))
	cam.current = true
	if t > 2.8: _fin_ski()
func _pose_saut2() -> void:
	P.ciel.heure = 14.7
	_tremplin(int(P.arg.get("t2", "4")), 12.)
func _plan_saut2(_dt: float) -> void:
	if t < .12: P.moi.velocity = (fait.d as Vector3) * 12. + Vector3(0, P.moi.velocity.y, 0)
	P.moi.visible = true
	P.moi.corps.visible = true
	var o_ := P.moi.global_position
	var dv := P.moi.velocity * Vector3(1, 0, 1)
	var de := dv.normalized() if dv.length() > 1. else fait.d as Vector3
	fait["de"] = (fait.get("de", de) as Vector3).slerp(de, 1. - exp(-_dt * 2.5))
	_filme(sol(o_ - (fait.de as Vector3) * 4.2, 0.) * Vector3(1, 0, 1) + Vector3.UP * (o_.y + 1.9) + bouge(1.5), o_ + Vector3.UP * 1. + (fait.de as Vector3) * 1.5, 68.)
	cam.current = true
	P.moi.pitch = -.10
	if t > 3.5: _fin_ski()

# ---------- La montagne répond
func _pose_coulee() -> void:
	P.ciel.heure = 15.1
	var h := RandomNumberGenerator.new()
	h.seed = 3
	var note := -INF
	for i in 700:
		var q := Vector3(h.randf_range(-170, 170), 0, h.randf_range(-170, 170))
		if P.monde.pente(q.x, q.z) < .28 or P.monde.interdit(q.x, q.z, 1.5) or not P.lieux.libre(q.x, q.z, 12.): continue
		var l: PackedVector3Array = P.avalanche.tracer(q)
		if l.size() < 58: continue
		var gene := 0.
		for k in range(14, l.size(), 3):
			gene += P.troncs(l[k], 1.5).size() * 2. + (3. if P.monde.interdit(l[k].x, l[k].z, .7) else 0.)
		var x := minf(l.size(), 80.) * .25 + (l[0].y - l[-1].y) * .2 - gene
		if x > note:
			note = x
			chemin = l
	print("COULEE ", chemin.size(), " m, note ", note)
	P.avalanche.vider()
	P.avalanche.set_process(false)
	_au_sol(chemin[15], chemin[22])
	P.ski._paire(0, P.moi.id, chemin[15], 0.)
	P.moi.visible = true
	P.moi.corps.visible = true
	P.moi.corps.vue_complete(true)
	P.avalanche._partir(chemin)
	P.avalanche.pris[1] = true # il lui échappe
	fait["x"] = 15.
	fait["v"] = 1.
	P.moi.set_physics_process(false)
	P.ski.dehors = true
func _plan_coulee(dt: float) -> void:
	# Il file devant le nuage. Sa ligne est celle de la pente ; le corps, les skis et la neige sont ceux du jeu.
	if fait.has("fini"): return
	var a = P.avalanche
	var veut := 1.5 if t < 1.3 else clampf(11. + (a.s + 8.5 - float(fait.x)) * .8, 7., 16.) if t > 3. else 9.
	fait.v = lerpf(fait.v, veut, 1. - exp(-dt * 1.6))
	fait.x = minf(float(fait.x) + fait.v * dt, chemin.size() - 3.)
	var o_: Vector3 = a._lieu(fait.x)
	var ax: Vector3 = (a._lieu(float(fait.x) + 3.) - o_).normalized()
	o_ += ax.cross(Vector3.UP).normalized() * sin(float(fait.x) * .22) * 1.1
	o_ = sol(o_, .02)
	var av := P.moi.global_position
	P.moi.global_position = o_
	P.moi.velocity = (o_ - av) / maxf(dt, .001) if t > .1 else ax
	P.moi.rotation.y = lerp_angle(P.moi.rotation.y, atan2(-P.moi.velocity.x, -P.moi.velocity.z), 1. - exp(-dt * 5.))
	P.ski.cap = P.moi.rotation.y
	P.ski.vite = fait.v
	P.ski._effets(P.moi, .5, fait.v, false, .25, dt)
	P.moi.visible = true
	P.moi.corps.visible = true
	P.ski.corps[P.moi.id].poser(P.moi, dt)
	var c: Vector3
	if t < 3.4: # d'abord de dos, il entend
		c = sol(o_ - ax * 3.6 + ax.cross(Vector3.UP).normalized() * 1.3, 1.9)
		_filme(c + bouge(1.), a._lieu(minf(a.s, 6.)) + Vector3.UP * 1.5 if t > 1.5 and t < 2.6 else o_ + ax * 4. + Vector3.UP, 66.)
		if t > 1.5 and t < 2.7: _filme(sol(o_ + ax * 3.2 + ax.cross(Vector3.UP).normalized() * .8, 1.3) + bouge(1.), a._lieu(2.) + Vector3.UP * 2.5, 58.)
	else: # puis de face, le mur blanc derrière lui
		c = sol(a._lieu(float(fait.x) + 6.4) + ax.cross(Vector3.UP).normalized() * (.9 + .5 * sin(t * .7)), 1.35)
		_filme(c + bouge(3.), o_ + Vector3.UP * 1.25, 62.)
	cam.current = true
	if t > 10.33 and une("fini"):
		fait["noir"] = true
		P.avalanche.vider()
		P.ski._paire(0, 0, P.moi.global_position, 0.)
		P.ski.dehors = false
		P.ski.corps.erase(P.moi.id)

# ---------- Le voisin
func _pose_anselme() -> void:
	super()
	P.ciel.heure = 16.6
	P.moi.set_physics_process(false)
	var l: Transform3D = (P.lieux.L.meules.noeud as Node3D).global_transform
	var x = P.anselme
	x.o.position = x._perron(1.)
	fait["mur"] = l * Vector3(3.1, 0., 2.)
	x.o.rotation.y = atan2(fait.mur.x - x.o.position.x, fait.mur.z - x.o.position.z)
	_au_sol(l * Vector3(6.0, 0., 16.4), x.o.position)
	amis[2].visible = false
func _plan_anselme(dt: float) -> void:
	var x = P.anselme
	P.moi.armes.visible = false
	var d := P.moi.global_position.distance_to(x.o.position)
	if d > 2.35:
		P.moi.global_position = sol(P.moi.global_position + (x.o.position - P.moi.global_position).normalized() * 1.7 * dt, .02)
		_pas(1.75)
	var ici := P.moi.global_position
	_son("cb", 1.2, "corbeau", ici + Vector3(24, 14, -18), -2., 130.)
	_son("g1", 3.7, "grince_arbre", ici + Vector3(-9, 5, 6), -2., 60.)
	_son("n1", 5.1, "nylon", x.o.position + Vector3.UP * 1.2, 4., 16.)
	_son("p1", 5.7, "pas_neige", x.o.position, 0., 16.)
	_son("g2", 8.2, "grince_arbre", ici + Vector3(12, 6, 9), -5., 60.)
	# Il fait face au mur. Il se retourne trop tard, et d'un seul coup d'oeil.
	var tourne_ := smoothstep(5.0, 6.4, t)
	var v: Vector3 = P.moi.tete.global_position - x.o.position
	var mur: Vector3 = fait.mur
	x.o.rotation.y = lerp_angle(atan2(mur.x - x.o.position.x, mur.z - x.o.position.z), atan2(v.x, v.z), tourne_)
	x.o.geste("", false, false)
	x.o.marcher(0., dt, P.monde, 6., 1., 0., t > 5.2, x.o.basis.inverse() * v if t > 4.6 else Vector3.BACK)
	_moi(x.o.position + Vector3.UP * 1.58, dt, 3.)
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 72. - 34. * smoothstep(6.2, 9.6, t), 1. - exp(-dt * 4.))

# ---------- Entre les arbres
func _pose_bois() -> void:
	P.ciel.heure = 17.2
	var D = P.derive
	var h := RandomNumberGenerator.new()
	h.seed = int(P.arg.get("gr", "9"))
	for k in 900:
		var q := Vector3(h.randf_range(-150, 150), 0, h.randf_range(-150, 150))
		if P.monde.interdit(q.x, q.z, 1.) or not P.lieux.libre(q.x, q.z, 10.) or P.monde.eau(q.x, q.z) > -1e8 or P.monde.pente(q.x, q.z) > .3: continue
		P.moi.global_position = sol(q, .05)
		P.moi.rotation.y = h.randf() * TAU
		P.moi.tete.force_update_transform()
		if not D._choisir(P.moi, 27., 38.): continue
		fait["loin"] = D.get_meta("ici")
		var r := P.moi.rotation.y
		P.moi.rotation.y = atan2(-(fait.loin.x - q.x), -(fait.loin.z - q.z)) + .35
		if not D._choisir(P.moi, 12., 19.): continue
		fait["pres"] = D.get_meta("ici")
		fait["ici"] = P.moi.global_position
		break
	var ici: Vector3 = fait.ici
	var l: Vector3 = fait.loin
	_au_sol(ici, l)
	P.moi.rotation.y += 1.5
	P.moi.pitch = -.5
	var d := (l - ici).normalized()
	fait["cote"] = ici + d.rotated(Vector3.UP, 1.5) * 1.8
	var pr: Vector3 = fait.pres
	P.moi.global_position = sol(ici, .02)
	D._montrer(pr, atan2(ici.x - pr.x, ici.z - pr.z), false, 1.) # la photo est prise d'ici
	D.o.position = l
	D.o.rotation.y = atan2(ici.x - l.x, ici.z - l.z)
	D.actif = false
	print("BOIS ", l, " ", D.o.global_position, " ici ", ici, " visible ", D.o.is_visible_in_tree())
func _plan_bois(dt: float) -> void:
	P.moi.armes.visible = false
	var D = P.derive
	var l: Vector3 = fait.loin
	var p: Vector3 = fait.pres
	var ramasse: Vector3 = fait.cote
	D.o.geste("", false, false)
	D.o.marcher(0., dt, P.monde, 100., 1., 0., true, D.o.basis.inverse() * (P.moi.tete.global_position - D.o.position))
	for q in [.5, 1.5, 8.0]: if t > q and une("b%s" % q): Sons.jouer("buche", ramasse, -9., 1., 12.)
	var bas_ := ramasse + Vector3.UP * .25
	var but := bas_
	var k := 3.
	if t > 2.4 and t < 6.6: but = l + Vector3.UP * 1.35; k = 2.2
	elif t > 6.6 and t < 9.4: but = bas_
	elif t >= 9.4 and t < 12.6: but = p + Vector3.UP * 1.45; k = 3.4
	elif t >= 12.6 and t < 13.6: but = bas_ + Vector3.UP * .5; k = 7.
	elif t >= 13.6: but = p + Vector3.UP * 1.4; k = 8.
	if t > 7.4 and une("bouge"): # pendant qu'on ne regarde plus
		D.o.position = p
		D.o.rotation.y = atan2(fait.ici.x - p.x, fait.ici.z - p.z)
	if t > 13.1 and une("parti"):
		D.o.visible = false
		Sons.jouer("branche", p, -2., 1., 40.)
	var moi_ := P.moi.global_position
	if t < .3 and D.cliche == null or t > .1 and une("cliche"): # le tirage, une fois la forêt en place
		D.o.position = p
		D._prendre()
		D.o.position = l
	_son("n1", 2.3, "nylon", null, -4.)
	_son("g1", 3.4, "grince_arbre", moi_ + Vector3(8, 5, -7), 0., 60.)
	_son("n2", 6.5, "nylon", null, -5.)
	_son("b", 7.6, "pas_neige", p, 4., 40.)
	_son("b2", 8.3, "pas_neige", p, 4., 40.)
	_son("n3", 9.3, "nylon", null, -5.)
	_son("co", 10.3, "coeur", null, -8.)
	_son("g2", 14.2, "grince_arbre", moi_ + Vector3(-10, 6, 4), 0., 60.)
	_moi(but, dt, k)
	var serre := smoothstep(3.6, 5.6, t) * (1. - smoothstep(6.5, 6.9, t)) + .7 * smoothstep(10., 11.4, t) * (1. - smoothstep(12.5, 12.8, t))
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 74. - 55. * serre, 1. - exp(-dt * 6.))
	if t > 15.2: D.o.visible = false

# ---------- Devant la porte
func _pose_photo() -> void:
	P.ciel.heure = 18.5
	var D = P.derive
	D._epingler()
	var o_: Vector3 = D._photo.global_position
	var m: Dictionary = P.lieux.L.meules
	var d: Vector3 = (((m.porte as Vector3) - (m.dedans as Vector3)) * Vector3(1, 0, 1)).normalized()
	fait["d"] = d
	fait["y"] = o_.y - 1.5
	_au_sol(o_ + d * 3.4 + d.cross(Vector3.UP) * -.9, o_)
	P.moi.global_position.y = fait.y
	P.moi.lampe_on = true
func _plan_photo(dt: float) -> void:
	var ph: Vector3 = P.derive._photo.global_position
	P.moi.armes.visible = t < 2.4
	P.moi.armes.spot.light_color = Color(.30, .29, .27)
	var d: Vector3 = fait.d
	var u := smoothstep(.2, 3.2, t)
	var o_ := (ph + d * lerpf(3.4, .52, u) - d.cross(Vector3.UP) * lerpf(.9, 0., u))
	P.moi.global_position = Vector3(o_.x, float(fait.y), o_.z)
	if t < 2.8 and int(t * 1.7) != int((t - dt) * 1.7): Sons.jouer("pas_bois", P.moi.global_position, -8., 1., 14.)
	if t > 3.3 and une("papier"): Sons.jouer("page", ph, -8., 1., 8.)
	_moi(ph + Vector3.UP * .012, dt, 6.)
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 70. - 46. * smoothstep(2.6, 5.4, t), 1. - exp(-dt * 6.))
	_son("gr", 1.6, "grince", ph + Vector3.UP, -6., 20.)
	_son("n", 2.9, "nylon", null, -6.)
	if t > 5.2 and une("os"): Sons.jouer("branche", ph + d * 14., -4., .9, 60.)

# ---------- On frappe
func _pose_toc() -> void:
	P.ciel.heure = 21.6
	var b: Dictionary = P.veille.sites.poste
	var v: Dictionary
	for q in P.lieux.visites.values(): if q.nom == "poste": v = q
	var porte: Vector3 = b.points.porte
	var c: Vector3 = v.centre
	fait["b"] = b
	fait["porte"] = porte
	var d := ((porte - c) * Vector3(1, 0, 1)).normalized()
	fait["d"] = d
	fait["y"] = (v.g as Node3D).to_global(Vector3(0, v.hauteur, 0)).y
	b.ouvert = false
	b.porte.rotation.y = 0.
	P.monde.suivre(porte)
	P.moi.global_position = Vector3(c.x, fait.y, c.z) - d * .6
	P.moi.rotation.y = atan2(-d.x, -d.z) + 2.1
	P.moi.pitch = -.35
	P.moi.cam.current = true
	P.moi.lampe_on = false
	for q in P.derive._traces: if is_instance_valid(q): q.queue_free()
	P.derive._traces = []
	P.derive._venir(porte, d)
func _plan_toc(dt: float) -> void:
	P.veille.actualiser(dt)
	P.moi.armes.visible = t > 8.4
	var porte: Vector3 = fait.porte
	var d: Vector3 = fait.d
	var c: Vector3 = P.moi.global_position
	if t > .4 and une("feu"): Sons.jouer("poele", c - d * 1.2, -12., 1., 12.)
	for i in 3: if t > 2.6 + [0., .62, 1.5][i] and une("toc%d" % i): Sons.jouer("toc", porte + Vector3.UP * 1.4, 4., 1., 40.)
	porte.y = float(fait.y)
	_son("ch", 1.5, "grince", c + d.cross(Vector3.UP) * 2., -9., 14.)
	_son("n", 4.8, "nylon", null, -6.)
	_son("g", 10.9, "grince_arbre", porte + d * 14. + Vector3.UP * 5., 2., 70.)
	var but := porte + Vector3.UP * 1.4
	if t < 2.7: but = c - d * 1.4 + d.cross(Vector3.UP) * 1.2 + Vector3.UP * .8
	if t > 5.0 and t < 7.0:
		P.moi.global_position += (Vector3(porte.x, float(fait.y), porte.z) - d * .95 - c) * (1. - exp(-dt * 1.7))
		if int(t * 1.5) != int((t - dt) * 1.5): Sons.jouer("pas_bois", c, -9., 1., 12.)
	if t > 7.2 and une("ouvre"): P.veille._faire("poste", "porte", 1)
	if t > 8.4 and une("clic"):
		P.moi.lampe_on = true
		P.moi.armes.spot.light_color = Color(.5, .48, .44)
		P.moi.armes.spot.spot_angle = 34.
		Sons.jouer("declic", null, -6.)
	if t > 8.6 and t < 10.4: but = porte + d * 9. + Vector3.UP * 1.3 + d.cross(Vector3.UP) * sin((t - 8.6) * 2.) * 3.
	elif t >= 10.4: but = sol(porte + d * lerpf(2.6, 8.5, smoothstep(11.6, 13.2, t)))
	if t > 13.0 and une("loin"): Sons.jouer("bete_grogne", porte + d * 26., 4., 1., 120.)
	if t > 13.4: but = porte + d * 16. + Vector3.UP * 1.6
	if t > 10.6: P.moi.cam.fov = lerpf(P.moi.cam.fov, 74. - 40. * smoothstep(10.8, 12., t) * (1. - smoothstep(13.0, 13.5, t)), 1. - exp(-dt * 6.))
	_moi(but, dt, 2.6 if t < 3. or t > 8.6 else 4.)

# ---------- Le trou
func _pose_main() -> void:
	super()
	P.ciel.heure = 22.2
	P.moi.armes.spot.light_color = Color(.62, .59, .53)
	P.moi.armes.spot.spot_angle = 58.
	w.global_position = sol(Vector3(160, 0, 160))
func _plan_main(dt: float) -> void:
	var x: Joueur = amis[2]
	var d: Vector3 = fait.d
	w.gene = 0.
	if t < 2.0:
		_marcher(x, S[2][1] + d * 5., 1.4, dt)
		P.moi.global_position = sol(P.moi.global_position + d * 1.3 * dt, .02)
		_pas()
	if t > 2.0 and une("prend"):
		x.cible_p = x.global_position
		w.etat = "rode"
		P.prises.saisir("neige", x)
		P.prises.cours[2].main = true
	P.moi.armes.spot.light_color = Color(.62, .59, .53) * lerpf(1., .72, smoothstep(4., 5.5, t) * (0. if fait.has("tl") else 1.))
	if P.prises.tient(2): x.cible_p = x.global_position
	if w.visible and P.prises.cours.size(): w.bouger(dt)
	var tc: float = P.prises.cours[2].t if P.prises.cours.has(2) else 99.
	var fin_: bool = P.prises.cours.has(2) and P.prises.cours[2].suite == "dessous" or fait.has("fini")
	if tc > 6.7 and tc < 50.: fait["fini"] = true
	# on tourne autour pour lui faire face, puis on se jette sur ses mains
	var o_ := x.global_position
	var but := o_ + d * 1.9 - d.cross(Vector3.UP) * .55 if t > 2.6 else P.moi.global_position
	if tc > 3.4 and not fin_: but = o_ + d * 1.15
	if fin_: but = P.moi.global_position
	var v := (but - P.moi.global_position) * Vector3(1, 0, 1)
	var lat := P.moi.global_position - o_
	if t > 2.6 and v.length() > .08 and not fin_:
		var pas_ := v.normalized() * minf(2.1, v.length() * 2.) * dt
		if (P.moi.global_position + pas_ - o_).length() < 1.05: pas_ = lat.normalized().cross(Vector3.UP) * pas_.length() * signf(lat.cross(v).y + .001) * -1.
		P.moi.global_position = sol(P.moi.global_position + pas_, .02)
		_pas(2.2, -9.)
	if tc > 3.4 and not fin_: P.moi.tete.position.y = lerpf(P.moi.tete.position.y, .95, 1. - exp(-dt * 5.))
	if P.prises.manque.has(2) and une("bras"):
		P.veille.camera.salir(.45)
		P.moi.armes.cv += Vector3(4., 1., 2.)
	var vise_ := x.corps.os_monde("head") if P.prises.tient(2) and not fait.has("parti") else o_ + Vector3.UP * (1.3 if t < 2. else .1)
	if P.prises.cours.has(2) and P.prises.cours[2].fait.has("parti"):
		fait["parti"] = true
		if P.prises.cours[2].has("lueur") and is_instance_valid(P.prises.cours[2].lueur): fait["l"] = P.prises.cours[2].lueur.global_position
	if fait.has("parti"):
		x.visible = false
		vise_ = fait.get("l", o_)
	if fait.has("l") and not fait.has("tl"): fait["tl"] = t
	P.moi.lampe_on = not fait.has("tl") or t > float(fait.get("tl", 99.)) + 2.6
	_moi(vise_, dt, 6. if t > 2.2 else 3.4)
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 62., 1. - exp(-dt * 3.))

# ---------- Elle
func _pose_lampe() -> void:
	super._pose_fusil()
	P.ciel.heure = 22.6
	var l: Array = R.clairiere(17., int(P.arg.get("gl", "77")), 2.0, 1.5, .5)
	var dd: Vector3 = ((l[1] as Vector3) - (l[0] as Vector3)).normalized()
	_au_sol(l[0], l[1])
	poser(l[1], atan2(-dd.x, -dd.z))
	print("LAMPE ", l)
	P.moi.armes.choisir("lampe")
	P.moi.armes.spot.light_color = Color(.95, .91, .83)
	P.moi.armes.spot.spot_angle = 27.
	P.moi.lampe_on = true
	w.visible = true
	w.corps3d.modele.position.y = 0.
	w.corps3d.enfonce = 0.
	w.griffes_seules = true
	w.corps3d.hasard.seed = int(P.arg.get("gb", "4"))
	w.sens.hasard.seed = 11
	w.plan_force = "zigzag"
	_libre(P.moi.global_position, "guette")
func _plan_lampe(dt: float) -> void:
	P.moi.vise = false
	if not P.prises.tient(1):
		P.moi.invul = 1. if t < 8.6 else 0.
		w.gene = 0.
		w.sens.retenue = 0.
		w.sens._prendre(P.moi.global_position, "vue", 1)
		w.sens.vision = true
		if t < 1.7: # d'abord une forme, immobile, au bord de la lumière
			w.vit = 0.
			w.veut_leve = 1.
			w.leve = 1.
			w.regard = P.moi.tete.global_position
			w.etat = "guette"
		elif w.etat not in ["charge", "perce", "arc", "esquive", "plonge", "frappe", "avertit"]: w.passer("charge", 9.)
		if t > 1.7: w.penser(dt)
		w.bouger(dt)
		if t > 6.8 and w.etat in ["cache", "epie", "perce", "cherche", "fuit", "rode"] and une("revient"):
			w.passer("arc", 1.4)
			w.sens._prendre(P.moi.global_position, "vue", 1)
		if t > 8.6 and w.etat not in ["charge", "frappe", "esquive", "plonge"]: w.passer("charge", 9.)
		if t > 8.4: w.griffes_seules = false
		var r := w.global_position.distance_to(P.moi.global_position)
		if t > 8.8 and r < 2.9 and w.etat in ["charge", "frappe", "perce"] and une("prise"):
			w.etat = "guette"
			w.vol = {}
			P.prises.saisir("empoigne", P.moi, 1.)
		_moi(w.global_position + Vector3.UP * (1.5 if w.leve > .5 else .9), dt, 5.)
	else: w.bouger(dt)
	if P.prises.corps.has(1) and P.prises.corps[1].phase == "gisant" and P.prises.corps[1].t > .7: fait["noir"] = true

# ---------- La place
func _pose_cercle() -> void:
	super._pose_feux()
	P.ciel.heure = 23.6
	P.secte._voix.play()
	var feu: Vector3 = fait.feu
	var ax := (((fait.ou as Vector3) - feu) * Vector3(1, 0, 1)).normalized()
	var o_: Vector3 = sol(feu + ax * 1.9)
	P.moi.global_position = o_
	P.moi.tete.position.y = .38
	P.moi.pitch = .35
	fait["o"] = o_
	var i := 0
	for h in P.secte.groupe + [P.anselme.o]: # ils sont autour de lui, plus autour du feu
		var a := [-1.9, -1.25, -.62, .62, 1.25, 1.9, 0.][mini(i, 6)] as float
		h.position = P.anselme._sol(o_ + ax.rotated(Vector3.UP, a) * (1.75 if a != 0. else 1.45))
		h.rotation.y = atan2(o_.x - h.position.x, o_.z - h.position.z)
		i += 1
	fait["a"] = P.anselme.o.position
func _plan_cercle(dt: float) -> void:
	P.moi.armes.visible = false
	P.moi.lampe_on = false
	P.moi.tete.position.y = .38
	filtre_bete.visible = false
	var a: Vector3 = fait.a
	for h in P.secte.groupe + [P.anselme.o]:
		var v: Vector3 = P.moi.tete.global_position - h.position
		h.geste("", false, false)
		h.marcher(0., dt, P.monde, 5., 1., .35, true, h.basis.inverse() * v)
	for f in P.secte.feux:
		var l: OmniLight3D = f.get_node("Lum")
		l.light_energy = float(l.get_meta("base")) * 2.6 * (1. + .1 * sin(t * 11.3) + .05 * cos(t * 17.))
		l.omni_range = 9.
		l.shadow_enabled = false
	if t > 3.2 and une("masque"):
		P.anselme.o.habits.masque.visible = false
		Sons.jouer("os", a + Vector3.UP * 1.5, 0., 1., 20.)
		P.secte._voix.stop()
	var tour := Vector3(sin(t * .9), 0, cos(t * .9)) * 1.6
	var but := (P.moi.global_position + tour + Vector3.UP * 1.5) if t < 2.4 else a + Vector3.UP * 1.62
	_moi(but, dt, 2.4)
	P.moi.tete.rotation.z = lerpf(P.moi.tete.rotation.z, .16, 1. - exp(-dt * 2.))
	P.moi.cam.fov = lerpf(P.moi.cam.fov, 78. - 30. * smoothstep(3., 7., t), 1. - exp(-dt * 4.))
	filtre_bete.material.set_shader_parameter("ferme", 0.)
	noir.color.a = maxf(noir.color.a, 1. - smoothstep(.2, 1.2, t))
	if t > 7.9: fait["noir"] = true
