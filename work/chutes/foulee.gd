extends "controle.gd"
# Rejouer deux secondes de déplacement du lièvre à la vitesse de la vue 06.
# Évaluer les sommets après l’animation et les corrections des membres.
var animal: Bete
var formes: Array
var compteur := 0
var nb := 0
var max_air := 0
var consecutif := 0
var hauteur := -INF
var plus_bas := INF
func relever() -> void:
	var pieds:=_contacts(animal,formes).slice(0,4)
	var h:float=pieds.min()
	hauteur=maxf(hauteur,h)
	plus_bas=minf(plus_bas,h)
	if h>.005:
		consecutif+=1
		max_air=maxi(max_air,consecutif)
	else:
		nb+=1
		consecutif=0
	csv.store_csv_line(PackedStringArray([compteur,animal.position.x,animal.position.z,animal.v]+pieds))
	compteur+=1

func _tester() -> void:
	p=Partie.new()
	root.add_child(p)
	while not p.interface or not p.interface.prete: await process_frame
	p.arg.essai="affut"
	seed(298566)
	p.seul()
	p.set_process(false)
	p.moi.mort=true
	p.moi.set_physics_process(false)
	p.moi.position=Vector3(14.0325,56.59834,-156.4831)
	animal=p.betes.filter(func(b):return b.espece=="lievre")[0]
	for b in p.betes:
		if b.espece=="lievre" and b.position.distance_to(p.moi.position)<animal.position.distance_to(p.moi.position): animal=b
	var depart:=animal.position
	print("Départ ",depart," observateur à ",depart.distance_to(p.moi.position)," m")
	animal.activite(3.,3.)
	animal.etat="va"
	animal.rotation.y=atan2(p.moi.position.x-depart.x,p.moi.position.z-depart.z)
	animal.v=.8
	animal.vit=.8
	animal.jouer("marche")
	animal.ap.advance(0.)
	formes=_sommets(animal)
	for i in 12:
		animal.bouger(1./60.)
		await process_frame
	csv=FileAccess.open(OS.get_cmdline_user_args()[0]+"/foulee.csv",FileAccess.WRITE)
	csv.store_csv_line(["image","x","z","vitesse_m_s","avant_g_m","avant_d_m","arriere_g_m","arriere_d_m"])
	animal.sk.skeleton_updated.connect(relever)
	for i in 120:
		p.t_jeu+=1./60.
		animal.bouger(1./60.)
		await process_frame
	animal.sk.skeleton_updated.disconnect(relever)
	csv.close()
	print("LIÈVRE ",compteur," poses, ",nb," avec appui, plus longue suspension ",max_air," images à 60 Hz. Hauteur du point bas en cm ",snappedf(plus_bas*100.,.01)," à ",snappedf(hauteur*100.,.01))
	await Sons.terminer_essai()
	quit(0 if compteur==120 and nb>0 and max_air<30 and hauteur<.18 else 1)
