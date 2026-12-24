extends RefCounted

func tester(e: Node) -> void:
	var p: Partie=e.P
	var j:=p.moi
	var eau=p.eaux
	var id:=j.id
	e.heure(11.)
	p.set_process(false)
	j.set_physics_process(false)
	e.verification(eau.bancs.size()==3 and eau.bancs[2].poissons.size()==7,"deux biefs et le trou du lac")
	p.demander("pecher",[1])
	e.verification(eau.prises.is_empty(),"pas de lancer à distance")
	for i in 3:
		var b: Dictionary=eau.bancs[i]
		var point: Vector3=b.pos
		j.position=point+Vector3(5.,.08,.23)
		eau.actualiser(.1)
		var avant: Array=b.poissons.map(func(x):return x.n.position)
		j.position=point+Vector3(.32,.08,.23)
		eau.actualiser(.1)
		var maxi:=0.
		for k in avant.size(): maxi=maxf(maxi,avant[k].distance_to(b.poissons[k].n.position))
		e.verification(maxi>0. and maxi<.47,"départ sans saut de position du banc "+str(i))
		e.verification(b.fuite>0.,"ombre et fuite du banc "+str(i))
		j.position=point+Vector3(-1.83,.08,.3)
		j.position.y=maxf(point.y,p.monde.sol(j.position.x,j.position.z))+.06
		j.rotation.y=-PI*.5
		j.tete.rotation.x=-.64
		j.velocity=Vector3.ZERO
		p.monde.suivre(j.position)
		e.verification(p.actions(j).get("k","")=="pecher","poste de pêche accessible "+str(i))
		p.demander("pecher",[i])
		p.demander("ferrer")
		e.verification(eau.prises.is_empty() and eau.entieres.get(id,0)==0,"ferrage trop tôt")
		p.demander("pecher",[i])
		p.vivants.horloge=eau.prises[id].t+.12
		eau.actualiser(.1)
		e.verification(eau.prises[id].touche and p.actions(j).get("k","")=="ferrer","touche, bouchon et action")
		if i==0: await e.photo("ligne")
		p.demander("ferrer")
		e.verification(eau.entieres[id]==1 and b.stock==6 and not eau.lignes.has(id),"une seule prise retirée du banc")
		eau.actualiser(.82)
		e.verification(eau.remontees.has(id) and eau.remontees[id].poisson.position.y>point.y+.12,"truite remontée au-dessus de l’eau")
		eau.actualiser(1.45)
		e.verification(not eau.remontees.has(id) and j.armes.visible,"matériel rangé après la prise")
		p.demander("vider_truite")
		p.demander("vider_truite")
		p.demander("cuire_truite")
		e.verification(eau.filets[id]==i+1 and eau.entieres[id]==0,"pas de double vidage ni de cuisson sans feu")
	var feu: Dictionary=p.lieux.foyers[0]
	j.position=feu.pos+Vector3.LEFT
	feu.feu=80.
	var n:=j.cuite
	p.demander("cuire_truite")
	e.verification(j.cuite==n+3,"cuisson des trois filets")
	j.faim=21.
	j.manger()
	e.verification(j.faim>60. and j.cuite==n+2,"le poisson cuit nourrit")
	j.position=eau.TROU+Vector3.LEFT
	p.demander("pecher",[2])
	p.vivants.horloge=eau.prises[id].fin+.01
	eau.actualiser(.1)
	e.verification(not eau.prises.has(id),"touche ratée hors délai")
	p.demander("pecher",[2])
	j.position+=Vector3.RIGHT*3.
	eau.actualiser(.1)
	e.verification(not eau.prises.has(id) and j.armes.visible,"la marche libère les mains")
	print("PECHE OK")
	j.set_physics_process(true)
	p.set_process(true)
