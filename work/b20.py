from ed import ed
ed('scripts/bete.gd',
('	var angle:=rang*PI*.5+besoins.heure_locale*.21\n','''	# Celui qu'on tient en joue saute de côté et change de place. Celui qu'on ne regarde plus en profite.
	esquive_t-=dt
	if etat in ["encercle","teste"] and d>3.5 and esquive_t<0. and _en_joue():
		esquive_t=randf_range(.7,1.9)
		ecart_angle+=(.75+.5*randf())*(1. if randf()<.5 else -1.)
		saute_t=.42
		for b:Bete in partie.betes:
			if b==self or b.espece!="loup" or b.mort or b.cible!=cible or b.etat!="encercle": continue
			if (Basis(Vector3.UP,cible.rotation.y)*Vector3.FORWARD).dot((b.position-c).normalized())<.1:
				b.etat="teste"
				b.t=randf_range(.5,1.3)
				break
	saute_t-=dt
	ecart_angle=move_toward(ecart_angle,0.,dt*.10)
	var angle:=rang*PI*.5+besoins.heure_locale*.21+ecart_angle
'''),
('	if vit>.0: aller(but,dt,3.54)\n','	if saute_t>0.: vit=6.6\n	if vit>.0: aller(but,dt,3.54 if saute_t<=0. else 7.)\n'),
('			if t<=0. or _distance(but)<.62: fuir(cible.position if cible else but)\n','''			if t<=0. or _distance(but)<.62:
				# Les plus teigneux font demi-tour et rechargent une fois.
				if not repris and sin(phase*5.)>.35 and cible and cible.vivant() and _distance(cible.position)<7. and vie>=S.vie*.5:
					repris=true
					etat="guette"
					t=.62
					alerte_source=cible.position
					reprise_t=.55
				else: fuir(cible.position if cible else but)
'''),
('		"guette","retour":\n','''		"guette","retour":
			if reprise_t>0.:
				reprise_t-=dt
				tourner(cible.position if cible else alerte_source,dt,5.2)
				if reprise_t<=0. and cible and cible.vivant():
					etat="charge"
					but=position+(cible.position-position).slide(Vector3.UP).normalized()*7.
					t=1.25
				return
'''),
('var volte:=.0\n','var volte:=.0\nvar ecart_angle:=.0\nvar esquive_t:=.0\nvar saute_t:=.0\nvar repris:=false\nvar reprise_t:=.0\n'),
('func tourner(c: Vector3, dt: float, k: float) -> void:\n','''func _en_joue() -> bool:
	for j:Joueur in partie.joueurs.values():
		if not j.vivant() or (j.armes.cour if j.local else j.arme_vue)=="lampe": continue
		var v_:=position+Vector3.UP*.6-j.tete.global_position
		var axe:=Vector3(-sin(j.rotation.y)*cos(j.pitch),sin(j.pitch),-cos(j.rotation.y)*cos(j.pitch))
		if v_.length()<24. and axe.dot(v_.normalized())>.992: return true
	return false

func tourner(c: Vector3, dt: float, k: float) -> void:
'''))
