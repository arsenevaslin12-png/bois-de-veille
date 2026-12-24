extends RefCounted

func tester(e: Node) -> void:
	var p: Partie=e.P
	var h:=Humain.new(Color(.83,.43,.23))
	p.add_child(h)
	h.t=.2
	h.ph=.1
	var max_pied:=0.
	var max_tete:=0.
	var min_tete:=2.
	var validite:=true
	var outil:=Outils.modele("wooden_axe_03")
	h.add_child(outil)
	var canne:=Node3D.new()
	h.add_child(canne)
	canne.position=Vector3(-.2,1.31,.397)
	canne.rotation.x=1.27
	for i in 200:
		h.poser(0.,1./60.,"froid")
		h.ecrire()
		if i<34: continue
		var cou:=h.os_monde("head")
		min_tete=minf(min_tete,cou.y)
		max_tete=maxf(max_tete,absf(cou.z-h.os_monde("pelvis").z))
		for cote in ["l","r"]:
			max_pied=maxf(max_pied,absf(h.sk.get_bone_global_pose(h.id["foot_"+cote]).origin.y-.119))
			max_pied=maxf(max_pied,absf(h.sk.get_bone_global_pose(h.id["ball_"+cote]).origin.y-.052))
	print("FROID tête min %.3f m, avance max %.3f m, chevilles et orteils %.1f mm"%[min_tete,max_tete,max_pied*1000.])
	e.verification(max_pied<.017 and min_tete>1.49 and max_tete<.185,"bottes au sol et dos droit par grand froid")
	var chaise:=0.
	for i in 144:
		h.poser(0.,1./60.)
		h.exterieur.asseoir(h,1./60.,i<75,Vector3.ZERO)
		h.ecrire()
		if i==70:
			chaise=h.sk.get_bone_global_pose(h.id.pelvis).origin.y
			e.verification(absf(h.sk.get_bone_global_pose(h.id.ball_r).origin.y-.052)<.014,"semelle assise à hauteur du sol")
	e.verification(absf(chaise-.505)<.02 and h.os_monde("pelvis").y>.84,"assise puis retour debout")
	var balancement:=0.
	var haut:=0.
	var bas:=2.
	for action in [1,2,3,4,0]:
		for i in 82:
			h.poser(0.,1./60.)
			h.exterieur.occuper(h,1./60.,action,canne,outil)
			h.ecrire()
			for q in h.q: validite=validite and q.is_finite() and q.is_normalized()
			if action==1 and i>28:
				haut=maxf(haut,outil.position.y)
				bas=minf(bas,outil.position.y)
			if action==4 and i>42:
				var vec:=h.os_monde("hand_r")-canne.global_position
				balancement=maxf(balancement,vec.cross(canne.global_basis.y).length())
	print("Mains · distance poignet/manche %.1f mm, débattement hache %.3f m"%[balancement*1000,haut-bas])
	e.verification(validite and haut-bas>.29 and balancement<.125 and not outil.visible,"coupe, fouille, feu et canne sans rupture du squelette")
	var max_haut:=0.
	for i in 150:
		h.epaisseur=.34
		h.poser(1.,1./60.)
		h.ecrire()
		max_haut=maxf(max_haut,h.os_monde("foot_l").y)
	e.verification(max_haut>.255,"levée du pied en neige profonde")
	h.queue_free()
	await e.img(2)
