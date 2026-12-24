extends SceneTree
# Boucle sans vidéo. Les six squelettes changent de niveaux de détail, de
# tâche et de régime de marche. Les mains doivent rester liées à l’avant-bras.
var erreurs := 0
var essais := 0

func verifier(ok: bool, texte: String) -> void:
	essais += 1
	if not ok:
		erreurs += 1
		push_error(texte)

func _initialize() -> void:
	call_deferred("_essayer")

func _essayer() -> void:
	for i in 6:
		var habit:=preload("res://scripts/secte_porteur.gd").new()
		root.add_child(habit)
		habit.preparer(i)
		var niveaux: Array[int] = []
		for n in 3:
			var detail:=0
			for forme: ArrayMesh in [habit.tissus[n][0],habit.tissus[n][1],habit.formes[n]]:
				for k in forme.get_surface_count():
					detail += int(forme.surface_get_array_index_len(k)/3.)
			niveaux.append(detail)
			for action in ["bois","cuisine","repare","prie","ordonne","dort","fuit","recule","alerte","aide","marque","cherche","guette","piste","retour"]:
				var vitesse:=0.
				if action in ["fuit","recule","piste","retour"]: vitesse = 3.76 if action=="fuit" else 1.14
				habit.geste(action,true,true)
				for k in 6:
					habit.marcher(vitesse,.12,null,[4.,425.,3600.][n],1. if vitesse==0 else .0,.06,action in ["alerte","ordonne","guette"])
					verifier(habit.niveau==n and habit.masque.mesh==habit.tissus[n][0],"LOD %d / %d"%[i,n])
					for os in ["hand_l","hand_r","head","foot_l","foot_r"]:
						verifier(habit.humain.os_monde(os).is_finite(),"Pose invalide %d / %s / %s"%[i,action,os])
				verifier(habit.hache.visible==(action=="bois"),"Hache %d / %s"%[i,action])
				verifier(habit.bol.visible==(action=="cuisine"),"Bol %d / %s"%[i,action])
		verifier(niveaux[0]>niveaux[1] and niveaux[1]>niveaux[2],"Réduction du nombre de triangles")
		print("HABIT ",i," triangles corps, cagoule et cape ",niveaux)
		habit.free()
	print("HABITS ",essais," contrôles ; erreurs=",erreurs)
	quit(1 if erreurs else 0)
