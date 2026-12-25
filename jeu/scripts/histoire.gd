class_name Histoire
extends Node3D
## Une seule histoire, une étape à la fois. L'objectif ne dépend jamais de l'endroit où l'on se trouve.
## On répare le téléphérique pour redescendre. Celui qui nous aide tient un registre. Celle qui nous guide n'existe pas.
const ETAPES := [
	["entre", "Entre au refuge", "C'est chez vous jusqu'à jeudi."],
	["radio1", "Appelle la vallée à la radio", "Elle est sur la table du refuge."],
	["bois", "Fends du bois à côté du refuge", "Il en faut pour passer la nuit."],
	["fusible", "Trouve le fusible à la scierie", "Sans lui, le téléphérique ne redémarre pas."],
	["pose1", "Monte le fusible à la gare du téléphérique", "Il manquera encore la courroie."],
	["soir", "Rentre au refuge", "La nuit tombe."],
	["mange", "Mange", "Quelqu'un a mis la table."],
	["dors", "Dors", "Le lit est au fond."],
	["pas", "Quelqu'un marche au-dessus. Monte voir.", "L'échelle est près de la bibliothèque."],
	["registre", "Lis le registre", ""],
	["radio2", "Rappelle la vallée", "Demande qui est Anselme."],
	["paul", "Va au chalet du col", "La courroie doit y être."],
	["courroie", "Prends la courroie", ""],
	["pose2", "Monte la courroie à la gare", "Ne t'arrête pas."],
	["demarre", "Démarre le téléphérique", ""],
	["tiens", "Tiens jusqu'à l'arrivée de la cabine", ""]]
const DITS := {
	radio1 = [["Mireille", "Ici la vallée. Vous êtes bien arrivés ?", 3.2], ["Mireille", "Le téléphérique a lâché derrière vous. Il lui faut un fusible et une courroie.", 4.6], ["Mireille", "Le fusible est à la scierie. Mais rentrez d'abord du bois.", 3.8]],
	bois = [["Anselme", "Moi, c'est Anselme. J'habite tout près.", 3.2], ["Anselme", "@compte", 3.2], ["Anselme", "Je vous laisserai du ragoût, ce soir.", 3.2]],
	mange = [["", "Tu mords sur quelque chose de dur.", 2.6], ["", "Une bague.", 2.8]],
	radio2 = [["Mireille", "Anselme ? Il vous a fait à manger, j'espère.", 3.6], ["Mireille", "Un registre… Il faut bien qu'il compte, avec la neige.", 4.0], ["Mireille", "La courroie est au chalet du col. Allez-y seul, ça ira plus vite.", 4.4]],
	paul = [["Paul", "Fermez la porte.", 2.0], ["Paul", "C'est moi, le gardien d'avant. Il m'a pesé, moi aussi.", 4.0], ["Paul", "La chose dehors, c'est l'un d'eux. Il n'a jamais pu s'arrêter de manger.", 4.8], ["Paul", "Mireille ? Cette radio ne capte plus rien depuis 1987.", 4.6], ["Paul", "Prenez la courroie. Courez.", 2.8]],
	chemin = [["Mireille", "Vous étiez avec lui, n'est-ce pas ?", 3.4], ["Mireille", "Restez où vous êtes. On vient vous chercher.", 3.6]]}
const RADIO := Vector3(.52, 1.0, -4.22)
const TABLE := Vector3(.42, 1.0, -3.55)
const LIT := Vector3(3.2, .55, -5.1)
const PIED := Vector3(1.75, .05, -5.9)
var P: Partie
var n := 0
var t_etape := 0.
var voix := []               # [qui, texte, durée]
var _dit := 0.
var scene := ""
var t := 0.
var fait := {}
var billot: Node3D
var radio: Node3D
var paul: Node3D
var veilleurs: Array[Node3D] = []
var _coup := 0.
var _vu := false
var _place := Vector3.INF    # où se tient celui qui surprend
var _ouvert := false         # le registre est ouvert devant nous

func installer(p: Partie) -> void:
	P = p
	name = "Histoire"
	radio = Outils.modele("inter_vintage_radio_transceiver")
	P.combles.g.add_child(radio)
	radio.position = RADIO
	radio.rotation.y = PI
	billot = Node3D.new()
	add_child(billot)
	billot.global_position = _au_sol(P.combles.g.to_global(Vector3(7.4, 0, -2.4)))
	var s := Outils.modele("tree_stump_01")
	billot.add_child(s)
	s.scale = Vector3.ONE * 1.15
	var b := Outils.modele("buches_vrac")
	billot.add_child(b)
	b.position = Vector3(1.0, 0, -.3)
	b.scale = Vector3.ONE * 1.6
	var h := Outils.modele("wooden_axe_03")
	billot.add_child(h)
	h.position = Vector3(.05, .62, 0)
	h.rotation = Vector3(0, .6, 2.5)
func mene() -> bool: return P != null and P.en_jeu and (P.arg.get("essai", "") == "histoire" or P.arg.get("prises", "") == "histoire" or not (P.arg.has("essai") or P.arg.has("film") or P.arg.has("reseau")))
func _au_sol(q: Vector3) -> Vector3: return Vector3(q.x, P.monde.sol(q.x, q.z) + P.monde.neige(q.x, q.z) * .6, q.z)
func id() -> String: return ETAPES[n][0]

func debut() -> void:
	n = 0
	t_etape = 0.
	voix = []
	_dit = 0.
	scene = ""
	t = 0.
	fait = {}
	_vu = false
	_ouvert = false
	_place = Vector3.INF
	if is_instance_valid(paul): paul.queue_free()
	paul = null
	for v in veilleurs: if is_instance_valid(v): v.queue_free()
	veilleurs = []
	if not mene(): return
	for k in [["fusible", "scierie"], ["courroie", "col"]]:
		P.pieces[k[0]].lieu = k[1]
		P.pieces[k[0]].noeud.global_position = P.lieux.vers(k[1], Vector3(.45, .82, -2.95))
	scene = "ouverture"
	if P.arg.has("etape"): _aller(int(P.arg.etape))

func objectif() -> Array:
	var c := P.combles.g
	var q: Vector3 = P.lieux.L.meules.porte
	match id():
		"radio1", "radio2": q = c.to_global(RADIO)
		"bois": q = billot.global_position
		"fusible": q = P.pieces.fusible.noeud.global_position
		"courroie": q = P.pieces.courroie.noeud.global_position
		"paul": q = P.lieux.L.col.dedans
		"pose1", "pose2", "demarre": q = P.lieux.L.gare.treuil
		"tiens": q = P.lieux.L.gare.dedans
		"mange": q = c.to_global(TABLE)
		"dors": q = c.to_global(LIT)
		"pas": q = c.to_global(Combles.BAS + Vector3.UP)
		"registre": q = c.to_global(Combles.LIVRE)
	if q != P.lieux.L.meules.porte and id() in ["radio1", "radio2", "mange", "dors", "pas"] and P.lieux.dedans(P.moi.global_position) != "meules": q = P.lieux.L.meules.porte
	var tx: String = ETAPES[n][1]
	if P.cable > 0.: tx = "Tiens jusqu'à l'arrivée : %d s" % ceili(P.cable)
	return [tx, q, ETAPES[n][2] if t_etape < 16. else ""]

# ---------- Ce qu'on peut faire
func actions(j: Joueur, aj: Callable) -> void:
	if not mene(): return
	var c := P.combles.g
	if P.combles.dedans(j): return
	match id():
		"radio1", "radio2": aj.call(c.to_global(RADIO), 1.9, "Appeler la vallée", "histoire", [id()], 1.2)
		"bois": aj.call(billot.global_position + Vector3.UP * .5, 2.1, "Fendre du bois", "histoire", ["bois"], 6.)
		"mange": aj.call(c.to_global(TABLE), 1.8, "Manger", "histoire", ["mange"], 2.2)
		"dors": aj.call(c.to_global(LIT), 2.1, "Dormir", "histoire", ["dors"], 1.4)
		"paul": if is_instance_valid(paul): aj.call(paul.global_position + Vector3.UP, 2.6, "Parler", "histoire", ["paul"], .4)
func demander(a: Array, j: Joueur) -> void: # hôte
	if not mene() or a.is_empty() or a[0] != id(): return
	if id() == "bois": fait["qui"] = j.id
	_avancer()
func lu() -> void: # quelqu'un vient d'ouvrir le registre
	if mene() and id() == "registre" and P.hote(): _avancer()
func _avancer() -> void:
	if P.en_ligne(): _aller.rpc(mini(n + 1, ETAPES.size() - 1))
	else: _aller(mini(n + 1, ETAPES.size() - 1))

@rpc("authority", "call_local", "reliable")
func _aller(k: int) -> void:
	var fini: String = ETAPES[k - 1][0] if k > 0 else ""
	n = k
	t_etape = 0.
	Sons.jouer("page", null, -16.)
	if DITS.has(fini): dire(fini)
	match fini:
		"radio1", "radio2": Sons.jouer("talkie", P.combles.g.to_global(RADIO), 0., 1., 14.)
		"fusible": # la porte claque, puis on frappe, de l'intérieur
			_son("porte_ferme", P.lieux.L.scierie.porte, .9, 5.)
			for i in 3: _son("toc", P.lieux.vers("scierie", Vector3(-1.6, 1.2, -4.8)), 3.2 + i * .7, 4.)
		"mange":
			Sons.jouer("manger", null, -6.)
			_son("loquet", null, 1.4, -12.)
			P.moi.faim = minf(100., P.moi.faim + 45.)
		"dors": _jouer("reveil")
		"registre": _ouvert = true
		"pose2": _entourer()

func _son(nom: String, ou, quand: float, db := 0.) -> void:
	get_tree().create_timer(quand).timeout.connect(func(): if P.en_jeu: Sons.jouer(nom, ou, db, 1., 60.))
func dire(k: String) -> void:
	voix = []
	for l in DITS[k]:
		var tx: String = l[1]
		if tx == "@compte":
			var v := P.debout().size()
			tx = "Vous êtes seul. C'est dommage." if v == 1 else "Vous êtes %s. C'est bien, %s." % [["deux", "trois", "quatre"][v - 2], ["deux", "trois", "quatre"][v - 2]]
		voix.append([l[0], tx, l[2]])

# ---------- Le temps suit l'histoire
func vitesse() -> float:
	if not mene(): return 1.
	var h := P.ciel.heure
	match id():
		"entre", "radio1", "bois", "fusible", "pose1": return 1. if h < 15.6 else 0.
		"soir": return 26. if h < 17.9 else 0.
		"mange", "dors": return 9. if h < 21. else 0.
		"pas", "registre": return .3
		"radio2", "paul", "courroie": return 1. if h < 14.5 else 0.
		"pose2": return 16. if h < 18.6 else .4
	return .4

func actualiser(dt: float) -> void:
	if not mene() or not P.moi: return
	t_etape += dt
	t += dt
	_parler(dt)
	_coups()
	_scenes(dt)
	_gens(dt)
	if not P.hote(): return
	var w := P.wendigo
	if n < 13: w.calme = maxf(w.calme, 40.)
	var dedans := false
	var la_haut := false
	for j: Joueur in P.debout():
		if P.combles.dedans(j): la_haut = true
		elif P.lieux.dedans(j.global_position) == "meules": dedans = true
	match id():
		"entre": if dedans and t_etape > 1.: _avancer()
		"soir": if dedans and P.ciel.heure > 17.2: _avancer()
		"pas": if la_haut: _avancer()
		"fusible", "courroie": if P.pieces[id()].porteur != 0 or P.pieces[id()].pose: _avancer()
		"pose1": if P.pieces.fusible.pose: _avancer()
		"pose2":
			if P.pieces.courroie.pose: _avancer()
			elif t_etape > 14. and not fait.has("chemin"):
				fait["chemin"] = true
				if P.en_ligne(): _appel.rpc()
				else: _appel()
			if P.ciel.heure > 18.1: _lacher(38.)
		"demarre":
			if P.cable > 0.: _avancer()
			_lacher(30.)
		"tiens": _lacher(26.)
@rpc("authority", "call_local", "reliable")
func _appel() -> void:
	Sons.jouer("talkie", null, -2.)
	dire("chemin")
func _lacher(d: float) -> void: # la bête vient, qu'il fasse tout à fait nuit ou non
	var w := P.wendigo
	if w.visible or w.etat == "mort" or P.t_jeu < float(fait.get("bete", 0.)): return
	w.nuit_decidee = P.jour
	w.tactique = "file"
	w.calme = 0.
	w.repere = P.debout()[0].global_position if P.debout().size() else w.repere
	w.apparaitre(d)
	fait["bete"] = P.t_jeu + 30.

func _parler(dt: float) -> void:
	_dit -= dt
	if _dit > 0. or voix.is_empty() or scene == "ouverture": return
	var l: Array = voix.pop_front()
	P.interface.dire(("%s : %s" % [l[0], l[1]]) if l[0] != "" else l[1], l[2])
	_dit = l[2] + .35

# ---------- On travaille, et il y a quelqu'un derrière
func _coups() -> void:
	var j := P.moi
	if j.progres <= 0. or j.action.get("k", "") != "histoire" or j.action.get("a", [""])[0] != "bois":
		_coup = 0.
		return
	var p: float = j.progres
	if p > _coup:
		_coup += .19
		j.armes.cv += Vector3(-3.2, .4, .5)
		get_tree().create_timer(.16).timeout.connect(func():
			Sons.jouer("hache", billot.global_position, 1., randf_range(.95, 1.06), 40.)
			Effets.gerbe(P, billot.global_position + Vector3.UP * .5, Vector3.UP, "bois", .8)
			j.armes.cv += Vector3(4.6, 0., 0.))
	if p > .62 and not fait.has("dos"):
		fait["dos"] = true
		_derriere(j)
		if P.en_ligne(): _derriere_net.rpc(j.global_position, j.rotation.y)
@rpc("any_peer", "reliable")
func _derriere_net(o: Vector3, r: float) -> void: _poser_anselme(o + Basis(Vector3.UP, r).z * 1.25, o)
func _derriere(j: Joueur) -> void:
	_poser_anselme(j.global_position + j.global_basis.z * 1.25, j.global_position)
	_jouer("dos")
func _poser_anselme(q: Vector3, vers: Vector3) -> void:
	var o: Node3D = P.anselme.o
	o.costume(false)
	o.visible = true
	o.position = _au_sol(q)
	o.rotation.y = atan2(vers.x - q.x, vers.z - q.z)
	_place = o.position
func _regarde(q: Vector3, serre := .80) -> bool:
	var c := P.moi.cam.global_transform
	return (-c.basis.z).dot((q - c.origin).normalized()) > serre
func _sursaut(fort := 1.) -> void:
	Sons.jouer("sursaut", null, lerpf(-9., 2., fort))
	P.veille.camera.taper(.8 * fort)
	P.moi.armes.cv += Vector3(-5., 1.5, 2.) * fort

func _jouer(nom: String) -> void:
	voix = []
	_dit = 0.
	scene = nom
	t = 0.
	_vu = false
func _scenes(dt: float) -> void:
	var I := P.interface
	var c := P.combles.g
	var a: Node3D = P.anselme.o
	match scene:
		"ouverture": # trois phrases, et on sait où on est
			I.voile.color.a = 1. if t < 11.2 else maxf(0., 1. - (t - 11.2) / 1.6)
			var l := ["21 décembre. Station des Meules, fermée depuis 1987.", "Vous gardez le refuge jusqu'à jeudi.\nLe gardien d'avant n'a pas attendu la relève.", "Le téléphérique est en panne.\nC'est le seul chemin pour redescendre."]
			var k := int(t / 3.7)
			if k < 3: I.dire(l[k], .3)
			if t > 1. and (Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_E)): t = maxf(t, 11.2)
			if t > 12.8: scene = ""
		"dos":
			if t > .25 and not fait.has("d1"):
				fait["d1"] = true
				Sons.jouer("pas_neige", a.position, 2., 1., 14.)
			if t > .95 and not fait.has("d2"):
				fait["d2"] = true
				I.dire("Anselme : Vous êtes du refuge ?", 2.6)
			if not _vu and _regarde(a.position + Vector3.UP * 1.5, .84):
				_vu = true
				_sursaut(.8)
			if t > 9. and not _regarde(a.position + Vector3.UP, .3) or t > 26.:
				a.visible = false
				scene = ""
		"reveil":
			I.voile.color.a = 1. if t < 3.4 else 0. if t < 4.75 else 1. if t < 5.3 else maxf(0., 1. - (t - 5.3) / 1.2)
			if t > .8 and not fait.has("r1"):
				fait["r1"] = true
				P.combles.marcher(1)
			if t > 1.2 and not fait.has("r2"):
				fait["r2"] = true
				P.ciel.heure = 2.2
				P.etait_nuit = true
				P.moi.global_position = c.to_global(LIT + Vector3(0, -.45, .35))
				P.moi.velocity = Vector3.ZERO
				P.moi.lampe_on = false
				var v := c.to_global(PIED) - P.moi.global_position
				P.moi.rotation.y = atan2(-v.x, -v.z)
				P.moi.pitch = .06
				a.costume(true)
				a.visible = true
				a.position = c.to_global(PIED)
				a.rotation.y = atan2(-v.x, -v.z)
				_place = a.position
			if t > 1.2 and t < 4.8: P.moi.velocity = Vector3.ZERO
			if t > 4.0 and not fait.has("r3"):
				fait["r3"] = true
				_sursaut(1.)
			if t > 4.8 and not fait.has("r4"):
				fait["r4"] = true
				a.visible = false
				Sons.jouer("pas_bois", c.to_global(PIED), 3., .8, 20.)
				P.combles.marcher(0)
			if t > 6.6: scene = ""
		"manteaux":
			if not fait.has("m0"):
				fait["m0"] = true
				a.costume(true)
				a.visible = true
				a.position = c.to_global(Vector3(.14, 2.66, -5.16))
				_place = a.position
				Sons.jouer("nylon", a.position + Vector3.UP, 4., .7, 14.)
			var o := P.moi.global_position
			a.rotation.y = lerp_angle(a.rotation.y, atan2(o.x - a.position.x, o.z - a.position.z), 1. - exp(-dt * 3.))
			P.combles.lampe.visible = not (t > 1.6 and fmod(t, .23) < .08)
			if not _vu and (_regarde(a.position + Vector3.UP * 1.4, .86) or t > 7.):
				_vu = true
				fait["mt"] = t
				Sons.jouer("sursaut", null, -7.)
			if _vu and t - float(fait.mt) > 1.1 and not fait.has("m1"):
				fait["m1"] = true
				a.position = a.position.lerp(Vector3(o.x, a.position.y, o.z), .62)
				_sursaut(1.)
			if _vu and t - float(fait.mt) > 1.42:
				a.visible = false
				_jouer("matin")
		"matin":
			I.voile.color.a = 1. if t < 3.6 else maxf(0., 1. - (t - 3.6) / 2.)
			if t > 1.5 and not fait.has("j1"):
				fait["j1"] = true
				P.ciel.heure = 8.2
				P.jour = 1
				P.etait_nuit = false
				P.moi.global_position = c.to_global(LIT + Vector3(0, -.45, .35))
				P.moi.velocity = Vector3.ZERO
				P.moi.pitch = 0.
				P.combles.feuille.visible = false
				P.combles.lampe.visible = false
				P.moi.chaleur = 90.
				P.moi.vie = minf(100., P.moi.vie + 40.)
			if t > 4.2 and not fait.has("j2"):
				fait["j2"] = true
				I.dire("Tu es dans ton lit. Tu ne te souviens pas d'être redescendu.", 5.)
			if t > 5.6: scene = ""
		_:
			if _ouvert and not P.combles.feuille.visible and t_etape > 1.2:
				_ouvert = false
				if P.combles.dedans(P.moi): _jouer("manteaux")
				elif P.hote(): _jouer("matin")

# ---------- Ceux qu'on rencontre
func _personne(rang: int, o: Vector3, vers: Vector3, masque: bool) -> Node3D:
	var x: Node3D = preload("res://scripts/secte_porteur.gd").new()
	add_child(x)
	x.preparer(rang)
	x.costume(masque)
	x.position = o
	x.rotation.y = atan2(vers.x - o.x, vers.z - o.z)
	return x
func _vivre(x: Node3D, dt: float, geste := "", regard := Vector3.INF) -> void:
	var d := (regard if regard.is_finite() else P.moi.tete.global_position) - x.global_position
	var d2 := P.moi.global_position.distance_squared_to(x.global_position)
	if d2 > 3600.: return
	x.geste(geste, false, false)
	x.marcher(0., dt, P.monde, d2, 1., clampf(atan2(-(d.y - 1.5), maxf(.4, Vector2(d.x, d.z).length())), -.4, .4), true, x.global_basis.inverse() * d)
func _gens(dt: float) -> void:
	var a: Node3D = P.anselme.o
	if a.visible and scene in ["dos", "reveil", "manteaux"]: _vivre(a, dt)
	if n in [11, 12, 13] and not is_instance_valid(paul): # il a froid, il parle au mur
		paul = _personne(2, P.lieux.vers("col", Vector3(-1.35, .02, -4.1)), P.lieux.vers("col", Vector3(-1.9, 0, -6.)), false)
	if is_instance_valid(paul):
		if n >= 12:
			var v := P.moi.global_position - paul.position
			paul.rotation.y = lerp_angle(paul.rotation.y, atan2(v.x, v.z), 1. - exp(-dt * 2.6))
			_vivre(paul, dt)
		else: _vivre(paul, dt, "", P.lieux.vers("col", Vector3(-1.9, 1.3, -6.)))
		if n >= 14: paul.visible = false
	for i in veilleurs.size(): _vivre(veilleurs[i], dt)
func _entourer() -> void: # on se retourne : ils sont là, en cercle, et ils ne bougent pas
	var g: Vector3 = P.lieux.L.gare.treuil
	for i in 14:
		if veilleurs.size() >= 6: break
		var q := g + Vector3(0, 0, 1).rotated(Vector3.UP, i * TAU / 14. + .2) * 11.5
		if P.monde.interdit(q.x, q.z, .4) or P.monde.eau(q.x, q.z) > -1e8 or absf(P.monde.sol(q.x, q.z) - P.monde.sol(g.x, g.z)) > 4.5: continue
		veilleurs.append(_personne(veilleurs.size(), _au_sol(q), g, true))
	Sons.jouer("sursaut", null, -10.)

func sauver() -> Dictionary: return {n = n, fait = fait.keys()}
func charger(d: Dictionary) -> void:
	n = clampi(int(d.get("n", 0)), 0, ETAPES.size() - 2)
	for k in d.get("fait", []): fait[k] = true
	scene = ""
	P.interface.voile.color.a = 0.
