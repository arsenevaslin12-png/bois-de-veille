extends RefCounted
## Trois tours complets, du matin au lit. La durée du jour est intégrée par
## pas de cinq secondes. Les déplacements entre postes sont instantanés.
var p: Partie
var j: Joueur
var e: Node
var q
var terrain := Vector3.ZERO
var lit := ""
var humidite := 0.
var tempete := 0.
var soif := 0.
var fatigue := 0.

func _faire(a: Array) -> void:
	p.demander("quotidien",a)

func _temps(dt: float) -> void:
	p.t_jeu += dt
	p.ciel.heure = fposmod(p.ciel.heure+dt*24./1320.*(1.35 if p.ciel.nuit()>.5 else 1.),24.)
	p.vivants.actualiser(dt)
	p.lieux.maj(p.ciel.nuit(),dt)
	j.survivre(dt)
	q.actualiser(dt)
	var s: Dictionary = q.etat(j)
	soif = maxf(soif,s.soif)
	fatigue = maxf(fatigue,s.fatigue)
	humidite = maxf(humidite,s.humide)
	tempete = maxf(tempete,p.vivants.tempete)

func _neige() -> bool:
	for x in range(-100,101,4):
		for z in range(-100,101,4):
			if p.monde.neige(x,z)<.085 or p.monde.interdit(x,z,.8) or p.monde.pente(x,z)>.16: continue
			var o := Vector3(x,p.monde.sol(x,z)+.08,z)
			if p.lieux.dedans(o)!="" or not p.troncs(o,1.3).is_empty() or p.monde.eau(x,z)>o.y or not p.lieux.libre(x,z,2.): continue
			terrain = o
			return true
	return false

func _arbre() -> int:
	for i in p.monde.silhouettes:
		var b: Vector3 = p.survie.base(i)
		if absf(b.x)>115. or absf(b.z)>115. or p.monde.pente(b.x,b.z)>.22: continue
		j.position = b+Vector3.BACK*1.35
		j.position.y = p.monde.sol(j.position.x,j.position.z)+.1
		j.rotation.y = 0.
		if p.survie.jeune(j)==i: return i
	return -1

func _tester_ouvrage() -> void:
	var i := _arbre()
	e.verification(i>=0,"sapin exploitable dans la vallée")
	if i<0: return
	p.demander("couper",[i])
	e.verification(p.monde.coupes.has(i),"coupe enregistrée dès la chute")
	# Sauver au milieu de l'animation révèle les pertes et doublons de bois.
	var copie: Dictionary = bytes_to_var(var_to_bytes(q.sauver()))
	q.restaurer(copie)
	e.verification(p.monde.coupes.has(i) and p.survie.piles.size()==1,"reprise en cours de chute, une seule pile")
	if p.survie.piles.is_empty(): return
	var no: int = p.survie.piles.keys()[0]
	j.position = p.survie.piles[no].objet.position+Vector3.RIGHT*.5
	p.demander("bois",[no])
	for k in 3: _faire(["fendre"])
	e.verification(j.rondins==0 and q.etat(j).bois==16,"trois rondins fendus, douze morceaux")

func _foyer() -> void:
	var f: Dictionary = p.lieux.foyers[0]
	j.position = f.pos+Vector3(.34,-.53,.84)
	if f.feu<90.: p.demander("feu",[0])

func _dormir() -> void:
	var pos: Vector3 = q.points[lit].pos
	j.position = pos+Vector3(-.72,-.45,.17)
	j.rotation.y = atan2(j.position.x-pos.x,j.position.z-pos.z)
	j.pitch = -.64
	var a: Dictionary = p.actions(j)
	e.verification(a.get("k","")=="quotidien" and a.a[1]==lit,"lit du chalet sélectionnable avec E")
	if a.get("k","")=="quotidien": p.demander(a.k,a.a)

func _viser(id: String) -> bool:
	var pos: Vector3 = q.points[id].pos
	var piece: Node3D = p.lieux.L.meules.noeud
	var sol := piece.to_local(pos)
	sol.y = .07
	for r in [.88,1.26,1.55]:
		for i in 12:
			j.position = piece.to_global(sol+Vector3.BACK.rotated(Vector3.UP,i*TAU/12.)*r)
			if p.lieux.dedans(j.position)!="meules": continue
			var dir := (j.position+Vector3.UP*j.hauteur).direction_to(pos)
			j.pitch = asin(dir.y)
			j.rotation.y = atan2(-dir.x,-dir.z)
			var a := p.actions(j)
			if a.get("k","")=="quotidien" and a.a[0]=="point" and a.a[1]==id: return true
	return false

func _meubles() -> void:
	var s: Dictionary = q.etat(j)
	var visites := {}
	for id in q.salles.meules:
		var u: String = q.points[id].usage
		if u not in ["lampe","pomme","table","siege","lit"] or (visites.has(u) and u not in ["lampe","lit"]): continue
		var vise := _viser(id)
		e.verification(vise,"visée à hauteur d’yeux · "+id)
		if not vise: continue
		visites[u] = true
		if u=="lit": continue
		var a := p.actions(j)
		p.demander(a.k,a.a)
		match u:
			"lampe":
				e.verification(not q.decor.lampes[id].visible,"extinction de la lumière · "+id)
				p.demander(a.k,a.a)
				e.verification(q.decor.lampes[id].visible,"rallumage · "+id)
			"pomme":
				var fruit: Node3D = q.points[id].objet
				p.demander(a.k,a.a)
				e.verification(s.pommes==1 and not fruit.visible,"aucun double ramassage du fruit")
				var faim := j.faim
				_faire(["manger"])
				e.verification(s.pommes==0 and j.faim>faim,"pomme mangée")
			"table":
				e.verification(q.decor.ajouts.has(id),"conserve posée sur le plateau")
				p.demander(a.k,a.a)
				e.verification(not q.decor.ajouts.has(id),"conserve reprise")
			"siege":
				e.verification(q.hauteur(j,1.64)<1.2,"assise")
				p.demander(a.k,a.a)
				e.verification(q.hauteur(j,1.64)>1.5,"retour debout")
	e.verification(visites.size()==5,"les cinq usages du chalet sont distincts")

func _atelier() -> void:
	var s: Dictionary = q.etat(j)
	j.position = terrain
	var avant: float = q.allure(j,.3)
	j.vie -= 24.
	_temps(.23)
	e.verification(s.blessure>20. and q.allure(j,.3)<avant,"blessure observée, démarche ralentie")
	_faire(["fabriquer",1])
	e.verification(s.blessure==0.,"attelle et reprise de la marche")
	_faire(["fabriquer",5])
	_faire(["fabriquer",2])
	e.verification(s.raquettes and q.allure(j,.3)>avant,"raquettes utiles dans la neige")
	_faire(["fabriquer",5])
	_faire(["fabriquer",3])
	_temps(.3)
	e.verification(s.torche>0. and q.decor.torches_vues.has(j.id),"torche allumée et tenue")
	_faire(["fabriquer",5])
	for k in 8:
		j.rotation.y = k*PI/4.
		_faire(["fabriquer",4])
		if q.collets.size(): break
	e.verification(q.collets.size()==1,"collet posé sur la neige")
	if not q.collets.is_empty():
		var animal: Bete = p.betes.filter(func(b): return b.espece=="lievre" and not b.mort)[0]
		animal.position = q.collets[0].pos+Vector3.RIGHT*.12
		_temps(19.)
		var viande := j.viande
		_faire(["relever",0])
		e.verification(animal.mort and animal.vide and j.viande==viande+1 and q.collets.is_empty(),"prise réelle, un seul prélèvement")
	_faire(["fabriquer",0])
	var b: Dictionary = p.veille.sites.poste
	j.position = b.points.porte-Vector3.UP+b.g.global_basis.z*.8
	j.rotation.y = b.g.rotation.y
	b.ouvert = false
	_faire(["camp",false])
	p.demander("veille",["poste","porte"])
	e.verification(not b.ouvert and q.portes.get("poste")=="barree","porte clouée, ouverture impossible")
	_faire(["camp",false])
	_faire(["camp",true])
	e.verification(b.ouvert and q.portes.get("poste")=="cassee","serrure forcée")
	_faire(["camp",false])
	e.verification(not q.portes.has("poste") and s.planches==0,"réparation consomme la planche")
	_faire(["camp",true])
	s.pile = .03
	j.lampe_on = true
	_temps(.4)
	e.verification(not j.lampe_on and s.pile==0.,"pile vide, lampe coupée")
	_faire(["pile"])
	e.verification(j.lampe_on and s.pile==100. and s.piles==0,"remplacement de la pile")
	j.lampe_on = false

func _sechage() -> void:
	var id := ""
	for nom in q.points:
		if q.points[nom].usage=="sechoir":
			id = nom
			break
	e.verification(id!="","séchoir du refuge présent")
	if id=="": return
	var s: Dictionary = q.etat(j)
	var r: int = s.provisions
	p.eaux.filets[j.id] = 1
	p.donner(j,{viande=1})
	var pt: Dictionary = q.points[id]
	for aliment in ["poisson","viande"]:
		j.position = pt.pos-Vector3.UP*.15
		_faire(["point",id,0])
		e.verification(q.sechoirs.has(id) and q.sechoirs[id].poisson==(aliment=="poisson"),"mise à sécher · "+aliment)
		_faire(["point",id,0])
		e.verification(s.provisions==r,"attendre le séchage · "+aliment)
		for i in 24: _temps(5.)
		_faire(["point",id,0])
		r += 1
		e.verification(s.provisions==r and not q.sechoirs.has(id),"portion récupérée · "+aliment)

func tester(essai: Node) -> void:
	e = essai
	p = e.P
	j = p.moi
	q = p.quotidien
	e.heure(7.25)
	p.set_process(false)
	j.set_physics_process(false)
	p.wendigo.visible = false
	e.verification(_neige(),"terrain enneigé et dégagé")
	for id in q.salles.get("meules",[]):
		if q.points[id].usage=="lit":
			lit = id
			break
	e.verification(lit!="","lit du chalet présent")
	if lit=="": return
	_tester_ouvrage()
	_atelier()
	_sechage()
	_meubles()
	var s: Dictionary = q.etat(j)
	_foyer()
	p.donner(j,{viande=5})
	p.demander("cuire")
	e.verification(j.viande==0 and j.cuite>=5,"réserves cuites pour le séjour")
	_faire(["camp",true])
	e.verification(p.lieux.foyers[0].feu==0.,"braises couvertes")
	j.position = terrain
	p.demander("feu",[0])
	e.verification(p.lieux.foyers[0].feu==0.,"pas de rallumage à distance")
	_foyer()
	e.verification(p.lieux.foyers[0].feu>0.,"foyer rallumé au bois")
	p.veille.fait.generateur = true
	for jour in 3:
		while p.ciel.heure<20.5:
			j.position = terrain
			_temps(5.)
			if j.faim<48.:
				if j.cuite>0: j.manger()
				else: _faire(["manger"])
			if s.soif>51.:
				if s.eau==0:
					_faire(["boire"])
					_foyer()
					_faire(["fondre",0])
					e.verification(s.eau==3 and not s.neige,"fonte de neige, trois gorgées")
				_faire(["boire"])
			if j.chaleur<40. or s.humide>35.:
				_foyer()
				_faire(["secher",0])
				_temps(9.)
		var f: float = s.fatigue
		var h := p.ciel.heure
		_dormir()
		e.verification(j.vivant() and p.jour==jour+1 and is_equal_approx(p.ciel.heure,7.25),"réveil vivant, matin %d"%[jour+2])
		e.verification(s.fatigue<f and s.soif>0. and j.faim<100.,"récupération avec besoins persistants")
		print("SÉJOUR ",jour+1,"  coucher ",snappedf(h,.01),"  vie ",roundi(j.vie),"  faim ",roundi(j.faim),"  soif ",roundi(s.soif),"  bois ",s.bois)
	e.verification(tempete>.85 and humidite>12. and fatigue>20. and soif>=51.,"rafales, vêtements mouillés, fatigue et soif observés")
	e.verification(not p.veille.fait.has("generateur"),"panne de groupe après deux jours")
	var copie: Dictionary = bytes_to_var(var_to_bytes(q.sauver()))
	var bois: int = s.bois
	var feu: float = p.lieux.foyers[0].feu
	q.vider()
	p.survie.vider()
	q.restaurer(copie)
	e.verification(q.etat(j).bois==bois and q.portes.get("poste")=="cassee" and p.monde.coupes.size()==1 and is_equal_approx(p.lieux.foyers[0].feu,feu),"état restauré, serrure, arbre, feu et inventaire")
	e.verification(p.sauvegarde.ecrire(),"écriture du fichier de contrôle")
	var disque: Dictionary = p.sauvegarde._lire(p.sauvegarde.chemin(false))
	e.verification(disque.get("jour",-1)==3 and disque.quotidien.portes.get("poste")=="cassee","trois jours et dégâts relus sur disque")
	print("SURVIE_LONGUE OK  3 journées accélérées, 3 nuits, rafales ",snappedf(tempete,.01),"  humidité max ",roundi(humidite))
	j.set_physics_process(true)
	p.set_process(true)
