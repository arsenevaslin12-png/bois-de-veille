extends Node3D
## Deux creux peu profonds hors des voies. La même grille sert au rendu et aux collisions.
const SOURCE:=Vector3(-119.,117.84,45.)
const LAC:=Vector3(95.,103.68,103.)
const TROU:=LAC+Vector3(-1.6,0.,.75)
const TAILLES:=[Vector2(2.62,1.85),Vector2(4.38,3.54)]
const SECTEURS:=[138,272]
var p: Partie
var bancs: Array[Dictionary]=[]
var prises: Dictionary={}
var lignes: Dictionary={}
var remontees: Dictionary={}
var entieres: Dictionary={}
var filets: Dictionary={}
var insectes:=preload("res://scripts/moucherons.gd").new()
var rendu:=0.
var reseau:=0.
var mises_a_jour:=0
var truite_mat:=ShaderMaterial.new()
var generator:=RandomNumberGenerator.new()

static func distance_bord(o: Vector2, c: Vector3, r: Vector2) -> float:
	var d:=(o-Vector2(c.x,c.z))/r
	var a:=d.angle()
	return d.length()*(1.+.077*sin(a*3.+1.2)+.052*cos(a*5.)+.026*sin(a*9.))

static func creuser(m: Monde) -> void:
	for i in 2:
		var c: Vector3=[SOURCE,LAC][i]
		var r: Vector2=TAILLES[i]
		for z in range(-28,29):
			for x in range(-28,29):
				var u:=c.x+x*.25
				var v:=c.z+z*.25
				var d:=distance_bord(Vector2(u,v),c,r)
				if d>1.47: continue
				var k:=4*((840+roundi(v*4.))*1681+840+roundi(u*4.))
				var f:=smoothstep(.83,1.19,d)
				m.couvert_sol[k]=int(float(m.couvert_sol[k])*f)
				if x%2 or z%2: continue
				var j:=(420+roundi(v*2.))*841+420+roundi(u*2.)
				var eau:=c.y-(.41 if i==0 else .58)+.044*sin(3.*u+v)+.03*cos(7.*v)
				var h:=lerpf(eau,c.y+.124,smoothstep(.51,1.045,d))
				m.H[j]=lerpf(h,m.H[j],smoothstep(1.03,1.44,d))
		for z in range(-14,15):
			for x in range(-14,15):
				var j:=(420+roundi(c.z*2.)+z)*841+420+roundi(c.x*2.)+x
				m.gradient[2*j]=m.H[j+1]-m.H[j-1]
				m.gradient[2*j+1]=m.H[j+841]-m.H[j-841]

func installer(partie: Partie) -> void:
	p=partie
	generator.seed=31402
	_vasque(0,SOURCE)
	_vasque(1,LAC)
	add_child(insectes)
	insectes.installer(p,SOURCE)
	truite_mat.shader=load("res://ombres/truite.gdshader")
	truite_mat.set_shader_parameter("robe",load("res://modeles/truite_diffuse.jpg"))
	truite_mat.set_shader_parameter("ecailles",load("res://modeles/truite_normal.jpg"))
	for index in SECTEURS:
		var q: Array=p.monde.c.ruisseau[index]
		_banc(Vector3(q[0],q[2],q[1]),index)
	_banc(TROU,-1)
	vider()

func _vasque(i: int, centre: Vector3) -> void:
	var r: Vector2=TAILLES[i]
	var eau:=MeshInstance3D.new()
	var surface:=PlaneMesh.new()
	surface.size=r*2.36
	eau.mesh=surface
	eau.position=centre
	var m:=ShaderMaterial.new()
	m.shader=load("res://ombres/vasque.gdshader")
	m.set_shader_parameter("gele",i==1)
	m.set_shader_parameter("trou",Vector2(TROU.x,TROU.z))
	m.set_shader_parameter("relief",Monde.tx("neige_n"))
	m.set_shader_parameter("dentelle",load("res://tex/croute.png"))
	m.set_shader_parameter("cristaux",load("res://tex/grains.png"))
	eau.material_override=m
	eau.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(eau)
	if i==1:
		# La glace porte les marcheurs. Une petite ouverture est visible pour le fil.
		var corps:=StaticBody3D.new()
		var col:=CollisionShape3D.new()
		var forme:=CylinderShape3D.new()
		forme.radius=3.45
		forme.height=.12
		col.shape=forme
		corps.add_child(col)
		add_child(corps)
		corps.position=centre-Vector3.UP*.064
	else:
		for a in [Vector3(-.69,.06,.24),Vector3(.72,.02,-.48),Vector3(-1.07,.08,-.66)]:
			var vapeur:=Outils.fumee(self,centre+a,1.23,1.25,18,Color(.81,.93,.97,.205))
			vapeur.visibility_range_end=53.
	for k in 41:
		var a:=k*2.39996
		var rayon:=generator.randf_range(.89,1.16)
		var o:=centre+Vector3(cos(a)*r.x,0.,sin(a)*r.y)*rayon
		o.y=p.monde.sol(o.x,o.z)
		var herbe:=i==0 and k%3==0
		var nom: String="grass_medium_02" if herbe else ["rock_moss_set_01","namaqualand_stones_01","rock_07","rock_09"][k%4]
		var source:=Outils.modele(nom)
		var n:=MeshInstance3D.new()
		n.mesh=Outils.mailles(source)[0].mesh
		source.free()
		add_child(n)
		var mailles:=Outils.mailles(n)
		var boite:=mailles[0].mesh.get_aabb()
		var taille:=generator.randf_range(.21,.71) if not herbe else generator.randf_range(.33,.64)
		var e:=taille/boite.size[boite.size.max_axis_index()]
		n.scale=Vector3.ONE*e
		n.rotation.y=a
		n.position=o-n.basis*Vector3(boite.get_center().x,boite.position.y+boite.size.y*(.04 if herbe else .29),boite.get_center().z)
		Outils.habiller(n,.14 if i==0 else .64,herbe,Color(.73,.61,.41) if herbe else Color(.65,.72,.69))
		for maille in mailles: maille.visibility_range_end=47.

func _banc(c: Vector3, indice: int) -> void:
	var poissons: Array=[]
	for i in 7:
		var n:=Outils.modele("truite")
		add_child(n)
		n.scale=Vector3.ONE*generator.randf_range(.163,.251)
		var m:=Outils.mailles(n)[0]
		m.material_override=truite_mat
		m.visibility_range_end=23.
		poissons.append({n=n,m=m,phase=generator.randf()*TAU})
	bancs.append({pos=c,indice=indice,poissons=poissons,fuite=0.,sens=1.,saut=-1.,prochain=generator.randf_range(19.,69.),stock=7,retour=0.,ombre=Vector3.INF})

func vider() -> void:
	for id in remontees.keys(): _ranger(id)
	for id in lignes: lignes[id].racine.queue_free()
	lignes.clear()
	prises.clear()
	entieres.clear()
	filets.clear()
	insectes.vider()
	for b in bancs:
		b.stock=7
		b.retour=0.
		b.fuite=0.
		b.saut=-1.
		for f in b.poissons: f.n.hide()

func position_nage(b: Dictionary, u: float, v: float) -> Vector3:
	if b.indice<0: return LAC+Vector3(u*1.12,-.22,v*1.28)
	var lit: Array=p.monde.c.ruisseau
	var i:=floori(u)+int(b.indice)
	var a: Array=lit[i]
	var c: Array=lit[i+1]
	var debut:=Vector3(a[0],a[2],a[1])
	var fin:=Vector3(c[0],c[2],c[1])
	var o:=debut.lerp(fin,u-floorf(u))+(fin-debut).cross(Vector3.UP).normalized()*v*.53
	o.y-=.162
	return o

func _nage(b: Dictionary,dt: float) -> void:
	var t:=p.vivants.horloge
	var vue:=p.moi.position.distance_squared_to(b.pos)<24.*24.
	if p.hote():
		b.fuite=maxf(0.,b.fuite-dt)
		if b.saut>=0.:
			b.saut+=dt
			if b.saut>.69: b.saut=-1.
		if t>b.prochain and b.indice>=0 and b.fuite<=0.:
			b.saut=0.
			b.prochain=t+randf_range(39.,92.)
		if b.stock<7 and b.retour<=t:
			b.stock+=1
			b.retour=t+64.
		for j: Joueur in p.joueurs.values():
			if not j.vivant(): continue
			var distance:=j.position.distance_to(b.pos)
			if distance>4.5: continue
			var ombre: Vector3=j.position+p.ciel.soleil.global_basis.z*(-1.45)
			if (distance<1.46 or (ombre.distance_to(b.pos)<2.16 and p.ciel.nuit()<.65) or (distance<3.8 and j.court)) and j.position.distance_to(b.ombre)>.65:
				b.fuite=3.6
				b.ombre=j.position
				b.sens=signf((position_nage(b,1.,0.)-position_nage(b,-1.,0.)).dot(b.pos-j.position))
				if b.sens==0.: b.sens=1.
			elif distance>3.9: b.ombre=Vector3.INF
	var peur:=smoothstep(0.,3.6,b.fuite)
	for i in b.poissons.size():
		var f: Dictionary=b.poissons[i]
		var n: Node3D=f.n
		var dans_le_champ:=n.visible
		n.visible=vue and i<b.stock
		if not n.visible: continue
		var u: float=sin(t*.54+.32*i)*.79+(i-3)*.338
		u=lerpf(u,b.sens*2.63+float(i-3)*.124,peur)
		var v: float=sin(t*1.02+i*2.4)*.36+float(i%3-1)*.54
		var o:=position_nage(b,u,v)
		o.y+=.023*sin(2.4*t+i)
		if i==0 and b.saut>=0.: o.y+=.65*sin(PI*b.saut/.69)
		var ecart:=o-n.position
		# La mise en place instantanée est réservée à l’entrée dans le champ.
		# Chaque truite garde sa vitesse propre lors du départ du banc.
		if not dans_le_champ: n.position=o
		else:
			var cible:=n.position.lerp(o,1.-exp(-dt*(13. if peur>.05 else 6.)))
			n.position=n.position.move_toward(cible,dt*(3.46+.198*i))
		if ecart.length_squared()>.000001:
			n.rotation.y=rotate_toward(n.rotation.y,atan2(ecart.x,ecart.z),dt*(4.9+5.*peur))
			n.rotation.x=lerpf(n.rotation.x,clampf(-atan2(ecart.y,.16),-.61,.61),minf(dt*7.,1.))
		f.phase+=dt*(7.6+peur*18.)
		f.m.set_instance_shader_parameter("battement",f.phase)

func actualiser(dt: float) -> void:
	for id in remontees.keys(): _remonter(id,dt)
	insectes.actualiser(dt)
	rendu+=dt
	if rendu<.031: return
	var pas:=rendu
	rendu=0.
	for b in bancs: _nage(b,pas)
	if p.hote():
		for id in prises.keys():
			var j: Joueur=p.joueurs.get(id)
			var a: Dictionary=prises[id]
			if not j or not j.vivant() or j.position.distance_to(a.depart)>1.16 or p.vivants.horloge>a.fin:
				_diffuser(id,-1,"fini")
			elif not a.touche and p.vivants.horloge>=a.t:
				if bancs[a.banc].stock<=0: _diffuser(id,-1,"fini")
				else: _diffuser(id,a.banc,"touche")
		reseau-=pas
		if p.en_ligne() and reseau<=0.:
			reseau=.16
			var lot: Array=[]
			for b in bancs: lot.append([b.fuite,b.sens,b.saut,b.stock])
			_bancs.rpc(lot,p.vivants.horloge)
	for id in lignes:
		if p.joueurs.has(id): _ligne(id)

@rpc("authority","unreliable_ordered")
func _bancs(lot: Array, t: float) -> void:
	mises_a_jour+=1
	p.vivants.horloge=t
	for i in lot.size():
		bancs[i].fuite=lot[i][0]
		bancs[i].sens=lot[i][1]
		bancs[i].saut=lot[i][2]
		bancs[i].stock=lot[i][3]

func actions(j: Joueur, aj: Callable) -> void:
	if prises.has(j.id):
		var a: Dictionary=prises[j.id]
		if a.touche: aj.call(j.position,1.,"Ferrer","ferrer",[],.12)
		return
	if entieres.get(j.id,0)>0:
		aj.call(j.position,1.,"Vider la truite","vider_truite",[],1.65)
		return
	for i in bancs.size():
		if bancs[i].stock>0: aj.call(bancs[i].pos,4.35,"Pêcher sous la glace" if i==2 else "Lancer la ligne","pecher",[i],.52)
	if filets.get(j.id,0)>0:
		for f in p.lieux.foyers:
			if f.feu>0.: aj.call(f.pos,2.9,"Cuire la truite","cuire_truite",[],3.1)

func demander(k: String, a: Array, j: Joueur) -> void:
	if not p.hote() or not j.vivant(): return
	var id:=j.id
	match k:
		"pecher":
			if prises.has(id) or a.size()!=1 or a[0] is not int or a[0]<0 or a[0]>=bancs.size(): return
			var b: Dictionary=bancs[a[0]]
			if j.position.distance_to(b.pos)>4.95 or b.stock<=0 or entieres.get(id,0)>0: return
			_diffuser(id,a[0],"lancer")
		"ferrer":
			if not prises.has(id): return
			var l: Dictionary=prises[id]
			var b: Dictionary=bancs[l.banc]
			if l.touche and p.vivants.horloge<=l.fin and j.position.distance_to(l.depart)<1.16 and b.stock>0:
				if b.stock==7: b.retour=p.vivants.horloge+64.
				b.stock-=1
				_diffuser(id,l.banc,"prise")
			else: _diffuser(id,-1,"fini")
		"vider_truite":
			if entieres.get(id,0)>0: _diffuser(id,-1,"vider")
		"cuire_truite":
			if filets.get(id,0)>0 and p.pres_du_feu(j.position,3.1): _diffuser(id,-1,"cuire")

func _diffuser(id: int, i: int, action: String) -> void:
	_etat(id,i,action)
	if p.en_ligne(): _etat.rpc(id,i,action)

@rpc("authority","reliable")
func _etat(id: int, i: int, action: String) -> void:
	var j: Joueur=p.joueurs.get(id)
	if action in ["fini","prise"]:
		if prises.has(id): prises.erase(id)
		if lignes.has(id):
			var l: Dictionary=lignes[id]
			lignes.erase(id)
			if action=="prise" and j:
				var n:=Outils.modele("truite")
				l.racine.add_child(n)
				n.scale=Vector3.ONE*.225
				l.bas_de_ligne=_brin(l.racine,.00145,.218,l.brin.material_override)
				l.poisson=n
				l.maille=Outils.mailles(n)[0]
				l.maille.material_override=truite_mat
				l.temps=0.
				l.source=l.bouchon.position
				remontees[id]=l
				_remonter(id,0.)
			else: l.racine.queue_free()
		if j and j.local and not remontees.has(id): j.armes.visible=true
	if not j: return
	match action:
		"lancer":
			_ranger(id)
			var t:=p.vivants.horloge+randf_range(3.2,7.8)+float(bancs[i].fuite)
			prises[id]={banc=i,depart=j.position,t=t,fin=t+2.25,touche=false}
			_canne(j)
		"touche":
			if not prises.has(id): return
			prises[id].touche=true
			Sons.jouer("bois",bancs[i].pos,-4.,1.63,13.)
		"prise":
			entieres[id]=int(entieres.get(id,0))+1
			Sons.jouer("plouf",bancs[i].pos,-1.,1.,16.)
		"vider":
			_ranger(id)
			entieres[id]-=1
			filets[id]=int(filets.get(id,0))+1
			Sons.jouer("tranche",j.position,-8.,1.,9.)
		"cuire":
			j.cuite+=int(filets[id])
			filets[id]=0
			Sons.jouer("feu",j.position,-9.,1.4,11.)

func _brin(g: Node3D, r: float, haut: float, mat: Material) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	var m:=CylinderMesh.new()
	m.radial_segments=12
	m.top_radius=r*.79
	m.bottom_radius=r
	m.height=haut
	n.mesh=m
	n.material_override=mat
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(n)
	return n

func _canne(j: Joueur) -> void:
	var g:=Node3D.new()
	add_child(g)
	var manche:=Node3D.new()
	g.add_child(manche)
	var bois:=Outils.pbr("vieuxbois",2.,Color(.72,.46,.24))
	var fil:=Outils.pbr("",1.,Color(.78,.83,.76),.35)
	var noir:=Outils.pbr("",1.,Color(.07,.084,.085),.25)
	_brin(manche,.022,.34,bois).position.y=.016
	for i in 7:
		var rayon:=.012-.00132*i
		_brin(manche,rayon,.204,noir).position.y=.27+i*.2
		_brin(manche,rayon+.0012,.018,bois).position.y=.353+i*.2
	var moulin:=_brin(manche,.054,.041,noir)
	moulin.rotation.z=PI*.5
	moulin.position=Vector3(0.,.096,.062)
	if j.local:
		j.armes.visible=false
		var main:=j.armes.main(false)
		manche.add_child(main)
		main.tenir("lampe",Vector3(0.,.0,0.),Vector3.UP,Vector3(-.2,0.,-1.),Vector3(.35,-.6,.7))
	var bouchon:=_brin(g,.023,.137,Outils.pbr("",1.,Color(1.,.165,.028),.23))
	var blanc:=_brin(g,.024,.044,fil)
	blanc.position.y=.008
	blanc.reparent(bouchon,false)
	var brin:=_brin(g,.0019,1.,fil)
	lignes[j.id]={racine=g,manche=manche,brin=brin,bouchon=bouchon}
	_ligne(j.id)

func _ligne(id: int) -> void:
	var j: Joueur=p.joueurs[id]
	var l: Dictionary=lignes[id]
	var a: Dictionary=prises[id]
	var pose: Transform3D=j.cam.global_transform if j.local else j.tete.global_transform
	var base:=pose*Vector3(.252,-.258,-.428)
	var t:=p.vivants.horloge
	var eau: Vector3=bancs[a.banc].pos
	var tire:=sin(t*23.) if a.touche else .12*sin(t*3.)
	var extremite:=base+(pose.basis*Vector3(.083,.24+tire*.073,-1.55)).normalized()*1.57
	var bouchon:=eau+Vector3(.085*tire,.047-.076*tire-(.034 if a.touche else 0.),.031*sin(t*4.)+(.114*sin(t*11.) if a.touche else 0.))
	_placer(l,base,extremite,bouchon)

# La décision de l'hôte est acquise. Le fil reste tendu jusqu'à la main.
func _remonter(id: int,dt: float) -> void:
	var j: Joueur=p.joueurs.get(id)
	var l: Dictionary=remontees[id]
	l.temps+=dt
	var t: float=l.temps
	if t>=2.12 or not j or not j.vivant():
		_ranger(id)
		return
	var pose: Transform3D=j.cam.global_transform if j.local else j.tete.global_transform
	var fin:=smoothstep(1.59,2.12,t)
	var traction:=smoothstep(0.,.26,t)
	var base:=pose*Vector3(.252,-.258+.054*traction-.34*fin,-.428)
	var extremite:=base+(pose.basis*Vector3(.083,.24+.69*traction-.68*fin,-1.55)).normalized()*1.57
	var u:=smoothstep(0.,.86,t)
	var cible:=pose*Vector3(-.09+.062*sin(t*7.),.265-.86*fin+.036*sin(t*10.),-1.08+.39*fin)
	var bouchon: Vector3=l.source.lerp(cible,u)+Vector3.UP*(.33*sin(u*PI))
	_placer(l,base,extremite,bouchon)
	var n: Node3D=l.poisson
	var museau:=Vector3(.65+.25*sin(14.*t),.86,.21*cos(t*9.)).normalized()
	n.basis=pose.basis*Basis(Quaternion(Vector3.BACK,museau))*Basis(Vector3.BACK,1.58+.45*sin(t*17.)+t*.9).scaled_local(Vector3.ONE*.225)
	var fil: Vector3=(Vector3.DOWN+pose.basis.x*(.18*sin(t*8.))).normalized()
	l.bas_de_ligne.position=bouchon+fil*.109
	l.bas_de_ligne.basis=Basis(Quaternion(Vector3.UP,-fil))
	n.position=bouchon+fil*.218-pose.basis*museau*.181
	l.maille.set_instance_shader_parameter("battement",t*25.)

func _ranger(id: int) -> void:
	if not remontees.has(id): return
	remontees[id].racine.queue_free()
	remontees.erase(id)
	var j: Joueur=p.joueurs.get(id)
	if j and j.local: j.armes.visible=true

func _placer(l: Dictionary,base: Vector3,extremite: Vector3,bouchon: Vector3) -> void:
	l.bouchon.position=bouchon
	l.manche.position=base
	l.manche.basis=Basis(Quaternion(Vector3.UP,(extremite-base).normalized()))
	l.brin.position=(extremite+bouchon)*.5
	l.brin.basis=Basis(Quaternion(Vector3.UP,(bouchon-extremite).normalized())).scaled_local(Vector3(1.,extremite.distance_to(bouchon),1.))
