extends Node
## Dix observations de dix secondes à pas fixe, sans texte. Les lieux et les stimuli
## sont mis en scène, les décisions et déplacements sont ceux du jeu.
const FPS:=24.
const DUREE:=240
const CLICHE:=[64,154,56,39,73,53,171,88,102,108,52,55,62]
const HEURES:=[10.4,14.,15.4,16.3,20.9,18.55,11.8,9.7,14.4,16.,11.5,20.7,13.3]
var P: Partie
var plan:=0
var frame:=0
var actif:=false
var album:=false
var total:=0
var origine:=Vector3.ZERO
var animaux: Array[Bete]=[]
var torche:=OmniLight3D.new()
var garde: Humain
var oeil: Camera3D
var sortie: String
var premier:=0
var dernier:=10
var raccords:=false

func _ready() -> void:
	process_priority=84
	seed(19888)
	P.interface.fige=true
	await get_tree().process_frame
	P.seul()
	P.set_process(false)
	P.interface.qualite=2
	P.interface.regler()
	P.interface.visible=false
	P.veille._film()
	P.moi.set_physics_process(false)
	P.moi.hide()
	P.moi.armes.hide()
	P.moi.invul=1e7
	P.cam.make_current()
	P.cam.near=.023
	P.ciel.vitesse=0.
	oeil=P.cam
	P.t_jeu=132.
	P.vivants.horloge=132.
	P.add_child(torche)
	torche.light_color=Color(1.,.61,.3)
	torche.omni_range=4.8
	torche.light_energy=2.6
	torche.shadow_enabled=true
	garde=Humain.new(Color(.67,.14,.08))
	P.add_child(garde)
	for b in P.betes:
		b.hide()
		b.repos=true
		b.ap.active=false
		b.position=Vector3(175.,-25.,175.)
	album=P.arg.has("album")
	sortie=P.arg.sortie
	if album:
		dernier=13
		get_window().content_scale_size=Vector2i(1920,1080)
		get_viewport().scaling_3d_scale=1.
		get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
		get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	premier=int(P.arg.get("debut",0))
	raccords=P.arg.has("raccords")
	plan=3 if raccords else premier
	dernier=int(P.arg.get("fin",dernier))
	ouvrir()
	actif=true

func sol(x: float,z: float) -> Vector3:
	return Vector3(x,P.monde.sol(x,z)+P.monde.neige(x,z)*.74,z)

func poser(o: Vector3) -> Vector3: return sol(o.x,o.z)

func animal(espece: String, i: int, q: Vector3, cap: float) -> void:
	var b: Bete=P.betes.filter(func(x):return x.espece==espece)[i]
	b.activite(3.,3.)
	b.ap.active=true
	b.position=poser(q)
	b.maison=b.position
	b.rotation.y=cap
	b.etat="broute"
	b.t=14.
	b.v=0.
	b.vit=0.
	b.dernier_pas=Vector3.INF
	b.cache_cap=Vector3.ZERO
	b.bouger(.15)
	b.ap.advance(0.)
	animaux.append(b)

func viser(o: Vector3,c: Vector3,fov: float) -> void:
	oeil.look_at_from_position(o,c)
	oeil.fov=fov

func ouvrir() -> void:
	var j:=P.moi
	var s=P.secte
	torche.hide()
	garde.hide()
	P.wendigo.hide()
	P.wendigo.etat="absent"
	P.petite_faune.vider()
	P.neige.clear()
	P.pistes.vider()
	P.bruits.clear()
	s.vider()
	s._tirage.seed=421
	s.offre_aide=false
	for b in animaux:
		b.hide()
		b.ap.active=false
		b.repos=true
		b.position=Vector3(175.,-25.,175.)
	animaux.clear()
	P.eaux.vider()
	P.ciel.heure=HEURES[plan]
	P.ciel.maj()
	P.lieux.maj(P.ciel.nuit(),0.)
	P.vivants.vent=Vector3.LEFT
	j.mort=false
	j.lampe_on=false
	j.rotation.y=0.
	j.velocity=Vector3.ZERO
	j.armes.hide()
	j.tete.rotation=Vector3.ZERO
	oeil=P.cam
	oeil.make_current()
	origine=sol(0.,149.)
	j.position=origine
	match plan:
		0:
			j.mort=true
			animal("cerf",0,origine+Vector3(-1.35,0,-.23),.98)
			animal("cerf",1,origine+Vector3(1.83,0,.48),-.78)
			animal("cerf",2,origine+Vector3(.08,0,-2.48),.46)
		1:
			origine=sol(-11.,161.)
			j.position=origine
			j.rotation.y=PI*.5
			garde.show()
			garde.position=origine
			for i in 4:
				var a:=i*1.57+.35
				var d:=Vector3(sin(a),0,cos(a))
				animal("loup",i,origine+d*(6.4+.35*i),a+PI)
				animaux[i].besoins.faim=.73
		2,3:
			origine=sol(-1.,149.)
			var i:=0 if plan==2 else 1
			s._changer(s.VEILLE)
			s.phase=s.ALLER
			var a: Dictionary=s.esprits[i]
			var o: Node3D=s.groupe[i]
			o.position=origine
			o.rotation.y=.27
			o.show()
			a.charge=i==1
			a.action="guette" if i==0 else "marche"
			a.regard=origine+Vector3.BACK*14.
			j.position=poser(origine+Vector3(.15,0,15.))
		4:
			origine=s.camp
			j.position=poser(origine+Vector3(0,0,18.))
			s._changer(s.VEILLE)
			s._attente_depart=2.8
			for k in 27: s.actualiser(.1)
		5:
			origine=sol(-11.,161.)
			j.position=poser(origine+Vector3(.27,0,9.6))
			var w:=P.wendigo
			w.position=origine
			w.rotation.y=0.
			w.tactique="affut"
			w.nuit_decidee=P.jour
			w.visible=true
			w.calme=0.
			w.passer("guette",3.9)
			P.bruit(j.position,16.)
		6,8:
			var i:=0 if plan==6 else 2
			origine=P.eaux.bancs[i].pos
			j.position=poser(origine+Vector3(-2.04,0,.2))
			j.position.y=maxf(j.position.y,origine.y+.026)
			j.rotation.y=-PI*.5+.054
			j.tete.rotation.x=-.577
			oeil=j.cam
			oeil.make_current()
			oeil.fov=62.
			P.eaux.demander("pecher",[i],j)
			var ligne: Dictionary=P.eaux.prises[j.id]
			ligne.t=P.vivants.horloge+4.4
			ligne.fin=ligne.t+2.25
		7:
			origine=P.eaux.SOURCE
			j.position=poser(origine+Vector3(.3,0,2.38))
		9:
			origine=P.eaux.bancs[1].pos
			j.position=origine+Vector3(3.,0.,.3)
			P.eaux.bancs[1].prochain=P.vivants.horloge+4.25
		10,11,12:
			var i: int=[0,3,4][plan-10]
			origine=poser(s.camp+Vector3(.44,0,3.83))
			j.position=origine+Vector3.BACK*2.
			var o: Node3D=s.groupe[i]
			o.position=origine
			o.rotation.y=-.24 if i==3 else .29
			o.show()
			if plan==11:
				torche.show()
				torche.position=origine+Vector3(-.72,1.58,1.12)
	oeil.reset_physics_interpolation()
	P.monde.suivre(origine)

func jouer(t: float,dt: float) -> void:
	var c:=origine
	var j:=P.moi
	var s=P.secte
	var u:=smoothstep(0.,10.,t)
	match plan:
		0:
			if frame==75: animaux[2].signaler(c+Vector3(-3.,0.,9.),false)
			if frame==106: animaux[2].signaler(c+Vector3(-3.,0.,9.),true)
			for b in animaux:
				b.penser(dt)
				b.bouger(dt)
			var q: Vector3=animaux[0].position
			var suivi:=smoothstep(4.36,6.12,t)
			viser(c+Vector3(-.86+.48*u,1.75,5.08),c.lerp(q,suivi)+Vector3(.04,1.12,-.07),37.+suivi*11.)
		1:
			j.rotation.y=1.6-.41*t
			garde.rotation.y=j.rotation.y+PI
			garde.poser(0.,dt,"froid",.08)
			garde.terrain(P.monde.sol)
			garde.ecrire()
			for b in animaux:
				b.penser(dt)
				b.bouger(dt)
			viser(c+Vector3(-3.5+5.*u,7.65-3.68*u,11.45-2.61*u),c+Vector3(0,.49,1.35-u),54.-12.*u)
		2,3:
			var i:=0 if plan==2 else 1
			var a: Dictionary=s.esprits[i]
			var o: Node3D=s.groupe[i]
			j.position=poser(c+Vector3(.28,0,lerpf(15.,3.2,smoothstep(1.25,4.7,t))))
			if frame%3==0:
				s._percevoir(i)
				s._decider(i)
				if t<1.6 and a.vue<0.:
					a.but=c if i==0 else c+Vector3(.26,0,1.45)
					a.regard=c+Vector3(0.,0.,16.)
			s.temps+=dt
			s._deplacer(i,dt)
			o.geste(a.action,false,a.charge)
			o.marcher(a.v,dt,P.monde,6.,1. if a.v<.16 else 0.,.01,a.action=="alerte")
			var recul:=smoothstep(1.8,4.35,t)
			var suivi:=smoothstep(5.52,8.1,t)
			garde.show()
			garde.position=j.position
			garde.rotation.y=PI
			var pas:=clampf((t-1.25)/3.45,0.,1.)
			garde.poser(11.8/3.45*6.*pas*(1.-pas),dt,"",.03)
			garde.terrain(P.monde.sol)
			garde.ecrire()
			var pivot:=c.lerp(o.position,.32+.61*suivi)
			if i==1:
				var baisse:=smoothstep(4.74,7.23,t)
				var poste:=Vector3(1.27+2.18*recul-2.03*baisse,1.41+.84*recul-1.42*baisse,3.15-1.23*recul-.64*baisse)
				viser(c+poste,c+Vector3(.22,1.25-.52*recul-.54*baisse,1.07*recul-.68*baisse),34.+recul*18.-baisse*15.)
			else:
				viser(c+Vector3(1.27+3.19*recul,1.41-.34*recul,3.15-.62*recul),pivot+Vector3.UP*(1.32-.49*recul)+Vector3.BACK*1.12*recul,31.+recul*19.-suivi*18.)
		4:
			s.actualiser(dt)
			viser(c+Vector3(-1.25+.8*u,1.55,8.48+u*1.7),c+Vector3(.24,1.14,.42+4.2*u),44.)
		5:
			var w:=P.wendigo
			if frame==127: j.position+=Vector3.LEFT*2.9
			w.penser(dt)
			if w.visible: w.bouger(dt)
			var d:=smoothstep(3.8,5.8,t)
			viser(c+Vector3(1.7-.81*u,1.61,11.84),w.position+Vector3.UP*(1.18+.41*w.leve),22.+26.*d)
		6,8:
			j.tete.rotation.x=-.574+.033*sin(t*.71)-.085*smoothstep(4.,4.7,t)+.117*smoothstep(5.85,6.14,t)
			if frame==144: P.demander("ferrer")
			P.eaux.actualiser(dt)
		7:
			P.eaux.actualiser(dt)
			viser(c+Vector3(-2.41+u*3.1,2.17-.26*u,4.06-u),c+Vector3(0,.39,0.),55.)
		9:
			var approche:=smoothstep(4.93,6.81,t)
			j.position=c+Vector3(5.-4.54*approche,-.238,-.31)
			garde.visible=approche>.02
			garde.position=j.position
			garde.rotation.y=-PI*.5
			garde.poser(2.5*sin(approche*PI),dt,"",.12)
			garde.ecrire()
			P.eaux.actualiser(dt)
			viser(c+Vector3(-.82+.27*u,.7,.96),c+Vector3(.05,-.05,-.14),55.)
		10,11,12:
			var i: int=[0,3,4][plan-10]
			var o: Node3D=s.groupe[i]
			o.geste("ordonne" if i==4 else "guette",i==3,false)
			o.marcher(0.,dt,P.monde,2.,1.,.025,false)
			var visage: Vector3=o.humain.os_monde("head")
			viser(visage+Vector3(.39 if i!=3 else -.43,.013,1.12),visage+Vector3(.015,-.065,.03),39.)
	P.monde.suivre(oeil.position)
	if frame%48==0:
		print("ETAT ",plan," ",frame," ",animaux.map(func(b):return b.etat)," ",P.wendigo.etat," ",s.esprits[0].action," ",s.esprits[1].action," ",s.esprits[1].charge)

func _process(_delta: float) -> void:
	if not actif: return
	if frame==0: print("PLAN ",plan," DEBUT ",Engine.get_frames_drawn())
	var dt:=1./FPS
	P.t_jeu+=dt
	P.vivants.horloge+=dt
	P.lieux.maj(P.ciel.nuit(),dt)
	jouer(frame/FPS,dt)
	frame+=1
	total+=1
	if frame==DUREE or (album and frame>=CLICHE[plan]):
		actif=false
		await RenderingServer.frame_post_draw
		if album: get_viewport().get_texture().get_image().save_png(sortie+"/%02d.png"%(plan+1))
		frame=0
		plan+=1
		if raccords:
			if plan==4: plan=6
			if plan==7: plan=8
		if plan==dernier:
			print("FIN ",total)
			await Sons.terminer_essai()
			get_tree().quit()
		else:
			ouvrir()
			actif=true
