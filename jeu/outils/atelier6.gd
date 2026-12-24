extends RefCounted
## Prise de vues dans le monde du jeu. Tous les sujets utilisent leurs maillages,
## os et matériaux de la partie. Les phases et les déplacements sont mis en scène.
const FPS:=24
const PLANS:=["chouette","corneille","mesange","ecureuil","cerf","biche","renard","sanglier","lievre","loup","trappeur","guetteur","fenetre"]
const SECONDES:=[5,4,4,4,6,3,3,3,4,6,3,3,12]
const HEURES:=[16.62,10.2,12.4,12.5,10.92,10.3,15.2,10.9,12.1,15.95,14.2,16.9,18.49]
# Hauteur du cadre en mètres, ordonnée du regard, vitesse, ralenti.
const ALLURES:={
	"cerf":[2.84,1.19,1.5,.71],"biche":[2.18,.92,4.41,.45],"renard":[1.04,.42,1.1,.85],
	"sanglier":[1.24,.49,3.136,.66],"lievre":[.708,.276,3.43,.48],"loup":[1.41,.577,7.6,.33]}
var p:Partie
var cam:Camera3D
var sortie:String
var sujet:Node3D
var bete:Bete
var oiseau:Dictionary
var rameau:Node3D
var garde:Humain
var porteur:Node3D
var lumiere:=OmniLight3D.new()
var lieu:Vector3
var nom:String
var plan:int
var pas_avant:=0.
var indice_tronc:=-1
var photo:bool
var forme
var hauteur_sujet:=0.
var origine_fenetre:Node3D
var objectif:=CameraAttributesPractical.new()

func _sol(x:float,z:float) -> Vector3:
	return Vector3(x,p.monde.sol(x,z)+p.monde.neige(x,z)*.82,z)

func _regarder(cible:Vector3,angle:Vector3,h:float,dist:=2.05) -> void:
	var oeil:=cible+angle.normalized()*h*dist
	cam.look_at_from_position(oeil,cible)
	cam.fov=rad_to_deg(2.*atan(.5/dist))
	objectif.dof_blur_far_distance=h*(dist+.57)
	objectif.dof_blur_far_transition=maxf(.51,h*1.50)

func _debut(n:int) -> void:
	if sujet: sujet.queue_free()
	if rameau: rameau.queue_free()
	if porteur: porteur.hide()
	porteur=null
	rameau=null
	sujet=null
	bete=null
	garde=null
	plan=n
	nom=PLANS[n]
	p.ciel.heure=HEURES[n]
	p.ciel.maj()
	p.lieux.maj(p.ciel.nuit(),.1)
	lumiere.hide()
	lumiere.light_color=Color(1.,.87,.74)
	lumiere.omni_range=3.7
	objectif.dof_blur_far_enabled=true
	objectif.dof_blur_amount=.042 if photo else .029
	lieu=_sol(-1.,149.)
	if nom in ALLURES:
		var espece: String="cerf" if nom=="biche" else nom
		bete=Bete.new(p,espece,lieu)
		bete.biche=nom=="biche"
		p.add_child(bete)
		bete.position=lieu
		bete.phase=.31
		bete.rotation.y=PI*.5
		sujet=bete
		if nom in ["loup","sanglier","renard","lievre"]: lieu=_sol(-11.,161.)
		if nom in ["cerf","biche"] and not photo: lieu=_sol(-2.01,149.)
	elif nom in ["trappeur","guetteur"]:
		if nom=="trappeur":
			garde=Humain.new(Color(.86,.24,.135),Color.TRANSPARENT,2)
			p.add_child(garde)
			garde.position=lieu
			garde.rotation.y=-.32
			garde.t=.37
			sujet=garde
			for i in 40: garde.poser(0.,1./60.,"froid")
		else:
			porteur=p.secte.groupe[0]
			porteur.position=lieu
			porteur.rotation.y=.27
			porteur.show()
			porteur.geste("guette",true,false)
			porteur.marcher(0.,.21,p.monde,2.,1.,.04,true,Vector3(.34,0,1.))
			lumiere.show()
			lumiere.light_energy=.78
			lumiere.position=lieu+Vector3(.85,1.66,1.21)
	elif nom=="fenetre":
		objectif.dof_blur_far_enabled=false
		origine_fenetre=p.fenetres.baies["meules/0"].g
		lieu=origine_fenetre.to_global(Vector3(0.,-1.35,-3.3))
		p.moi.position=lieu
		lumiere.show()
		lumiere.position=origine_fenetre.to_global(Vector3(.64,.57,-1.34))
		lumiere.light_energy=.78
		lumiere.light_color=Color(.87,.86,1.)
		lumiere.omni_range=5.1
		lumiere.shadow_enabled=false
		p.wendigo.entree.demarrer("meules/0",true)
	else:
		oiseau=forme.creer(nom,p)
		sujet=oiseau.noeud
		sujet.show()
		hauteur_sujet=forme.ECHELLE[nom]
		if nom=="ecureuil":
			# Tronc réel à proximité du site, au contact du profil de l'écorce.
			var mini:=INF
			for i in int(p.monde.A.size()/6):
				var tr:Vector3=p.petite_faune._base(i)
				var d:=tr.distance_to(lieu)
				if d<mini and p.monde.A[6*i+3]>.82 and not p.monde.coupes.has(i):
					mini=d
					indice_tronc=i
			lieu=p.petite_faune._base(indice_tronc)
		else:
			lieu+=Vector3.UP*(1.56 if nom!="mesange" else 1.16)
			rameau=forme.creer("rameau1",p).noeud
			rameau.show()
			var axe:=Vector3(.74,.033,.015) if nom=="mesange" else Vector3(1.75,.22,.025)
			rameau.global_transform=Transform3D(Basis.looking_at(axe).scaled_local(Vector3(1.,1.,axe.length())),lieu-axe-Vector3.UP*.009)
	p.moi.position=lieu
	p.monde.suivre(lieu)
	cam.reset_physics_interpolation()
	print("PLAN ",nom," départ ",Engine.get_frames_drawn())

func _gibier(t:float,u:float) -> void:
	var a:Array=ALLURES[nom]
	var v:float=a[2]
	var deplacement:float=(t-float(SECONDES[plan])*.5)*v*a[3]
	if photo: deplacement=0.
	var o:=_sol(lieu.x+deplacement,lieu.z)
	bete.position=o
	var phase:float=deplacement/bete.longueur_cycle(v)+.15
	if photo or t==0.:
		bete.poser_cycle(v,phase)
	if not photo:
		# Même pose sur le relief et mêmes ancres mondiales qu'en partie.
		# Seuls la trajectoire et le temps sont pilotés par la caméra.
		var pas_t:float=float(a[3])/FPS
		if t==0.:
			bete.ap.active=true
			bete.ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			bete.posture.foulee.ancien_point=o-Vector3.RIGHT*v*pas_t
			bete.posture.foulee.ancien_cap=bete.rotation.y
		bete.dernier_pas=Vector3.INF
		bete.montrer(pas_t)
		bete.ap.advance(pas_t)
		var cadence:=4 if nom in ["cerf","renard"] else 2
		var prochain:=floorf(phase*cadence)
		if t>.0 and prochain!=pas_avant:
			var bruit:String="pas_neige"
			Sons.jouer(bruit,o,-14. if nom in ["lievre","renard"] else -9.,1.24 if nom=="lievre" else 1.04,18.)
		pas_avant=prochain
	var point:=o+Vector3.UP*float(a[1])
	var hauteur:float=a[0]
	var angle:=Vector3(.13+.28*(1.-u),.045+.063*sin(u*PI),1.)
	if photo:
		bete.posture.active=false
		bete.posture._process_modification()
		var os:=bete.sk.find_bone("head" if nom in ["cerf","biche","loup"] else "tete")
		var tete:=bete.sk.global_transform*bete.sk.get_bone_global_pose(os).origin
		if nom in ["cerf","biche"]: tete.y-=.162
		if nom=="lievre": tete.y+=.12
		if nom=="sanglier": tete.y-=.088
		point=point.lerp(tete,.70)
		angle=Vector3(.90,.086,.87)
		hauteur*=.8 if nom=="lievre" else .75 if nom in ["loup","cerf"] else .69
		if nom=="lievre":
			point=o+Vector3(.063,.237,0.)
			angle=Vector3(.54,.075,1.)
		elif nom in ["loup","cerf","renard","biche"]:
			point=tete.lerp(point,.22)
			angle=Vector3(1.,.046,.69)
			hauteur={"loup":.77,"cerf":1.73,"renard":.609,"biche":1.06}[nom]
			if nom=="cerf": point.y+=.115
			if nom=="loup": point.y+=.063
			lumiere.show()
			lumiere.omni_range=hauteur*3.
			lumiere.light_color=Color(1.,.95,.87)
			lumiere.light_energy=.39*hauteur*hauteur
			lumiere.position=point+Vector3(1.05,.47,.77)*hauteur
	_regarder(point,angle,hauteur,1.89 if photo else 2.01)

func _petit(t:float,u:float) -> void:
	var h:=hauteur_sujet
	if nom=="ecureuil":
		var a:=1.52-.28*u
		var montee:=smoothstep(.76,3.52,t)
		var y:=1.02+montee*1.18
		var axe:=Vector3(cos(a),0.,sin(a))
		var bas:Vector3=p.petite_faune._ecorce(indice_tronc,y-.09,a)
		var haut:Vector3=p.petite_faune._ecorce(indice_tronc,y+.09,a)
		sujet.global_basis=Basis.looking_at((haut-bas).normalized(),axe)
		sujet.global_position=(haut+bas)*.5+axe*.002
		forme.rongeur(oiseau,t*17.,sin(montee*PI))
		lumiere.show()
		lumiere.position=sujet.position+axe.rotated(Vector3.UP,.51)*.69+Vector3.UP*.38
		lumiere.light_energy=.19
		lumiere.omni_range=1.28
		_regarder(sujet.position+axe*.072+Vector3.UP*(-.022 if not photo else .024),axe.rotated(Vector3.UP,1.04)+Vector3.UP*.28,.487 if photo else .647,2.1)
		return
	var vitesse:=.35 if nom=="mesange" else .532 if nom=="chouette" else .70
	var envol:=maxf(t-1.55,0.)
	var x:=envol*vitesse
	var ouverture:=smoothstep(.0,.24,x)
	var haut:=smoothstep(.0,.52,x)
	var avance:=x*minf(1.,x/.44)
	var battement:=smoothstep(.5,.91,x)*(1.-smoothstep(1.47,1.84,x))
	var longueur:=.24 if nom=="mesange" else .91 if nom=="chouette" else 1.06
	sujet.global_position=lieu+Vector3(avance*longueur*1.98,haut*h*(1.9 if nom=="mesange" else .77)+avance*h*.46,avance*(.055 if nom=="mesange" else -.18))
	sujet.rotation.y=-2.24+.61*haut
	if envol==0.:
		forme.studio(oiseau,t,false)
		forme.regard(oiseau,.055*cos(2.1*t),(.07-.51*smoothstep(.22,.38,t)+.34*smoothstep(1.03,1.16,t)) if nom=="mesange" else -.14+.38*smoothstep(.22,.38,t)-.28*smoothstep(1.03,1.16,t),.032)
	else:
		forme.battements(oiseau,x,ouverture,battement,0.)
	var cible:=sujet.position+Vector3.UP*h*.55
	var angle:=Vector3(.86-.44*haut+.12*u,.096,1.)
	if nom=="mesange": angle=Vector3(1.-.49*haut,.15,.42+.91*haut)
	if nom=="corneille":
		lumiere.show()
		lumiere.light_energy=.46
		lumiere.omni_range=2.46
		lumiere.position=cible+Vector3(.63,.49,.79)
	var taille:=lerpf(h*(1.42 if nom!="mesange" else 2.28),longueur*1.02,smoothstep(1.05,2.,t))
	if photo: taille=h*1.31 if nom!="mesange" else h*1.78
	_regarder(cible,angle,taille,2.18)

func _jouer(t:float,dt:float) -> void:
	var u:=t/float(SECONDES[plan])
	if not photo:
		var f:=roundi(t*FPS)
		if f==0 and nom in ["chouette","mesange","cerf","renard","loup","guetteur"]: Sons.jouer("vent_arbres",null,-21.)
		if f==8 and nom=="corneille": Sons.jouer("corbeau",null,-10.)
		if f==11 and nom=="ecureuil": Sons.jouer("ecureuil",null,-15.)
		if f==16 and nom=="trappeur": Sons.jouer("tissu",null,-11.)
		if f==21 and nom=="fenetre": Sons.jouer("vent_cabane",null,-17.)
	p.t_jeu+=dt
	p.vivants.horloge+=dt
	if nom in ALLURES: _gibier(t,u)
	elif nom=="fenetre":
		var w:=p.wendigo
		if w.etat=="fenetre":
			w.penser(dt)
			w.bouger(dt)
		else:
			w.v=0.
			w.animer(dt)
		var recul:=smoothstep(5.36,9.92,t)
		var approche:=smoothstep(.25,3.9,t)
		var oeil:=Vector3(.32-.44*approche+.72*recul,.09+.08*recul,-2.62+1.02*approche-2.23*recul)
		var cible:=Vector3(0.,-.015-.12*recul,-.12-1.35*recul)
		cam.look_at_from_position(origine_fenetre.to_global(oeil),origine_fenetre.to_global(cible))
		cam.fov=38.-3.*approche+19.*recul
	elif nom=="trappeur":
		garde.poser(0.,dt,"froid")
		garde.exterieur.suivre(garde,Vector3(.97*cos(t*1.14),-.41,1.47),dt,.82)
		garde.ecrire()
		_regarder(lieu+Vector3.UP*1.39,Vector3(.36-.78*u,.025,1.),1.08)
	elif nom=="guetteur":
		porteur.marcher(0.,dt,p.monde,2.,1.,.04,true,Vector3(-.57+.92*smoothstep(.68,1.32,t),.12,1.))
		_regarder(lieu+Vector3.UP*1.34,Vector3(.79-.59*u,.055,1.),1.26)
	else: _petit(t,u)
	p.monde.suivre(cam.position)

func tester(e:Node) -> void:
	p=e.P
	seed(6704)
	p.set_process(false)
	p.moi.set_physics_process(false)
	p.interface.visible=false
	p.interface.qualite=2
	p.interface.regler()
	p.moi.hide()
	p.moi.armes.hide()
	p.moi.invul=1e6
	p.ciel.vitesse=0.
	p.wendigo.hide()
	p.wendigo.etat="film"
	p.secte.vider()
	p.petite_faune.vider()
	p.pistes.vider()
	p.veille.filtre.hide()
	p.eaux.vider()
	for b in p.betes:
		b.hide()
		b.ap.active=false
		b.repos=true
	p.add_child(lumiere)
	lumiere.light_color=Color(1.,.74,.51)
	lumiere.omni_range=3.7
	lumiere.light_volumetric_fog_energy=.25
	cam=p.cam
	cam.make_current()
	cam.near=.009
	cam.attributes=objectif
	forme=p.petite_faune._formes
	var mode:String=p.arg.get("mode","album")
	var v:=p.get_viewport()
	photo=mode=="album"
	if photo:
		# La barre de titre Windows réduit parfois la hauteur utile de 19 px.
		p.get_window().content_scale_size=Vector2i(1920,1080)
		p.get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
		p.get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	sortie=p.arg.sortie
	v.scaling_3d_scale=1.
	v.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
	v.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	var dt:=1./FPS
	var total:=0
	var liste:=PLANS if not p.arg.has("plans") else Array(p.arg.plans.split(","))
	for choix in liste:
		var n:=PLANS.find(choix)
		_debut(n)
		var duree:int=SECONDES[n]*FPS
		if photo and nom!="fenetre": duree=13
		if mode=="film" and total==0: print("IN prise ",Engine.get_frames_drawn())
		for i in duree:
			var temps:float=i*dt
			if photo and nom!="fenetre": temps=(1.34 if nom=="guetteur" else .33)+temps
			_jouer(temps,dt)
			await RenderingServer.frame_post_draw
			if photo and ((nom!="fenetre" and i==duree-1) or (nom=="fenetre" and i in [68,91,110,149,158,166,182,193,210,226,240,256,274])):
				var chemin:=sortie+"/%02d-%s"%[n+1,nom]+("-%03d"%i if nom=="fenetre" else "")+".png"
				var image:=v.get_texture().get_image()
				if image.get_size()!=Vector2i(1920,1080) or image.save_png(chemin)!=OK: push_error("Capture invalide "+chemin)
			if mode=="reperage" and i%12==6:
				v.get_texture().get_image().save_jpg(sortie+"/%02d-%s-%03d.jpg"%[n+1,nom,i],.92)
			total+=1
			await e.get_tree().process_frame
	print("FIN prise ",total," images, sortie à ",Engine.get_frames_drawn())
	if mode=="film": e.verification(total==60*FPS,"60 secondes continues à 24 images par seconde")

