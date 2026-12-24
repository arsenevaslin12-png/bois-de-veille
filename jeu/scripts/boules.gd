class_name Boules
extends Node
## Les boules de neige. On rit, on se vise, on oublie où l'on est. La bête, elle, écoute.
const VITESSE := 15.
var P: Partie
var gaiete := 0.          # monte avec les jeux ; l'hôte s'en sert pour choisir son moment
var _vols: Array = []
var _main := 0.
var _maille: Mesh
var _mat: StandardMaterial3D

func installer(p: Partie) -> void:
	P = p
	name = "Boules"
	var s := SphereMesh.new()
	s.radius = .046
	s.height = .088
	s.radial_segments = 14
	s.rings = 8
	_maille = s
	_mat = Outils.pbr("neige", 6., Color(.86, .89, .94), .85)
func vider() -> void:
	for b in _vols: b.n.queue_free()
	_vols = []
	gaiete = 0.
func lancer(j: Joueur) -> void: # chez celui qui lance
	var o := j.global_position
	if _main > 0. or j.rondins > 0 or P.ski.chausse(j.id) or P.prises.tient(j.id): return
	if P.lieux.dedans(o) != "" or Grottes.dans(o) or P.monde.neige(o.x, o.z) < .05: return
	_main = 1.15
	Sons.jouer("pas_neige", o, -12., 1.5, 8.)
	j.plonge_de(.5) # on se baisse, on tasse, on lance
	await get_tree().create_timer(.55).timeout
	if not is_instance_valid(j) or not j.vivant(): return
	var b := j.cam.global_transform
	var d := (-b.basis.z + Vector3.UP * .10).normalized()
	var de := b.origin - b.basis.z * .35 + b.basis.x * .16
	Sons.jouer("tissu", null, -8., 1.4)
	if P.en_ligne(): _partir.rpc(j.id, de, d * VITESSE + j.velocity * .6)
	else: _partir(j.id, de, d * VITESSE + j.velocity * .6)

@rpc("any_peer", "call_local", "unreliable")
func _partir(id: int, o: Vector3, v: Vector3) -> void:
	if _vols.size() > 24 or v.length() > 30.: return
	var n := MeshInstance3D.new()
	n.mesh = _maille
	n.material_override = _mat
	add_child(n)
	n.global_position = o
	_vols.append({n = n, v = v, t = 0., de = id})

func actualiser(dt: float) -> void:
	_main -= dt
	gaiete = maxf(0., gaiete - dt * .05)
	for b in _vols.duplicate():
		b.t += dt
		var a: Vector3 = b.n.global_position
		b.v += Vector3(0, -9.8, 0) * dt
		var c := a + (b.v as Vector3) * dt
		var de: Joueur = P.joueurs.get(b.de)
		var h := P.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, c, 1 | 2 | 4, [de.get_rid()] if de else []))
		if h.is_empty() and b.t < 5.:
			b.n.global_position = c
			b.n.rotate_x(dt * 9.)
			continue
		_vols.erase(b)
		b.n.queue_free()
		if h.size(): _eclater(b, h, de)

func _eclater(b: Dictionary, h: Dictionary, _de: Joueur) -> void:
	var o: Vector3 = h.position
	Effets.gerbe(P, o, h.normal, "neige", .8)
	Sons.jouer("pas_neige", o, -2., 1.35, 26.)
	var c: Object = h.collider
	if c is Joueur:
		gaiete = minf(1., gaiete + .22)
		if c.local:
			var tete: bool = o.y > c.global_position.y + 1.35
			P.veille.camera.salir(.75 if tete else .3)
			P.veille.camera.taper(.25)
			c.armes.cv += Vector3(1.6 if tete else .5, randf_range(-1., 1.), randf_range(-1.4, 1.4))
		else: c.corps.exterieur.choc((b.v as Vector3).normalized())
	elif c and c.has_meta("bete") and P.hote():
		var x = c.get_meta("bete")
		if x is Wendigo: x.provoquer(P.joueurs.get(b.de))
		elif x is Bete and not x.mort: x.signaler(o - (b.v as Vector3).normalized() * 6., true)
	if P.hote(): P.bruit(o, 9.)
