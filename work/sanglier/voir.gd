extends SceneTree
## Vérifie l'import du modèle, l'animation et le contact au sol du groin.
## En mode graphique, ajoute trois points de vue à deux mètres du centre.

func _initialize() -> void:
	lancer.call_deferred()

func lancer() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../work/sanglier/apercus"))
	var sanglier: Node3D = load("res://modeles/sanglier.glb").instantiate()
	root.add_child(sanglier)
	var mailles:Array=sanglier.find_children("*","MeshInstance3D",true,false)
	var soies:BaseMaterial3D=mailles[0].mesh.surface_get_material(0)
	if not soies.albedo_texture or not soies.albedo_texture.resource_path.ends_with("sanglier_SanglierSoies.jpg"):
		push_error("La texture importée ne correspond pas au nouveau modèle")
		quit(1)
		return
	print("Pelage ",soies.albedo_texture.resource_path)
	var squelette: Skeleton3D = sanglier.find_children("*", "Skeleton3D", true, false)[0]
	var lecteur: AnimationPlayer = sanglier.find_children("*", "AnimationPlayer", true, false)[0]
	var tete := squelette.find_bone("tete")
	var pied := squelette.find_bone("pied0")
	if tete<0 or pied<0:
		push_error("Squelette absent")
		quit(1)
		return
	var groin := squelette.get_bone_global_rest(tete).affine_inverse()*Vector3(0,.343,.865)
	lecteur.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	print("Os ",squelette.get_bone_count()," / clips ",lecteur.get_animation_list())
	for nom in ["idle","fouille","alerte","attaque","fuite","marche"]:
		if not lecteur.has_animation(nom):
			push_error("Clip absent "+nom)
			quit(1)
			return
		lecteur.play(nom)
		var ymin:=1.
		var ymax:=-1.
		var zmin:=1.
		var zmax:=-1.
		for i in 121:
			lecteur.seek(lecteur.current_animation_length*i/120.,true)
			var q:Vector3=squelette.get_bone_global_pose(tete)*groin
			var p:Vector3=squelette.get_bone_global_pose(pied).origin
			ymin=minf(ymin,q.y)
			ymax=maxf(ymax,q.y)
			zmin=minf(zmin,p.z)
			zmax=maxf(zmax,p.z)
		print("%s / %.3f s / hauteur groin %.3f..%.3f m / amplitude pied %.3f m" % [nom,lecteur.current_animation_length,ymin,ymax,zmax-zmin])
		if ymax-ymin<.012 or (nom=="fouille" and absf(ymin)>.025) or (nom in ["marche","fuite"] and zmax-zmin<.39):
			push_error("Amplitude inattendue "+nom)
			quit(1)
			return
	if DisplayServer.get_name()=="headless":
		quit()
		return
	root.size=Vector2i(1920,1080)
	var ciel=load("res://scripts/ciel.gd").new()
	ciel.heure=10.5
	ciel.vitesse=0.
	root.add_child(ciel)
	var surface:=MeshInstance3D.new()
	var sol:=PlaneMesh.new()
	sol.size=Vector2(250,250)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(.875,.905,.95)
	sol.material=mat
	surface.mesh=sol
	root.add_child(surface)
	for maillage in mailles:
		for k in maillage.mesh.get_surface_count():
			var b:BaseMaterial3D=maillage.mesh.surface_get_material(k)
			b.roughness=.9
			b.metallic=0.
			b.metallic_specular=.2
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.fov=33.
	cam.current=true
	var cible:=Vector3(0,.475,.09)
	for vue in [["profil",0.,"idle",0.],["trois-quarts",51.,"idle",1.3],["fouille",29.,"fouille",2.5]]:
		var a:=deg_to_rad(float(vue[1]))
		cam.look_at_from_position(cible+Vector3(cos(a),.128,sin(a)).normalized()*2.,cible)
		lecteur.play(vue[2])
		lecteur.seek(vue[3],true)
		for i in 12: await RenderingServer.frame_post_draw
		var fichier:=ProjectSettings.globalize_path("res://../work/sanglier/apercus/godot-"+vue[0]+".png")
		if root.get_texture().get_image().save_png(fichier)!=OK:
			quit(1)
			return
		print("Vue ",vue[0]," distance ",cam.position.distance_to(cible))
	quit()
