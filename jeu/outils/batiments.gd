extends RefCounted
## Chaque départ est placé dans la neige à l'extérieur. De là, le véritable
## CharacterBody du joueur doit franchir la rampe et les portes dans les deux sens.
var p:Partie
var j:Joueur
var erreurs:=0
func controle(ok:bool,nom:String)->void:
	print("BAT ", "OK " if ok else "ECHEC ", nom)
	if not ok:
		erreurs+=1
		push_error(nom)
func pas(n:int)->void:
	for i in n: await p.get_tree().physics_frame
func marche(b:Dictionary,cible:Vector3)->bool:
	var fin:Vector3=b.g.to_global(cible)
	for i in 410:
		var d:=fin-j.global_position
		var distance:=Vector2(d.x,d.z).length()
		if distance<.14:
			p.auto_dir=Vector2.ZERO
			j.velocity.x=0.
			j.velocity.z=0.
			return true
		j.rotation.y=atan2(-d.x,-d.z)
		if b.has("porte") and not b.ouvert and j.action.get("tx","")=="Ouvrir":
			p.auto_dir=Vector2.ZERO
			j.velocity=Vector3.ZERO
			p.auto_e=true
			await pas(65)
			p.auto_e=false
			if not b.ouvert: return false
		p.auto_dir=Vector2(0,-clampf(distance*2.,.28,1.))
		await pas(1)
	p.auto_dir=Vector2.ZERO
	print("  contre ",b.g.to_local(j.global_position)," vers ",cible," action ",j.action)
	return false
func tester(e:Node)->void:
	p=e.P
	j=p.moi
	j.invul=1e8
	e.heure(11.)
	var originel:=Engine.time_scale
	Engine.time_scale=2.
	for b in p.veille.sites.values():
		var chemin:Array=b.chemin.duplicate()
		var o:Vector3=b.g.to_global(chemin[0])
		var axe:Vector3=o.direction_to(b.g.to_global(chemin[1]))
		axe.y=0.
		o-=axe.normalized()*.67
		o.y=p.monde.sol(o.x,o.z)+.1
		j.global_position=o
		j.velocity=Vector3.ZERO
		p.monde.suivre(o)
		await pas(26)
		var atteint:=true
		for v in chemin:
			if not await marche(b,v):
				atteint=false
				break
		controle(atteint and p.lieux.dedans(j.global_position)==b.nom,"%s entrée (y=%.2f)"%[b.nom,j.global_position.y])
		if not atteint: continue
		if b.has("porte"): controle(b.ouvert,b.nom+" ouverture par E")
		if b.nom=="tour":
			controle(absf(j.global_position.y-b.centre.y)<.13,"quatre volées, arrivée au plancher")
			controle(b.points.has_all(["lit","carte","jumelles","poele","radio"]),"mobilier de garde")
		if b.nom=="poste": controle(b.points.has_all(["cles","dossiers","tiroir","generateur","cachette"]),"poste équipé")
		chemin.reverse()
		for v in chemin:
			if not await marche(b,v):
				atteint=false
				break
		controle(atteint and p.lieux.dedans(j.global_position)=="",b.nom+" sortie")
		if b.has("porte"):
			# Revenir au seuil, refermer, puis partir sans regarder le bâtiment.
			var o_porte:Vector3=b.points.porte+b.g.global_basis.z*(-1.32 if b.nom=="tour" else 1.14)
			j.global_position=Vector3(o_porte.x,b.centre.y+.1,o_porte.z)
			j.rotation.y=b.g.rotation.y+(PI if b.nom=="tour" else 0.)
			j.velocity=Vector3.ZERO
			await pas(12)
			p.auto_e=true
			await pas(62)
			p.auto_e=false
			controle(not b.ouvert,b.nom+" fermeture par E")
	Engine.time_scale=originel
	j.set_physics_process(false)
	for q in [["tour","jumelles"],["tour","poele"],["tour","radio"],["poste","cles"],["poste","tiroir"],["poste","generateur"],["station","ration"],["relais","relais"]]:
		var b:Dictionary=p.veille.sites[q[0]]
		var o:Vector3=b.points[q[1]]
		j.global_position=Vector3(o.x,b.centre.y,o.z).move_toward(b.centre,.58)
		p.demander("veille",q)
		controle(p.veille.fait.has(q[1]),"action "+q[1])
	controle(p.veille.objectif().is_empty() and p.reste()==2,"reprise de l'objectif téléphérique")
	p.set_process(false)
	var w:=p.wendigo
	for nom in ["galerie","hangar"]:
		var b:Dictionary=p.veille.sites[nom]
		var o:Vector3=b.g.to_global(Vector3(0,0,b.demi.z+2.67))
		w.position=Vector3(o.x,w.sol(o.x,o.z),o.z)
		w.visible=true
		w.etat="charge"
		w.leve=0.
		w.v=0.
		for but in [b.centre,o]:
			w.rotation.y=atan2(but.x-w.position.x,but.z-w.position.z)
			for i in 320:
				if w.position.distance_to(but)<.48: break
				w.vit=2.95
				w.aller(but,.033,6.)
				w.bouger(.033)
			controle(w.position.distance_to(but)<.53,"Wendigo "+nom+(" entrée" if but==b.centre else " sortie"))
	# Faire jouer chaque incident sans attendre un cycle astronomique complet.
	var v:=p.veille
	j.global_position=p.lieux.L.meules.porte
	v.incidents=7
	v.prochain=0.
	p.ciel.heure=21.
	v.actualiser(.15)
	controle(v.ouverte,"porte retrouvée ouverte hors du regard")
	v._annoncer(j.global_position+Vector3.UP*1.6-Vector3.BACK*2.)
	j.rotation.y=0.
	j.pitch=0.
	for i in 7: v.actualiser(.13)
	controle(v.vu and not v.phare.visible,"extinction de la lueur regardée")
	p.jour=1
	p.ciel.heure=8.
	v.actualiser(.14)
	controle(v.traces.get_child_count()>=60,"empreintes humaines à l'aube")
	print("BILAN BATIMENTS ",erreurs," erreurs")
	if erreurs: p.get_tree().quit(1)
