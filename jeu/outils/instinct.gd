extends RefCounted
func lancer(e:Node) -> void:
	var p:Partie=e.P
	p.set_process(false)
	seed(22122026)
	p.wendigo.visible=false
	p.bruits.clear()
	p.moi.set_physics_process(false)
	p.moi.mort=true
	p.moi.position=Vector3(0.,p.monde.sol(0.,149.),153.)
	var centre:=Vector3(0.,p.monde.sol(0.,149.),149.)
	p.pistes.vider()
	var maxi:=0.
	for b in p.betes:
		maxi=maxf(maxi,p.monde.pente(b.maison.x,b.maison.z))
	print("Pente maximale au départ ", snappedf(rad_to_deg(atan(maxi)),.1), " deg")
	e.verification(maxi<=.48,"emplacements de repos praticables pour les 27 animaux")
	for b in p.betes:
		b.activite(200.,200.)
		b.t=5.
		b.etat="broute"
		b.v=0.
		b.vit=0.
		b.global_position=centre+Vector3.RIGHT*100.
	for i in 3:
		var b:=p.betes[i]
		b.activite(6.,6.)
		b.position=centre+Vector3.RIGHT*(i-1)*1.6
	p.betes[2].signaler(centre+Vector3.BACK*14.,false)
	e.verification(p.betes.slice(0,3).all(func(b):return b.etat=="guette"),"la harde relève la tête")
	p.betes[1].signaler(centre+Vector3.BACK*5.,true)
	e.verification(p.betes.slice(0,3).all(func(b):return b.etat=="fuit" and b.but.z<b.position.z),"fuite de groupe à partir d'une biche")
	var cerf:=p.betes[0]
	var loup:Bete=p.betes.filter(func(b):return b.espece=="loup")[0]
	loup.activite(5.,5.)
	loup.position=centre
	p.pistes.marquer(cerf,centre+Vector3.RIGHT*2.,1.4)
	cerf.vie-=1.
	p.pistes.marquer(cerf,centre+Vector3.LEFT*8.,2.)
	loup.flair_t=0.
	loup.penser(.03)
	e.verification(loup.etat=="piste" and loup.but.x<0.,"le loup suit le sang malgré une piste plus proche")
	var loup2:Bete=p.betes.filter(func(b):return b.espece=="loup")[1]
	loup2.activite(5.,5.)
	loup2.position=centre+Vector3.RIGHT*1.6
	loup2.flair_t=0.
	loup2.penser(.03)
	e.verification(loup2.etat=="piste" and loup2.but.x<0.,"meute sur la même voie")
	loup.activite(200.,200.)
	loup2.activite(200.,200.)
	# La harde a fui. Elle ne doit plus occuper les appuis du renard et du sanglier.
	for i in 3: p.betes[i].activite(200.,200.)
	var renard:Bete=p.betes.filter(func(b):return b.espece=="renard")[0]
	var lievre:Bete=p.betes.filter(func(b):return b.espece=="lievre")[0]
	renard.activite(5.,5.)
	renard.position=centre+Vector3.RIGHT
	lievre.position=centre
	lievre.activite(5.,5.)
	lievre.croiser()
	e.verification(lievre.etat=="fuit","le lièvre détale devant le renard")
	lievre.activite(200.,200.)
	renard.t=0.
	renard.veto=0.
	renard.penser(.04)
	e.verification(renard.etat=="mulote","mulotage")
	var sanglier:Bete=p.betes.filter(func(b):return b.espece=="sanglier")[0]
	sanglier.activite(5.,5.)
	sanglier.position=centre-Vector3.RIGHT*2.
	sanglier.t=0.
	sanglier.veto=0.
	sanglier.penser(.04)
	sanglier.bouger(.04)
	e.verification(sanglier.etat=="fouille" and sanglier.ap.current_animation=="fouille","fouissage animé")
	for i in 90:
		renard.penser(.025)
		renard.bouger(.025)
		sanglier.penser(.025)
		sanglier.bouger(.025)
		if i%6==0: await e.img(1)
	e.verification(p.pistes.signes.any(func(a):return a[0]=="fouille"),"la neige est retournée")
	p.wendigo.visible=true
	p.wendigo.position=centre+Vector3.BACK*13.
	loup.activite(5.,5.)
	loup.croiser()
	sanglier.croiser()
	e.verification(sanglier.etat=="fuit" and loup.etat=="fuit","prédateur et gibier fuient le Wendigo")
