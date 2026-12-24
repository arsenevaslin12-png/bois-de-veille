extends RefCounted
## Chaque besoin est une pression continue dans [0,1]. Le choix d'une
## ressource est séparé du déplacement et de l'animation qui le réalisent.
const PROFILS := {
	cerf    = {ration=1.,   eau=1.1, repos=.96, groupe=1.,   rayon=35., vue=31., seuil=-.64, nez=36., oreille=1.10},
	lievre  = {ration=1.26, eau=.72, repos=1.2, groupe=0.,   rayon=21., vue=15., seuil=-.77, nez=16., oreille=1.23},
	renard  = {ration=.89,  eau=.78, repos=1.1, groupe=0.,   rayon=47., vue=23., seuil=-.25, nez=41., oreille=1.15},
	sanglier= {ration=1.1,  eau=1.2, repos=.81, groupe=.62,  rayon=32., vue=14., seuil=-.28, nez=44., oreille=.84},
	loup    = {ration=.76,  eau=.89, repos=.78, groupe=.93,  rayon=76., vue=36., seuil=-.12, nez=55., oreille=1.14}
}
const MEMOIRE := 4. * 55. # Une heure de jeu standard dure 55 secondes.
var profil: Dictionary
var carnivore:=false
var faim := .38
var soif := .19
var fatigue := .17
var peur := 0.
var groupe := 0.
var territoire := 0.
var activite := .5
var heure_locale := 0.
var risques: Array[Dictionary] = []
var priorite := "nourriture"

var but_naturel := Vector3.INF


func initialiser(espece: String, phase: float) -> void:
	profil=PROFILS[espece]
	carnivore=espece in ["renard","loup"]
	faim+=.095*cos(phase)
	soif+=.11*sin(phase)
	fatigue+=.12*cos(phase*2.)

func avancer(dt: float, heure: float, tempete: float, allure: float, etat: String, distance: float, separation: float) -> void:
	heure_locale+=dt
	while not risques.is_empty() and heure_locale>=risques[0].fin: risques.pop_front()
	var aube:=exp(-pow((heure-7.)/2.26,2.))
	var soir:=exp(-pow((heure-17.8)/2.43,2.))
	activite=clampf((.24+.76*(aube+soir))*(1.-tempete*.76),0.,1.)
	var effort:=clampf(allure/6.,0.,1.4)
	var mange:=etat in ["fouille","mange","mulote"] or (not carnivore and etat=="broute")
	var repose:=etat in ["dort","blesse"]
	faim=clampf(faim+dt*(profil.ration*(.0028+.0022*effort)-(.024 if mange else 0.)),0.,1.)
	soif=clampf(soif+dt*(profil.eau*(.0023+.0029*effort)-(.058 if etat=="boit" else 0.)),0.,1.)
	fatigue=clampf(fatigue+dt*(profil.repos*(.0017+.0078*effort+.0007*tempete)-(.020 if repose else 0.)),0.,1.)
	peur=move_toward(peur,0.,dt*.041)
	groupe=smoothstep(4.5,16.,separation)*profil.groupe
	territoire=smoothstep(profil.rayon*.48,profil.rayon,distance)

func retenir(o: Vector3) -> void:
	peur=1.
	for i in range(risques.size()-1,-1,-1):
		if risques[i].pos.distance_squared_to(o)<49.: risques.remove_at(i)
	risques.append({pos=o,fin=heure_locale+MEMOIRE})
	if risques.size()>5: risques.pop_front()

func risque(o: Vector3) -> float:
	var r:=0.
	for danger in risques:
		var d:=Vector2(o.x-danger.pos.x,o.z-danger.pos.z).length()
		r=maxf(r,(1.-smoothstep(6.,29.,d))*smoothstep(0.,27.,danger.fin-heure_locale))
	return r

func sentir(o: Vector3, source: Vector3, vent: Vector3, tempete: float, intensite := 1.) -> float:
	var delta:=o-source
	delta.y*=.4
	var plume:=smoothstep(.20,.98,delta.normalized().dot(vent))
	var portee:float=profil.nez*(.09+.91*plume)*(1.-.41*tempete)*intensite
	return 1.-smoothstep(.46*portee,portee,delta.length())

func voir(avant: Vector3, direction: Vector3, lumiere: float, vitesse: float, accroupi: bool) -> float:
	var angle:=avant.dot(direction.normalized())
	if angle<profil.seuil: return 0.
	var mouvement:=smoothstep(.08,4.5,vitesse)
	var portee:float=profil.vue*(.44+.56*lumiere)*(.82+.61*mouvement)*(.56 if accroupi else 1.)
	return (1.-smoothstep(.40*portee,portee,direction.length()))*smoothstep(profil.seuil-.15,profil.seuil+.36,angle)

func choisir(tempete: float, blessure: bool, sentinelle: bool, sur_site: float) -> String:
	# La préférence en cours reçoit un léger bonus pour ne pas osciller à
	# chaque lecture des sens. L'urgence d'une blessure prime sur le groupe.
	var options:={
		"nourriture":minf(.86,faim*.93+.15) if carnivore else faim*1.14+.15, "eau":soif*1.21,
		"repos":fatigue+.39*(1.-activite)-peur*.42,
		"surveillance":(.74 if sentinelle else .18)+peur*.36,
		"exploration":.16+activite*.43, "groupe":groupe*1.34,
		"territoire":territoire*.96, "abri":tempete*1.53,
		"eviter":sur_site*1.36, "isolement":1.8 if blessure else 0.
	}
	var score:=-1.
	var choix:=""
	for besoin in options:
		var s:float=options[besoin]+(.065 if besoin==priorite else 0.)
		if s>score:
			score=s
			choix=besoin
	priorite=choix
	return choix

func ressource(b: Bete, origine: Vector3, besoin: String) -> Vector3:
	var w:=b.partie.monde
	var depart:=b.global_position
	var meilleur:=depart
	var score:=-INF
	# Dans les combes sans eau libre, la neige propre est une ressource.
	# La berge est préférée si elle se trouve à portée du domaine vital.
	if besoin=="eau" and w.voie(depart.x,depart.z).z<39.:
		var mini:=INF
		var point:=depart
		for i in range(0,w.c.ruisseau.size(),3):
			var q:Array=w.c.ruisseau[i]
			var r:=Vector3(q[0],q[2],q[1])
			var d:=depart.distance_squared_to(r)
			if d<mini:
				mini=d
				point=r
		var cote:=(depart-point).slide(Vector3.UP).normalized()
		for i in range(3,14):
			var bord:=point+cote*(.4*i)
			if w.voie(bord.x,bord.z).z>.06 and w.pente(bord.x,bord.z)<.62 and risque(bord)<.42 and not w.interdit(bord.x,bord.z,.62) and b.partie.troncs(bord,.77).is_empty():
				return bord
	var rayon:=17. if besoin in ["eviter","isolement","abri"] else 7.5 if besoin!="groupe" else 3.4
	for i in 12:
		var q:=origine+Vector3.BACK.rotated(Vector3.UP,b.phase+i*2.39996+heure_locale*.013)*rayon*(.43+.19*(i%4))
		if w.interdit(q.x,q.z,.65) or w.pente(q.x,q.z)>.57 or not b.partie.lieux.libre(q.x,q.z,2.2): continue
		var env:=w.voie(q.x,q.z)
		var qualite:=-.045*depart.distance_to(q)-5.*risque(q)-.43*w.pente(q.x,q.z)
		if besoin in ["abri","isolement"]: qualite+=env.w*3.
		elif besoin=="eau": qualite+=w.neige(q.x,q.z)*4.-minf(32.,env.z)*.022
		elif besoin=="repos": qualite+=1.-env.w
		elif besoin=="nourriture": qualite+=env.w-w.neige(q.x,q.z)*2.
		elif besoin=="eviter": qualite+=depart.distance_to(q)*.11
		if qualite>score and b.partie.troncs(q,.71).is_empty():
			meilleur=q
			score=qualite
	meilleur.y=w.sol(meilleur.x,meilleur.z)
	return meilleur
