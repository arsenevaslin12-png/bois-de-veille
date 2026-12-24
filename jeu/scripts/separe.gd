class_name Separe
extends Node
## Être seul alors qu'on était quatre. Le sol cède, ou la bête emporte quelqu'un : il se réveille sous terre,
## les sorties bouchées par la neige. Chaque sortie porte un signe à l'ocre, le même dessous et dehors.
## Celui d'en bas décrit ce qu'il voit au talkie, ceux d'en haut cherchent la bonne faille et creusent.
const SIGNES := ["ocre_oeil", "ocre_dents", "ocre_main"]
var P: Partie
var perdus := {}          # joueur -> instant à partir duquel on vérifie s'il est ressorti
var bouche := [false, false, false]
var ordre := [0, 1, 2]    # quel signe sur quelle faille
var _decals: Array[Decal] = []
var _tas: Array[MeshInstance3D] = []
var _delai := 200.
var _fait := -1
var _trous: Array[Node3D] = []

func installer(p: Partie) -> void:
	P = p
	name = "Separe"
func vider() -> void:
	perdus = {}
	bouche = [false, false, false]
	_delai = 200.
	_fait = -1
	for d in _decals: d.queue_free()
	for d in _tas: d.queue_free()
	for d in _trous: if is_instance_valid(d): d.queue_free()
	_decals = []
	_tas = []
	_trous = []
func debut(graine: int) -> void: # mêmes signes chez tout le monde
	var r := RandomNumberGenerator.new()
	r.seed = graine
	ordre = [0, 1, 2]
	for i in 3:
		var k := r.randi_range(i, 2)
		var x: int = ordre[i]
		ordre[i] = ordre[k]
		ordre[k] = x
	for n in 3:
		var s: Array = Grottes.FAILLES[n]
		var o := Vector3(s[0], P.monde.sol(s[0], s[1]) + 1.25, s[1])
		_sur_la_roche(o + Vector3(0, .15, 2.0).rotated(Vector3.UP, s[2]), Vector3(0, 0, -1).rotated(Vector3.UP, s[2]), n)
		_sur_la_roche(P.grottes.fond(n) + Vector3.UP * 1.4, Vector3(0, 0, 1).rotated(Vector3.UP, float(Grottes.SORTIES[n][1])), n)
		var tas := MeshInstance3D.new() # la neige tassée dans l'ouverture
		var m := SphereMesh.new()
		m.radius = 1.25
		m.height = 2.3
		tas.mesh = m
		tas.material_override = Outils.pbr("neige", 1.6, Color(.80, .84, .90), .8)
		add_child(tas)
		tas.global_position = Vector3(s[0], P.monde.sol(s[0], s[1]) + .35, s[1]) + Vector3(0, 0, -.25).rotated(Vector3.UP, s[2])
		tas.visible = false
		_tas.append(tas)

func _sur_la_roche(oeil: Vector3, vers: Vector3, n: int) -> void: # la paroi la plus proche, à hauteur d'homme
	var e := P.get_world_3d().direct_space_state
	var mieux := {}
	var note := INF
	for i in 15:
		var d := vers.rotated(Vector3.UP, (i - 7) * .17)
		var h := e.intersect_ray(PhysicsRayQueryParameters3D.create(oeil, oeil + d * 6., 1))
		if h.is_empty(): continue
		var x: float = oeil.distance_to(h.position) + absf(i - 7) * .16 + absf((h.normal as Vector3).y) * 2.
		if x < note:
			note = x
			mieux = {o = h.position, d = d}
	if mieux.is_empty(): mieux = {o = oeil + vers * 1.5, d = vers}
	_signe(mieux.o, atan2(mieux.d.x, mieux.d.z) + PI, n)

func _signe(o: Vector3, cap: float, n: int) -> void:
	var d := Decal.new()
	d.texture_albedo = load("res://tex/%s.png" % SIGNES[ordre[n]])
	d.size = Vector3(.95, 1.5, .95)
	d.modulate = Color(.74, .20, .07)
	d.albedo_mix = .92
	d.normal_fade = 0.
	d.upper_fade = .01
	d.lower_fade = .01
	add_child(d)
	d.global_position = o
	d.basis = Basis(Vector3.UP, cap) * Basis(Vector3.RIGHT, PI * .5)
	_decals.append(d)

func _amis_dehors(id: int) -> bool:
	for j: Joueur in P.joueurs.values(): if j.id != id and j.vivant() and not Grottes.dans(j.global_position): return true
	return false

## La bête a traîné quelqu'un jusqu'à une faille (hôte).
func emporter(id: int, n: int) -> void:
	if P.en_ligne(): _tomber.rpc(id, n, true)
	else: _tomber(id, n, true)

@rpc("authority", "call_local", "reliable")
func _tomber(id: int, n: int, enleve: bool) -> void:
	var j: Joueur = P.joueurs.get(id)
	if not j: return
	perdus[id] = P.t_jeu + 9. # le temps qu'il arrive en bas chez tout le monde
	var seul := not _amis_dehors(id)
	for i in 3: _boucher(i, not seul)
	var o := j.global_position
	if not enleve:
		P.neige.kick(o + Vector3.UP * .2, Vector3.UP * 2., 40)
		Effets.nuage(P, o + Vector3.UP * .4, 1.2, Color(.88, .91, .96, .3), Vector3.UP, 16)
		Sons.jouer("eboulement", o, 4., .8, 90.)
		Sons.jouer("douleur", o, 4., 1., 90.)
		_trou(o)
	if j.terre > 0.: P._releve(id)
	if not j.local:
		return
	var g := P.grottes
	var salle: Array = g.plan.salles["taniere" if enleve else "cathedrale"]
	var but := g.local_(salle[0], salle[1])
	var pres := INF
	for k in g.points: # au milieu de la salle, là où l'on tient debout
		var q: Vector3 = g.points[k][0]
		if q.distance_to(but) < pres and g.plafond(q.x, q.z) > 1.6:
			pres = q.distance_to(but)
			o = q
	P.interface.noir(5.5 if enleve else 3.)
	j.global_position = o + Vector3.UP * (.1 if enleve else 1.2)
	j.velocity = Vector3.ZERO
	j.lampe_on = false
	j.vie = maxf(18., j.vie - (0. if enleve else 14.))
	P.veille.camera.taper(1.)
	P.veille.camera.salir(.8)

func _trou(o: Vector3) -> void: # la croûte a cédé : un creux sombre, déjà en train de se combler
	var d := Decal.new()
	d.texture_albedo = load("res://tex/sang_f2.png")
	d.modulate = Color(.02, .03, .05, .96)
	d.size = Vector3(2.4, 1.2, 2.4)
	add_child(d)
	d.global_position = Vector3(o.x, P.monde.sol(o.x, o.z) + .1, o.z)
	_trous.append(d)
	for i in 9:
		var a := i * TAU / 9.
		P.neige.add_footprint(Vector3(o.x + cos(a) * .55, P.monde.sol(o.x, o.z), o.z + sin(a) * .55), a, .5, .5, .4)

func _boucher(n: int, oui: bool) -> void:
	bouche[n] = oui
	if n < _tas.size(): _tas[n].visible = oui

func actions(j: Joueur, aj: Callable) -> bool: # vrai : les passages habituels sont fermés
	if not bouche.has(true): return false
	for n in 3:
		if Grottes.dans(j.global_position):
			if bouche[n]: aj.call(P.grottes.fond(n), 1.9, "Bouché. Quelqu'un doit creuser dehors", "", [], 99.)
			else: aj.call(P.grottes.fond(n), 1.9, "Remonter à la surface", "grotte", [n, 0], 1.1)
		else:
			var s: Array = Grottes.FAILLES[n]
			var o := Vector3(s[0], P.monde.sol(s[0], s[1]), s[1]) + Vector3(0, 0, .5).rotated(Vector3.UP, s[2])
			if bouche[n]: aj.call(o, 2.6, "Creuser la neige", "creuser", [n], 6.)
			else: aj.call(o, 2.4, "Entrer dans " + Grottes.NOMS[n], "grotte", [n, 1], 1.4)
	return true
func creuser(n: int, j: Joueur) -> void: # hôte
	if n not in [0, 1, 2] or not bouche[n] or Vector2(Grottes.FAILLES[n][0], Grottes.FAILLES[n][1]).distance_to(Vector2(j.global_position.x, j.global_position.z)) > 5.: return
	if P.en_ligne(): _ouvrir.rpc(n)
	else: _ouvrir(n)
@rpc("authority", "call_local", "reliable")
func _ouvrir(n: int) -> void:
	_boucher(n, false)
	var o := _tas[n].global_position
	P.neige.kick(o, Vector3.UP * 2.5, 40)
	Sons.jouer("neige_glisse", o, 3., .8, 50.)
	Sons.jouer("eboulement", P.grottes.fond(n), 0., 1.1, 60.)

func actualiser(dt: float) -> void:
	for id in perdus.keys():
		var j: Joueur = P.joueurs.get(id)
		if not j or j.mort or P.t_jeu > float(perdus[id]) and j.vivant() and not Grottes.dans(j.global_position if j.local else j.cible_p) and not (j.local and P.interface.voile.color.a > .9): perdus.erase(id)
	if perdus.is_empty() and bouche.has(true): for n in 3: _boucher(n, false)
	if not P.hote(): return
	_delai -= dt
	if _delai > 0. or _fait == P.jour or P.debout().size() < 2 or P.joueurs.size() < 2 or not P.prises.cours.is_empty(): return
	_delai = 6.
	# Une fois par jour au plus, sur une pente chargée, loin des maisons : la croûte cède sous un seul pas.
	var j: Joueur = P.debout()[randi() % P.debout().size()]
	var o := j.global_position
	if Grottes.dans(o) or j.velocity.length() < 1.2 or P.ski.chausse(j.id) or P.lieux.dedans(o) != "" or not P.lieux.libre(o.x, o.z, 14.) or P.monde.neige(o.x, o.z) < .22 or P.monde.pente(o.x, o.z) > .5 or randf() > .10: return
	_fait = P.jour
	if P.en_ligne(): _tomber.rpc(j.id, -1, false)
	else: _tomber(j.id, -1, false)
