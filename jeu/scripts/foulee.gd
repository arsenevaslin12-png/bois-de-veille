extends RefCounted
## Cycle lié aux mètres parcourus. La phase d'un pied commence à la réception.
## Les cibles sont dans le repère du modèle, l'ancre reste en coordonnées monde.
const Relief = preload("res://scripts/chute_bete.gd")
# Longueurs au pas, au trot, au galop, fraction en appui au galop, hauteur du pas.
const PROFILS := {
	"cerf":[1.34,2.04,3.68,.207,.132],
	"loup":[.97,1.43,2.62,.185,.092],
	"renard":[.65,.99,1.97,.156,.061],
	"sanglier":[.76,1.13,1.95,.208,.074],
	"lievre":[.365,.708,1.36,.108,.038],
}
const PAS := [.25,.75,.0,.50]
const TROT := [.5,.0,.0,.5]
const GALOP := [.339,.46,.0,.112]
const BOND := [.318,.366,.0,.036]
var cycle := .0
var train := .0
var vitesse := .0
var energie := .0
var virage := .0
var frein := .0
var ancien_cap := .0
var ancien_point := Vector3.INF
var fixe := false
var plancher := .0
var contacts := [false,false,false,false]
var ancres := [Vector3.INF,Vector3.INF,Vector3.INF,Vector3.INF]
var directions := [Basis.IDENTITY,Basis.IDENTITY,Basis.IDENTITY,Basis.IDENTITY]
var tendons: Array = []
var squelette: Skeleton3D
var b: Bete
var profil: Array
var pose := Transform3D.IDENTITY
var etat_precedent := ""
var action := ""
var dernier_creneau := -1
var libre_autour := false
var poids_action := .0
var part_action := .0
var frottement := .0
var poussee := .0
var dos := -1
var cou := -1
var tete := -1
var bassin := -1
var queue := -1
var oreilles := [-1,-1]
var omoplates := [-1,-1]
var machoire := -1

func preparer(animal:Bete, pattes:Array) -> void:
	b=animal
	squelette=b.sk
	profil=PROFILS[b.espece]
	pose=b.modele.global_transform.affine_inverse()*squelette.global_transform
	var grand:=b.espece in ["loup","cerf"]
	bassin=squelette.find_bone("hips" if grand else "bassin")
	dos=squelette.find_bone("spine_03" if b.espece=="cerf" else "spine2" if grand else "dos")
	tete=squelette.find_bone("head" if grand else "tete")
	cou=squelette.find_bone("neck_01" if grand else "cou")
	queue=squelette.find_bone("tail1" if grand else "queue")
	machoire=squelette.find_bone("jaw_01" if grand else "machoire")
	for i in 2:
		omoplates[i]=squelette.find_bone("clavicle.L" if i==0 else "clavicle.R")
		oreilles[i]=squelette.find_bone("ear.L_01" if i==0 else "ear.R_01") if grand else squelette.find_bone("oreille%d"%(-1 if i==0 and b.espece=="lievre" else i))
	for i in 4:
		var pied:int=pattes[i][0]
		var haut:int=pattes[i][4]
		var bas:=squelette.get_bone_parent(pied)
		var milieu:=squelette.get_bone_parent(bas)
		var jarret:=-1
		if milieu!=haut:
			jarret=bas
			bas=milieu
		var point:Vector3=pattes[i][1]
		# Repère de contact à la base de la sole, pas au centre du volume.
		point.y={"cerf":[.003,.004,.006,.005],"loup":[.003,.002,.001,.006],"lievre":[.0,.0,.0,.0],"sanglier":[.0,.0,.0,.0],"renard":[.007,.007,.007,.007]}[b.espece][i]
		var repos:=squelette.get_bone_global_rest(pied)
		# La pose photographiée a les pieds décalés. Recentrer la trajectoire
		# des sabots sous l'épaule, sans modifier la largeur de la poitrine.
		var neutre:=point
		var depart:=pose*squelette.get_bone_global_rest(haut).origin
		neutre.z=depart.z+(point.z-(pose*repos.origin).z)*.76
		if b.espece=="cerf": neutre.z-=.078 if i<2 else -.009
		if b.espece=="lievre" and i>=2: neutre.z-=.016
		neutre.x=lerpf(neutre.x,depart.x,.48)
		neutre.y=.0
		var a:=squelette.get_bone_global_rest(haut).origin
		var c:=squelette.get_bone_global_rest(bas).origin
		var d:=squelette.get_bone_global_rest(jarret if jarret>=0 else pied).origin
		tendons.append([haut,bas,jarret,pied,neutre,repos.basis,pose.affine_inverse()*point-repos.origin,c-a,d-c,repos.origin-d])
	cycle=fposmod(b.phase/TAU,1.)

func _allure(v:float) -> float:
	var a:float=b.S.marche
	var c:float=b.S.fuite
	return smoothstep(a*1.03,a*1.87,v)+smoothstep(maxf(a*1.89,c*.54),c*.79,v)

func longueur(v:float) -> float:
	return _portee(_allure(v))

func _portee(e:float) -> float:
	return lerpf(lerpf(profil[0],profil[1],minf(e,1.)),profil[2],maxf(.0,e-1.))*b.scale.x

func _temps(i:int) -> float:
	var t:=minf(train,1.)
	var g:=maxf(.0,train-1.)
	if b.espece=="lievre":
		return BOND[i]+(.036 if i==1 else 0.)*(1.-g)
	# Le diagonal droit passe de 3/4 à 1.0, puis 1.46. Pas de saut de phase.
	var trot:float=TROT[i]+(1. if i==1 else 0.)
	var galop:float=GALOP[i]+(1. if i==1 else 0.)
	if b.espece=="loup" and i==1: galop+=.037
	if b.biche and i>=2: galop+=.025
	return lerpf(lerpf(PAS[i],trot,t),galop,g)

func _duree(i:int)->float:
	var fraction:=lerpf(lerpf(.607,.397,minf(train,1.)),profil[3],maxf(.0,train-1.))
	if b.espece=="lievre": fraction=lerpf(lerpf(.321,.184,minf(train,1.)),profil[3],maxf(.0,train-1.))
	if b.blessure==i: fraction*=.66
	return fraction

func fixer(v:float,phase:float) -> void:
	fixe=true
	vitesse=v
	cycle=fposmod(phase,1.)
	energie=1. if v>.001 else 0.
	train=_allure(v)
	frein=0.
	virage=0.
	action=""
	poids_action=0.
	annuler()

func annuler() -> void:
	ancres.fill(Vector3.INF)
	contacts.fill(false)

func avancer(dt:float) -> void:
	fixe=false
	var ici:=b.global_position
	var delta:Vector3=ici-ancien_point
	delta.y=.0
	var saut:=not ancien_point.is_finite() or delta.length_squared()>2.25
	if saut:
		annuler()
		ancien_cap=b.rotation.y
		delta=Vector3.ZERO
	var angle:=angle_difference(ancien_cap,b.rotation.y)
	ancien_cap=b.rotation.y
	ancien_point=ici
	var rayon:=float(b.S.l)*.25
	var distance:=maxf(delta.length(),absf(angle)*rayon)
	var vitesse_reelle:=distance/maxf(.001,dt)
	frein=lerpf(frein,clampf((vitesse-vitesse_reelle)*1.8,-1.,1.),1.-exp(-dt*8.))
	virage=lerpf(virage,clampf(angle/maxf(.001,dt),-3.5,3.5),1.-exp(-dt*9.))
	vitesse=lerpf(vitesse,vitesse_reelle,1.-exp(-dt*14.))
	# Le déphasage d'un diagonal ne doit jamais rattraper la foulée,
	# même quand la bête freine brusquement sur une courbe.
	var limite:=minf(dt*4.4,.74*distance/_portee(train))
	train=move_toward(train,_allure(vitesse),limite) if energie>.001 else .0
	var pousse:=smoothstep(.013,float(b.S.marche)*.31,vitesse)
	energie=move_toward(energie,pousse,dt*(6.5 if pousse>energie else 4.))
	if energie>.001: cycle=fposmod(cycle+distance/_portee(train),1.)
	if energie<.001 or b.couché>.025: annuler()
	_geste(dt)

func _geste(dt:float) -> void:
	# Créneaux de recherche alternés au sein de chaque harde, déphasés
	# entre espèces. Les réactions à un stimulus commun restent immédiates.
	var horloge:=b.partie.t_jeu+float(PROFILS.keys().find(b.espece))*1.387+b.rang*3.23+b.phase*.24
	var suite:=[ "flair","gratte","frissonne","lèche","derrière","secoue","renâcle","étire","écoute","tire" ]
	var plage:=int(horloge/4.7)
	var u:=fposmod(horloge,4.7)/4.7
	var prochain:String=suite[(plage+3*b.rang)%suite.size()]
	if b.etat in ["boit","mange","fouille"]: prochain="tire"
	if b.etat in ["guette","retour"]: prochain="écoute"
	if plage!=dernier_creneau:
		dernier_creneau=plage
		libre_autour=true
		# Une parade volontaire à la fois dans un groupe visible. Les alertes
		# communes continuent d'être traitées indépendamment de ce choix.
		for autre:Bete in b.partie.betes:
			if autre==b or autre.mort or not autre.posture or not autre.posture.active: continue
			if autre.position.distance_squared_to(b.position)>484.: continue
			if autre.posture.foulee.poids_action>.001:
				libre_autour=false
				break
	var libre:=libre_autour and b.etat in ["broute","guette","retour","boit","fouille","mange"]
	if libre and energie<.1 and poids_action<.001 and u>.02 and u<.69:
		for autre:Bete in b.partie.betes:
			if autre==b or autre.mort or not autre.posture or not autre.posture.active: continue
			if autre.position.distance_squared_to(b.position)<484. and autre.posture.foulee.poids_action>.001:
				libre_autour=false
				libre=false
				break
	var cible:=smoothstep(.02,.18,u)*(1.-smoothstep(.51,.69,u)) if libre and energie<.1 else 0.
	if action!=prochain and poids_action>.01:
		cible=0.
	else:
		action=prochain
		part_action=u
	poids_action=move_toward(poids_action,cible,dt*4.)
	frottement=.0
	if action=="gratte": frottement=poids_action
	if b.etat!=etat_precedent:
		if b.etat in ["fuit","charge"]: poussee=1.
		etat_precedent=b.etat
	poussee=move_toward(poussee,.0,dt*3.8)

func _tourner(i:int, axe:Vector3, angle:float) -> void:
	if i<0 or absf(angle)<.0001: return
	var j:=squelette.get_bone_parent(i)
	var parent:=squelette.get_bone_global_pose(j).basis.orthonormalized() if j>=0 else Basis.IDENTITY
	var q:=Quaternion((parent.inverse()*axe).normalized(),angle)
	squelette.set_bone_pose_rotation(i,q*squelette.get_bone_pose_rotation(i))

func _decaler(i:int, d:Vector3)->void:
	var j:=squelette.get_bone_parent(i)
	if j>=0: d=squelette.get_bone_global_pose(j).basis.inverse()*d
	squelette.set_bone_pose_position(i,squelette.get_bone_pose_position(i)+d)

func animer_corps() -> void:
	var sk:=squelette
	var t:=cycle*TAU
	var souffle:=b.partie.t_jeu*(2.44 if b.espece=="cerf" else 3.74)+b.phase
	var h:=float(b.S.h)/pose.basis.get_scale().y
	var galop:=maxf(.0,train-1.) if b.espece!="lievre" else 1.
	var charge:=.0
	if b.blessure>=0:
		var pas:=fposmod(cycle-_temps(b.blessure),1.)
		charge=sin(PI*clampf(pas/_duree(b.blessure),.0,1.))*energie
	if energie>.001 and b.etat!="mulote":
		# Les hanches et les épaules absorbent le poids en opposition.
		var levee:float=lerpf(-.034-.024*cos(2.*t-1.05),-.024+.072*cos(t+1.07)-.036*cos(2.*t-1.41),galop)
		if b.espece=="lievre": levee=.167+.211*cos(t-1.54)+.095*cos(2.*t-2.85)
		if b.espece=="sanglier": levee=levee*.69+.024*galop
		var bal:=sin(t+.3)*.039*(1.-galop*.59)
		var creux:=sin(poussee*PI)*.072
		var incline:=clampf(virage*vitesse*.016,-.245,.245)
		var root:=sk.find_bone("root")
		_decaler(root,Vector3(h*bal,h*(levee-creux+.041*charge),.0)*energie)
		_tourner(root,Vector3.BACK,(-incline-.027*sin(t)+.083*charge*(1. if b.blessure%2==0 else -1.))*energie)
		_tourner(root,Vector3.RIGHT,(galop*.099*sin(t+.46)+frein*.068)*energie)
		if b.espece=="lievre":
			# Horizontale en extension, la croupe se rassemble avant la poussée.
			var allonge:=.5+.5*cos(t-1.68)
			var plonge:=(.15+.23*allonge)*energie
			_decaler(root,Vector3(0.,.012*energie,-.173*sin(plonge)))
			_tourner(root,Vector3.RIGHT,plonge)
			_tourner(cou,Vector3.RIGHT,.15*energie)
			_tourner(tete,Vector3.RIGHT,-plonge*.81)
			for oreille in oreilles:
				_tourner(oreille,Vector3.RIGHT,-(.51+.57*allonge)*energie)
		_tourner(dos,Vector3.RIGHT,energie*((.039+galop*(.145 if b.espece=="lievre" else .053))*sin(t-.27)-.051*charge))
		_tourner(dos,Vector3.UP,energie*(.054*sin(t-.76)+virage*.021))
		_tourner(cou,Vector3.RIGHT,energie*(-.073*galop*sin(t+.15)+.045*sin(2.*t-.28)-.06*frein))
		_tourner(tete,Vector3.RIGHT,-energie*.035*sin(2.*t+.15))
		if b.espece=="loup":
			var contre:=.114*sin(2.*t-1.11)+.065*sin(t-.76)
			_tourner(cou,Vector3.RIGHT,energie*(.147+contre))
			_tourner(tete,Vector3.RIGHT,-energie*(.069+contre*.68))
			_tourner(tete,Vector3.UP,.094*sin(t-.4)*energie)
		elif b.espece=="sanglier":
			_tourner(cou,Vector3.RIGHT,.131*energie*sin(t*2.-.74))
			_tourner(tete,Vector3.UP,.095*energie*sin(t+.58))
		elif b.espece=="cerf":
			_tourner(cou,Vector3.RIGHT,energie*(.15+.073*sin(t*.999-.8))*(1.-galop*.67))
		for i in 2:
			var p:=TAU*(cycle-_temps(i))
			_tourner(omoplates[i],Vector3.RIGHT,energie*(.127+.07*galop)*cos(p-.4))
		_tourner(queue,Vector3.RIGHT,energie*((.43+.28*galop if b.espece=="renard" else .13+.14*galop)+.11*sin(t-1.1)))
		_tourner(queue,Vector3.UP,energie*(.143*sin(t-1.35)-virage*.065))
		for i in 2:
			_tourner(oreilles[i],Vector3.RIGHT,energie*(-.31*galop+.151*sin(t-1.2+.22*i)))
	if b.posture and b.posture.encolure: _tourner(dos,Vector3.RIGHT,b.posture.encolure.poitrail)
	# Respiration thoracique discrète, même à l'arrêt et pendant les transitions.
	_tourner(dos,Vector3.RIGHT,.011*sin(souffle)*(1.-energie*.64))
	_tourner(cou,Vector3.RIGHT,-.015*sin(souffle-.38))
	_tourner(queue,Vector3.UP,.086*sin(souffle*.51)*pow(maxf(.0,cos(souffle*.29)),3.))
	for i in 2:
		var s:=souffle*1.39+i*2.83
		_tourner(oreilles[i],Vector3.UP,.34*pow(maxf(.0,cos(s*.38)),6.)*sin(s*2.7))
	if b.espece=="renard":
		# La tête du scan regarde de trois quarts à gauche à la pose de repos.
		_tourner(cou,Vector3.UP,.362)
		_tourner(tete,Vector3.UP,.336)
	var u:=part_action*TAU
	var a:=poids_action
	if a<.001: return
	match action:
		"flair":
			_tourner(cou,Vector3.RIGHT,a*(.247+.062*sin(u*3.)))
			_tourner(tete,Vector3.UP,a*.24*sin(u*1.7))
		"gratte":
			_tourner(dos,Vector3.BACK,.064*a)
			_tourner(cou,Vector3.RIGHT,.19*a)
		"secoue":
			_tourner(cou,Vector3.BACK,.216*a*sin(u*5.7))
			_tourner(dos,Vector3.BACK,.088*a*sin(u*5.7-.81))
			_tourner(queue,Vector3.UP,.22*a*sin(u*5.7-1.75))
		"lèche":
			var cote:=1. if b.rang%2==0 else -1.
			_tourner(cou,Vector3.UP,cote*a*(.68 if b.espece=="cerf" else .96))
			_tourner(tete,Vector3.RIGHT,a*(.24+.12*sin(3.2*u)))
			_tourner(machoire,Vector3.RIGHT,.114*a*absf(sin(4.*u)))
		"renâcle":
			_tourner(cou,Vector3.RIGHT,-a*.174)
			_tourner(tete,Vector3.RIGHT,a*.117*sin(u*3.31))
			_tourner(machoire,Vector3.RIGHT,a*.079)
		"frissonne":
			# Un frisson court sous le poil, des épaules à la croupe.
			var f:=a*pow(maxf(.0,sin(u*2.6)),2.)
			_tourner(dos,Vector3.BACK,.026*f*sin(b.partie.t_jeu*63.))
			_tourner(cou,Vector3.BACK,.034*f*sin(b.partie.t_jeu*71.+1.))
			_tourner(queue,Vector3.UP,.30*f*sin(b.partie.t_jeu*34.))
			for i in 2: _tourner(oreilles[i],Vector3.UP,.22*f*sin(b.partie.t_jeu*41.+i*2.))
		"derrière":
			var cote:=1. if (b.rang+dernier_creneau)%2==0 else -1.
			_tourner(dos,Vector3.UP,cote*a*.16)
			_tourner(cou,Vector3.UP,cote*a*.74)
			_tourner(tete,Vector3.UP,cote*a*(.42+.10*sin(u*1.3)))
			for i in 2: _tourner(oreilles[i],Vector3.RIGHT,-.24*a)
		"étire":
			_tourner(dos,Vector3.RIGHT,.075*a)
			_tourner(cou,Vector3.RIGHT,.34*a)
			_tourner(tete,Vector3.RIGHT,-(.30+.04*sin(u*5.))*a)
			_tourner(machoire,Vector3.RIGHT,.24*a*smoothstep(.25,.6,part_action))
		"écoute":
			_tourner(cou,Vector3.UP,.4*a*sin(u*.87))
			_tourner(oreilles[0],Vector3.UP,.43*a)
			_tourner(oreilles[1],Vector3.UP,-.31*a)
		"tire":
			_tourner(dos,Vector3.RIGHT,.018*a)

func _segment(os:int,base:Vector3,but:Vector3) -> void:
	var repos:=squelette.get_bone_global_rest(os)
	var cible:=Basis(Quaternion(base.normalized(),but.normalized()))*repos.basis
	_orienter(os,cible)

func _orienter(os:int,base:Basis)->void:
	var parent:=squelette.get_bone_parent(os)
	var axe:=squelette.get_bone_global_pose(parent).basis
	squelette.set_bone_pose_rotation(os,(axe.inverse()*base).orthonormalized().get_rotation_quaternion())

func _placer(os:int,origine:Vector3)->void:
	var parent:=squelette.get_bone_parent(os)
	squelette.set_bone_pose_position(os,squelette.get_bone_global_pose(parent).affine_inverse()*origine)

func _resoudre(i:int,point_monde:Vector3,plie:float,orientation:Basis) -> void:
	# La croupe pilote la racine. Le jarret est orienté indépendamment avant
	# résolution trigonométrique du coude ou du grasset, sans boucle CCD.
	var sk:=squelette
	var membre:Array=tendons[i]
	var haut:int=membre[0]
	var bas:int=membre[1]
	var jarret:int=membre[2]
	var pied:int=membre[3]
	var a:=sk.get_bone_global_pose(haut).origin
	var bascule:=orientation*Basis(Vector3.RIGHT,plie)
	var cheville:Vector3=sk.global_transform.affine_inverse()*point_monde-bascule*membre[6]
	var bout:Vector3=membre[9]
	var section:Vector3=membre[7]
	var canon:Vector3=membre[8]
	if jarret>=0:
		var pente:=atan2(cheville.z-a.z,a.y-cheville.y)
		var inclinaison:float=-pente*.72+(plie*.74 if i<2 else -.07-plie*.59)
		if i>=2 and b.espece=="cerf":
			# Le métatarse s'étend vers l'arrière après l'impulsion, puis
			# revient progressivement à l'aplomb. Décaler les deux jarrets.
			var u:=fposmod(cycle-_temps(i),1.)
			var detente:=smoothstep(.19,.35,u)*(1.-smoothstep(.44,.78,u))
			inclinaison=-pente*.73-.09+maxf(.0,train-1.)*(.46*detente+.115*sin(u*TAU))
		bout=Basis(Vector3.RIGHT,inclinaison)*bout
	var d:=cheville-bout-a
	var longueur:=maxf(.0001,d.length())
	var axe:=d/longueur
	var l1:=section.length()
	var l2:=canon.length()
	if b.espece=="lievre" and i>=2:
		l1*=1.34
		l2*=1.42
	var guide:=Vector3.FORWARD if i<2 else Vector3.BACK
	guide=guide.slide(axe).normalized()
	var along:=clampf((l1*l1-l2*l2+longueur*longueur)/(2.*longueur),.0,l1)
	var distance:=sqrt(maxf(.0,l1*l1-along*along))
	if longueur>l1+l2-.001:
		# L'omoplate glisse sur les côtes, surtout à la fin de la poussée.
		var portee:=longueur-l1-l2+.001
		var glissement:=axe*minf(portee*.76,(l1+l2)*.12)
		a+=glissement
		_placer(haut,a)
		along=(longueur-glissement.length())*l1/(l1+l2)
		distance=.014*l1
	var genou:=a+axe*along+guide*distance
	_segment(haut,section,genou-a)
	_placer(bas,genou)
	_segment(bas,canon,cheville-bout-genou)
	if jarret>=0:
		_placer(jarret,cheville-bout)
		_segment(jarret,membre[9],bout)
	_placer(pied,cheville)
	_orienter(pied,bascule*membre[5])
	# Le modèle importé anime aussi les phalanges. Pendant la charge,
	# garder toute la sole dans son repère, et pas seulement la cheville.
	for enfant in sk.get_bone_children(pied):
		sk.set_bone_pose(enfant,sk.get_bone_rest(enfant))

func membres(pattes:Array) -> void:
	if b.couché>.025 or (b.etat=="mulote" and b.t<1.6 and b.t>.89):
		annuler()
		for q in pattes: q[3].visible=false
		return
	var zmax:=_portee(train)/b.scale.x
	var proche:=fixe or (b.partie.moi and b.position.distance_squared_to(b.partie.moi.position)<324.)
	var e:=energie
	var h:float=profil[4]*e*(1.+train*.32)
	var corps:=b.global_transform
	for i in 4:
		var m:Array=tendons[i]
		var p:Array=pattes[i]
		var phase:=fposmod(cycle-_temps(i),1.)
		var appui:=_duree(i)
		var u:=clampf((phase-appui)/(1.-appui),.0,1.)
		var remontée:=sin(PI*u)
		var bal:=smoothstep(.0,1.,u)-phase+appui*.5
		var pied:Vector3=p[1].lerp(m[4],e)
		pied.z+=bal*zmax*e
		var souleve:=h*remontée*(1.15-.33*u)
		var torsion:=e*remontée*(.63-.93*u)
		if b.espece=="loup":
			if i<2: torsion+=.34*remontée*(1.-u)*e
			else: pied.z+=.115*maxf(.0,train-1.)*remontée*smoothstep(.35,.68,u)
		if b.espece=="lievre" and i>=2:
			# Jarrets vers l'arrière en suspension, puis retour des
			# postérieurs à l'extérieur des mains avant le poser.
			pied.x+=e*.021*remontée*(-1. if i==2 else 1.)
			pied.z+=e*(.09+.034*train)*sin(u*TAU-PI)*remontée
			souleve+=.042*e*remontée
			torsion*=1.44
		if b.blessure==i:
			souleve+=float(b.S.h)*(.094*e*remontée+.043*(1.-e))
			torsion+=.18*e*remontée
		if frottement>.001 and i==0:
			pied.z+=float(b.S.l)*frottement*(.033+.103*cos(part_action*TAU*3.1))
			souleve+=float(b.S.h)*.105*frottement*maxf(.0,-sin(part_action*TAU*3.1))
		pied.y=0.
		var point:=corps*pied
		var pose_au_sol:=phase<=appui and e>.001
		var orientation:=Basis.IDENTITY
		var repere:=squelette.global_basis.orthonormalized()
		if pose_au_sol and not fixe:
			# Verrouiller aussi la rotation du coussinet pendant la charge.
			if not contacts[i]:
				ancres[i]=point
				directions[i]=repere
			orientation=repere.inverse()*directions[i]
			point=ancres[i]
		elif not fixe and ancres[i].is_finite() and e>.001:
			if contacts[i]: ancres[i]=ancres[i]-point
			orientation=(repere.inverse()*directions[i]).slerp(Basis.IDENTITY,smoothstep(.0,.63,u))
			point+=ancres[i].slide(Vector3.UP)*(1.-smoothstep(.0,.63,u))*e
		contacts[i]=pose_au_sol
		var sol:=plancher
		if not fixe:
			sol=Relief.surface(b.partie.monde,point)-.007 if proche else (b.modele.global_transform*pied).y
			# Le centre seul enfonce le bord amont sur une pente transversale.
			# Tester le contour de la sole dans son orientation verrouillée.
			if proche and souleve<.055:
				var semelle:=squelette.global_basis*orientation
				var niveau:=sol
				for bord:Vector3 in p[5]:
					var decalage:Vector3=semelle*(m[5]*bord-m[6])
					niveau=maxf(niveau,Relief.surface(b.partie.monde,point+decalage)-decalage.y-.004)
				sol=lerpf(niveau,sol,smoothstep(.0,.055,souleve))
		point.y=sol+souleve*b.scale.y
		var trace:Decal=p[3]
		trace.visible=proche and souleve<.057 and not fixe
		if trace.visible: trace.global_position=Vector3(point.x,sol,point.z)
		_resoudre(i,point,torsion,orientation)
