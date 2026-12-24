from ed import ed
ed('scripts/wendigo_corps.gd',
('rampe = .95, court = 5.2}','rampe = .95, court = 5.2, bondit = 6.4}'),
('"rampe", "court", "pivot", "pivot_d", "tourne", "tourne_d", "grimpe",','"rampe", "court", "bondit", "recule", "enfoui", "pivot", "pivot_d", "tourne", "tourne_d", "grimpe",'),
('"renifle", "etire", "ebroue"]\nconst TRONC','"renifle", "etire", "ebroue", "bondit", "recule", "enfoui", "esquive", "esquive_d", "plonge"]\nconst TRONC'),
('mains = .2, mains_d = .2}','mains = .2, mains_d = .2, bondit = .6, recule = .95, esquive = .5, esquive_d = .5, plonge = .35, jaillit = .3}'),
('"epie", "mort", "essai", "depece"] # le geste','"epie", "mort", "essai", "depece", "esquive", "recule", "plonge", "enfoui", "jaillit"] # le geste'),
('var leve_avant := 0.\n','var leve_avant := 0.\nvar enfonce := 0.     # profondeur sous la neige quand il se tapit\n'),
('	elif w.bas: jouer("rampe"','	elif w.etat == "enfoui": jouer("enfoui", .7)\n	elif v < -.12: jouer("recule", .3, clampf(-v / 1.7, .5, 1.6))\n	elif w.bas: jouer("rampe"'),
('			if allure != clip: guide_t = 2.5\n','''			if allure != clip: guide_t = 2.5
			# Poudreuse profonde : il ne court plus, il la franchit par bonds.
			if w.partie.monde.neige(w.global_position.x, w.global_position.z) > (.20 if clip == "bondit" else .27) and v < 9.: allure = "bondit"
'''),
('		var galope := clip.begins_with("galop")\n','		var galope := clip.begins_with("galop") or clip == "bondit"\n'),
('			allure = clip if galope else varier_galop()\n			if galope and guide_t','			allure = clip if clip.begins_with("galop") else varier_galop()\n			if clip.begins_with("galop") and guide_t'),
('clip in ["freine", "mort", "bond"]: bas = false','clip in ["freine", "mort", "bond", "esquive", "esquive_d", "plonge", "jaillit"]: bas = false'),
('	_appuis(dt)\n	_ecrire()\n','''	_appuis(dt)
	var vise := .60 if w.etat == "enfoui" else 0.
	if vise != enfonce:
		enfonce = move_toward(enfonce, vise, dt * (.34 if vise > 0. else 5.))
		modele.position.y = -enfonce
		if vise > 0. and fmod(enfonce, .05) < dt * .34: # il s'ensevelit en se secouant
			w.partie.neige.kick(w.global_position + Vector3.UP * .25, Vector3(hasard.randf_range(-1, 1), 1.3, hasard.randf_range(-1, 1)), 10)
	_ecrire()
'''),
('			w.partie.pas_bete(m, w.rotation.y, .085, .15, w.v)\n','''			w.partie.pas_bete(m, w.rotation.y, .085, .15, w.v)
			if clip == "bondit" and n.begins_with("pied"):
				var g := w.global_basis.z * w.v * .28 + Vector3.UP * 2.6
				w.partie.neige.kick(m + Vector3.UP * .15, g, 26)
				Effets.nuage(w.partie, m + Vector3.UP * .25, .55, Color(.90, .93, .97, .22), g * .35, 9)
'''),
)
ed('scripts/wendigo.gd',
('var vol := {}\n','''var vol := {}
# Ses façons d'attaquer. Celles qui marchent reviennent, celles qui lui coûtent cher disparaissent.
const PLANS := ["droit", "zigzag", "feinte", "bond", "revers"]
var savoir := {droit = .8, zigzag = 1.1, feinte = 1., bond = 1.2, revers = 1.}
var plan := ""
var plan_t := 0.
var plan_force := ""
var cote_plan := 1.
var delai_esquive := 0.
var reflexe := -1.
var delai_enfoui := 35.
var apres := "guette"
var esquives := 0
'''),
('	nez=false\n	en_l_air=e=="saute"\n','''	nez=false
	en_l_air=e=="saute"
	if e=="charge" and etat not in ["esquive","plonge"]: _planifier()
'''),
('	delai_flair-=dt\n','	delai_flair-=dt\n	delai_esquive-=dt\n	delai_enfoui-=dt\n	plan_t+=dt\n'),
('	_ecouter(dt)\n	if etat=="fenetre":','	_ecouter(dt)\n	if etat in ["esquive","plonge","jaillit","recule","enfoui"]:\n		_surprendre(dt)\n		return\n	if etat=="fenetre":'),
('	var connu := sens.dernier_lieu.is_finite()\n','	if _flairer_le_fusil(dt): return\n	var connu := sens.dernier_lieu.is_finite()\n'),
('				elif d>10. and d<42. and exposition<4.','				elif d>9. and delai_enfoui<0. and _s_enfouir(c): pass\n				elif d>10. and d<42. and exposition<4.'),
('''			ouv=minf(1.,ouv+dt*2.)
			aller(c,dt,3.8)
			if sens.vision and d<2.6''','''			ouv=minf(1.,ouv+dt*2.)
			aller(_viser_selon_plan(c,d,dt),dt,3.8)
			if etat!="charge": return
			if sens.vision and d<2.6'''),
('					partie.blesser_joueur(victime,38.)\n','					partie.blesser_joueur(victime,38.)\n					_lecon(1.4)\n'),
('func tourner_vers(c: Vector3','''# ---------- L'imprévu
func _planifier() -> void:
	var h: RandomNumberGenerator = corps3d.hasard
	var total := 0.
	for k in PLANS: total+=0. if k==plan else float(savoir[k])
	var x := h.randf()*total
	for k in PLANS:
		if k==plan: continue
		x-=float(savoir[k])
		if x<=0.:
			plan=k
			break
	if plan_force!="": plan=plan_force
	plan_t=0.
	cote_plan=1. if h.randf()<.5 else -1.
	if plan!="droit": a_deux=false
	if plan=="revers" and is_instance_valid(cible):
		# Un craquement d'un côté, lui de l'autre.
		var leurre: Vector3=cible.global_position+(cible.global_position-global_position).normalized().rotated(Vector3.UP,.5*cote_plan)*9.
		partie.cri("branche",leurre+Vector3.UP)

func _lecon(k: float) -> void:
	if savoir.has(plan): savoir[plan]=clampf(float(savoir[plan])*k,.2,4.)

func _viser_selon_plan(c: Vector3, d: float, _dt: float) -> Vector3:
	var h: RandomNumberGenerator = corps3d.hasard
	var vers := Vector3(c.x-global_position.x,0.,c.z-global_position.z).normalized()
	var flanc := vers.cross(Vector3.UP)*cote_plan
	match plan:
		"zigzag":
			if d>5. and plan_t>.7+.35*h.randf() and delai_esquive<.6 and v>4.:
				plan_t=0.
				cote_plan=-cote_plan
				if _esquiver(cote_plan,"charge"): return c
			return c+flanc*minf(4.,d*.4)
		"feinte":
			if d<8.5 and plan_t<20.: # il coupe au dernier moment, contourne, et revient
				plan_t=20.
				partie.cri("bete_grogne",global_position)
			if plan_t>=20. and plan_t<21.7: return global_position+(flanc*1.5-vers*.35)*6.
			if plan_t>=21.7: plan="bond" if h.randf()<.6 else "droit"
			return c
		"revers":
			if is_instance_valid(cible) and plan_t<4.2:
				var dos: Vector3=cible.global_basis.z.normalized()
				if dos.dot(-vers)<.45: return c+dos*4.5+flanc*lerpf(1.,6.,clampf((d-3.)/8.,0.,1.))
			return c
	if sens.vision and d>4. and d<(8.2 if plan=="bond" else 5.6) and frappe<=0. and global_basis.z.dot(vers)>.95 and leve<.2 and v>2.5 and (plan=="bond" or h.randf()<.02):
		_plonger(c)
	return c

func _libre_a(o: Vector3) -> bool:
	return partie.monde.passage(global_position,o,.45) and not partie.monde.interdit(o.x,o.z,.5) and partie.troncs(o,.75).is_empty() and absf(sol(o.x,o.z)-global_position.y)<1.1

func _esquiver(c_: float, retour: String) -> bool:
	for s in [c_,-c_]:
		var fin := global_position+global_basis.x.normalized()*float(s)*2.7+global_basis.z.normalized()*(.9 if retour=="charge" else -.3)
		if not _libre_a(fin): continue
		fin.y=sol(fin.x,fin.z)
		vol={de=global_position,a=fin,t=0.,v=v}
		apres=retour
		delai_esquive=corps3d.hasard.randf_range(1.3,3.4)
		esquives+=1
		etat="esquive"
		t=.82
		corps3d.faire("esquive" if s>0. else "esquive_d",.10)
		partie.rpc_tous("_son",["bete_souffle",global_position,1.])
		return true
	return false

func _plonger(c: Vector3) -> void:
	var vers := Vector3(c.x-global_position.x,0.,c.z-global_position.z)
	var fin := global_position+vers.normalized()*maxf(1.5,vers.length()-1.15)
	if not _libre_a(fin): return
	fin.y=sol(fin.x,fin.z)
	victime=cible
	vol={de=global_position,a=fin,t=0.,touche=false}
	etat="plonge"
	t=1.12
	frappe=2.4
	corps3d.faire("plonge",.10)
	partie.cri("bete_cri",global_position)

func _flairer_le_fusil(dt: float) -> bool:
	# On le met en joue : il le sent. Plus on lui a tiré dessus, plus il réagit vite.
	if etat not in ["charge","guette","avertit","cherche","rode","tourne"] or hauteur>.01 or corps3d.geste in ["dresse","baisse"]: return false
	var menace: Joueur=null
	for j: Joueur in partie.joueurs.values():
		if not j.vivant(): continue
		var arme: String=j.armes.cour if j.local else j.arme_vue
		if arme!="fusil" or j.local and j.cartouches<=0: continue
		var vers := global_position+Vector3.UP*1.1-j.tete.global_position
		if vers.length()>30.: continue
		var axe := Vector3(-sin(j.rotation.y)*cos(j.pitch),sin(j.pitch),-cos(j.rotation.y)*cos(j.pitch))
		if axe.dot(vers.normalized())>cos(.05+.55/maxf(2.,vers.length())) and partie.vue(j.tete.global_position,global_position+Vector3.UP*1.2): menace=j; break
	if not menace:
		reflexe=-1.
		return false
	var h: RandomNumberGenerator = corps3d.hasard
	if reflexe<0.: reflexe=h.randf_range(.22,.65)*lerpf(1.,.55,clampf(sens.coups/6.,0.,1.))
	reflexe-=dt
	if reflexe>0.: return false
	reflexe=h.randf_range(.5,1.3)
	if delai_esquive>0.: return false
	if h.randf()>clampf(.45+.1*sens.coups,.45,.88): return false
	var d := global_position.distance_to(menace.global_position)
	if leve>.4 or d<9. and etat!="charge" and h.randf()<.45:
		if d>13. and _choisir_tronc(menace.global_position,d,true): # assez loin : derrière un arbre
			passer("cache",12.)
			return true
		apres="charge" if d<11. and h.randf()<.7 else "guette"
		etat="recule"
		t=h.randf_range(.9,1.9)
		return true
	return _esquiver(1. if h.randf()<.5 else -1.,etat if etat!="avertit" else "charge")

func _s_enfouir(c: Vector3) -> bool:
	# Dans une neige profonde, hors de vue, sur le chemin probable : il s'y couche et attend.
	delai_enfoui=corps3d.hasard.randf_range(12.,30.)
	var vers := Vector3(c.x-global_position.x,0.,c.z-global_position.z)
	if vers.length()>34. or partie.monde.neige(global_position.x,global_position.z)<.24 or not _cache(global_position): return false
	if partie.monde.pente(global_position.x,global_position.z)>.4 or corps3d.hasard.randf()<.35: return false
	delai_enfoui=150.
	etat="enfoui"
	t=corps3d.hasard.randf_range(35.,75.)
	v=0.
	return true

func _jaillir() -> void:
	etat="jaillit"
	t=1.4
	vol={t=0.,touche=false}
	leve=1.
	corps3d.faire("jaillit",.05)
	partie.cri("bete_cri",global_position)
	partie.rpc_tous("_gerbe_neige",[global_position])

func _surprendre(dt: float) -> void:
	vit=0.
	ouv=move_toward(ouv,.9 if etat in ["plonge","jaillit"] else .2,dt*3.)
	if is_instance_valid(cible): regard=cible.global_position+Vector3.UP*1.4
	match etat:
		"recule":
			veut_leve=0.
			if sens.dernier_lieu.is_finite(): tourner_vers(sens.dernier_lieu,dt,2.4)
			vit=-1.75
			var derriere := global_position-global_basis.z.normalized()*1.1
			if t<=0. or not _libre_a(derriere): passer(apres,sens.hasard.randf_range(5.,9.) if apres=="charge" else 2.)
		"enfoui":
			if gene>2.6: gene=0.
			if corps3d.enfonce>.5:
				for j: Joueur in partie.debout():
					if j.global_position.distance_to(global_position)<3.3 and not partie.pres_du_feu(j.global_position,7.):
						victime=j
						var v_ := j.global_position-global_position
						rotation.y=atan2(v_.x,v_.z)
						_jaillir()
						return
			if t<=0.:
				suite_etat="rode"
				passer("secoue",1.85)
		"jaillit":
			veut_leve=1.
			if vol.t>=.36 and not vol.touche:
				vol.touche=true
				if sens.contact(partie,victime,global_position,global_basis.z.normalized()):
					partie.blesser_joueur(victime,24.)
					partie.cri("chair",global_position)
			if t<=0.: passer("charge" if sens.vision and corps3d.hasard.randf()<.5 else "guette",4.); prevenu=sens.dernier_id
		"plonge":
			veut_leve=0.
			if vol.t>=.66 and not vol.touche:
				vol.touche=true
				partie.rpc_tous("_son",["choc_mou",global_position,2.])
				partie.neige.kick(global_position+global_basis.z*1.1+Vector3.UP*.2,Vector3.UP*3.4,34)
				if sens.contact(partie,victime,global_position,global_basis.z.normalized()):
					partie.blesser_joueur(victime,34.)
					_lecon(1.4)
				else: _lecon(.85)
			if t<=0.: passer("charge" if sens.vision and corps3d.hasard.randf()<.4 else "guette" if sens.vision else "cherche",6.)
		"esquive":
			veut_leve=0.
			if sens.dernier_lieu.is_finite() and vol.t>.45: tourner_vers(sens.dernier_lieu,dt,3.)
			if t<=0.:
				if apres=="charge":
					etat="charge"
					t=6.
					v=maxf(v,3.)
				else: passer(apres,2.2)

func _elancer(dt: float) -> void: # déplacements portés par le geste lui-même
	if vol.is_empty(): return
	vol.t+=dt
	var u := 0.
	var arc := 0.
	if etat=="esquive": u=smoothstep(.10,.54,vol.t)
	elif etat=="plonge":
		u=clampf((float(vol.t)-.24)/.44,0.,1.)
		arc=1.5*u*(1.-u)
	if etat in ["esquive","plonge"]:
		var o: Vector3=(vol.de as Vector3).lerp(vol.a,u)
		o.y=lerpf(global_position.y-float(vol.get("arc",0.)),sol(o.x,o.z),1.-exp(-dt*14.))+arc
		vol["arc"]=arc
		global_position=o
		v=0.

func tourner_vers(c: Vector3'''),
('	if etat=="saute": animer(dt); return\n','''	if etat=="saute": animer(dt); return
	if etat in ["esquive","plonge","jaillit","enfoui"]:
		_elancer(dt)
		leve=move_toward(leve,veut_leve,dt*2.)
		if etat=="enfoui": v=0.
		if etat!="esquive" and etat!="plonge": global_position.y=lerpf(global_position.y,sol(global_position.x,global_position.z),1.-exp(-dt*14.))
		animer(dt)
		return
'''),
('	vie -= f; secoue = 1.;','	if etat=="enfoui": _jaillir()\n	if etat in ["charge","plonge","esquive"]: _lecon(.6)\n	vie -= f; secoue = 1.;'),
('etat not in ["fenetre","saute","frappe"]: corps3d.faire(corps3d.varier("touche")','etat not in ["fenetre","saute","frappe","plonge","jaillit"]: corps3d.faire(corps3d.varier("touche")'),
)
ed('scripts/partie.gd',('func chute_de_neige(o: Vector3)','''@rpc("authority", "call_local", "reliable")
func _gerbe_neige(o: Vector3) -> void: # la poudreuse explose
	for i in 5: neige.kick(o + Vector3(randf_range(-.8, .8), .3, randf_range(-.8, .8)), Vector3(randf_range(-2., 2.), 5., randf_range(-2., 2.)), 40)
	for i in 3: Effets.nuage(self, o + Vector3.UP * (.4 + .5 * i), 1.1, Color(.92, .94, .98, .34), Vector3(randf_range(-1., 1.), 2.2, randf_range(-1., 1.)), 16)
	foret.tomber(o + Vector3.UP * 3.)
	Sons.jouer("choc_mou", o, 6., .7, 60.)
func chute_de_neige(o: Vector3)'''))
