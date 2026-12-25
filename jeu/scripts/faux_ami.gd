class_name FauxAmi
extends Node3D
## Anselme, un survivant de la station. Il aide, il cuisine, il montre le chemin. La nuit il met un crâne sur son visage
## et marque la porte des gens qui l'ont accueilli. Rien ne le dit au joueur : tout se voit, si l'on regarde.
const PHRASES := {
	bonjour = "Anselme : Vous êtes du refuge ? Moi, c'est Anselme.",
	ragout = "Anselme : J'ai du ragoût. Il y en a toujours trop.",
	jour = "Anselme : Il prend ceux qui courent. Marchez.",
	soir = "Anselme : Cette nuit, laissez la porte entrouverte. Pour les braises.",
	dent = "Tu mords sur quelque chose. Une dent. Pas une dent de bête.",
	masque = "Anselme : Vous étiez si gentils."}
var P: Partie
var o: Node3D                # son corps, le même que ceux de la clairière
var but := Vector3.ZERO
var v := 0.
var action := ""
var etat := "loin"           # loin, visite, suit, part, veille, marque, fuit
var regard := Vector3.ZERO
var connu := false
var repas := 0
var demasque := false
var ami: Joueur
var guide := preload("res://scripts/detour.gd").new()
var _t := 0.
var _env := 0.
var _dit := 0.
var _net := []
var _marque := -1
var _parole := 0

func installer(p: Partie) -> void:
	P = p
	name = "FauxAmi"
	guide.graphe = p.monde.detour.graphe
	o = preload("res://scripts/secte_porteur.gd").new()
	add_child(o)
	o.preparer(5)
	o.visible = false
func vider() -> void:
	etat = "loin"
	connu = false
	repas = 0
	demasque = false
	ami = null
	_su = []
	_marque = -1
	_net = []
	_t = 0.
	v = 0.
	action = ""
	o.visible = false
	o.costume(false)
	o.position = _sol(P.lieux.L.gare.porte + Vector3(3., 0., -4.))

func _sol(q: Vector3) -> Vector3: return Vector3(q.x, P.monde.sol(q.x, q.z) + P.monde.neige(q.x, q.z) * .68, q.z)
func _perron(cote := 1.) -> Vector3: # devant le chalet, un peu de côté
	var l: Dictionary = P.lieux.L.meules
	return _sol((l.noeud as Node3D).global_transform * Vector3(3.1 * cote, 0., 8.4))
func _vu(q: Vector3) -> bool:
	for j: Joueur in P.debout():
		var d := q + Vector3.UP * 1.2 - j.tete.global_position
		if d.length() < 60. and (d.length() < 7. or (-j.global_basis.z).dot(d.normalized()) > .3) and P.vue(j.tete.global_position, q + Vector3.UP * 1.3): return true
	return false
func _proche(q: Vector3) -> Joueur:
	var r: Joueur = null
	var m := INF
	for j: Joueur in P.debout():
		var d := j.global_position.distance_to(q)
		if d < m and not Grottes.dans(j.global_position):
			m = d
			r = j
	return r

func actions(j: Joueur, aj: Callable) -> void:
	if P.histoire.mene() or not o.visible or demasque or o.nocturne == 1 or etat in ["part", "marque", "veille", "fuit"]: return
	if o.position.distance_to(j.global_position) > 2.6: return
	if not connu: aj.call(o.position, 2.4, "Parler", "ami", [0], .4)
	else:
		aj.call(o.position, 2.4, "Parler à Anselme", "ami", [1], .4)
		if j.faim < 70.: aj.call(o.position + o.global_basis.x * .1, 2.35, "Accepter le ragoût", "ami", [2], 1.8)
func demander(a: Array, j: Joueur) -> void: # hôte
	if a.is_empty() or not o.visible or demasque or o.position.distance_to(j.global_position) > 3.4: return
	match int(a[0]):
		0:
			connu = true
			_phrase("bonjour", 0)
			etat = "suit"
			ami = j
		1:
			_parole += 1
			_phrase("soir" if P.ciel.heure > 16.5 or P.ciel.heure < 5. else _savoir(j) if P.jour > 0 or _parole > 2 else "ragout" if _parole % 2 else "jour", 0)
			ami = j
		2:
			repas += 1
			P.donner(j, {ragout = 1})
			if repas == 2: _phrase("dent", j.id)
			P.rpc_tous("_son", ["manger", j.global_position, -8.])
var _su := []
func _savoir(j: Joueur) -> String: # il en sait trop, et il le dit gentiment
	var l := ["Anselme : Vous dormez toujours du même côté. Moi aussi, avant.",
		"Anselme : Cette nuit vous vous êtes levé deux fois. Je n'ai pas dit bonsoir.",
		"Anselme : Ne regardez pas la forêt quand elle vous regarde.",
		"Anselme : On vous a gardé une place. Ce n'est pas pressé.",
		"Anselme : J'aime bien quand vous laissez la lampe allumée. On vous voit de loin."]
	for x: Joueur in P.joueurs.values(): if x != j: l.append("Anselme : %s parle en dormant. Il dit votre nom." % x.nom)
	if P.prises.manque.has(j.id): l = ["Anselme : Il vous manque quelque chose. Ne le cherchez pas, il a servi."]
	var reste := l.filter(func(t): return t not in _su)
	if reste.is_empty():
		_su = []
		reste = l
	var t: String = reste[randi() % reste.size()]
	_su.append(t)
	return t
func _phrase(k: String, id: int) -> void:
	if P.en_ligne(): _parler.rpc(k, id)
	else: _parler(k, id)
@rpc("authority", "call_local", "reliable")
func _parler(k: String, id: int) -> void:
	if not P.moi or id != 0 and id != P.moi.id: return
	if id == 0 and P.moi.global_position.distance_to(o.position) > 16.: return
	P.interface.dire(PHRASES.get(k, k), 4.6)

func actualiser(dt: float) -> void:
	if not P.moi or P.histoire.mene(): return
	if P.hote(): _vivre(dt)
	elif _net.size():
		var k := 1. - exp(-dt * 10.)
		o.visible = _net[0]
		o.position = _net[1] if o.position.distance_to(_net[1]) > 8. else o.position.lerp(_net[1], k)
		o.rotation.y = lerp_angle(o.rotation.y, _net[2], k)
		v = _net[3]
		action = _net[4]
		regard = _net[6]
		if o.nocturne != _net[5]: o.costume(_net[5] == 1)
	if not o.visible: return
	var d2 := P.moi.global_position.distance_squared_to(o.position)
	if d2 > 150. * 150.: return
	o.geste(action, false, false)
	var d := regard - o.position
	o.marcher(v, dt, P.monde, d2, 1. if v < .16 else 0., clampf(atan2(-(d.y - 1.5), maxf(.4, Vector2(d.x, d.z).length())), -.35, .35), action in ["alerte", "ordonne"], o.basis.inverse() * d)
	if P.hote():
		_env -= dt
		if _env < 0. and P.en_ligne():
			_env = .1
			_place.rpc([o.visible, o.position, o.rotation.y, v, action, o.nocturne, regard])
@rpc("authority", "unreliable_ordered")
func _place(l: Array) -> void: if l.size() == 7: _net = l

func _vivre(dt: float) -> void:
	if P.arg.has("essai") and P.arg.essai != "ami" or P.histoire.mene(): return
	var h := P.ciel.heure
	var nuit := h > 20.6 or h < 5.2
	_t -= dt
	_dit -= dt
	action = ""
	var pres := _proche(o.position)
	if pres: regard = pres.global_position + Vector3.UP * 1.5
	if demasque and etat != "fuit": # il ne reviendra plus en ami
		o.visible = nuit
		if nuit and o.nocturne != 1: o.costume(true)
		but = _sol(P.secte.camp + Vector3(1.9, 0., 2.6))
		_aller(dt, 1.3)
		return
	match etat:
		"loin":
			o.visible = false
			if not nuit and h > 8.9 and P.t_jeu > 55. and not _vu(_perron(1.) + Vector3(0, 0, 0)):
				# Le premier matin il vient de la route ; les suivants, il est simplement là.
				o.position = _perron(1.) if P.jour > 0 else _sol(P.lieux.L.meules.porte + (P.lieux.L.meules.noeud as Node3D).global_basis * Vector3(9., 0., 26.))
				o.costume(false)
				o.visible = true
				etat = "visite"
		"visite", "suit":
			if nuit and P.jour + int(h > 20.) > 0 and not _vu(o.position):
				etat = "part"
				return
			var suivre: bool = etat == "suit" and is_instance_valid(ami) and ami.vivant() and not Grottes.dans(ami.global_position) and P.lieux.dedans(ami.global_position) == "" and h < 19.4 and ami.global_position.distance_to(o.position) < 70. and not P.ski.chausse(ami.id)
			if suivre:
				var d := ami.global_position.distance_to(o.position)
				but = ami.global_position + ami.global_basis.z * 5. if d > 7.5 else o.position
				regard = ami.global_position + Vector3.UP * 1.5
				if h > 16.2: # le soir il ne marche plus que lorsqu'on lui tourne le dos
					var fige := _vu(o.position)
					but = o.position if fige else ami.global_position + ami.global_basis.z * 1.6
					_aller(dt, 0. if fige else 2.1)
				else: _aller(dt, 2.7 if d > 14. else 1.55)
			else:
				but = _perron(1.)
				_aller(dt, 1.35)
				if not connu and v < .1 and pres and pres.global_position.distance_to(o.position) < 13.: action = "ordonne" # il lève la main
		"part":
			but = _sol(P.secte.camp + Vector3(1.9, 0., 2.6))
			regard = but + Vector3.UP
			_aller(dt, 1.7)
			if o.nocturne != 1 and not _vu(o.position) and o.position.distance_to(_perron(1.)) > 16.: o.costume(true)
			if o.position.distance_to(but) < 1.:
				etat = "veille"
				_t = 60.
			_reconnaitre()
		"veille":
			regard = P.secte.camp + Vector3.UP
			action = "prie"
			v = 0.
			if h > 5.2 and h < 9.:
				etat = "loin"
				o.costume(false)
			elif _t < 0. and _marque != P.jour and not P.secte.marque: etat = "marque"
			_reconnaitre()
		"marque": # il revient chez ceux qui l'ont nourri de leur feu
			but = _sol(P.lieux.L.meules.porte)
			regard = P.lieux.L.meules.porte + Vector3.UP * 1.4
			_aller(dt, 1.5)
			if o.position.distance_to(but) < 1.6:
				action = "marque"
				_marque = P.jour
				if _t > -999. and not _vu(o.position):
					P.secte._deposer(true, false)
					etat = "part"
			if h > 5.2 and h < 9.: etat = "loin"; o.costume(false)
			_reconnaitre()
		"fuit":
			_aller(dt, 3.6)
			if _t < 0. and not _vu(o.position):
				etat = "loin"
				o.visible = false

func _reconnaitre() -> void: # une lampe en plein visage
	if o.nocturne != 1: return
	for j: Joueur in P.debout():
		var d := o.position + Vector3.UP * 1.6 - j.tete.global_position
		if j.lampe_on and d.length() < 9. and (-j.global_basis.z).dot(d.normalized()) > .88 and P.vue(j.tete.global_position, o.position + Vector3.UP * 1.6):
			demasque = true
			etat = "fuit"
			_t = 9.
			but = _sol(o.position + (o.position - j.global_position).normalized() * 45.)
			if P.en_ligne(): _tomber_masque.rpc()
			else: _tomber_masque()
			if P.wendigo.etat in ["absent", "rode"]:
				P.wendigo.calme = 0.
				P.wendigo.apparaitre(34.)
			return
@rpc("authority", "call_local", "reliable")
func _tomber_masque() -> void:
	demasque = true
	if o.habits.has("masque"): o.habits.masque.visible = false
	Sons.jouer("os", o.position + Vector3.UP, 2., 1.2, 25.)
	if P.moi.global_position.distance_to(o.position) < 20.: P.interface.dire(PHRASES.masque, 4.)

func _aller(dt: float, allure: float) -> void:
	var ici := o.position
	var reste := Vector2(but.x - ici.x, but.z - ici.z).length()
	var vise := but if reste < 2.5 else guide.viser(P.monde, ici, but, dt)
	var axe := (vise - ici) * Vector3(1, 0, 1)
	var veut := allure if reste > .45 else 0.
	if veut > 0.:
		var d := P.eviter(ici, axe.normalized(), .9)
		o.rotation.y = rotate_toward(o.rotation.y, atan2(d.x, d.z), dt * 3.4)
		veut *= smoothstep(-.1, .8, d.dot(o.basis.z.normalized()))
		v = move_toward(v, veut, dt * 3.5)
		var q := ici + d * minf(v * dt, reste)
		if not P.monde.passage(ici, q, .22): q = ici
		o.position = _sol(q)
		v = Vector2(q.x - ici.x, q.z - ici.z).length() / maxf(dt, .001)
	else:
		v = move_toward(v, 0., dt * 5.)
		var c := regard - ici
		if Vector2(c.x, c.z).length() > .2: o.rotation.y = rotate_toward(o.rotation.y, atan2(c.x, c.z), dt * 2.6)
