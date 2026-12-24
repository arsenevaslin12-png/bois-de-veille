extends RefCounted

func tester(e: Node) -> void:
	var p: Partie=e.P
	var s=p.secte
	var j:=p.moi
	p.set_process(false)
	j.set_physics_process(false)
	e.heure(11.)
	s.vider()
	s.temps=25.
	var centre: Vector3=p.lieux.L.camp.p+Vector3(4.,0.,5.)
	centre.y=p.monde.sol(centre.x,centre.z)
	j.position=centre+Vector3.BACK*3.5
	j.position.y=p.monde.sol(j.position.x,j.position.z)
	j.lampe_on=false
	p.bruits.clear()
	await e.img(4)
	for i in 6:
		var o: Node3D=s.groupe[i]
		var a: Dictionary=s.esprits[i]
		o.position=centre
		o.rotation.y=0.
		s._percevoir(i)
		e.verification(a.vue==s.temps and a.vu==j.position,a.role+" voit devant lui")
		o.rotation.y=PI
		s.temps+=1.
		p.bruit(j.position,9.)
		s._percevoir(i)
		e.verification(a.vue<s.temps and a.ouie==s.temps,a.role+" entend derrière lui sans voir")
		p.bruits.clear()
		var k: int=(i+1)%6
		s.groupe[k].position=centre+Vector3.LEFT*3.
		s.esprits[k].transmis=-1.
		s._alerter(k,j.position)
		e.verification(a.averti==s.temps and a.fin>s.temps,a.role+" reçoit l’alerte")
		s.temps+=24.
		s._decider(i)
		e.verification(a.action in s.TACHES,a.role+" reprend une tâche")
	s.vider()
	s.temps=19.
	s._changer(s.VEILLE)
	for i in 6:
		s.groupe[i].position=centre
		s.groupe[i].rotation.y=0.
	s.offre_aide=true
	for i in 6:
		s._percevoir(i)
		s._decider(i)
	e.verification(s.esprits[0].action=="recule","guetteur en retrait")
	e.verification(not s.esprits[1].charge and s.esprits[1].action=="fuit" and not p.vivants.viandes.is_empty(),"charge lâchée")
	e.verification(p.vivants.viandes.back().bete==-2 and p.vivants.viandes.back().objet.get_child(0).mesh==s.groupe[1].sac.mesh,"ballot du porteur conservé au sol")
	e.verification(s.esprits[4].action=="ordonne" and s.esprits[4].but==s.esprits[4].foyer,"meneuse au camp")
	e.verification(s.a_aide and s.esprits[5].action=="aide","avertissement unique avec tirage favorable")
	s.temps+=21.
	s._percevoir(5)
	s._decider(5)
	e.verification(s.esprits[5].action!="aide","aide non répétée")
	j.position+=Vector3.BACK*63.
	p.vivants.traces.append({id=j.id,t=p.vivants.horloge,pos=centre+Vector3.BACK*2.})
	s._percevoir(3)
	s._decider(3)
	e.verification(s.esprits[3].action=="piste" and not s.esprits[3].lampe,"le pisteur éteint sa lampe")
	s._changer(s.ALLER)
	s.groupe[2].position=s.cible
	p.bruit(s.cible,9.)
	s._percevoir(2)
	s._avancer(.1)
	e.verification(s.esprits[2].abandon and not s.marque,"un bruit suffit à interrompre la marque")
	p.wendigo.visible=true
	p.wendigo.position=centre+Vector3.RIGHT*5.
	s._percevoir(4)
	s._decider(4)
	e.verification(s.esprits[4].action=="fuit","la meneuse fuit la bête")
	var pisteur: Dictionary=s.esprits[3]
	s.groupe[3].position=centre
	j.position=centre+Vector3.LEFT
	j.viande=2
	s._defense(3,j,1.)
	e.verification(j.viande==2,"aucun vol en rencontre pacifique")
	pisteur.contact=.93
	s._defense(3,j,1.)
	e.verification(j.viande==1,"le pisteur prend une seule ration sous la contrainte")
	s._defense(3,j,1.)
	e.verification(j.viande==1,"pas de harcèlement après un vol")
	s.temps+=30.
	pisteur.menace=s.temps+9.
	var foyer: Dictionary={pos=centre,feu=15.}
	p.lieux.foyers.append(foyer)
	s._defense(3,j,1.)
	e.verification(foyer.feu==0.,"le feu de fortune est étouffé après une menace")
	p.lieux.foyers.pop_back()
	s.temps+=30.
	var poste: Dictionary=p.veille.sites.poste
	j.position=poste.g.to_global(Vector3(0.,poste.hauteur+.06,-1.6))
	s.groupe[3].position=poste.points.porte-Vector3.UP
	pisteur.menace=s.temps+9.
	poste.ouvert=true
	s._defense(3,j,3.8)
	e.verification(s.retenue("poste") and not poste.ouvert,"porte retenue brièvement pour couvrir la fuite")
	s.temps+=4.
	e.verification(not s.retenue("poste"),"le verrou est libéré automatiquement")
	print("IA_SECTE fin des contrôles")
