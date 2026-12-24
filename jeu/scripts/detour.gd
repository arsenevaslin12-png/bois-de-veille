extends RefCounted
## Guide à un mètre pour le Wendigo. Chaque pas réel reste contrôlé à 38 cm
## par Monde.passage, y compris si une nouvelle construction interrompt le chemin.
var graphe := AStarGrid2D.new()
var parcours: Array[Vector2i] = []
var prochain := 0
var attente := 0.
var destination := Vector2.INF

func initialiser(m: Monde) -> void:
	graphe.region = Rect2i(-204,-204,409,409)
	graphe.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	graphe.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	graphe.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	graphe.update()
	for z in range(-204,205):
		for x in range(-204,205):
			if m.interdit(x,z,.72):
				graphe.set_point_solid(Vector2i(x,z))
	for i in int(m.c.narbres):
		if not m.absents.has(i) and int(m.A[6*i+5]) not in [4,5,6]:
			exclure(Vector2(m.A[6*i],m.A[6*i+2]),m.rayon(i)+.51)

func exclure(c: Vector2, r: float) -> void:
	var mi := Vector2i((c-Vector2.ONE*r).floor())
	var haut := Vector2i((c+Vector2.ONE*r).ceil())
	for z in range(mi.y,haut.y+1):
		for x in range(mi.x,haut.x+1):
			if Vector2(x,z).distance_squared_to(c)<r*r and graphe.is_in_bounds(x,z): graphe.set_point_solid(Vector2i(x,z))

func libre(c: Vector2) -> Vector2i:
	var o := Vector2i(c.round())
	var resultat := Vector2i(999,999)
	var d := INF
	for rayon in range(0,8):
		for x in range(o.x-rayon,o.x+rayon+1):
			for z in range(o.y-rayon,o.y+rayon+1):
				if maxi(absi(x-o.x),absi(z-o.y))!=rayon: continue
				var ij := Vector2i(x,z)
				var ds := Vector2(x,z).distance_squared_to(c)
				if ds<d and graphe.is_in_bounds(x,z) and not graphe.is_point_solid(ij):
					resultat = ij
					d = ds
		if d<INF: break
	return resultat

func viser(m: Monde, o: Vector3, but: Vector3, dt: float) -> Vector3:
	var ici := Vector2(o.x,o.z)
	var cible := Vector2(but.x,but.z)
	attente -= dt
	if ici.distance_squared_to(cible)<9. and m.passage(o,but,.45): return but
	if attente<=0. or destination.distance_squared_to(cible)>16.:
		destination = cible
		attente = 2.
		prochain = 0
		parcours.clear()
		var debut := libre(ici)
		var fin := libre(cible)
		if debut.x<999 and fin.x<999:
			parcours = graphe.get_id_path(debut,fin,true)
	while prochain < parcours.size() and ici.distance_squared_to(Vector2(parcours[prochain]))<1.17: prochain+=1
	if prochain>=parcours.size(): return but
	# Regarder plusieurs pas devant, jamais au-delà d'un ressaut.
	for k in range(mini(prochain+4,parcours.size()-1),prochain-1,-1):
		var q := Vector3(parcours[k].x,o.y,parcours[k].y)
		if m.passage(o,q,.44):
			prochain = maxi(prochain,k-1)
			return q
	attente = minf(attente,.33)
	return but
