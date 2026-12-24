def rep(f,*q):
    t=open(f,encoding='utf8',newline='').read(); nl='\r\n' if '\r\n' in t else '\n'; t=t.replace('\r\n','\n')
    for a,b in q: assert t.count(a)==1,(f,a[:90],t.count(a)); t=t.replace(a,b)
    open(f,'w',encoding='utf8',newline='').write(t.replace('\n',nl))
rep('jeu/project.godot',('courant_air={\n"type": "vec2",\n"value": Vector2(1, 0)\n}','courant_air={\n"type": "vec2",\n"value": Vector2(1, 0)\n}\nrafale={\n"type": "vec4",\n"value": Vector4(1, 0, -1000000, 0)\n}'))
rep('jeu/ombres/arbre.gdshader',("global uniform vec2 courant_air;\n","global uniform vec2 courant_air;\nglobal uniform vec4 rafale; // direction, position du front, force\n"),
("float r=vent*(.5+.5*sin(TIME*.31+o.x*.02+o.z*.013));","float fr=dot(o.xz,rafale.xy)-rafale.z;float ra=rafale.w*smoothstep(7.,-3.,fr)*exp(min(0.,fr)/19.);float r=vent*(.5+.5*sin(TIME*.31+o.x*.02+o.z*.013))+ra*1.7;"),
("*r*h*h*.00045*souple;","*r*h*h*.00045*souple;dv.xz+=rafale.xy*ra*(.62+.38*cos(fr*.42+h21(o.xz)*2.))*h*h*.0019*souple;dv.y-=ra*h*h*.00035*souple;"),
("		dv.xz+=courant_air*(flexion+.064*souplesse*vent*souple);\n","		dv.xz+=courant_air*(flexion+.064*souplesse*vent*souple)+rafale.xy*ra*souplesse*(.20+.07*sin(TIME*7.+w.x*2.+w.y*3.));\n"))
rep('jeu/scripts/partie.gd',("	grottes.installer(self)\n","	grottes.installer(self)\n	foret = preload(\"res://scripts/foret_vivante.gd\").new()\n	foret.name = \"ForetVivante\"\n	add_child(foret)\n	foret.installer(self)\n"),
("	grottes.actualiser(dt)\n","	grottes.actualiser(dt)\n	foret.actualiser(dt)\n"),("var grottes: Grottes\n","var grottes: Grottes\nvar foret\n"))
# ---- humains : inertie, regards, souffle court
rep('jeu/scripts/mouvement_exterieur.gd',("var cible_siege := Vector3.ZERO\n","""var cible_siege := Vector3.ZERO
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
"""))
rep('jeu/scripts/humain.gd',("	if not interne: exterieur.preparer(self,dt,humeur,epaisseur)\n","	if not interne:\n		exterieur.preparer(self,dt,humeur,epaisseur)\n		if gestes.is_empty(): exterieur.inertie(self,dt)\n"))
# ---- animaux : ils se couchent dans les virages, plongent au freinage, fument dans le froid, et l'alerte se propage
rep('jeu/scripts/bete.gd',("var dernier_repas:=-INF\n","var dernier_repas:=-INF\nvar sursaut:={}\nvar buee:=2.\nvar elan:=Vector2.ZERO\nvar elan_v:=Vector2.ZERO\nvar ancien_v:=0.\n"),
("			b.danger(source,urgence)\n			if urgence and b.etat==\"fuit\":\n","""			var loin:=global_position.distance_to(b.global_position)
			if urgence and loin>3. and b.etat not in ["fuit","charge"]:
				# L'alerte court dans la harde : une tête se lève, puis la suivante, puis tout part.
				b.sursaut={t=.10+loin*.030+.16*absf(sin(b.phase*3.)),source=source,but=b.global_position+(but-global_position).normalized().rotated(Vector3.UP,.18*sin(b.phase))*65.,fin=t+.38*cos(b.phase)}
				b.danger(source,false)
				continue
			b.danger(source,urgence)
			if urgence and b.etat=="fuit":
"""),
("		modele.rotation.z=lerpf(modele.rotation.z,posture.roulis if proche else 0.,lissage)\n","""		var acc:=clampf((v-ancien_v)/maxf(dt,.001),-14.,14.)
		ancien_v=v
		var veut:=Vector2(-acc*.010,-posture.foulee.virage*v*.022)
		elan_v+=((veut.clamp(Vector2(-.13,-.27),Vector2(.13,.27))-elan)*95.-elan_v*12.)*minf(dt,.034)
		elan+=elan_v*minf(dt,.034)
		modele.rotation.x+=elan.x*lissage*3.*.33
		modele.rotation.z=lerpf(modele.rotation.z,(posture.roulis if proche else 0.)+elan.y,lissage)
		buee-=dt
		if buee<0.:
			buee=randf_range(.7,1.1) if v>4. else randf_range(2.6,5.)
			if proche and espece!="lievre" and partie.lieux.dedans(partie.moi.global_position)=="": _souffler()
"""),
("func toucher(f: float, d: Vector3, ou: Vector3) -> void: # hôte\n","""func _souffler() -> void:
	var i:int=posture.foulee.tete
	if i<0: return
	var o:=sk.global_transform*sk.get_bone_global_pose(i).origin
	var devant:=global_basis.z.normalized()
	Effets.nuage(partie,o+devant*(.10+S.l*.10),.10+.05*float(S.l),Color(.84,.89,.95,.05),devant*.5+Vector3.UP*.12,4)

func toucher(f: float, d: Vector3, ou: Vector3) -> void: # hôte
"""))
t=open('jeu/scripts/bete.gd',encoding='utf8',newline='').read(); nl='\r\n' if '\r\n' in t else '\n'; a='func penser(dt: float) -> void:'+nl; assert t.count(a)==1
t=t.replace(a,a+nl.join(['	if not sursaut.is_empty():','		sursaut.t-=dt','		if sursaut.t<=0.:','			var s:=sursaut','			sursaut={}','			danger(s.source,true)','			if etat=="fuit":','				but=s.but','				t=s.fin',''])); open('jeu/scripts/bete.gd','w',encoding='utf8',newline='').write(t); print('ok')
