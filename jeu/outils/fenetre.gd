extends RefCounted
## L'essai tourne sur les maisons réellement instanciées. Les requêtes
## physiques attendent la mise à jour des CollisionObject3D par le serveur.
var p: Partie
var w: Wendigo
var e: Node
var controles:=0
var erreurs:=0

func verifier(v:bool,nom:String) -> void:
	controles+=1
	if not v:
		erreurs+=1
		print("FENETRE ECHEC ",nom)

func executer(n:int) -> void:
	for i in n:
		p.t_jeu+=1./24.
		w.penser(1./24.)
		w.bouger(1./24.)

func placer(b:Dictionary) -> void:
	p.moi.position=b.centre-b.normal*1.35
	p.moi.position.y=b.plancher+.015
	p.moi.velocity=Vector3.ZERO
	p.moi.rotation.y=atan2(-b.normal.x,-b.normal.z)
	p.moi.lampe_on=false

func traverse(b:Dictionary) -> bool:
	var o:Vector3=b.centre
	return p.vue(o-b.normal*.274,o+b.normal*.274)

func tester(essai:Node) -> void:
	e=essai
	p=e.P
	w=p.wendigo
	var fen=p.fenetres
	var j:=p.moi
	p.set_process(false)
	j.set_physics_process(false)
	e.heure(22.)
	var sac:Dictionary=p.quotidien.etat(j)
	for f in p.lieux.foyers: f.feu=0.
	var total:=0
	for id in fen.baies:
		var b:Dictionary=fen.baies[id]
		placer(b)
		var nom:String=b.nom
		p.bruits.clear()
		w.sens.oublier()
		sac.planches=1
		verifier(not traverse(b),id+" verre initialement solide")
		verifier(fen.cible(j)==id,id+" détection depuis la pièce")
		p.quotidien._camp(j,sac,false)
		verifier(sac.planches==0 and fen.etats.get(id,0)==2 and not w.entree.demarrer(id,true),id+" planche intacte")
		p.quotidien._camp(j,sac,false)
		verifier(w.entree.demarrer(id,true),id+" démarrage")
		executer(105)
		verifier(b.buee and b.buee.visible and w.entree.main>.97,id+" main et condensation")
		var nez:Vector3=b.g.to_local(w.to_global(w.p[w.id.tete]+(w.q[w.id.tete]*w.rq[w.id.tete].inverse())*Vector3(0,-.10,.40)))
		var prise:Vector3=b.g.to_local(w.to_global(w.p[w.id.mainD]))
		verifier(absf(nez.z)<.03,id+" museau contre la vitre "+str(nez))
		verifier(prise.distance_to(Vector3(b.largeur*.148,.10,.085))<.035,id+" poignet au point d'appui "+str(prise))
		# Extrémité mesurée sur le GLB, relativement au pivot de la main.
		var doigt:Vector3=b.g.to_local(w.to_global(w.p[w.id.doigt1cD]))
		verifier(doigt.z>=-.001 and doigt.z<.032,id+" doigt posé côté extérieur "+str(doigt))
		if id=="meules/0":
			print("FENETRE nez à ",nez," main à ",prise)
			p.quotidien._camp(j,sac,false)
			executer(60)
			verifier(w.etat!="fenetre" and fen.etats.get(id,0)==2 and b.vitre.visible,id+" opposition en cours")
			p.quotidien._camp(j,sac,false)
			w.entree.demarrer(id,true)
			executer(105)
		executer(56)
		await p.get_tree().physics_frame
		verifier(traverse(b),id+" ouverture physique après impact")
		verifier(not b.vitre.visible and fen.etats.get(id,0)==1 and b.vent and b.vent.emitting,id+" verre arraché et neige")
		verifier(fen.debris.get_child_count()>=22,id+" éclats physiques")
		j.chaleur=75.
		p.quotidien._corps(j,sac,2.)
		verifier(j.chaleur<75.,id+" refroidissement")
		executer(101)
		var position:Vector3=b.g.to_local(w.global_position)
		var ici:=p.lieux.dedans(w.global_position)
		verifier(ici==nom and position.z< -1. and w.etat=="film",id+" passage dans "+nom+", reçu "+ici+" "+str(position))
		p.quotidien._camp(j,sac,false)
		await p.get_tree().physics_frame
		verifier(not traverse(b) and fen.etats.get(id,0)==3 and fen.perte(j.position)==0. and not b.vent.emitting,id+" fermeture physique et abri")
		p.quotidien._camp(j,sac,false)
		verifier(fen.etats.get(id,0)==1 and sac.planches==1,id+" retrait sans réparer la vitre")
		fen._appliquer(id,3,false)
		total+=1
		print("FENETRE ",id," entrée ",position," intérieur ",ici)
	var sauvegarde:Dictionary=p.sauvegarde.instantane()
	fen.restaurer({})
	verifier(fen.etats.is_empty(),"réinitialisation")
	p.quotidien.restaurer(sauvegarde.quotidien)
	verifier(fen.etats.size()==total and fen.etats.values().all(func(code): return code==3),"reprise des vitres et planches")
	fen.restaurer({})
	var premier:Dictionary=fen.baies["meules/0"]
	placer(premier)
	w.entree.piece=""
	w.entree.sortie=""
	w.entree.attente=0.
	w.entree.cadence=0.
	w.passer("rode",32.)
	w.global_position=premier.centre+premier.normal*5.6
	w.position.y=w.sol(w.position.x,w.position.z)
	w.rotation.y=atan2(-premier.normal.x,-premier.normal.z)
	p.bruit(j.position,24.)
	executer(4)
	verifier(w.etat=="fenetre" and not w.entree.pose,"décision autonome sur bruit intérieur")
	executer(66)
	p.lieux.foyers[0].feu=340.
	executer(58)
	verifier(w.etat!="fenetre" and fen.etats.is_empty(),"remonter le feu le repousse")
	print("FENETRE BILAN ",total," baies, ",controles-erreurs,"/",controles," contrôles, erreurs=",erreurs)
	e.verification(erreurs==0 and total==26,"fenetre")
