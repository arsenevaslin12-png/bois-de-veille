extends RefCounted
## Mesures sans compression en 1600 × 900. Seconde passe 1080p réservée aux prises.
const PLANS := [
	["meules", Vector3(-2.51,1.56,-1.19),Vector3(-.69,1.08,-5.45),10.2,"La table du refuge"],
	["meules",Vector3(1.81,1.55,-1.02),Vector3(3.12,1.19,-3.62),11.5,"La cuisine"],
	["meules",Vector3(1.81,1.48,-4.87),Vector3(3.35,.93,-6.76),15.8,"Le dortoir"],
	["tour",Vector3(-1.24,1.56,1.93),Vector3(.34,1.11,-2.16),9.38,"Le quart du matin"],
	["tour",Vector3(1.38,1.48,-1.46),Vector3(-.69,.99,1.4),20.55,"Fin de quart"],
	["poste",Vector3(1.17,1.57,1.06),Vector3(-1.84,1.08,-1.47),15.19,"Les dossiers"],
	["poste",Vector3(.289,1.55,.59),Vector3(2.57,1.03,-1.87),18.6,"Le groupe"],
	["station",Vector3(1.53,1.57,2.52),Vector3(-2.87,1.14,.17),16.7,"Le comptoir"],
	["chapelle",Vector3(-.36,1.56,3.54),Vector3(.02,1.37,-2.41),17.02,"La chapelle"],
	["galerie",Vector3(.08,1.51,3.03),Vector3(-.24,.99,-3.41),14.18,"La galerie"],
	["cabane",Vector3(.48,1.54,1.63),Vector3(-.49,1.03,-.96),10.62,"Chez le chasseur"],
	["station",Vector3(-.95,1.21,9.33),Vector3(-3.,.78,7.19),12.8,"Les pompes"],
	["col",Vector3(.61,1.58,-.34),Vector3(-.49,1.11,-3.85),11.3,"Le col"],
	["scierie",Vector3(-.14,1.52,-.65),Vector3(.28,1.047,-3.15),13.,"La scierie"],
	["abandon",Vector3(.54,1.49,-.46),Vector3(-.46,1.01,-3.26),15.,"La maison haute"]]

func _inventaire(g: Node3D, nom: String) -> void:
	# Une instance de modèle vaut un objet. Ne pas compter les sous-maillages,
	# cadres de fenêtres, poutres, clous, lettres du calendrier ni effets de lumière.
	var compte: Dictionary={}
	for n in g.find_children("*","Node3D",true,false):
		var fichier:String=n.scene_file_path.get_file()
		if not fichier.ends_with(".glb") or fichier=="chalet.glb" or fichier.begins_with("lieu"): continue
		var piece:=nom
		if nom=="meules":
			var o:=g.to_local(n.global_position)
			piece="séjour" if o.x<=1.4 else ("dortoir" if o.z< -4. else "cuisine")
		elif nom=="station":
			var o:=g.to_local(n.global_position)
			if o.z>3.6: continue
			piece="réserve" if o.z< -1.1 else "comptoir"
		compte[piece]=compte.get(piece,0)+1
	print("MOBILIER ",nom," ",compte)

func tester(e: Node) -> void:
	var p: Partie=e.P
	var quotidien=p.quotidien
	var usages:={}
	for id in quotidien.points:
		var q: Dictionary=quotidien.points[id]
		usages[q.usage]=usages.get(q.usage,0)+1
		if q.lieu=="": print("Point hors pièce ",id)
	print("OBJETS ajoutés par lieu, hors mobilier initial et structures ",p.interieur.nombre)
	print("USAGES ",usages," • ",quotidien.points.size()," ancrages")
	for k in ["lit","lampe","siege","linge","table","etabli","coffre","sechoir","pile","ration","corde","bois"]:
		e.verification(usages.get(k,0)>0,"Usage présent "+k)
	for lieu in ["meules","tour","poste","station","cabane"]:
		_inventaire(p.lieux.L[lieu].noeud,lieu)
		var acces:int=quotidien.salles.get(lieu,[]).size()
		e.verification(acces>=4,"%s, %d points utilisables"%[lieu,acces])
		var lod:=true
		for d in p.interieur.decors[lieu]:
			for m in Outils.mailles(d):
				if m.visibility_range_end<=0.: lod=false
		e.verification(lod,"Limite de visibilité des accessoires "+lieu)
	var rendu:=DisplayServer.get_name()!="headless"
	var photos:=p.arg.has("photos")
	if photos and rendu:
		# La barre de titre de Windows peut rogner la taille utile de la fenêtre.
		# Fixer le tampon avant la prise, indépendamment de la fenêtre de contrôle.
		p.get_window().content_scale_size=Vector2i(1920,1080)
		p.get_viewport().scaling_3d_scale=1.
		p.get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
		p.get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	var j:=p.moi
	j.invul=1e7
	j.set_physics_process(false)
	j.visible=false
	p.interface.visible=false
	p.veille.fait.generateur=true
	p.veille._energie()
	var cam:=p.cam
	cam.current=true
	cam.fov=75.
	cam.near=.04
	var plus_bas:=INF
	for i in PLANS.size():
		var q:Array=PLANS[i]
		var salle:Node3D=p.lieux.L[q[0]].noeud
		var haut:=Vector3.UP*(12.8 if q[0]=="tour" else 0.)
		e.heure(q[3])
		var ici:Vector3=salle.to_global(q[1]+haut)
		var but:Vector3=salle.to_global(q[2]+haut)
		j.global_position=ici-Vector3.UP*(q[1].y-.055)
		cam.global_position=ici
		cam.look_at(but,Vector3.UP)
		p.monde.suivre(ici)
		if i!=11: e.verification(p.lieux.dedans(j.position)==q[0],"Seuil · "+q[4])
		if not rendu: continue
		await e.img(48 if photos else 64)
		if photos:
			var image:=cam.get_viewport().get_texture().get_image()
			e.verification(image.get_size()==Vector2i(1920,1080),"Taille native "+str(image.get_size()))
			var base:String=p.arg.sortie+"/salle-%02d"%(i+1)
			e.verification(image.save_png(base+".png")==OK,"Enregistrer "+q[4])
			image.resize(768,432,Image.INTERPOLATE_LANCZOS)
			image.save_jpg(base+".jpg",.93)
		else:
			var depart:=Time.get_ticks_usec()
			await e.img(120)
			var cadence:=120e6/(Time.get_ticks_usec()-depart)
			plus_bas=minf(plus_bas,cadence)
			print("MESURE %02d %s · %.1f images/s · %d appels · %d ktri"%[i+1,q[4],cadence,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)/1000])
	if rendu and not photos: print("MINIMUM des moyennes %.1f images/s"%plus_bas)
	print("INTERIEURS OK")
