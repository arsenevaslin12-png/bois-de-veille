extends SceneTree
# Entrées uniquement dans la file d’événements de cette instance Godot hors écran.
var p:Partie
var erreurs:=0
func _initialize()->void:
	examiner.call_deferred()
func verifier(condition:bool,action:String)->void:
	print(("OK " if condition else "ECHEC ")+action)
	if not condition: erreurs+=1
func touche(code:Key,enfonce:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=enfonce
	Input.parse_input_event(e)
	for i in 45: await process_frame
func examiner()->void:
	p=load("res://principal.tscn").instantiate()
	root.add_child(p)
	while not (p.interface and p.interface.prete): await process_frame
	p.arg["essai"]="commande_garde"
	p.seul()
	for i in 36: await process_frame
	var v:=p.veille
	verifier(not v.carte and not v.jumelles,"départ sans carte ni zoom")
	await touche(KEY_J,true)
	verifier(not v.jumelles and p.moi.cam.fov>65.,"zoom indisponible avant la prise")
	await touche(KEY_J,false)
	v._diffuser("tour","carte",p.moi.id)
	v._diffuser("tour","jumelles",p.moi.id)
	await touche(KEY_M,true)
	verifier(v.carte and Input.is_key_pressed(KEY_M),"carte disponible, maintien de M")
	await touche(KEY_M,false)
	verifier(not Input.is_key_pressed(KEY_M),"carte rangée")
	await touche(KEY_J,true)
	verifier(v.jumelles and p.moi.cam.fov<21. and not p.moi.armes.visible,"jumelles en main, angle %.2f°"%p.moi.cam.fov)
	await touche(KEY_J,false)
	verifier(not v.jumelles and p.moi.cam.fov>70. and p.moi.armes.visible,"retour à la vue normale, angle %.2f°"%p.moi.cam.fov)
	p.interface.grain=0.
	p.interface.teinte=0.
	v._film()
	verifier(not v.filtre.visible,"filtre absent à zéro")
	p.interface.teinte=.53
	v._film()
	verifier(v.filtre.visible and is_equal_approx(v.bande.get_shader_parameter("teinte"),.53) and is_zero_approx(v.bande.get_shader_parameter("grain")),"teinte indépendante")
	p.interface.teinte=0.
	p.interface.grain=.71
	v._film()
	verifier(v.filtre.visible and is_equal_approx(v.bande.get_shader_parameter("grain"),.71) and is_zero_approx(v.bande.get_shader_parameter("teinte")),"grain indépendant")
	print("GARDE erreurs=",erreurs)
	await Sons.terminer_essai()
	quit(erreurs)
