extends Node
## Deux véritables pairs ENet sur la boucle locale. Le premier franchissement
## se déroule à vitesse de jeu, les suivants vérifient les états persistants.
var P: Partie
var erreurs:=0

func attendre(condition: Callable, duree:=24.) -> bool:
	var limite:=Time.get_ticks_msec()+int(duree*1000.)
	while Time.get_ticks_msec()<limite:
		if condition.call(): return true
		await get_tree().process_frame
	return false

func verifier(v:bool,nom:String) -> bool:
	print("FENETRE RESEAU ","OK " if v else "ECHEC ",nom)
	if not v: erreurs+=1
	return v

func _ready() -> void:
	if P.arg.reseau=="hote":
		if verifier(P.creer(),"écoute sur la boucle locale") and verifier(await attendre(func():return P.salon.size()==2,100.),"invité connecté"):
			P.lancer()
			await hote()
	else:
		P.chercher()
		if verifier(await attendre(func(): return P.trouvees.size()>0,100.),"hôte détecté"):
			P.rejoindre("127.0.0.1")
			if verifier(await attendre(func():return P.en_jeu,40.),"départ commun"): await invite()
	await Sons.terminer_essai()
	print("FENETRE RESEAU BILAN ",P.arg.reseau," erreurs=",erreurs)
	get_tree().quit(1 if erreurs else 0)

func hote() -> void:
	var f:=P.fenetres
	var w:=P.wendigo
	var cle:="meules/0"
	P.ciel.heure=21.4
	P.moi.invul=999.
	await get_tree().create_timer(1.).timeout
	verifier(w.entree.demarrer(cle,true),"approche côté hôte")
	verifier(await attendre(func():return f.etats.get(cle,0)==1),"impact transmis")
	verifier(await attendre(func():return w.etat=="film" and P.lieux.dedans(w.position)=="meules"),"entrée côté hôte")
	await get_tree().create_timer(1.).timeout
	for id in f.baies:
		f.modifier(id,3)
	verifier(not w.entree.demarrer(cle,true),"seconde tentative bloquée")
	verifier(await attendre(func():return f.etats.get(cle,0)==1,16.),"l'invité décloue la baie sans la réparer")
	verifier(await attendre(func():return P.joueurs.size()==1,16.),"déconnexion propre")

func invite() -> void:
	var f:=P.fenetres
	var w:=P.wendigo
	var cle:="meules/0"
	var b:Dictionary=f.baies[cle]
	P.moi.invul=999.
	verifier(await attendre(func():return w.entree.id==cle and w.entree.temps>3.75 and b.buee and b.buee.visible),"buée et approche côté invité")
	verifier(await attendre(func():return f.etats.get(cle,0)==1 and not b.vitre.visible and b.vent and b.vent.emitting),"éclats et courant d'air côté invité")
	verifier(await attendre(func():return w.etat=="film" and P.lieux.dedans(w.global_position)=="meules"),"entrée répliquée côté invité")
	verifier(await attendre(func():return f.etats.size()==26 and f.etats.values().all(func(n):return n==3)),"26 vitres barricadées et brisées")
	P.moi.position=b.centre-b.normal*1.41
	P.moi.position.y=b.plancher+.06
	P.moi.velocity=Vector3.ZERO
	P.moi.rotation.y=atan2(-b.normal.x,-b.normal.z)
	await get_tree().create_timer(.92).timeout
	P.demander("quotidien",["camp",false])
	verifier(await attendre(func():return f.etats.get(cle,0)==1 and P.quotidien.etat(P.moi).planches==1,8.),"réponse de l'hôte et planche rendue")
	await get_tree().create_timer(.45).timeout
