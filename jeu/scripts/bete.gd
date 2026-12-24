class_name Bete
extends Node3D
## Le gibier et les loups. La chute articulée adapte chaque appui à la neige.
const ESPECES := {
	cerf = {vie = 60., viande = 5, marche = 1.5, fuite = 9., fuir = 26., a = {idle = "idle", marche = "walk", fuite = "run", alerte = "idle"}, vm = 1.55, vf = 8.2, e = 1., l = 1.7, h = 1.0, poids = 60., rayon = .40},
	lievre = {vie = 8., viande = 1, marche = .8, fuite = 7., fuir = 11., a = {idle = "idle", marche = "marche", fuite = "fuite", alerte = "alerte"}, vm = .8, vf = 5., e = 1., l = .42, h = .16, poids = 3., rayon = .20},
	renard = {vie = 18., viande = 1, marche = 1.1, fuite = 7.4, fuir = 17., a = {idle = "idle", marche = "marche", fuite = "fuite", alerte = "alerte"}, vm = 1., vf = 5.5, e = 1., l = .7, h = .32, poids = 7., rayon = .22},
	sanglier = {vie = 80., viande = 4, marche = 1., fuite = 6.4, fuir = 13., a = {idle = "idle", marche = "marche", fuite = "fuite", alerte = "alerte"}, vm = 1., vf = 5., e = 1., l = 1.2, h = .5, poids = 70., rayon = .30},
	loup = {vie = 45., viande = 2, marche = 1.6, fuite = 7.6, fuir = 0., a = {idle = "idle", marche = "trot", fuite = "course", alerte = "hurlement", attaque = "attaque"}, vm = 2.6, vf = 7.5, e = 1., l = 1.2, h = .62, poids = 38., rayon = .30}}
var partie: Partie; var espece := "cerf"; var S: Dictionary; var ap: AnimationPlayer; var sk: Skeleton3D; var modele: Node3D; var corps := AnimatableBody3D.new()
var vie := 1.; var etat := "broute"; var t := 0.; var but := Vector3.ZERO; var v := 0.; var vit := 0.; var maison := Vector3.ZERO; var mort := false; var vide := false; var cible: Joueur; var cour := ""; var net := []; var mord := 0.; var chef: Bete; var chute
var biche := false
var blessure := -1 # antérieur G/D, postérieur G/D ou aucune
var phase := 0.
var numero_pas := 0
var repos := false
var milieu := 0.
var flair_t := 0.
var piste_t := -1.
var proie: Bete
var posture
var veto := 0.
var cache_cap := Vector3.ZERO
var prochain_cap := 0.
var dernier_pas := Vector3.INF
var alerte_source := Vector3.ZERO
var indice_depose := false

var besoins := preload("res://scripts/besoins_betes.gd").new()
var navigation := preload("res://scripts/detour.gd").new()
var accumule:=.0
var distance_active:=20.
var regard:=.0
var couché:=.0
var son:=.0
var intensite:=.0
var percu:Joueur
var dernier_contact:=Vector3.ZERO
var memoire_contact:=.0
var face_t:=.0
var rang:=0
var detour_t:=.0
var veille_prochaine:=.0
var stagnation:=.0
var mesure:=Vector3.INF
var reserve:=Vector3.INF
var repas:Dictionary={}
var dernier_repas:=-INF
var sursaut:={}
var buee:=2.
var elan:=Vector2.ZERO
var volte:=.0
var ecart_angle:=.0
var esquive_t:=.0
var saute_t:=.0
var repris:=false
var reprise_t:=.0
var volte_n:=0
var elan_v:=Vector2.ZERO
var ancien_v:=0.
var delai_repas:=0.
var endormi:=-1.

func _init(p: Partie, e: String, o: Vector3) -> void: partie = p; espece = e; S = ESPECES[e]; vie = S.vie; maison = o; position = o
func _ready() -> void:
	phase=randf()*TAU
	besoins.initialiser(espece,phase)
	navigation.graphe=partie.monde.detour.graphe
	for b in partie.betes:
		if b.espece==espece: rang+=1
	veille_prochaine=2.+phase*.71
	maison.y=partie.monde.sol(maison.x,maison.z)
	milieu=randf()*.3
	if biche: scale=Vector3.ONE*.88
	modele = Outils.modele("biche" if biche else espece); add_child(modele); modele.scale = Vector3.ONE * float(S.e); sk = modele.find_children("*", "Skeleton3D", true, false)[0]; ap = modele.find_children("*", "AnimationPlayer", true, false)[0]; ap.playback_default_blend_time = .28
	posture=preload("res://scripts/posture.gd").new()
	posture.bete=self
	sk.add_child(posture)
	for k in S.a: if k != "attaque": ap.get_animation(trouver(S.a[k])).loop_mode = Animation.LOOP_LINEAR
	preload("res://scripts/pelage.gd").poser(Outils.mailles(modele)[0], sk, modele, "biche" if biche else espece)
	for m in Outils.mailles(modele):
		if m.name.begins_with("Pelage"): continue
		for i in m.mesh.get_surface_count():
			var mat:=m.mesh.surface_get_material(i) as BaseMaterial3D
			if not mat: continue
			var humide:=mat.resource_name=="Cornee-humide"
			mat.roughness=.134 if humide else .37 if mat.resource_name=="Truffe" else .91
			if (i==0 and espece in ["loup","cerf","lievre"]) or mat.resource_name=="Membres-hiver":
				# Les fibres projetées dans la pose de repos suivent le mouvement.
				mat.detail_enabled=true
				mat.detail_uv_layer=BaseMaterial3D.DETAIL_UV_2
				mat.detail_blend_mode=BaseMaterial3D.BLEND_MODE_MUL
				mat.detail_albedo=load("res://modeles/renard_PelageHiver.jpg")
				mat.normal_scale=.34
			mat.metallic=0.
			mat.metallic_specular=.54 if humide else .18
			if humide:
				mat.clearcoat_enabled=true
				mat.clearcoat=.22 if espece=="renard" else .63
				mat.clearcoat_roughness=.21 if espece=="renard" else .117
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = S.rayon; s.height = maxf(S.l, S.rayon * 2.1); c.shape = s; c.rotation.x = PI / 2; c.position.y = S.h; corps.add_child(c); corps.collision_layer = 4; corps.collision_mask = 0; corps.sync_to_physics = false; corps.set_meta("bete", self); corps.set_meta("matiere", "sang"); add_child(corps); position.y = partie.monde.sol(position.x, position.z); t = randf() * 8.; rotation.y = randf() * TAU
func trouver(n: String) -> String:
	for a in ap.get_animation_list(): if a == n or a.ends_with("/" + n): return a
	return ap.get_animation_list()[0]
func jouer(n: String, k := 1.) -> void:
	if cour != n:
		cour = n
		ap.play(trouver(n if n=="fouille" and ap.has_animation(n) else S.a.get(n,S.a.idle)))
	ap.speed_scale = k
func activite(distance: float, ici: float) -> void:
	visible = ici < 113.
	if mort: return
	distance_active=distance
	repos = distance > 118.
	if repos and endormi<0.:
		endormi=partie.t_jeu
	elif not repos and endormi>=0.:
		# La physiologie rattrape le temps passé hors zone sans simuler
		# des milliers de mouvements ou de rayons hors de portée.
		if partie.hote():
			besoins.avancer(maxf(.0,partie.t_jeu-endormi),partie.ciel.heure,partie.vivants.tempete,0.,"dort" if etat=="dort" else "veille",position.distance_to(maison),.0)
		endormi=-1.
		milieu=0.
	ap.active = ici < 86.
	if posture:
		posture.active = ici < clampf(16.+float(S.l)*19.,24.,48.)
		if posture.decal: posture.decal.visible = ici<17.

func famille() -> Bete:
	var origine:Bete=chef if chef else self
	if espece=="cerf":
		for b in partie.betes:
			if b.chef==origine and b.biche and not b.mort and b.vie>=b.S.vie: return b
	return origine if not origine.mort else self

func danger(source: Vector3, urgence: bool) -> void:
	if mort or etat=="fuit" or etat=="charge": return
	alerte_source=source
	if urgence:
		fuir(source)
		return
	besoins.peur=maxf(.48,besoins.peur)
	if etat!="guette":
		etat="guette"
		t=1.14+.24*cos(phase)
		veille_prochaine=besoins.heure_locale+7.

func signaler(source: Vector3, urgence: bool) -> void:
	danger(source,urgence)
	if espece not in ["cerf","sanglier"]: return
	var guide:Bete=chef if chef else self
	for b in partie.betes:
		if b!=self and not b.mort and (b==guide or b.chef==guide) and global_position.distance_squared_to(b.global_position)<1444.:
			var loin:=global_position.distance_to(b.global_position)
			if urgence and b==guide and espece=="cerf" and Sons.existe("sabots"):
				partie.rpc_tous("_son",["sabots",global_position,-4.])
			if urgence and loin>3. and b.etat not in ["fuit","charge"]:
				# L'alerte court dans la harde : une tête se lève, puis la suivante, puis tout part.
				b.sursaut={t=.10+loin*.030+.16*absf(sin(b.phase*3.)),source=source,but=b.global_position+(but-global_position).normalized().rotated(Vector3.UP,.18*sin(b.phase))*65.,fin=t+.38*cos(b.phase)}
				b.danger(source,false)
				continue
			b.danger(source,urgence)
			if urgence and b.etat=="fuit":
				b.but=b.global_position+(but-global_position).normalized().rotated(Vector3.UP,.18*sin(b.phase))*65.
				b.t=t+.38*cos(b.phase)

func croiser() -> void:
	var o:=global_position
	var w:=partie.wendigo
	if w and w.visible and w.etat!="mort" and o.distance_squared_to(w.global_position)<(289. if w.etat=="rabat" else 2304.):
		if not (espece=="cerf" and w.etat=="imite" and w.get("tactique")=="harde"):
			cible=null
			signaler(w.global_position,true)
			return
	if etat in ["fuit","charge"] or espece=="loup": return
	for autre in partie.betes:
		if autre==self or autre.mort or autre.repos: continue
		var distance:=o.distance_squared_to(autre.global_position)
		if distance>676.: continue
		if autre.espece=="loup" or (espece=="lievre" and autre.espece=="renard"):
			var senti:=besoins.sentir(o,autre.position,partie.vivants.vent,partie.vivants.tempete)
			if distance<25. or senti>.25 or (global_basis.z.dot((autre.position-o).normalized())>besoins.profil.seuil and partie.vue(o+Vector3.UP*S.h,autre.position+Vector3.UP*autre.S.h)):
				signaler(autre.position,distance<225. or autre.v>2.)
				return
		if espece=="renard" and autre.espece=="lievre" and distance<81. and etat!="mulote" and besoins.faim>.34:
			etat="va"
			but=autre.position
			t=2.2
		if distance<1.6 and etat in ["va","broute"]:
			etat="va"
			but=o+(o-autre.position).normalized()*3.5
			t=2.4

func percevoir() -> void:
	# La source retenue est celle du stimulus. Un son derrière le talus ne
	# donne ni les coordonnées actuelles ni l'identité de son auteur.
	percu=null
	intensite=0.
	son=0.
	var o:=global_position
	var source:=Vector3.ZERO
	var meteo:float=partie.vivants.tempete
	for bruit in partie.bruits:
		var puissance:float=bruit[1]*besoins.profil.oreille*(1.-meteo*.46)/maxf(1.,o.distance_to(bruit[0]))
		if puissance>son:
			son=puissance
			source=bruit[0]
	var feu:=Vector3.INF
	var mini:=INF
	for f in partie.lieux.foyers:
		if f.feu<=0.: continue
		var d:=o.distance_squared_to(f.pos)
		if d<mini:
			mini=d
			feu=f.pos
	if mini<64. and etat not in ["fuit","charge"]:
		fuir(feu)
		cible=null
		return
	if espece=="renard" and mini<400. and besoins.faim>.55 and etat in ["va","broute"] and besoins.risque(feu)<.1:
		but=feu+(o-feu).normalized()*9.2
		etat="va"
		t=5.
	var jour:=1.-partie.ciel.nuit()
	var oeil:=o+Vector3.UP*float(S.h)*1.24
	for j:Joueur in partie.joueurs.values():
		if not j.vivant(): continue
		var direction:=j.position-o
		if direction.length_squared()>4900.: continue
		var odeur:=besoins.sentir(o,j.position,partie.vivants.vent,meteo,1.26 if j.viande>0 else 1.)
		var lumiere:=maxf(jour,.89 if j.lampe_on else .0)*(1.-.53*meteo)
		var vue:=besoins.voir(global_basis.z.normalized(),direction,lumiere,j.vitesse_sol(),j.accroupi)
		if vue>0. and not partie.vue(oeil,j.position+Vector3.UP*(.72 if j.accroupi else 1.33)): vue=0.
		var preuve:=maxf(vue,odeur*.83)
		if direction.length_squared()<3.24: preuve=1.
		if preuve>intensite:
			percu=j
			intensite=preuve
	if etat in ["fuit","charge"]: return
	if espece=="loup":
		if son>2.65:
			fuir(source)
			cible=null
		elif percu and intensite>.09:
			dernier_contact=percu.position
			memoire_contact=3.6
			cible=percu
		elif son>.86 and etat in ["va","broute","dort"]:
			but=source
			etat="piste"
			t=5.
		return
	if espece=="sanglier" and percu and o.distance_squared_to(percu.position)<13.7 and mord<0. and etat!="guette" and vie>=S.vie*.5:
		cible=percu
		etat="charge"
		but=o+(percu.position-o).slide(Vector3.UP).normalized()*6.
		t=1.12
		mord=9.
		besoins.retenir(percu.position)
		return
	var danger_fort:=intensite>.70 or son>1.3
	if intensite>.12 or son>.49:
		var ici:Vector3=source if son>.49 and (not percu or son>1.3) else percu.position
		var inquiet:=etat=="guette" and t<=0.
		signaler(ici,danger_fort or inquiet)

func _examiner(dt: float) -> void:
	var guide:=famille()
	besoins.avancer(dt,partie.ciel.heure,partie.vivants.tempete,v,etat,Vector2(position.x-maison.x,position.z-maison.z).length(),position.distance_to(guide.position))
	croiser()
	percevoir()
	if etat in ["fuit","charge","attaque","encercle","teste","chasse","retour","mulote","fouille","mange","cache","piste"]: return
	if etat=="guette" and t>0.: return
	if espece in ["loup","renard"] and _charogne(): return
	if espece=="renard" and reserve.is_finite() and besoins.faim>.62:
		if _distance(reserve)<1.17:
			besoins.faim-=.39
			reserve=Vector3.INF
			etat="mulote"
			t=2.55
		else:
			but=reserve
			etat="va"
			t=2.1
		return
	if espece=="loup":
		if _predation(): return
		if flair_t<=0. and _pister(): return
	var sentinelle:=espece=="cerf" and not biche and besoins.heure_locale>=veille_prochaine
	var precedent:=besoins.priorite
	var choix:=besoins.choisir(partie.vivants.tempete,vie<S.vie and espece=="cerf",sentinelle,besoins.risque(position))
	# Un îlot de nourriture à portée du museau passe avant le retour au domaine.
	if etat=="broute" and t<=0. and espece in ["renard","sanglier"] and veto<=0. and besoins.faim>.19 and besoins.peur<.3 and partie.vivants.tempete<.62:
		choix="nourriture"
		besoins.priorite=choix
	if t>0. and choix==precedent and etat!="guette": return
	# L'arrêt de la fouille précédente devient une occasion d'écouter.
	if choix=="surveillance":
		alerte_source=position+global_basis.z.rotated(Vector3.UP,sin(phase+besoins.heure_locale)*.91)*12.
		veille_prochaine=besoins.heure_locale+8.+phase
		etat="guette"
		t=2.84
		return
	if choix=="nourriture" and veto<=0. and espece in ["renard","sanglier"]:
		etat="mulote" if espece=="renard" else "fouille"
		t=2.55 if espece=="renard" else 5.
		indice_depose=false
		veto=13.+phase*2.7
		return
	if choix=="nourriture" and espece not in ["renard","loup"] and besoins.risque(position)<.2 and partie.monde.voie(position.x,position.z).w>.14:
		etat="broute"
		t=6.+phase
		return
	if choix in ["repos","abri","isolement","eau"] and besoins.but_naturel.is_finite() and choix==precedent and position.distance_to(besoins.but_naturel)<2.:
		_arrivee()
		return
	var origine:=position
	if choix=="groupe": origine=guide.position
	if choix=="territoire": origine=maison
	if choix=="isolement" and guide!=self: origine=position+(position-guide.position).normalized()*7.
	but=besoins.ressource(self,origine,choix)
	besoins.but_naturel=but
	etat="abri" if choix in ["abri","isolement"] else "va"
	t=maxf(4.,position.distance_to(but)/S.marche*1.72)
	if _distance(but)<1.02: _arrivee()

func _arrivee() -> void:
	vit=0.
	match besoins.priorite:
		"eau": etat="boit"
		"isolement": etat="blesse"
		"repos","abri": etat="dort"
		_: etat="broute"
	t=7.8 if etat=="boit" else 16. if etat in ["blesse","dort"] else 4.+phase

func _distance(q: Vector3) -> float:
	return Vector2(position.x-q.x,position.z-q.z).length()

func penser(dt: float) -> void:
	if not sursaut.is_empty():
		sursaut.t-=dt
		if sursaut.t<=0.:
			var s:=sursaut
			sursaut={}
			danger(s.source,true)
			if etat=="fuit":
				but=s.but
				t=s.fin
	if mort or repos: return
	t-=dt
	mord-=dt
	veto-=dt
	prochain_cap-=dt
	flair_t-=dt
	memoire_contact-=dt
	delai_repas-=dt
	milieu-=dt
	accumule+=dt
	vit=0.
	if milieu<=0. or (t<=0. and etat in ["broute","dort","guette"]) or (espece=="loup" and flair_t<=0. and etat=="broute"):
		milieu=(.105 if distance_active<25. else .26 if distance_active<59. else .55)+.011*phase
		_examiner(accumule)
		accumule=0.
	if etat in ["attaque","teste","encercle","chasse"]:
		_chasser(dt)
		return
	match etat:
		"va","abri","piste","cache":
			vit=3.35 if etat=="piste" else 2.44 if etat=="cache" else S.marche
			aller(but,dt,3.8 if etat=="piste" else 2.4)
			if t<=0. or _distance(but)<1.13:
				if etat=="cache":
					reserve=position
					partie.pistes.indice("fouille",position,rotation.y)
				if etat in ["piste","cache"] or _distance(but)>2.:
					etat="broute"
					t=.33
				else: _arrivee()
		"guette","retour":
			if reprise_t>0.:
				reprise_t-=dt
				tourner(cible.position if cible else alerte_source,dt,5.2)
				if reprise_t<=0. and cible and cible.vivant():
					etat="charge"
					but=position+(cible.position-position).slide(Vector3.UP).normalized()*7.
					t=1.25
				return
			tourner(alerte_source,dt,.98 if etat=="retour" else 1.21)
			if t<=0. and etat=="retour":
				etat="broute"
				t=.14
		"fuit":
			vit=S.fuite
			if espece=="cerf" and vie<S.vie: vit*=clampf(.41+vie/S.vie*.47,.42,.87)
			var vise:=but
			if espece=="lievre": vise=position+(but-position).rotated(Vector3.UP,sin(t*6.9+phase)*.73)
			aller(vise,dt,7. if espece=="lievre" else 4.1)
			if t<=0. or _distance(but)<1.5:
				etat="retour" if espece=="cerf" else "broute"
				t=2.6 if espece=="cerf" else .23
		"charge":
			vit=S.fuite
			aller(but,dt,4.35)
			if cible and cible.vivant() and _distance(cible.position)<1.46 and partie.vue(position+Vector3.UP*.6,cible.position+Vector3.UP):
				partie.blesser_joueur(cible,8.)
				t=0.
			if t<=0. or _distance(but)<.62:
				# Les plus teigneux font demi-tour et rechargent une fois.
				if not repris and sin(phase*5.)>.35 and cible and cible.vivant() and _distance(cible.position)<7. and vie>=S.vie*.5:
					repris=true
					etat="guette"
					t=.62
					alerte_source=cible.position
					reprise_t=.55
				else: fuir(cible.position if cible else but)
		"mange":
			if repas.is_empty() or not partie.vivants.viandes.has(repas):
				etat="broute"
				t=.1
			elif t<=0.:
				besoins.faim=maxf(.0,besoins.faim-.55)
				dernier_repas=repas.t
				if espece=="renard":
					etat="cache"
					but=besoins.ressource(self,position,"abri")
					t=9.
				else:
					# Un premier loup laisse des restes odorants. La seconde
					# visite peut épuiser le site une fois la bête attirée.
					if partie.vivants.horloge-repas.t>55.:
						partie.vivants.consommer(repas)
					else:
						partie.pistes.indice("repas",repas.pos,rotation.y)
						dernier_repas=-INF
						delai_repas=32.
					etat="broute"
					t=4.
				repas={}
		"mulote","fouille":
			var o:=position
			if etat=="mulote" and t<1.58 and t>.94: vit=2.65
			if etat=="fouille" and t<4.2 and t>1.05 and o.distance_squared_to(partie.moi.global_position)<324.:
				var museau:=o+global_basis.z*.77+global_basis.x*sin((5.-t)*4.1)*.095
				museau.y=partie.monde.sol(museau.x,museau.z)
				if int(t*6.)!=int((t+dt)*6.):
					partie.neige.add_sphere(museau,.154,.108)
					partie.neige.kick(museau+Vector3.UP*partie.monde.neige(museau.x,museau.z),global_basis.x*sin(t*4.)*.83+Vector3.UP*.46,4)
			if not indice_depose and t < (.8 if etat=="mulote" else 3.72):
				indice_depose=true
				var trou := o+global_basis.z*(.44 if etat=="mulote" else .71)
				partie.pistes.indice("fouille",trou,rotation.y)
				if o.distance_to(partie.moi.global_position)<20.:
					partie.neige.add_sphere(trou,.17,.13)
					Effets.gerbe(partie,trou+Vector3.UP*partie.monde.neige(trou.x,trou.z),Vector3.UP,"neige",.38)
			if t<0.:
				etat="broute"
				t=randf_range(2.,6.)

func fuir(de: Vector3) -> void:
	repris=false
	etat="fuit"
	t=4.5+1.25*cos(phase)
	alerte_source=de
	besoins.retenir(global_position)
	besoins.retenir(de)
	var a:=atan2(position.x-de.x,position.z-de.z)+.37*sin(phase)
	but=position+Vector3(sin(a),0,cos(a))*minf(67.,S.fuite*t*1.52)
	but.x=clampf(but.x,-196,196)
	but.z=clampf(but.z,-196,196)
	prochain_cap=0.

func _pister() -> bool:
	flair_t=.66+.08*sin(phase)
	var trace:Array=partie.pistes.flair(position,piste_t,proie)
	if not trace.is_empty():
		but=trace[0]
		piste_t=trace[1]
		proie=trace[3]
	elif chef and not chef.mort and chef.etat=="piste":
		but=chef.but+Vector3(sin(phase),0,cos(phase))*2.2
	else: return false
	etat="piste"
	t=5.
	return true

func _charogne() -> bool:
	if delai_repas>0.: return false
	var odeur:Dictionary=partie.vivants.repas(position,espece,70.)
	if odeur.is_empty() or odeur.t==dernier_repas or partie.pres_du_feu(odeur.pos,7.): return false
	var d:=_distance(odeur.pos)
	if d>10. and besoins.sentir(position,odeur.pos,partie.vivants.vent,partie.vivants.tempete,1.58)<.07 and d>29.: return false
	repas=odeur
	but=repas.pos
	if d<1.38:
		etat="mange"
		t=4.8 if espece=="renard" else 8.6
	else:
		etat="va"
		t=2.1
	return true

func _predation() -> bool:
	if cible and cible.vivant() and memoire_contact>0. and partie.t_jeu>90.:
		if not partie.pres_du_feu(dernier_contact,8.) and partie.lieux.dedans(dernier_contact)=="" and _distance(dernier_contact)<34.:
			etat="encercle"
			t=4.4+phase*.47
			if not chef: Sons.jouer("loup",position,2.,1.,120.)
			return true
	if besoins.faim<.37: return false
	var meilleur:=-INF
	var retenue:Bete
	for b in partie.betes:
		if b.espece!="cerf" or b.mort or b.repos: continue
		var distance:=position.distance_to(b.position)
		if distance>40. or distance<2.: continue
		var piste:=besoins.sentir(position,b.position,partie.vivants.vent,partie.vivants.tempete)
		if piste<.15 and (global_basis.z.dot((b.position-position).normalized())<-.12 or not partie.vue(position+Vector3.UP*.66,b.position+Vector3.UP)): continue
		var score:float=1.-distance*.022+(.93 if b.vie<b.S.vie else 0.)+(.15 if b.biche else 0.)
		if score>meilleur:
			meilleur=score
			retenue=b
	if not retenue: return false
	# Une piste en sang reste prioritaire sur une cible disparate.
	if flair_t<=0. and _pister(): return true
	proie=retenue
	dernier_contact=proie.position
	memoire_contact=3.
	etat="chasse"
	t=17.
	return true

func _chasser(dt: float) -> void:
	if etat=="chasse":
		if not proie or proie.mort or t<=0. or _distance(proie.position)>51.:
			etat="broute"
			t=.18
			return
		if milieu<dt*1.2 or memoire_contact<.4:
			if besoins.sentir(position,proie.position,partie.vivants.vent,partie.vivants.tempete)>.1 or partie.vue(position+Vector3.UP*.72,proie.position+Vector3.UP):
				dernier_contact=proie.position
				memoire_contact=2.5
		if memoire_contact<=0.:
			etat="piste"
			but=dernier_contact
			t=2.
			return
		var ecart:=_distance(dernier_contact)
		vit=S.fuite
		var flanc:=Vector3.UP.cross(dernier_contact-position).normalized()*sin(rang*2.35)*minf(4.5,ecart*.27)
		aller(dernier_contact+flanc,dt,4.7)
		if mord<=0. and position.distance_to(proie.position)<1.87 and partie.vue(position+Vector3.UP*.64,proie.position+Vector3.UP*.93):
			mord=1.36
			proie.toucher(23.,global_basis.z,proie.position+Vector3.UP*.81)
		return
	if not cible or not cible.vivant() or memoire_contact<=0.:
		etat="piste"
		but=dernier_contact
		t=3.
		return
	var c:=dernier_contact
	var d:=position.distance_to(c)
	var face:=(Basis(Vector3.UP,cible.rotation.y)*Vector3.FORWARD).dot((position-c).normalized())
	var retraite:bool=partie.pres_du_feu(c,8.) or partie.lieux.dedans(c)!="" or son>2.65
	if d<11. and face>.81 and partie.vue(c+Vector3.UP*1.3,position+Vector3.UP*.64):
		face_t+=dt
		if face_t>.88 or (cible.lampe_on and d<8.): retraite=true
	else: face_t=maxf(0.,face_t-dt*2.)
	if retraite:
		fuir(c)
		cible=null
		face_t=0.
		return
	var isole:=true
	for j:Joueur in partie.joueurs.values():
		if j!=cible and j.vivant() and j.position.distance_squared_to(c)<121.: isole=false
	var vulnerable:=isole or cible.vie<53.
	if etat=="attaque":
		if not vulnerable or t<=0.:
			fuir(c)
			return
		vit=7.15
		aller(c,dt,5.3)
		if mord<=0. and position.distance_to(cible.position)<1.76 and partie.vue(position+Vector3.UP*.6,cible.position+Vector3.UP):
			mord=1.4
			partie.blesser_joueur(cible,13.)
			Sons.jouer("loup_grogne",position,1.,1.,40.)
			fuir(c)
			t=1.85
		return
	# Les quatre angles sont calculés dans le même repère. Chaque loup
	# garde son côté, seuls ceux qui ne sont pas regardés peuvent tester.
	# Celui qu'on tient en joue saute de côté et change de place. Celui qu'on ne regarde plus en profite.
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
	var rayon:=9.6+.75*sin(phase+besoins.heure_locale*.87) if etat=="encercle" else 4.65
	but=c+Vector3(sin(angle),0,cos(angle))*rayon
	vit=clampf(_distance(but)*.95,1.3,4.75) if _distance(but)>.82 else 0.
	if saute_t>0.: vit=6.6
	if vit>.0: aller(but,dt,3.54 if saute_t<=0. else 7.)
	else: tourner(c,dt,2.1)
	alerte_source=c
	if t<=0.:
		if etat=="encercle" and face<.62:
			etat="teste"
			t=2.65+.25*cos(phase)
		elif etat=="teste" and vulnerable and d<7.4 and face<.5:
			etat="attaque"
			t=2.06
		else:
			fuir(c)
			cible=null

func _en_joue() -> bool:
	for j:Joueur in partie.joueurs.values():
		if not j.vivant() or (j.armes.cour if j.local else j.arme_vue)=="lampe": continue
		var v_:=position+Vector3.UP*.6-j.tete.global_position
		var axe:=Vector3(-sin(j.rotation.y)*cos(j.pitch),sin(j.pitch),-cos(j.rotation.y)*cos(j.pitch))
		if v_.length()<24. and axe.dot(v_.normalized())>.992: return true
	return false

func tourner(c: Vector3, dt: float, k: float) -> void:
	var a:=atan2(c.x-position.x,c.z-position.z)
	var delta:=angle_difference(rotation.y,a)
	regard=move_toward(regard,clampf(delta,-.72,.72),dt*4.8)
	# Elle prend son virage, puis le rend : jamais de rotation à vitesse fixe.
	if dt>.05: rotation.y=rotate_toward(rotation.y,a,dt*k)
	else:
		volte=move_toward(volte,clampf(delta*6.,-k,k),dt*(16. if vit>3. else 9.))
		rotation.y+=clampf(volte*dt,-absf(delta)-.002,absf(delta)+.002)
		volte_n=2

func aller(c: Vector3, dt: float, k: float) -> void:
	var o:=global_position
	if prochain_cap<=0. or cache_cap==Vector3.ZERO:
		var vise:=c
		var delai:=.084 if vit>3. else .22
		if detour_t>0.:
			vise=navigation.viser(partie.monde,o,c,delai)
			detour_t-=delai
		var cap:=Vector3(vise.x-o.x,0,vise.z-o.z).normalized()
		cache_cap=partie.eviter(o,cap,2.35 if vit>3. else 1.65)
		prochain_cap=delai
		if cache_cap.dot(cap)<.4: detour_t=maxf(detour_t,3.)
	tourner(o+cache_cap,dt,k)
	# Pendant la volte, freiner et laisser l'encolure indiquer le prochain cap.
	vit*=lerpf(.13,1.,smoothstep(-.46,.92,global_basis.z.normalized().dot(cache_cap)))

func bouger(dt: float) -> void:
	if mort or repos: return
	volte_n-=1
	if volte_n<0: volte=move_toward(volte,.0,dt*12.)
	if vit<.1: regard=move_toward(regard,.0,dt*1.35)
	if couché>.04 and etat not in ["dort","blesse"]: vit*=1.-smoothstep(.0,.56,couché)
	if blessure>=0:
		# L'appui écourté limite la pointe et déséquilibre la foulée.
		vit*=.84 if espece=="cerf" else .72
	v=lerpf(v,vit,1.-exp(-dt*(13. if etat=="mulote" else 4.)))
	var o := global_position
	if v>.008:
		o = partie.pousser(o+global_basis.z.normalized()*v*dt,S.rayon,global_position)
	o.y = partie.monde.sol(o.x,o.z)+partie.monde.neige(o.x,o.z)*(.71 if espece in ["cerf","sanglier"] else .9)
	if vit>.53:
		stagnation+=dt
		if stagnation>.82:
			if o.distance_squared_to(mesure)<.22:
				detour_t=4.2
				navigation.attente=0.
				prochain_cap=0.
			mesure=o
			stagnation=0.
	else:
		stagnation=0.
		mesure=o
	# La cadence d'animation suit la distance réellement parcourue, même
	# lorsqu'un relief ou un tronc a raccourci le pas demandé.
	var distance:=Vector2(o.x-position.x,o.z-position.z).length()
	if dt>.001 and v>.05: v=minf(v,distance/dt+.035)
	global_position=o
	montrer(dt)
func longueur_cycle(vitesse:float) -> float:
	return posture.foulee.longueur(vitesse)

## Studio et banc mécanique. Le niveau du sol est donné par l'origine de la bête.
func poser_cycle(vitesse:float,portion:float) -> void:
	v=vitesse
	couché=0.
	mord=-1.
	etat="va" if vitesse>.001 else "broute"
	visible=true
	ap.pause()
	sk.reset_bone_poses()
	modele.position=Vector3.ZERO
	modele.rotation=Vector3.ZERO
	posture.active=true
	posture.vise=0.
	posture.foulee.plancher=global_position.y
	posture.foulee.fixer(vitesse,portion)

func montrer(dt: float) -> void:
	if mort: return
	couché=move_toward(couché,1. if etat in ["blesse","dort"] and v<.14 else 0.,dt*(.68 if vit<.1 else 2.45))
	var W:=partie.monde
	var o:=global_position
	var f:=Vector3(sin(rotation.y),0,cos(rotation.y))
	if visible and ap.active:
		if posture.active: posture.foulee.avancer(dt)
		var l: float=S.l*.5
		var avant:=o+f*l
		var arriere:=o-f*l
		var dy:=W.sol(avant.x,avant.z)-W.sol(arriere.x,arriere.z)+.75*(W.neige(avant.x,avant.z)-W.neige(arriere.x,arriere.z))
		var pe:=atan2(dy,l*2.)
		var u:=clampf((1.58-t)/.64,0.,1.) if etat=="mulote" else 0.
		var arc:=4.*u*(1.-u)
		var proche:bool=partie.moi!=null and o.distance_squared_to(partie.moi.global_position)<324.
		if proche: posture.terrain(dt)
		var lissage:=1.-exp(-dt*20.)
		modele.position.y=lerpf(modele.position.y,(posture.hauteur if proche else 0.)-couché*float({"cerf":.709,"loup":.37,"lievre":.083,"sanglier":.293,"renard":.236}[espece]),lissage)
		if etat=="mulote":
			var flex:=maxf(0.,1.-absf(t-1.72)*6.)+.78*maxf(0.,1.-absf(t-.83)*5.)
			modele.position.y=(posture.hauteur if proche else 0.)+.49*arc-.043*flex
		modele.rotation.x=lerpf(modele.rotation.x,(posture.assiette if proche else -pe*.89)-.47*sin(TAU*u),lissage)
		var acc:=clampf((v-ancien_v)/maxf(dt,.001),-14.,14.)
		ancien_v=v
		var veut:=Vector2(-acc*.010,-posture.foulee.virage*v*.022)
		elan_v+=((veut.clamp(Vector2(-.13,-.27),Vector2(.13,.27))-elan)*95.-elan_v*12.)*minf(dt,.034)
		elan+=elan_v*minf(dt,.034)
		modele.rotation.x+=elan.x*lissage*3.*.33
		modele.rotation.z=lerpf(modele.rotation.z,(posture.roulis if proche else 0.)+elan.y,lissage)
		buee-=dt
		if buee<0.:
			buee=randf_range(.7,1.1) if v>4. else randf_range(2.6,5.)
			if proche and espece!="lievre" and partie.lieux.dedans(partie.moi.global_position)=="": _souffler()
		corps.rotation.x=modele.rotation.x
		corps.position.y=modele.position.y
		if posture:
			var baisse: bool=etat in ["boit","dort","blesse","mange"] or (espece=="cerf" and etat=="broute" and t>1.) or etat=="piste" or (etat=="mulote" and (t>1.6 or t<.95))
			posture.vise=1. if baisse else 0.
		if mord>.6 and espece=="loup": jouer("attaque")
		elif etat=="fouille": jouer("fouille")
		elif etat=="mulote": jouer("alerte" if t>1.58 else "idle")
		elif v>S.marche*1.9: jouer("fuite",v/S.vf)
		elif v>.25: jouer("marche",v/S.vm)
		else: jouer("alerte" if etat=="guette" else "idle")
	if dernier_pas==Vector3.INF or o.distance_squared_to(dernier_pas)>9.:
		dernier_pas=o
		return
	var foulee: float = S.l*(.26 if v<3. else .47)
	# Chaque marque du lièvre contient les quatre pattes d'un seul bond.
	if espece=="lievre": foulee=clampf(v*.19,.34,1.31)
	if o.distance_squared_to(dernier_pas)<foulee*foulee or v<.2: return
	numero_pas+=1
	dernier_pas=o
	var pied: Vector3=o+f.cross(Vector3.UP)*(1. if numero_pas%2 else -1.)*float(S.rayon)*.39
	if espece=="lievre": pied=o
	partie.pistes.marquer(self,pied,rotation.y)
	if visible: partie.pas_bete(pied,rotation.y,.02+S.rayon*.07,.027+S.rayon*.093,v,espece if espece!="lievre" else "")

func _souffler() -> void:
	var i:int=posture.foulee.tete
	if i<0: return
	var o:=sk.global_transform*sk.get_bone_global_pose(i).origin
	var devant:=global_basis.z.normalized()
	Effets.nuage(partie,o+devant*(.10+S.l*.10),.10+.05*float(S.l),Color(.84,.89,.95,.05),devant*.5+Vector3.UP*.12,4)

func toucher(f: float, d: Vector3, ou: Vector3) -> void: # hôte
	if mort: return
	vie -= f
	if vie <= 0.: partie.diffuser_mort(self, d * minf(f, 60.) * .09, ou)
	else:
		var endroit:=modele.to_local(ou)
		var meilleur:=INF
		if endroit.y<float(S.h)*.92:
			for i in 4:
				var p:Vector3=posture.pattes[i][1]
				var q:Vector3=modele.to_local(sk.global_transform*sk.get_bone_global_pose(posture.pattes[i][4]).origin)
				var d2:=Geometry3D.get_closest_point_to_segment(endroit,p,q).distance_squared_to(endroit)
				if d2<meilleur:
					meilleur=d2
					blessure=i
		besoins.retenir(position)
		partie.pistes.indice("sang",position,rotation.y)
		signaler(global_position-d*4.,true)
		t=7.
## Mort. L'impulsion détermine le flanc et le pivotement sur la pente.
func tomber(im: Vector3, ou: Vector3) -> void:
	if mort: return
	mort = true
	if posture:
		for a in posture.pattes: a[3].visible=false
		if posture.decal: posture.decal.visible=false
	v = 0.
	etat = "mort"
	corps.collision_layer = 0
	ap.pause()
	chute = preload("res://scripts/chute_bete.gd").new()
	chute.commencer(self, im, ou)

func lieu() -> Vector3:
	return chute.lieu() if chute else global_position
