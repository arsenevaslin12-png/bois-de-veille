extends SceneTree
# Atelier de contrôle dans le moteur livré. Aucune dépendance au terrain.
var cadre: Node3D
var cam: Camera3D
var soleil: DirectionalLight3D
var torche: OmniLight3D
var env: Environment
var modele: Node3D

func _initialize() -> void:
	call_deferred("_comparer")

func _comparer() -> void:
	cadre = Node3D.new()
	root.add_child(cadre)
	var scene:=WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(.23,.29,.34)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.78,.89,1.)
	env.ambient_light_energy = .84
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	scene.environment = env
	cadre.add_child(scene)
	soleil=DirectionalLight3D.new()
	soleil.light_color = Color(1.,.92,.8)
	soleil.light_energy = 1.53
	soleil.shadow_enabled = true
	cadre.add_child(soleil)
	soleil.rotation_degrees=Vector3(-37.,33.,-7.)
	torche = OmniLight3D.new()
	torche.light_color=Color(1.,.54,.236)
	torche.position=Vector3(-.72,1.43,1.28)
	torche.omni_range=3.12
	torche.light_energy=2.2
	torche.shadow_enabled=true
	cadre.add_child(torche)
	cam=Camera3D.new()
	cam.fov=38.
	cadre.add_child(cam)
	cam.current=true
	var activites := "--travaux" in OS.get_cmdline_user_args()
	var serie := "taches" if activites else "habit"
	for i in 6:
		modele=preload("res://scripts/secte_porteur.gd").new()
		cadre.add_child(modele)
		modele.preparer(i)
		var actions := ["bois","cuisine","repare","prie","dort","bois"] if activites else ["alerte","portage","marque","cherche","ordonne","aide"]
		modele.geste(actions[i],i==3,i==1)
		for t in 17:
			modele.marcher(0.,.04,null,4.,1.,.0,false)
		print("HABIT ",i," ",modele.humain.os_monde("head")," ",modele.humain.os_monde("hand_r"))
		for j in 3:
			var nuit:=j==1
			soleil.visible=not nuit
			torche.visible=nuit
			env.ambient_light_energy=.12 if nuit else .79
			env.background_color=Color(.02,.04,.067) if nuit else Color(.23,.29,.34)
			var pos: Vector3 = modele.humain.os_monde("head")+Vector3(0,.026,0)
			cam.global_position=pos+([Vector3(.28,.067,.913),Vector3(-.55,.084,.815),Vector3(.81,-.403,3.54)][j] as Vector3)
			cam.look_at(pos if j!=2 else Vector3(0,.965,0))
			for k in 5: await process_frame
			await RenderingServer.frame_post_draw
			var img:=root.get_texture().get_image()
			img.save_jpg(ProjectSettings.globalize_path("res://../work/tests/%s_%d_%d.jpg"%[serie,i,j]),.965)
		modele.queue_free()
		await process_frame
	quit()
