extends RefCounted
## Les trajectoires utilisent le repère du dormant. +Z donne sur l'extérieur.
## Le seul déplacement imposé est le franchissement lui-même. Avant celui-ci,
## on vient réellement à pied depuis le secteur détecté par les sens.
const IMPACT:=6.5
const DUREE:=10.8
var w: Wendigo
var p: Partie
var id:=""
var b: Dictionary={}
var temps:=0.
var depart:=Vector3.ZERO
var attente:=0.
var cadence:=0.
var pose:=false
var dernier_bruit:={}
var lueur_initiale:=false
var lampes_initiales:=0
var lampe_mobile:=false
var piece:=""
var sortie:=""
var retour:=false
var coude:=0.
var main:=0.
var bois:=0.
var chute:=0.
var seuil:=0.
var ancrage:=Vector3.INF
var appui_meuble:=Vector3.INF
var heurt:=0.
var delai_choc:=0.
var recul_choc:=Vector3.ZERO
var evitement:=0.

func installer(animal: Wendigo) -> void:
	w=animal
	p=animal.partie

func _feu(nom: String) -> bool:
	for f in p.lieux.foyers:
		if f.feu>90. and p.lieux.dedans(f.pos)==nom: return true
	return false

func _compter(nom: String) -> int:
	var total:=0
	for k in p.quotidien.decor.lampes:
		if p.quotidien.points[k].lieu==nom and p.quotidien.decor.lampes[k].visible: total+=1
	return total

func _lumiere(nom: String) -> bool:
	return w.sens.lueurs.has(nom) or _compter(nom)>0

func _bruit() -> void:
	for n in p.bruits:
		if w.global_position.distance_to(n[0])>n[1]*.83: continue
		var nom:=p.lieux.dedans(n[0])
		if nom!="": dernier_bruit[nom]=p.t_jeu

func chercher(dt: float) -> void:
	attente-=dt
	cadence-=dt
	if cadence>0. or attente>0. or w.etat not in ["rode","cherche","guette","seuil","tourne","embuscade","avertit"]: return
	cadence=.24
	_bruit()
	var meilleure:=""
	var score:=0.
	for cle in p.fenetres.baies:
		var f:Dictionary=p.fenetres.baies[cle]
		var v:Vector3=w.global_position-f.centre
		var d:=v.length()
		if d>26. or v.dot(f.normal)<1.15 or p.fenetres.etats.get(cle,0)&2: continue
		var nom:String=f.nom
		var bruit:bool=p.t_jeu-dernier_bruit.get(nom,-100.)<9.
		var lumiere:=_lumiere(nom)
		var porte:bool=p.quotidien.portes.get(nom,"")=="barree"
		var indice:bool=bruit or w.sens.lueurs.has(nom) or (w.sens.age<8. and w.sens.dernier_sens=="vue" and p.lieux.dedans(w.sens.dernier_lieu)==nom)
		if not indice or _feu(nom) or not (bruit or lumiere or porte): continue
		var acces:Vector3=f.centre+f.normal*3.35
		acces.y=p.monde.sol(acces.x,acces.z)
		if not p.monde.passage(w.global_position,acces,.34) or not p.troncs(acces,.63).is_empty(): continue
		var note:=float(porte)*2.1+float(bruit)*1.3+float(lumiere)*.97+.19*w.sens.repousses+v.normalized().dot(f.normal)*.7-d*.046
		if note>score:
			score=note
			meilleure=cle
	if meilleure!="": demarrer(meilleure)

func demarrer(cle: String, mise_en_scene:=false) -> bool:
	if not p.hote() or not p.fenetres.baies.has(cle) or (p.fenetres.etats.get(cle,0)&2) or w.etat=="mort": return false
	id=cle
	b=p.fenetres.baies[id]
	pose=mise_en_scene
	temps=-1.
	retour=false
	piece=""
	sortie=""
	lueur_initiale=_lumiere(b.nom)
	lampes_initiales=_compter(b.nom)
	lampe_mobile=w.sens.lueurs.has(b.nom)
	w.nuit_decidee=p.jour
	w.visible=true
	w.hauteur=0.
	w.passer("fenetre",31.)
	if mise_en_scene:
		w.global_position=_approche()
		w.rotation.y=atan2(-b.normal.x,-b.normal.z)
		w.v=0.
		w.leve=0.
		for m in w.membres: m.pos=Vector3.ZERO
		_commencer()
	elif p.arg.has("essai"):
		print("FENETRE décision ",id," lumière=",lueur_initiale," bruit=",dernier_bruit.get(b.nom,-1.)," porte=",p.quotidien.portes.get(b.nom,"libre"))
	return true

func _approche() -> Vector3:
	var o: Vector3=b.g.to_global(Vector3(0,0,3.35))
	o.y=p.monde.sol(o.x,o.z)
	return o

func _commencer() -> void:
	depart=b.g.to_local(w.global_position)
	temps=0.
	p.rpc_tous("_son",["bete_grogne",w.global_position,-3.])

func recevoir(cle: String, instant: float) -> void:
	sortie=cle if w.etat!="fenetre" else ""
	piece=p.fenetres.baies[sortie].nom if sortie!="" else ""
	if w.etat!="fenetre": cle=""
	if cle!=id:
		if not b.is_empty(): p.fenetres.buee(b,0.)
		id=cle
		b=p.fenetres.baies.get(id,{})
	temps=instant
	if id!="" and temps>=0.: _gestes()
	else: _relacher()

func _relacher() -> void:
	main=0.
	bois=0.
	coude=0.
	chute=0.
	ancrage=Vector3.INF

func annuler() -> void:
	if not b.is_empty(): p.fenetres.buee(b,0.)
	id=""
	b={}
	temps=0.
	pose=false
	retour=false
	heurt=0.
	appui_meuble=Vector3.INF
	delai_choc=0.
	attente=27.
	_relacher()

func avancer(dt: float) -> void:
	var code:int=p.fenetres.etats.get(id,0)
	w.regard=b.centre-b.normal*2.
	if not retour and temps<IMPACT:
		var eteint:=_compter(b.nom)<lampes_initiales or (lampe_mobile and not w.sens.lueurs.has(b.nom))
		if code&2 or (not pose and (_feu(b.nom) or p.ciel.nuit()<.32 or eteint or w.t<0. or w.sens.retenue>0.)):
			# Revenir au sol sans traverser le balcon ou la rambarde.
			retour=true
			if temps<0.: annuler(); w.passer("fuit",10.); return
			temps=minf(temps,2.4)
	if temps<0.:
		var o:=_approche()
		var v:=o-w.global_position
		v.y=0.
		w.tourner_vers(o,dt,3.6)
		var vitesse:=minf(3.2,v.length()*3.)*maxf(0.,w.global_basis.z.normalized().dot(v.normalized()))
		var suivant:=w.global_position.move_toward(o,vitesse*dt)
		if not p.troncs(suivant,.45).is_empty() or not p.monde.passage(w.global_position,suivant,.28):
			annuler()
			w.passer("cherche",9.)
			return
		suivant.y=w.sol(suivant.x,suivant.z)
		w.global_position=suivant
		w.v=vitesse
		if v.length()<.22: _commencer()
		return
	var avant:=temps
	temps+=dt*(-1.55 if retour else 1.)
	if temps<0.:
		annuler()
		w.passer("fuit",10.)
		return
	if avant<3.96 and temps>=3.96: p.rpc_tous("_son",["grince",b.centre,-8.])
	if avant<IMPACT and temps>=IMPACT and not code&1:
		p.fenetres.modifier(id,1)
		p.bruit(b.centre,42.)
	if avant<8.27 and temps>=8.27: p.rpc_tous("_son",["choc_bois",b.centre,-4.])
	if avant<9.91 and temps>=9.91: p.rpc_tous("_son",["choc_mou",b.centre-b.normal,-1.])
	_trajectoire(dt)
	_gestes()
	if temps>=DUREE:
		sortie=id
		piece=b.nom
		var filme:=pose
		annuler()
		w.passer("film" if filme else "dedans",14.)
		w.frappe=1.6

func _trajectoire(dt: float) -> void:
	var t:=temps
	var approche:=smoothstep(.0,2.64,t)
	var recul:=smoothstep(4.72,5.92,t)
	var elan:=smoothstep(6.01,6.70,t)
	var traction:=smoothstep(6.96,8.35,t)
	var torsion:=smoothstep(8.42,9.85,t)
	var poids:=smoothstep(9.43,10.36,t)
	var contact:=smoothstep(2.35,2.88,t)*(1.-smoothstep(4.78,5.48,t))
	var z:=lerpf(depart.z,1.705,approche)+.58*recul-1.10*elan-.82*traction-1.34*torsion-.36*poids
	var x:=lerpf(depart.x,-.075,approche)+.19*traction-.18*torsion
	var pied:float=b.porche-b.y
	var y:=lerpf(depart.y,pied,smoothstep(.03,1.98,t))
	# Franchir la balustrade avant de peser sur le rebord.
	if b.porche==0.: y+=.38*sin(PI*smoothstep(.48,2.18,t))
	y=lerpf(y,-1.39,smoothstep(1.38,2.77,t))
	y-=.17*recul
	# Rester comprimé jusqu'à ce que le second bois ait passé le linteau.
	y+=.18*elan+.18*traction-.17*torsion
	y=lerpf(y,-b.y,poids)
	var o:Vector3=b.g.to_global(Vector3(x,y,z))
	w.v=clampf(w.global_position.distance_to(o)/maxf(dt,.001),0.,3.8) if t<2.6 or t>9.4 else 0.
	w.global_position=o
	w.tourner_vers(o-b.normal,dt,4.7)
	w.rotation.y+=.10*dt*(traction-torsion)
	w.leve=.09*contact+.17*(recul-elan)
	w.ouv=.13*contact+.62*(elan-torsion)
	w.regard=b.centre-b.normal*2.7+Vector3.UP*(.16*cos(t*2.)-.61*traction)

func _gestes() -> void:
	var t:=temps
	coude=smoothstep(6.02,6.55,t)*(1.-smoothstep(8.77,9.88,t))
	main=smoothstep(3.32,4.08,t)*(1.-smoothstep(4.8,5.49,t))
	bois=smoothstep(6.26,6.99,t)*(1.-smoothstep(8.64,9.49,t))
	chute=sin(PI*smoothstep(9.56,10.69,t))
	var souffle:=smoothstep(2.54,3.46,t)*(1.-smoothstep(4.95,6.45,t))
	p.fenetres.buee(b,souffle)
	# Main ouverte sur le verre entre deux montants. À l'impact, les
	# doigts franchissent le plan puis descendent jusque sur la tablette.
	if main>0.: ancrage=b.g.to_global(Vector3(b.largeur*.148,.10,.085))
	elif coude>0.:
		var rentre:=smoothstep(IMPACT,6.89,t)
		var tablette:float=-b.hauteur*.5+(.215 if b.nom=="meules" else .195)
		var profondeur:float=-.222 if b.nom=="meules" else -.031
		ancrage=b.g.to_global(Vector3(b.largeur*.312,lerpf(-.083,tablette,smoothstep(6.66,7.08,t)),lerpf(.109,profondeur,rentre)))
	else: ancrage=Vector3.INF

func appui(s: float, libre: Vector3) -> Vector3:
	if heurt>0. and appui_meuble.is_finite() and s>0.:
		return libre.lerp(w.to_local(appui_meuble),smoothstep(.0,.48,heurt))
	if b.is_empty() or temps<0.: return libre
	var t:=temps
	var suspension:=smoothstep(1.2,2.44,t)*(1.-smoothstep(8.85,9.63,t))
	var prise: Vector3=b.g.to_global(Vector3(-s*b.largeur*.30,-b.hauteur*.5+.202,.037))
	if b.porche<0.:
		var mur:Vector3=b.g.to_global(Vector3(-s*b.largeur*.24,-.68,.37))
		libre=libre.lerp(w.to_local(mur),suspension)
	if s<0. and ancrage.is_finite(): return libre.lerp(w.to_local(ancrage),maxf(main,coude))
	var engager:=smoothstep(6.41,6.94,t)*(1.-smoothstep(8.32,9.20,t))
	prise+=b.normal*.128*sin(PI*smoothstep(6.72,7.47,t))
	return libre.lerp(w.to_local(prise),engager)

func interieur(dt: float) -> void:
	# Une fois dedans, l'hôte utilise les vraies collisions des meubles et
	# cloisons au lieu du cercle d'évitement extérieur du bâtiment entier.
	var f:Dictionary=p.fenetres.baies[sortie]
	var fuite:=w.t<=0. or _feu(piece) or p.ciel.nuit()<.2 or w.sens.retenue>0.
	var porte_ouverte:=true
	var porte: Vector3=p.lieux.L[piece].noeud.to_global(Vector3.ZERO)
	if p.veille.sites.has(piece):
		var site: Dictionary=p.veille.sites[piece]
		porte=site.g.to_global(Vector3(0.,0.,site.demi.z))
		porte_ouverte=site.ouvert
	var ici:=w.global_position
	var barre:bool=bool(p.fenetres.etats.get(sortie,0)&2)
	var rebrousser:=fuite and (not porte_ouverte or w.t< -4.) and not barre
	var objectif:Vector3=w.sens.dernier_lieu if w.sens.vision and not fuite else porte
	if rebrousser:
		objectif=f.centre-f.normal*.86
		objectif.y=f.plancher
	var axe:=objectif-ici
	axe.y=0.
	w.regard=objectif+Vector3.UP*1.35
	delai_choc=maxf(0.,delai_choc-dt)
	if heurt>0.:
		heurt=maxf(0.,heurt-dt*.83)
		w.v=0.
		var retrait:=ici+recul_choc*dt*.36
		if p.vue(ici+Vector3.UP*.56,retrait+Vector3.UP*.56): w.global_position=retrait
		w.leve=.22*sin(PI*heurt)
		return
	evitement=move_toward(evitement,0.,dt*.95)
	w.tourner_vers(ici+axe.rotated(Vector3.UP,evitement),dt,2.8)
	seuil=1.-smoothstep(.35,1.85,ici.distance_to(porte))
	if not fuite and w.sens.vision and axe.length()<2.4 and w.frappe<=0. and is_instance_valid(w.cible) and not _feu(piece):
		w.victime=w.cible
		w.angle_de_frappe=w.global_basis.z.normalized()
		w.frappe=3.1
		w.passer("frappe",1.1)
		return
	if fuite and axe.length()<.78 and (rebrousser or porte_ouverte):
		depart=ici
		w.passer("ressort" if rebrousser else "sort",4.4 if rebrousser else 3.3)
		return
	var d:=w.global_basis.z.normalized()
	var o:=ici+Vector3.UP*.78
	var espace:=p.get_world_3d().direct_space_state
	var contact:=espace.intersect_ray(PhysicsRayQueryParameters3D.create(o,o+d*.95,1))
	if contact.is_empty():
		o.y-=.45
		contact=espace.intersect_ray(PhysicsRayQueryParameters3D.create(o,o+d*.76,1))
	var libre:=contact.is_empty()
	var reculer:=axe.length()>(.51 if fuite else 1.35)
	if not libre and reculer:
		if absf(evitement)<.42:
			var droite:=d.rotated(Vector3.UP,1.18)
			evitement=1.38 if p.vue(o,o+droite*1.1) else -1.38
		if w.v>.47 and delai_choc<=0.:
			heurt=1.
			delai_choc=3.5
			appui_meuble=contact.position+contact.normal*.068
			recul_choc=-d
			p.rpc_tous("_son",["choc_bois",contact.position,-3.])
	w.v=move_toward(w.v,1.48 if libre and reculer and axe.normalized().dot(d)>.31 else 0.,dt*6.)
	if libre: w.global_position+=d*w.v*dt
	w.global_position.y=f.plancher
	w.leve=move_toward(w.leve,0.,dt)

func quitter(dt:float) -> void:
	var f:Dictionary=p.fenetres.baies[sortie]
	var g:Node3D=p.lieux.L[piece].noeud
	if w.etat=="ressort" and w.t>2.7 and p.fenetres.etats.get(sortie,0)&2:
		w.passer("dedans",2.)
		bois=0.
		return
	var o:=w.global_position
	var duree:=3.3 if w.etat=="sort" else 4.4
	var t:=clampf(1.-w.t/duree,0.,1.)
	var cible:Vector3
	if w.etat=="sort":
		cible=g.to_global(Vector3(0.,0.,(p.veille.sites[piece].demi.z if p.veille.sites.has(piece) else 0.)+5.))
		seuil=1.-smoothstep(.1,.68,t)
		w.tourner_vers(cible,dt,4.)
		w.global_position=o.move_toward(cible,dt*2.1)
	else:
		cible=f.centre+f.normal*4.5
		w.tourner_vers(cible,dt,3.6)
		var bord:Vector3=f.centre-Vector3.UP*1.02
		w.global_position=depart.lerp(bord,smoothstep(0.,.48,t)) if t<=.48 else bord.lerp(cible,smoothstep(.48,1.,t))
		bois=sin(PI*smoothstep(.06,.73,t))
	var sol:=p.monde.sol(w.position.x,w.position.z)
	w.position.y=lerpf(w.position.y,sol,smoothstep(.44,.94,t))
	w.v=clampf(w.global_position.distance_to(o)/maxf(dt,.001),0.,4.)
	if t>=1.:
		piece=""
		sortie=""
		seuil=0.
		bois=0.
		w.passer("fuit",8.)
