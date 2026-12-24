class_name Wendigo
extends Node3D
## À quatre pattes on le prend pour un cerf. Il se dresse. Chaque pied est planté dans la neige, rien ne glisse.
const E := 1.0
var entree := preload("res://scripts/intrusion.gd").new()
var corps3d := preload("res://scripts/wendigo_corps.gd").new()
var rayon_tronc := .24
var partie: Partie
var leve := 0.; var v := 0.; var ouv := 0.; var coup := 0.; var membres := []; var regard := Vector3.ZERO; var corps := AnimatableBody3D.new(); var secoue := 0.
var nez := false         # le museau dans les traces
var bas := false         # à plat ventre, sous un plafond bas
var cote := 1.           # côté du tronc par où il regarde
var en_l_air := false
var vitesse_montee := 0.
var a_deux := false      # il charge debout
var elan_t := 0.
var route := INF
var tourne_v := 0.       # vitesse de rotation en cours, elle ne naît pas d'un coup
var tourne_n := 0
var id: Dictionary:
	get: return corps3d.id
var p: PackedVector3Array:
	get: return corps3d.p
var q: Array:
	get: return corps3d.q
var rq: Array:
	get: return corps3d.rq
# comportement (hôte)
var etat := "absent"; var t := 8.; var cible: Joueur; var vie := 260.; var but := Vector3.ZERO; var gene := 0.; var vit := 0.; var veut_leve := 0.; var calme := 40.; var frappe := 0.; var net := []
func _ready() -> void:
	entree.installer(self)
	corps3d.installer(self)
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .44; s.height = 2.1; c.shape = s; c.rotation.x = PI / 2; c.position = Vector3(0, 1.05, .35); corps.add_child(c); corps.collision_layer = 4; corps.collision_mask = 0; corps.sync_to_physics = false; corps.set_meta("bete", self); corps.set_meta("matiere", "sang"); add_child(corps); visible = false; corps.collision_layer = 0
	visibility_changed.connect(_collision)
func _collision() -> void:
	corps.collision_layer=4 if visible and etat!="mort" else 0
func sol(x: float, z: float) -> float:
	if not entree.piece.is_empty() and not entree.sortie.is_empty():
		return partie.fenetres.baies[entree.sortie].plancher
	if etat=="fenetre" and entree.temps>=1.4 and not entree.b.is_empty():
		var baie:Dictionary=entree.b
		return baie.plancher+baie.porche*(1.-smoothstep(8.,10.,entree.temps))
	var y:=partie.monde.sol(x,z)+partie.monde.neige(x,z)*.62 # la neige tassée le porte : ses pieds restent visibles
	for nom in ["galerie","hangar"]:
		var b:Dictionary=partie.veille.sites[nom]
		if absf(x-b.centre.x)>8. or absf(z-b.centre.z)>8.: continue
		var v:Vector3=b.g.to_local(Vector3(x,y,z))
		if absf(v.x)<b.demi.x and v.z>=-b.demi.z and v.z<b.demi.z+2.:
			return lerpf(b.centre.y,y,smoothstep(b.demi.z,b.demi.z+2.,v.z))
	return y
func animer(dt: float) -> void:
	secoue = maxf(0., secoue - dt * 2.)
	corps3d.animer(dt)
	var w := smoothstep(.0, .94, leve)
	corps.position = Vector3(0, .62 * w, 0)
	corps.rotation.x = -1.1 * w
func _process(dt: float) -> void: # la partie ne s'occupe plus de lui une fois mort
	if etat == "mort" and visible: corps3d.animer(dt)

# ---------- Ce qu'il fait. Seul l'hôte décide.
var sens := preload("res://scripts/sens_wendigo.gd").new()
var tactique := ""
var nuit_decidee := -1
var journal := []
var ancre := Vector3.ZERO
var perchoir := Vector3.INF
var arbre := Vector3.INF
var hauteur := 0.
var prochaine_griffe := 0.
var angle_de_frappe := Vector3.ZERO
var victime: Joueur
var proie: Bete
var delai_faim := 25.
var griffes_seules := false # essais : pas de prise au corps
var prevenu := 0
var repere := Vector3.INF
var retraite := Vector3.INF
var harde: Bete
var aux_aguets := false
var appat := {}
var derniere_alerte := ""
var cadence := .0
var exposition := .0
var dernier_levier := .0
var dernier_repas := -INF
var temps_ia := 0
var nb_pensees := 0
var _distance_au_dernier := INF
var sans_repit := 0
var cime := 3.6
var delai_flair := 6.
var delai_marque := 80.
var approches := 0
var cache := {}          # tronc choisi : {pied, rayon, place}
var suite_etat := "rode"
var vol := {}
# Ses façons d'attaquer. Celles qui marchent reviennent, celles qui lui coûtent cher disparaissent.
const PLANS := ["droit", "zigzag", "feinte", "bond", "revers"]
var savoir := {droit = .8, zigzag = 1.1, feinte = 1., bond = 1.2, revers = 1.}
var plan := ""
var plan_t := 0.
var plan_force := ""
var cote_plan := 1.
var delai_esquive := 0.
var reflexe := -1.
var _hors_mire := 0.
var delai_enfoui := 35.
var apres := "guette"
var esquives := 0

func passer(e: String, d: float) -> bool:
	if etat=="mort" and e!="mort": return false
	if etat=="fenetre" and e!="fenetre" and entree.id!="": entree.annuler()
	if entree.piece!="" and e=="fuit": e="ressort"; d=4.4; entree.depart=global_position
	if e=="fuit" and etat!="fuit":
		but=Vector3.ZERO
		elan_fuite=v>2.5 or etat in ["charge","perce","arc","frappe","esquive"]
		if elan_fuite: _prendre_le_large("perce")
	if e=="absent":
		visible=false
		corps.collision_layer=0
		cible=null
		sens.oublier()
	if e!="frappe": coup=0.
	if e=="avertit": prevenu=sens.dernier_id
	if e not in ["charge","avertit"]: prevenu=0
	nez=false
	en_l_air=e=="saute"
	if e=="charge" and etat not in ["esquive","plonge"]: _planifier()
	if e in ["perce","arc"]: _prendre_le_large(e)
	if visible:
		if e=="avertit":
			var cri_: String=corps3d.varier("cri")
			corps3d.faire(cri_,.16,1.2 if cri_=="cri_b" else 1.)
		elif e=="frappe": corps3d.faire(corps3d.varier("frappe"),.12)
		elif e=="charge": a_deux=corps3d.hasard.randf()<.38
		elif e=="flaire":
			if corps3d.debout(): corps3d.faire(corps3d.varier("flaire"),.35)
			else:
				corps3d.enchainer([["dresse",.18,1.25],[corps3d.varier("flaire"),.30,1.]])
				d+=1.08
		elif e=="secoue": corps3d.faire("secoue" if corps3d.debout() else "ebroue",.2)
		elif etat in ["epie","flaire"] and (corps3d.geste.begins_with("flaire") or corps3d.geste.contains("_entre")): corps3d.geste=""
	etat=e
	t=d
	return true

func _journee() -> void:
	nuit_decidee=partie.jour
	sens.coucher()
	harde=_trouver_harde(partie.lieux.L.meules.porte)
	var poids: Dictionary = {
		"file": 1.4+minf(1.,sens.solitaires.size()*.35),
		"leurre": 1.1+minf(.85,sens.coups*.35),
		"rabat": 1.15 if harde else 0.,
		"affut": .65+minf(1.7,sens.chemins.size()*.23+sens.abris.size()*.58),
		"arbre": 1.1+minf(.8,sens.repousses*.45),
		"harde": 1.3 if harde else 0.,
		"absence": 1.05+.42*sans_repit if nuit_decidee>0 else 0. # une nuit calme finit toujours par venir
	}
	# Pondération par habitudes, puis tirage sans remise de la veille.
	if poids.has(tactique): poids[tactique]=0.
	var total := 0.
	for x in poids.values(): total+=x
	var tirage := sens.hasard.randf()*total
	for k in poids:
		tirage-=float(poids[k])
		if tirage<0.:
			tactique=k
			break
	sans_repit=0 if tactique=="absence" else sans_repit+1
	ancre=sens.retour(partie.lieux.L.meules.porte)
	if tactique=="affut" and not sens.abris.is_empty():
		var ancien: Vector3=sens.abris.values().back()
		ancre=ancien.move_toward(ancre,11.)
	if tactique in ["rabat","harde"] and harde: repere=harde.global_position
	else: repere=ancre
	aux_aguets=false
	cadence=.0
	gene=.0
	exposition=.0
	derniere_alerte=""
	journal.append({nuit=nuit_decidee+1,tactique=tactique,lieux=sens.chemins.size(),
		refuges=sens.abris.size(),solitaires=sens.solitaires.size(),tirs=sens.coups,
		feux=sens.repousses,secteur=Vector2i(roundi(ancre.x),roundi(ancre.z))})
	if journal.size()>32: journal.pop_front()
	if partie.arg.has("essai"): print("WENDIGO ",journal.back())

func _trouver_harde(proche: Vector3) -> Bete:
	var resultat: Bete
	var score := INF
	for b in partie.betes:
		if b.espece!="cerf" or b.mort: continue
		var distance := proche.distance_squared_to(b.global_position)
		if distance>=score: continue
		for autre in partie.betes:
			if autre!=b and autre.espece=="cerf" and not autre.mort and autre.global_position.distance_squared_to(b.global_position)<484.:
				resultat=b
				score=distance
				break
	return resultat

func _cache(o: Vector3) -> bool:
	return sens.hors_vue(partie,o)

func apparaitre(d: float) -> void:
	if visible or etat=="mort" or not partie.hote(): return
	if nuit_decidee!=partie.jour: _journee()
	if tactique=="absence": return
	for i in 48:
		var a := sens.hasard.randf()*TAU
		var o := repere+Vector3(sin(a),0,cos(a))*(d+sens.hasard.randf_range(-6.,15.))
		if maxf(absf(o.x),absf(o.z))>=199. or partie.monde.interdit(o.x,o.z,.75): continue
		if not partie.lieux.libre(o.x,o.z,6.) or not partie.troncs(o,.85).is_empty(): continue
		if partie.monde.voie(o.x,o.z).w<.31: continue
		o.y=sol(o.x,o.z)
		if not _cache(o): continue
		global_position=o
		rotation.y=atan2(repere.x-o.x,repere.z-o.z)
		v=0.
		sens.oublier()
		visible=true
		corps.collision_layer=4
		leve=0.
		hauteur=0.
		approches=0
		_debut_chasse()
		return

func _debut_chasse() -> void:
	match tactique:
		"harde": passer("imite",sens.hasard.randf_range(45.,85.))
		"rabat": passer("rabat",sens.hasard.randf_range(39.,63.))
		"arbre":
			_perche()
			passer("grimpe" if perchoir.is_finite() else "rode",66.)
		"affut": passer("embuscade",sens.hasard.randf_range(55.,108.))
		_: passer("rode",sens.hasard.randf_range(39.,73.))

func _perche() -> void:
	perchoir=Vector3.INF
	var note:=INF
	for a in partie.troncs(ancre,20.):
		if a.z<.20: continue
		var o := Vector3(a.x,sol(a.x,a.y),a.y)
		var approche := Vector3(global_position.x-o.x,0.,global_position.z-o.z).normalized()
		var pied: Vector3 = o+approche*(a.z+.66)
		if partie.monde.interdit(pied.x,pied.z,.75) or partie.monde.pente(pied.x,pied.z)>.41: continue
		var d := absf(o.distance_to(ancre)-10.)+o.distance_to(global_position)*.36
		if d>=note: continue
		pied.y=sol(pied.x,pied.z)
		perchoir=pied
		arbre=o
		rayon_tronc=a.z
		note=d

func _signe(k: String, o: Vector3, cap: float) -> void:
	if partie.en_ligne(): _indiquer.rpc(k,o,cap)
	else: _indiquer(k,o,cap)

@rpc("authority","call_local","reliable")
func _indiquer(k: String, o: Vector3, cap: float) -> void:
	if k=="griffes":
		for i in 3:
			partie.pistes.indice("ecorce",o+Vector3.RIGHT.rotated(Vector3.UP,cap)*(i-1)*.075+Vector3.UP*(.12*i),cap,true)
		Sons.jouer(Sons.ou("griffe","branche"),o,-1.,1.,40.)
	elif k=="sang": partie.pistes.indice("sang",o,cap)

func _griffer(force := false) -> void:
	if prochaine_griffe>0. and not force: return
	prochaine_griffe=2.5
	for tr in partie.troncs(global_position,2.2):
		var pied := Vector3(tr.x,sol(tr.x,tr.y),tr.y)
		var vers := Vector3(global_position.x-tr.x,0.,global_position.z-tr.y)
		if vers.length()>tr.z+1.75: continue
		_signe("griffes",pied+Vector3.UP*1.73+vers.normalized()*tr.z,atan2(vers.x,vers.z))
		prochaine_griffe=41.
		return

func _repas() -> void:
	if appat.is_empty() or not partie.vivants.viandes.has(appat):
		appat={}
		passer("rode",26.)
		return
	var indice: int=appat.bete
	if indice>=0 and indice<partie.betes.size():
		var b := partie.betes[indice]
		if b.mort and not b.vide and b.chute and b.chute.termine:
			var depart := b.global_position
			var fin := depart-global_basis.z.normalized()*1.75
			fin.y=sol(fin.x,fin.z)
			if absf(fin.y-depart.y)<.22 and partie.monde.passage(depart,fin,.49) and partie.troncs(fin,.8).is_empty():
				if partie.en_ligne(): _trainer.rpc(indice,fin)
				else: _trainer(indice,fin)
				for i in 5: _signe("sang",depart.lerp(fin,.2*i),rotation.y)
	var reste_: int=appat.bete
	partie.vivants.consommer(appat)
	if reste_>=0 and reste_<partie.betes.size(): partie.carnage.depouiller(partie.betes[reste_])
	appat={}
	dernier_repas=partie.vivants.horloge
	passer("guette",4.)

@rpc("authority","call_local","reliable")
func _trainer(indice: int, fin: Vector3) -> void:
	if indice<0 or indice>=partie.betes.size(): return
	var b := partie.betes[indice]
	if b.mort:
		var glissement := b.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		glissement.tween_property(b,"global_position",fin,1.65)

func _ecouter(dt: float) -> void:
	sens.age+=dt
	sens.retenue=maxf(0.,sens.retenue-dt)
	cadence-=dt
	sens.mesure+=dt
	if cadence>0.: return
	sens.examiner(partie,global_position,global_basis.z.normalized(),sens.mesure)
	sens.mesure=0.
	cadence=.09 if etat in ["charge","frappe","avertit"] else .17 if sens.vision else .32
	cible=partie.joueurs.get(sens.dernier_id) if sens.vision else null
	_distance_au_dernier=global_position.distance_to(sens.dernier_lieu) if sens.dernier_lieu.is_finite() else INF
	if sens.vision: derniere_alerte="vue"
	elif sens.dernier_sens!="" and sens.age<.5: derniere_alerte=sens.dernier_sens
	if etat in ["rode","cherche","guette","embuscade"] and entree.piece=="" and not sens.vision and partie.vivants.horloge-dernier_repas>35.:
		var v0: Dictionary=partie.vivants.repas(global_position,"wendigo",74.)
		if not v0.is_empty():
			var axe: Vector3=(global_position-v0.pos).normalized()
			if global_position.distance_to(v0.pos)<19. or axe.dot(partie.vivants.vent)>.24:
				appat=v0
				passer("devore",32.)

func penser(dt: float) -> void:
	if etat in ["film","mort","grotte"] or not partie.hote(): return
	var avant := Time.get_ticks_usec()
	_choisir(dt)
	temps_ia+=Time.get_ticks_usec()-avant
	nb_pensees+=1

func _choisir(dt: float) -> void:
	t-=dt
	calme-=dt
	frappe-=dt
	prochaine_griffe-=dt
	delai_flair-=dt
	delai_esquive-=dt
	delai_enfoui-=dt
	plan_t+=dt
	delai_marque-=dt
	vitesse_montee=0.
	vit=0.
	veut_leve=0.
	var nu := partie.ciel.nuit()
	if nu>.68 and nuit_decidee!=partie.jour: _journee()
	if etat=="absent" or not visible:
		if visible or etat!="absent": passer("absent",3.)
		if nu>.68 and t<=0. and calme<=0. and tactique!="absence" and not partie.debout().is_empty():
			apparaitre(42.)
			if not visible: t=6.
		return
	_ecouter(dt)
	if etat=="prise":
		if partie.prises.cours.is_empty(): passer("guette",2.)
		return
	if etat=="proie":
		_traquer(dt)
		return
	delai_faim-=dt
	if etat in ["rode","cherche"] and delai_faim<0. and not sens.vision and (sens.age>14. or not sens.dernier_lieu.is_finite()) and entree.piece=="":
		delai_faim=corps3d.hasard.randf_range(50.,120.)
		if partie.vivants.horloge-dernier_repas>60. and _chasser_une_bete(): return
	if etat=="rafle":
		_rafler(dt)
		return
	if etat in ["esquive","plonge","jaillit","recule","enfoui"]:
		_surprendre(dt)
		return
	if etat=="fenetre":
		entree.avancer(dt)
		return
	if etat in ["sort","ressort"]:
		entree.quitter(dt)
		return
	if entree.piece!="" and etat!="frappe":
		etat="dedans"
		entree.interieur(dt)
		return
	if nu>.56 and hauteur<.01 and entree.piece=="":
		entree.chercher(dt)
		if etat=="fenetre": return
	gene=clampf(gene+dt*(sens.pression if sens.pression>.3 else -.62),0.,3.)
	exposition=clampf(exposition+dt*(1. if sens.vision else -1.5),0.,8.)
	if nu<.15 and etat!="fuit" and entree.piece=="": passer("fuit",sens.hasard.randf_range(7.,15.))
	if etat!="charge": ouv=move_toward(ouv,.38 if etat in ["guette","avertit"] else 0.,dt*.8)
	if hauteur>.015 and etat not in ["grimpe","saute"]:
		# Lâcher du tronc avant toute poursuite, même sous le feu.
		hauteur=move_toward(hauteur,0.,dt*2.4)
		vitesse_montee=-2.4
		veut_leve=1.
		return
	if partie.secte.marque and nu>.55 and etat in ["rode","guette","tourne","seuil","cherche","embuscade"]:
		var seuil: Vector3=partie.secte.cible
		regard=seuil+Vector3.UP
		var distance:=global_position.distance_to(seuil)
		if etat!="seuil": passer("seuil",52.)
		if distance>4.4:
			vit=4.8 if distance>23. else 1.65
			aller(seuil,dt,3.8)
		else:
			tourner_vers(seuil,dt)
			veut_leve=1.
		if t<=0.: passer("fuit",10.)
		return
	elif etat=="seuil": passer("rode",32.)
	if etat in ["perce","arc"]:
		_filer(dt)
		return
	if etat=="charge" and gene>1.45 and sens.retenue<=0. and refus<2 and nu>=.15:
		# Aveuglé en pleine course : il casse sa trajectoire et passe à côté, il ne s'arrête pas.
		refus+=1
		gene=.5
		passer("perce",sens.hasard.randf_range(2.6,3.8))
		_filer(dt)
		return
	if etat not in ["fuit","frappe","tourne","grimpe","saute"]:
		if gene>1.45 or (sens.retenue>0. and _distance_au_dernier<27.):
			partie.cri("wapiti",global_position)
			refus=0
			passer("fuit",9.)
		elif sens.vision and (sens.feu or sens.protege) and _distance_au_dernier<17.:
			if sens.feu and (not sens.source_feu.is_finite() or sens.source_feu.distance_to(sens.dernier_lieu)>5. or etat=="charge" or partie.vivants.horloge-dernier_levier>18.):
				sens.repousses+=1
				sens.source_feu=sens.dernier_lieu
				dernier_levier=partie.vivants.horloge
			retraite=sens.dernier_lieu
			passer("tourne",sens.hasard.randf_range(19.,34.))
	if _flairer_le_fusil(dt): return
	if etat in ["rode","cherche","guette","embuscade","avertit"] and hauteur<.01 and _convoiter(): return
	var connu := sens.dernier_lieu.is_finite()
	var c: Vector3=sens.dernier_lieu if connu else ancre
	var d:=global_position.distance_to(c)
	regard=c+Vector3.UP*1.45
	if etat in ["rode","cherche","embuscade"] and not sens.vision:
		# Une odeur, un bruit : il s'arrête et goûte l'air avant de choisir une direction.
		if delai_enfoui-20.*partie.boules.gaiete<=0. and connu and d>9. and _s_enfouir(c): return
		if delai_flair<=0. and sens.dernier_sens in ["odeur","bruit"] and sens.age<1.2 and d>7.:
			delai_flair=sens.hasard.randf_range(16.,34.)
			suite_etat="cherche"
			passer("flaire",5.3)
			return
		if delai_marque<=0. and etat!="embuscade" and _choisir_tronc(global_position,9.,false):
			delai_marque=sens.hasard.randf_range(150.,320.)
			passer("marque",16.)
			return
		nez=sens.dernier_sens=="trace" and sens.age<7.
	match etat:
		"rode","cherche":
			if sens.vision:
				if tactique=="leurre" and not aux_aguets and d<33.:
					aux_aguets=true
					partie.cri("brame",global_position)
					passer("guette",sens.hasard.randf_range(5.5,9.))
				elif d>9. and delai_enfoui<0. and _s_enfouir(c): pass
				elif d>10. and d<42. and exposition<4. and approches<4 and _choisir_tronc(c,d-3.,true):
					approches+=1
					passer("cache",14.)
				elif d<(18. if tactique=="file" else 23.) or exposition>5.:
					passer("guette",sens.hasard.randf_range(1.9,5.3))
					partie.cri("branche",global_position)
				else:
					vit=3.1
					var flanc := (c-global_position).normalized().cross(Vector3.UP)
					aller(c+flanc*(8. if tactique=="file" else 1.),dt)
			elif d>2.65 and (connu or etat=="rode"):
				vit=1.55 if nez else 3.9 if d>19. else 1.85
				aller(c,dt)
			elif etat=="rode":
				passer("secoue" if sens.hasard.randf()<.22 else "cherche",sens.hasard.randf_range(8.,16.))
				if etat=="secoue": suite_etat="cherche"; t=1.85
				repere=global_position
			else:
				var station := repere+Vector3.BACK.rotated(Vector3.UP,t*.54)*4.3
				regard=station+Vector3.UP
				vit=1.65
				aller(station,dt)
			if t<=0.: passer("fuit",8.)
		"guette","avertit":
			veut_leve=1.
			tourner_vers(c,dt)
			if etat=="guette" and sens.vision and d>8.5 and sens.pression<.3: vit=2.7; aller(c,dt,1.6)
			if etat=="avertit" and sens.vision and sens.dernier_id!=prevenu:
				passer("guette",2.5)
			elif not sens.vision and (sens.age>1.3 or t<0.): passer("cherche",12.); repere=c
			elif etat=="guette" and sens.vision and d>11. and d<42. and approches<4 and not sens.feu and _choisir_tronc(c,d-3.,true):
				approches+=1 # tant qu'il reste des arbres entre eux, il préfère se rapprocher sans se montrer
				passer("cache",14.)
			elif etat=="guette" and sens.vision and t<=0. and is_instance_valid(cible) and _entoure(cible)>=1 and corps3d.hasard.randf()<.62: _diviser(c)
			elif etat=="guette" and sens.vision and t<=0.:
				partie.cri("appel",global_position)
				passer("avertit",1.24+minf(.68,sens.coups*.15))
			elif etat=="avertit" and t<=0. and sens.vision: passer("charge",sens.hasard.randf_range(6.,10.))
		"charge":
			if sens.vision and prevenu!=0 and sens.dernier_id!=prevenu:
				prevenu=sens.dernier_id
				if d<7.: # quelqu'un se jette devant lui : il l'évite en courant et revient
					passer("arc",2.4)
					return
			if not sens.vision and sens.age>1.5: passer("cherche",10.); repere=c; return
			var devant := global_basis.z.normalized().dot(((c-global_position)*Vector3(1,0,1)).normalized())
			if v>4. and (devant<-.05 and d<7. and d>1.2 or frappe>.4 and d<3.2): # dépassé : il ne pivote pas sur place, il va reprendre son élan plus loin
				passer("perce",2.4)
				return
			vit=6.4 if a_deux else 7.1
			veut_leve=1. if a_deux else 0.
			ouv=minf(1.,ouv+dt*2.)
			aller(_viser_selon_plan(c,d,dt),dt,lerpf(3.8,2.5,smoothstep(3.,6.5,v)))
			if etat!="charge": return
			if sens.vision and d<2.5 and frappe<=0. and is_instance_valid(cible) and _empoigner_vivant(cible): return
			if sens.vision and d<2.6 and frappe<=0. and is_instance_valid(cible):
				angle_de_frappe=global_basis.z.normalized()
				victime=cible
				frappe=2.7
				coup_passe=false
				passer("frappe",1.1)
			elif t<0.: passer("rode",21.)
		"frappe":
			veut_leve=1. if t>.42 else 0.
			if t>.42: leve=maxf(leve,.48)
			if is_instance_valid(victime): # il ne s'arrête pas pour frapper : le coup part dans la foulée
				var loin_ := global_position.distance_to(victime.global_position)
				if t>.46:
					vit=clampf((loin_-1.45)*3.2,0.,5.)*2.2
					tourner_vers(victime.global_position,dt,2.6)
				elif entree.piece=="":
					if large.distance_to(global_position)>18. or not coup_passe: _prendre_le_large("perce")
					coup_passe=true
					vit=6.
					aller(large,dt,3.6)
			coup=clampf(1.-t/1.1,0.,1.)
			if t<.46 and frappe>1.8:
				frappe=1.7
				if sens.contact(partie,victime,global_position,angle_de_frappe):
					partie.blesser_joueur(victime,38.)
					_lecon(1.4)
					partie.cri("bete_cri",global_position)
					if partie.arg.has("essai") and victime.invul<1.: print("WENDIGO impact après ",tactique,", indice ",derniere_alerte,", annonce 1,24 s minimum, armé 0,64 s")
			if t<=0.:
				if entree.piece!="": passer("dedans",5.2)
				elif sens.vision: passer("perce",sens.hasard.randf_range(2.8,4.2))
				else: passer("fuit",9.)
		"tourne":
			var foyer := partie.pres_du_feu(retraite,7.)
			# Après le second refus, garder le feu en vue et attendre son extinction.
			if sens.repousses>=2 and foyer:
				regard=retraite+Vector3.UP
				tourner_vers(retraite,dt)
				if global_position.distance_to(retraite)<10.:
					vit=2.8
					aller(global_position+(global_position-retraite).normalized()*6.,dt)
				if sens.vision and not sens.feu and not sens.protege: passer("guette",3.)
				return
			var a := atan2(global_position.x-retraite.x,global_position.z-retraite.z)+.48
			vit=2.3
			aller(retraite+Vector3(sin(a),0.,cos(a))*13.,dt)
			if sens.vision and not sens.protege and not sens.feu: passer("guette",2.4)
			elif t<0.: passer("fuit",9.)
		"embuscade":
			if global_position.distance_to(ancre)>8.:
				vit=3.5
				aller(ancre,dt)
			else: tourner_vers(c,dt)
			if sens.vision and d<16. and d>9. and _choisir_tronc(c,d-2.,true): passer("cache",12.)
			elif sens.vision and d<16.: passer("guette",2.8)
			elif t<0.: passer("rode",30.)
		"imite","rabat": _suivre_harde(c,d,dt)
		"flaire":
			if sens.dernier_lieu.is_finite(): tourner_vers(sens.dernier_lieu,dt,.35)
			if sens.vision and d<11.: passer("guette",1.2)
			elif t<=0.:
				repere=c
				passer(suite_etat,sens.hasard.randf_range(16.,30.))
		"secoue":
			if t<=0. or sens.vision: passer(suite_etat,sens.hasard.randf_range(12.,24.))
		"marque": _marquer(dt)
		"cache","epie": _epier(c,d,dt)
		"saute": _sauter(c,dt)
		"grimpe": _grimper(c,d,dt)
		"devore":
			if appat.is_empty() or t<=0. or (sens.vision and d<11.): passer("rode",24.)
			else:
				regard=appat.pos
				if global_position.distance_to(appat.pos)>2.:
					vit=4.1
					aller(appat.pos,dt)
				else:
					passer("depece",4.35)
					partie.rpc_tous("_son",["bete_mange",global_position,-6.])
		"depece":
			if appat.is_empty() or (sens.vision and d<9.): passer("rode",21.)
			else:
				regard=appat.pos
				tourner_vers(regard,dt,1.95)
				ouv=.22+.58*pow(sin(t*4.4),2.)
				if t<=0.: _repas()
		"fuit":
			if elan_fuite: # il prend le large sur sa lancée, puis seulement s'éloigne
				vit=7.2
				regard=large+Vector3.UP
				aller(large,dt,3.2)
				if global_position.distance_to(large)<4. or t<=0.: elan_fuite=false
				return
			if but==Vector3.ZERO or global_position.distance_to(but)<3.:
				var a := atan2(global_position.x-c.x,global_position.z-c.z)+sens.hasard.randf_range(-.72,.72)
				but=global_position+Vector3(sin(a),0.,cos(a))*86.
				but.x=clampf(but.x,-198.,198.)
				but.z=clampf(but.z,-198.,198.)
			vit=6.9
			regard=but+Vector3.UP
			aller(but,dt,3.)
			if t<=0. and _cache(global_position):
				calme=sens.hasard.randf_range(33.,69.)*(1. if vie>90. else 1.6)
				passer("absent",8.)
			elif t< -8.: but=Vector3.ZERO; t=3.

func _suivre_harde(c: Vector3,d: float,dt: float) -> void:
	if not is_instance_valid(harde) or harde.mort or t<=0.:
		passer("rode",32.)
		return
	var o := harde.global_position
	var direction := Vector3(o.x-c.x,0.,o.z-c.z).normalized()
	var ecart := global_position.distance_to(o)
	if etat=="imite":
		# La silhouette à quatre pattes prend le pas d'une vraie biche.
		regard=o+Vector3.UP*(.59+.42*sin(partie.vivants.horloge*2.6))
		if ecart>4.5:
			vit=3.45 if ecart>12. else clampf(harde.v+.55,.95,3.2)
			aller(o-direction*1.35,dt)
		else: tourner_vers(o+harde.global_basis.z*6.,dt,.9)
		if sens.vision and d<15.: passer("guette",2.3)
	else:
		# Rejoindre le côté opposé à la dernière piste, puis pousser la harde.
		var ligne := (global_position-o).normalized().dot(direction)
		var approche := o+direction*19.
		if ligne<.36:
			var cote := direction.cross(Vector3.UP)
			if (global_position-o).dot(cote)<0.: cote=-cote
			approche=o+cote*21.+direction*6.
		vit=4.8
		if ligne>.67 and ecart<24.:
			approche=o
			vit=6.
			if ecart<17.5:
				harde.signaler(global_position,true)
				partie.cri("bete_cri",global_position)
				passer("rode",29.)
		aller(approche,dt)

func _choisir_tronc(c: Vector3, portee: float, derriere: bool) -> bool:
	# Derrière : le tronc doit passer entre lui et sa proie. Sinon, juste un arbre à marquer.
	cache={}
	var note := INF
	for a in partie.troncs(global_position if derriere else c,minf(portee,17.)):
		if a.z<.13: continue
		var pied := Vector3(a.x,sol(a.x,a.y),a.y)
		var vers := Vector3(pied.x-c.x,0.,pied.z-c.z) if derriere else Vector3(global_position.x-pied.x,0.,global_position.z-pied.z)
		var loin := vers.length()
		if derriere and (loin<8.5 or loin>36.): continue
		var place: Vector3=pied+vers.normalized()*(a.z+(.52 if derriere else 1.25))
		place.y=sol(place.x,place.z)
		if partie.monde.interdit(place.x,place.z,.6) or partie.monde.pente(place.x,place.z)>.55 or partie.troncs(place,.7).size()>1: continue
		if derriere and cache.get("pied",Vector3.INF)==pied: continue
		if derriere and arbre.is_finite() and etat=="epie" and pied.distance_to(arbre)<2.: continue
		var n: float = global_position.distance_to(place)*.8+(absf(loin-15.)*.45 if derriere else 0.)-a.z*9.
		if v>2.5: n+=(1.-global_basis.z.normalized().dot((place-global_position).normalized()))*v*1.5
		if n<note:
			note=n
			cache={pied=pied,rayon=a.z,place=place}
	return not cache.is_empty()

func _epier(c: Vector3, d: float, dt: float) -> void:
	# D'arbre en arbre. On ne le voit bouger que si on regarde au bon moment.
	if cache.is_empty(): passer("rode",20.); return
	if etat=="cache":
		var place: Vector3=cache.place
		var reste := Vector2(place.x-global_position.x,place.z-global_position.z).length()
		if t<=0. or (sens.vision and d<6.): passer("guette",2.); return
		if reste>.55:
			vit=4.6 if reste>6. else 1.9
			aller(place,dt,3.6)
			return
		arbre=cache.pied
		rayon_tronc=cache.rayon
		cote=1. if sens.hasard.randf()<.5 else -1.
		passer("epie",sens.hasard.randf_range(9.,19.))
		var bas_: bool=corps3d.guet_bas!=(corps3d.hasard.randf()<.72) # il change presque toujours de hauteur
		corps3d.faire(("epieb" if bas_ else "epie")+"_entre"+("" if cote>0. else "_d"),.4)
		return
	veut_leve=1.
	leve=move_toward(leve,1.,dt)
	v=0.
	var place: Vector3=cache.place
	global_position.x=lerpf(global_position.x,place.x,1.-exp(-dt*4.))
	global_position.z=lerpf(global_position.z,place.z,1.-exp(-dt*4.))
	tourner_vers(arbre,dt,4.)
	var vu := sens.pression>.3
	if vu or d<7.5 or t<=0.:
		corps3d.faire(("epieb" if corps3d.guet_bas else "epie")+"_sort"+("" if cote>0. else "_d"),.12)
		if d<7.5:
			partie.cri("bete_grogne" if sens.hasard.randf()<.5 else "bete_cri",global_position)
			passer("avertit",1.24)
			prevenu=sens.dernier_id
		elif approches<4 and _choisir_tronc(c,maxf(8.,d-2.),true):
			approches+=1
			passer("cache",14.)
		else:
			approches=0
			passer("fuit" if vu else "guette",7. if vu else 3.)

func _marquer(dt: float) -> void:
	if cache.is_empty() or t<=0. or (sens.vision and _distance_au_dernier<20.): passer("rode",22.); return
	var place: Vector3=cache.place
	if not cache.has("fait"):
		if Vector2(place.x-global_position.x,place.z-global_position.z).length()>.4:
			vit=1.7
			aller(place,dt,3.2)
			return
		arbre=cache.pied
		rayon_tronc=cache.rayon
		var debout_: bool=corps3d.debout()
		if debout_: corps3d.faire(corps3d.varier("gratte"),.3)
		else: corps3d.enchainer([["dresse",.18,1.35],[corps3d.varier("gratte"),.25,1.]])
		cache.fait=true
		t=3.05+(0. if debout_ else 1.)
		prochaine_griffe=0.
	veut_leve=1.
	leve=move_toward(leve,1.,dt*2.)
	tourner_vers(arbre,dt,4.)
	if t<1.9 and prochaine_griffe<=0.: _griffer(true); prochaine_griffe=30.
	if t<=.1: passer("rode",24.)

func _grimper(c: Vector3, d: float, dt: float) -> void:
	if not perchoir.is_finite() or t<=0. or gene>1.3:
		passer("rode",27.)
		return
	if hauteur<.01 and Vector2(global_position.x-perchoir.x,global_position.z-perchoir.z).length()>.57:
		vit=3.55
		aller(perchoir,dt)
		return
	veut_leve=1.
	tourner_vers(arbre,dt,4.)
	if leve>.75:
		if hauteur==0.:
			_griffer(true)
			cime=sens.hasard.randf_range(3.2,5.4)
		# Il monte par tractions, avec un temps d'arrêt à chaque prise.
		var elan := .55+.75*maxf(0.,sin(t*5.4))
		var avant := hauteur
		hauteur=move_toward(hauteur,cime,dt*1.5*elan)
		vitesse_montee=(hauteur-avant)/maxf(dt,.001)
		var face := Vector3(global_position.x-arbre.x,0.,global_position.z-arbre.z).normalized()
		if hauteur>cime-.1 and sens.dernier_lieu.is_finite():
			# Tourner autour du tronc jusqu'à avoir la proie par-dessus l'épaule gauche.
			var veut := atan2(c.x-arbre.x,c.z-arbre.z)+PI-1.85
			var ecart := wrapf(veut-atan2(-face.x,-face.z),-PI,PI)
			if absf(ecart)>.25:
				face=face.rotated(Vector3.UP,signf(ecart)*dt*.5)
				vitesse_montee=.35
		global_position.x=lerpf(global_position.x,arbre.x+face.x*(rayon_tronc+.50),1.-exp(-dt*7.))
		global_position.z=lerpf(global_position.z,arbre.z+face.z*(rayon_tronc+.50),1.-exp(-dt*7.))
	regard=c+Vector3.UP
	if sens.vision and d<10.5 and hauteur>2.2: _lacher(c)

func _lacher(c: Vector3) -> void:
	var vers := Vector3(c.x-arbre.x,0.,c.z-arbre.z)
	var but_ := arbre+vers.normalized()*clampf(vers.length()-3.2,1.6,5.)
	if partie.monde.interdit(but_.x,but_.z,.5) or not partie.troncs(but_,1.15).is_empty(): passer("guette",3.); return
	but_.y=sol(but_.x,but_.z)
	var chute: float=maxf(.5,sqrt(2.*maxf(.4,hauteur)/9.8)+.12)
	vol={de=global_position,a=but_,duree=chute,t=0.}
	passer("saute",chute+1.15)
	corps3d.faire("bond",.12)
	corps3d.rythme=.42/chute
	corps3d.fin_geste=chute+1.15

func _sauter(c: Vector3, dt: float) -> void:
	if vol.is_empty(): passer("guette",2.); return
	var u0: float=vol.t/vol.duree
	vol.t+=dt
	var u: float=minf(1.,vol.t/vol.duree)
	var o: Vector3=(vol.de as Vector3).lerp(vol.a,u)
	o.y=lerpf(vol.de.y,vol.a.y,u*u)+.9*u*(1.-u)
	leve=move_toward(leve,.1,dt*2.5)
	v=0.
	hauteur=0.
	global_position=o
	tourner_vers(c,dt,7.)
	if u0<1. and u>=1.:
		en_l_air=false
		corps3d.rythme=1.
		partie.rpc_tous("_son",[Sons.ou("bete_bond","choc_mou"),global_position,3.])
		partie.rpc_tous("_son",["bete_grogne",global_position,2.])
		partie.neige.kick(global_position+Vector3.UP*.2,Vector3.UP*4.,40)
	if t<=0.:
		vol={}
		passer("avertit" if sens.vision else "guette",1.24)
		prevenu=sens.dernier_id

# ---------- S'adapter au lieu et au nombre
func milieu(o: Vector3) -> String: # ce que l'endroit permet
	if Vector2(o.x-95.,o.z-103.).length()<5.: return "glace"
	if not partie.lieux.libre(o.x,o.z,7.): return "maison"
	if partie.troncs(o,7.).size()>=5: return "bois"
	if partie.monde.neige(o.x,o.z)>.24: return "poudreuse"
	return "ouvert"

func _entoure(j: Joueur, r := 8.) -> int: # combien de copains tout près
	var n := 0
	for x: Joueur in partie.debout(): if x!=j and x.global_position.distance_to(j.global_position)<r: n+=1
	return n

func _empoigner_vivant(j: Joueur) -> bool:
	# Le geste dépend de la victime, de ceux qui l'entourent et de ce qu'il y a autour.
	if griffes_seules or not j.vivant() or entree.piece!="" or partie.lieux.dedans(j.global_position)!="" or absf(j.global_position.y-global_position.y)>.9: return false
	if partie.pres_du_feu(j.global_position,7.) or partie.veille.caches.has(j.id) or not partie.vue(global_position+Vector3.UP*1.25,j.global_position+Vector3.UP): return false
	var h: RandomNumberGenerator = corps3d.hasard
	var amis := _entoure(j,14.)
	var seul := partie.joueurs.size()==1
	var manque: bool = partie.prises.manque.has(j.id)
	var choix := ""
	if j.vie<42.: choix=("ecartele" if h.randf()<.6 else "croque") if seul or amis<=1 else "fracasse"
	elif amis>=2: choix="fracasse" if h.randf()<.40 else "empoigne" if h.randf()<.6 else ""     # entouré : il jette et repart, pas le temps de finir
	elif amis==1: choix="arrache" if h.randf()<.36 and not manque else "fracasse" if h.randf()<.5 else "empoigne"
	else: choix="arrache" if h.randf()<.34 and not manque else "fracasse" if h.randf()<.4 else "empoigne" if h.randf()<.75 else ""
	if choix=="": return false
	frappe=3.4
	_lecon(1.4)
	return partie.prises.saisir(choix,j,_cote_du_jet(j))

func _cote_du_jet(j: Joueur) -> float:
	# Un arbre, une falaise, un copain : il jette là où ça fait le plus mal.
	var o := j.global_position
	var note := {1.:0.,-1.:0.}
	for s: float in [1.,-1.]:
		var d := -global_basis.x.normalized()*s
		for a in partie.troncs(o,6.):
			var v_ := Vector3(a.x-o.x,0.,a.y-o.z)
			if v_.length()>1. and v_.normalized().dot(d)>.9: note[s]+=2.2
		for x: Joueur in partie.debout():
			var v_ := x.global_position-o
			if x!=j and v_.length()<7. and v_.normalized().dot(d)>.85: note[s]+=3.
		var bas_ := partie.monde.sol(o.x,o.z)-partie.monde.sol(o.x+d.x*6.,o.z+d.z*6.)
		note[s]+=clampf(bas_*.5,-1.,3.)+corps3d.hasard.randf()*.8
	return 1. if note[1.]>note[-1.] else -1.

# ---------- Il ne s'arrête pas devant sa proie : il la traverse, il l'enveloppe, il revient par ailleurs
var large := Vector3.ZERO
var refus := 0
var coup_passe := false
var elan_fuite := false
var _tour := 0
func _prendre_le_large(e: String) -> void:
	var h: RandomNumberGenerator = corps3d.hasard
	var c: Vector3=sens.dernier_lieu if sens.dernier_lieu.is_finite() else global_position+global_basis.z*4.
	var axe := global_basis.z.normalized()
	var vers := (c-global_position)*Vector3(1,0,1)
	cote_plan=signf(axe.cross(vers.normalized()).y+h.randf_range(-.05,.05))*(-1. if vers.length()>2.4 else 1.)
	if e=="arc": cote_plan=1. if vers.normalized().cross(Vector3.UP).dot(axe)>=0. else -1.
	var mieux := -INF
	for i in 9: # devant lui d'abord, là où il y a la place et de quoi disparaître
		var d := axe.rotated(Vector3.UP,(i-4)*.26)
		var o := global_position+d*16.
		if maxf(absf(o.x),absf(o.z))>195.: continue
		var n := -absf(i-4)*.35+minf(5.,partie.troncs(o,7.).size())*.5-absf(sol(o.x,o.z)-global_position.y)*.25
		if partie.monde.interdit(o.x,o.z,1.): n-=3.
		if not partie.monde.passage(global_position,global_position+d*6.,.5): n-=4.
		if vers.length()<9. and d.dot(vers.normalized())>.86 and vers.length()>1.: n-=1.2
		if n>mieux:
			mieux=n
			large=o
	large.y=sol(large.x,large.z)

func _filer(dt: float) -> void:
	var connu := sens.dernier_lieu.is_finite()
	var c: Vector3=sens.dernier_lieu if connu else ancre
	var d := global_position.distance_to(c)
	regard=c+Vector3.UP*1.3
	veut_leve=0.
	ouv=move_toward(ouv,.35,dt*1.4)
	if etat=="perce":
		vit=7.2
		aller(large,dt,3.4)
		if t<=0. or global_position.distance_to(large)<3.:
			_tour+=1
			if d>9. and connu and _tour%2==0 and _choisir_tronc(c,d,true): passer("cache",15.)
			elif connu and sens.age<6.: passer("arc",sens.hasard.randf_range(2.2,4.4))
			else: passer("cherche",14.); repere=c
		return
	# En arc de cercle, sans jamais se présenter de face ni ralentir.
	var r := (global_position-c)*Vector3(1,0,1)
	var tang := r.normalized().cross(Vector3.UP)*-cote_plan
	var rayon := 11.5
	var but_ := c+(r.normalized()*rayon+tang*7.).normalized()*rayon+tang*2.
	if partie.monde.interdit(but_.x,but_.z,.8) or not partie.monde.passage(global_position,global_position+tang*3.5,.45): # la place manque : c'est par là qu'il attaque
		if gene>1. or frappe>1.: passer("perce",2.6); return
		t=minf(t,.0)
	vit=6.2
	aller(but_,dt,3.2)
	if t<=0. and (gene<1. and frappe<=.6 or t<-3.):
		if sens.vision or sens.age<2.5:
			prevenu=sens.dernier_id
			passer("charge",sens.hasard.randf_range(6.,9.))
			prevenu=sens.dernier_id
		else: passer("cherche",12.); repere=c

func _rafler(dt: float) -> void: # quelqu'un est à terre et personne ne veille sur lui : il l'emporte
	if not is_instance_valid(victime) or victime.terre<=0. or victime.mort or _entoure(victime,5.)>0 or t<=0.:
		passer("fuit",7.)
		return
	regard=victime.global_position
	var d := global_position.distance_to(victime.global_position)
	if d>1.5:
		vit=5.4 if d>7. else 2.4
		veut_leve=0. if d>4. else 1.
		aller(victime.global_position,dt,3.4)
	else:
		veut_leve=1.
		if leve>.7: partie.prises.saisir("traine",victime)

func _convoiter() -> bool:
	if partie.joueurs.size()<2: return false
	for j: Joueur in partie.joueurs.values():
		if j.terre>0. and not j.mort and not Grottes.dans(j.global_position) and partie.lieux.dedans(j.global_position)=="" and j.global_position.distance_to(global_position)<34. and _entoure(j,7.)==0:
			victime=j
			passer("rafle",16.)
			return true
	return false

func _diviser(c: Vector3) -> void:
	# Ils sont groupés : il appelle d'un côté avec une voix connue, et attend de l'autre que l'un d'eux y aille.
	var h: RandomNumberGenerator = corps3d.hasard
	var cote_ := 1. if h.randf()<.5 else -1.
	var ou := c+(c-global_position).normalized().rotated(Vector3.UP,1.3*cote_)*h.randf_range(20.,28.)
	ou.y=sol(ou.x,ou.z)+1.5
	partie.leurre(ou)
	approches=0
	if _choisir_tronc(c,global_position.distance_to(c),true): passer("cache",16.)
	else: passer("rode",22.)
	delai_enfoui=minf(delai_enfoui,8.)

func provoquer(j: Joueur) -> void: # une boule de neige en pleine tête
	if not j or etat in ["mort","prise","fenetre","dedans","grotte"]: return
	sens._prendre(j.global_position,"bruit",j.id)
	if etat in ["epie","cache","rode","cherche","guette","embuscade"] and hauteur<.01: passer("avertit",1.24)

# ---------- L'imprévu
func _planifier() -> void:
	var h: RandomNumberGenerator = corps3d.hasard
	var total := 0.
	var lieu_ := {bois={zigzag=1.7,revers=1.7,bond=.6},poudreuse={bond=2.2,zigzag=.8},maison={feinte=1.8,revers=1.5},ouvert={zigzag=1.5,bond=1.4,droit=.5},glace={droit=1.8,bond=.2,zigzag=.3}}
	var ici: Dictionary=lieu_[milieu(global_position)]
	var poids_ := {}
	for k in PLANS: poids_[k]=float(savoir[k])*float(ici.get(k,1.))
	for k in PLANS: total+=0. if k==plan else float(poids_[k])
	var x := h.randf()*total
	for k in PLANS:
		if k==plan: continue
		x-=float(poids_[k])
		if x<=0.:
			plan=k
			break
	if plan_force!="": plan=plan_force
	plan_t=0.
	cote_plan=1. if h.randf()<.5 else -1.
	if plan!="droit": a_deux=false
	if plan=="revers" and is_instance_valid(cible):
		# Un craquement d'un côté, lui de l'autre.
		var leurre: Vector3=cible.global_position+(cible.global_position-global_position).normalized().rotated(Vector3.UP,.5*cote_plan)*9.
		partie.cri("branche",leurre+Vector3.UP)

func _lecon(k: float) -> void:
	if savoir.has(plan): savoir[plan]=clampf(float(savoir[plan])*k,.2,4.)

func _viser_selon_plan(c: Vector3, d: float, _dt: float) -> Vector3:
	var h: RandomNumberGenerator = corps3d.hasard
	var vers := Vector3(c.x-global_position.x,0.,c.z-global_position.z).normalized()
	var flanc := vers.cross(Vector3.UP)*cote_plan
	match plan:
		"zigzag":
			if d>5. and plan_t>1.05+.5*h.randf():
				plan_t=0.
				cote_plan=-cote_plan
			return c+flanc*minf(5.,d*.45)*smoothstep(3.,8.,d)
		"feinte":
			if d<8.5 and plan_t<20.: # il coupe au dernier moment, contourne, et revient
				plan_t=20.
				partie.cri("bete_grogne",global_position)
			if plan_t>=20. and plan_t<21.7: return global_position+(flanc*1.5-vers*.35)*6.
			if plan_t>=21.7: plan="bond" if h.randf()<.6 else "droit"
			return c
		"revers":
			if is_instance_valid(cible) and plan_t<4.2:
				var dos: Vector3=cible.global_basis.z.normalized()
				if dos.dot(-vers)<.45: return c+dos*4.5+flanc*lerpf(1.,6.,clampf((d-3.)/8.,0.,1.))
			return c
	if sens.vision and d>4. and d<(8.2 if plan=="bond" else 5.6) and frappe<=0. and global_basis.z.dot(vers)>.95 and leve<.2 and v>2.5 and (plan=="bond" or h.randf()<.02):
		_plonger(c)
	return c

func _libre_a(o: Vector3) -> bool:
	return partie.monde.passage(global_position,o,.40,.43 if v<4. else .78) and not partie.monde.interdit(o.x,o.z,.45) and partie.troncs(o,.65).is_empty() and absf(sol(o.x,o.z)-global_position.y)<(1.1 if v<4. else 2.4)

func _esquiver(c_: float, retour: String) -> bool:
	for s in [c_,-c_]:
		var fin := global_position+global_basis.x.normalized()*float(s)*2.3+global_basis.z.normalized()*(.5+.42*clampf(v,0.,7.) if retour=="charge" else .5)
		if not _libre_a(fin): continue
		fin.y=sol(fin.x,fin.z)
		vol={de=global_position,a=fin,t=0.,v=v,axe=global_basis.z.normalized()*clampf(v*.8,.6,6.),lat=global_basis.x.normalized()*float(s)*2.3}
		apres=retour
		delai_esquive=corps3d.hasard.randf_range(2.,4.2)
		esquives+=1
		etat="esquive"
		t=.68
		corps3d.faire("esquive" if s>0. else "esquive_d",.10)
		partie.rpc_tous("_son",["bete_souffle",global_position,1.])
		return true
	return false

func _plonger(c: Vector3) -> void:
	var vers := Vector3(c.x-global_position.x,0.,c.z-global_position.z)
	var fin := global_position+vers.normalized()*maxf(1.5,vers.length()-1.15)
	if not _libre_a(fin): return
	fin.y=sol(fin.x,fin.z)
	victime=cible
	vol={de=global_position,a=fin,t=0.,touche=false}
	etat="plonge"
	t=1.12
	frappe=2.4
	corps3d.faire("plonge",.10)
	partie.cri("bete_cri",global_position)

func _flairer_le_fusil(dt: float) -> bool:
	# On le met en joue : il le sent. Plus on lui a tiré dessus, plus il réagit vite.
	if etat not in ["charge","guette","avertit","cherche","rode","tourne"] or hauteur>.01 or corps3d.geste in ["dresse","baisse"]: return false
	var menace: Joueur=null
	for j: Joueur in partie.joueurs.values():
		if not j.vivant(): continue
		var arme: String=j.armes.cour if j.local else j.arme_vue
		if arme!="fusil" or j.local and j.cartouches<=0: continue
		var vers := global_position+Vector3.UP*1.1-j.tete.global_position
		if vers.length()>30.: continue
		var axe := Vector3(-sin(j.rotation.y)*cos(j.pitch),sin(j.pitch),-cos(j.rotation.y)*cos(j.pitch))
		if axe.dot(vers.normalized())>cos(.05+.55/maxf(2.,vers.length())) and partie.vue(j.tete.global_position,global_position+Vector3.UP*1.2): menace=j; break
	if not menace: # le canon le perd un instant : il sait encore qu'on le cherche
		_hors_mire+=dt
		if _hors_mire>.7: reflexe=-1.
		return false
	_hors_mire=0.
	var h: RandomNumberGenerator = corps3d.hasard
	if reflexe<0.: reflexe=h.randf_range(.16,.45)*lerpf(1.,.55,clampf(sens.coups/6.,0.,1.))
	reflexe-=dt
	if reflexe>0.: return false
	reflexe=h.randf_range(.4,1.)
	if delai_esquive>0.: return false
	if h.randf()>clampf(.78+.05*sens.coups,.78,.95): return false
	var d := global_position.distance_to(menace.global_position)
	if leve>.4 or d<9. and etat!="charge" and h.randf()<.45:
		if d>13. and _choisir_tronc(menace.global_position,d,true): # assez loin : derrière un arbre
			passer("cache",12.)
			return true
		passer("arc",h.randf_range(2.4,4.))
		return true
	return _esquiver(1. if h.randf()<.5 else -1.,etat if etat!="avertit" else "charge")

func _chasser_une_bete() -> bool: # il n'a senti personne : il se nourrit
	var pres := 58.
	proie=null
	for b in partie.betes:
		if b.mort or b.repos or b.espece not in ["cerf","sanglier","renard"]: continue
		var d := b.global_position.distance_to(global_position)
		if d<pres and d>4.:
			pres=d
			proie=b
	if not proie: return false
	passer("proie",13.)
	return true

func _traquer(dt: float) -> void:
	if not is_instance_valid(proie) or proie.mort or t<=0. or sens.vision and _distance_au_dernier<18.:
		passer("rode",24.)
		return
	regard=proie.global_position+Vector3.UP*.6
	var d := global_position.distance_to(proie.global_position)
	if d>26.: vit=2.2 # d'abord à pas de loup
	else: vit=9.4
	ouv=move_toward(ouv,.9 if d<8. else .2,dt*2.)
	aller(proie.global_position+proie.global_basis.z.normalized()*proie.v*minf(.5,d*.04),dt,5.)
	if d<2.3:
		corps3d.faire(corps3d.varier("frappe"),.08,1.5)
		var dir := (proie.global_position-global_position).normalized()
		partie.rpc_tous("_son",["bete_mange",global_position,2.])
		partie.rpc_tous("_egorger",[proie.global_position+Vector3.UP*.7,dir])
		proie.toucher(9999.,dir,proie.global_position+Vector3.UP*.6)
		var i := partie.betes.find(proie)
		for x in partie.vivants.viandes: if x.bete==i: appat=x
		dernier_repas=partie.vivants.horloge
		if appat.is_empty(): passer("guette",3.)
		else: passer("devore",32.)

func _s_enfouir(c: Vector3) -> bool:
	# Dans une neige profonde, hors de vue, sur le chemin probable : il s'y couche et attend.
	delai_enfoui=corps3d.hasard.randf_range(12.,30.)
	var vers := Vector3(c.x-global_position.x,0.,c.z-global_position.z)
	if vers.length()>34. or partie.monde.neige(global_position.x,global_position.z)<.24 or _regarde(): return false
	if partie.monde.pente(global_position.x,global_position.z)>.4 or corps3d.hasard.randf()<.35: return false
	delai_enfoui=150.
	etat="enfoui"
	t=corps3d.hasard.randf_range(35.,75.)
	v=0.
	return true

func _regarde() -> bool: # quelqu'un l'a dans les yeux
	for j: Joueur in partie.debout():
		var v_ := global_position+Vector3.UP-j.tete.global_position
		if v_.length()<8. or (-j.global_basis.z).dot(v_.normalized())>.25 and partie.vue(j.tete.global_position,global_position+Vector3.UP): return true
	return false

func _jaillir() -> void:
	etat="jaillit"
	t=1.4
	vol={t=0.,touche=false}
	leve=1.
	corps3d.faire("jaillit",.05)
	partie.cri("bete_cri",global_position)
	partie.rpc_tous("_gerbe_neige",[global_position])

func _surprendre(dt: float) -> void:
	vit=0.
	ouv=move_toward(ouv,.9 if etat in ["plonge","jaillit"] else .2,dt*3.)
	if is_instance_valid(cible): regard=cible.global_position+Vector3.UP*1.4
	match etat:
		"recule":
			veut_leve=0.
			if sens.dernier_lieu.is_finite(): tourner_vers(sens.dernier_lieu,dt,2.4)
			vit=-1.75
			var derriere := global_position-global_basis.z.normalized()*1.1
			if t<=0. or not _libre_a(derriere): passer(apres,sens.hasard.randf_range(5.,9.) if apres=="charge" else 2.)
		"enfoui":
			if gene>2.6: gene=0.
			if corps3d.enfonce>.5:
				for j: Joueur in partie.debout():
					# On marche sur lui. Rien ne jaillit : une main sort, c'est tout.
					if j.global_position.distance_to(global_position)<2.7 and not partie.pres_du_feu(j.global_position,7.) and partie.monde.neige(j.global_position.x,j.global_position.z)>.10:
						victime=j
						if partie.prises.saisir("neige",j): return
			if t<=0.:
				suite_etat="rode"
				passer("secoue",1.85)
		"jaillit":
			veut_leve=1.
			if vol.t>=.36 and not vol.touche:
				vol.touche=true
				if sens.contact(partie,victime,global_position,global_basis.z.normalized()):
					partie.blesser_joueur(victime,24.)
					partie.cri("chair",global_position)
			if t<=0.: passer("charge" if sens.vision and corps3d.hasard.randf()<.5 else "guette",4.); prevenu=sens.dernier_id
		"plonge":
			veut_leve=0.
			if vol.t>=.66 and not vol.touche:
				vol.touche=true
				partie.rpc_tous("_son",[Sons.ou("bete_bond","choc_mou"),global_position,3.])
				partie.neige.kick(global_position+global_basis.z*1.1+Vector3.UP*.2,Vector3.UP*3.4,34)
				if sens.contact(partie,victime,global_position,global_basis.z.normalized()):
					partie.blesser_joueur(victime,34.)
					_lecon(1.4)
				else: _lecon(.85)
			if t<=0.: passer("charge" if sens.vision and corps3d.hasard.randf()<.4 else "guette" if sens.vision else "cherche",6.)
		"esquive":
			veut_leve=0.
			if sens.dernier_lieu.is_finite() and vol.t>.45: tourner_vers(sens.dernier_lieu,dt,3.)
			if t<=0.:
				if apres=="charge":
					etat="charge"
					t=6.
					v=clampf(float(vol.get("v",5.)),4.5,7.)
				else: passer(apres,2.2)

func _elancer(dt: float) -> void: # déplacements portés par le geste lui-même
	if vol.is_empty(): return
	vol.t+=dt
	var u := 0.
	var arc := 0.
	if etat=="esquive": u=0.
	elif etat=="plonge":
		u=clampf((float(vol.t)-.24)/.44,0.,1.)
		arc=1.5*u*(1.-u)
	if etat in ["esquive","plonge"]:
		var o: Vector3=(vol.de as Vector3).lerp(vol.a,u)
		if etat=="esquive": # la course continue, seul le côté change
			var tt := minf(float(vol.t),.62)
			o=(vol.de as Vector3)+(vol.axe as Vector3)*float(vol.t)*(1.-.18*tt)+(vol.lat as Vector3)*smoothstep(0.,.62,tt)
			o=_poser_pas(o,global_position)
		o.y=lerpf(global_position.y-float(vol.get("arc",0.)),sol(o.x,o.z),1.-exp(-dt*14.))+arc
		vol["arc"]=arc
		global_position=o
		v=0. if etat=="plonge" else float(vol.get("v",0.))

func tourner_vers(c: Vector3, dt: float, k := 2.4) -> void:
	var cap := atan2(c.x - global_position.x, c.z - global_position.z)
	if etat in ["fenetre","sort","ressort","dedans","epie","marque","grimpe","saute"] or dt>.05:
		rotation.y = rotate_toward(rotation.y, cap, dt * k)
		return
	# Le corps prend de la vitesse, puis ralentit avant d'arriver en face.
	var e := angle_difference(rotation.y, cap)
	tourne_v = move_toward(tourne_v, clampf(e * 5.5, -k, k), dt * 13.)
	rotation.y += clampf(tourne_v * dt, -absf(e) - .002, absf(e) + .002)
	tourne_n = 2
var _cap := Vector3.ZERO
func _voie(o: Vector3, d: Vector3, loin: float) -> Vector3:
	# Tout l'éventail devant lui, noté d'un coup. Il garde sa ligne tant qu'une autre n'est pas nettement meilleure.
	var l := partie.troncs(o,loin+1.)+partie.murs()
	var marche := .43 if v<4. else .78 # lancé, il franchit un ressaut d'un bond
	var axe := global_basis.z.normalized()
	var mieux := -INF
	var bon := d
	for i in 17:
		var a := ceilf(i*.5)*(.21 if i%2 else -.21)
		var e := d.rotated(Vector3.UP,a)
		var libre := 1.
		for t_ in l:
			var q := Vector2(t_.x-o.x,t_.y-o.z)
			var s := q.dot(Vector2(e.x,e.z))
			if s>0. and s<loin+t_.z and (q-Vector2(e.x,e.z)*s).length()<t_.z+.52: libre=minf(libre,maxf(0.,s-t_.z)/loin)
		if libre>.25 and not partie.monde.passage(o,o+e*loin,.46,marche): libre=minf(libre,.5 if partie.monde.passage(o,o+e*loin*.45,.46,marche) else 0.)
		var n := libre*3.-absf(a)*.62+e.dot(axe)*.42+(e.dot(_cap)*.40 if _cap!=Vector3.ZERO else 0.)
		if n>mieux:
			mieux=n
			bon=e
	_cap=bon
	return bon
func _poser_pas(o: Vector3, avant: Vector3) -> Vector3:
	var marche := .43 if v<4. else .78
	for t_ in partie.troncs(o,2.)+partie.murs():
		var q := Vector2(o.x-t_.x,o.z-t_.y)
		var r := q.length()
		if r<t_.z+.42 and r>.01: # l'épaule glisse sur l'écorce
			o.x=t_.x+q.x/r*(t_.z+.42)
			o.z=t_.y+q.y/r*(t_.z+.42)
	o.x=clampf(o.x,-205.,205.)
	o.z=clampf(o.z,-205.,205.)
	if partie.monde.passage(avant,o,.38,marche) or partie.monde.interdit(avant.x,avant.z,.38): return o # déjà au contact : il se dégage
	var pas := o-avant
	for a in [.35,-.35,.7,-.7,1.1,-1.1,1.5,-1.5]:
		var q := avant+pas.rotated(Vector3.UP,a)*cos(a*.6)
		if partie.monde.passage(avant,q,.38,marche): return q
	return avant
func aller(c: Vector3, dt: float, k := 2.6) -> void:
	var o := global_position
	var poursuite := etat in ["rode","charge","seuil","cherche","grimpe","imite","rabat","embuscade","devore","fuit","cache","marque","guette","proie","rafle","perce","arc"]
	var but_local := partie.monde.detour.viser(partie.monde,o,c,dt) if poursuite else c
	var delta := Vector3(but_local.x-o.x,0.,but_local.z-o.z)
	var d := _voie(o,delta.normalized(),clampf(delta.length(),.46,1.6+v*.38))
	if dt<.05: # il coule entre les troncs au lieu de zigzaguer
		var angle := atan2(d.x,d.z)
		route = angle if route==INF or absf(angle_difference(route,angle))>1.9 else lerp_angle(route,angle,1.-exp(-dt*8.))
		tourner_vers(o+Vector3(sin(route),0.,cos(route)),dt,k)
		if poursuite: vit *= lerpf(.16,1.,smoothstep(-.35,.80,global_transform.basis.z.normalized().dot(d)))
		return
	tourner_vers(o+d,dt,k)
	if poursuite: vit *= clampf(.13+.87*global_transform.basis.z.normalized().dot(d),.13,1.)
func bouger(dt: float) -> void: # commun : déplacement, relief, animation
	if etat in ["fenetre","sort","ressort","dedans"] or entree.piece!="":
		if etat=="frappe": leve=move_toward(leve,.56,dt*1.6); v=0.
		animer(dt)
		return
	if etat=="grotte": return
	if etat=="saute": animer(dt); return
	if etat=="prise" and partie.prises.genre()!="traine":
		if not partie.prises.sous(): global_position.y=lerpf(global_position.y,sol(global_position.x,global_position.z),1.-exp(-dt*14.))
		v=0.
		animer(dt)
		return
	if etat in ["esquive","plonge","jaillit","enfoui"]:
		_elancer(dt)
		leve=move_toward(leve,veut_leve,dt*2.)
		if etat=="enfoui": v=0.
		if etat!="esquive" and etat!="plonge": global_position.y=lerpf(global_position.y,sol(global_position.x,global_position.z),1.-exp(-dt*14.))
		animer(dt)
		return
	tourne_n -= 1
	if tourne_n<0: tourne_v = move_toward(tourne_v, 0., dt*13.)
	leve = move_toward(leve, veut_leve, dt * (.75 if veut_leve > leve else 1.7))
	var souhait := vit * (1. - leve * (0. if a_deux and etat=="charge" else .72))
	if elan_t>0.:
		elan_t-=dt
		souhait=0.
		if elan_t<=0.: v=3.2
	elif vit>5. and v<.4 and leve<.12 and etat not in ["perce","arc"] and hauteur<.01 and corps3d.geste=="" and etat!="film":
		corps3d.faire("elan",.12) # il se ramasse avant de partir
		elan_t=.32
		souhait=0.
	elif corps3d.fige(): souhait=0.
	v = lerpf(v, souhait, 1. - exp(-dt * (3.4 if souhait>v else 4.6))); var f := global_transform.basis.z.normalized(); var o := global_position + f * v * dt; o = _poser_pas(o, global_position) if hauteur<=.01 and not Grottes.dans(o) else partie.pousser(o, .42, global_position); o.y = lerpf(global_position.y, sol(o.x, o.z)+hauteur, 1. - exp(-dt * 14.)); global_position = o; animer(dt)
func toucher(f: float) -> void:
	if not visible or etat=="mort": return
	f*=float({1:1.15,2:.95,3:.78}.get(partie.joueurs.size(),.64)) # plus on est nombreux, plus il encaisse
	if etat=="prise": # un copain a tiré : il lâche
		vie-=f
		secoue=1.
		partie.cri("bete_cri",global_position)
		if f>8.: for id_ in partie.prises.cours.keys(): partie.prises.lacher(id_)
		if vie<=0.: passer("mort",6.); partie.wendigo_mort()
		return
	if etat=="enfoui": _jaillir()
	if etat in ["charge","plonge","esquive"]: _lecon(.6)
	vie -= f; secoue = 1.; partie.cri("bete_cri", global_position); partie.rpc_tous("_son",[Sons.ou("impact_chair","chair"),global_position,2.])
	if vie>0. and hauteur<.02 and etat not in ["fenetre","saute","frappe","plonge","jaillit"]: corps3d.faire(corps3d.varier("touche"),.07)
	if vie <= 0. and etat != "mort": passer("mort", 6.); partie.wendigo_mort()
	elif etat=="grotte": partie.grottes.chasse.blesse()
	elif f > 16. or sens.hasard.randf() < .3: but = Vector3.ZERO; passer("fuit", 10.)
