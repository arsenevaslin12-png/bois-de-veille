from ed import ed
s=open('../jeu/ombres/pelage.gdshader',encoding='utf8').read()
s=s.replace("varying vec3 r; varying float lg;","instance uniform vec4 plaie=vec4(0.);\nvarying vec3 r; varying float lg;").replace(" if(lg<.0012)discard;"," if(lg<.0012)discard;if(plaie.w>0.&&length((r-plaie.xyz)*vec3(.55,1.,.85))/plaie.w+.55*(b3(r*13.)-.5)<.97)discard;")
s=s.replace(" ALBEDO=mix(c,vec3(.68,.73,.80),n*.62);"," if(plaie.w>0.)c=mix(c,vec3(.16,.012,.010),.75*(1.-smoothstep(1.,1.9,length(r-plaie.xyz)/plaie.w+.5*(b3(r*15.)-.5))));\n ALBEDO=mix(c,vec3(.68,.73,.80),n*.62);")
open('../jeu/ombres/pelage.gdshader','w',encoding='utf8',newline='\n').write(s)
ed('scripts/effets.gd',('static func tache(p: Partie, o: Vector3, r: float, attente := 0.) -> void:','static func tache(p: Partie, o: Vector3, r: float, attente := 0., duree := 0.) -> void:'),
('	_taches = _taches.filter(','	if duree > 0.: return # celles-ci restent\n	_taches = _taches.filter('))
ed('scripts/partie.gd',('var boules := Boules.new()\n','var boules := Boules.new()\nvar carnage := Carnage.new()\n'),('	add_child(boules)\n','	add_child(boules)\n	carnage.installer(self)\n	add_child(carnage)\n'),
('	boules.vider()\n	','	boules.vider()\n	carnage.vider()\n	') if False else ('	separe.debut(hash(str(salon)))\n','	separe.debut(hash(str(salon)))\n	carnage.vider()\n	carnage.debut()\n'),
('	boules.actualiser(dt)\n','	boules.actualiser(dt)\n	carnage.actualiser(dt)\n'))
ed('scripts/wendigo.gd',('	partie.vivants.consommer(appat)\n	appat={}\n	dernier_repas=','	var reste_: int=appat.bete\n	partie.vivants.consommer(appat)\n	if reste_>=0 and reste_<partie.betes.size(): partie.carnage.depouiller(partie.betes[reste_])\n	appat={}\n	dernier_repas='),
('func _s_enfouir(c: Vector3) -> bool:\n','''func _chasser_une_bete() -> bool: # il n'a senti personne : il se nourrit
	var pres := 58.
	proie=null
	for b in partie.betes:
		if b.mort or b.repos or b.espece not in ["cerf","sanglier","renard"]: continue
		var d := b.global_position.distance_to(global_position)
		if d<pres and d>4.:
			pres=d
			proie=b
	if not proie: return false
	passer("proie",13.)
	return true

func _traquer(dt: float) -> void:
	if not is_instance_valid(proie) or proie.mort or t<=0. or sens.vision and _distance_au_dernier<18.:
		passer("rode",24.)
		return
	regard=proie.global_position+Vector3.UP*.6
	var d := global_position.distance_to(proie.global_position)
	if d>26.: vit=2.2 # d'abord à pas de loup
	else: vit=9.4
	ouv=move_toward(ouv,.9 if d<8. else .2,dt*2.)
	aller(proie.global_position+proie.global_basis.z.normalized()*proie.v*minf(.5,d*.04),dt,5.)
	if d<2.3:
		corps3d.faire(corps3d.varier("frappe"),.08,1.5)
		var dir := (proie.global_position-global_position).normalized()
		partie.rpc_tous("_son",["bete_mange",global_position,2.])
		partie.rpc_tous("_egorger",[proie.global_position+Vector3.UP*.7,dir])
		proie.toucher(9999.,dir,proie.global_position+Vector3.UP*.6)
		var i := partie.betes.find(proie)
		for x in partie.vivants.viandes: if x.bete==i: appat=x
		dernier_repas=partie.vivants.horloge
		if appat.is_empty(): passer("guette",3.)
		else: passer("devore",32.)

func _s_enfouir(c: Vector3) -> bool:
'''),
('var victime: Joueur\n','var victime: Joueur\nvar proie: Bete\nvar delai_faim := 25.\n'),
('	if etat=="rafle":\n','	if etat=="proie":\n		_traquer(dt)\n		return\n	delai_faim-=dt\n	if etat in ["rode","cherche"] and delai_faim<0. and not sens.vision and (sens.age>14. or not sens.dernier_lieu.is_finite()) and entree.piece=="":\n		delai_faim=corps3d.hasard.randf_range(50.,120.)\n		if partie.vivants.horloge-dernier_repas>60. and _chasser_une_bete(): return\n	if etat=="rafle":\n'),
('"devore","fuit","cache","marque","guette"]','"devore","fuit","cache","marque","guette","proie","rafle"]'))
ed('scripts/partie.gd',('@rpc("authority", "call_local", "reliable")\nfunc _gerbe_main(','@rpc("authority", "call_local", "reliable")\nfunc _egorger(o: Vector3, d: Vector3) -> void:\n	Effets.giclure(self, o, d + Vector3.UP * .5, 1.5)\n	Sons.jouer("chair", o, 4., .8, 50.)\n	neige.kick(o, d * 2. + Vector3.UP * 2.4, 30)\n@rpc("authority", "call_local", "reliable")\nfunc _gerbe_main('))
t=open('../jeu/outils/gros_plans.gd',encoding='utf8').read()
t+='''func carnage() -> void:
	await e.attendre(4.)
	for i in P.carnage.anciennes.size():
		var b: Bete = P.carnage.anciennes[i]
		var o := b.lieu()
		if b.has_meta("hissee"): o = b.global_transform * (b.modele.transform * (b.chute.centre as Vector3))
		for q in 2:
			var a := i * 1.3 + q * 2.2
			viser(o + Vector3(sin(a), .55 if not b.has_meta("hissee") else -.35, cos(a)) * (2.6 if q == 0 else 1.5) * (1. if not b.has_meta("hissee") else 1.6), o, 44.)
			await e.img(8)
			await e.photo("gp-carnage-%d-%d" % [i, q])
'''
open('../jeu/outils/gros_plans.gd','w',encoding='utf8',newline='\n').write(t)
