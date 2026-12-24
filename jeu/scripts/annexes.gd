extends RefCounted
## Petites constructions du versant. Une surface par matériau, mobilier détaillé à proximité seulement.
const Lot=preload("res://scripts/architecture_lot.gd")
var g:Node3D
var terrain:Monde
var lot
var b:Dictionary
var m:Dictionary={}
var x:float
var z:float
var h:float

func mat(tex:String,teinte:String,e:=.6)->StandardMaterial3D:
	var q:=Outils.pbr(tex,e,Color(teinte)).duplicate() as StandardMaterial3D
	q.uv1_triplanar=true
	return q
func _init()->void:
	m={bois=mat("vieuxbois","b59c80"),fond=mat("parquet","ffffff",.49),pierre=mat("mur","aeaba2"),neige=mat("neige","f4f8ff"),toit=mat("vieuxbois","585658"),noir=mat("","292b2c"),fer=mat("","777774"),vin=mat("vieuxbois","b23e26"),ivoire=mat("vieuxbois","ffedbf"),vert=mat("lambris","729989",.61),terre=mat("roche","797470"),verre=mat("","547786"),lampe=mat("","ffdd95")}
	m.fer.metallic=.6
	m.verre.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.verre.albedo_color.a=.21
	m.verre.roughness=.14
	m.lampe.emission_enabled=true
	m.lampe.emission=Color("ffb454")
	m.lampe.emission_energy_multiplier=3.
func bloc(t:Vector3,o:Vector3,a:String,solide:=false,rot:=Vector3.ZERO)->void:
	lot.boite(t,o,m[a],rot)
	if solide: Outils.solide(g,t,o,rot)
func objet(n:String,o:Vector3,a:=0.,s:=1.,dist:=38.)->Node3D:
	var q:=Outils.modele(n)
	g.add_child(q)
	q.position=o
	q.rotation.y=a
	q.scale=Vector3.ONE*s
	for v in Outils.mailles(q):
		v.visibility_range_end=dist
		v.visibility_range_end_margin=3.
	return q
func lumiere(o:Vector3,r:=5.,e:=1.6)->void:
	var l:=OmniLight3D.new()
	g.add_child(l)
	l.position=o
	l.omni_range=r
	l.light_energy=e
	l.light_color=Color("ffb46e")
	l.distance_fade_enabled=true
	l.distance_fade_begin=29.
	l.distance_fade_length=8.
	b.lampes.append(l)
	var suspension:=o+Vector3.UP*.23
	var haut:float=maxf(h+.11,suspension.y+.06)
	lot.tube(suspension,Vector3(o.x,haut,o.z),.009,m.noir)
	lot.tube(o+Vector3.UP*.165,suspension,.053,m.fer)
	lot.tube(o+Vector3.UP*.095,o+Vector3.UP*.17,.118,m.noir)
	lot.tube(o+Vector3.UP*.061,o+Vector3.UP*.102,.079,m.lampe)
func inscription(texte:String,o:Vector3,taille:float)->void:
	var plaque:=Label3D.new()
	plaque.text=texte
	plaque.font_size=76
	plaque.pixel_size=taille/76.
	plaque.modulate=Color("ffe7b3")
	plaque.outline_size=3
	plaque.position=o
	plaque.visibility_range_end=64
	g.add_child(plaque)
func construire(parent:Node3D,nom:String,s:Array,monde:Monde)->Dictionary:
	terrain=monde
	lot=Lot.new()
	g=parent
	x=s[4]
	z=s[5]
	h={"station":3.1,"chapelle":4.05,"latrines":2.37,"galerie":2.52}.get(nom,2.64)
	b={points={},hauteur=0.,demi=Vector3(x,h,z),chemin=[Vector3(0,-.45,z+2.55),Vector3(0,0,z+.86),Vector3(0,0,z-.9),Vector3(0,0,0)],lampes=[]}
	bloc(Vector3(2*x,.56,2*z),Vector3(0,-.31,0),"pierre")
	bloc(Vector3(2*x,.1,2*z),Vector3(0,-.05,0),"terre" if nom=="galerie" else "fond",true)
	var rampe:=Vector3(.228,0,0)
	bloc(Vector3(1.76,.14,2.3),Vector3(0,-.30,z+1.04),"bois",true,rampe)
	for i in 10:
		bloc(Vector3(1.81,.036,.212),Vector3(.007*cos(i),-.007-.051*i,z+.052+i*.22),"fond" if i%3 else "bois",false,rampe)
	for a in [-1,1]:
		bloc(Vector3(.11,.18,2.25),Vector3(a*.858,-.34,z+1.045),"fond",false,rampe)
		if nom in ["cabane","chapelle","hangar"]:
			for t in [.32,1.75]:
				bloc(Vector3(.095,.97,.095),Vector3(a*.866,.36-t*.22,z+t),"bois")
			bloc(Vector3(.13,.085,1.77),Vector3(.866*a,.595,z+1.04),"bois",false,rampe)
			bloc(Vector3(.13,.036,1.77),Vector3(.866*a,.65,z+1.04),"neige",false,rampe)
	if nom in ["cabane","hangar","chapelle","relais"]:
		for i in 9:
			var o:=Vector3(.082*i+(-.17 if i%2 else .09),0.,z+2.17+i*.48)
			var u:=g.to_global(o)
			u.y=terrain.sol(u.x,u.z)+terrain.neige(u.x,u.z)
			var pas:=Decal.new()
			pas.texture_albedo=Outils.rond()
			pas.modulate=Color(.13,.117,.086,.62)
			pas.size=Vector3(.132,.49,.32)
			pas.cull_mask=2
			pas.distance_fade_enabled=true
			pas.distance_fade_begin=12.
			pas.distance_fade_length=6.
			g.add_child(pas)
			pas.global_position=u
			pas.rotation.y=.10+.13*sin(i*3.)
	if nom=="galerie":
		galerie()
	else:
		var pierre:=nom in ["chapelle","station","relais"]
		var ext:="pierre" if pierre else "bois"
		for a in [-1,1]:
			bloc(Vector3(.18,h,z*2),Vector3(a*x,h/2.,0),ext,true)
			for c in [-1,1]: bloc(Vector3(.25,h+.14,.25),Vector3(a*x,h/2.,c*z),"fond")
		bloc(Vector3(x*2,h,.18),Vector3(0,h/2.,-z),ext,true)
		if nom!="hangar": facade(nom,ext)
		else:
			for a in [-1,1]: bloc(Vector3(.24,h,.24),Vector3(a*2.88,h/2.,z),"bois",true)
		toiture(nom)
		match nom:
			"station": station()
			"chapelle": chapelle()
			"latrines":
				bloc(Vector3(1.9,.45,.74),Vector3(0,.225,-.65),"bois",true)
				lot.tube(Vector3(0,.45,-.58),Vector3(0,.461,-.58),.2,m.noir)
				objet("wooden_bucket_01",Vector3(.59,0,.13),.42,.7)
				b.points.cachette=Vector3(-.6,.6,0)
			"cabane":
				objet("vintage_day_bed",Vector3(-2.,0,-.28),PI/2.)
				Outils.solide(g,Vector3(.83,.56,2.),Vector3(-2,.28,-.28))
				objet("wooden_table_02",Vector3(1.67,0,-1.34))
				objet("modified_thermos",Vector3(1.9,.8,-1.3))
				objet("ammo_box",Vector3(1.48,.8,-1.28))
				objet("Rockingchair_01",Vector3(1.63,0,-.29),2.75)
				objet("hatchet",Vector3(-1.6,0,1.56),-1.)
				objet("wooden_bucket_01",Vector3(1.77,-.32,z+.64),.8,.93)
				objet("folding_wooden_stool",Vector3(-1.65,-.31,z+.66),.3)
				lumiere(Vector3(-1.18,2.06,z+.29),2.3,.51)
				objet("hanging_picture_frame_02",Vector3(-1.65,1.56,-z+.12))
				b.points.munitions=Vector3(1.48,.88,-1.28)
				b.points.lit=Vector3(-1.94,.51,-.22)
			"hangar":
				for i in 6:
					for j in 7-i/2:
						var p:=Vector3(-2.87+.28*j+.07*i,.14+.246*i,-.37)
						var f:=p+Vector3.BACK*(1.9+.08*cos(i*4+j))
						lot.tube(p+Vector3.FORWARD*1.43,f,.139,m.toit)
						lot.tube(f,f+Vector3.BACK*.008,.115,m.bois)
				Outils.solide(g,Vector3(1.9,1.37,3.55),Vector3(-2,.66,0))
				# Billot scié, sans racines sur le parquet.
				lot.tube(Vector3(1.8,0,.76),Vector3(1.8,.46,.76),.235,m.toit)
				lot.tube(Vector3(1.8,.46,.76),Vector3(1.8,.47,.76),.219,m.bois)
				objet("wooden_axe_03",Vector3(1.8,.47,.76),.22)
				objet("wooden_ladder",Vector3(2.2,0,-1.52))
				objet("wooden_crate_02",Vector3(.44,0,-1.46),1.53)
				objet("brass_pan_01",Vector3(.48,.47,-1.38),-.34)
				objet("vintage_oil_lamp",Vector3(.22,.47,-1.54),1.3,.58)
				for i in 7:
					var v:=Vector3(1.47+.083*i,.022,-.36+.112*sin(3.2*i))
					lot.tube(v,v+Vector3(.031,.01,.49+.23*sin(i)),.035,m.bois)
				b.points.buches=Vector3(-1.54,.8,1.42)
			"relais": relais()
		lumiere(Vector3(.17,minf(h-.38,2.43),.5),minf(x*2.4,6.),1.85)
	lot.finir(g,235.)
	return b

func facade(nom:String,ext:String)->void:
	var fenetre:=nom in ["cabane","station","relais"]
	var larg:=x-.72
	for a in [-1,1]:
		var cx:float=a*(x+.72)*.5
		if fenetre:
			bloc(Vector3(larg,.99,.16),Vector3(cx,.495,z),ext)
			bloc(Vector3(larg,h-2.15,.16),Vector3(cx,(h+2.15)*.5,z),ext)
			if nom!="cabane": bloc(Vector3(larg,1.16,.025),Vector3(cx,1.57,z),"verre")
			for i in 4:
				if nom!="cabane" or i in [0,3]: bloc(Vector3(.07,1.22,.19),Vector3(cx+larg*(i/3.-.5),1.57,z),"vert")
			for y in [1.,2.15]: bloc(Vector3(larg,.08,.28),Vector3(cx,y,z),"vert")
		else: bloc(Vector3(larg,h,.16),Vector3(cx,h*.5,z),ext)
		if nom=="cabane":
			Outils.solide(g,Vector3(larg,.99,.16),Vector3(cx,.495,z))
			Outils.solide(g,Vector3(larg,h-2.15,.16),Vector3(cx,(h+2.15)*.5,z))
		else: Outils.solide(g,Vector3(larg,h,.16),Vector3(cx,h*.5,z))
		bloc(Vector3(.13,2.31,.27),Vector3(a*.74,1.15,z),"fond")
	bloc(Vector3(1.5,h-2.25,.18),Vector3(0,(h+2.25)*.5,z),ext,true)
	bloc(Vector3(1.64,.15,.25),Vector3(0,2.27,z),"fond")
	var porte:=Node3D.new()
	g.add_child(porte)
	porte.position=Vector3(-.67,0,z-.11)
	var d:=Lot.new()
	for i in 9: d.boite(Vector3(.147,2.19,.069),Vector3((i+.5)*.15,1.103,0),m.vert if fenetre else m.fond)
	for y in [.34,1.89]:
		d.boite(Vector3(1.32,.15,.04),Vector3(.68,y,.044),m.bois)
		d.boite(Vector3(.33,.077,.05),Vector3(.19,y,.054),m.noir)
	d.barre(Vector3(.12,.42,.045),Vector3(1.24,1.81,.045),.1,.07,m.bois)
	d.tube(Vector3(1.18,1.,-.12),Vector3(1.18,1.,.12),.045,m.fer)
	d.finir(porte,100.)
	Outils.solide(porte,Vector3(1.34,2.2,.09),Vector3(.675,1.1,0))
	b.porte=porte
	b.points.porte=Vector3(.25,1.,z)
func toiture(nom:String)->void:
	var a:=.82 if nom=="chapelle" else .13 if nom in ["station","relais"] else .43
	var r:=x+.42
	for s in [-1,1]:
		var rot:=Vector3(0,0,-s*a)
		var c:=Vector3(s*r*.5,h+(x-r*.5)*tan(a),0)
		bloc(Vector3(r/cos(a)+.045,.18,z*2+1.),c,"toit",false,rot)
		bloc(Vector3(r/cos(a)+.03,.185,z*2+1.02),c+Vector3.UP*.175,"neige",false,rot)
		for j in [-1,1]:
			bloc(Vector3(r/cos(a)+.08,.22,.11),c+Vector3.BACK*j*(z+.5),"vin" if nom=="station" else "fond",false,rot)
		for i in 6:
			var hauteur:float=x*tan(a)*(1.-(i+.5)/6.)
			for j in [-1,1]: bloc(Vector3(x/6.+.005,hauteur,.14),Vector3(s*x*(i+.5)/6.,h+hauteur*.5,j*z),"fond")
		bloc(Vector3(.15,.16,z*2+.8),Vector3(s*(x-.18),h-.05,0),"bois")
	if nom=="chapelle":
		var y:=h+x*tan(a)
		for i in [-1,1]:
			for j in [-1,1]:
				bloc(Vector3(.15,2.5,.15),Vector3(i*.69,y+.53,z-.52+j*.62),"bois")
			bloc(Vector3(1.25,.2,1.87),Vector3(.42*i,y+2.,z-.52),"neige",false,Vector3(0,0,-i*.79))
		bloc(Vector3(1.59,.18,1.5),Vector3(0,y+.04,z-.52),"fond")
		var cloche:=CylinderMesh.new()
		cloche.top_radius=.18
		cloche.bottom_radius=.45
		cloche.height=.62
		lot.ajouter(cloche,Transform3D(Basis(),Vector3(0,y+.93,z-.52)),m.fer)
		lot.tube(Vector3(0,y+.5,z-.52),Vector3(0,y+1.73,z-.52),.06,m.noir)

func station()->void:
	bloc(Vector3(10.9,.52,.24),Vector3(0,2.77,z+.24),"vin")
	inscription("COMBE   •   CARBURANTS",Vector3(0,2.88,z+5.109),.305)
	for s in [-1,1]:
		var p:=Vector3(s*3.,-.35,z+3.45)
		bloc(Vector3(1.65,1.37,1.18),p-Vector3.UP*.55,"pierre",true)
		objet("inter_pompe",p+Vector3.UP*.135,0.,1.,84.)
		Outils.solide(g,Vector3(.82,1.89,.59),p+Vector3.UP*1.07)
		bloc(Vector3(.17,4.14,.17),Vector3(s*4.4,1.61,z+4.41),"vin",true)
		for i in 3:
			if s==1: objet("Shelf_01",Vector3(4.79,0,i*1.13-.49),-PI/2.)
			if i!=2:
				for j in 4: objet("russian_food_cans_01",Vector3(4.71,.47+j*.34,i*1.13-.65+s*.21),-PI/2.+.47*sin(i+j),1.48+.21*cos(4*i+j),17.)
	bloc(Vector3(10.73,.19,5.22),Vector3(0,3.04,z+2.48),"neige")
	bloc(Vector3(10.75,.29,5.24),Vector3(0,2.87,z+2.48),"vin")
	bloc(Vector3(6.76,3.,.14),Vector3(-1.8,1.5,-1.1),"vert",true)
	bloc(Vector3(2.,3.,.14),Vector3(4.17,1.5,-1.1),"vert",true)
	bloc(Vector3(1.74,.7,.14),Vector3(2.37,2.7,-1.1),"vert")
	bloc(Vector3(3.2,.94,.65),Vector3(-2.95,.47,.74),"fond",true)
	bloc(Vector3(3.36,.1,.79),Vector3(-2.95,.99,.74),"ivoire")
	objet("russian_food_cans_01",Vector3(-1.88,1.04,.69),.83,1.75)
	objet("folding_wooden_stool",Vector3(-2.15,0,-.14),.2)
	objet("wooden_crate_02",Vector3(-3.87,0,-2.36),1.37)
	objet("metal_jerrycan",Vector3(.12,0,-2.85))
	objet("wooden_bookshelf_worn",Vector3(-.91,0,-3.18))
	objet("hanging_picture_frame_02",Vector3(-2.51,1.63,-1.01))
	objet("vintage_grandfather_clock_01",Vector3(-4.58,0,-.66))
	objet("wooden_bookshelf_worn",Vector3(-.06,0,-.72))
	objet("modified_thermos",Vector3(-3.55,1.04,.73))
	inscription("FERMÉ",Vector3(-1.36,1.66,z+.18),.24)
	bloc(Vector3(1.05,.41,.035),Vector3(-1.36,1.66,z+.146),"vin")
	objet("book_encyclopedia_set_01",Vector3(-.27,.39,-.61),.018,.92)
	objet("russian_food_cans_01",Vector3(.18,.71,-.63),-.39,1.56)
	objet("russian_food_cans_01",Vector3(-.32,1.03,-.64),.33,1.14)
	objet("modified_thermos",Vector3(-.51,1.03,-.61),.64,.72)
	objet("wooden_crate_02",Vector3(.89,0,-.66),-.13,.79)
	objet("metal_jerrycan",Vector3(-1.28,0,-.7),.53,.81)
	for s in [-1,1]:
		var guide:=Vector3(4.95*s,-.2,9.07)
		bloc(Vector3(.092,1.47,.092),guide,"vin")
		bloc(Vector3(.098,.23,.098),guide+Vector3.UP*.52,"ivoire")
	lumiere(Vector3(-2.31,2.48,.67),3.7,1.04)
	lumiere(Vector3(1.4,2.45,-2.47),4.,1.3)
	b.points.ration=Vector3(-1.89,1.06,.7)
	b.points.cachette=Vector3(-3.62,.65,-2.01)
func chapelle()->void:
	for s in [-1,1]:
		for i in 4:
			var p:=Vector3(s*1.79,.0,i*1.34-1.42)
			var r:=Vector3(0,.095*s if i==2 else 0.,0)
			var banc:=objet("inter_painted_wooden_bench",p,PI+r.y,1.,54.)
			banc.scale.x=1.42
			Outils.solide(g,Vector3(1.66,.8,.46),p+Vector3.UP*.4,r)
		for i in 3:
			var p:=Vector3(s*(x-.18),1.85,i*2.6-2.55)
			bloc(Vector3(.19,3.76,.2),p,"bois")
			lot.barre(p+Vector3.UP*1.03,p+Vector3(-s*1.65,2.54,0),.18,.19,m.bois)
		bloc(Vector3(.16,.18,8.5),Vector3(s*2.59,3.88,0),"fond")
	objet("wooden_table_02",Vector3(.0,0,-3.36),0,1.36)
	objet("wooden_bowl_01",Vector3(-.05,1.09,-3.21))
	objet("lantern_chandelier_01",Vector3(0,2.56,-.52))
	for i in 7:
		var p:=Vector3(.42+.059*i,1.1,-3.4+.12*sin(i*4))
		lot.tube(p,p+Vector3.UP*(.1+.024*i),.024,m.ivoire)
		lot.tube(p+Vector3.UP*(.1+.024*i),p+Vector3.UP*(.13+.024*i),.009,m.lampe)
	lumiere(Vector3(.42,1.45,-3.34),2.65,.76)
	b.points.registre=Vector3(0,1.12,-3.24)
func galerie()->void:
	for s in [-1,1]:
		bloc(Vector3(.42,h,2*z),Vector3(s*x,h*.5,0),"terre",true)
		for i in 12:
			var rocher:=objet(["rock_07","rock_09","namaqualand_boulder_04"][i%3],Vector3(s*1.63,.37+.91*(i%2),4.45-1.63*floorf(i*.5)),i*.71,.71,30.)
			for maille in Outils.mailles(rocher):
				var t:=maille.get_aabb().size
				if t.x*t.y*t.z>.0001:
					maille.scale=Vector3(1.56,2.1,2.9)/t
					maille.position=-maille.get_aabb().get_center()*maille.scale
			rocher.rotation.y=PI*.032*sin(i*3.)
			rocher.rotation.z=.14*cos(i)
		bloc(Vector3(.06,.069,2*z+1.),Vector3(s*.54,.047,.46),"fer")
		for i in 6:
			var a:=Vector3(s*(x-.39),.02,z-.12-2*i)
			lot.barre(a,a+Vector3(-s*.2,2.42,0),.19,.19,m.bois)
			lot.barre(a+Vector3(0,1.62,0),a+Vector3(-s*.86,2.35,0),.136,.16,m.bois)
			if s==1: bloc(Vector3(2.87,.21,.23),Vector3(0,2.4,a.z),"bois")
		for i in 9:
			var p:=Vector3(s*(2.5+.32*sin(i*2)),.48,z-1.33*i)
			bloc(Vector3(2.05,3.65,2.45),p,"terre",false,Vector3(.18,.06*i,-s*.54))
			bloc(Vector3(2.12,.33,2.47),p+Vector3(s*.86,1.58,0),"neige",false,Vector3(.18,.06*i,-s*.54))
	bloc(Vector3(4.52,.59,2*z+.36),Vector3(0,2.74,0),"terre",true)
	bloc(Vector3(4.83,.23,2*z+.42),Vector3(0,3.09,0),"neige")
	bloc(Vector3(3.3,2.55,.29),Vector3(0,1.25,-z),"terre",true)
	for i in 22:
		var rail:=Vector3(0,.021,z+.43-.51*i)
		bloc(Vector3(1.65,.052,.161),rail,"bois",false,Vector3(0,.018*sin(i*8.),0))
		for cote in [-1,1]:
			var vis:=rail+Vector3(.624*cote,.02,0)
			lot.tube(vis,vis+Vector3.UP*.035,.024,m.fer)
	for i in 3: objet("namaqualand_boulder_04",Vector3(-.84+i*.84,0,-4.68),i*1.65,.54)
	objet("wooden_crate_02",Vector3(.76,.035,-2.85))
	objet("vintage_flashlight",Vector3(.74,.50,-2.77))
	lumiere(Vector3(.86,2.09,2.92),4.,1.28)
	lumiere(Vector3(-.94,1.88,-3.08),3.7,.74)
	b.points.fleches=Vector3(.75,.55,-2.77)
func relais()->void:
	for i in 3:
		var a:=TAU*i/3.
		var c:=Vector3(.76*sin(a),0,.76*cos(a))
		var d:=c.rotated(Vector3.UP,TAU/3.)
		lot.tube(c+Vector3.UP*2.55,c+Vector3.UP*13.4,.069,m.fer)
		for j in 8:
			var p:=c+Vector3.UP*(2.73+1.34*j)
			lot.tube(p,p+d-c+Vector3.UP*1.34,.036,m.vin if j%2 else m.ivoire)
			lot.tube(p,p+d-c,.043,m.fer)
	lot.tube(Vector3(0,12,0),Vector3(0,15,0),.056,m.noir)
	lot.tube(Vector3(0,15,0),Vector3(0,15.3,0),.137,m.lampe)
	for i in 3:
		bloc(Vector3(1.17,1.83,.52),Vector3(-1.35+i*1.38,.92,-1.57),"vert",true)
		for k in 6:
			bloc(Vector3(.99,.192,.075),Vector3(-1.35+i*1.38,.42+.23*k,-1.28),"noir")
			bloc(Vector3(.061,.04,.08),Vector3(-1.68+i*1.38,.42+.23*k,-1.236),"lampe")
	b.points.relais=Vector3(0,1.28,-1.17)
