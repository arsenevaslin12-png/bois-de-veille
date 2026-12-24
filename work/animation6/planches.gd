extends "../chutes/controle.gd"
## Vues des vrais os, à phase et échelle constantes. Un cycle distinct par allure.
const PETITS := {"chouette":[.32,.91,3.7],"corneille":[.35,1.06,4.6],"mesange":[.074,.24,10.4],"pic":[.073,.40,6.9],"rapace":[.36,1.24,3.1],"ecureuil":[.12,.42,5.1],"souris":[.05,.17,6.2]}
const MESURES := {
	"cerf":[2.62,1.17,1.46],"biche":[1.99,.86,.75],"loup":[1.34,.545,.59],
	"renard":[1.01,.412,.544],"sanglier":[1.27,.50,.77],"lievre":[.74,.315,.469]}
var scene:=Node3D.new()
var camera:=Camera3D.new()
var chemin: String
var sol:=MeshInstance3D.new()
var forme
var axe:=0.

func _lumiere(cap: Vector3, couleur: Color, force: float, ombre: bool) -> void:
	var l:=DirectionalLight3D.new()
	scene.add_child(l)
	l.look_at_from_position(cap,Vector3.ZERO)
	l.light_color=couleur
	l.light_energy=force
	l.shadow_enabled=ombre
	l.directional_shadow_max_distance=13.
	l.shadow_blur=1.7

func _decor() -> void:
	root.add_child(scene)
	scene.add_child(camera)
	camera.current=true
	camera.near=.006
	camera.far=45.
	var w:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("aeb9c4")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=.79
	env.ambient_light_color=Color("d4e4ff")
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_exposure=1.25
	env.ssao_enabled=true
	env.ssao_radius=.38
	env.ssao_intensity=2.3
	w.environment=env
	scene.add_child(w)
	root.scaling_3d_scale=1.
	root.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
	root.msaa_3d=Viewport.MSAA_4X
	_lumiere(Vector3(4.,4.,5.),Color("ffe5cd"),2.13,true)
	_lumiere(Vector3(-2.,2.,-3.),Color("cbe4ff"),2.46,false)
	var plan:=PlaneMesh.new()
	plan.size=Vector2(45.,45.)
	sol.mesh=plan
	var gris:=StandardMaterial3D.new()
	gris.albedo_color=Color("99a6ae")
	gris.roughness=1.
	sol.material_override=gris
	scene.add_child(sol)

func _cadrer(cible: Vector3, hauteur: float, face: bool, sens:=1.) -> void:
	var distance:=hauteur*2.88
	var rayon:=Vector3(0.,.032,1.*sens) if face else Vector3(1.,.026,0.)
	camera.look_at_from_position(cible+distance*rayon,cible)
	camera.fov=rad_to_deg(2.*atan(hauteur*.5/distance))
	camera.reset_physics_interpolation()

func _photo(nom: String, premiere: bool) -> void:
	if premiere:
		for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var fichier:=chemin+"/"+nom+".jpg"
	if root.get_texture().get_image().save_jpg(fichier,.958)!=OK: erreurs+=1
	await process_frame

func _quadrupede(nom: String) -> void:
	var b:=Bete.new(p,"cerf" if nom=="biche" else nom,Vector3.ZERO)
	b.biche=nom=="biche"
	scene.add_child(b)
	b.rotation=Vector3.ZERO
	b.position=Vector3.ZERO
	b.phase=.2
	var m: Array=MESURES[nom]
	sol.show()
	for k in 3:
		var lib: String=["pas","trot","galop"][k]
		var v: float=[b.S.marche,b.S.fuite*.49,b.S.fuite][k]
		var hauteur: float=m[0]*(1. if k==0 else 1.073 if k==1 else 1.17)
		_cadrer(Vector3(0.,m[1]+(hauteur-m[0])*.39,.0),hauteur,false)
		for i in 24:
			p.t_jeu=i/24.*b.longueur_cycle(v)/v
			b.poser_cycle(v,i/24.)
			b.posture.active=false
			b.posture._process_modification()
			await _photo("%s-%s-%02d"%[nom,lib,i],i==0)
		print("CYCLE ",nom," ",lib," ",v," m/s")
	b.poser_cycle(b.S.marche,.13)
	b.posture.active=false
	b.posture._process_modification()
	var os:=b.sk.find_bone("head" if nom in ["cerf","biche","loup"] else "tete")
	var centre:=b.sk.global_transform*b.sk.get_bone_global_pose(os).origin
	print("FACE ",nom," ",centre)
	if nom in ["cerf","biche"]: centre.y-=.056 if nom=="cerf" else .238
	if nom=="lievre": centre.y+=.109
	if nom=="sanglier": centre.y-=.115
	_cadrer(centre,m[2],true)
	await _photo(nom+"-face",true)
	b.free()

func _petit(nom:String) -> void:
	var sujet:Dictionary=forme.creer(nom,scene)
	var n:Node3D=sujet.noeud
	n.show()
	var d:Array=PETITS[nom]
	var vole:=nom not in ["ecureuil","souris"]
	sol.visible=not vole
	var haut:float=d[0]
	var amp:float=d[1]
	var h:=amp*.97 if vole else amp*.81
	if nom=="ecureuil": h=.434
	_cadrer(Vector3(0.,haut*(.97 if nom=="ecureuil" else .57),.085 if nom=="ecureuil" else 0.),h,false)
	for i in 24:
		forme.studio(sujet,i*(5. if nom=="pic" else 1.)/(24.*float(d[2])),true)
		await _photo("%s-%s-%02d"%[nom,"vol" if vole else "pas",i],i==0)
	forme.studio(sujet,.035,false)
	var tete: Vector3=sujet.points.tete
	if nom in ["ecureuil","souris"]: tete.y+=haut*.15
	if nom=="pic":
		forme.regard(sujet,1.75,-.42,0.)
		tete.y+=.009
	if nom in ["ecureuil","souris"]:
		tete.z-=haut*.33
		tete.y+=haut*.015
	_cadrer(tete,haut*(1.25 if nom in ["pic","souris","ecureuil"] else 1.16 if nom=="mesange" else .93),true,-1.)
	await _photo(nom+"-face",true)
	print("CYCLE ",nom)
	n.free()

func _humain() -> void:
	var h:=Humain.new(Color(.86,.23,.09))
	scene.add_child(h)
	var manche:=Node3D.new()
	h.add_child(manche)
	manche.position=Vector3(-.2,1.31,.397)
	manche.rotation.x=1.27
	var outil:=Outils.modele("wooden_axe_03")
	h.add_child(outil)
	h.ph=0.
	h.t=.2
	sol.show()
	for n in ["froid","assis","neige","hache","fouille","feu","peche"]:
		for i in 68:
			h.epaisseur=.3 if n=="neige" else 0.
			h.poser(1. if n=="neige" else 0.,1./60.,"froid" if n=="froid" else "")
			h.exterieur.asseoir(h,1./60.,n=="assis",Vector3.ZERO)
			h.exterieur.occuper(h,1./60.,maxi(0,["","hache","fouille","feu","peche"].find(n)),manche,outil)
			h.ecrire()
		for j in 2:
			_cadrer(Vector3(0.,.86,.13),2.08,j==0)
			await _photo("humain-%s-%d"%[n,j],true)
	h.free()

func _tester() -> void:
	seed(162)
	p=Partie.new()
	_sol_de_la_vallee()
	forme=p.petite_faune._formes
	_decor()
	var args:=OS.get_cmdline_user_args()
	chemin=args[0]
	for nom in args.slice(1):
		if nom=="humain": await _humain()
		elif nom in MESURES: await _quadrupede(nom)
		elif nom in PETITS: await _petit(nom)
		else: erreurs+=1
	print("PLANCHES FIN ",erreurs)
	_liberer_banc()
	quit(erreurs)

