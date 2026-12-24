extends RefCounted
## La marche et le rituel sont accélérés en pas fixes. La vision, les volumes et les
## interactions utilisent bien la scène courante et les méthodes du jeu.
var erreurs := 0
var assertions := 0

func _verifier(ok: bool, texte: String) -> void:
	assertions += 1
	if not ok:
		erreurs += 1
		push_error("SECTE "+texte)
	print("SECTE ",("OK " if ok else "ECHEC "),texte)

func _placer(p: Partie, point: Vector3, vers: Vector3) -> void:
	p.moi.global_position = point
	p.moi.velocity = Vector3.ZERO
	var d := vers-point-Vector3.UP*1.55
	p.moi.rotation.y = atan2(-d.x,-d.z)
	p.moi.pitch = atan2(d.y,Vector2(d.x,d.z).length())
	p.monde.suivre(point)

func tester(e: Node) -> void:
	var p: Partie = e.P
	var s = p.secte
	var images := DisplayServer.get_name()!="headless"
	var w := p.wendigo
	var j := p.moi
	var depart := j.global_transform
	var h := p.ciel.heure
	var vx := p.ciel.vitesse
	var torche := j.lampe_on
	var pitch := j.pitch
	var sante := j.vie
	p.set_process(false)
	j.set_physics_process(false)
	s.vider()
	e.heure(11.)
	s.actualiser(.1)
	_verifier(s.groupe.size()==6 and s.feux.size()==2 and s.billets.size()>=3,"six adultes, deux feux et trois billets")
	_verifier(s.groupe[0].visible and not s.feux[0].visible and not s.marque,"activités sans feu rituel en journée")
	_verifier(s.longueur>70. and s.longueur<300.,"itinéraire de %.1f m"%s.longueur)
	var trajet: PackedVector3Array = s.sentier.get_baked_points()
	var bloques := []
	for i in range(1,trajet.size()):
		if not p.monde.passage(trajet[i-1],trajet[i],.24): bloques.append(trajet[i])
		for arbre in p.troncs(trajet[i],1.):
			if Vector2(trajet[i].x-arbre.x,trajet[i].z-arbre.y).length()<arbre.z+.16:
				bloques.append(trajet[i])
	_verifier(bloques.is_empty(),"%d points du sentier vérifiés, obstacles=%d %s"%[trajet.size(),bloques.size(),bloques.slice(0,6)])
	var centre: Vector3 = s.camp
	var o := centre+Vector3(.34,0,11.75)
	o.y = p.monde.sol(o.x,o.z)+.05
	_placer(p,o,centre+Vector3.UP*1.2)
	j.lampe_on = false
	j.tete.rotation.x = j.pitch
	await e.img(5)
	if images: await e.photo("secte-jour")
	e.heure(21.3)
	s.actualiser(.05)
	for i in 145: s.actualiser(.1)
	await e.img(14)
	_verifier(s.groupe[0].visible and s.feux[0].visible and s.phase==s.VEILLE,"veillée à la tombée du jour")
	_verifier(s.chants==1 and s._voix.stream.get_length()>12. and not s._voix.stream.loop,"chant ponctuel mono de %.2f s"%s._voix.stream.get_length())
	if images: await e.photo("secte-nuit")
	# Sortir de leur cône, sans quoi le guetteur garde le groupe en alerte.
	var recul:=centre+Vector3(32.,0,27.)
	_placer(p,recul,centre)
	for i in 252: s.actualiser(.1)
	_verifier(s.phase==s.ALLER and s.parcours>s.DEPART,"départ en file")
	var premier: Vector3 = s.groupe[0].global_position
	var proche: Vector3 = s.groupe[3].global_position
	var lumiere:=proche+Vector3(0.,.05,10.)
	lumiere.y=p.monde.sol(lumiere.x,lumiere.z)
	_placer(p,lumiere,proche+Vector3.UP*1.35)
	j.lampe_on = true
	j.tete.rotation.x = j.pitch
	await e.img(4)
	for i in 6: s.actualiser(.05)
	var avant: float = s.parcours
	for i in 15: s.actualiser(.1)
	_verifier(s.arret and absf(avant-s.parcours)<.01,"immobilité sous le faisceau")
	j.lampe_on = false
	for i in 29: s.actualiser(.1)
	_verifier(not s.arret and (s.parcours>avant+.45 or s.esprits[2].action in ["fuit","alerte","cherche"]),"reprise après extinction")
	_placer(p,recul,centre+Vector3.UP)
	j.tete.rotation.x = j.pitch
	await e.img(4)
	var emplacement: Vector3 = s.depot.global_position
	# Suivi du chemin à cadence contrôlée. Les autres IA sont suspendues.
	for i in 1700:
		s.actualiser(.22)
		if i%200==0: print("RONDE ",s.phase," ",s.groupe[2].position," -> ",s.esprits[2].but," ",s.esprits[2].action," ",s.parcours)
		if s.phase==s.SEUIL: break
	print("Trajet marqueur ",s.parcours,"/",s.longueur," ",s.groupe[2].position," cible ",s.cible," action ",s.esprits[2].action," but ",s.esprits[2].but)
	_verifier(s.phase==s.SEUIL and s.groupe[2].global_position.distance_to(s.cible)<.4,"arrivée du marqueur au bas du perron")
	var porche: Vector3 = p.lieux.vers("meules",Vector3(.36,.03,1.31))
	var marque: Vector3 = s.signe.global_position
	_placer(p,porche,marque)
	j.tete.rotation.x = j.pitch
	await e.img(4)
	for i in 55: s.actualiser(.1)
	_verifier(not s.marque and s.depot.global_position.is_equal_approx(emplacement),"aucun déplacement sous les yeux du joueur")
	_placer(p,recul,centre+Vector3.UP)
	await e.img(4)
	for i in 40: s.actualiser(.1)
	print("Porteur ",s.groupe[1].position," état ",s.esprits[1].action," charge ",s.esprits[1].charge," dépôt ",s.deplace)
	_verifier(s.marque and s.signe.visible and s.deplace and s.depot.global_position.distance_to(emplacement)>1.,"marque et offrande déplacée hors de vue")
	p.demander("effacer_marque")
	_verifier(s.marque,"effacement refusé à distance")
	w.nuit_decidee=p.jour
	w.cible = j
	w.visible = true
	w.etat = "rode"
	w.global_position = premier
	w.penser(.05)
	_verifier(w.etat=="seuil" and w.regard.distance_to(s.cible+Vector3.UP)<.1,"le Wendigo vise le refuge marqué")
	_placer(p,porche,marque)
	j.tete.rotation.x = j.pitch
	await e.img(8)
	if images: await e.photo("secte-marque")
	var action := p.actions(j)
	_verifier(action.get("k","")=="effacer_marque","action d’effacement accessible au seuil")
	p.demander("effacer_marque")
	w.penser(.05)
	_verifier(not s.marque and not s.signe.visible and w.etat!="seuil","l’effacement détourne le Wendigo")
	var table: Vector3 = s.billets[2]
	var pied := table+Vector3(0,0,.84)
	pied.y = p.monde.sol(pied.x,pied.z)+.03
	_placer(p,pied,table)
	j.tete.rotation.x = j.pitch
	await e.img(3)
	action = p.actions(j)
	_verifier(action.get("k","")=="lire_billet","le billet de la clairière est atteignable")
	p.demander("lire_billet",[2])
	_verifier(s._papier.visible,"lecture par le joueur concerné")
	if images:
		await e.attendre(.3)
		await e.photo("secte-billet")
	for i in 1400:
		s.actualiser(.22)
		if s.phase==s.REPOS: break
	_verifier(s.phase==s.REPOS and s.chants<=3 and not s.marque,"retour à la clairière sans recréer la marque")
	e.heure(9.)
	s.actualiser(.1)
	_verifier(s.groupe[0].visible and not s.feux[0].visible and not s._voix.playing and j.vie==sante,"matin silencieux, aucun dégât")
	s.vider()
	_verifier(not s.deplace and s.depot.global_position.is_equal_approx(emplacement),"objets réinitialisés à la partie suivante")
	w.visible = false
	w.etat = "absent"
	w.t = 8.
	w.cible = null
	j.global_transform = depart
	j.pitch = pitch
	j.lampe_on = torche
	p.ciel.heure = h
	p.ciel.vitesse = vx
	j.set_physics_process(true)
	p.set_process(true)
	print("SECTE BILAN ",assertions-erreurs,"/",assertions," contrôles, erreurs=",erreurs)
