extends Node
## Captation 3D dans la partie. Les positions des sujets et les départs de plans
## sont programmés. Les mouvements, vols, appuis et traces sont ceux du jeu.
var P: Partie
const PLANS := ["torrent","mesange","ecureuil","harde","sanglier","pic","renard","loups","chouette"]
const SECONDES := [3.7,4.4,4.2,7.3,5.6,3.8,4.4,5.1,4.5]
const SOLEIL := [8.14,9.45,10.4,10.7,9.95,13.2,14.7,16.3,20.8]
const PHOTOS := [[55],[61,99],[28,74],[58,130],[5,68,155],[53],[26,61],[29,93],[44,102]]
var fps:=30
var k:=0
var frame:=0
var total:=0
var casting: Array[Bete]=[]
var faune
var animal: Dictionary={}
var origine:=Vector3.ZERO
var direction:=Vector3.ZERO
var centre:=Vector3.ZERO
var joue:=false
var photos:=false
var avant:=36
var temps:=0.
var sujet: String
var pivot:=Vector3.ZERO
var trace:=false

func _ready() -> void:
	process_priority=80
	seed(12578)
	photos=P.arg.has("album")
	P.interface.fige=true
	P.interface.visible=false
	await get_tree().process_frame
	P.seul()
	P.set_process(false)
	P.interface.qualite=2
	P.interface.regler()
	P.interface.visible=false
	P.moi.set_physics_process(false)
	P.moi.visible=false
	P.moi.armes.visible=false
	P.moi.mort=true
	P.moi.invul=1e6
	P.cam.make_current()
	P.cam.near=.023
	P.ciel.vitesse=0.
	if photos:
		get_window().content_scale_size=Vector2i(1920,1080)
		get_viewport().scaling_3d_scale=1.
		get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
		get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	faune=P.petite_faune
	faune._r.seed=931
	P.wendigo.etat="film"
	P.wendigo.visible=false
	for b in P.betes:
		b.hide()
		b.repos=true
		b.ap.active=false
		b.position=Vector3(175.,-25.,175.)
	ouverture()
	joue=true

func _sol(x:float,z:float) -> Vector3:
	return Vector3(x,P.monde.sol(x,z),z)

func placer(espece:String, i:int, x:float, z:float, cap:float, etat:String, t:float) -> Bete:
	var b:Bete=P.betes.filter(func(a):return a.espece==espece)[i]
	b.activite(3.,3.)
	b.global_position=_sol(x,z)
	b.maison=b.position
	b.rotation.y=cap
	b.etat=etat
	b.t=t
	b.v=0.
	b.vit=0.
	b.indice_depose=false
	b.dernier_pas=Vector3.INF
	b.cache_cap=Vector3.ZERO
	b.bouger(.15)
	b.ap.advance(0.)
	casting.append(b)
	return b

func perchoir(nom:String, id:int) -> void:
	var a:float=P.lieux.L.meules.a
	var dir:=Basis(Vector3.UP,a)*Vector3.FORWARD
	var source:Vector3=P.lieux.L.meules.porte-dir*2.2
	source.y=P.monde.sol(source.x,source.z)+1.64
	animal=faune.animaux.filter(func(b):return b.espece==nom)[0]
	faune._camera=P.cam
	faune._oreille=source
	faune._indexer()
	animal.arbre=id
	var pied:Vector3=faune._base(id)
	direction=(source-pied).normalized()
	direction.y=0.
	direction=direction.normalized()
	if nom in ["ecureuil","pic"]:
		animal.angle=atan2(direction.z,direction.x)+(.46 if nom=="ecureuil" else .85)
		animal.hauteur=1.48 if nom=="ecureuil" else 2.15
		var m:Vector4=faune._tronc(id,animal.hauteur,animal.angle)
		animal.nid=Vector3(m.x,m.y,m.z)+Vector3(cos(animal.angle),0,sin(animal.angle))*(m.w+.004)
	else:
		animal.nid=faune._branche(id,source)
		if not animal.nid.is_finite(): push_error("Pas de branche "+nom)
	if nom=="ecureuil":
		animal.sens=1.
		animal.attente=1.6
		animal.eteint=false
		animal.etat="pause"
		animal.noeud.visible=true
		faune._ecureuil(animal,0.)
	else:
		faune._poser(animal)
		animal.attente=3.12 if nom=="mesange" else 12.
		if nom=="pic": animal.pic=2.86
	centre=animal.noeud.global_position
	if nom in ["mesange","chouette"]:
		direction=(source-centre).normalized()
		direction.y=.125
		direction=direction.normalized().rotated(Vector3.UP,.76)
		animal.noeud.rotation.y=atan2(-direction.x,-direction.z)+.79
	origine=centre
	pivot=centre
	P.moi.position=_sol(centre.x,centre.z)

func ouverture() -> void:
	sujet=PLANS[k]
	temps=0.
	trace=false
	for b in casting:
		b.hide()
		b.ap.active=false
		b.repos=true
		b.global_position=Vector3(175.,-25.,175.)
	casting.clear()
	animal={}
	faune.vider()
	faune._r.seed=318+k
	P.ciel.heure=SOLEIL[k]
	P.ciel.maj()
	P.lieux.maj(P.ciel.nuit(),0.)
	P.neige.clear()
	P.pistes.vider()
	P.hiver.mise_a_jour=0.
	P.moi.position=_sol(-32.1,47.6)
	P.cam.fov=52.
	P.cam.attributes=null
	match sujet:
		"mesange": perchoir(sujet,3316)
		"ecureuil": perchoir(sujet,3212)
		"pic": perchoir(sujet,7847)
		"chouette": perchoir(sujet,4916)
		"harde":
			origine=_sol(0.,149.)
			placer("cerf",0,-1.35,148.77,.98,"broute",8.)
			placer("cerf",1,1.83,149.48,-.78,"broute",8.5)
			placer("cerf",2,.08,146.52,.46,"broute",1.3)
			casting[2].etat="guette"
			casting[2].alerte_source=origine+Vector3(-2,0,6)
		"sanglier":
			origine=_sol(146.,28.)
			placer("sanglier",0,146.,28.,0.,"fouille",5.2)
		"renard":
			origine=_sol(40.,111.)
			placer("renard",0,39.85,110.05,.08,"broute",.83)
		"loups":
			origine=_sol(-103.,-154.)
			placer("loup",0,-104.4,-155.,1.4,"piste",7.)
			placer("loup",1,-106.9,-153.59,1.48,"piste",7.)
			placer("loup",2,-104.77,-156.96,1.16,"piste",7.)
			var cerf:Bete=P.betes[0]
			for i in 12:
				cerf.numero_pas=i
				var x:=-104.8+float(i)*.58
				var o:=_sol(x,-154.8+.15*sin(i))
				P.pistes.marquer(cerf,o,PI*.5)
				if i%4==0: P.pistes.indice("sang",o+Vector3(.1,0,.12),0.)
			for b in casting: b.but=origine+Vector3(7,0,b.position.z-origine.z)
	if not casting.is_empty():
		P.moi.position=origine+Vector3(0,0,3.)
	cadrer(0.,0.)
	P.cam.reset_physics_interpolation()
	P.monde.suivre(P.cam.position)
	P.hiver.actualiser(.01)

func viser(o:Vector3, cible:Vector3, fov:float) -> void:
	P.cam.position=o
	P.cam.look_at(cible)
	P.cam.fov=fov

func cadrer(u:float,dt:float) -> void:
	var s:=smoothstep(0.,1.,u)
	var c:=origine
	match sujet:
		"torrent":
			var place:=_sol(-32.1,47.6)+Vector3.UP*1.67
			P.cam.position=place+Vector3(.25*s,0.,0.)
			P.cam.rotation=Vector3(deg_to_rad(1.-16.*s),deg_to_rad(-173.5+13.*s),0)
			P.cam.fov=69.
		"mesange","pic","chouette","ecureuil":
			var o: Vector3=animal.noeud.global_position
			var cote:=direction.rotated(Vector3.UP,.23*(s-.5))
			if sujet=="ecureuil":
				pivot=pivot.lerp(o,1.-exp(-dt*11.))
				viser(pivot+cote*1.38+Vector3.UP*.13,pivot+Vector3.UP*.038,32.)
			elif sujet=="pic":
				viser(c+cote*1.21+Vector3.UP*.12,c+Vector3.UP*.045,29.)
			elif sujet=="mesange":
				var envol:=smoothstep(2.56,3.54,temps)
				pivot=pivot.lerp(o,1.-exp(-dt*22.))
				viser(c+cote*(.89+envol*.55),pivot+Vector3.UP*.061,27.+envol*31.)
			else:
				viser(c+cote*(1.9-.38*s),c+Vector3.UP*.16,34.)
		"harde":
			var fuite:=smoothstep(5.34,7.3,temps)
			viser(c+Vector3(-.86+.48*s,1.75,5.08),c+Vector3(.04,1.12,-.07-fuite*4.),37.+fuite*15.)
		"sanglier":
			var a:float=1.571-.858*s
			viser(c+Vector3(sin(a)*1.972,.93,cos(a)*1.972),c+Vector3(0,.60,.02),39.5)
		"renard":
			var point:=casting[0].position+Vector3(.12,.325+casting[0].modele.position.y*.64,.006)
			viser(c+Vector3(-2.87,.91,.73-.61*s),point,34.)
		"loups":
			viser(c+Vector3(.36+.71*s,1.48,3.82),c+Vector3(-2.02+5.73*s,.65,-.86),44.)
	P.monde.suivre(P.cam.position)

func animer(dt:float) -> void:
	P.t_jeu+=dt
	temps+=dt
	P.lieux.maj(P.ciel.nuit(),dt)
	if not animal.is_empty():
		faune._t+=dt
		if sujet=="ecureuil":
			faune._ecureuil(animal,dt)
		else:
			if not trace and temps>.51:
				trace=true
				faune._oreille=P.cam.position
				faune._chant(sujet,animal.noeud.global_position)
				faune._oreille=origine+direction*8.
			faune._oiseau(animal,dt)
	if sujet=="harde" and temps>3.18 and not trace:
		trace=true
		casting[0].signaler(origine+Vector3(1.,0,8.),false)
	if sujet=="harde" and temps>5.47 and casting[0].etat!="fuit":
		Sons.jouer("bois",P.cam.position+Vector3(2.,0,1.),-9.)
		casting[0].signaler(origine+Vector3(1.,0,8.),true)
	for b in casting:
		if sujet=="loups":
			b.vit=1.23
			b.tourner(b.but,dt,1.5)
			b.prochain_cap-=dt
		elif sujet=="harde" and b.etat!="fuit":
			b.t=maxf(b.t,2.)
			b.vit=0.
		else: b.penser(dt)
		b.bouger(dt)
	P.pistes.actualiser(dt)
	P.hiver.actualiser(dt)

func _process(_delta:float) -> void:
	if not joue: return
	if avant>0:
		avant-=1
		return
	if k>=PLANS.size():
		joue=false
		print("FILM FIN images utiles = ",total," / durée = ",float(total)/fps)
		await Sons.terminer_essai()
		get_tree().quit()
		return
	if frame==0: print("FILM PLAN ",k+1," / ",sujet," / rendu avant plan = ",Engine.get_frames_drawn()," / utile = ",total)
	animer(1./fps)
	var longueur:=roundi(SECONDES[k]*fps)
	cadrer(frame/float(longueur-1),1./fps)
	if photos and frame in PHOTOS[k]:
		capturer(sujet+"-"+str(frame))
	frame+=1
	total+=1
	if frame==longueur:
		await RenderingServer.frame_post_draw
		k+=1
		frame=0
		if k<PLANS.size(): ouverture()

func capturer(nom:String) -> void:
	await RenderingServer.frame_post_draw
	var fichier:String=P.arg.sortie+"/"+nom+".png"
	if get_viewport().get_texture().get_image().save_png(fichier)!=OK: push_error(fichier)
