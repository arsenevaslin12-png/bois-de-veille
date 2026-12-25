extends Node
## La carte est grande et les bêtes sont loin. De temps en temps, l'une d'elles croise notre route.
## On déplace un animal que personne ne voit, juste hors du regard, et on le laisse traverser devant nous.
var P: Partie
var _t := 25.
var vues := 0
var force := ""             # pour filmer : quelle bête envoyer

func vider() -> void: _t = 25.
func actualiser(dt: float) -> void:
	if not P or not P.hote() or P.silence: return
	_t -= dt
	if _t > 0. or P.debout().is_empty(): return
	_t = 6.
	var j: Joueur = P.debout()[randi() % P.debout().size()]
	var o := j.global_position
	if Grottes.dans(o) or P.lieux.dedans(o) != "": return
	var nuit := P.ciel.nuit() > .5
	var genres := ["loup", "renard", "lievre"] if nuit else ["cerf", "cerf", "cerf", "lievre", "renard", "sanglier"]
	var genre: String = genres[randi() % genres.size()]
	for b: Bete in P.betes: # il y en a déjà une tout près : inutile
		if b.espece == genre and not b.mort and b.global_position.distance_to(o) < 60.: return
	if force != "": genre = force
	var meute := []
	for b: Bete in P.betes:
		if b.espece != genre or b.mort or P.voit_joueur(b.global_position + Vector3.UP): continue
		var chef: Bete = b.chef if is_instance_valid(b.chef) else b
		if meute.is_empty() or meute[0].chef == chef or meute[0] == chef or b.chef == meute[0]: meute.append(b)
	if meute.is_empty(): return
	var marche := Vector3(j.velocity.x, 0, j.velocity.z)
	var f := marche.normalized() if marche.length() > .6 else -j.global_basis.z
	for i in 60:
		var s := 1. if randf() < .5 else -1.
		var a := o + f.rotated(Vector3.UP, s * randf_range(1.02, 1.16)) * randf_range(27., 42.)
		var z := o + f.rotated(Vector3.UP, -s * randf_range(.2, .7)) * randf_range(24., 38.)
		if not _bon(a) or not _bon(z) or P.voit_joueur(Vector3(a.x, P.monde.sol(a.x, a.z) + 1., a.z)): continue
		for k in meute.size():
			var b: Bete = meute[k]
			var q := a + Vector3(k % 2 * 2.2 - 1.1, 0, k * 1.9).rotated(Vector3.UP, atan2((z - a).x, (z - a).z))
			if not _bon(q): q = a
			b.global_position = Vector3(q.x, P.monde.sol(q.x, q.z), q.z)
			b.maison = b.global_position
			b.but = z + Vector3(randf_range(-2., 2.), 0, randf_range(-2., 2.))
			b.etat = "va"
			b.t = 40.
			b.sursaut = {}
			b.besoins.but_naturel = b.but
			b.rotation.y = atan2(z.x - a.x, z.z - a.z)
		vues += 1
		_t = randf_range(38., 75.)
		return
func _bon(q: Vector3) -> bool:
	return maxf(absf(q.x), absf(q.z)) < 192. and not P.monde.interdit(q.x, q.z, .8) and P.lieux.libre(q.x, q.z, 9.) and P.troncs(q, .9).is_empty() and P.monde.eau(q.x, q.z) < -1e8
