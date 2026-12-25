class_name Histoire
extends Node3D
## Une seule histoire, une étape à la fois. L'objectif ne dépend jamais de l'endroit où l'on se trouve.
## Une agence recrute des gardiens que peu de gens attendent. Là-haut, on les loge, on les pèse, on les nourrit.
## Personne ne les mange. On leur donne faim. Ce qui rôde la nuit a été l'une d'entre eux.
const ETAPES := [
	["van", "", ""],
	["entre", "Entre au refuge", "C'est chez vous jusqu'à jeudi. Suis les poteaux."],
	["radio1", "Signale ton arrivée à la radio", "Elle est sur la table du refuge."],
	["pesee1", "Monte sur la balance", "C'est pour la charge de la cabine."],
	["bois", "Fends du bois à côté du refuge", "Il en faut pour passer la nuit."],
	["fusible", "Trouve le fusible à la scierie", "Sans lui, le téléphérique ne redémarre pas."],
	["pose1", "Monte le fusible à la gare du téléphérique", "Il manquera encore la courroie."],
	["soir", "Rentre au refuge", "La nuit tombe."],
	["mange", "Mange", "Quelqu'un a mis la table."],
	["dors", "Dors", "Le lit est au fond."],
	["pas", "Quelqu'un marche au-dessus. Monte voir.", "L'échelle est près de la bibliothèque."],
	["registre", "Lis le registre", ""],
	["pesee2", "Monte sur la balance", "Comme hier."],
	["radio2", "Appelle la vallée", ""],
	["paul", "Va au chalet du col", "La courroie doit y être."],
	["courroie", "Prends la courroie", ""],
	["enferme", "Enferme Paul", "Il te l'a demandé."],
	["pose2", "Monte la courroie à la gare", "Ne t'arrête pas."],
	["demarre", "Démarre le téléphérique", ""],
	["tiens", "Tiens jusqu'à l'arrivée de la cabine", ""]]
const DITS := {
	radio1 = [["Mireille", "Vous voilà. Le chauffeur m'a dit que vous étiez charmant.", 3.8], ["Mireille", "Le téléphérique a encore lâché. Il lui faut un fusible, à la scierie, et une courroie, au col.", 5.2], ["Mireille", "Mais d'abord, montez sur la balance. C'est pour la charge de la cabine.", 4.4]],
	pesee1 = [["", "@kilos", 2.4], ["Mireille", "Bon. On va arranger ça.", 2.8], ["Mireille", "Rentrez du bois avant ce soir.", 2.6]],
	bois = [["Anselme", "Je m'occupe de la cuisine. Vous ne vous occupez de rien.", 3.6], ["Anselme", "@compte", 3.2], ["Anselme", "Vous mangez de tout ?", 3.0]],
	mange = [["", "C'est très bon. Tu te ressers sans t'en rendre compte.", 3.4], ["", "Tu mords sur quelque chose de dur. Une bague.", 3.2], ["", "À l'intérieur est gravé : C. et P.", 3.4]],
	pesee2 = [["", "@kilos", 3.0], ["", "En une nuit.", 2.8]],
	radio2 = [["Mireille", "Bien dormi ? Je note. C'est très bien, vous avez bon appétit.", 4.2], ["Mireille", "@attend", 4.2], ["Mireille", "La courroie est au col. Si vous croisez quelqu'un, ne lui parlez pas.", 4.4]],
	paul = [["Paul", "Vous étiez dans le van. J'ai couru tant que j'ai pu.", 3.6], ["Paul", "Vous avez mangé, chez eux ?", 3.2], ["Paul", "Moi, onze jours. Je n'ai plus froid. C'est comme ça que ça commence.", 4.6], ["Paul", "Ils ne mangent personne. Ils donnent faim aux gens, et ils attendent.", 4.6], ["Paul", "Celle qui rôde la nuit s'appelle Claire. Je suis monté la chercher.", 4.4], ["Paul", "Vous avez sa bague. Gardez-la. Elle ne lui irait plus.", 4.4], ["Paul", "Prenez la courroie. Et fermez à clé derrière vous. De l'extérieur.", 4.2]],
	enferme = [["Paul", "Merci.", 2.2]],
	chemin = [["Mireille", "Vous avez enfermé Paul ? C'est gentil. Il commençait à s'agiter.", 4.2], ["Mireille", "Prenez votre temps. Vous devez avoir faim.", 3.6]]}
## Le trajet : [à quelle seconde, qui, quoi, durée]
const TRAJET := [
	[1.6, "Le chauffeur", "Vous avez dormi deux heures.", 2.6], [4.4, "Le chauffeur", "Vous parlez, en dormant.", 2.6],
	[10.5, "Le chauffeur", "On y est presque. Passé ce virage, il n'y a plus de réseau.", 3.6], [15.2, "Le chauffeur", "Ça n'a jamais dérangé personne.", 2.6],
	[19.0, "Le chauffeur", "Quelqu'un vous attend, en bas ?", 7.4]]
const SUITE := [ # après la réponse
	[7.4, "Le chauffeur", "Ne regardez pas trop à droite. Ça les encourage.", 3.4], [18.6, "Le chauffeur", "Il court bien, celui-là.", 2.8]]
const RADIO := Vector3(.52, 1.0, -4.22)
const TABLE := Vector3(.42, 1.0, -3.55)
const BALANCE := Vector3(-3.55, .05, -5.25)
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
var van: Van
var balance: Node3D
var cadran: Label3D
var attend := {}             # joueur -> qui l'attend, tel qu'il l'a dit au chauffeur
var choix := []              # les deux réponses proposées, tant qu'on n'a pas répondu
var _tr := -1.               # moment de la réponse
var _faim := 60.
var _aig := 0.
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
	balance = Node3D.new()
	P.combles.g.add_child(balance)
	balance.position = BALANCE
	balance.rotation.y = PI * .5
	var fonte := Outils.pbr("", 1, Color(.16, .19, .17), .55)
	var laiton := Outils.pbr("", 1, Color(.42, .34, .20), .35)
	Outils.boite(balance, Vector3(.40, .07, .52), Vector3(0, .035, .05), fonte)
	Outils.boite(balance, Vector3(.34, .012, .40), Vector3(0, .076, .08), Outils.pbr("", 1, Color(.05, .05, .05), .95))
	Outils.boite(balance, Vector3(.075, 1.28, .075), Vector3(0, .66, -.22), fonte)
	var tete := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = .15
	cy.bottom_radius = .15
	cy.height = .08
	tete.mesh = cy
	tete.material_override = laiton
	tete.rotation.x = PI * .5 - .25
	tete.position = Vector3(0, 1.38, -.20)
	balance.add_child(tete)
	var blanc := MeshInstance3D.new()
	var c2 := cy.duplicate() as CylinderMesh
	c2.top_radius = .132
	c2.bottom_radius = .132
	c2.height = .084
	blanc.mesh = c2
	blanc.material_override = Outils.pbr("", 1, Color(.62, .58, .47), .6)
	tete.add_child(blanc)
	cadran = Label3D.new()
	cadran.font_size = 60
	cadran.pixel_size = .0011
	cadran.modulate = Color(.05, .04, .04)
	cadran.outline_size = 0
	cadran.shaded = true
	cadran.text = "0,0"
	cadran.position = Vector3(0, .0435, 0)
	cadran.rotation.x = -PI * .5
	tete.add_child(cadran)
	van = Van.new()
	add_child(van)
	van.installer(P)
func rang(k: String) -> int:
	for i in ETAPES.size(): if ETAPES[i][0] == k: return i
	return -1
func apres(k: String) -> bool: return n >= rang(k)
func kilos(j: Joueur) -> float: return preload("res://scripts/registre.gd").kilos(j.nom) + (.0 if not apres("pesee2") else 2.4)
func virgule(x: float) -> String: return ("%.1f" % x).replace(".", ",")
func mene() -> bool: return P != null and P.en_jeu and (P.arg.get("essai", "") in ["histoire", "van", "visite"] or P.arg.get("prises", "") == "histoire" or not (P.arg.has("essai") or P.arg.has("film") or P.arg.has("reseau")))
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
	attend = {}
	choix = []
	_tr = -1.
	_aig = 0.
	cadran.text = "0,0"
	scene = "van"
	van.partir(3.)
	if P.arg.has("prises"): # l'essai à deux copies commence à pied
		van.ranger()
		scene = ""
		n = 1
	if P.arg.has("etape"):
		van.ranger()
		scene = ""
		_aller(int(P.arg.etape))

func objectif() -> Array:
	var c := P.combles.g
	var q: Vector3 = P.lieux.L.meules.porte
	match id():
		"van": return ["", P.moi.global_position, ""]
		"radio1", "radio2": q = c.to_global(RADIO)
		"pesee1", "pesee2": q = c.to_global(BALANCE + Vector3.UP * .9)
		"enferme": q = P.lieux.L.col.porte + Vector3.UP * .6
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
	if q != P.lieux.L.meules.porte and id() in ["radio1", "radio2", "pesee1", "pesee2", "mange", "dors", "pas"] and P.lieux.dedans(P.moi.global_position) != "meules": q = P.lieux.L.meules.porte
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
		"pesee1", "pesee2": aj.call(c.to_global(BALANCE + Vector3.UP), 1.7, "Se peser", "histoire", [id()], 2.6)
		"enferme": aj.call(P.lieux.L.col.porte + Vector3.UP * .6, 3.2, "Fermer à clé", "histoire", ["enferme"], 1.6)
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
	if fini == "pesee1": fait["pese"] = true
	if DITS.has(fini): dire(fini)
	match fini:
		"radio1", "radio2": Sons.jouer("talkie", P.combles.g.to_global(RADIO), 0., 1., 14.)
		"enferme":
			Sons.jouer("loquet", P.lieux.L.col.porte + Vector3.UP, 3., .8, 30.)
			for i in 2: _son("toc", P.lieux.L.col.porte + Vector3.UP, 5.5 + i * .5, 2.)
		"fusible": # la porte claque, puis on frappe, de l'intérieur
			_son("porte_ferme", P.lieux.L.scierie.porte, .9, 5.)
			for i in 3: _son("toc", P.lieux.vers("scierie", Vector3(-1.6, 1.2, -4.8)), 3.2 + i * .7, 4.)
		"mange":
			Sons.jouer("manger", null, -6.)
			_son("manger", null, 1.9, -8.)
			_son("loquet", null, 3.8, -10.)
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
		if tx == "@kilos": tx = virgule(kilos(P.moi)) + " kg."
		if tx == "@attend": tx = {"une sœur": "Votre sœur a appelé. Je lui ai dit que vous rentriez plus tard que prévu.", "personne": "Personne n'a appelé pour vous. Je préfère vous le dire."}.get(attend.get(P.moi.id, "personne"), "Vous n'aviez pas répondu au chauffeur. J'ai mis « personne ».")
		voix.append([l[0], tx, l[2]])

# ---------- Le temps suit l'histoire
func vitesse() -> float:
	if not mene(): return 1.
	var h := P.ciel.heure
	match id():
		"van": return 0.
		"entre", "radio1", "pesee1", "bois", "fusible", "pose1": return 1. if h < 15.6 else 0.
		"soir": return 26. if h < 17.9 else 0.
		"mange", "dors": return 9. if h < 21. else 0.
		"pas", "registre": return .3
		"pesee2", "radio2", "paul", "courroie", "enferme": return 1. if h < 14.5 else 0.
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
	if apres("dors"): # il a faim, de plus en plus souvent
		_faim -= dt
		if _faim < 0. and scene == "":
			_faim = randf_range(34., 70.) if apres("pesee2") else randf_range(70., 120.)
			Sons.jouer("ventre", null, -9.)
	var but := 0.
	if P.moi.global_position.distance_to(balance.global_position) < 1.25 and fait.has("pese") or P.moi.action.get("k", "") == "histoire" and str(P.moi.action.get("a", [""])[0]).begins_with("pesee") and P.moi.progres > 0.:
		but = kilos(P.moi) + (2.4 if id() == "pesee2" else 0.)
	_aig = lerpf(_aig, but, 1. - exp(-dt * (3.4 if but > 0. else 7.)))
	if absf(_aig - but) < .05: _aig = but
	cadran.text = virgule(maxf(0., _aig + (sin(t_etape * 21.) * .25 if absf(_aig - but) > .06 else 0.)))
	if not P.hote(): return
	var w := P.wendigo
	if not apres("pose2"): w.calme = maxf(w.calme, 40.)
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
	if _dit > 0. or voix.is_empty() or scene in ["van", "epilogue"]: return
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
		"van": _trajet(dt)
		"epilogue": _retour(dt)
		"dos":
			if t > .25 and not fait.has("d1"):
				fait["d1"] = true
				Sons.jouer("pas_neige", a.position, 2., 1., 14.)
			if t > .95 and not fait.has("d2"):
				fait["d2"] = true
				I.dire("Anselme : Vous êtes le nouveau ?", 2.6)
			if not _vu and _regarde(a.position + Vector3.UP * 1.5, .84):
				_vu = true
				_sursaut(.8)
			var vers := P.moi.global_position - a.position # il parle en face, et il reste tant qu'il parle
			a.rotation.y = lerp_angle(a.rotation.y, atan2(vers.x, vers.z), 1. - exp(-dt * 2.6))
			if apres("fusible") and voix.is_empty() and _dit <= 0. and not _regarde(a.position + Vector3.UP, .3) or t > 90.:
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
		"van_part":
			van.regard = 0.
			if t > 1.2 and not fait.has("vp"):
				fait["vp"] = true
				van.v = 0.
			van.rouler(0. if t < 1.2 else 5., dt)
			if t > 17.:
				van.ranger()
				scene = ""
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
	if apres("radio2") and not apres("demarre") and not is_instance_valid(paul): # l'homme de la route
		paul = Van.homme()
		add_child(paul)
		paul.position = P.lieux.vers("col", Vector3(-1.35, .02, -4.1))
		var m := P.lieux.vers("col", Vector3(-1.9, 0, -6.)) - paul.position
		paul.rotation.y = atan2(m.x, m.z)
	if is_instance_valid(paul):
		if apres("courroie"):
			var v := P.moi.global_position - paul.position
			paul.rotation.y = lerp_angle(paul.rotation.y, atan2(v.x, v.z), 1. - exp(-dt * 2.6))
			_respirer(paul, dt, P.moi.tete.global_position)
		else: _respirer(paul, dt, P.lieux.vers("col", Vector3(-1.9, 1.3, -6.)))
	for i in veilleurs.size(): _vivre(veilleurs[i], dt, "ordonne" if t_etape > 2. + i * .7 or apres("tiens") else "") # ils disent au revoir
func _respirer(h: Humain, dt: float, vers: Vector3) -> void:
	if P.moi.global_position.distance_squared_to(h.global_position) > 1600.: return
	h.poser(0., dt, "froid", 0., .10)
	h.exterieur.suivre(h, h.global_basis.inverse() * (vers - h.global_position), dt, .85)
	h.ecrire()
func _entourer() -> void: # on se retourne : ils sont là, en cercle, et ils ne bougent pas
	var g: Vector3 = P.lieux.L.gare.treuil
	for i in 14:
		if veilleurs.size() >= 6: break
		var q := g + Vector3(0, 0, 1).rotated(Vector3.UP, i * TAU / 14. + .2) * 11.5
		if P.monde.interdit(q.x, q.z, .4) or P.monde.eau(q.x, q.z) > -1e8 or absf(P.monde.sol(q.x, q.z) - P.monde.sol(g.x, g.z)) > 4.5: continue
		veilleurs.append(_personne(veilleurs.size(), _au_sol(q), g, true))
	Sons.jouer("sursaut", null, -10.)

# ---------- Le van
func _place_de(j: Joueur) -> int:
	var l := P.joueurs.keys()
	l.sort()
	return maxi(0, l.find(j.id))
func _demander(l: Array) -> void:
	choix = l
	_tr = -1.
func _repondu() -> int: # 0 : pas encore, 1 et 2 : les réponses, 3 : le silence
	if choix.is_empty(): return 0
	if Input.is_physical_key_pressed(KEY_1) or P.arg.get("reponse", "") == "1": return 1
	if Input.is_physical_key_pressed(KEY_2) or P.arg.get("reponse", "") == "2": return 2
	return 0
func _reglage_passager(oui: bool) -> void:
	var j := P.moi
	j.set_physics_process(not oui)
	j.bouge = not oui
	j.corps.visible = not oui
	j.armes.visible = not oui
	j.lampe_on = false
	P.interface.hud.visible = true
func _dire_si(liste: Array, x: float, cle: String) -> void:
	for i in liste.size():
		var l: Array = liste[i]
		if x > l[0] and not fait.has(cle + str(i)):
			fait[cle + str(i)] = true
			P.interface.dire(("%s : %s" % [l[1], l[2]]) if l[1] != "" else l[2], l[3])
func _trajet(dt: float) -> void:
	var I := P.interface
	var j := P.moi
	if not fait.has("v0"):
		fait["v0"] = true
		_reglage_passager(true)
		P.ciel.heure = 8.4
	var fin := van.arrivee() - 3.
	var reste := fin - van.s
	van.rouler(0. if fait.has("gare") else clampf(reste * .55, .8, Van.VITESSE), dt)
	van.asseoir(j, _place_de(j), dt)
	I.voile.color.a = 1. if t < 7. else maxf(0., 1. - (t - 7.) / 2.2) if t < 10. else I.voile.color.a if fait.has("noir") else 0.
	_dire_si(TRAJET, t, "tr")
	van.regard = move_toward(van.regard, 1. if t > 19.6 and _tr < 0. and t < 27.5 or fait.has("gare") else 0., dt * 1.5)
	if t > 20.2 and choix.is_empty() and _tr < 0.: _demander(["Ma sœur.", "Personne."])
	if choix.size() and _tr < 0.:
		var r := _repondu()
		if r == 0 and t > 27.5: r = 3
		if r > 0:
			_tr = t
			choix = []
			attend[j.id] = ["une sœur", "personne", ""][r - 1]
			if P.en_ligne(): _note.rpc(j.id, attend[j.id])
			I.dire("Le chauffeur : " + ["Elle sait où vous êtes, exactement ?", "C'est plus simple.", "Ne vous en faites pas. C'est juste pour le formulaire."][r - 1], 3.2)
	if _tr > 0.:
		var u := t - _tr
		_dire_si(SUITE, u, "su")
		if u > 1.2 and van.s > 104. and not fait.has("c1"): # au loin, entre les arbres : il tient l'allure
			fait["c1"] = true
			van.lancer_course(6., 14., 4.75)
			van.course.loin = true
		if u > 6.2 and not fait.has("clac"):
			fait["clac"] = true
			Sons.jouer("loquet", van.to_global(Vector3(-.9, 1.3, .8)), 6., .7, 12.)
		if u > 11.6 and van.s > 136. and not fait.has("c2"): # il coupe vers la route
			fait["c2"] = true
			van.lancer_course(-1.5, 9.5, 5.5)
			van.course.rentre = 2.1
		if fait.has("c2") and not fait.has("main") and (van.course.dist <= 1.95 or u > 16.4):
			van.course.v = van.v
			van.course.x = lerpf(van.course.x, van.s + .50, 1. - exp(-dt * 7.))
			if absf(van.course.x - van.s - .50) < .35 or u > 16.4:
				fait["main"] = true
				fait["tm"] = u
				van.frapper()
				_sursaut(.7)
		if fait.has("main") and not fait.has("c3") and u - float(fait.tm) > .7:
			if not van.course.is_empty(): van.course.v = maxf(1.2, van.course.v - dt * 2.6)
			if u - float(fait.tm) > 5.: van.arreter_course()
		if reste < 25. and not fait.has("c3"): # la forêt s'ouvre : il est encore là, tout au fond
			fait["c3"] = true
			van.arreter_course()
			van.lancer_course(van.arrivee() + 9. - van.s, 15., .3)
			van.course.signe = -1.
			van.course.rentre = 2.6 # il débouche sur la route, loin devant, et il s'arrête
		if reste < 13. and not fait.has("d3"):
			fait["d3"] = true
			I.dire("Le chauffeur : Il y en a toujours un, la première semaine.", 3.2)
	if fait.has("c3") and van.course.size() and van.course.dist < 2.:
		van.course.v = 0.
		van.course.fixe = true
	if reste < .6 and not fait.has("gare") and _tr > 0.:
		fait["gare"] = true
		fait["tg"] = t
	if fait.has("gare"):
		var g := t - float(fait.tg)
		_dire_si([[.8, "Le chauffeur", "Voilà. Signez en bas.", 2.6], [3.6, "", "Le formulaire est déjà rempli. Ton nom. Ton poids.", 3.4], [7.4, "Le chauffeur", "Votre téléphone, s'il vous plaît. Le froid les abîme.", 3.4], [11.2, "Le chauffeur", "À jeudi.", 2.2]], g, "ga")
		if g > 4. and not fait.has("page"):
			fait["page"] = true
			Sons.jouer("page", null, -8.)
		if g > 8.4 and van.course.size() and not _regarde(van.coureur.global_position + Vector3.UP, .55) or g > 11.8: van.arreter_course()
		if g > 11.8:
			fait["noir"] = true
			I.voile.color.a = minf(1., (g - 11.8) / 1.1)
		if g > 13.4 and not fait.has("descend"):
			fait["descend"] = true
			Sons.jouer("porte_ferme", null, -3., .8)
		if g > 14.2: _descendre()
@rpc("any_peer", "reliable")
func _note(k: int, qui: String) -> void: attend[k] = qui
func _descendre() -> void: # on est dehors, le van repart sans nous
	var j := P.moi
	_reglage_passager(false)
	var o := van.to_global(Vector3(-3.1 - .9 * _place_de(j), 0, -1.2))
	j.global_position = Vector3(o.x, P.monde.sol(o.x, o.z) + .08, o.z)
	j.tete.rotation = Vector3.ZERO
	j.pitch = 0.
	j.rotation.y = van.global_rotation.y + PI + .5
	j.velocity = Vector3.ZERO
	P.interface.voile.color.a = 0.
	P.interface.noir(1.6)
	scene = "van_part"
	t = 0.
	if P.hote(): _avancer()

func finir() -> void: # la cabine a passé le col
	if P.en_ligne(): _epilogue.rpc()
	else: _epilogue()
@rpc("authority", "call_local", "reliable")
func _epilogue() -> void:
	if scene == "epilogue": return
	P.prises.vider()
	P.wendigo.visible = false
	P.wendigo.etat = "absent"
	P.wendigo.calme = 1e6
	for v in veilleurs: if is_instance_valid(v): v.visible = false
	for k in fait.keys(): if str(k).begins_with("ep"): fait.erase(k)
	voix = []
	scene = "epilogue"
	t = 0.
	choix = []
	_tr = -1.
	van.partir(60.)
	van.arriere.visible = true
	_reglage_passager(true)
func _retour(dt: float) -> void: # jeudi. On est assis devant, à côté du chauffeur. Il y a quelqu'un derrière.
	var I := P.interface
	var j := P.moi
	j.vie = 100.
	j.terre = 0.
	P.ciel.heure = 8.7
	P.jour = 3
	van.rouler(Van.VITESSE * .85, dt)
	van.asseoir(j, _place_de(j), dt)
	I.voile.color.a = 1. if t < 3.6 or fait.has("ep_noir") else maxf(0., 1. - (t - 3.6) / 2.)
	_dire_si([[.9, "", "Jeudi.", 2.2], [6.4, "La voix derrière toi", "C'est encore loin ?", 2.4], [9.2, "Le chauffeur", "On y est presque.", 2.4], [12.4, "Le chauffeur", "Quelqu'un vous attend, en bas ?", 3.0], [16.2, "La voix derrière toi", "Non. Enfin, ma mère. J'ai dit que j'appellerais ce soir.", 4.0]], t, "ep")
	van.regard = move_toward(van.regard, 1. if t > 20.6 and not fait.has("ep_fin") else 0., dt * 1.4)
	if t > 21.6 and choix.is_empty() and _tr < 0.: _demander(["Le prévenir.", "Ne rien dire."])
	if choix.size() and _tr < 0.:
		var r := _repondu()
		if r == 0 and t > 33.: r = 2
		if r > 0:
			_tr = t
			choix = []
			fait["ep_r"] = r
			if r == 1:
				Sons.jouer("ventre", null, 2., .85)
				I.dire("Tu ouvres la bouche. Tu as trop faim pour parler.", 3.8)
			else: I.dire("Tu regardes la route.", 3.0)
	if _tr > 0.:
		var u := t - _tr
		_dire_si([[4.4, "Le chauffeur", "Vous avez pris du poids.", 3.0]], u, "eq")
		if u > 7.8 and not fait.has("ep_noir"):
			fait["ep_noir"] = true
			Sons.jouer("loquet", null, 2., .7)
			van.moteur.stop()
			van.pneus.stop()
		if u > 10. and not fait.has("ep_fin"):
			fait["ep_fin"] = true
			_reglage_passager(false)
			van.ranger()
			van.arriere.visible = false
			if P.hote(): P.rpc_tous("_fin", [true, "Il y avait une place devant."])

func sauver() -> Dictionary: return {n = n, fait = fait.keys(), attend = attend.values()}
func charger(d: Dictionary) -> void:
	n = clampi(int(d.get("n", 0)), 0, ETAPES.size() - 2)
	for k in d.get("fait", []): fait[k] = true
	var a: Array = d.get("attend", [])
	if a.size(): attend[P.moi.id] = a[0]
	scene = ""
	van.ranger()
	if n == 0: n = 1
	_reglage_passager(false)
	P.interface.voile.color.a = 0.
