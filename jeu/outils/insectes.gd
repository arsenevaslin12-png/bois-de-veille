extends RefCounted

func tester(e: Node) -> void:
	var p: Partie=e.P
	var j:=p.moi
	var m=p.eaux.insectes
	p.set_process(false)
	j.set_physics_process(false)
	e.heure(12.)
	m.vider()
	j.position=m.source+Vector3(1.,.04,2.)
	j.velocity=Vector3.ZERO
	j.invul=0.
	var sante:=j.vie
	p.monde.suivre(j.position)
	for i in 75: m.actualiser(.1)
	e.verification(m.cible==j.id and m.piqures==1 and j.vie<sante,"piqûre légère au bord de la source")
	var flux:=Sons.moi.flux("moustique") as AudioStreamMP3
	e.verification(m.appels==1 and flux.get_length()<1.6 and not flux.loop,"un seul passage sonore sans boucle")
	e.verification(m.essaims[0].visible and m.essaims[0].multimesh.instance_count==96,"essaim rendu")
	j.velocity=Vector3.LEFT*1.6
	for i in 90: m.actualiser(.1)
	e.verification(m.cible==0 and m.densite==0. and m.piqures==1,"mouvement protecteur")
	j.velocity=Vector3.ZERO
	p.lieux.foyers.append({pos=j.position,feu=15.})
	for i in 90: m.actualiser(.1)
	e.verification(m.cible==0 and m.piqures==1,"fumée protectrice")
	p.lieux.foyers.pop_back()
	j.position=m.foyers[1]-Vector3.UP
	m.actualiser(.1)
	e.verification(m.essaims[1].visible and not m.essaims[0].visible and m.cible==0,"colonne diurne inoffensive loin du marais")
	e.heure(23.)
	m.actualiser(.1)
	e.verification(not m.essaims[1].visible,"extinction nocturne loin de la source")
	print("INSECTES OK")
	j.set_physics_process(true)
	p.set_process(true)
