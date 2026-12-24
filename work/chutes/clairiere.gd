extends "controle.gd"
# Revenir au point de vue 01 de la série 938150, à 30 images/s. La sonde lit la
# géométrie après les modificateurs, avant restauration du squelette par Godot.
class Observateur extends Node:
	var P: Partie
	var sonde
	var mesures := {}
	var echantillons := 0
	var actifs := {}
	func img(n:int) -> void:
		for i in n: await get_tree().process_frame
	func relever(b:Bete) -> void:
		if not actifs.has(b): return
		var pieds:=Array(sonde._contacts(b,actifs[b]).slice(0,4))
		echantillons+=1
		if not mesures.has(b): mesures[b]=[pieds.min(),pieds.max(),pieds[0],pieds[1]]
		mesures[b][0]=minf(mesures[b][0],pieds.min())
		mesures[b][1]=maxf(mesures[b][1],pieds.max())
		for i in 2: mesures[b][2+i]=maxf(mesures[b][2+i],pieds[i])
	func mesurer() -> void:
		for b in P.betes:
			if b.espece!="cerf" or P.cam.position.distance_to(b.position)>17.: continue
			actifs[b]=sonde._sommets(b)
			b.sk.skeleton_updated.connect(relever.bind(b))
		await img(30)
		var mesures_completes:=0
		for b:Bete in actifs:
			b.sk.skeleton_updated.disconnect(relever.bind(b))
			var o:=b.position+Vector3.UP*.95
			print("SITE ",b.get_index()," ",b.position," biche=",b.biche," distance=",P.cam.position.distance_to(o)," animation=",b.cour," etat=",b.etat," pente=",rad_to_deg(atan(P.monde.pente(o.x,o.z))))
			if not mesures.has(b):
				sonde.erreurs+=1
				continue
			var pieds:Array=mesures[b]
			print("SABOTS ",b.get_index()," (cm, min / max / max avant gauche / max avant droit) ",pieds.map(func(v):return snappedf(v*100.,.01)))
			mesures_completes+=1
			# Au terme de la seconde une des deux biches commence son pas.
			# Vérifier les distances réelles sur toute la séquence, y compris cette transition.
			if pieds.max()>.04 or pieds.min()<-.04: sonde.erreurs+=1
		if mesures_completes!=3 or echantillons!=90: sonde.erreurs+=1
		actifs.clear()

func _tester() -> void:
	p=Partie.new()
	root.add_child(p)
	while not p.interface or not p.interface.prete: await process_frame
	p.arg.graine="938150"
	p.arg.essai="affut"
	var e:=Observateur.new()
	e.sonde=self
	e.P=p
	p.add_child(e)
	seed(938153)
	p.seul()
	await e.img(30)
	# Fixer les coordonnées observées. Les requêtes d'occultation du tirage
	# aléatoire peuvent choisir un autre arbre sur le moteur sans rendu.
	p.moi.mort=true
	p.moi.set_physics_process(false)
	p.ciel.heure=11.134276
	p.ciel.vitesse=0.
	p.cam.make_current()
	p.cam.position=Vector3(98.58817,104.3793,109.3009)
	p.moi.position=p.cam.position-Vector3.UP*1.64
	p.monde.suivre(p.cam.position)
	p.wendigo.etat="film"
	await e.img(49)
	await e.mesurer()
	if e.mesures.is_empty(): erreurs+=1
	print("Clairière, ",e.mesures.size()," cervidés, ",e.echantillons," poses mesurées, ",erreurs," écart(s).")
	await Sons.terminer_essai()
	quit(1 if erreurs else 0)
