from ed import ed
ed('scripts/mouvement_exterieur.gd',
('var sursaut := 0.\n','''var sursaut := 0.
# Chacun marche à sa façon : largeur du roulis, buste, tête, épaule plus basse.
var style := [randf_range(.55, 1.5), randf_range(-.035, .07), randf_range(-.05, .06), randf_range(-.05, .05), randf_range(.6, 1.4)]
# Petites manies de quelqu'un qui attend dans le froid.
const MANIES := {epaules = 1.7, pieds = 2.6, derriere = 3.1, etire = 3.4, poids = 4.2, nuque = 2.4}
var manie := ""
var manie_t := 0.
var manie_attente := randf_range(3., 9.)
var manie_cote := 1.
'''),
('func preparer(h: Humain,','''func _style(h: Humain, dt: float) -> void:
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

func preparer(h: Humain,'''),
('''		var levee:=smoothstep(.146''','''		if manie=="pieds": # il tape des bottes pour se réchauffer
			var coup:=maxf(0.,sin(manie_t*TAU*1.25+(0. if cote=="l" else PI)))
			a.y+=.105*pow(coup,.7)*smoothstep(0.,.2,manie_t/2.6)*(1.-smoothstep(.76,.95,manie_t/2.6))*repose
			a.z+=.02*coup*repose
		var levee:=smoothstep(.146'''),
)
ed('scripts/humain.gd',('		if gestes.is_empty(): exterieur.inertie(self,dt)\n','		if gestes.is_empty():\n			exterieur.inertie(self,dt)\n			exterieur._style(self,dt)\n'))
ed('scripts/bete.gd',
('	rotation.y=rotate_toward(rotation.y,a,dt*k)\n','''	# Elle prend son virage, puis le rend : jamais de rotation à vitesse fixe.
	if dt>.05: rotation.y=rotate_toward(rotation.y,a,dt*k)
	else:
		volte=move_toward(volte,clampf(delta*6.,-k,k),dt*(16. if vit>3. else 9.))
		rotation.y+=clampf(volte*dt,-absf(delta)-.002,absf(delta)+.002)
		volte_n=2
'''),
('func bouger(dt: float) -> void:\n	if mort or repos: return\n','func bouger(dt: float) -> void:\n	if mort or repos: return\n	volte_n-=1\n	if volte_n<0: volte=move_toward(volte,.0,dt*12.)\n'),
('var elan:=Vector2.ZERO\n','var elan:=Vector2.ZERO\nvar volte:=.0\nvar volte_n:=0\n'))
ed('scripts/foulee.gd',
('var suite:=[ "flair","gratte","secoue","lèche","renâcle","écoute","tire" ]','var suite:=[ "flair","gratte","frissonne","lèche","derrière","secoue","renâcle","étire","écoute","tire" ]'),
('		"écoute":\n			_tourner(cou','''		"frissonne":
			# Un frisson court sous le poil, des épaules à la croupe.
			var f:=a*pow(maxf(.0,sin(u*2.6)),2.)
			_tourner(dos,Vector3.BACK,.026*f*sin(b.partie.t_jeu*63.))
			_tourner(cou,Vector3.BACK,.034*f*sin(b.partie.t_jeu*71.+1.))
			_tourner(queue,Vector3.UP,.30*f*sin(b.partie.t_jeu*34.))
			for i in 2: _tourner(oreilles[i],Vector3.UP,.22*f*sin(b.partie.t_jeu*41.+i*2.))
		"derrière":
			var cote:=1. if (b.rang+dernier_creneau)%2==0 else -1.
			_tourner(dos,Vector3.UP,cote*a*.16)
			_tourner(cou,Vector3.UP,cote*a*.74)
			_tourner(tete,Vector3.UP,cote*a*(.42+.10*sin(u*1.3)))
			for i in 2: _tourner(oreilles[i],Vector3.RIGHT,-.24*a)
		"étire":
			_tourner(dos,Vector3.RIGHT,.075*a)
			_tourner(cou,Vector3.RIGHT,.34*a)
			_tourner(tete,Vector3.RIGHT,-(.30+.04*sin(u*5.))*a)
			_tourner(machoire,Vector3.RIGHT,.24*a*smoothstep(.25,.6,part_action))
		"écoute":
			_tourner(cou'''))
