extends RefCounted
## Toute l'histoire, vue par un joueur, pour la regarder sans y jouer. Rien n'est ajouté : c'est le jeu.
var P: Partie
var H: Histoire
var e
var noir := ColorRect.new()
var vise := Vector3.ZERO
var suit := Callable()
var raide := 3.2
var actif := true
var _tr := 0.
var geles := []              # des bêtes qui attendent qu'on ait ouvert les yeux

func _img() -> void:
	await e.get_tree().process_frame
	var dt: float = e.get_process_delta_time()
	P.moi.vie = 100.
	P.moi.invul = 9.
	P.moi.chaleur = 90.
	P.moi.faim = 80.
	for x in geles:
		x[0].repos = true
		x[0].global_position = x[1]
	if not actif: return
	if suit.is_valid(): vise = suit.call()
	if vise == Vector3.ZERO: return
	_tr += dt
	var v := vise - P.moi.tete.global_position
	var k := 1. - exp(-dt * raide)
	P.moi.rotation.y = lerp_angle(P.moi.rotation.y, atan2(-v.x, -v.z) + .012 * sin(_tr * 1.3), k)
	P.moi.pitch = lerpf(P.moi.pitch, atan2(v.y, Vector2(v.x, v.z).length()) + .008 * sin(_tr * 1.9), k)
func att(s: float) -> void:
	var a := P.t_jeu
	while P.t_jeu - a < s: await _img()
func regarde(q, s := 0., k := 3.2) -> void:
	raide = k
	suit = q if q is Callable else Callable()
	if q is Vector3: vise = q
	if s > 0.: await att(s)
func coupe(dehors := .45) -> void: # au noir, puis on revient ailleurs
	var a := P.t_jeu
	while P.t_jeu - a < dehors:
		noir.color.a = clampf((P.t_jeu - a) / dehors, 0., 1.)
		await _img()
	noir.color.a = 1.
	P.auto_dir = Vector2.ZERO
	P.auto_e = false
func rouvre(s := .6) -> void:
	for i in 14: await _img()
	var a := P.t_jeu
	while P.t_jeu - a < s:
		noir.color.a = 1. - clampf((P.t_jeu - a) / s, 0., 1.)
		await _img()
	noir.color.a = 0.
func place(o: Vector3, vers: Vector3) -> void:
	P.moi.global_position = o
	P.moi.velocity = Vector3.ZERO
	P.monde.suivre(o)
	suit = Callable()
	vise = vers
	var v := vers - (o + Vector3.UP * 1.53)
	P.moi.rotation.y = atan2(-v.x, -v.z)
	P.moi.pitch = atan2(v.y, Vector2(v.x, v.z).length())
func au_sol(q: Vector3, h := .08) -> Vector3: return Vector3(q.x, P.monde.sol(q.x, q.z) + h, q.z)
func marche(but: Vector3, s: float, yeux := 1.4) -> void: # de vrais pas, dans la direction du regard
	regarde(au_sol(but, yeux) if P.lieux.dedans(but) == "" and not P.combles.dedans(P.moi) else but + Vector3.UP * yeux)
	P.auto_dir = Vector2(0, -1)
	var a := P.t_jeu
	while P.t_jeu - a < s and Vector2(P.moi.global_position.x - but.x, P.moi.global_position.z - but.z).length() > .7: await _img()
	P.auto_dir = Vector2.ZERO
func fait(s := 10.) -> void: # E, jusqu'à l'étape suivante
	var n := H.n
	var a := P.t_jeu
	P.auto_e = true
	while H.n == n and P.t_jeu - a < s: await _img()
	P.auto_e = false
	print("VISITE ", Histoire.ETAPES[n][0], " ", "ok" if H.n != n else "BLOQUÉ « %s »" % P.moi.action.get("tx", ""), " à %.0f s" % P.t_jeu)
func ecoute(s := 40.) -> void: # laisser finir la conversation
	var a := P.t_jeu
	while (H.voix.size() or H._dit > .3) and P.t_jeu - a < s: await _img()

func lancer(essai) -> void:
	e = essai
	P = e.P
	H = P.histoire
	seed(12)
	var toile := CanvasLayer.new()
	toile.layer = 90
	e.add_child(toile)
	noir.color = Color(0, 0, 0, 1. if int(P.arg.get("scene", "0")) > 0 else 0.)
	noir.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toile.add_child(noir)
	P.interface.teinte = .5
	P.interface.qualite = 4
	P.interface.regler()
	var c := P.combles.g
	var L := P.lieux.L
	var a: Node3D = P.anselme.o
	var suite: int = int(P.arg.get("scene", "0"))
	var jusqua: int = int(P.arg.get("jusqua", "9"))
	if suite <= 0: await _van()
	else:
		H.van.ranger()
		H.attend[1] = "une sœur"
		H.charger({n = 1})
		P.ciel.heure = 9.
	actif = true
	if suite <= 1 and jusqua >= 1:
		# --- le refuge
		await coupe()
		place(au_sol(c.to_global(Vector3(3.6, 0, 19.))), c.to_global(Vector3(0, 1.6, 0)))
		await rouvre()
		await marche(c.to_global(Vector3(1.0, 0, 9.)), 5.5, 2.2)
		await coupe(.35)
		place(c.to_global(Vector3(-1.2, .05, -1.3)), c.to_global(Vector3(-.6, 1.2, -6.)))
		await rouvre(.4)
		await regarde(c.to_global(Vector3(-3.4, 1.3, -6.6)), 1.6)
		await marche(c.to_global(Vector3(1.05, .05, -3.0)), 3.)
		await regarde(c.to_global(Histoire.RADIO), .8)
		await fait()
		await regarde(c.to_global(Vector3(-1.4, 1.2, -6.8)), 4., 1.4)
		await regarde(c.to_global(Histoire.RADIO), 1.)
		await ecoute()
		# --- la balance
		await coupe(.3)
		place(c.to_global(Vector3(-2.4, .05, -4.9)), H.cadran.global_position)
		await rouvre(.4)
		await marche(c.to_global(Histoire.BALANCE + Vector3(.55, 0, 0)), 1.6, 1.35)
		await regarde(H.cadran.global_position, .3)
		await fait()
		await regarde(H.cadran.global_position, 1.)
		await ecoute()
	if suite <= 2 and jusqua >= 2 and P.arg.has("cerfs"): H.n = H.rang("fusible")
	if suite <= 2 and jusqua >= 2:
		if suite == 2 and not P.arg.has("cerfs"): H.n = H.rang("bois")
		# --- le bois
		await coupe()
		var b: Vector3 = H.billot.global_position
		place(au_sol(b + c.global_basis.x * 5.), b + Vector3.UP * .5)
		await rouvre()
		await marche(b + c.global_basis.x * 1.25, 4., .8)
		await regarde(b + Vector3.UP * .45, .5)
		P.auto_e = true
		var t := P.t_jeu
		while not H.fait.has("dos") and P.t_jeu - t < 8.: await _img()
		P.auto_e = false
		await att(1.5)
		await regarde(func(): return a.position + Vector3.UP * 1.5, 2.2, 8.)
		await regarde(b + Vector3.UP * .45, .7, 4.)
		await fait()
		await regarde(func(): return a.position + Vector3.UP * 1.5, .5, 4.)
		await ecoute()
		await att(.8)
		# --- la scierie, et des bêtes
		await coupe()
		var R = load("res://outils/recit_film.gd").new() # une vraie percée entre les arbres
		R.P = P
		var S: Array = R.clairiere(22., 21, 3., 1.5, .5)
		var ga: Vector3 = S[0]
		var f: Vector3 = ((S[1] - S[0]) * Vector3(1, 0, 1)).normalized()
		var cote := f.cross(Vector3.UP)
		place(au_sol(ga), au_sol(S[1], 1.2))
		var nb := 0
		for x in P.betes: # une petite harde traverse devant nous
			if x.espece != "cerf" or x.mort or nb > 3: continue
			for essai_ in 24:
				var o: Vector3 = ga + f * (13. + essai_ * .35 + nb * 1.1) - cote * (6.5 - nb * 2.4)
				if P.monde.interdit(o.x, o.z, .7) or not P.troncs(o, .8).is_empty(): continue
				x.global_position = Vector3(o.x, P.monde.sol(o.x, o.z), o.z)
				x.maison = x.global_position
				x.but = o + cote * 26. + f * 3.
				x.rotation.y = atan2(cote.x, cote.z)
				geles.append([x, x.global_position, x.but])
				x.etat = "broute"
				x.t = 60.
				x.sursaut = {}
				x.besoins.but_naturel = x.but
				nb += 1
				break
		print("VISITE cerfs ", nb)
		var cerf := func():
			var m: Vector3 = vise
			var dm := 55.
			for x in P.betes:
				var d: float = x.global_position.distance_to(P.moi.global_position)
				if x.espece == "cerf" and not x.mort and d < dm and P.derive._degage(P.moi.tete.global_position, x.global_position + Vector3.UP, x.global_position):
					dm = d
					m = x.global_position + Vector3.UP
			return m
		await rouvre()
		await regarde(cerf, 2.6, 2.4)
		for x in geles: # elles nous ont vus
			x[0].repos = false
			x[0].etat = "fuit"
			x[0].but = x[2]
			x[0].t = 9.
		geles = []
		Sons.jouer("sabots", P.moi.global_position + f * 15., 0., 1., 60.)
		await regarde(cerf, 2.6, 3.)
		await coupe(.4)
		var pt: Vector3 = P.reperes.get_child(2).position
		place(au_sol(pt + Vector3(4.6, 0, 4.6)), L.scierie.p + Vector3.UP * 1.8)
		await rouvre(.5)
		P.auto_dir = Vector2(0, -.8)
		await att(3.2)
		await coupe(.35)
		place(P.lieux.vers("scierie", Vector3(-.2, .05, -1.2)), P.pieces.fusible.noeud.global_position)
		await rouvre(.4)
		await marche(P.lieux.vers("scierie", Vector3(.3, .05, -2.0)), 1.6, .9)
		await regarde(P.pieces.fusible.noeud.global_position, .4)
		await fait()
		await att(.9)
		await regarde(L.scierie.porte + Vector3.UP * 1.2, 2.2, 7.)
		await regarde(P.lieux.vers("scierie", Vector3(-1.6, 1.2, -4.8)), 2.6, 5.)
		await coupe()
		place(L.gare.treuil + Vector3(-.5, .3, -1.25), L.gare.treuil + Vector3(0, .5, 0))
		await rouvre(.4)
		await fait()
		await att(1.)
	if suite <= 3 and jusqua >= 3:
		if suite == 3: H.n = H.rang("soir")
		# --- le soir : il y a de la lumière à l'étage
		await coupe()
		P.ciel.heure = 17.75
		P.combles.allumer(true)
		place(au_sol(c.to_global(Vector3(-4.6, 0, 16.))), c.to_global(Vector3(0, 3.4, 0)))
		await rouvre()
		P.auto_dir = Vector2(0, -.9)
		await regarde(c.to_global(Vector3(0, 2.4, 0)), 5.)
		await coupe(.4)
		P.combles.allumer(false)
		P.ciel.heure = 19.2
		place(c.to_global(Vector3(.45, .05, -2.55)), c.to_global(Histoire.TABLE))
		await rouvre(.5)
		await att(1.)
		await regarde(c.to_global(Histoire.TABLE), .5)
		await fait()
		await regarde(c.to_global(Histoire.TABLE + Vector3(0, .05, -.1)), .5)
		await ecoute()
		await coupe(.4)
		P.ciel.heure = 21.
		place(c.to_global(Histoire.LIT + Vector3(-1.4, -.5, .4)), c.to_global(Histoire.LIT))
		await rouvre(.4)
		await fait()
		suit = Callable()
		vise = Vector3.ZERO
		actif = false
		await att(6.8)
		actif = true
		await regarde(c.to_global(Vector3(1.6, 2.55, -4.2)), 2.4, 2.)
		await regarde(c.to_global(Vector3(-2., 2.55, -3.)), 1.8, 1.6)
		# --- là-haut
		await coupe(.4)
		place(c.to_global(Combles.BAS + Vector3(.7, 0, -.2)), c.to_global(Combles.BAS + Vector3(-.6, 1.8, 0)))
		P.moi.lampe_on = true
		await rouvre(.4)
		await fait()
		await regarde(c.to_global(Vector3(.4, 3.7, -4.6)), 1.8, 1.8)
		await marche(c.to_global(Vector3(-.5, 2.69, -3.3)), 3.2, 1.3)
		await regarde(P.combles.tirages[1].global_position if P.combles.tirages[1].visible else c.to_global(Vector3(-.2, 3.7, -5.)), 1.8)
		await marche(c.to_global(Vector3(.5, 2.69, -2.75)), 2., 1.)
		await regarde(c.to_global(Combles.LIVRE), .7)
		await fait()
		P.auto_dir = Vector2.ZERO
		await att(7.)
		P.combles.feuille.visible = false
		await att(.9)
		await regarde(func(): return a.position + Vector3.UP * 1.3, 3.4, 5.)
		actif = false
		await att(6.2)
		actif = true
		vise = c.to_global(Vector3(2.4, 1.4, -8.))
		await att(3.6)
	if suite <= 4 and jusqua >= 4:
		if suite == 4:
			H.n = H.rang("pesee2")
			H.fait["pese"] = true
			P.jour = 1
			P.ciel.heure = 8.3
		# --- le lendemain
		await coupe(.4)
		place(c.to_global(Histoire.BALANCE + Vector3(.62, 0, 0)), H.cadran.global_position)
		await rouvre(.4)
		await fait()
		await ecoute()
		await coupe(.3)
		place(c.to_global(Vector3(1.05, .05, -3.0)), c.to_global(Histoire.RADIO))
		await rouvre(.4)
		await fait()
		await regarde(c.to_global(Vector3(-2.6, 1.4, -1.)), 4.2, 1.2)
		await ecoute()
		# --- le bois mort, puis le col
		await coupe()
		var z := Vector3(-46., 0, -2.)
		for i in 40:
			var q := Vector3(-50. + (i % 8) * 3.2, 0, -14. + (i / 8) * 4.)
			if not P.monde.interdit(q.x, q.z, .8) and P.troncs(q, 1.4).is_empty() and P.monde.pente(q.x, q.z) < .3:
				z = q
				break
		place(au_sol(z), au_sol(Vector3(-20., 0, -20.), 2.))
		await rouvre()
		await marche(Vector3(-20., 0, -20.), 4.6, 2.)
		await coupe(.4)
		place(P.lieux.vers("col", Vector3(-1.15, .05, -2.35)), P.lieux.vers("col", Vector3(-1.35, 1.45, -4.1)))
		await rouvre(.5)
		await att(1.6)
		await fait()
		await regarde(func(): return H.paul.os_monde("head"), 0., 3.)
		await ecoute(60.)
		await regarde(P.pieces.courroie.noeud.global_position, .8)
		await marche(P.lieux.vers("col", Vector3(.35, .05, -2.2)), 1.2, .9)
		await regarde(P.pieces.courroie.noeud.global_position, .4)
		await fait()
		await coupe(.4)
		var po: Vector3 = L.col.porte
		var hors: Vector3 = ((po - L.col.dedans) * Vector3(1, 0, 1)).normalized()
		place(po + hors * 1.3 + Vector3.UP * .3, po + Vector3.UP * 1.4)
		await rouvre(.4)
		await fait()
		await att(3.4)
		await regarde(po + hors * 20. + Vector3.UP * 1., 1.4, 2.)
		await regarde(po + Vector3.UP * 1.3, 3., 5.)
	if suite <= 5 and jusqua >= 5:
		if suite == 5:
			H.n = H.rang("pose2")
			P.jour = 1
			P._piece("fusible", 0, true, Vector3.ZERO)
			P._piece("courroie", 1, false, Vector3.ZERO)
		# --- la gare
		await coupe()
		P.ciel.heure = 17.6
		place(L.gare.treuil + Vector3(-.5, .3, -1.25), L.gare.treuil + Vector3(0, .5, 0))
		H.t_etape = 13.
		await rouvre()
		await att(8.2)
		await fait()
		await att(.6)
		var g: Vector3 = L.gare.treuil
		for i in H.veilleurs.size(): await regarde(H.veilleurs[i].global_position + Vector3.UP * 1.5, 1.5, 2.4)
		await regarde(g, .8, 4.)
		await fait()
		var w := P.wendigo
		var t := P.t_jeu
		P.moi.lampe_on = true
		raide = 4.
		var lache := false
		while P.t_jeu - t < 16.:
			suit = Callable()
			var s: float = P.t_jeu - t
			if s > 5. and not lache: # elle sort d'entre eux
				lache = true
				for k in 60:
					var q: Vector3 = g + Vector3(0, 0, 1).rotated(Vector3.UP, k * .52) * (21. - k * .1)
					q.y = P.monde.sol(q.x, q.z)
					if P.monde.interdit(q.x, q.z, .8) or not P.troncs(q, .9).is_empty() or not P.derive._degage(P.moi.tete.global_position, q + Vector3.UP * 1.2, q): continue
					w.visible = true
					w.global_position = q
					w.v = 0.
					w.hauteur = 0.
					w.leve = 1.
					w.cible = P.moi
					w.sens._prendre(P.moi.global_position, "vue", P.moi.id)
					w.sens.vision = true
					w.passer("guette", 1.6)
					break
			if lache and s > 6.6 and w.etat not in ["charge", "frappe", "perce", "arc"]:
				w.sens._prendre(P.moi.global_position, "vue", P.moi.id)
				w.passer("charge", 9.)
			if lache and w.visible: vise = w.global_position + Vector3.UP * 1.4
			elif H.veilleurs.size(): vise = H.veilleurs[int(s / 1.7) % H.veilleurs.size()].global_position + Vector3.UP * 1.4
			raide = 7. if lache else 3.
			await _img()
			if lache and s > 7.2 and w.global_position.distance_to(P.moi.global_position) < 4.8: break
		noir.color.a = 1.
		Sons.jouer("sursaut", null, 0.)
		print("VISITE bête vue ", w.visible, " ", w.etat)
	if jusqua < 5: return
	await coupe(.3)
	actif = false
	H.finir()
	noir.color.a = 0.
	await _fin()

func _tete(c: float, tangage: float, k: float) -> void:
	var dt: float = e.get_process_delta_time()
	var axe := atan2(H.van.global_basis.z.x, H.van.global_basis.z.z) + PI
	P.moi.rotation.y = lerp_angle(P.moi.rotation.y, axe + c, 1. - exp(-dt * k))
	P.moi.pitch = lerpf(P.moi.pitch, tangage, 1. - exp(-dt * k))
func _van() -> void:
	actif = false
	P.arg["reponse"] = ""
	while H.n == 0:
		await _img()
		var t := H.t
		var u: float = t - H._tr if H._tr > 0. else -1.
		P.arg["reponse"] = "1" if t > 23.4 and H._tr < 0. else ""
		var cr: Humain = H.van.coureur
		if u > 2.6 and H.van.course.size() and is_instance_valid(cr) and not H.fait.has("c3"):
			var v: Vector3 = cr.global_position + Vector3.UP * 1.35 - P.moi.tete.global_position
			var axe := atan2(H.van.global_basis.z.x, H.van.global_basis.z.z) + PI
			_tete(clampf(wrapf(atan2(-v.x, -v.z) - axe, -PI, PI), -1.6, .5), atan2(v.y, Vector2(v.x, v.z).length()), 3.4)
		elif H.fait.has("gare"): _tete(.62 if t - float(H.fait.tg) < 3.4 or t - float(H.fait.tg) > 7.2 else -.15, -.1 if t - float(H.fait.tg) < 3.4 or t - float(H.fait.tg) > 7.2 else -.42, 2.4)
		elif H.fait.has("c3"): _tete(.12, -.04, 1.6)
		elif H.fait.has("main") and u < 23.: _tete(.72, -.08, 2.2)
		elif t > 14.6 and t < 17.6 or t > 19.4 and u < 2.2: _tete(.80, -.07, 2.)
		elif t > 11. and t < 14.: _tete(-.75, -.04, 1.1)
		else: _tete(.06 * sin(t * .5), -.05, 1.4)
	actif = true
	await regarde(func(): return H.van.global_position + Vector3.UP * 1.3, 6., 2.2)
func _fin() -> void:
	P.arg["reponse"] = ""
	while not P.fini:
		await _img()
		var t := H.t
		P.arg["reponse"] = "1" if t > 25.5 and H._tr < 0. else ""
		if t > 16.4 and t < 20.: _tete(1.55, -.08, 2.)
		elif t > 12. and t < 16.4 or t > 20.8 and H._tr < 0.: _tete(.78, -.06, 2.)
		elif H._tr > 0. and t - H._tr > 4.: _tete(.78, -.06, 1.6)
		else: _tete(.05 * sin(t * .5), -.05, 1.5)
	var a := Time.get_ticks_msec()
	for i in 60 * 5: await e.get_tree().process_frame
	print("VISITE FIN")
