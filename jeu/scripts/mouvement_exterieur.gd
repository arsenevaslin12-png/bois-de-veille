extends RefCounted
## Corrections en espace squelette, en mètres. L'avant des trappeurs est +Z.
## Les poids sont continus même quand un paquet change le geste entre deux pas.
var frisson := 0.
var assis := 0.
var regard := Vector2.ZERO
var action := 0
var poids := 0.
var temps := 0.
var vert := Vector3.ZERO
var profondeur := 0.
var souffle := 0.
var cible_siege := Vector3.ZERO
# Le corps a une masse : il part après les pieds et s'arrête après eux.
var elan := Vector2.ZERO     # avant/arrière, côté
var elan_v := Vector2.ZERO
var ancien_v := 0.
var ancien_cap := INF
var lacet := 0.
var coup_doeil := 0.
var doeil_but := 0.
var doeil_t := 1.5
var effort := 0.
var trebuche := 0.
var trebuche_t := 14.
var sursaut := 0.
# Chacun marche à sa façon : largeur du roulis, buste, tête, épaule plus basse.
var style := [randf_range(.55, 1.5), randf_range(-.035, .07), randf_range(-.05, .06), randf_range(-.05, .05), randf_range(.6, 1.4)]
# Petites manies de quelqu'un qui attend dans le froid.
const MANIES := {epaules = 1.7, pieds = 2.6, derriere = 3.1, etire = 3.4, poids = 4.2, nuque = 2.4}
var manie := ""
var manie_t := 0.
var manie_attente := randf_range(3., 9.)
var manie_cote := 1.

func choc(d: Vector3) -> void: # il encaisse un petit coup
	sursaut = 1.
	elan_v += Vector2(-1.1 * absf(d.z), 1.3 * d.x)
func inertie(h: Humain, dt: float) -> void:
	if dt <= 0.: return
	var acc := clampf((h.vis - ancien_v) / dt, -9., 9.)
	ancien_v = h.vis
	var cap := h.global_rotation.y if h.is_inside_tree() else 0.
	if ancien_cap == INF: ancien_cap = cap
	lacet = lerpf(lacet, clampf(angle_difference(ancien_cap, cap) / dt, -4., 4.), 1. - exp(-dt * 7.))
	ancien_cap = cap
	var veut := Vector2(clampf(acc * .030, -.17, .15), clampf(lacet * h.vis * .034, -.20, .20))
	elan_v += ((veut - elan) * 88. - elan_v * 11.5) * minf(dt, .034)
	elan += elan_v * minf(dt, .034)
	effort = lerpf(effort, smoothstep(3.6, 5.4, absf(h.vis)), 1. - exp(-dt * (.55 if absf(h.vis) > 3.4 else .14)))
	# Dans la neige épaisse, un pied accroche de temps en temps.
	trebuche_t -= dt * smoothstep(1.2, 3.2, absf(h.vis)) * (1. + 2.5 * profondeur)
	if trebuche_t < 0.:
		trebuche_t = randf_range(13., 34.)
		trebuche = 1.
	trebuche = move_toward(trebuche, 0., dt * 1.35)
	sursaut = move_toward(sursaut, 0., dt * 1.5)
	# À l'arrêt, les yeux ne balaient pas : ils se posent, attendent, repartent.
	doeil_t -= dt
	if doeil_t < 0.:
		doeil_t = randf_range(.7, 3.6)
		doeil_but = randf_range(-.75, .75) if randf() < .7 else 0.
	coup_doeil = lerpf(coup_doeil, doeil_but * (1. - smoothstep(.3, 1.6, absf(h.vis))) * (1. - frisson * .6), 1. - exp(-dt * 8.))
	var choc := sin(PI * trebuche) * trebuche
	var peur := sursaut * sursaut
	var halete := effort * sin(h.t * 7.4) * (1. - smoothstep(4., 5.4, absf(h.vis)) * .6)
	for q in [["LowerBack", .30], ["Spine", .36], ["Spine1", .34]]:
		var i: int = Humain.J.find(q[0])
		var k: float = q[1]
		h.pose_q[i] = Quaternion(Vector3.RIGHT, (elan.x + .30 * choc + .10 * effort * (1. - smoothstep(.4, 2.2, absf(h.vis))) + .022 * halete - .14 * peur) * k) * Quaternion(Vector3.BACK, -elan.y * k) * h.pose_q[i]
	var te: int = Humain.J.find("Head")
	var co: int = Humain.J.find("Neck1")
	h.pose_q[co] = Quaternion(Vector3.UP, coup_doeil * .38 + lacet * .05) * Quaternion(Vector3.RIGHT, -elan.x * .4 - .12 * choc) * h.pose_q[co]
	h.pose_q[te] = Quaternion(Vector3.UP, coup_doeil * .62 + lacet * .08) * Quaternion(Vector3.RIGHT, -elan.x * .4 - .14 * choc + .10 * peur) * Quaternion(Vector3.BACK, elan.y * .7) * h.pose_q[te]
	for q in [["LeftArm", 1.], ["RightArm", -1.]]: # les bras rattrapent l'équilibre
		var i: int = Humain.J.find(q[0])
		h.pose_q[i] = Quaternion(Vector3.BACK, q[1] * (.55 * choc + .30 * peur + .20 * absf(elan.y))) * Quaternion(Vector3.RIGHT, -elan.x * .8 - .35 * choc) * h.pose_q[i]
	for q in ["LeftShoulder", "RightShoulder"]:
		var i: int = Humain.J.find(q)
		h.pose_q[i] = Quaternion(Vector3.BACK, (.045 * maxf(0., halete) + .09 * peur) * (1. if q == "LeftShoulder" else -1.)) * h.pose_q[i]
	h.pose_r.y -= .035 * absf(elan.x) + .05 * choc + .03 * peur

func _style(h: Humain, dt: float) -> void:
	var v := absf(h.vis)
	var marche := smoothstep(.15, 1.1, v) * (1. - smoothstep(4., 5.5, v) * .5)
	var ph := h.ph * TAU
	for q in [["LowerBack", 1.], ["Spine", -.7], ["Spine1", -.9]]:
		var i: int = Humain.J.find(q[0])
		var k: float = q[1]
		h.pose_q[i] = Quaternion(Vector3.UP, .045 * style[0] * k * marche * sin(ph + .4)) * Quaternion(Vector3.BACK, .030 * style[0] * k * marche * sin(ph)) * Quaternion(Vector3.RIGHT, style[1] * .34) * h.pose_q[i]
	var te: int = Humain.J.find("Head")
	h.pose_q[te] = Quaternion(Vector3.BACK, style[3]) * Quaternion(Vector3.RIGHT, style[2] - style[1] * .7) * h.pose_q[te]
	for q in [["LeftArm", 1.], ["RightArm", -1.]]: # l'un balance large, l'autre garde les bras près du corps
		var i: int = Humain.J.find(q[0])
		h.pose_q[i] = Quaternion(Vector3.RIGHT, .16 * (style[4] - 1.) * marche * sin(ph) * q[1]) * Quaternion(Vector3.BACK, q[1] * .05 * (style[0] - 1.)) * h.pose_q[i]
	# Les manies, une à la fois, jamais deux fois la même.
	if manie == "":
		manie_attente -= dt
		if manie_attente < 0. and v < .06 and frisson < .02 and assis < .01 and action == 0:
			var l := MANIES.keys()
			l.erase(get_meta("derniere", ""))
			manie = l[randi() % l.size()]
			set_meta("derniere", manie)
			manie_t = 0.
			manie_cote = 1. if randf() < .5 else -1.
		return
	manie_t += dt * (1. if v < .15 else 4.)
	var d: float = MANIES[manie]
	if manie_t >= d:
		manie = ""
		manie_attente = randf_range(4., 12.)
		return
	var e := smoothstep(0., .22, manie_t / d) * (1. - smoothstep(.74, 1., manie_t / d))
	var u := manie_t * TAU
	var tourne := func(n: String, r: Quaternion) -> void:
		var i: int = Humain.J.find(n)
		h.pose_q[i] = r * h.pose_q[i]
	match manie:
		"epaules":
			for q in [["LeftShoulder", 1.], ["RightShoulder", -1.]]: tourne.call(q[0], Quaternion(Vector3.BACK, q[1] * .17 * e * (.5 - .5 * cos(u * .9))) * Quaternion(Vector3.UP, q[1] * .12 * e * sin(u * .9)))
			tourne.call("Head", Quaternion(Vector3.RIGHT, -.10 * e))
		"derriere":
			for q in [["LowerBack", .10], ["Spine", .28], ["Spine1", .50], ["Neck1", .80], ["Head", 1.15]]: tourne.call(q[0], Quaternion(Vector3.UP, manie_cote * e * float(q[1])))
			h.pose_r.x += manie_cote * .03 * e
		"etire":
			for q in [["LowerBack", .06], ["Spine", .12], ["Spine1", .20], ["Neck1", .16], ["Head", .30]]: tourne.call(q[0], Quaternion(Vector3.RIGHT, -float(q[1]) * e))
			for q in [["LeftArm", 1.], ["RightArm", -1.]]: tourne.call(q[0], Quaternion(Vector3.RIGHT, .34 * e) * Quaternion(Vector3.BACK, q[1] * .22 * e))
		"poids":
			h.pose_r.x += manie_cote * .055 * e
			h.pose_r.y -= .012 * e
			tourne.call("LowerBack", Quaternion(Vector3.BACK, manie_cote * .07 * e))
			tourne.call("Spine1", Quaternion(Vector3.BACK, -manie_cote * .09 * e))
			tourne.call("Head", Quaternion(Vector3.BACK, manie_cote * .06 * e))
		"nuque":
			tourne.call("Neck1", Quaternion(Vector3.BACK, .22 * e * sin(u * .55) * manie_cote))
			tourne.call("Head", Quaternion(Vector3.BACK, .30 * e * sin(u * .55 - .25) * manie_cote) * Quaternion(Vector3.RIGHT, .16 * e * cos(u * .55)))
		"pieds":
			h.pose_r.y += .014 * e * absf(sin(u * 1.25))
			tourne.call("Spine1", Quaternion(Vector3.RIGHT, .07 * e))

func preparer(h: Humain, dt: float, humeur: String, dehors: float) -> void:
	var repos := 1.-smoothstep(.06,1.1,absf(h.vis))
	frisson = move_toward(frisson,repos if humeur=="froid" else 0.,dt*2.7)
	profondeur = lerpf(profondeur,smoothstep(.058,.29,dehors),1.-exp(-dt*7.))
	souffle = sin(h.t*2.16+.13*sin(h.t*.83))
	if not h.gestes.is_empty(): return
	# Les prises CMU contiennent un grand geste et un balancement du bassin.
	# Conserver leur dissymétrie, stabiliser le centre de masse entre les bottes.
	var calme := repos*(1.-assis)
	h.pose_r.x *= 1.-.86*calme
	h.pose_r.z *= 1.-.92*calme
	h.pose_r.y = lerpf(h.pose_r.y,Humain.REF-.013+.003*souffle,calme)
	for nom in ["Hips","LowerBack","Spine","Spine1","Neck1","Head"]:
		var i: int = Humain.J.find(nom)
		var en_haut: bool = nom in ["Head","Neck1"]
		var angle := (.085 + .07*frisson if en_haut else .024+.092*frisson) + .012*souffle
		var bal := .085*sin(h.t*.83) if en_haut else .015*sin(h.t*1.17)
		var tremble := frisson*(.013*sin(h.t*34.)+.008*cos(h.t*49.))*smoothstep(-.4,.74,sin(h.t*3.1))
		var r := Quaternion(Vector3.UP,bal)*Quaternion(Vector3.RIGHT,angle+tremble)
		h.pose_q[i] = h.pose_q[i].slerp(r,repos*(.86+.12*frisson))
	# Les clavicules captées entraînaient parfois une épaule jusque sous l'oreille.
	# Limiter leur déplacement avant la résolution des deux coudes.
	for nom in ["LeftShoulder","RightShoulder"]:
		var i:=Humain.J.find(nom)
		var rot:=Quaternion(Vector3.BACK,(.052*frisson+.012*souffle)*(1. if nom=="LeftShoulder" else -1.))
		h.pose_q[i]=h.pose_q[i].slerp(rot,.88*repos)
	if frisson>.01:
		var c: Dictionary=Humain.C.froid
		var f:=fposmod(h.t/c.d,1.)*float(c.n)
		var a:=int(f)
		var b: int=(a+1)%int(c.n)
		for nom in ["LeftArm","RightArm","LeftForeArm","RightForeArm","LeftHand","RightHand"]:
			var i:=Humain.J.find(nom)
			var n:=Humain.J.size()
			var r: Quaternion=c.q[a*n+i].slerp(c.q[b*n+i],f-a)
			h.pose_q[i]=h.pose_q[i].slerp(r,frisson)

func _pied(h: Humain, cote: String, but: Vector3, poids_pied: float) -> void:
	var pied := "foot_"+cote
	var rot:=h.q[h.id[pied]]
	h.deux_os("thigh_"+cote,"calf_"+cote,pied,but,Vector3.BACK)
	h.figer()
	h.tourner(pied,rot.slerp(h.sk.get_bone_global_rest(h.id[pied]).basis.get_rotation_quaternion(),poids_pied)*h.q[h.id[pied]].inverse())

func appuis(h: Humain) -> void:
	if not h.gestes.is_empty(): return
	var repose := 1.-smoothstep(.05,.76,absf(h.vis))
	for cote in ["l","r"]:
		var signe:=1. if cote=="l" else -1.
		var pied:=h.p[h.id["foot_"+cote]]
		var fixe:=Vector3(signe*.143,.119,.041*signe)
		var a:=pied.lerp(fixe,repose)
		# La phase ascendante se déduit du pied capté. Le pied porteur ne monte pas.
		if manie=="pieds": # il tape des bottes pour se réchauffer
			var coup:=maxf(0.,sin(manie_t*TAU*1.25+(0. if cote=="l" else PI)))
			a.y+=.105*pow(coup,.7)*smoothstep(0.,.2,manie_t/2.6)*(1.-smoothstep(.76,.95,manie_t/2.6))*repose
			a.z+=.02*coup*repose
		var levee:=smoothstep(.146,.227,pied.y)*profondeur*(1.-repose)
		a.y+=levee*.123
		a.z+=levee*.042
		if repose>.002 or levee>.003: _pied(h,cote,a,repose)
		if levee>.01:
			h.figer()
			h.tourner("upperarm_"+cote,Quaternion(Vector3.BACK,-signe*levee*.19))
	if frisson>.002:
		# Les paumes se frottent devant le sternum, sans incliner tout le dos.
		var centre:=h.p[h.id.spine_03]+Vector3(0.,-.025+.018*souffle,.272)
		for cote in ["l","r"]:
			var signe:=1. if cote=="l" else -1.
			var but:=centre+Vector3(.039*signe,.032*signe*sin(h.t*10.4),.019*signe)
			var poignet:=h.p[h.id["hand_"+cote]]
			var index:int=h.id["hand_"+cote]
			var initial:=h.q[index]
			h.saisir(cote,poignet.lerp(but,frisson),Vector3(0.,-.35,.92),Vector3(-.14*signe,.94,.33))
			h.figer()
			h.tourner("hand_"+cote,initial.slerp(h.q[index],frisson)*h.q[index].inverse())

func suivre(h: Humain, local: Vector3, dt: float, intensite := 1.) -> void:
	var objectif:=Vector2.ZERO
	if local.length_squared()>.01 and local.z>-.25:
		objectif.x=clampf(atan2(local.x,local.z),-1.09,1.09)
		objectif.y=clampf(-atan2(local.y-h.p[h.id.head].y-.06,maxf(.35,Vector2(local.x,local.z).length())),-.52,.67) # depuis les yeux, pas depuis les pieds
	regard=regard.lerp(objectif,1.-exp(-dt*9.))
	var oriente:=Quaternion(Vector3.UP,regard.x)*Quaternion(Vector3.RIGHT,regard.y+.013*souffle)
	h.q[h.id.neck_01]=h.q[h.id.neck_01].slerp(oriente,intensite*.38)
	h.q[h.id.head]=h.q[h.id.head].slerp(oriente,intensite)

func asseoir(h: Humain, dt: float, chaise: bool, siege: Vector3) -> void:
	assis=move_toward(assis,1. if chaise else 0.,dt*(1.46 if chaise else 1.82))
	if assis<.001: return
	if chaise: cible_siege=siege
	var u:=smoothstep(0.,1.,assis)
	var elan:=sin(PI*assis)
	var bassin:=h.p[h.id.pelvis]
	var but:=Vector3(0.,.505,-.165)+cible_siege
	var delta:=bassin.lerp(but,u)-bassin+Vector3(0.,0.,.084*elan)
	for i in range(h.id.pelvis,h.p.size()): h.p[i]+=delta
	h.figer()
	h.tourner("spine_01",Quaternion(Vector3.RIGHT,.29*elan+.047*u))
	for cote in ["l","r"]:
		var signe:=1. if cote=="l" else -1.
		var plante:=Vector3(.165*signe,.119,.25+.037*signe)+cible_siege
		_pied(h,cote,h.p[h.id["foot_"+cote]].lerp(plante,u),u)
		var genou:=h.p[h.id["calf_"+cote]]
		var paume:=genou+Vector3(0.,.084,-.116)
		h.deux_os("upperarm_"+cote,"lowerarm_"+cote,"hand_"+cote,h.p[h.id["hand_"+cote]].lerp(paume,u),Vector3(.65*signe,-.63,-.45))

func occuper(h: Humain, dt: float, souhaite: int, manche: Node3D, outil: Node3D) -> void:
	if souhaite!=action:
		poids=move_toward(poids,0.,dt*5.8)
		if poids<=.001:
			action=souhaite
			temps=0.
	if souhaite==action and action!=0: poids=move_toward(poids,1.,dt*4.2)
	temps+=dt
	var u:=smoothstep(0.,1.,poids)
	if outil: outil.visible=action==1 and u>.1
	if u<=.001: return
	var bras:=h.p[h.id.spine_03]
	var axe:=Vector3.UP
	var cible:=bras+Vector3(0.,-.125,.47)
	var ecart:=.14
	match action:
		1:
			var phase:=fposmod(temps*.82,1.)
			var levee:=smoothstep(.0,.44,phase)
			var coup:=smoothstep(.44,.62,phase)
			var retour:=smoothstep(.68,1.,phase)
			var angle:=.68-.98*levee+2.01*coup-1.03*retour
			axe=Vector3(.086,cos(angle),sin(angle)).normalized()
			cible+=Vector3(-.092,.47*(levee-coup)-.19*(coup-retour),-.145*(levee-coup))
			ecart=.08+.054*(levee-coup)
			h.figer()
			h.tourner("spine_01",Quaternion(Vector3.RIGHT,u*(.22*(coup-retour)-.08*(levee-coup))))
		2:
			var penche:=clampf(.28+.33*vert.y,.19,.54)
			h.figer()
			h.tourner("spine_01",Quaternion(Vector3.RIGHT,penche*u))
			cible+=Vector3(.073*sin(temps*5.),-.23-.18*vert.y,.049*sin(temps*7.))
		3:
			cible+=Vector3(0.,.08+.051*sin(temps*3.),.011*cos(temps*2.))
		4:
			if not is_instance_valid(manche): return
			cible=h.sk.to_local(manche.global_position)
			axe=(h.sk.global_basis.inverse()*manche.global_basis.y).normalized()
			ecart=.066
	for cote in ["l","r"]:
		var signe:=1. if cote=="l" else -1.
		var but:=cible+Vector3(.154*signe,0,0)
		var doigts:=Vector3(-signe*.43,.21,.93)
		if action==1 or action==4:
			but=cible+axe*(ecart*signe)+Vector3(.055*signe,-.018,-.033)
			doigts=Vector3(-signe*.82,-.24,.63)
		elif action==2:
			but+=Vector3(0.,.074*cos(temps*7.)*signe,.093*sin(temps*5.)*signe)
			doigts=Vector3(-signe*.21,-.78,.53)
		elif action==3:
			but+=Vector3(.046*sin(temps*2.)*signe,.022*signe,.051*cos(temps*2.)*signe)
			doigts=Vector3(-signe*.33,.91,.23)
		var depart:=h.p[h.id["hand_"+cote]]
		var initial:=h.q[h.id["hand_"+cote]]
		h.saisir(cote,depart.lerp(but,u),axe*(-signe) if action in [1,4] else Vector3.RIGHT*signe,doigts)
		h.figer()
		var index: int=h.id["hand_"+cote]
		h.tourner("hand_"+cote,initial.slerp(h.q[index],u)*h.q[index].inverse())
	if action==1 and outil:
		# Recalcul depuis les deux poignets résolus, y compris si un coude arrive en butée.
		var gauche:=h.p[h.id.hand_l]+Vector3(-.055,.018,.033)
		var droite:=h.p[h.id.hand_r]+Vector3(.055,.018,.033)
		var direction:=droite.direction_to(gauche)
		if direction.length_squared()>.8:
			outil.transform=Transform3D(Basis(Quaternion(Vector3.UP,direction)),(gauche+droite)*.5+direction*.027)
