extends "controle.gd"
# Relire les vrais sommets des pieds en pose immobile sur le relief enneigé.
# L'animation est évaluée sur CPU, sans shader ni déformation de la neige.
func _tester() -> void:
	gr.seed=52801
	seed(52801)
	p=Partie.new()
	_sol_de_la_vallee()
	p.moi=Joueur.new()
	p.moi.partie=p
	root.add_child(p.moi)
	p.moi.set_physics_process(false)
	var sortie:=OS.get_cmdline_user_args()[0]
	csv=FileAccess.open(sortie+"/debout.csv",FileAccess.WRITE)
	csv.store_csv_line(["espece","n","x","z","pente_deg","cap_rad","appui1_m","appui2_m","appui3_m","appui4_m"])
	for espece in ESPECES:
		var b:=Bete.new(p,"cerf" if espece=="biche" else espece,Vector3.ZERO)
		b.biche=espece=="biche"
		root.add_child(b)
		var sommets:=_sommets(b)
		b.activite(4.,4.)
		b.posture.active=false
		b.etat="broute"
		b.t=6.
		b.jouer("idle")
		var points: Array[float]=[]
		for i in 32:
			var position:=_terrain([.0,.13,.32,.54][i%4],[.10,.28,.50,.78][i%4])
			var pente:=rad_to_deg(atan(p.monde.pente(position.x,position.z)))
			b.global_position=position
			b.rotation.y=gr.randf_range(-PI,PI)
			p.moi.position=position+Vector3.BACK*3.
			b.posture.premier=true
			b.sk.reset_bone_poses()
			b.bouger(.8)
			b.ap.seek(gr.randf_range(0.,b.ap.current_animation_length),true)
			b.posture._process_modification()
			var valeurs:=_contacts(b,sommets)
			csv.store_csv_line(PackedStringArray([espece,i,position.x,position.z,pente,b.rotation.y]+valeurs.slice(0,4)))
			for valeur in valeurs.slice(0,4): points.append(valeur)
		points.sort()
		print("DEBOUT ",espece," min=",snappedf(points[0]*100,.1)," cm max=",snappedf(points[-1]*100,.1)," cm >4cm=",points.filter(func(x):return absf(x)>.04).size()," / 128")
		for valeur in points:
			if not is_finite(valeur) or absf(valeur)>.04: erreurs+=1
		b.free()
	csv.close()
	print("BILAN 192 poses, 768 appuis, ",erreurs," hors tolérances.")
	p.moi.free()
	_liberer_banc()
	quit(1 if erreurs else 0)
