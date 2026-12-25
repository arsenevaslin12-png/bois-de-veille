extends Node3D
## L’ordre du soir est commun. Chacun a sa vue, ses indices et sa route.
const ROLES := ["guetteur","porteur","marqueur","pisteur","meneuse","doute"]
const TAILLE := 6
const DEPART := 5.3
const POSTES := [Vector2(-2.89,1.58),Vector2(.85,.96),Vector2(1.71,-4.82),Vector2(-1.44,-1.03),Vector2(2.84,-1.61),Vector2(-.49,3.04)]
const TACHES := ["bois","cuisine","repare","prie","ordonne","dort"]
const VITESSES := [1.32,1.29,1.21,1.47,.94,1.16]
var esprits: Array[Dictionary] = []
var temps := 0.
var prochain := "meules"
var lieu := "meules"
var offre_aide := false
var a_aide := false
var signalements := 0
var portes_retenues := {}
var _nuit := 0
var _secours := Vector3.INF
var _chemins := {}
var BILLETS := [
	"L’ocre sur la porte,\nça part à la neige.",
	"Deux cuissots au col.\nAu matin, les os étaient nets.",
	"La bête ne descend plus.\nPorter la viande aux portes."
]
enum { JOUR, VEILLE, ALLER, SEUIL, RETOUR, REPOS }
var p: Partie
var camp := Vector3.ZERO
var cible := Vector3.ZERO
var marque := false
var signe: Node3D
var depot: Node3D
var offres: Array[Vector3] = []
var billets: Array[Vector3] = []
var feux: Array[Node3D] = []
var groupe: Array[Node3D] = []
var sentier := Curve3D.new()
var longueur := 0.
var phase := JOUR
var parcours := DEPART
var ecoule := 0.
var arret := false
var attente := 0.
var deplace := false
var chants := 0
var _div := 0.
var _transmettre := 0.
var _prochain_chant := 0.
var _attente_depart := 0.
var _papier: Control
var _voix := AudioStreamPlayer3D.new()
var _fixe := -9.        # ils se sont tus, ils nous regardent
var _fixe_qui: Joueur
var _dit := false
var _tirage := RandomNumberGenerator.new()

func installer(partie: Partie) -> void:
	p = partie
	camp = p.lieux.L.repaire.p
	cible = p.lieux.L.meules.porte
	_itineraire()
	_preparer()
	_voix.stream = load("res://sons/chant_bas.mp3")
	_voix.max_distance = 83.
	_voix.unit_size = 12.
	_voix.volume_db = -3.
	_voix.attenuation_filter_cutoff_hz = 4200.
	add_child(_voix)
	_voix.add_to_group("sources_audio")
	vider()

func _preparer() -> void:
	preload("res://scripts/secte_decor.gd").new().installer(self)
	_lisiere()
	_papier = preload("res://scripts/secte_billet.gd").new()
	p.interface.hud.add_child(_papier)
	for i in TAILLE:
		var porteur := preload("res://scripts/secte_porteur.gd").new()
		add_child(porteur)
		porteur.preparer(i)
		groupe.append(porteur)

func _lisiere() -> void:
	# Le passage reste ouvert côté sud. Le vieux bois, pris dans la neige,
	# borde la dernière corde et coupe les lignes droites des montants.
	var rebord := Node3D.new()
	add_child(rebord)
	rebord.position = camp
	for ref in [
		["dead_tree_trunk_02",-3.97,1.31,1.47,1.23,-.27],
		["dry_branches_medium_01",-2.76,3.38,-.83,1.46,-.08],
		["shrub_02",-4.1,2.52,1.27,.71,-.19],
		["tree_stump_01",3.17,2.12,-.86,1.23,-.09],
		["dry_branches_medium_01",2.57,2.55,-.58,1.25,-.052],
		["shrub_02",4.87,-.63,-1.26,.9,-.21],
		["dead_tree_trunk",4.29,-1.52,1.24,1.12,-.095],
		["shrub_02",-2.51,-4.03,1.71,.89,-.14],
		["dead_tree_trunk_02",.02,-5.24,.15,.78,-.31],
		["dry_branches_medium_01",2.45,-4.52,.38,.95,-.09]
	]:
		var x: float = ref[1]
		var z: float = ref[2]
		var n := Outils.modele(ref[0])
		n.position = _sol(camp.x+x,camp.z+z)-camp
		n.position.y += p.monde.neige(camp.x+x,camp.z+z)*.88+float(ref[5])
		n.rotation.y = float(ref[3])
		n.scale = Vector3.ONE*float(ref[4])
		rebord.add_child(n)
		var buisson: bool = ref[0]=="shrub_02"
		Outils.habiller(n,.48 if buisson else .69,buisson,Color(.59,.51,.39) if buisson else Color(.72,.67,.59))
		for m in Outils.mailles(n):
			m.visibility_range_end = 48.
			m.visibility_range_end_margin = 4.

func _itineraire() -> void:
	# Trois lacets dans la clairière, puis la grille de la forêt et le sentier de la tour.
	sentier.bake_interval = .2
	for q in [Vector2(1.32,-3.15),Vector2(1.65,-1.7),Vector2(1.86,.42),Vector2(1.33,2.1),Vector2(.6,3.55),Vector2(0,5.)]:
		sentier.add_point(_sol(camp.x+q.x,camp.z+q.y))
	var nav = p.monde.detour
	var a: Vector2i = nav.libre(Vector2(camp.x,camp.z+5.))
	var route: Array = p.monde.c.routes[4][1]
	var passage: Array = route[36]
	var b: Vector2i = nav.libre(Vector2(passage[0],passage[1]))
	var pas := _tracer(nav.graphe,a,b)
	if pas.is_empty():
		push_error("Aucun chemin de procession entre la clairière et le sentier.")
		return
	for i in pas: _point(i.x,i.y)
	for i in range(35,5,-1): _point(route[i][0],route[i][1])
	_point(cible.x,cible.z)
	longueur = sentier.get_baked_length()

func _tracer(graphe: AStarGrid2D, a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	# Une arête d'un mètre peut franchir un petit décrochement entre deux nœuds libres.
	# Écarter ces arêtes pour ce trajet uniquement, puis restituer la grille intacte.
	var evites: Array[Vector2i] = []
	var chemin: Array[Vector2i] = []
	for tour in 16:
		chemin = graphe.get_id_path(a,b)
		var ok := true
		for i in range(1,chemin.size()):
			var o := _sol(chemin[i-1].x,chemin[i-1].y)
			var v := _sol(chemin[i].x,chemin[i].y)
			for j in 12:
				var pt := o.lerp(v,(j+.5)/12.)
				if not p.monde.interdit(pt.x,pt.z,.25): continue
				var k := chemin[i] if i<chemin.size()-1 else chemin[i-1]
				if k==a or graphe.is_point_solid(k): continue
				evites.append(k)
				graphe.set_point_solid(k)
				ok = false
				break
		if ok: break
	for k in evites: graphe.set_point_solid(k,false)
	return chemin

func _point(x: float, z: float) -> void:
	var o := _sol(x,z)
	if o.distance_squared_to(sentier.get_point_position(sentier.point_count-1))>.04:
		sentier.add_point(o)

func _sol(x: float, z: float) -> Vector3:
	return Vector3(x,p.monde.sol(x,z),z)

func vider() -> void:
	temps=0.
	_nuit=0
	signalements=0
	portes_retenues.clear()
	offre_aide=_tirage.randf()<.42
	a_aide=false
	_secours=Vector3.INF
	prochain="meules"
	_domicile("meules")
	esprits.clear()
	for i in groupe.size():
		var a: Vector2=POSTES[i]
		var ici:=_sol(camp.x+a.x,camp.z+a.y)
		groupe[i].global_position=ici
		groupe[i].rotation.y=atan2(-a.x,-a.y)
		esprits.append({role=ROLES[i],foyer=ici,but=ici,regard=camp,vu=Vector3.INF,fin=-1.,danger=-1.,
			ouie=-1.,vue=-1.,averti=-1.,trace=-1.,faisceau=-1.,action=TACHES[i],v=0.,lampe=false,charge=i==1,
			probe=.047*i,pas=0.,chemin=preload("res://scripts/detour.gd").new(),piste=Vector3.INF,
			avance=DEPART,blocage=0.,secours=-1.,recul=-1.,transmis=-1.,contact=0.,repousse=-1.,abandon=false,menace=-1.})
		esprits[i].chemin.graphe=p.monde.detour.graphe
	phase = JOUR
	ecoule = 0.
	parcours = DEPART
	attente = 0.
	arret = false
	_div = 0.
	_transmettre = 0.
	chants = 0
	_voix.stop()
	if _papier: _papier.hide()
	_appliquer(false,false)
	for o in groupe: o.hide()
	for f in feux: f.hide()

func actions(aj: Callable) -> void:
	if marque: aj.call(signe.global_position,1.9,"Effacer la marque","effacer_marque",[],1.45)
	for i in billets.size():
		aj.call(billets[i],1.53,"Lire le billet","lire_billet",[i],.45)

func demande(k: String, a: Array, j: Joueur) -> void:
	if not p.hote() or not j.vivant(): return
	if k=="effacer_marque":
		if not marque or not _proche(j,signe.global_position,2.25): return
		_deposer(false,deplace)
	elif k=="lire_billet" and a.size()==1 and a[0] is int:
		var i: int = a[0]
		if i<0 or i>=billets.size() or not _proche(j,billets[i],1.9): return
		if j.local: _lire(i)
		elif p.en_ligne(): _lire.rpc_id(j.id,i)

func _proche(j: Joueur, o: Vector3, r: float) -> bool:
	var d := o-j.global_position
	return absf(d.y)<2.4 and Vector2(d.x,d.z).length()<r

@rpc("authority","reliable")
func _lire(i: int) -> void:
	if not p.en_jeu or not _papier: return
	_papier.call("ouvrir",BILLETS[i])

func _deposer(empreinte: bool, offrande: bool) -> void:
	_appliquer(empreinte,offrande)
	if p.en_ligne(): _appliquer.rpc(empreinte,offrande)

@rpc("authority","reliable")
func _appliquer(empreinte: bool, offrande: bool) -> void:
	if p.en_jeu and marque and not empreinte and signe:
		Sons.jouer("choc_bois",signe.global_position,-14.,.92,12.)
	marque = empreinte
	deplace = offrande
	if signe: signe.visible = marque
	if depot:
		depot.global_position = offres[int(offrande)]
		depot.rotation.y = p.lieux.L.meules.a + (.52 if offrande else -.36)

func _domicile(k: String) -> void:
	lieu=k
	cible=p.lieux.L[k].porte
	var g: Node3D=p.lieux.L[k].noeud
	if signe and signe.get_parent()!=g: signe.reparent(g,false)
	offres[0]=g.to_global(Vector3(2.81,.018,1.29))
	offres[1]=g.to_global(Vector3(.81,.021,.43))
	if not _chemins.has("meules"): _chemins.meules=sentier
	if not _chemins.has(k):
		var trajet:=Curve3D.new()
		trajet.bake_interval=.22
		var nav=p.monde.detour
		var debut: Vector2i=nav.libre(Vector2(camp.x,camp.z+5.))
		var fin: Vector2i=nav.libre(Vector2(cible.x,cible.z))
		var route:=_tracer(nav.graphe,debut,fin)
		if route.is_empty():
			_domicile("meules")
			return
		trajet.add_point(camp)
		for point in route: trajet.add_point(_sol(point.x,point.y))
		trajet.add_point(cible)
		_chemins[k]=trajet
	sentier=_chemins[k]
	longueur=sentier.get_baked_length()

func _changer(etape: int) -> void:
	phase=etape
	ecoule=0.
	if phase==JOUR:
		_voix.stop()
		attente=0.
		arret=false
		chants=0
	if phase==ALLER and groupe[1].position.distance_to(camp)<9.: esprits[1].charge=true
	if phase==VEILLE:
		_nuit+=1
		if not marque:
			_domicile(prochain)
			_deposer(false,false)
		# La meneuse évite le dernier perron si la ronde y a été éventée.
		prochain="col" if lieu=="meules" and (signalements>0 or _tirage.randf()<.62) else "meules"
		signalements=0
		_attente_depart=_tirage.randf_range(19.,33.)
		_prochain_chant=_tirage.randf_range(5.5,12.)
		parcours=DEPART
		for i in TAILLE:
			esprits[i].charge=i==1
			esprits[i].abandon=false
			esprits[i].avance=DEPART
	for f in feux: f.visible=phase!=JOUR

func actualiser(dt: float) -> void:
	if not p.moi or groupe.is_empty() or p.fini: return
	temps+=dt
	if p.hote():
		_avancer(dt)
		_transmettre-=dt
		if p.en_ligne() and _transmettre<=0.:
			_transmettre=.117
			var lot: Array=[]
			for i in TAILLE:
				var a:=esprits[i]
				lot.append([groupe[i].position,groupe[i].rotation.y,a.action,a.v,a.lampe,a.charge,a.regard])
			_recevoir.rpc(lot,phase,arret,parcours,lieu)
	else:
		for i in TAILLE:
			var a:=esprits[i]
			if a.has("net"): p.glisser(groupe[i],a.net[0],a.net[1],dt)
	_incarner(dt)

@rpc("authority","unreliable_ordered")
func _recevoir(lot: Array, etape: int, stop: bool, distance: float, ou: String) -> void:
	if not p.en_jeu: return
	if lieu!=ou:
		_domicile(ou)
		_appliquer(marque,deplace)
	phase=etape
	arret=stop
	parcours=distance
	for f in feux: f.visible=phase!=JOUR
	for i in TAILLE:
		var a:=esprits[i]
		var x: Array=lot[i]
		a.net=x
		a.action=x[2]
		a.v=x[3]
		a.lampe=x[4]
		a.charge=x[5]
		a.regard=x[6]

@rpc("authority","reliable")
func _entonner() -> void:
	if not p.en_jeu or phase==JOUR: return
	chants+=1
	_voix.global_position=groupe[1].global_position+Vector3.UP*1.58
	_voix.play()

func _avancer(dt: float) -> void:
	if p.ciel.nuit()<.46 and phase!=JOUR: _changer(JOUR)
	elif p.ciel.nuit()>.72 and phase==JOUR: _changer(VEILLE)
	if phase==JOUR: # on entre dans leur clairière en plein jour : tout s'arrête
		for j: Joueur in p.joueurs.values():
			if not j.vivant(): continue
			for i in TAILLE:
				var d:=groupe[i].position.distance_to(j.position)
				if d<15. or (d<26. and _fixe>temps) or (esprits[i].vue>temps-.6 and d<24.):
					_fixe=temps+3.5
					_fixe_qui=j
			if _fixe>temps and _fixe_qui==j and not _dit and groupe[4].position.distance_to(j.position)<11.:
				_dit=true
				if p.en_ligne(): _parler.rpc()
				else: _parler()
	attente=maxf(0.,attente-dt)
	arret=attente>0.
	if not arret: ecoule+=dt
	if phase!=JOUR and chants<3:
		_prochain_chant-=dt
		if _prochain_chant<=0.:
			_prochain_chant=1.
			for j: Joueur in p.joueurs.values():
				if j.vivant() and j.position.distance_squared_to(groupe[1].position)<4900.:
					_entonner()
					if p.en_ligne(): _entonner.rpc()
					_prochain_chant=_tirage.randf_range(85.,145.)
					break
	match phase:
		VEILLE:
			if ecoule>_attente_depart: _changer(ALLER)
		ALLER:
			parcours=esprits[2].avance
			if groupe[2].position.distance_to(cible)<.4: _changer(SEUIL)
			elif ecoule>longueur*1.55+56. or esprits[2].abandon: _changer(RETOUR)
		SEUIL:
			var marqueur:=esprits[2]
			if marqueur.abandon or marqueur.ouie>temps-2. or marqueur.danger>temps or ecoule>37.: _changer(RETOUR)
			elif ecoule>4. and not p.voit_joueur(signe.global_position) and marqueur.vue<temps-.7 and groupe[2].position.distance_to(cible)<1.9:
				var livre:=groupe[1].position.distance_to(cible)<10. and bool(esprits[1].charge)
				if not esprits[1].charge or livre or ecoule>=32.:
					_deposer(true,livre)
					esprits[1].charge=false
					_changer(RETOUR)
		RETOUR:
			parcours=esprits[2].avance
			if (parcours<=DEPART+.1 and groupe[2].position.distance_to(camp)<7.) or ecoule>longueur*1.7+48.: _changer(REPOS)
	for i in TAILLE:
		var a:=esprits[i]
		var d2:=INF
		for j: Joueur in p.joueurs.values(): d2=minf(d2,groupe[i].position.distance_squared_to(j.position))
		a.probe-=dt
		if a.probe<=0.:
			a.probe=(.105 if d2<625. else .27 if d2<3600. else .69)+i*.003
			_percevoir(i)
			_decider(i)
		a.pas+=dt
		if a.pas>=(.014 if d2<900. else .055 if d2<6400. else .15):
			_deplacer(i,a.pas)
			a.pas=0.

@rpc("authority","call_local","reliable")
func _parler() -> void:
	if p.moi and p.moi.position.distance_to(groupe[4].position)<20.: p.interface.dire("Une femme : Pas encore. Ce soir.",3.4)
func _alerter(i: int, point: Vector3) -> void:
	var a:=esprits[i]
	if a.transmis>temps: return
	a.transmis=temps+5.
	signalements+=1
	for k in TAILLE:
		if i==k or groupe[i].position.distance_squared_to(groupe[k].position)>31.*31.: continue
		var autre:=esprits[k]
		autre.averti=temps
		if autre.vue<temps-.3:
			autre.vu=point
			autre.fin=temps+8.5

func _percevoir(i: int) -> void:
	var o:=groupe[i]
	var a:=esprits[i]
	var yeux:=o.position+Vector3.UP*1.61
	var peur:=p.wendigo
	if peur and peur.visible and peur.etat!="mort" and o.position.distance_squared_to(peur.position)<784.:
		if o.position.distance_to(peur.position)<13. or p.vue(yeux,peur.position+Vector3.UP*1.35):
			a.danger=temps+7.
			a.vu=peur.position
			a.fin=temps+9.
			_alerter(i,a.vu)
			return
	var percu:=false
	for bruit in p.bruits:
		if o.position.distance_to(bruit[0])>float(bruit[1])*(1.17 if i in [2,3] else .88): continue
		if bruit[1]>=95. and o.position.distance_to(bruit[0])<17.: a.menace=temps+9.
		a.ouie=temps
		a.vu=bruit[0]
		a.fin=temps+12.
		percu=true
		if i==2 and phase in [ALLER,SEUIL] and o.position.distance_to(cible)<18.: a.abandon=true
	var proche:=INF
	for j: Joueur in p.joueurs.values():
		if not j.vivant(): continue
		var vers:=j.position+Vector3.UP*(.83 if j.accroupi else 1.34)-yeux
		var dist:=vers.length()
		if dist>57. or dist>=proche: continue
		var rayon:=lerpf(42.,13.,p.ciel.nuit())*(.63 if j.accroupi else 1.)+(7. if j.court else 0.)
		if j.lampe_on: rayon=54.
		if dist>rayon or (dist>1.45 and o.basis.z.dot(vers.normalized())<(.23 if i==0 else .44)): continue
		if not p.vue(yeux,yeux+vers): continue
		proche=dist
		a.vu=j.position
		a.vue=temps
		a.fin=temps+15.
		percu=true
		# Une découverte pacifique ne suffit jamais à déclencher des représailles.
		if dist<1.38 and j.vitesse_sol()>.45: a.contact+=.11
		else: a.contact=0.
		if a.repousse<temps and (a.contact>.74 or (a.menace>temps and dist<4.)):
			_defense(i,j,dist)
	if p.eclaire(yeux)>.09:
		a.faisceau=temps+1.6
		attente=1.6
		arret=true
	if i==3 or (not percu and a.fin<temps):
		for n in range(p.vivants.traces.size()-1,-1,-1):
			var t:=p.vivants.traces[n]
			if t.t<=a.trace or p.vivants.horloge-t.t>45.: break
			if o.position.distance_squared_to(t.pos)>(132. if i==3 else 13.): continue
			if not p.vue(yeux,t.pos+Vector3.UP*.21): continue
			a.piste=t.pos
			a.trace=t.t
			break
	if not percu: return
	_alerter(i,a.vu)
	if i==1 and a.charge and o.position.distance_to(a.vu)<5.2:
		a.charge=false
		var main: Vector3=o.sac.global_position
		if main.distance_to(o.position)>1.65 or main.y<o.position.y+.25: main=o.position+Vector3(.3,.96,0.)
		p.vivants.ajouter(main,-2)
		a.recul=temps+9.
	if i==2 and phase==ALLER and o.position.distance_to(cible)<14.: a.recul=temps+4.

func _defense(i: int, j: Joueur, distance: float) -> void:
	var a:=esprits[i]
	if i not in [0,3,4] or a.repousse>=temps or (a.contact<=.74 and a.menace<=temps): return
	var o:=groupe[i].position
	var action:=""
	var dedans:=p.lieux.dedans(j.position)
	if i==3 and a.menace>temps and p.veille.sites.has(dedans):
		var b: Dictionary=p.veille.sites[dedans]
		if b.ouvert and b.points.has("porte") and o.distance_to(b.points.porte)<2.8:
			var libre:=true
			for autre: Joueur in p.joueurs.values():
				if (autre.position+Vector3.UP).distance_to(b.points.porte)<.9: libre=false
			if libre:
				p.veille._diffuser(dedans,"porte",j.id)
				portes_retenues[dedans]=temps+3.4
				action="porte"
	if action.is_empty() and a.menace>temps:
		# Seuls les feux de fortune sont vulnérables. Les poêles ne sont pas touchés.
		for k in range(p.survie.dotation,p.lieux.foyers.size()):
			var f: Dictionary=p.lieux.foyers[k]
			if f.feu>0. and o.distance_to(f.pos)<2.1:
				f.feu=0.
				p.rpc_tous("_son",["buche",f.pos,-5.])
				action="braises"
				break
	if action.is_empty() and distance<1.48:
		if i==3 and j.viande>0:
			p.donner(j,{appat=1})
			action="vol"
		else:
			var dir:=(j.position-o).normalized()
			dir.y=0.
			if j.local: j.velocity+=dir*3.1
			else: _ecarter.rpc_id(j.id,dir)
			action="ecarte"
	if action.is_empty(): return
	a.repousse=temps+24.
	a.contact=0.
	a.recul=temps+5.4
	a.vu=j.position

func retenue(nom: String) -> bool:
	return float(portes_retenues.get(nom,-1.))>temps

@rpc("authority","reliable")
func _ecarter(dir: Vector3) -> void:
	if p.moi: p.moi.velocity+=dir*3.1

func _decider(i: int) -> void:
	var a:=esprits[i]
	var o:=groupe[i].position
	var proche: bool=a.vue>=0. and a.vue>temps-.72 and a.vu.is_finite()
	var d:=o.distance_to(a.vu)
	a.lampe=phase!=JOUR and i in [0,2,3] and not (i==3 and ((a.fin>temps and d<14.) or (a.piste.is_finite() and p.vivants.horloge-a.trace<8.)))
	a.regard=a.vu if a.fin>temps else camp
	a.but=o
	if phase==JOUR and _fixe>temps and a.danger<=temps and is_instance_valid(_fixe_qui):
		# Immobiles tant qu'on les regarde. Dès qu'on tourne la tête, ils se rapprochent.
		a.action=""
		a.regard=_fixe_qui.position+Vector3.UP*1.5
		var vers:=o.distance_to(_fixe_qui.position)
		if vers>3.4+i*.35 and not p.voit_joueur(o+Vector3.UP*1.2): a.but=_fixe_qui.position
		return
	if a.danger>temps or a.recul>temps or (proche and i==0 and d<9.) or (i==1 and not a.charge and proche):
		a.action="fuit" if i!=0 or a.danger>temps else "recule"
		a.but=o+(o-a.vu).normalized()*6.
		a.lampe=false
		return
	# Même à l'arrêt, un marcheur peut être à moins de 1,65 m du prochain
	# jalon. Ne pas avancer son objectif dans le dos du joueur qui l'éclaire.
	if a.faisceau>temps or (arret and phase in [ALLER,RETOUR]):
		a.action="alerte"
		return
	if i==5 and offre_aide and not a_aide and proche and d<8. and phase!=JOUR:
		a.action="aide"
		a_aide=true
		_secours=o
		# Son avertissement permet d’effacer une marque sans revenir au perron.
		if marque: _deposer(false,deplace)
		_avertir(o)
		if p.en_ligne(): _avertir.rpc(o)
		a.secours=temps+4.
		return
	if a.secours>temps: return
	if i==4:
		a.action="ordonne" if phase!=JOUR or a.fin>temps else ("dort" if p.ciel.heure<10. else "repare")
		a.but=a.foyer
		if a.fin<temps: a.regard=groupe[1].position
		return
	if i==3 and a.piste.is_finite() and p.vivants.horloge-a.trace<32. and not proche:
		a.action="piste"
		a.but=a.piste
		a.regard=a.but
		return
	if a.fin>temps and (phase!=SEUIL or i!=2) and (i not in [1,2] or temps-maxf(a.vue,a.ouie)<3.):
		a.action="alerte" if proche or a.transmis>temps+3.8 else "cherche"
		if a.action=="cherche" and d>2.4 and i not in [1,2]: a.but=a.vu
		if i==2 and a.ouie>temps-3.: a.but=a.foyer
		return
	if phase in [JOUR,VEILLE,REPOS]:
		var h:=floori(p.ciel.heure/2.)
		a.action=TACHES[(i+h)%TAILLE] if phase==JOUR else ("ordonne" if i==0 else "prie" if phase==VEILLE else "dort")
		if a.action=="ordonne" and i!=0: a.action="bois"
		a.but=a.foyer
		if phase==JOUR:
			var q: Vector2=POSTES[(i+h)%TAILLE]
			a.but=camp+Vector3(q.x,0,q.y)
		a.regard=camp if i!=0 else cible
		return
	var halte:=float([19.,6.,0.,12.,0.,27.][i])
	var limite:=longueur-halte
	var vers_retour:=phase==RETOUR
	if vers_retour and a.avance<=DEPART+.1:
		a.but=a.foyer
		a.action="retour"
		return
	var jalon:=sentier.sample_baked(a.avance)
	if o.distance_to(jalon)<1.65 or (not vers_retour and a.avance==DEPART and o.distance_to(camp)<7.):
		a.avance=clampf(a.avance+(-1.38 if vers_retour else 1.38),DEPART,limite)
	a.but=sentier.sample_baked(a.avance)
	a.action="retour" if vers_retour else "marche"
	a.regard=a.but
	if not vers_retour and a.avance>=limite-.08:
		a.regard=cible
		a.action=["guette","depose","marque","cherche","ordonne","guette"][i]

@rpc("authority","reliable")
func _avertir(o: Vector3) -> void:
	a_aide=true
	if p.moi and p.moi.position.distance_to(o)<10.:
		_papier.call("ouvrir","Ne rentre pas par la piste.\nIl attend dans les sapins.")

func _deplacer(i: int, dt: float) -> void:
	var o:=groupe[i]
	var a:=esprits[i]
	var ici:=o.position
	var cible_pas: Vector3=a.but
	var distance:=Vector2(cible_pas.x-ici.x,cible_pas.z-ici.z).length()
	var vitesse:=float(VITESSES[i])
	if a.action=="fuit": vitesse=3.76
	if a.action=="recule": vitesse=.95
	if a.action=="piste": vitesse=1.61
	if distance<.22 or a.faisceau>temps or (arret and phase in [ALLER,RETOUR] and a.action not in ["fuit","recule"]): vitesse=0.
	if vitesse>0. and (distance>3.2 or not p.monde.passage(ici,cible_pas,.22)):
		cible_pas=a.chemin.viser(p.monde,ici,cible_pas,dt)
	var axe:=cible_pas-ici
	axe.y=0.
	var cap: Vector3=a.regard-ici if vitesse==0. or a.action=="recule" else axe
	if cap.length_squared()>.012: o.rotation.y=rotate_toward(o.rotation.y,atan2(cap.x,cap.z),dt*3.6)
	var direction:=axe.normalized()
	if a.action!="recule": vitesse*=smoothstep(-.15,.88,direction.dot(o.basis.z))
	var v:=move_toward(a.v,vitesse,dt*4.5)
	var dest:=ici+direction*minf(axe.length(),v*dt)
	if v>.02 and (not p.monde.passage(ici,dest,.22) or p.troncs(dest,.8).any(func(t): return Vector2(dest.x-t.x,dest.z-t.y).length()<t.z+.165)):
		dest=ici+p.eviter(ici,direction,.72)*v*dt
		if not p.monde.passage(ici,dest,.22): dest=ici
	o.position=_sol(dest.x,dest.z)+Vector3.UP*p.monde.neige(dest.x,dest.z)*.68
	a.v=Vector2(dest.x-ici.x,dest.z-ici.z).length()/maxf(dt,.001)
	if a.v>.5 and temps-a.blocage>.52:
		a.blocage=temps
		p.pas_bete(o.position,o.rotation.y,.105,.27,a.v)

func _incarner(dt: float, force := false) -> void:
	_div+=dt
	if not force and _div<.026: return
	var pas:=_div
	_div=0.
	for i in TAILLE:
		var o:=groupe[i]
		var a:=esprits[i]
		var d2:=p.moi.position.distance_squared_to(o.position)
		o.visible=true
		if d2>155.*155.: continue
		o.call("costume",phase!=JOUR or p.ciel.nuit()>.42)
		o.call("geste",a.action,a.lampe,a.charge)
		var d: Vector3=a.regard-o.position
		var regard:=clampf(atan2(-d.y,maxf(.4,Vector2(d.x,d.z).length())), -.38,.36)
		o.call("marcher",a.v,pas,p.monde,d2,1. if a.v<.16 else 0.,regard,a.action in ["alerte","guette","ordonne"],o.basis.inverse()*d)
	if _voix.playing: _voix.global_position=groupe[1].position+Vector3.UP*1.58
	if p.moi.position.distance_squared_to(camp)<4096.:
		for f in feux:
			var l: OmniLight3D=f.get_node("Lum")
			l.light_energy=float(l.get_meta("base"))*(1.+.093*sin(p.t_jeu*11.3+f.position.x)+.05*cos(p.t_jeu*17.))
