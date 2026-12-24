extends SceneTree
# Cette scène est lancée dans un dossier de données jetable par matins.sh.
# Le jeu est démarré par son menu, sans option --essai qui neutraliserait l'autosauvegarde.
var p: Partie
var erreurs:=0

func _initialize() -> void:
	examiner.call_deferred()

func verifier(condition: bool, texte: String) -> void:
	print("OK  " if condition else "ECHEC  ",texte)
	if not condition: erreurs+=1

func bouton(titre: String) -> bool:
	for n in p.interface.menu.get_children():
		if n is Button and n.text==titre:
			n.pressed.emit()
			return true
	return false

func examiner() -> void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/work/tests/m5/matin-"):
		quit(2)
		return
	p=(load("res://principal.tscn") as PackedScene).instantiate()
	root.add_child(p)
	while not p.interface or not p.interface.prete: await process_frame
	var ui:=p.interface
	var s=p.sauvegarde
	verifier(not s.disponible(false) and not s.disponible(true),"Départ avec deux emplacements vides")
	verifier(bouton("Commandes"),"Les commandes sont accessibles au titre")
	for i in 4: await process_frame
	var bas:=ui.menu.position.y+ui.menu.size.y
	verifier(bas<=900.,"Menu des commandes à 900 px, bas à %.1f px"%bas)
	verifier(bouton("Retour") and bouton("Jouer seul"),"Départ en solo depuis les boutons")
	if not p.en_jeu: quit(1); return
	for i in 4: await process_frame
	var premier:int=p.recit.d.verite
	var tache:String=p.recit.d.garde
	var guide:Array=ui.hud.objectif()
	verifier(not guide.is_empty() and not guide[0].is_empty() and guide[1] is Vector3,"Une consigne et une cible dès le premier quart")
	verifier(not p.recit._memoire().is_empty(),"Mémoire de la première garde inscrite sur ce profil")
	p.ciel.heure=22.
	p.moi.position=p.lieux.vers("meules",Vector3(3.13,.09,-6.61))
	p.demander("dormir",[])
	for i in 15: await process_frame
	verifier(p.jour==1 and p.recit.d.garde!=tache,"Dormir au refuge change de jour et de tâche")
	verifier(s.disponible(false) and not s.disponible(true),"Sauvegarde automatique du matin, emplacement réseau intact")
	if not s.disponible(false): quit(1); return
	var jour2:String=p.recit.d.garde
	var d:Dictionary=s._lire(s.chemin(false))
	verifier(d.jour==1 and d.recit.etat.garde==jour2 and d.recit.etat.verite==premier,"Le matin et la nouvelle tâche sont sur disque")
	p.quitter()
	for i in 5: await process_frame
	verifier(bouton("Continuer seul"),"Continuer depuis le menu")
	for i in 5: await process_frame
	verifier(p.jour==1 and p.recit.d.garde==jour2 and p.recit.d.verite==premier,"Même matin, même vérité")
	p.quitter()
	for i in 5: await process_frame
	verifier(bouton("Nouvelle partie"),"Nouvelle partie accessible après une reprise")
	verifier(p.recit.d.verite!=premier and p.recit.d.garde!=jour2,"Mémoire relue, autre vérité et autre ronde")
	verifier(s._lire(s.chemin(false)).jour==1,"Le simple lancement laisse la sauvegarde précédente intacte")
	print("MATINS erreurs=",erreurs)
	await Sons.terminer_essai()
	quit(1 if erreurs else 0)
