extends Node3D
## Les emplacements, les piles de bois et les consommations sont validés par l'hôte.
var p: Partie
var m: Monde
var piles := {}
var prochain := 0
var ouvrages := []
var dotation := 0
var apercu: Node3D
var gabarit: StandardMaterial3D
var type_plan := ""
var hache: Node3D
var coup := -1
var emprise := BoxShape3D.new()
var foyer := BoxShape3D.new()
var generation := 0
var en_chute := {}

func installer(partie: Partie) -> void:
	p = partie
	m = p.monde
	dotation = p.lieux.foyers.size()
	emprise.size = Vector3(2.6,2.,2.34)
	foyer.size = Vector3(.94,.82,.94)
	gabarit = StandardMaterial3D.new()
	gabarit.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gabarit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func vider() -> void:
	generation += 1
	p.lieux.foyers.resize(dotation)
	p.lieux.abris.clear()
	m.retendre()
	for v in get_children():
		remove_child(v)
		v.queue_free()
	ouvrages.clear()
	piles.clear()
	en_chute.clear()
	prochain = 0
	apercu = null
	hache = null
	type_plan = ""
	coup = -1

func base(i: int) -> Vector3:
	return Vector3(m.A[i*6], m.A[i*6+1], m.A[i*6+2])

func jeune(j: Joueur) -> int:
	var o := j.global_position
	var cle := Vector2i(floori(o.x/8.), floori(o.z/8.))
	var k := -1
	var proche := 2.45
	for a in range(-1,2):
		for b in range(-1,2):
			for i in m.cases.get(cle+Vector2i(a,b), []):
				if int(m.A[6*i+5]) not in [4,5,6] or m.coupes.has(i): continue
				var v := base(i)-o
				if absf(v.y) > 1.5: continue
				v.y = 0.
				if v.length() >= proche or v.normalized().dot(-j.basis.z) < .82: continue
				if not m.passage(o, base(i), .02): continue
				proche = v.length()
				k = i
	return k

func action(j: Joueur) -> Dictionary:
	if j.rondins > 0:
		var plan := proposition(j, j.plan)
		if j.local: montrer(plan)
		if not plan.ok: return {}
		return {k="batir", a=[j.plan], d=3. if j.plan=="abri" else 1.7, tx="Monter l’abri  ·  2 rondins" if j.plan=="abri" else "Faire un feu  ·  1 rondin"}
	if j.porte != "": return {}
	for n in piles:
		var v: Vector3 = piles[n].objet.position-j.global_position
		if v.length() < 2.6 and (v.length() < 1.1 or -j.basis.z.dot(v.normalized()) > .24):
			return {k="bois",a=[n],d=.65,tx="Porter le bois"}
	var i := jeune(j)
	if i >= 0: return {k="couper",a=[i],d=2.7,tx="Abattre le sapin"}
	return {}

func proposition(j: Joueur, mode: String) -> Dictionary:
	var abri := mode=="abri"
	var r := 1.6 if abri else .65
	var o := j.global_position-j.basis.z*(2.85 if abri else 2.12)
	o.y = m.sol(o.x,o.z)
	var t := Transform3D(j.basis, o)
	var plan := {ok=false, t=t, mode=mode}
	if j.rondins < (2 if abri else 1): return plan
	if absf(j.position.y-o.y)>1.3 or not p.lieux.libre(o.x,o.z,r): return plan
	var v := m.voie(o.x,o.z)
	if absf(v.x)<2.65+r or v.y<.57+r or v.z<.3+r: return plan
	if m.interdit(o.x,o.z,r) or not m.passage(j.position, o, .08): return plan
	for arbre in p.troncs(o,r+.6):
		if Vector2(o.x-arbre.x,o.z-arbre.y).length()<r+arbre.z: return plan
	for q in ouvrages:
		if o.distance_to(q.pos) < q.r+r+.2: return plan
	for autre in p.joueurs.values():
		if autre != j and o.distance_to(autre.position) < r+.52: return plan
	var haut := o.y
	var bas := o.y
	for x in [-1,0,1]:
		for z in [-1,0,1]:
			var coin: Vector3 = t * Vector3(x*(1.29 if abri else .43),0,z*(1.15 if abri else .43))
			var sol := m.sol(coin.x,coin.z)
			if m.interdit(coin.x,coin.z,.12) or m.voie(coin.x,coin.z).z < .15: return plan
			haut = maxf(haut, sol + m.neige(coin.x,coin.z)*.84)
			bas = minf(bas,sol)
	if haut-bas > (.85 if abri else .38): return plan
	t.origin.y = haut+.02 if abri else o.y+m.neige(o.x,o.z)*.8
	if abri:
		var pied := t * Vector3(0,0,2.29)
		if t.origin.y-m.sol(pied.x,pied.z) > 1.03: return plan
		if not p.troncs(t*Vector3(0,0,1.58),.89).is_empty(): return plan
	plan.t = t
	# Les souches et les blocs isolés du décor ont aussi une collision physique.
	var controle := PhysicsShapeQueryParameters3D.new()
	controle.shape = emprise if abri else foyer
	controle.transform = Transform3D(t.basis,t.origin+Vector3.UP*(1.12 if abri else .61))
	controle.collision_mask = 1
	if not get_world_3d().direct_space_state.intersect_shape(controle,1).is_empty(): return plan
	plan.ok = true
	return plan

func demande(k: String, a: Array, j: Joueur) -> void:
	var x = a[0] if not a.is_empty() else null
	if k == "couper" and x is int and x >= 0 and not j.rondins and j.porte=="" and jeune(j)==x:
		var o := base(x)
		var d := -j.basis.z
		var b := o+d*1.1
		b.y = m.sol(b.x,b.z)+m.neige(b.x,b.z)*.66
		if absf(b.y-o.y)>.6 or not m.passage(o,b,.14): b = o + Vector3.UP*m.neige(o.x,o.z)*.7
		p.bruit(o,34.)
		p.rpc_tous("_bucher",["couper",j.id,x,3,b,j.rotation.y,prochain])
	elif k=="bois" and x is int and piles.has(x) and not j.rondins and j.porte=="":
		if j.position.distance_to(piles[x].objet.position) < 2.9:
			p.rpc_tous("_bucher",["bois",j.id,x,piles[x].n,Vector3.ZERO,0.,0])
	elif k=="deposer" and j.rondins: deposer(j)
	elif k=="batir" and x in ["abri","feu"]:
		var plan := proposition(j,x)
		if plan.ok:
			p.rpc_tous("_bucher",[x,j.id,0,j.rondins-(2 if x=="abri" else 1),plan.t.origin,j.rotation.y,0])

func deposer(j: Joueur) -> void:
	if not p.hote() or j.rondins<=0: return
	var o := j.position-j.basis.z*.95
	if not m.passage(j.position,o,.12) or absf(m.sol(o.x,o.z)-j.position.y)>.88: o = j.position
	o.y = maxf(j.position.y-.28,m.sol(o.x,o.z)+m.neige(o.x,o.z)*.72)
	p.rpc_tous("_bucher",["deposer",j.id,0,j.rondins,o,j.rotation.y,prochain])

func appliquer(k: String, qui: int, i: int, n: int, o: Vector3, cap: float, lot: int) -> void:
	var j: Joueur = p.joueurs.get(qui)
	if k in ["couper","deposer"]:
		prochain = maxi(prochain,lot+1)
		if k=="couper":
			en_chute[lot] = [n,o,cap]
			tomber(i,cap)
			var session := generation
			await get_tree().create_timer(1.48).timeout
			if session!=generation or not m.coupes.has(i) or m.coupes[i].lot != lot or not p.en_jeu: return
			en_chute.erase(lot)
		elif j: charger(j,0)
		_empiler(lot,n,o,cap)
	elif k=="bois" and piles.has(i) and j:
		piles[i].objet.queue_free()
		piles.erase(i)
		charger(j,n)
	else:
		var g := Node3D.new()
		g.transform = Transform3D(Basis(Vector3.UP,cap),o)
		add_child(g)
		ouvrages.append({pos=o,r=1.6 if k=="abri" else .65,mode=k,cap=cap})
		if k=="abri":
			monter(g)
			p.lieux.abris.append(g)
		else:
			atre(g)
		if qui != 0: Sons.jouer("choc_tronc",o,-3.,.9)
		if j: charger(j,n)

func _empiler(lot: int, n: int, o: Vector3, cap: float) -> void:
	var obj := paquet(n)
	add_child(obj)
	obj.position = o + Vector3.UP*.10
	obj.rotation.y = cap
	piles[lot] = {objet=obj,n=n}

# L'état sur disque ne contient ni nœud, ni identifiant réseau. Si le tronc
# est encore en train de tomber à l'aube, on reprend après sa chute.
func sauver() -> Dictionary:
	var tas := en_chute.duplicate(true)
	for id in piles:
		var obj: Node3D = piles[id].objet
		tas[id] = [piles[id].n,obj.position-Vector3.UP*.10,obj.rotation.y]
	return {tas=tas,prochain=prochain,coupes=m.coupes.keys(),ouvrages=ouvrages.duplicate(true),
		feux=p.lieux.foyers.map(func(f): return f.feu)}

func restaurer(d: Dictionary) -> void:
	vider()
	prochain = d.prochain
	for i in d.coupes:
		if i<0 or i*6+5>=m.A.size() or m.coupes.has(i): continue
		m.abattre(i,-1)
		_souche(i)
	for lot in d.tas:
		var a: Array = d.tas[lot]
		_empiler(lot,a[0],a[1],a[2])
	for o in d.ouvrages: appliquer(o.mode,0,0,0,o.pos,o.cap,0)
	for i in mini(d.feux.size(),p.lieux.foyers.size()):
		var f: Dictionary = p.lieux.foyers[i]
		f.feu = maxf(0.,d.feux[i])
		f.noeud.visible = f.feu>0.

func tomber(i: int, cap: float) -> void:
	var o := base(i)
	var arbre := MeshInstance3D.new()
	arbre.mesh = m.mailles[int(m.A[i*6+5])][0]
	add_child(arbre)
	var b := Basis(Vector3.UP,m.A[i*6+4]).scaled(Vector3.ONE*m.A[i*6+3])
	arbre.transform = Transform3D(b,o)
	m.abattre(i,prochain-1)
	var axe := Vector3.LEFT.rotated(Vector3.UP,cap)
	var final := b.rotated(axe,1.52)
	var t := arbre.create_tween()
	t.tween_property(arbre,"basis",final,1.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): Sons.jouer("choc_tronc",o,2.,.6,70.); Sons.jouer("choc_mou",o,0.,.55,40.))
	t.tween_callback(func(): p.neige.kick(o+Vector3.UP*.4, Vector3.UP*1.7,24))
	t.tween_property(arbre,"scale",Vector3.ONE*.002,.19)
	t.tween_callback(arbre.queue_free)
	_souche(i)

func _souche(i:int) -> void:
	var souche := Node3D.new()
	add_child(souche)
	souche.position = base(i)
	rondin(souche,Vector3(0,-.24,0),Vector3(0,.35,0),maxf(.11,m.rayon(i)*1.12))

func rondin(g: Node3D, a: Vector3, b: Vector3, r: float, simple := false) -> MeshInstance3D:
	var longueur := a.distance_to(b)
	var obj := MeshInstance3D.new()
	var forme := CylinderMesh.new()
	forme.radial_segments = 12
	forme.rings = 0
	forme.height = longueur
	forme.top_radius = r*.92
	forme.bottom_radius = r
	obj.mesh = forme
	obj.material_override = gabarit if simple else Outils.pbr("ecorce",1.,Color(.73,.65,.56))
	obj.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	obj.position = (a+b)*.5
	g.add_child(obj)
	if simple:
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return obj
	for fin in [-1,1]:
		var coupe := MeshInstance3D.new()
		var disque := CylinderMesh.new()
		disque.radial_segments = 12
		disque.rings = 0
		disque.top_radius = r*(.82 if fin>0 else .90)
		disque.bottom_radius = disque.top_radius
		disque.height = .006
		coupe.mesh = disque
		coupe.material_override = Outils.pbr("planches",.48,Color(.94,.77,.56))
		coupe.position.y = longueur*fin*.5
		obj.add_child(coupe)
	return obj

func paquet(n: int) -> Node3D:
	var obj := Node3D.new()
	for i in n:
		var b := Vector3((i-.5)*.165 if i<2 else 0.,.135 if i==2 else 0.,0.)
		rondin(obj,b+Vector3(-.01,0,-.8+.06*i),b+Vector3(.013,0,.7-.026*i),.08)
	return obj

func charger(j: Joueur, n: int) -> void:
	if j.fagot:
		j.fagot.queue_free()
		j.fagot = null
	j.rondins = n
	j.plan = "abri" if n>1 else "feu"
	if j.local:
		j.tire = false
		j.vise = false
		j.armes.visible = n==0
		j.armes.visee = 0.
		j.armes.tend = 0.
		if apercu: apercu.visible = false
	if n==0: return
	j.fagot = paquet(n)
	if j.local:
		j.cam.add_child(j.fagot)
		j.fagot.position = Vector3(.35,-.34,-.6)
		j.fagot.rotation = Vector3(.08,-.14,-.3)
		var main := j.armes.main(false)
		j.fagot.add_child(main)
		main.tenir("pompe",Vector3(-.12,-.06,.06),Vector3.FORWARD,Vector3(-1,.2,0),Vector3(.45,-.55,.7))
		for a in Outils.mailles(j.fagot): a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		j.add_child(j.fagot)
		j.fagot.rotation.y = PI*.5
		j.fagot.position = Vector3(0,1.08,-.45)

func montrer(plan: Dictionary) -> void:
	if type_plan!=plan.mode:
		type_plan = plan.mode
		if apercu: apercu.queue_free()
		apercu = Node3D.new()
		add_child(apercu)
		if type_plan=="abri": monter(apercu,true)
		else: atre(apercu,true)
	apercu.visible = true
	apercu.transform = plan.t
	gabarit.albedo_color = Color(.6,.95,.77,.44) if plan.ok else Color(.95,.22,.11,.45)

func monter(g: Node3D, simple := false) -> void:
	# Faîtage face au joueur, pan de toit jusqu’au sol, deux flancs et entrée de plain-pied.
	for x in [-1.17,1.17]:
		for z in [-.8,.78]:
			rondin(g,Vector3(x,-.86,z),Vector3(x,1.33 if z<0. else 2.57,z),.088,simple)
		rondin(g,Vector3(x,.90,-1.27),Vector3(x,2.69,1.),.084,simple)
		if not simple:
			for i in 6:
				rondin(g,Vector3(x,.04+i*.139,-1.),Vector3(x,.04+i*.139,.79-i*.036),.077)
			Outils.solide(g,Vector3(.18,.95,1.86),Vector3(x,.4,-.1))
			Outils.solide(g,Vector3(.17,2.25,.17),Vector3(x,1.07,.78))
	for i in 9:
		rondin(g,Vector3(-1.27,.02+i*.142,-.93),Vector3(1.27,.02+i*.142,-.93),.079,simple)
	rondin(g,Vector3(-1.37,2.47,.78),Vector3(1.37,2.47,.78),.102,simple)
	if simple: return
	for i in 16:
		var z := -1.32+i*.158
		var h := 1.01+i*.124
		var d := sin(i*14.)*.07
		rondin(g,Vector3(-1.41+d,h,z),Vector3(1.4+d,h+.015,z),.105)
	var paillasse := Outils.pbr("vieuxbois",1.,Color(.70,.62,.54))
	var couverture := Outils.pbr("laine",2.,Color(.42,.43,.31))
	for i in 13:
		Outils.boite(g,Vector3(.169,.092,1.78),Vector3(-1.056+.176*i,-.023,-.105),paillasse)
	Outils.boite(g,Vector3(1.73,.045,.65),Vector3(-.06,.051,-.41),couverture)
	rondin(g,Vector3(-.80,.145,-.73),Vector3(.81,.145,-.73),.1).material_override = couverture
	Outils.solide(g,Vector3(2.42,1.37,.18),Vector3(0,.49,-.93))
	Outils.solide(g,Vector3(2.26,.11,1.78),Vector3(0,-.03,-.105))
	Outils.solide(g,Vector3(2.74,.11,2.95),Vector3(0,1.93,-.13),Vector3(-.665,0,0))
	# Courte rampe, en particulier sur les emplacements inclinés.
	var pied := g.to_global(Vector3(0,0,2.29))
	var chute := maxf(.14,g.position.y-m.sol(pied.x,pied.z)+.14)
	var pente := atan2(chute,1.57)
	var longueur := Vector2(1.57,chute).length()
	var rampe := Outils.boite(g,Vector3(1.92,.082,longueur),Vector3(0,.026-chute*.5,1.505),paillasse,true)
	rampe.rotation.x = pente
	for i in 4:
		Outils.boite(rampe,Vector3(1.9,.014,.042),Vector3(0,.044,longueur*(.30-i*.20)),paillasse)

func atre(g: Node3D, simple := false) -> void:
	for i in 5:
		var o := Vector3(.33,0,0).rotated(Vector3.UP,i*TAU/5.)
		rondin(g,o,Vector3(0,.29,0)-o*.19,.067,simple)
	if simple: return
	var couronne := Outils.modele("stone_fire_pit")
	g.add_child(couronne)
	couronne.scale = Vector3.ONE*.77
	couronne.position.y = .12
	p.lieux.foyer(g,Vector3(0,.19,0),.75,1.)

func _process(_dt: float) -> void:
	if not p or not p.en_jeu or not p.moi: return
	var j := p.moi
	if apercu and (not j.rondins or not j.vivant() or not j.bouge): apercu.visible = false
	if j.fagot: j.fagot.position.y = -.34+.013*sin(j.corps.ph*TAU)*minf(j.vitesse_sol(),1.)
	var abat: bool = j.vivant() and j.action.get("k","")=="couper" and j.progres>0.
	if not abat:
		if hache and hache.visible:
			hache.visible = false
			j.armes.visible = j.rondins==0
		coup = -1
		return
	if not hache:
		hache = Node3D.new()
		j.cam.add_child(hache)
		var fer := Outils.modele("wooden_axe_03")
		hache.add_child(fer)
		fer.rotation.y = PI
		fer.position.y = .12
		var main := j.armes.main(false)
		hache.add_child(main)
		main.tenir("arc",Vector3(0,-.02,0),Vector3.UP,Vector3(-.3,0,-1),Vector3(.35,-.55,.75))
		main.name = "Poigne"
		for a in Outils.mailles(hache): a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	j.armes.visible = false
	hache.visible = true
	var phase := fposmod(j.progres*3.,1.)
	var elan := smoothstep(.29,.57,phase)*(1.-smoothstep(.66,1.,phase))
	hache.rotation = Vector3(-.3-elan*.92,.28+elan*.32,-.69+elan*1.25)
	hache.position = Vector3(.37-.15*elan,-.26+.04*elan,-.41-.19*elan)
	if phase>.55 and coup!=floori(j.progres*3.):
		coup = floori(j.progres*3.)
		Sons.jouer("hache",base(j.action.a[0]),-1.,1.,60.)
		j.plonge_de(.26)
