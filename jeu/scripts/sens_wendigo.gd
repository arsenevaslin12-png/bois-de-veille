extends RefCounted
## La seule interface entre le chasseur et les positions des joueurs.
## Un bruit, une odeur ou un pas ne peuvent jamais autoriser une frappe.
var hasard := RandomNumberGenerator.new()
var chemins := {}
var abris := {}
var lueurs := {} # une baie éclairée ne révèle jamais la position de l'occupant
var solitaires := {}
var coups := 0
var dernier_tir := -INF
var dernier_pas := -INF
var dernier_lieu := Vector3.INF
var dernier_id := 0
var dernier_sens := ""
var age := INF
var vus := {}
var mesure := 0.
var vision := false
var feu := false
var protege := false
var pression := 0.
var retenue := 0.
var derniere_case := Vector2i(999,999)
var derniere_visite := -INF
var repousses := 0
var source_feu := Vector3.INF

func oublier() -> void:
	lueurs.clear()
	dernier_lieu = Vector3.INF
	dernier_id = 0
	dernier_sens = ""
	age = INF
	vision = false
	feu = false
	protege = false
	vus.clear()

func passage(pos: Vector3, instant: float) -> void:
	var case_: Vector2i = Vector2i(floori(pos.x/8.),floori(pos.z/8.))
	if derniere_case == case_ or instant-derniere_visite < 1.6: return
	derniere_case = case_
	derniere_visite = instant
	if chemins.size() >= 96 and not chemins.has(case_): chemins.erase(chemins.keys()[0])
	var n: Dictionary = chemins.get(case_,{point=pos, visites=0., date=instant})
	n.visites = minf(12.,n.visites+1.)
	n.point = n.point.lerp(pos,.34)
	n.date = instant
	chemins[case_] = n

func retour(defaut: Vector3) -> Vector3:
	var meilleur := .0
	for lieu in chemins.values():
		var note: float = lieu.visites + hasard.randf()*.36
		if note > meilleur:
			meilleur = note
			defaut = lieu.point
	return defaut

func coucher() -> void:
	# La mémoire des lieux s'affaiblit d'une nuit à l'autre.
	for k in chemins.keys():
		chemins[k].visites *= .82
		if chemins[k].visites < .26: chemins.erase(k)
	for k in solitaires: solitaires[k] *= .8
	derniere_case = Vector2i(999,999)
	oublier()

func _prendre(pos: Vector3, sens: String, identite: int) -> void:
	dernier_lieu = pos
	dernier_id = identite
	dernier_sens = sens
	age = 0.

func _incertain(p: Partie, pos: Vector3, rayon: float) -> Vector3:
	var q := pos + Vector3.BACK.rotated(Vector3.UP,hasard.randf()*TAU)*rayon
	q.y = p.monde.sol(q.x,q.z)
	return q

func examiner(p: Partie, origine: Vector3, avant: Vector3, ecart: float) -> void:
	lueurs.clear()
	vus.clear()
	vision = false
	protege = false
	feu = false
	pression = p.eclaire(origine+Vector3.UP*1.6)
	var air = p.vivants
	var maintenant: float = air.horloge
	var nez := origine+Vector3.UP*1.35
	var clarte := 1.-p.ciel.nuit()
	var meilleur := -INF
	var choix := 0
	var odeur := Vector3.INF
	var plus_fort := 0.
	for j: Joueur in p.joueurs.values():
		if not j.vivant() or p.veille.caches.has(j.id): continue
		var point := j.global_position
		var v := point-origine
		var d := v.length()
		if d > 79.: continue
		var direction := Vector3(v.x,0.,v.z).normalized()
		var eclat := j.lampe_on or p.pres_du_feu(point,5.)
		if j.lampe_on and d<30.:
			var lieu:=p.lieux.dedans(point)
			if lieu!="":
				for f in p.fenetres.baies.values():
					if f.nom!=lieu or (origine-f.centre).dot(f.normal)<1.: continue
					if p.vue(nez,f.centre+f.normal*.32):
						lueurs[lieu]=true
						break
		var portee := (71. if eclat else 28.+clarte*14.+minf(j.velocity.length()*2.2,12.))
		if j.accroupi and not eclat: portee *= .56
		portee *= 1.-.35*air.tempete
		if d<portee and (d<1.6 or avant.dot(direction)>(-.36 if eclat else .19)):
			if p.vue(nez,point+Vector3.UP*(.82 if j.accroupi else 1.35)):
				vus[j.id] = point
				var note: float = 50.-d+minf(8.,solitaires.get(j.id,0.))+(3. if j.id==dernier_id else 0.)
				if repousses>=2 and p.pres_du_feu(point,7.): note-=55.
				if note > meilleur:
					choix = j.id
					meilleur = note
				continue
		# Le vent transporte une direction. Même en plein courant porteur la
		# distance estimée reste fausse. Une façade arrête le panache.
		var alignement: float = -air.vent.dot(direction)
		var rayon := (5. + 48.*smoothstep(.42,.99,alignement))*(1.-.44*float(air.tempete))
		if d<rayon and 1.-d/rayon>plus_fort and p.lieux.dedans(point)=="":
			plus_fort = 1.-d/rayon
			odeur = origine+direction.rotated(Vector3.UP,hasard.randf_range(-.24,.24))*clampf(d*.62,2.4,15.)
	var bruit := Vector3.INF
	var importance := .0
	for son in p.bruits:
		var portee: float = son[1]*(1.-.3*air.tempete)
		var d := nez.distance_to(son[0])
		if d>=portee or portee/(d+1.)<=importance: continue
		if not p.vue(nez,son[0]+Vector3.UP*.65) and d>portee*.65: continue
		importance = portee/(d+1.)
		bruit = _incertain(p,son[0],clampf(d*.13,.7,9.))
		if son[1]>=95. and maintenant-dernier_tir>.53:
			dernier_tir = maintenant
			coups += 1
			retenue = maxf(retenue,3.+minf(6.,coups))
	if choix!=0:
		vision = true
		var point: Vector3 = vus[choix]
		_prendre(point,"vue",choix)
		var maison := p.lieux.dedans(point)
		# Être sous le toit reste protecteur tant que l'approche, le bris
		# et l'entrée n'ont pas réellement abouti dans cette maison.
		protege = maison not in ["","galerie","hangar"] and maison!=p.wendigo.entree.piece
		feu = p.pres_du_feu(point,7.)
		if protege: abris[maison] = point
		if vus.size()==1: solitaires[choix] = minf(18.,float(solitaires.get(choix,0.))+ecart)
		passage(point,maintenant)
		return
	if bruit.is_finite():
		_prendre(bruit,"bruit",0)
		return
	if odeur.is_finite():
		if age>.85 or dernier_sens!="odeur":
			odeur.y = p.monde.sol(odeur.x,odeur.z)
			_prendre(odeur,"odeur",0)
		return
	# Une trace découverte conduit au dernier pied imprimé, jamais jusqu'à
	# son propriétaire. Les pas déjà lus ne rafraîchissent pas la mémoire.
	for i in range(air.traces.size()-1,-1,-1):
		var pas: Dictionary = air.traces[i]
		if pas.t<=dernier_pas or maintenant-pas.t>95.: break
		if origine.distance_squared_to(pas.pos)>11.*11.: continue
		if not p.vue(nez,pas.pos+Vector3.UP*.32): continue
		dernier_pas = pas.t
		_prendre(pas.pos,"trace",0)
		passage(pas.pos,maintenant)
		return
	if age>18.: oublier()

func contact(p: Partie, cible: Joueur, origine: Vector3, direction: Vector3) -> bool:
	# Nouvelle vérification à l'impact, indépendamment de la cadence des sens.
	if not is_instance_valid(cible) or not cible.vivant() or p.veille.caches.has(cible.id): return false
	var q := cible.global_position
	var vect := q-origine
	if vect.length()>2.72 or absf(vect.y)>1.85: return false
	if direction.dot(Vector3(vect.x,0,vect.z).normalized())<.57: return false
	var piece:=p.lieux.dedans(q)
	if p.pres_du_feu(q,7.) or (piece not in ["","hangar","galerie"] and (piece!=p.wendigo.entree.piece or piece!=p.lieux.dedans(origine))): return false
	return p.vue(origine+Vector3.UP*1.25,q+Vector3.UP)

func hors_vue(partie: Partie, o: Vector3) -> bool:
	# La vérification de visibilité interdit une apparition/disparition.
	# Elle ne renvoie ni joueur, ni point de poursuite.
	for j: Joueur in partie.debout():
		if o.distance_squared_to(j.global_position)<24.*24.: return false
		var oeil := j.global_position+Vector3.UP*1.6
		var avant := -j.global_basis.z.normalized()
		if avant.dot((o-oeil).normalized())<.18: continue
		for h in [.45,1.55,2.95]:
			if partie.vue(oeil,o+Vector3.UP*h): return false
	return true
