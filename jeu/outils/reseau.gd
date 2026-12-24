extends Node
## Deux copies du jeu sur le même PC : --reseau=hote ou --reseau=invite
var P: Partie
func photo(n: String) -> void:
	if DisplayServer.get_name()=="headless": return
	for i in 3: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/r-%s.png" % [P.arg.sortie, n])
func ok(n: String, v) -> void: print("%s  %s" % ["OK   " if v else "RATÉ ", n])
func att(f: Callable, s := 25.) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.:
		if f.call(): return true
		await get_tree().process_frame
	return false
func terrain_abri() -> bool:
	# Partir du lieu vérifié en solo, puis chercher un aperçu vert sur le
	# versant si le décor a changé. La construction reste soumise à l’hôte.
	var j:=P.moi
	for r in range(0,80,2):
		for x in range(23-r,24+r,2):
			for z in range(-55-r,-54+r,2):
				if maxi(absi(x-23),absi(z+55))!=r: continue
				if P.monde.pente(x,z)>.25 or P.monde.interdit(x,z,.6): continue
				if not P.troncs(Vector3(x,0,z),.7).is_empty(): continue
				j.position=Vector3(x,P.monde.sol(x,z)+.1,z)
				j.velocity=Vector3.ZERO
				j.rotation.y=0.
				if not P.survie.proposition(j,"abri").ok: continue
				P.monde.suivre(j.position)
				await get_tree().create_timer(1.).timeout
				if j.action.get("k","")=="batir" and j.plan=="abri":
					print("Aperçu de l’abri validé à ",j.position)
					return true
	return false
func _ready() -> void:
	var g: Vector3 = P.lieux.L.camp.p
	if P.arg.reseau == "hote":
		P.mon_nom = "Marc"
		ok("partie ouverte", P.creer())
		ok("un invité arrive", await att(func(): return P.salon.size() == 2, 90.))
		P.lancer()
		await get_tree().create_timer(3.).timeout
		P.moi.global_position = g + Vector3(6, 1, 7)
		P.moi.rotation.y = .7
		var a: Joueur = P.joueurs.values().filter(func(j): return not j.local)[0]
		var id_invite:=a.id
		ok("l'invité est près de moi", await att(func(): return a.global_position.distance_to(P.moi.global_position) < 6.))
		ok("il bande son arc", await att(func(): return a.arme_vue == "arc" and a.tend_vue > .8))
		P.moi.look_at(Vector3(a.global_position.x, P.moi.global_position.y, a.global_position.z))
		await photo("hote-arc")
		ok("sa flèche part chez moi", await att(func(): return P.fleches.size() > 0))
		ok("il prend le fusible", await att(func(): return a.porte == "fusible"))
		await photo("hote-piece")
		P.rpc_tous("_terre", [a.id])
		await get_tree().create_timer(2.).timeout
		P.moi.global_position = a.global_position + Vector3(1., .2, 0)
		P.moi.look_at(Vector3(a.global_position.x, P.moi.global_position.y, a.global_position.z))
		await get_tree().create_timer(.5).timeout
		await photo("hote-terre")
		print("action : ", P.moi.action.get("tx", "RIEN"))
		P.auto_e = true
		ok("je le relève", await att(func(): return a.terre <= 0.))
		P.auto_e = false
		P.ciel.heure = 21.
		P.wendigo.global_position = P.moi.global_position + Vector3(-4, 0, -4)
		P.wendigo.visible = true
		P.wendigo.passer("guette", 9.)
		await get_tree().create_timer(3.).timeout
		await photo("hote-wendigo")
		ok("silence décidé par l’hôte", P.silence and P.petite_faune.silence)
		ok("procession visible côté hôte",await att(func(): return P.secte.phase!=0 and P.secte.groupe[0].visible,4.))
		P.veille._diffuser("poste","porte",P.moi.id)
		ok("deux variantes dans la partie", a.variante!=P.moi.variante)
		ok("arbre abattu par l’invité",await att(func(): return P.monde.coupes.has(625),40.))
		P.ciel.heure = 11.
		ok("l’invité porte trois rondins",await att(func(): return a.rondins==3,20.))
		ok("abri partagé",await att(func(): return P.lieux.abris.size()==1,25.))
		ok("rondin déposé",await att(func(): return P.joueurs.has(id_invite) and P.joueurs[id_invite].rondins==0 and P.survie.piles.size()==1,15.))
		ok("ligne de l’invité visible chez l’hôte",await att(func(): return P.eaux.lignes.has(id_invite),20.))
		ok("touche décidée chez l’hôte",await att(func(): return P.eaux.prises.get(id_invite,{}).get("touche",false),15.))
		ok("prise et stock côté hôte",await att(func(): return P.eaux.entieres.get(id_invite,0)==1 and P.eaux.bancs[2].stock==6,6.))
		ok("remontée de la truite chez l’hôte",P.eaux.remontees.has(id_invite))
		ok("filet côté hôte",await att(func(): return P.eaux.filets.get(id_invite,0)==1,6.))
		ok("l'invité est parti proprement", await att(func(): return P.joueurs.size() == 1, 30.))
	else:
		P.mon_nom = "Lina"
		P.chercher()
		ok("partie trouvée toute seule", await att(func(): return P.trouvees.size() > 0, 60.))
		P.rejoindre(P.trouvees.keys()[0] if P.trouvees.size() else "127.0.0.1")
		ok("la partie commence", await att(func(): return P.en_jeu, 60.))
		await get_tree().create_timer(4.).timeout
		P.moi.global_position = g + Vector3(3.5, 1, 4.2)
		P.moi.rotation.y = 2.2
		P.moi.armes.choisir("arc")
		await get_tree().create_timer(1.).timeout
		P.moi.tire = true
		await get_tree().create_timer(4.).timeout
		await photo("invite-arc")
		P.moi.tire = false
		await get_tree().create_timer(1.).timeout
		P.demander("prendre", ["fusible"])
		ok("j'ai le fusible", await att(func(): return P.moi.porte == "fusible"))
		ok("je tombe", await att(func(): return P.moi.terre > 0.))
		ok("on me relève", await att(func(): return P.moi.terre <= 0., 30.))
		ok("je vois le Wendigo", await att(func(): return P.wendigo.visible and P.wendigo.global_position.distance_to(P.moi.global_position) < 40.))
		ok("les oiseaux se taisent chez l’invité",await att(func(): return P.silence and P.petite_faune.silence,3.))
		ok("la nuit est la même", await att(func(): return P.ciel.nuit() > .5))
		ok("procession visible côté invité",await att(func(): return P.secte.phase!=0 and P.secte.groupe[0].visible,4.))
		P.moi.look_at(Vector3(P.wendigo.global_position.x, P.moi.global_position.y, P.wendigo.global_position.z))
		P.moi.lampe_on = true
		await get_tree().create_timer(1.5).timeout
		await photo("invite-wendigo")
		await get_tree().create_timer(2.).timeout
		ok("position de la porte partagée",await att(func(): return P.veille.sites.poste.ouvert,4.))
		P.demander("poser",[P.moi.position])
		ok("fusible déposé",await att(func(): return P.moi.porte==""))
		P.moi.position = P.survie.base(625)+Vector3(0,.35,1.35)
		P.moi.rotation.y = 0.
		await get_tree().create_timer(1.).timeout
		P.auto_e = true
		ok("pile de bois après la chute",await att(func(): return P.survie.piles.size()==1,14.))
		P.auto_e = false
		P.auto_dir = Vector2(0,-1)
		await get_tree().create_timer(.39).timeout
		P.auto_dir = Vector2.ZERO
		P.auto_e = true
		ok("transport synchronisé",await att(func(): return P.moi.rondins==3,10.))
		P.auto_e = false
		ok("emplacement proposé par le jeu",await terrain_abri())
		P.auto_e = true
		ok("deux rondins consommés pour l’abri",await att(func(): return P.lieux.abris.size()==1 and P.moi.rondins==1,12.))
		P.auto_e = false
		P.demander("deposer")
		ok("dernier rondin posé",await att(func(): return P.moi.rondins==0 and P.survie.piles.size()==1,6.))
		ok("six décisions répliquées",P.secte.esprits.all(func(a): return a.has("net") and a.net.size()==7))
		ok("bancs répliqués et tactique reçue",P.eaux.mises_a_jour>10 and P.wendigo.net.size()>=12)
		P.moi.position=P.eaux.TROU+Vector3(-1.3,.15,0.)
		P.moi.velocity=Vector3.ZERO
		P.moi.rotation.y=-PI/2.
		await get_tree().create_timer(.85).timeout
		P.demander("pecher",[2])
		ok("canne reçue",await att(func(): return P.eaux.lignes.has(P.moi.id),5.))
		ok("touche reçue",await att(func(): return P.eaux.prises.get(P.moi.id,{}).get("touche",false),15.))
		await get_tree().create_timer(.47).timeout
		P.demander("ferrer")
		ok("prise et stock côté invité",await att(func(): return P.eaux.entieres.get(P.moi.id,0)==1 and P.eaux.bancs[2].stock==6,4.))
		ok("remontée de la truite chez l’invité",P.eaux.remontees.has(P.moi.id))
		await get_tree().create_timer(.95).timeout
		P.demander("vider_truite")
		ok("filet côté invité",await att(func(): return P.eaux.filets.get(P.moi.id,0)==1,4.))
		await get_tree().create_timer(.85).timeout
	await Sons.terminer_essai()
	get_tree().quit()
