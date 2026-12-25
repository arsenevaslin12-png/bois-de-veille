extends Node3D
## L'hôte arbitre les gestes et l'usure. Les décors fournissent uniquement
## des points fixes, jamais une position ou un objet choisi par le client.
const ATELIER := ["planche","attelle","raquettes","torche","collet","ficelle"]
const COUTS := [[2,0],[1,1],[2,2],[1,1],[1,1],[1,0]]
const RAMASSER := ["bois","corde","ration","pile","pomme"]
const GESTES := {
	bois="Ramasser le petit bois", corde="Prendre la corde", pile="Prendre les piles",
	ration="Prendre la conserve", pomme="Prendre la pomme", coffre="Fouiller", linge="Étendre ses habits",
	sechoir="Suspendre une portion", siege="S’asseoir", etabli="Bricoler", lit="Faire une sieste"
}
var p: Partie
var points := {}
var salles := {}
var sacs := {}
var usages := {}
var portes := {}
var sechoirs := {}
var collets := {}
var entente := {}
var decor := preload("res://scripts/quotidien_objets.gd").new()
var choix := -1
var delai := 0.
var envoi := 0.
var compteur := 0.
var relance := -1
var precedent := ""
var avertir := 0.
var accumulation := 0.

func installer(partie: Partie) -> void:
	p = partie
	name = "Quotidien"
	add_child(decor)
	decor.p = p
	for nom in p.veille.sites:
		var b: Dictionary = p.veille.sites[nom]
		if b.points.has("lit"): point(nom+"/lit","lit",b.points.lit)

func point(id: String, usage: String, pos: Vector3, objet: Node3D = null) -> void:
	if usage=="ration" and objet and "apple" in objet.scene_file_path: usage = "pomme"
	var lieu := p.lieux.dedans(pos-Vector3.UP*.15)
	if lieu=="":
		lieu = p.lieux.dedans(pos)
	if not salles.has(lieu): salles[lieu] = []
	if points.has(id): salles[points[id].lieu].erase(id)
	points[id] = {usage=usage,pos=pos,objet=objet,lieu=lieu}
	salles[lieu].append(id)
	if usage=="lampe": decor.preparer_lampe(id,pos,objet)

func etat(j: Joueur) -> Dictionary:
	if not sacs.has(j.id):
		sacs[j.id] = {eau=2,neige=false,soif=0.,fatigue=0.,humide=0.,blessure=0.,sante=j.vie,
			pile=100.,piles=1,bois=4,corde=2,planches=0,provisions=1,pommes=0,torche=0.,
			raquettes=false,assis="",assise=Vector3.ZERO,attelle=false,seche=0.}
	return sacs[j.id]

func demarrer() -> void:
	for j in p.joueurs.values(): etat(j)
	# Les variantes anciennes du décor gardent leur lit d'origine.
	var lit := false
	for id in salles.get("meules",[]):
		if points[id].usage=="lit": lit = true
	if not lit: point("meules/lit","lit",p.lieux.vers("meules",Vector3(3.3,.52,-6.6)))

func vider() -> void:
	p.fenetres.restaurer({})
	decor.vider(points)
	sacs.clear()
	usages.clear()
	portes.clear()
	collets.clear()
	sechoirs.clear()
	entente.clear()
	relance = -1
	choix = -1
	compteur = 0.
	envoi = 0.
	delai = 0.
	precedent = ""
	avertir = 0.
	accumulation = 0.
	p.ciel.couvert = .42

func _besoin(j: Joueur, s: Dictionary) -> String:
	if j.chaleur<24.: return "Je gèle. Vite, un feu."
	if s.soif>72.: return "La gorge sèche.  Y  Boire" if s.eau else "Gourde vide.  Y  Ramasser de la neige" if not s.neige else "Faire fondre la neige au feu."
	if j.faim<25.: return "J’ai faim.  H  Manger" if j.cuite or s.provisions or s.pommes else "J’ai faim. Trouver de quoi manger."
	if s.blessure>24.: return "Je boite. Il me faut une attelle."
	if s.humide>62.: return "Trempé. Sécher les habits près du feu."
	if s.fatigue>76.: return "Je tiens à peine debout. Dormir."
	if s.pile<12. and j.lampe_on: return "La lampe faiblit."
	return ""

func symptome(j: Joueur) -> String:
	var s := etat(j)
	if Input.is_key_pressed(KEY_I):
		var effets := PackedStringArray()
		if j.faim<52.: effets.append("faim")
		if j.chaleur<52.: effets.append("froid")
		if s.soif>45.: effets.append("soif")
		if s.fatigue>45.: effets.append("épuisé")
		if s.humide>18.: effets.append("mouillé")
		if s.blessure>0.: effets.append("blessé")
		if s.raquettes: effets.append("raquettes")
		if effets.is_empty(): effets.append("en forme")
		return "%s   ·   eau %d   repas %d   bois %d   corde %d   planches %d   lampe %d %%" % [
			", ".join(effets),s.eau,s.provisions+j.cuite+s.pommes,s.bois,s.corde,s.planches,ceili(s.pile)]
	return _besoin(j,s)

func allure(j: Joueur, neige: float) -> float:
	var s := etat(j)
	var k := 1.-.23*smoothstep(55.,100.,s.fatigue)-.26*smoothstep(0.,45.,s.blessure)-.14*smoothstep(72.,100.,s.soif)
	if neige>.01:
		if s.raquettes: k *= 1.+minf(.45,neige*.94)
		else: k *= 1.-minf(.21,neige*accumulation*.72)
	return k

func hauteur(j: Joueur, h: float) -> float:
	var s := etat(j)
	if h<.8: return h
	if s.assis!="": return 1.12
	return h-.067*smoothstep(72.,100.,s.fatigue)-.038*minf(1.,s.blessure/30.)*absf(sin(j.corps.ph*TAU))

func _froid(j: Joueur, s: Dictionary, dt: float, dehors: bool, chaud: bool) -> void:
	var effort := 1.6 if j.court else 1.
	s.soif = minf(100.,s.soif+dt*.086*effort)
	s.fatigue = clampf(s.fatigue+dt*(-.34 if s.assis!="" else .061*effort),0.,100.)
	if s.assis!="" and j.position.distance_to(s.assise)>.26: s.assis = ""
	if s.sante-j.vie>=7.:
		if s.attelle: s.attelle = false
		else: s.blessure = minf(65.,s.blessure+(s.sante-j.vie)*1.5)
	s.sante = j.vie
	var eau := p.monde.eau(j.position.x,j.position.z)>j.position.y+.02
	var mouille := 5. if eau else p.vivants.tempete*.32-.035 if dehors else -.09
	s.humide = clampf(s.humide+dt*(-2.1 if chaud else mouille),0.,100.)
	if s.seche>0. and not eau:
		s.seche = maxf(0.,s.seche-dt)
		if s.seche<=0.: s.humide = 0.
	if j.lampe_on: s.pile = maxf(0.,s.pile-dt/6.)
	s.torche = maxf(0.,s.torche-dt)
	if s.pile<=0.: j.lampe_on = false

func _corps(j: Joueur, s: Dictionary, dt: float) -> void:
	if not j.vivant(): return
	if not p.pres_du_feu(j.position): j.chaleur=maxf(0.,j.chaleur-dt*p.fenetres.perte(j.position))
	if s.pile<=0.: j.lampe_on = false
	if s.humide>1. and not p.pres_du_feu(j.position):
		j.chaleur = maxf(0.,j.chaleur-dt*s.humide*.0024)
	if s.torche>0. and j.armes.cour=="lampe" and j.armes.visible: j.chaleur = minf(100.,j.chaleur+dt*.17)
	if s.soif>=99.:
		j.vie = maxf(0.,j.vie-dt*1.08)
		if j.vie<=0.: p.demander("tombe")
	if s.fatigue>88. or s.soif>90.: j.epuise = true
	if s.assis!="": j.souffle = 1.
	avertir -= dt
	var besoin := _besoin(j,s)
	if besoin=="" or besoin==precedent or avertir>0.: return
	avertir = 28.
	if besoin.begins_with("J’ai faim"): _son("ventre",j.position,-14.)
	elif besoin.begins_with("La gorge"): _son("gorge_seche",j.position,-16.)
	else: Sons.jouer("coeur",null,-21.,.95)
	precedent = besoin

func _monde(dt: float) -> void:
	compteur += dt
	if p.veille.fait.has("generateur"):
		if relance<0: relance = p.jour
		if p.jour-relance>=2:
			_coupure()
			if p.en_ligne(): _coupure.rpc()
	for id in sechoirs:
		sechoirs[id].reste = maxf(0.,sechoirs[id].reste-dt)
	for id in collets:
		var col: Dictionary = collets[id]
		if col.plein or compteur<col.pret: continue
		# Un collet ne prend que du petit gibier réellement passé à portée.
		for b in p.betes:
			if b.espece!="lievre" or b.mort or b.position.distance_squared_to(col.pos)>12.25: continue
			col.plein = true
			b.toucher(12.,Vector3.DOWN,b.position+Vector3.UP*.18)
			if b.mort and not b.vide: p.rpc_tous("_vide",[p.betes.find(b)])
			_diffuser_monde()
			break

@rpc("authority","reliable")
func _coupure() -> void:
	relance = -1
	p.veille.fait.erase("generateur")
	p.veille._energie()
	if not p.veille._alimente(): p.interface.dire("Le groupe s’est arrêté. Retour au poste.")

func actualiser(dt: float) -> void:
	if not p.en_jeu or not p.moi: return
	delai += dt
	if delai<.20: return
	dt = delai
	delai = 0.
	var bourrasque := p.vivants.tempete
	accumulation = move_toward(accumulation,bourrasque,dt*(.028 if bourrasque>accumulation else .005))
	p.ciel.couvert = lerpf(.34,.95,bourrasque)
	# Les rafales comblent les creux des pas. L'épaisseur de neige du relief
	# reste celle de Monde, partagée avec les collisions et les pieds des bêtes.
	p.neige.refill_rate_geo = .00026+bourrasque*.0058
	p.neige.refill_rate_mask = .0007+bourrasque*.019
	p.neige.wind = p.vivants.vent*(.14+bourrasque*.95)
	for nom in portes:
		var b: Dictionary = p.veille.sites[nom]
		b.ouvert = portes[nom]=="cassee"
	if p.hote():
		_monde(dt)
		envoi -= dt
		for j: Joueur in p.joueurs.values():
			if not j.vivant(): continue
			_froid(j,etat(j),dt,p.lieux.dedans(j.position)=="",p.pres_du_feu(j.position))
		if p.en_ligne() and envoi<=0.:
			envoi = 1.
			_actualite.rpc(sacs,compteur)
	else:
		compteur += dt
		for id in sechoirs: sechoirs[id].reste = maxf(0.,sechoirs[id].reste-dt)
	_corps(p.moi,etat(p.moi),dt)
	decor.torches(sacs)

@rpc("authority","unreliable_ordered")
func _actualite(d: Dictionary, temps: float) -> void:
	if temps<compteur-1.6: return
	sacs = d
	compteur = temps

func _son(n: String, pos: Vector3, db: float) -> void:
	if Sons.existe(n): Sons.jouer(n,pos,db,1.,9.)

func _texte(id: String, j: Joueur, s: Dictionary) -> String:
	var u: String = points[id].usage
	if u in RAMASSER and usages.has(id): return ""
	match u:
		"coffre": return "" if usages.has(id) else "Fouiller le meuble"
		"siege": return "Se lever" if s.assis!="" else "S’asseoir"
		"lampe": return "Rallumer la lampe" if usages.has(id) else "Éteindre la lampe"
		"lit": return "Dormir jusqu’au matin" if p.ciel.nuit()>.5 else "Dormir jusqu’au soir"
		"linge": return "Étendre les habits mouillés" if s.humide>5. and s.seche<=0. else ""
		"sechoir":
			if sechoirs.has(id):
				return "Prendre la portion séchée" if sechoirs[id].reste<=0. else "Vérifier le séchage"
			if p.eaux.filets.get(j.id,0)>0: return "Faire sécher la truite"
			return "Faire sécher la viande" if j.viande>0 else ""
		"table":
			if usages.has(id): return "Reprendre la conserve"
			return "Poser une conserve" if s.provisions>0 else ""
		"etabli": return "Fabriquer  ·  "+ATELIER[maxi(0,choix)]+"   U  changer"
	return GESTES.get(u,"")

func actions(j: Joueur, aj: Callable) -> void:
	var s := etat(j)
	var ici := p.lieux.dedans(j.position)
	var regard := Basis(Vector3.UP,j.rotation.y)*Basis(Vector3.RIGHT,j.pitch)*Vector3.FORWARD
	var yeux := j.position+Vector3.UP*j.hauteur
	var meilleur := ""
	var note := -1.
	for id in salles.get(ici,[]):
		var pt: Dictionary = points[id]
		var d: Vector3 = pt.pos-j.position
		if absf(d.y)>2.35 or Vector2(d.x,d.z).length_squared()>2.72: continue
		var alignement := regard.dot(yeux.direction_to(pt.pos))
		if alignement<(.46 if pt.usage in ["lit","siege"] else .78): continue
		if _texte(id,j,s)=="": continue
		# Sur une table chargée, la visée doit départager la pomme et le plateau.
		var score := alignement-.006*d.length()
		if score>note:
			meilleur = id
			note = score
	if meilleur!="":
		var pt: Dictionary = points[meilleur]
		var duree: float = {"lit":2.3,"linge":1.4,"coffre":1.3,"etabli":1.8,"sechoir":1.7}.get(pt.usage,.48)
		aj.call(pt.pos,1.66,_texte(meilleur,j,s),"quotidien",["point",meilleur,maxi(0,choix)],duree)
	for id in collets:
		var col: Dictionary = collets[id]
		aj.call(col.pos,1.8,"Relever le collet" if col.plein else "Récupérer le lacet","quotidien",["relever",id],1.3)
	for i in p.lieux.foyers.size():
		var f: Dictionary = p.lieux.foyers[i]
		if f.feu<=0. or j.position.distance_squared_to(f.pos)>7.8: continue
		if s.neige and s.eau<3:
			aj.call(f.pos,2.7,"Faire fondre la neige","quotidien",["fondre",i],2.65)
		elif s.humide>20. and s.seche<=0.:
			aj.call(f.pos,2.7,"Sécher les vêtements","quotidien",["secher",i],2.3)
	for g in p.lieux.abris:
		if g.to_local(j.position).length()<1.25:
			aj.call(g.position,1.55,"Dormir à l’abri","quotidien",["abri",p.lieux.abris.find(g)],2.3)

func _recette(i: int) -> String:
	var prix: Array = COUTS[i]
	return "%s   ·   bois %d   corde %d    U  changer   K  faire" % [ATELIER[i].capitalize(),prix[0],prix[1]]

func touche(j: Joueur, e: InputEvent) -> bool:
	if not e is InputEventKey or not e.pressed or e.echo or p.eaux.prises.has(j.id): return false
	var s := etat(j)
	if e.physical_keycode==KEY_K and j.rondins>0:
		p.demander("quotidien",["fendre"])
		return true
	if j.rondins>0: return false
	match e.physical_keycode:
		KEY_U:
			choix = (choix+1)%ATELIER.size()
			p.interface.dire(_recette(choix))
		KEY_K: p.demander("quotidien",["fabriquer",maxi(0,choix)])
		KEY_Y: p.demander("quotidien",["boire"])
		KEY_L: p.demander("quotidien",["camp",e.shift_pressed])
		KEY_H:
			if j.cuite>0: return false
			p.demander("quotidien",["manger"])
		KEY_F:
			if s.pile>0.: return false
			p.demander("quotidien",["pile"])
		_: return false
	return true

func _dire(j: Joueur, texte: String) -> void:
	if texte!="": p.veille._message(j,texte)

func demander(k: String, a: Array, j: Joueur) -> bool:
	if not p.hote() or not j.vivant(): return false
	var s := etat(j)
	if k=="veille" and a.size()==2:
		if a[1]=="porte" and portes.has(a[0]):
			_dire(j,"Porte cassée.  L  Réparer" if portes[a[0]]=="cassee" else "Porte barricadée.  L  Déclouer")
			return true
		if a[1]=="poele" and a[0]=="tour":
			if j.position.distance_to(p.veille.foyer.pos)>2.85 or p.lieux.dedans(j.position)!="tour" or p.veille.foyer.feu>90.: return true
			if s.bois<=0:
				_dire(j,"Plus de petit bois. K pour fendre un rondin.")
				return true
			s.bois -= 1
			_envoyer()
		if a[1]=="lit":
			var id := str(a[0])+"/lit"
			if points.has(id) and j.position.distance_to(points[id].pos)<2.65: _dormir(j)
			return true
		return false
	if k=="feu":
		if a.size()==1 and a[0] is int and a[0]>=0 and a[0]<p.lieux.foyers.size():
			var f: Dictionary = p.lieux.foyers[a[0]]
			if j.position.distance_to(f.pos)<3.25 and f.feu<90.: _alimenter(j,s,f)
		return true
	if k=="cuire":
		if not p.pres_du_feu(j.position,3.25) or j.viande<=0: return true
		return false
	if k=="dormir":
		for id in points:
			if points[id].usage=="lit" and j.position.distance_to(points[id].pos)<2.65:
				_dormir(j)
				break
		return true
	if k!="quotidien": return false
	if a.is_empty() or not a[0] is String or p.eaux.prises.has(j.id): return true
	if j.rondins>0 and a[0]!="fendre": return true
	var x = a[1] if a.size()>1 else null
	match a[0]:
		"point":
			if not x is String or not points.has(x) or a.size()!=3 or not a[2] is int: return true
			var pt: Dictionary = points[x]
			if j.position.distance_to(pt.pos)>2.95 or p.lieux.dedans(j.position)!=pt.lieu: return true
			if _texte(x,j,s)=="": return true
			_utiliser(x,j,s,a[2])
		"abri":
			if x is int and x>=0 and x<p.lieux.abris.size() and j.position.distance_to(p.lieux.abris[x].position)<1.55: _dormir(j)
		"fondre","secher":
			if not x is int or x<0 or x>=p.lieux.foyers.size(): return true
			var f: Dictionary = p.lieux.foyers[x]
			if f.feu<=0. or j.position.distance_to(f.pos)>3.15: return true
			if a[0]=="fondre" and s.neige and s.eau<3:
				s.neige = false
				s.eau = 3
				f.feu = maxf(0.,f.feu-12.)
				_dire(j,"Gourde pleine.  Y  Boire")
			elif a[0]=="secher" and s.humide>0.:
				s.humide = 0.
				f.feu = maxf(0.,f.feu-15.)
				_dire(j,"Vêtements secs.")
		"boire":
			if s.eau>0:
				if s.soif<5.:
					_dire(j,"Pas soif.")
					return true
				s.eau -= 1
				s.soif = maxf(0.,s.soif-52.)
				_geste(j,"boire")
				_dire(j,"Gourde vide. Y dans la neige." if s.eau==0 else "Il reste %d gorgée(s)."%s.eau)
			elif s.neige: _dire(j,"Neige dans la gamelle. La faire fondre au feu.")
			elif p.lieux.dedans(j.position)=="" and p.monde.neige(j.position.x,j.position.z)>.02 and absf(j.position.y-p.monde.sol(j.position.x,j.position.z))<.7:
				s.neige = true
				_dire(j,"Neige ramassée. La faire fondre au feu.")
			else: _dire(j,"Ramasser de la neige dehors avec Y.")
		"manger":
			if s.pommes>0:
				s.pommes -= 1
				s.soif = maxf(0.,s.soif-9.)
				_geste(j,"pomme")
			elif s.provisions<=0: _dire(j,"Plus de provisions.")
			else:
				s.provisions -= 1
				_geste(j,"manger")
		"pile":
			if s.pile>0.: return true
			if s.piles<=0: _dire(j,"Piles usées. Fouiller les placards.")
			else:
				s.piles -= 1
				s.pile = 100.
				_geste(j,"pile")
				_dire(j,"Piles remplacées.")
		"fabriquer":
			if x is int: _fabriquer(j,s,x)
		"fendre":
			if j.rondins<=0: return true
			s.bois += 4
			_charge(j.id,j.rondins-1)
			if p.en_ligne(): _charge.rpc(j.id,j.rondins)
			_dire(j,"Quatre morceaux de bois. U pour bricoler.")
		"camp":
			if x is bool: _camp(j,s,x)
		"relever":
			if x is int and collets.has(x) and j.position.distance_to(collets[x].pos)<2.35:
				if collets[x].plein: p.donner(j,{viande=1})
				s.corde += 1
				collets.erase(x)
				_diffuser_monde()
	_envoyer()
	return true

@rpc("authority","reliable")
func _charge(id: int, n: int) -> void:
	if p.joueurs.has(id): p.survie.charger(p.joueurs[id],n)

func _geste(j: Joueur, nom: String) -> void:
	if j.local: _local(nom)
	else: _local.rpc_id(j.id,nom)

@rpc("authority","reliable")
func _local(nom: String) -> void:
	var j := p.moi
	if not j: return
	match nom:
		"pomme": j.faim = minf(100.,j.faim+18.)
		"manger":
			j.cuite += 1
			j.manger()
		"boire":
			j.souffle = 1.
			_son("gourde",j.position,-9.)
		"pile":
			j.lampe_on = true
			Sons.jouer("bois",null,-21.,2.)

func _utiliser(id: String, j: Joueur, s: Dictionary, recette: int) -> void:
	var pt: Dictionary = points[id]
	match pt.usage:
		"lit": _dormir(j)
		"siege":
			s.assis = id if s.assis=="" else ""
			s.assise = j.position
			if s.assis!="": _dire(j,"Un peu de repos. Bouger pour se lever.")
		"lampe","table":
			if usages.has(id):
				usages.erase(id)
				if pt.usage=="table": s.provisions += 1
			else:
				if pt.usage=="table":
					if s.provisions<1: return
					s.provisions -= 1
				usages[id] = true
			_diffuser_monde()
		"coffre","bois","corde","ration","pile","pomme":
			if usages.has(id): return
			usages[id] = true
			match pt.usage:
				"coffre":
					s.bois += 1
					s.corde += 2
					s.piles += 1
					_dire(j,"Bois, ficelle et piles.  U  Bricoler")
				"bois": s.bois += 3
				"corde": s.corde += 2
				"ration":
					s.provisions += 1
					_dire(j,"Une conserve.  H  Manger")
				"pomme":
					s.pommes += 1
					_dire(j,"Une pomme.  H  Manger")
				"pile": s.piles += 1
			p.rpc_tous("_son",["bois",pt.pos,-16.])
			_diffuser_monde()
		"etabli": _fabriquer(j,s,recette)
		"linge":
			s.seche = 12. if p.pres_du_feu(pt.pos,5.) else 66.
			_dire(j,"Le linge sèche près du poêle." if s.seche<60. else "Sans feu, il faudra une minute.")
		"sechoir":
			if sechoirs.has(id):
				var reste: float = sechoirs[id].reste
				if reste>0.:
					_dire(j,"Encore %d s de séchage."%ceili(reste))
					return
				sechoirs.erase(id)
				s.provisions += 1
				_dire(j,"Une portion séchée. H pour manger.")
			else:
				var poisson: bool = p.eaux.filets.get(j.id,0)>0
				if poisson:
					_filet(j.id)
					if p.en_ligne(): _filet.rpc(j.id)
				elif j.viande>0: p.donner(j,{appat=1})
				else: return
				sechoirs[id] = {poisson=poisson,reste=45. if p.pres_du_feu(pt.pos,5.) else 115.}
			_diffuser_monde()

@rpc("authority","reliable")
func _filet(id: int) -> void:
	p.eaux.filets[id] = maxi(0,p.eaux.filets.get(id,0)-1)

func _fabriquer(j: Joueur, s: Dictionary, i: int) -> void:
	if i<0 or i>=ATELIER.size(): return
	var type: String = ATELIER[i]
	var cout: Array = COUTS[i]
	if s.bois<cout[0] or s.corde<cout[1]:
		_dire(j,"Il manque du bois. K avec un rondin." if s.bois<cout[0] else "Il manque de la corde. U pour faire de la ficelle.")
		return
	match type:
		"planche": s.planches += 1
		"attelle":
			if s.attelle and s.blessure<=0.: return
			s.attelle = s.blessure<=0.
			s.blessure = 0.
		"raquettes":
			if s.raquettes: return
			s.raquettes = true
		"torche":
			if s.torche>0.: return
			s.torche = 125.
		"collet":
			var o := j.position-j.basis.z*.95
			o.y = p.monde.sol(o.x,o.z)+p.monde.neige(o.x,o.z)*.78
			if p.lieux.dedans(j.position)!="" or absf(o.y-j.position.y)>1. or p.monde.eau(o.x,o.z)>o.y or not p.monde.passage(j.position,o,.05):
				_dire(j,"Poser le collet dehors, sur un replat.")
				return
			for col in collets.values():
				if o.distance_to(col.pos)<2.5:
					_dire(j,"Trop près de l’autre collet.")
					return
			if collets.size()>=12:
				_dire(j,"Relever un des douze collets.")
				return
			var numero := 0
			while collets.has(numero): numero += 1
			collets[numero] = {pos=o,cap=j.rotation.y,plein=false,pret=compteur+18.}
			_diffuser_monde()
		"ficelle": s.corde += 1
	s.bois -= cout[0]
	s.corde -= cout[1]
	p.bruit(j.position,8.)
	p.rpc_tous("_son",["planche",j.position,-10.])
	_dire(j,["Planche prête. L face à une porte ou fenêtre.","Attelle posée.","Raquettes chaussées.","Torche allumée. Choisir la lampe avec 1.","Collet posé.","Une longueur de ficelle."][i])

func _alimenter(j: Joueur, s: Dictionary, f: Dictionary) -> void:
	if s.bois<=0:
		_dire(j,"Plus de petit bois. K pour fendre un rondin.")
		return
	if f.feu>520.:
		_dire(j,"Le foyer est plein.")
		return
	s.bois -= 1
	f.feu += 340.
	p.rpc_tous("_son",["buche",f.pos,-5.])
	_envoyer()

func _camp(j: Joueur, s: Dictionary, forcer: bool) -> void:
	if not forcer and p.fenetres.clouer(j,s): return
	var proche := ""
	var dist := 2.45
	for nom in p.veille.sites:
		var b: Dictionary = p.veille.sites[nom]
		if not b.has("porte"): continue
		var v: Vector3 = b.points.porte-j.position-Vector3.UP
		if v.length()<dist and (v.length()<.75 or -j.basis.z.dot(v.normalized())>.55):
			dist = v.length()
			proche = nom
	if proche!="":
		var b: Dictionary = p.veille.sites[proche]
		var etat_porte: String = portes.get(proche,"")
		if etat_porte=="barree":
			portes.erase(proche)
			s.planches += 1
			_dire(j,"Planche récupérée.")
		elif forcer and etat_porte!="cassee":
			portes[proche] = "cassee"
			p.bruit(j.position,49.)
			_dire(j,"Serrure cassée. L et une planche pour réparer.")
		elif s.planches<1:
			_dire(j,"Il faut une planche. U pour bricoler.")
			return
		elif etat_porte=="cassee":
			portes.erase(proche)
			s.planches -= 1
			_dire(j,"Serrure réparée.")
		elif b.ouvert:
			_dire(j,"Fermer la porte avant de clouer.")
			return
		else:
			portes[proche] = "barree"
			s.planches -= 1
			_dire(j,"Porte barricadée. L pour déclouer.")
		p.rpc_tous("_son",["choc_bois",b.points.porte,-2.])
		_diffuser_monde()
		return
	for f in p.lieux.foyers:
		if f.pos.distance_to(j.position)>3.15: continue
		if forcer:
			f.feu = 0.
			_dire(j,"Braises couvertes.")
		else: _alimenter(j,s,f)
		return
	_dire(j,"L près du feu ou face à une porte.")

func _dormir(j: Joueur) -> void:
	var nuit := p.ciel.nuit()>.5
	if p.histoire.mene():
		_dire(j,"Pas maintenant.")
		return
	if p.wendigo and p.wendigo.visible and p.wendigo.position.distance_to(j.position)<40.:
		_dire(j,"Des pas dehors.")
		return
	if p.en_ligne():
		entente[j.id] = {a=compteur,pos=j.position}
		for autre in p.debout():
			if not entente.has(autre.id) or compteur-entente[autre.id].a>45. or autre.position.distance_to(entente[autre.id].pos)>1.2:
				_dire(j,"Attendre que chacun rejoigne son lit.")
				return
	entente.clear()
	var heures := fposmod(7.25-p.ciel.heure,24.) if nuit else maxf(0.,18.2-p.ciel.heure)
	if heures<=.01: return
	var duree := heures*55./(1.35 if nuit else 1.)
	for s in sacs.values():
		s.assis = ""
		s.fatigue = maxf(0.,s.fatigue-heures*13.)
		s.soif = minf(100.,s.soif+heures*2.35)
		s.blessure = maxf(0.,s.blessure-heures*2.)
		s.humide = maxf(0.,s.humide-heures*8.)
		s.torche = maxf(0.,s.torche-duree)
		s.seche = maxf(0.,s.seche-duree)
	_monde(duree)
	var heure := 7.25 if nuit else p.ciel.heure+heures
	var jour := p.jour+int(nuit)
	_reveil(heure,jour,heures,duree)
	if p.en_ligne(): _reveil.rpc(heure,jour,heures,duree)
	_diffuser_monde()
	_envoyer()

@rpc("authority","reliable")
func _reveil(h: float, jour: int, heures: float, duree: float) -> void:
	p.interface.noir()
	p.ciel.heure = h
	p.jour = jour
	p.etait_nuit = p.ciel.nuit()>.5
	p.interface.dire("Il est %d h %02d." % [int(h), int(fmod(h, 1.) * 60.)], 4.)
	p.vivants.horloge += duree
	for f in p.lieux.foyers: f.feu = maxf(0.,f.feu-duree)
	for autre: Joueur in p.debout():
		autre.lampe_on = false
		autre.souffle = 1.
		autre.vie = minf(100.,autre.vie+heures*2.3)
		autre.faim = maxf(0.,autre.faim-heures*2.)
		autre.chaleur = minf(100.,autre.chaleur+heures*3.)

func _envoyer() -> void:
	if p.en_ligne(): _sacs.rpc(sacs,compteur)

@rpc("authority","reliable")
func _sacs(d: Dictionary, t: float) -> void:
	sacs = d
	compteur = t

func _diffuser_monde() -> void:
	decor.appliquer(points,usages,portes,collets,sechoirs)
	if p.en_ligne(): _recevoir.rpc(usages,portes,collets,sechoirs)

@rpc("authority","reliable")
func _recevoir(u: Dictionary, d: Dictionary, c: Dictionary, s: Dictionary) -> void:
	usages = u
	portes = d
	collets = c
	sechoirs = s
	decor.appliquer(points,usages,portes,collets,sechoirs)

func sauver() -> Dictionary:
	var liste := []
	for j: Joueur in p.joueurs.values():
		liste.append({etat=etat(j).duplicate(true),rondins=j.rondins,filets=p.eaux.filets.get(j.id,0),entieres=p.eaux.entieres.get(j.id,0)})
	return {sacs=liste,usages=usages.duplicate(true),portes=portes.duplicate(true),collets=collets.duplicate(true),
		sechoirs=sechoirs.duplicate(true),survie=p.survie.sauver(),compteur=compteur,relance=relance,
		horloge=p.vivants.horloge,accumulation=accumulation,fenetres=p.fenetres.etats.duplicate()}

func restaurer(d: Dictionary) -> void:
	if d.is_empty(): return
	if p.hote() and p.en_ligne(): _reprise.rpc(d)
	_reprise(d)

@rpc("authority","reliable")
func _reprise(d: Dictionary) -> void:
	vider()
	p.survie.restaurer(d.survie)
	p.fenetres.restaurer(d.get("fenetres",{}))
	compteur = d.compteur
	relance = d.relance
	accumulation = d.accumulation
	p.vivants.horloge = d.horloge
	var liste := p.joueurs.values()
	for i in mini(liste.size(),d.sacs.size()):
		var j: Joueur = liste[i]
		var a: Dictionary = d.sacs[i]
		sacs[j.id] = a.etat.duplicate(true)
		if not sacs[j.id].has("pommes"): sacs[j.id].pommes = 0
		p.survie.charger(j,a.rondins)
		p.eaux.entieres[j.id] = a.entieres
		p.eaux.filets[j.id] = a.filets
	_recevoir(d.usages.duplicate(true),d.portes.duplicate(true),d.collets.duplicate(true),d.sechoirs.duplicate(true))
	decor.torches(sacs)
