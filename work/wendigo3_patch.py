import re
P='jeu/scripts/'
def lire(f): return open(P+f,encoding='utf8',newline='').read()
def ecrire(f,t): open(P+f,'w',encoding='utf8',newline='').write(t)
def rep(t,*q):
    for a,b in q: assert t.count(a)==1,(a[:90],t.count(a)); t=t.replace(a,b)
    return t
t=lire('wendigo.gd').replace('\r\n','\n')
a=t.index('const E := 1.28'); b=t.index('# comportement (hôte)')
t=t[:a]+'''const E := 1.0
var entree := preload("res://scripts/intrusion.gd").new()
var corps3d := preload("res://scripts/wendigo_corps.gd").new()
var rayon_tronc := .24
var partie: Partie
var leve := 0.; var v := 0.; var ouv := 0.; var coup := 0.; var membres := []; var regard := Vector3.ZERO; var corps := AnimatableBody3D.new(); var secoue := 0.
var nez := false         # le museau dans les traces
var bas := false         # à plat ventre, sous un plafond bas
var cote := 1.           # côté du tronc par où il regarde
var en_l_air := false
var vitesse_montee := 0.
var id: Dictionary:
	get: return corps3d.id
var p: PackedVector3Array:
	get: return corps3d.p
var q: Array:
	get: return corps3d.q
var rq: Array:
	get: return corps3d.rq
'''+t[b:]
a=t.index('	entree.installer(self)\n'); b=t.index('	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new()')
t=t[:a]+'	entree.installer(self)\n	corps3d.installer(self)\n'+t[b:]
t=rep(t,("s.radius = .36; s.height = 1.7;","s.radius = .44; s.height = 2.1;"),("c.position = Vector3(0, 1., .15)","c.position = Vector3(0, 1.05, .35)"))
a=t.index('func rot(b: String'); b=t.index('# ---------- Ce qu\'il fait. Seul l\'hôte décide.')
t=t[:a]+'''func animer(dt: float) -> void:
	secoue = maxf(0., secoue - dt * 2.)
	corps3d.animer(dt)
	var w := smoothstep(.0, .94, leve)
	corps.position = Vector3(0, .62 * w, 0)
	corps.rotation.x = -1.1 * w
func _process(dt: float) -> void: # la partie ne s'occupe plus de lui une fois mort
	if etat == "mort" and visible: corps3d.animer(dt)

'''+t[b:]
t=rep(t,("var _distance_au_dernier := INF\n",'''var _distance_au_dernier := INF
var cime := 3.6
var delai_flair := 6.
var delai_marque := 30.
var approches := 0
var cache := {}          # tronc choisi : {pied, rayon, place}
var suite_etat := "rode"
var vol := {}
'''),
("	if e not in [\"charge\",\"avertit\"]: prevenu=0\n",'''	if e not in ["charge","avertit"]: prevenu=0
	nez=false
	en_l_air=e=="saute"
	if visible:
		if e=="avertit": corps3d.faire("cri",.14)
		elif e=="frappe": corps3d.faire("frappe",.10)
		elif e=="flaire": corps3d.faire("flaire",.35)
		elif e=="secoue": corps3d.faire("secoue",.2)
		elif etat in ["epie","flaire"] and corps3d.geste in ["flaire","epie_entre","epie_entre_d"]: corps3d.geste=""
'''),
("	prochaine_griffe-=dt\n","	prochaine_griffe-=dt\n	delai_flair-=dt\n	delai_marque-=dt\n	vitesse_montee=0.\n"),
("	if hauteur>.015 and etat!=\"grimpe\":\n","	if hauteur>.015 and etat not in [\"grimpe\",\"saute\"]:\n"),
("		hauteur=move_toward(hauteur,0.,dt*3.1)\n","		hauteur=move_toward(hauteur,0.,dt*2.4)\n		vitesse_montee=-2.4\n"),
("	if etat not in [\"fuit\",\"frappe\",\"tourne\",\"grimpe\"]:","	if etat not in [\"fuit\",\"frappe\",\"tourne\",\"grimpe\",\"saute\"]:"),
("	if etat in [\"rode\",\"cherche\",\"embuscade\",\"imite\"]: _griffer()\n",'''	if etat in ["rode","cherche","embuscade"] and not sens.vision:
		# Une odeur, un bruit : il s'arrête et goûte l'air avant de choisir une direction.
		if delai_flair<=0. and sens.dernier_sens in ["odeur","bruit"] and sens.age<1.2 and d>7.:
			delai_flair=sens.hasard.randf_range(24.,46.)
			suite_etat="cherche"
			passer("flaire",5.3)
			return
		if delai_marque<=0. and etat!="embuscade" and _choisir_tronc(global_position,9.,false):
			delai_marque=sens.hasard.randf_range(55.,120.)
			passer("marque",16.)
			return
		nez=sens.dernier_sens=="trace" and sens.age<7.
'''),
('''				elif d<(18. if tactique=="file" else 23.) or exposition>5.:''','''				elif d>10. and d<42. and exposition<4. and approches<4 and _choisir_tronc(c,d-3.,true):
					approches+=1
					passer("cache",14.)
				elif d<(18. if tactique=="file" else 23.) or exposition>5.:'''),
("				vit=3.9 if d>19. else 1.85\n				aller(c,dt)\n			elif etat==\"rode\":\n				passer(\"cherche\",sens.hasard.randf_range(8.,16.))\n",'''				vit=1.55 if nez else 3.9 if d>19. else 1.85
				aller(c,dt)
			elif etat=="rode":
				passer("secoue" if sens.hasard.randf()<.22 else "cherche",sens.hasard.randf_range(8.,16.))
				if etat=="secoue": suite_etat="cherche"; t=1.85
'''),
("			veut_leve=1.\n			tourner_vers(c,dt)\n			if etat==\"avertit\"","			veut_leve=1.\n			tourner_vers(c,dt)\n			if etat==\"guette\" and sens.vision and d>8.5 and sens.pression<.3: vit=2.7; aller(c,dt,1.6)\n			if etat==\"avertit\""),
('''		"imite","rabat": _suivre_harde(c,d,dt)\n''','''		"imite","rabat": _suivre_harde(c,d,dt)
		"flaire":
			if sens.dernier_lieu.is_finite(): tourner_vers(sens.dernier_lieu,dt,.35)
			if sens.vision and d<11.: passer("guette",1.2)
			elif t<=0.:
				repere=c
				passer(suite_etat,sens.hasard.randf_range(16.,30.))
		"secoue":
			if t<=0. or sens.vision: passer(suite_etat,sens.hasard.randf_range(12.,24.))
		"marque": _marquer(dt)
		"cache","epie": _epier(c,d,dt)
		"saute": _sauter(c,dt)
'''))
a=t.index('func _grimper(c: Vector3'); b=t.index('func tourner_vers(')
t=t[:a]+'''func _choisir_tronc(c: Vector3, portee: float, derriere: bool) -> bool:
	# Derrière : le tronc doit passer entre lui et sa proie. Sinon, juste un arbre à marquer.
	cache={}
	var note := INF
	for a in partie.troncs(global_position if derriere else c,minf(portee,17.)):
		if a.z<.13: continue
		var pied := Vector3(a.x,sol(a.x,a.y),a.y)
		var vers := Vector3(pied.x-c.x,0.,pied.z-c.z) if derriere else Vector3(global_position.x-pied.x,0.,global_position.z-pied.z)
		var loin := vers.length()
		if derriere and (loin<8.5 or loin>36.): continue
		var place: Vector3=pied+vers.normalized()*(a.z+.52)
		place.y=sol(place.x,place.z)
		if partie.monde.interdit(place.x,place.z,.6) or partie.monde.pente(place.x,place.z)>.55 or partie.troncs(place,.7).size()>1: continue
		if derriere and cache.get("pied",Vector3.INF)==pied: continue
		if derriere and arbre.is_finite() and etat=="epie" and pied.distance_to(arbre)<2.: continue
		var n := global_position.distance_to(place)*.8+(absf(loin-15.)*.45 if derriere else 0.)-a.z*9.
		if n<note:
			note=n
			cache={pied=pied,rayon=a.z,place=place}
	return not cache.is_empty()

func _epier(c: Vector3, d: float, dt: float) -> void:
	# D'arbre en arbre. On ne le voit bouger que si on regarde au bon moment.
	if cache.is_empty(): passer("rode",20.); return
	if etat=="cache":
		var place: Vector3=cache.place
		var reste := Vector2(place.x-global_position.x,place.z-global_position.z).length()
		if t<=0. or (sens.vision and d<6.): passer("guette",2.); return
		if reste>.55:
			vit=4.6 if reste>6. else 1.9
			aller(place,dt,3.6)
			return
		arbre=cache.pied
		rayon_tronc=cache.rayon
		cote=1. if sens.hasard.randf()<.5 else -1.
		passer("epie",sens.hasard.randf_range(9.,19.))
		corps3d.faire("epie_entre" if cote>0. else "epie_entre_d",.4)
		return
	veut_leve=1.
	leve=move_toward(leve,1.,dt)
	v=0.
	var place: Vector3=cache.place
	global_position.x=lerpf(global_position.x,place.x,1.-exp(-dt*4.))
	global_position.z=lerpf(global_position.z,place.z,1.-exp(-dt*4.))
	tourner_vers(arbre,dt,4.)
	var vu := sens.pression>.3
	if vu or d<7.5 or t<=0.:
		corps3d.faire("epie_sort" if cote>0. else "epie_sort_d",.12)
		if d<7.5:
			partie.cri("bete_grogne" if sens.hasard.randf()<.5 else "bete_cri",global_position)
			passer("avertit",1.24)
			prevenu=sens.dernier_id
		elif approches<4 and _choisir_tronc(c,maxf(8.,d-2.),true):
			approches+=1
			passer("cache",14.)
		else:
			approches=0
			passer("fuit" if vu else "guette",7. if vu else 3.)

func _marquer(dt: float) -> void:
	if cache.is_empty() or t<=0. or (sens.vision and _distance_au_dernier<20.): passer("rode",22.); return
	var place: Vector3=cache.place
	if corps3d.geste!="gratte":
		if Vector2(place.x-global_position.x,place.z-global_position.z).length()>.4:
			vit=1.7
			aller(place,dt,3.2)
			return
		arbre=cache.pied
		rayon_tronc=cache.rayon
		corps3d.faire("gratte",.3)
		t=3.05
		prochaine_griffe=0.
	veut_leve=1.
	leve=move_toward(leve,1.,dt*2.)
	tourner_vers(arbre,dt,4.)
	if t<1.9 and prochaine_griffe<=0.: _griffer(true); prochaine_griffe=30.
	if t<=.1: passer("rode",24.)

func _grimper(c: Vector3, d: float, dt: float) -> void:
	if not perchoir.is_finite() or t<=0. or gene>1.3:
		passer("rode",27.)
		return
	if hauteur<.01 and Vector2(global_position.x-perchoir.x,global_position.z-perchoir.z).length()>.57:
		vit=3.55
		aller(perchoir,dt)
		return
	veut_leve=1.
	tourner_vers(arbre,dt,4.)
	if leve>.75:
		if hauteur==0.:
			_griffer(true)
			cime=sens.hasard.randf_range(3.2,5.4)
		# Il monte par tractions, avec un temps d'arrêt à chaque prise.
		var elan := .55+.75*maxf(0.,sin(t*5.4))
		var avant := hauteur
		hauteur=move_toward(hauteur,cime,dt*1.5*elan)
		vitesse_montee=(hauteur-avant)/maxf(dt,.001)
		var face := Vector3(global_position.x-arbre.x,0.,global_position.z-arbre.z).normalized()
		if hauteur>cime-.1 and sens.dernier_lieu.is_finite():
			# Tourner autour du tronc jusqu'à avoir la proie par-dessus l'épaule gauche.
			var veut := atan2(c.x-arbre.x,c.z-arbre.z)+PI-1.85
			var ecart := wrapf(veut-atan2(-face.x,-face.z),-PI,PI)
			if absf(ecart)>.25:
				face=face.rotated(Vector3.UP,signf(ecart)*dt*.5)
				vitesse_montee=.35
		global_position.x=lerpf(global_position.x,arbre.x+face.x*(rayon_tronc+.50),1.-exp(-dt*7.))
		global_position.z=lerpf(global_position.z,arbre.z+face.z*(rayon_tronc+.50),1.-exp(-dt*7.))
	regard=c+Vector3.UP
	if sens.vision and d<10.5 and hauteur>2.2: _lacher(c)

func _lacher(c: Vector3) -> void:
	var vers := Vector3(c.x-arbre.x,0.,c.z-arbre.z)
	var but_ := arbre+vers.normalized()*clampf(vers.length()-3.2,1.6,5.)
	if partie.monde.interdit(but_.x,but_.z,.5) or not partie.troncs(but_,.6).is_empty(): passer("guette",3.); return
	but_.y=sol(but_.x,but_.z)
	var chute: float=maxf(.5,sqrt(2.*maxf(.4,hauteur)/9.8)+.12)
	vol={de=global_position,a=but_,duree=chute,t=0.}
	passer("saute",chute+1.15)
	corps3d.faire("bond",.12)
	corps3d.rythme=.42/chute
	corps3d.fin_geste=chute+1.15

func _sauter(c: Vector3, dt: float) -> void:
	if vol.is_empty(): passer("guette",2.); return
	var u0: float=vol.t/vol.duree
	vol.t+=dt
	var u: float=minf(1.,vol.t/vol.duree)
	var o: Vector3=(vol.de as Vector3).lerp(vol.a,u)
	o.y=lerpf(vol.de.y,vol.a.y,u*u)+.9*u*(1.-u)
	leve=move_toward(leve,.1,dt*2.5)
	v=0.
	hauteur=0.
	global_position=o
	tourner_vers(c,dt,7.)
	if u0<1. and u>=1.:
		en_l_air=false
		corps3d.rythme=1.
		partie.rpc_tous("_son",["choc_mou",global_position,2.])
		partie.rpc_tous("_son",["bete_grogne",global_position,2.])
		partie.neige.kick(global_position+Vector3.UP*.2,Vector3.UP*4.,40)
	if t<=0.:
		vol={}
		passer("avertit" if sens.vision else "guette",1.24)
		prevenu=sens.dernier_id

'''+t[b:]
t=rep(t,('"embuscade","devore","fuit"]\n	var but_local','"embuscade","devore","fuit","cache","marque","guette"]\n	var but_local'),
("	leve = move_toward(leve, veut_leve,","	if etat==\"saute\": animer(dt); return\n	leve = move_toward(leve, veut_leve,"),
("	vie -= f; secoue = 1.; partie.cri(\"bete_cri\", global_position)\n","	vie -= f; secoue = 1.; partie.cri(\"bete_cri\", global_position)\n	if vie>0. and hauteur<.02 and etat not in [\"fenetre\",\"saute\",\"frappe\"]: corps3d.faire(\"touche\",.06)\n"))
t=t.replace("for m in membres: m.pos=Vector3.ZERO\n","approches=0\n",1) if t.count("		for m in membres: m.pos=Vector3.ZERO\n")==1 else t
ecrire('wendigo.gd',t)
t=lire('partie.gd').replace('\r\n','\n')
t=rep(t,("		var pose:PackedFloat32Array=n[13]\n",'''		var pose:PackedFloat32Array=n[13]
		var vie_: Array=n[14]
		if vie_[0]!="" and wendigo.corps3d.geste!=vie_[0]: wendigo.corps3d.faire(vie_[0])
		if vie_[0]!="": wendigo.corps3d.rythme=vie_[7]
		wendigo.nez=vie_[1]
		wendigo.bas=vie_[2]
		wendigo.cote=vie_[3]
		wendigo.arbre=vie_[4]
		wendigo.rayon_tronc=vie_[5]
		wendigo.vitesse_montee=vie_[6]
		wendigo.en_l_air=wendigo.etat=="saute" and wendigo.global_position.y-monde.sol(wendigo.global_position.x,wendigo.global_position.z)>.3
'''),
("wendigo.hauteur,vivants.horloge,baie,pose]","wendigo.hauteur,vivants.horloge,baie,pose,[wendigo.corps3d.geste,wendigo.nez,wendigo.bas,wendigo.cote,wendigo.arbre,wendigo.rayon_tronc,wendigo.vitesse_montee,wendigo.corps3d.rythme]]"),
("	Effets.nuage(self, wendigo.global_position + Vector3.UP, 2.2, Color(.05, .05, .06, .8), Vector3.UP * 1.2, 24)\n	wendigo.visible = false\n",'''	wendigo.corps.collision_layer = 0
	wendigo.corps3d.faire("mort", .15)
	if not wendigo.visible: return
	await get_tree().create_timer(16.).timeout # il s'effondre, puis la neige le reprend
	if wendigo.etat != "mort": return
	Effets.nuage(self, wendigo.global_position + Vector3.UP * .5, 2.2, Color(.05, .05, .06, .7), Vector3.UP * .8, 24)
	wendigo.visible = false
'''))
ecrire('partie.gd',t); print('ok')
