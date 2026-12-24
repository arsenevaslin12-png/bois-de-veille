extends Node
## Douze plans de cinq secondes, références dans les repères des bâtiments.
## Les vues de contrôle reprennent ces repères avec cadrages et heures aléatoires.
var P:Partie
var plan:=0
var frame:=0
var total:=0
var actif:=false
var album:=false
var tirage:=false
var points: Array=[]
var rng:=RandomNumberGenerator.new()
var index:=0
var precedent:Dictionary={}
var film:=[
	["tour",9.15,Vector3(3.21,1.66,16.3),Vector3(2.34,1.65,12.85),Vector3(-.2,8.48,1.42),70.],
	["tour",10.3,Vector3(1.34,14.46,2.1),Vector3(.58,14.43,1.14),Vector3(-.26,13.94,-2.09),67.],
	["tour",10.9,Vector3(-.78,14.38,-.88),Vector3(.26,14.31,-.93),Vector3(-.04,13.63,-1.98),48.],
	["tour",13.2,Vector3(3.43,14.47,-1.77),Vector3(3.45,14.48,.93),Vector3(62.,3.,1.),54.],
	["poste",14.75,Vector3(5.52,1.37,11.47),Vector3(3.86,1.19,9.21),Vector3(.24,1.36,.1),57.],
	["poste",15.6,Vector3(-2.66,1.59,1.78),Vector3(-.54,1.52,1.36),Vector3(.14,1.08,-1.98),64.],
	["station",16.88,Vector3(-7.3,1.36,13.64),Vector3(-4.2,1.31,12.67),Vector3(0,1.26,4.7),54.],
	["chapelle",17.45,Vector3(-.16,1.56,3.98),Vector3(.15,1.59,1.84),Vector3(.11,1.75,-3.15),64.],
	["galerie",18.46,Vector3(.13,1.41,6.94),Vector3(-.15,1.48,4.07),Vector3(.06,1.06,-3.18),65.],
	["tour",20.75,Vector3(-1.43,14.38,-1.21),Vector3(-.58,14.42,-.75),Vector3(1.57,13.94,1.9),66.],
	["repaire",21.3,Vector3(-1.61,1.44,8.48),Vector3(-.36,1.58,6.33),Vector3(.16,1.14,-.27),45.],
	["repaire",22.13,Vector3(4.42,1.54,4.25),Vector3(3.78,1.53,4.91),Vector3(.6,1.14,1.56),43.],
]
var autres:=[
	["chapelle",16.85,Vector3(-3.1,1.24,11.25),Vector3(-3.1,1.24,11.25),Vector3(0,3.65,2.38),69.],
	["cabane",18.12,Vector3(-3.41,1.28,7.36),Vector3(-3.41,1.28,7.36),Vector3(0,1.27,1.28),63.],
	["relais",17.93,Vector3(-2.5,1.42,6.75),Vector3(-2.5,1.42,6.75),Vector3(0,5.63,0),87.],
	["hangar",10.1,Vector3(.87,1.42,6.66),Vector3(.87,1.42,6.66),Vector3(-.12,1.19,.25),64.],
	["station",20.67,Vector3(1.38,1.62,2.99),Vector3(1.38,1.62,2.99),Vector3(-1.12,1.,.04),75.],
	["latrines",15.84,Vector3(1.86,1.31,4.55),Vector3(1.86,1.31,4.55),Vector3(.05,1.13,.97),66.],
	["tour",19.,Vector3(3.55,14.4,-2.58),Vector3(3.55,14.4,-2.58),Vector3(30,11.95,-17),62.],
	["tour",18.1,Vector3(-2.11,14.46,2.33),Vector3(-2.1,14.46,2.32),Vector3(1.8,13.94,-2.1),61.],
	["poste",21.52,Vector3(2.15,1.49,2.55),Vector3(2.15,1.49,2.55),Vector3(-1.35,1.11,-2.1),66.],
	["repaire",21.2,Vector3(-3.13,1.51,7.14),Vector3(-3.13,1.51,7.14),Vector3(.19,1.23,.03),53.],
]
func _ready()->void:
	process_priority=80
	P.interface.fige=true
	await get_tree().process_frame
	P.seul()
	P.set_process(false)
	P.interface.qualite=2
	P.interface.regler()
	P.interface.visible=false
	P.moi.set_physics_process(false)
	P.moi.hide()
	P.moi.armes.hide()
	P.cam.make_current()
	P.cam.near=.04
	P.ciel.vitesse=0.
	P.veille._film()
	P.wendigo.etat="film"
	P.wendigo.hide()
	for b in P.betes:
		b.hide()
		b.ap.active=false
	album=P.arg.has("album")
	tirage=P.arg.has("hasard")
	if album:
		get_window().content_scale_size=Vector2i(1920,1080)
		get_viewport().scaling_3d_scale=1.
		get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
		get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
		points=film+autres
		if tirage:
			rng.randomize()
			print("GRAINE ",rng.seed)
			var lieux_disponibles:={}
			for idx in points.size():
				var nom:String=points[idx][0]
				if not lieux_disponibles.has(nom): lieux_disponibles[nom]=[]
				lieux_disponibles[nom].append(idx)
			var lieux:Array=lieux_disponibles.keys()
			var choix: Array=[]
			for i in 10:
				var nom:String=lieux.pop_at(rng.randi_range(0,lieux.size()-1))
				var cadrages:Array=lieux_disponibles[nom]
				var idx:int=cadrages[rng.randi_range(0,cadrages.size()-1)]
				var q:Array=points[idx].duplicate()
				q[1]=rng.randf_range(8.3,16.9) if i%2==0 else rng.randf_range(19.2,23.7)
				if q[0]=="repaire": q[1]=21.3
				q[2]+=Vector3(rng.randf_range(-.26,.26),rng.randf_range(-.09,.09),.13)
				q[3]=q[2]
				q[4]+=Vector3(rng.randf_range(-.46,.46),rng.randf_range(-.19,.23),.0)
				choix.append(q)
			points=choix
	else: points=film
	for nom in ["station","chapelle","poste"]:
		P.veille.sites[nom].porte.rotation.y=1.575
	P.veille.fait.generateur=true
	P.veille._energie()
	P.veille.foyer.feu=420.
	P.veille.sites.tour.braises.show()
	ouvrir()
	await get_tree().create_timer(.82).timeout
	actif=true

func ouvrir()->void:
	var q:Array=points[plan]
	P.ciel.heure=q[1]
	P.ciel.maj()
	P.lieux.maj(P.ciel.nuit(),0.)
	P.neige.clear()
	P.secte.vider()
	placer(.0)
	if P.ciel.nuit()>.65:
		P.secte.actualiser(.1)
		if plan==11 and not tirage:
			P.secte._changer(P.secte.ALLER)
			P.secte.parcours=P.secte.DEPART+.15
	print("VUE ",plan+1," ",q[0]," ",q[1]," origine ",P.cam.position)
func placer(u:float)->void:
	var q:Array=points[plan]
	var site:Dictionary=P.lieux.L[q[0]]
	var base:=Transform3D(Basis(),site.p) if q[0]=="repaire" else (site.noeud as Node3D).global_transform
	var s:=smoothstep(0.,1.,u)
	var local:Vector3=q[2].lerp(q[3],s)
	var o:=base*local
	if local.z>5. and local.y<3.: o.y=maxf(o.y,P.monde.sol(o.x,o.z)+1.58)
	var cible:Vector3=base*q[4]
	if not tirage and plan==3: cible+=Vector3(0.,0.,lerpf(-12.,15.,s))
	if not tirage and plan==5: cible+=Vector3(lerpf(-1.12,1.23,s),0.,0.)
	var oscillation:=Vector3(.009*sin(u*8.),.014*sin(u*12.),0)
	P.cam.look_at_from_position(o+oscillation,cible+oscillation*.45)
	P.cam.fov=q[5]
	P.moi.position=o-Vector3.UP*1.63
	P.monde.suivre(o)
func _process(_dt:float)->void:
	if not actif: return
	if plan>=points.size():
		actif=false
		print("FILM FIN images utiles = ",total)
		if album and not tirage: await animaux()
		await Sons.terminer_essai()
		get_tree().quit()
		return
	if frame==0: print("FILM PLAN ",plan+1," / rendu avant plan = ",Engine.get_frames_drawn()," / utile = ",total)
	var duree:=22 if album else 150
	var dt:=1./30.
	P.t_jeu+=dt
	placer(.46 if album else frame/float(duree-1))
	P.lieux.maj(P.ciel.nuit(),dt)
	P.hiver.actualiser(dt)
	P.secte.actualiser(dt)
	if not album:
		if plan==5 and frame>=53 and frame<=76: P.veille.sites.poste.tiroir.position.z=P.veille.depart_tiroir.z+.32*smoothstep(53.,76.,frame)
		if plan==11 and frame==86: P.secte.attente=3.
	frame+=1
	total+=1
	if frame==duree:
		await RenderingServer.frame_post_draw
		if album:
			var fichier:String=P.arg.sortie+"/%02d.png"%(plan+1)
			if get_viewport().get_texture().get_image().save_png(fichier)!=OK: push_error(fichier)
		frame=0
		plan+=1
		if plan<points.size(): ouvrir()

func detail(n:String)->void:
	for i in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var fichier:String=P.arg.sortie+"/"+n+".png"
	if get_viewport().get_texture().get_image().save_png(fichier)!=OK: push_error(fichier)

func animaux()->void:
	P.secte.vider()
	P.ciel.heure=10.4
	P.ciel.maj()
	P.lieux.maj(0.,0.)
	var f=P.petite_faune
	var b:Dictionary=f.animaux.filter(func(x):return x.espece=="ecureuil")[0]
	b.arbre=3212
	b.angle=.31
	b.hauteur=1.48
	b.sens=1.
	b.etat="pause"
	b.attente=8.
	b.noeud.show()
	f._oreille=Vector3.ZERO
	f._ecureuil(b,0.)
	var o:Vector3=b.noeud.global_position
	P.monde.suivre(o)
	P.moi.position=o
	P.cam.fov=27.
	for i in 2:
		var a:=.82+i*.76
		P.cam.look_at_from_position(o+Vector3(cos(a),.04,sin(a))*1.19,o)
		await detail("ecureuil%d"%i)
	b.noeud.hide()
	var lievre:Bete=P.betes.filter(func(x):return x.espece=="lievre")[0]
	lievre.activite(3.,3.)
	lievre.position=Vector3(.0,P.monde.sol(0.,149.),149.)
	lievre.rotation.y=1.55
	lievre.etat="va"
	lievre.v=.8
	lievre.vit=.8
	P.moi.position=lievre.position
	P.monde.suivre(lievre.position)
	for i in 62:
		lievre.bouger(1./30.)
		o=lievre.position+Vector3.UP*.135
		P.cam.look_at_from_position(o+Vector3(.27,.18,1.24),o)
		await get_tree().process_frame
		if i in [20,30,40,50]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(P.arg.sortie+"/lievre%d.png"%i)
