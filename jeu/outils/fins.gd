extends RefCounted
## Les trajets entre sites sont raccourcis. Le geste doit réellement être proposé par Partie.actions,
## puis validé par le même chemin que l'appui sur E. Les essais trajet et batiments couvrent la marche.
var p:Partie
var journal:=[]
var silhouette:=CapsuleShape3D.new()

func _init()->void:
	silhouette.radius=.27
	silhouette.height=1.58

func _libre(o:Vector3)->bool:
	var q:=PhysicsShapeQueryParameters3D.new()
	q.collision_mask=1
	q.shape=silhouette
	q.transform=Transform3D(Basis.IDENTITY,o+Vector3.UP*.90)
	return p.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func trouver(o:Vector3,site:String,k:String,nom:String,executer:=true)->bool:
	var j:=p.moi
	var derniers:={}
	for rayon in [.96,1.37,.64,1.7,.32]:
		for i in 16:
			var axe:=Vector3(sin(TAU*i/16.),0.,cos(TAU*i/16.))
			var ici:Vector3=o+axe*rayon
			if site!="" and p.lieux.L.has(site) and site!="camp":
				ici.y=p.lieux.L[site].noeud.global_position.y+.04
				if site=="gare": ici.y+=.3
				if p.veille.sites.has(site): ici.y+=p.veille.sites[site].hauteur
			else: ici.y=p.monde.sol(ici.x,ici.z)+.1
			if not _libre(ici): continue
			j.global_position=ici
			j.velocity=Vector3.ZERO
			j.rotation.y=atan2(axe.x,axe.z)
			j.pitch=atan2(o.y-ici.y-j.hauteur,rayon)
			var a:=p.actions(j)
			if a.is_empty(): continue
			var b:Array=a.get("a",[])
			derniers[a.tx]=true
			if k!=a.k or (nom!="" and nom not in b): continue
			if executer:
				journal.append(a.tx)
				p.demander(a.k,b)
			return true
	print("Action introuvable ",k," / ",nom," à ",o," (",site,")  autres : ",derniers.keys())
	return false

func suivre(chemin:String)->bool:
	for i in p.recit.FILS.size()+1:
		if p.recit.fil==chemin: break
		p.recit.suivant()
	if p.recit.fil!=chemin: return false
	var a:=p.recit.etape(chemin,p.moi)
	if a.is_empty(): return false
	if a.id=="": return trouver(a.o,a.site,"veille","generateur")
	if a.has("portee"):
		var b:Vector3=a.o
		for i in 16:
			var axe:=Vector3(sin(TAU*i/16.),0.,cos(TAU*i/16.))
			var ici:Vector3=b+axe*5.
			ici.y=p.monde.sol(ici.x,ici.z)+.06
			if not _libre(ici): continue
			p.moi.global_position=ici
			p.moi.rotation.y=atan2(axe.x,axe.z)
			p.moi.pitch=atan2(b.y+.94-ici.y-1.52,5.)
			var demande:=p.actions(p.moi)
			if demande.get("k","")!="recit": continue
			journal.append(demande.tx)
			p.demander(demande.k,demande.a)
			return true
		return false
	return trouver(a.o,a.site,"recit",a.id)

func _cable()->bool:
	var treuil:Vector3=p.lieux.L.gare.treuil
	for nom in ["fusible","courroie"]:
		var piece:Dictionary=p.pieces[nom]
		if not trouver(piece.noeud.global_position,piece.lieu,"prendre",nom): return false
		if p.moi.porte!=nom or not trouver(treuil,"gare","monter",nom): return false
		if not piece.pose: return false
	if not trouver(treuil,"gare","levier","") or p.cable<=0.: return false
	# Même minuterie et même décision d'arrivée que pendant une partie.
	for i in 501:
		if p.fini: break
		p.decider(.1)
	return p.fini and p.cable==0.

func _nuits()->bool:
	for i in 4:
		p.ciel.heure=22.
		var lit:Dictionary=p.quotidien.points["tour/lit"]
		if not trouver(lit.pos,"tour","quotidien","tour/lit"): return false
		if p.jour!=i+1: return false
		p.recit.actualiser(.1)
	return true

func _chasse()->bool:
	if not trouver(p.lieux.vers("meules",Vector3(-4.,.2,-4.55)),"meules","fusil",""): return false
	if not p.moi.a_fusil: return false
	p.ciel.heure=22.
	var w:=p.wendigo
	# Pas de recherche de plusieurs nuits dans le contrôle de fin. Placer une cible vivante à 4 m,
	# puis viser le corps physique avec le fusil du chalet. Aucun réglage des points de vie.
	var base:Vector3=p.lieux.L.camp.porte+Vector3(0,0,6.)
	base.y=p.monde.sol(base.x,base.z)
	w.global_position=base
	w.visible=true
	w.corps.collision_layer=4
	w.passer("guette",9.)
	await p.get_tree().physics_frame
	await p.get_tree().physics_frame
	var centre:Vector3=w.corps.get_child(0).global_position
	var o:=centre+Vector3(0,.22,4.)
	for i in 16:
		o=centre+Vector3(0,.22,4.).rotated(Vector3.UP,TAU*i/16.)
		if p.vue(o,centre): break
	p.moi.global_position=o-Vector3.UP*1.6
	for i in 5:
		if w.etat=="mort": break
		p.moi.cartouches-=1
		p._faire_tir(p.moi,"fusil",o,o.direction_to(centre),1.,106+i)
		journal.append("Tir")
	print("Chasse : ",w.etat," ; santé après les tirs ",w.vie)
	return w.etat=="mort" and w.vie<=0.

func tester(e)->void:
	p=e.P
	var finales:=["mine","moteur","radio","enquete","pacte","paix","degel","chasse","cable"]
	var reussies:=0
	for chemin in finales:
		if reussies>0:
			await e.attendre(1.74)
			p.seul()
			await e.img(3)
		e.heure(10.)
		p.moi.invul=10000.
		journal.clear()
		var ok:=true
		if chemin=="cable": ok=_cable()
		elif chemin=="degel": ok=_nuits()
		elif chemin=="chasse": ok=await _chasse()
		for i in 10:
			if not ok or p.fini: break
			ok=suivre(chemin)
		ok=ok and p.fini and p.interface.page=="fin" and (p.recit.d.fin==chemin or chemin=="cable" and p.cable==0.)
		print("FIN ",chemin," | "," → ".join(journal)," | résultat ",p.recit.d.fin,"  écran ",p.interface.page)
		e.verification(ok,"Fin jouée : "+chemin)
		if not ok: return
		reussies+=1
	e.verification(reussies==finales.size(),"Neuf issues, de la première action à l'écran de fin")
