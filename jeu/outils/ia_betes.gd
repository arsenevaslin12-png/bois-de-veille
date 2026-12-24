extends RefCounted
## Avance les vrais contrôleurs, déplacements, besoins et traces sans attendre
## une journée au mur. Les tests de perception rejouent ensuite une scène fixe.
func tester(e: Node) -> void:
	var p:Partie=e.P
	p.set_process(false)
	p.ciel.vitesse=0.
	p.moi.set_physics_process(false)
	p.moi.mort=true
	p.wendigo.visible=false
	p.bruits.clear()
	p.vivants.vider()
	seed(4231226)
	var origine:=Vector3(0.,p.monde.sol(0.,149.),149.)
	p.moi.position=origine-Vector3.FORWARD*35.
	var fichier:=FileAccess.open("%s/journee_faune.csv"%p.arg.sortie,FileAccess.WRITE)
	fichier.store_line("espece,heure,etat,choix,faim,soif,fatigue,peur,groupe,territoire,distance_m")
	var sujets:={}
	for b in p.betes:
		b.activite(200.,200.)
		b.etat="broute"
		b.v=0.
		b.vit=0.
		if not sujets.has(b.espece): sujets[b.espece]=b
	var cout_total:=0
	var decisions:=0
	for b:Bete in sujets.values():
		p.pistes.vider()
		b.activite(60.,140.)
		b.besoins.initialiser(b.espece,1.43)
		b.besoins.faim=.57
		b.besoins.soif=.36
		b.besoins.fatigue=.25
		b.besoins.risques.clear()
		b.besoins.heure_locale=0.
		b.t=.0
		b.position=b.maison
		b.phase=1.43
		b.rotation.y=.72
		b.veille_prochaine=2.8
		b.besoins.peur=0.
		b.besoins.priorite="nourriture"
		b.besoins.but_naturel=Vector3.INF
		b.milieu=0.
		b.accumule=0.
		b.prochain_cap=0.
		b.mord=0.
		b.veto=0.
		b.detour_t=0.
		var vus:={}
		var hivers:=0
		var avant:=b.position
		var marche:=.0
		var haut:=Vector3.ZERO
		var bas:=Vector3.ONE
		for i in 5280:
			p.t_jeu+=.25
			p.vivants.horloge+=.25
			p.ciel.heure=i/220.
			p.vivants.tempete=1. if i>=1700 and i<1920 else .0
			p.vivants.vent=Vector3.RIGHT.rotated(Vector3.UP,i*.003)
			if i==2400: b.signaler(b.position+Vector3.RIGHT*4.,true)
			var debut:=Time.get_ticks_usec()
			b.penser(.25)
			cout_total+=Time.get_ticks_usec()-debut
			decisions+=1
			b.bouger(.25)
			marche+=avant.distance_to(b.position)
			avant=b.position
			var n:=b.besoins
			var valeurs:=Vector3(n.faim,n.soif,n.fatigue)
			haut=haut.max(valeurs)
			bas=bas.min(valeurs)
			vus[n.priorite]=true
			if p.vivants.tempete>.9 and n.priorite=="abri": hivers+=1
			if i%110==0:
				fichier.store_line("%s,%.1f,%s,%s,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.1f"%[b.espece,p.ciel.heure,b.etat,n.priorite,n.faim,n.soif,n.fatigue,n.peur,n.groupe,n.territoire,marche])
		var amplitude:=haut-bas
		print("JOURNEE ",b.espece," choix=",vus.keys()," amplitude=",amplitude," metres=",snappedf(marche,.1)," abri=",hivers)
		e.verification(marche>20. and amplitude.x>.11 and amplitude.y>.15 and amplitude.z>.09 and vus.has("eau") and vus.has("repos") and hivers>0,b.espece+" · cycle complet, départ vers l'eau, repos et abri")
		var n:=b.besoins
		var parfum:=n.sentir(origine,origine-Vector3.RIGHT*11.,Vector3.RIGHT,0.)
		var contraire:=n.sentir(origine,origine-Vector3.RIGHT*11.,Vector3.LEFT,0.)
		e.verification(parfum>contraire+.3 and n.voir(Vector3.RIGHT,Vector3.LEFT*5.,1.,3.,false)==0. and n.voir(Vector3.RIGHT,Vector3.RIGHT*8.,1.,4.,false)>n.voir(Vector3.RIGHT,Vector3.RIGHT*8.,.1,0.,true),b.espece+" · vent, angle de vue, éclairage, mouvement")
		n.retenir(origine)
		n.avancer(140.,10.,0.,0.,"dort",0.,0.)
		var prudent:=n.risque(origine)>.65 and n.risque(origine+Vector3.RIGHT*40.)==0.
		n.avancer(90.,11.,0.,0.,"dort",0.,0.)
		e.verification(prudent and n.risque(origine)==0.,b.espece+" · évitement local pendant plusieurs heures puis oubli")
		b.activite(180.,180.)
	fichier.close()
	print("COUT PENSER ",decisions," appels, moyenne ",snappedf(float(cout_total)/decisions,.01)," microsecondes par animal actif, hors déplacement et rendu")
	p.vivants.vider()
	p.vivants.ajouter(origine)
	var ordre:=[]
	for age in [0.,10.,25.,50.]:
		p.vivants.horloge=age
		for espece in ["corneille","renard","loup","wendigo"]:
			if not p.vivants.repas(origine,espece,8.).is_empty() and not espece in ordre: ordre.append(espece)
		e.verification(ordre.size()==int([0.,10.,25.,50.].find(age))+1,"ordre d'accès au repas à %d s"%age)
	e.verification(ordre==["corneille","renard","loup","wendigo"],"corneilles, renard, loups, puis Wendigo")
	var renard:Bete=sujets.renard
	var loup:Bete=sujets.loup
	renard.activite(7.,7.)
	renard.position=origine+Vector3.RIGHT*.9
	renard.etat="broute"
	e.verification(renard._charogne() and renard.etat=="mange","le renard mange à portée de la viande")
	renard.penser(4.91)
	e.verification(renard.etat=="cache","le renard repart avec un morceau")
	renard.activite(180.,180.)
	loup.activite(6.,6.)
	loup.position=origine-Vector3.RIGHT*.8
	p.vivants.horloge=65.
	loup.etat="broute"
	e.verification(loup._charogne() and loup.etat=="mange","le loup est à portée de la viande")
	loup.penser(8.7)
	e.verification(p.vivants.viandes.is_empty(),"consommation effective et disparition de l'appât")
	var cerf:Bete=sujets.cerf
	cerf.activite(4.,4.)
	cerf.position=origine+Vector3.BACK*3.4
	cerf.etat="broute"
	cerf.vie=cerf.S.vie
	p.pistes.vider()
	loup.position=origine
	loup.rotation.y=0.
	loup.besoins.faim=.73
	loup.milieu=0.
	loup.cible=null
	loup.etat="broute"
	loup.mord=-1.
	loup.penser(.03)
	e.verification(loup.etat=="chasse" and loup.proie==cerf,"un loup affamé chasse le cerf aperçu")
	cerf.position=origine+Vector3.BACK*1.52
	loup.penser(.03)
	e.verification(cerf.vie<cerf.S.vie and cerf.etat=="fuit" and p.pistes.signes.any(func(a):return a[0]=="sang"),"morsure, sang et fuite du cerf blessé")
	loup.activite(140.,140.)
	cerf.etat="broute"
	cerf.t=0.
	cerf.penser(.05)
	e.verification(cerf.besoins.priorite=="isolement","le blessé cherche un lieu à l'écart de la harde")
	cerf.position=cerf.but
	cerf.penser(.05)
	e.verification(cerf.etat=="blesse","le cerf blessé se couche à destination")
	cerf.activite(140.,140.)
	loup.activite(6.,6.)
	p.moi.mort=false
	p.moi.position=origine
	p.moi.rotation.y=0.
	p.bruits.clear()
	p.pistes.vider()
	p.vivants.tempete=0.
	p.ciel.heure=13.
	loup.position=origine+Vector3.FORWARD*7.
	loup.rotation.y=0.
	loup.etat="broute"
	loup.milieu=0.
	loup.mord=-1.
	loup.penser(.05)
	e.verification(loup.etat=="encercle","le loup détecte un joueur et le contourne")
	for i in 24: loup.penser(.05)
	e.verification(loup.etat=="fuit","un regard soutenu fait reculer le loup")
	loup.activite(140.,140.)
	var sanglier:Bete=sujets.sanglier
	sanglier.activite(3.,3.)
	sanglier.position=origine+Vector3.FORWARD*2.
	sanglier.rotation.y=0.
	sanglier.mord=-.1
	sanglier.milieu=0.
	sanglier.etat="broute"
	sanglier.penser(.05)
	e.verification(sanglier.etat=="charge","sanglier surpris de très près")
	var charges:=1
	var etat_avant:="charge"
	for i in 200:
		sanglier.penser(.05)
		if sanglier.etat=="charge" and etat_avant!="charge": charges+=1
		etat_avant=sanglier.etat
		if etat_avant=="fuit": break
	e.verification(sanglier.etat=="fuit" and charges<=2,"une ou deux charges, puis fuite (%d)"%charges)
	if p.arg.has("preuves_faune"):
		p.interface.visible=false
		p.cam.make_current()
		p.moi.position=origine+Vector3(3.9,.2,.3)
		p.moi.visible=false
		p.monde.suivre(origine)
		cerf.position=origine
		cerf.rotation.y=0.
		cerf.activite(4.,4.)
		cerf.etat="blesse"
		cerf.v=0.
		cerf.vit=0.
		cerf.regard=0.
		sanglier.activite(140.,140.)
		p.cam.position=p.moi.position+Vector3.UP*.95
		p.cam.fov=52.
		p.cam.look_at(origine+Vector3.UP*.61)
		for i in 75:
			cerf.bouger(1./30.)
			await e.img(1)
		await e.photo("cerf-au-repos")
	await e.img(1)
