extends SceneTree
## Lancer depuis work/quotidien/reprise_lan.ps1. Aucun paquet ne quitte la machine.
const PORT := 17858
var p: Partie
var role := ""
var phase := ""
var erreurs := 0

func _initialize() -> void: essai.call_deferred()

func ok(v: bool, texte: String) -> void:
	print("OK  " if v else "ECHEC  ",texte)
	if not v: erreurs += 1

func attendre(test: Callable, delai: int = 45000) -> bool:
	var fin := Time.get_ticks_msec()+delai
	while Time.get_ticks_msec()<fin:
		if test.call(): return true
		await process_frame
	return false

func essai() -> void:
	p = (load("res://principal.tscn") as PackedScene).instantiate()
	root.add_child(p)
	while not p.interface or not p.interface.prete: await process_frame
	role = p.arg.role
	phase = p.arg.phase
	p.arg.reseau = role
	p.mon_nom = "Essai" if role=="hote" else "Visiteur"
	var reseau := ENetMultiplayerPeer.new()
	if role=="hote":
		reseau.set_bind_ip("127.0.0.1")
		ok(reseau.create_server(PORT,1)==OK,"écoute en boucle locale")
		p.multiplayer.multiplayer_peer = reseau
		p.salon = [[1,p.mon_nom]]
		var indicateur := FileAccess.open(p.arg.marque,FileAccess.WRITE)
		indicateur.store_string("OK")
		indicateur.close()
		if not await attendre(func(): return p.salon.size()==2):
			quit(2)
			return
		if phase=="ecrire": p.lancer()
		else: p.sauvegarde.reprendre(true)
	else:
		if not await attendre(func(): return FileAccess.file_exists(p.arg.marque)):
			quit(3)
			return
		ok(reseau.create_client("127.0.0.1",PORT)==OK,"client en boucle locale")
		p.multiplayer.multiplayer_peer = reseau
	if not await attendre(func(): return p.en_jeu):
		print("ECHEC  partie non lancée")
		quit(4)
		return
	var h: Joueur = p.joueurs.values()[0]
	var a: Joueur = p.joueurs.values()[1]
	var q = p.quotidien
	print("Session ",role," ",phase,"  salon ",p.joueurs.keys())
	if phase=="ecrire":
		if role=="hote":
			p.jour = 1
			p.ciel.heure = 10.37
			p.veille._diffuser("station","porte",1)
			p.rpc_tous("_piece",["fusible",a.id,false,Vector3.ZERO])
			p.rpc_tous("_fusil",[])
			p.donner(a,{fusil=1,reserve=4})
			q.etat(a).soif = 73.
			q.etat(h).bois = 9
			q.etat(a).bois = 7
			q.etat(a).pile = 25.
			q.etat(a).raquettes = true
			p.eaux.filets[a.id] = 2
			p.lieux.foyers[0].feu = 0.
			p.monde.abattre(625,0)
			q.portes["poste"] = "cassee"
			q._diffuser_monde()
			q._envoyer()
			ok(await attendre(func(): return q.etat(a).eau==1,12000),"demande de boire reçue et appliquée par l’hôte")
			ok(p.sauvegarde.ecrire(),"sauvegarde réseau écrite")
			var d: Dictionary = p.sauvegarde._lire(p.sauvegarde.chemin(true))
			ok(d.jour==1 and d.portes.station and d.pieces.fusible[3]==1,"jour 2, porte ouverte et porteur par rang sur disque")
			ok(d.quotidien.sacs[1].filets==2 and d.quotidien.sacs[1].etat.eau==1,"inventaire de l’invité sur disque")
			ok(d.places[1].a_fusil and not d.places[0].a_fusil and not d.fusil,"propriétaire du fusil conservé sur disque")
			await create_timer(2.).timeout
		else:
			ok(await attendre(func(): return q.etat(a).soif>70. and a.porte=="fusible" and p.veille.sites.station.ouvert,12000),"état initial de l’invité")
			p.demander("quotidien",["boire"])
			ok(await attendre(func(): return q.etat(a).eau==1,7000),"boisson confirmée par l’hôte")
			await create_timer(.62).timeout
	else:
		ok(await attendre(func(): return p.jour==1 and q.etat(a).bois==7,6000),"reprise de la seconde journée")
		ok(p.veille.sites.station.ouvert and p.veille.sites.poste.ouvert and q.portes.get("poste")=="cassee","porte ouverte et serrure cassée")
		ok(a.porte=="fusible" and p.pieces.fusible.porteur==a.id and h.porte=="","porteur remappé sur les nouveaux identifiants")
		ok(a.a_fusil and not h.a_fusil and not p.fusil_libre and a.cartouches==5 and a.reserve==4,"fusil et cartouches rendus à son seul propriétaire")
		ok(q.etat(a).bois==7 and q.etat(h).bois==9 and q.etat(a).eau==1 and q.etat(a).raquettes and q.etat(a).pile==25.,"sacs séparés et équipement de l’invité")
		ok(p.eaux.filets.get(a.id,0)==2 and p.monde.coupes.has(625) and p.lieux.foyers[0].feu==0.,"poissons, sapin et foyer froid")
		ok(absf(p.ciel.heure-10.37)<.6 and p.recit.d.jour==1,"heure et journée du meneur")
		if role=="invite":
			p.demander("quotidien",["fabriquer",0])
		ok(await attendre(func(): return q.etat(a).planches==1 and q.etat(a).bois==5,8000),"bricolage autorisé après reprise")
		await create_timer(1.25 if role=="hote" else .45).timeout
	print("FIN ",role," ",phase," erreurs=",erreurs)
	await Sons.terminer_essai()
	quit(1 if erreurs else 0)
