extends RefCounted
## Chaque position est exprimée dans le repère du plancher, en mètres.
const Lot = preload("res://scripts/architecture_lot.gd")
var p: Partie
var g: Node3D
var piece := ""
var h := 0.
var nombre := {}
var ouvertures := []
var compteur := 0.
var detail := {}
var decors := {}
var rang := 0

func installer(partie: Partie) -> void:
	p=partie
	for nom in ["meules","tour","poste","station","chapelle","galerie","cabane","scierie","col","abandon","relais","hangar"]:
		piece=nom
		h=12.8 if nom=="tour" else 0.
		g=p.lieux.L[nom].noeud
		nombre[nom]=0
		decors[nom]=[]
		rang=0
		_amenager()
		_finitions()
		_photos()
		actualiser(1.)

func _photos() -> void:
	# Tirages mats sur la feuillure des cadres. Les deux photos viennent de la vallée.
	var i:=0
	for cadre in g.find_children("*","Node3D",true,false):
		if not cadre.scene_file_path.ends_with("/hanging_picture_frame_02.glb"): continue
		var tirage:=MeshInstance3D.new()
		var photo:=QuadMesh.new()
		photo.size=Vector2(.604,.353)
		var papier:=StandardMaterial3D.new()
		var gare:=i%2==0 and piece!="poste"
		var chemin:="res://tex/souvenir_gare.png"
		papier.albedo_texture=load(chemin if gare and ResourceLoader.exists(chemin) else "res://tex/hiver_du_col.png")
		papier.roughness=.94
		papier.albedo_color=Color(1.48,1.31,1.16)
		papier.emission_enabled=true
		papier.emission_texture=papier.albedo_texture
		papier.emission=Color(.205,.202,.193)
		papier.cull_mode=BaseMaterial3D.CULL_DISABLED
		photo.material=papier
		tirage.mesh=photo
		tirage.position=Vector3(.001,-.03,.014)
		tirage.visibility_range_end=23.
		tirage.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cadre.add_child(tirage)
		i+=1

func _point(u: String, o: Vector3, n: Node3D=null) -> void:
	rang+=1
	p.quotidien.point("%s/%s/%02d"%[piece,u,rang],u,g.to_global(o+Vector3.UP*h),n)

func _objet(nom: String,x: float,y: float,z: float,a:=0.,s:=1.,usage:="",dist:=17.) -> Node3D:
	var q:=Outils.modele(nom)
	q.position=Vector3(x,h+y,z)
	q.rotation.y=a
	q.scale=Vector3.ONE*s
	if nom=="inter_handsaw_wood":
		q.rotate_object_local(Vector3.BACK,PI/2.)
		q.position+=Vector3(.083,.021,0.).rotated(Vector3.UP,a)*s
	if nom=="inter_adjustable_wrench":
		q.rotate_object_local(Vector3.RIGHT,PI/2.)
		q.position+=Vector3(0.,.016,-.127).rotated(Vector3.UP,a)*s
	g.add_child(q)
	nombre[piece]+=1
	decors[piece].append(q)
	for m in Outils.mailles(q):
		m.visibility_range_end=dist
		m.visibility_range_end_margin=1.5
		m.lod_bias=.72
		if dist<14.: m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nom=="inter_veste" or nom=="inter_duvet":
			for i in m.mesh.get_surface_count():
				var tissu:=Outils.pbr("laine",2.4,Color("58473d") if nom=="inter_veste" else Color("8d4430"),.98,.61).duplicate() as StandardMaterial3D
				if i==1: tissu.albedo_color=Color("dfd0a5") if nom=="inter_duvet" else Color("8c7657")
				elif piece=="tour": tissu.albedo_color=Color("53635d") if nom=="inter_veste" else Color("466466")
				tissu.uv1_triplanar=true
				m.set_surface_override_material(i,tissu)
	if nom=="inter_rubber_boots":
		_contact(Vector3(x,y+.008,z),.47,.38)
	if usage!="": _point(usage,Vector3(x,y+(.33 if usage in ["siege","coffre"] else .1),z),q)
	return q

func actualiser(dt: float) -> void:
	compteur-=dt
	if compteur>0.: return
	compteur=.22
	var jour:=1.-p.ciel.nuit()
	for q in ouvertures:
		var lumiere: SpotLight3D=q[0]
		lumiere.light_energy=q[1]*(.08+.92*jour)
		lumiere.visible=p.moi!=null and p.moi.global_position.distance_squared_to(lumiere.global_position)<324.
		if q[2]: q[2].emitting=lumiere.visible and jour>.15

func _amenager() -> void:
	match piece:
		"meules":
			_point("lit",Vector3(3.75,.54,-6.7))
			_point("siege",Vector3(-3.55,.47,-3.1))
			_point("siege",Vector3(-.75,.49,-4.75))
			_point("siege",Vector3(.45,.49,-3.1))
			_point("table",Vector3(-.14,1.,-3.89))
			_point("coffre",Vector3(.71,.81,-7.21))
			_point("etabli",Vector3(2.62,.92,-3.41))
			_point("sechoir",Vector3(-.57,1.76,-7.14))
			_objet("inter_veste",1.14,.86,-2.39,-PI*.5,1.,"linge",25.)
			_objet("inter_corde",1.19,1.19,-3.68,-PI*.5,1.,"corde")
			_objet("inter_rubber_boots",-.92,0,-.55,.6)
			_objet("inter_duvet",3.75,.486,-6.54,0.,1., "",27.).scale.x=.92
			_objet("inter_throw_pillows_01",3.76,.48,-7.37,.1,.79)
			_objet("inter_vintage_electric_kettle",3.94,.917,-3.5,-.4)
			_objet("inter_wooden_cutting_board",-.14,1.004,-4.13,-.04,.89)
			_objet("inter_food_apple_01",-.16,1.042,-4.12,-.72,.92,"ration")
			_objet("inter_carved_wooden_plate",.321,1.002,-3.85)
			_objet("inter_wooden_spoon",-.26,1.002,-3.68,-.46,.79)
			_chalet()
		"tour":
			_point("siege",Vector3(.93,.46,-1.37))
			_point("coffre",Vector3(2.4,.43,.09))
			_objet("inter_duvet",-2.34,.596,.59,PI,.87,"",27.)
			_tour()
		"poste":
			_point("siege",Vector3(-1.78,.44,-1.99))
			_point("siege",Vector3(-3.55,.46,1.12))
			_point("table",Vector3(-1.94,.74,2.1))
			_objet("inter_vintage_telephone_wall_clock",-1.02,1.3,-2.89)
			_objet("inter_binder_notebook",-1.961,.81,-.95,.11)
			_poste()
		"station": _station()
		"cabane": _cabane()
		"chapelle": _chapelle()
		"galerie": _mine()
		"col","scierie","abandon": _maison()
		"hangar","relais": _dependances()

func _poser(liste: Array) -> void:
	for q in liste: Callable(self,"_objet").callv(q)

func _jour(o: Vector3, vers: Vector3, energie: float, poussiere:=true) -> void:
	var l:=SpotLight3D.new()
	g.add_child(l)
	l.position=o+Vector3.UP*h
	l.look_at(g.to_global(vers+Vector3.UP*h),Vector3.UP)
	l.spot_range=6.4
	l.spot_angle=43.
	l.spot_angle_attenuation=.95
	l.light_color=Color("dfecff")
	l.light_volumetric_fog_energy=.34
	l.shadow_enabled=false
	l.distance_fade_enabled=true
	l.distance_fade_begin=12.
	l.distance_fade_length=6.
	var grains: GPUParticles3D
	if poussiere:
		grains=GPUParticles3D.new()
		grains.amount=95
		grains.lifetime=11.
		grains.preprocess=3.
		grains.local_coords=true
		var m:=ParticleProcessMaterial.new()
		m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents=Vector3(.68,.42,1.12)
		m.gravity=Vector3(0,-.004,0)
		m.initial_velocity_max=.044
		m.direction=Vector3(.35,.8,.03)
		m.spread=95.
		m.scale_min=.31
		m.scale_max=1.22
		grains.process_material=m
		var plan:=QuadMesh.new()
		plan.size=Vector2(.009,.009)
		var mat:=StandardMaterial3D.new()
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture=Outils.rond()
		mat.albedo_color=Color(1.,.92,.74,.46)
		plan.material=mat
		grains.draw_pass_1=plan
		grains.position=Vector3(0,0,-1.34)
		grains.visibility_range_end=9.
		l.add_child(grains)
	ouvertures.append([l,energie,grains])

func _plinthes(x: float,z: float,centre:=0.) -> void:
	var lot:=Lot.new()
	var bois:=Outils.pbr("vieuxbois",.52,Color(.62,.55,.49)).duplicate() as StandardMaterial3D
	bois.uv1_triplanar=true
	for s in [-1,1]:
		for niveau in [.073,.151]:
			var larg:=.047 if niveau<.1 else .061
			var haut:=.14 if niveau<.1 else .025
			lot.boite(Vector3(larg,haut,z*2.),Vector3(s*x,h+niveau,centre),bois)
			lot.boite(Vector3(x-.83,haut,larg),Vector3(s*(x+.83)*.5,h+niveau,centre+z),bois)
			if s==1: lot.boite(Vector3(x*2.,haut,larg),Vector3(0,h+niveau,centre-z),bois)
	lot.finir(g,27.,false)

func _calendrier(o: Vector3,a:=0.) -> void:
	var support:=Node3D.new()
	g.add_child(support)
	support.position=o+Vector3.UP*h
	support.rotation.y=a
	support.rotation.z=.026
	var carton:=Outils.pbr("",1.,Color("ddd4b5"))
	var couleur:=StandardMaterial3D.new()
	couleur.albedo_texture=load("res://tex/hiver_du_col.png")
	couleur.albedo_color=Color(1.45,1.32,1.17)
	for i in 2:
		var feuille:=QuadMesh.new()
		feuille.size=Vector2(.436,.547) if i==0 else Vector2(.411,.231)
		feuille.material=carton if i==0 else couleur
		var image:=MeshInstance3D.new()
		image.mesh=feuille
		image.position=Vector3(0,.141 if i else 0.,.002*i)
		image.visibility_range_end=17.
		support.add_child(image)
	var texte:=Label3D.new()
	texte.text="D É C E M B R E\n 1    2    3    4    5    6    7\n 8    9   10   11   12   13   14\n15   16   17   18   19   20   21\n22   23   24   25   26   27   28\n29   30   31"
	texte.font_size=32
	texte.pixel_size=.00105
	texte.outline_size=0
	texte.modulate=Color("622f23")
	texte.shaded=true
	texte.position=Vector3(0,-.122,.004)
	texte.visibility_range_end=9.
	support.add_child(texte)
	nombre[piece]+=1

func _passage(x: float,z: float,a: float) -> void:
	# Traces mates interrompues aux endroits où les semelles tournent.
	for i in 8:
		var trace:=Decal.new()
		trace.texture_albedo=Outils.rond()
		trace.modulate=Color(.13,.095,.058,.24+.11*sin(i))
		trace.position=Vector3(x,h+.013,z)+Vector3((.12 if i%2 else -.12)+.02*sin(i),0,-i*.214).rotated(Vector3.UP,a)
		trace.rotation.y=a+.21*cos(i*2.7)
		trace.size=Vector3(.169+.04*cos(i),.094,.32+.04*sin(i))
		trace.distance_fade_enabled=true
		trace.distance_fade_begin=6.
		trace.distance_fade_length=5.
		g.add_child(trace)

## Du vrai bois fendu, rangé contre le mur, et trois quartiers prêts pour le poêle.
func _buches(x: float,z: float,a: float,large:=.92) -> void:
	var v:=Node3D.new()
	var pile:=Outils.modele("buches_rangees")
	pile.scale=Vector3.ONE*large
	v.add_child(pile)
	var dessus:=Outils.modele("buches_rangees")
	dessus.scale=Vector3(-.93,.9,.98)*large
	dessus.position.y=.37*large
	v.add_child(dessus)
	var vrac:=Outils.modele("buches_vrac")
	vrac.position=Vector3(.06,.70*large,.02)
	vrac.rotation=Vector3(0,.5+x,0)
	vrac.scale=Vector3.ONE*.78
	v.add_child(vrac)
	v.position=Vector3(x,h,z)
	v.rotation.y=a
	g.add_child(v)
	for m in Outils.mailles(v):
		m.visibility_range_end=26.
	Outils.solide(g,Vector3(.96,.74,.42)*large,Vector3(x,h+.36*large,z),Vector3(0,a,0))
	nombre[piece]+=1
	_point("bois",Vector3(x,.46,z),v)

func _lampe(x: float,y: float,z: float,echelle:=.61) -> void:
	_objet("vintage_oil_lamp",x,y,z,.37,echelle)
	_point("lampe",Vector3(x,y+.28,z))

func _cuisine(x: float,y: float,z: float) -> void:
	_objet("inter_carved_wooden_plate",x,y,z,.9,.86)
	_objet("inter_wooden_spoon",x+.18,y,z,.29,.8)
	_objet("inter_food_apple_01",x-.014,y+.026,z,.34,.84,"ration")

func _garde_manger(o: Vector3,n: int,pas:=.177) -> void:
	for i in n:
		_objet("russian_food_cans_01",o.x+i*pas,o.y,o.z+.021*cos(i*3.1),-.16+.25*sin(i*7.),1.09,"ration",11.)

func _chalet() -> void:
	_plinthes(4.296,3.8,-4.)
	_jour(Vector3(-4.18,1.71,-2.27),Vector3(-.84,.53,-4.24),3.7)
	_jour(Vector3(-2.72,1.74,-7.77),Vector3(-1.85,.3,-5.11),3.3,false)
	_jour(Vector3(4.13,1.58,-1.98),Vector3(2.36,.71,-3.25),3.5)
	_jour(Vector3(2.9,1.71,-7.74),Vector3(2.38,.26,-5.21),3.4)
	_passage(-.06,-.37,.11)
	_calendrier(Vector3(1.065,1.57,-7.76))
	_buches(-.4,-7.29,0.)
	_point("lampe",Vector3(.95,1.42,-7.5))
	_point("siege",Vector3(-2.9,.45,-6.2))
	_point("coffre",Vector3(4.,.39,-1.))
	_point("lit",Vector3(3.2,.53,-4.56))
	_poser([
		["inter_alarm_clock_01",.19,1.186,-7.34,-.16],
		["inter_vintage_telephone_wall_clock",-.57,1.24,-7.69],
		["inter_throw_pillows_01",-3.59,.48,-2.48,1.21,.86],
		["inter_throw_pillows_01",-3.59,.48,-3.84,1.9,.75],
		["inter_vintage_suitcase",-2.28,0,-.45,.26,.88,"coffre",25.],
		["inter_wooden_broom",-1.37,0,-.37,-2.87,.96],
		["inter_carved_wooden_plate",-.6,1.002,-3.62,.08,.75],
		["inter_binder_notebook",.34,1.002,-4.197,.05,.79],
		["inter_food_apple_01",-.44,1.052,-3.936,-1.2,.8,"ration"],
		["inter_metal_toolbox",4.01,.455,-.74,.19,.95,"coffre"],
		["inter_adjustable_wrench",4.01,.456,-1.13,1.24],
		["inter_wooden_spoon",2.32,.917,-3.45,-1.28,.78],
		["inter_wooden_cutting_board",3.182,.915,-3.537,.13,.83],
		["inter_food_apple_01",3.23,.95,-3.51,.35,.93,"ration"],
		["wooden_bowl_01",2.04,1.8,-3.77,.67,.68],
		["modified_thermos",2.39,1.8,-3.79,.16,.9],
		["inter_carved_wooden_plate",3.61,1.8,-3.8,.14,.77],
		["inter_carved_wooden_plate",3.61,1.823,-3.8,-.14,.77],
		["inter_vintage_suitcase",2.09,0,-7.32,.23,.86,"coffre"],
		["inter_rubber_boots",1.94,.008,-6.85,-.37],
		["inter_veste",2.91,1.02,-4.21,PI,.96,"linge",24.],
		["inter_duvet",3.44,.572,-4.537,-PI*.5,.82,"",21.],
		["inter_throw_pillows_01",2.67,.506,-4.58,-1.69,.75],
		["folding_wooden_stool",2.92,0,-7.36,.11,1.,"siege"],
		["inter_alarm_clock_01",2.9,.451,-7.36,.16,.89],
		["inter_corde",1.55,1.02,-6.12,PI*.5,1.,"corde"],
		["book_encyclopedia_set_01",-4.1,.396,-.467,PI,.83],
		["book_encyclopedia_set_01",-3.73,.687,-.52,PI,.78],
		["book_encyclopedia_set_01",-3.59,1.159,-.53,PI,.83]])
	_garde_manger(Vector3(1.94,1.44,-3.8),5)
	_garde_manger(Vector3(2.83,1.8,-3.81),3)
	var fil:=Lot.new()
	fil.tube(Vector3(-1.05,1.83,-7.14),Vector3(-.57,1.76,-7.14),.006,Outils.pbr("pin",1.))
	fil.tube(Vector3(-.57,1.76,-7.14),Vector3(-.09,1.83,-7.14),.006,Outils.pbr("pin",1.))
	for x in [-1.05,-.09]: fil.tube(Vector3(x,1.83,-7.14),Vector3(x,2.61,-7.14),.005,Outils.pbr("pin",1.))
	fil.finir(g,13.,false)

func _tour() -> void:
	_plinthes(2.72,2.72)
	_jour(Vector3(-2.58,2.03,-1.28),Vector3(-.6,.54,-1.89),2.3)
	_jour(Vector3(2.57,1.92,.73),Vector3(1.,.31,-.27),1.9,false)
	_point("lampe",Vector3(1.076,1.12,-2.38),p.veille.sites.tour.lampes[-2])
	_point("table",Vector3(-1.91,.854,-2.14))
	_buches(1.14,2.43,PI)
	_passage(.13,2.45,.113)
	_poser([
		["inter_throw_pillows_01",-2.35,.49,1.46,2.83,.77],
		["inter_rubber_boots",-1.57,.004,1.61,.91,.986],
		["inter_binder_notebook",-1.6,.843,-2.515,-.09,.92],
		["inter_alarm_clock_01",-2.345,.843,-2.178,.55,.88],
		["inter_wooden_spoon",-1.339,.842,-2.17,-.37,.67],
		["inter_carved_wooden_plate",-1.063,.842,-2.135,0.,.75],
		["inter_food_apple_01",-1.099,.87,-2.116,1.,.82,"ration"],
		["inter_metal_toolbox",1.871,0.,-2.27,.12,1.,"coffre"],
		["inter_vintage_suitcase",-1.53,.01,-2.317,.026,.81,"coffre"],
		["inter_vintage_electric_kettle",2.412,.841,-2.34,.38,.8],
		["inter_adjustable_wrench",2.254,.845,-2.101,1.31],
		["inter_veste",-1.174,.82,2.624,PI,.93,"linge",23.],
		["inter_corde",-1.857,1.038,2.669,PI,1.,"corde"],
		["inter_wooden_broom",2.543,.0,-1.25,-1.62,.93],
		["metal_jerrycan",2.43,.0,-.97,.23,.87],
		["inter_wooden_cutting_board",2.397,.419,-.144,PI/2.,.84],
		["inter_food_apple_01",2.391,.455,-.125,.78,.85,"ration"],
		["inter_food_apple_01",2.355,.455,-.218,-.88,.75,"ration"],
		["vintage_flashlight",1.312,.846,-2.086,.86,.81,"pile"],
		["inter_industrial_wall_lamp",-2.665,1.68,2.695,PI,.79],
		["wooden_bowl_01",2.39,.421,.48,.06,.7],
		["inter_binder_notebook",.616,.813,-1.879,1.47,.62],
		["book_encyclopedia_set_01",-.839,.008,-2.38,.21,.84],
		["wicker_basket_01",-2.389,.0,-.725,.46,.88,"coffre"],
		["inter_wooden_spoon",2.34,.419,.103,.38,.61],
		["inter_rubber_boots",1.355,0.,-2.143,-.06,.92]])
	_calendrier(Vector3(-1.996,.555,-2.739))

func _poste() -> void:
	_plinthes(4.077,2.982)
	_jour(Vector3(-3.99,1.74,.1),Vector3(-1.59,.55,-1.25),4.3)
	_jour(Vector3(2.67,1.68,2.93),Vector3(1.13,.37,1.09),3.8)
	_jour(Vector3(-2.41,1.73,2.92),Vector3(-1.36,.22,.21),2.8,false)
	_point("lampe",Vector3(-2.615,1.06,-1.1),p.veille.sites.poste.lampes[-3])
	_point("etabli",Vector3(3.76,.83,-.849))
	_calendrier(Vector3(-2.672,1.63,-2.975))
	_passage(.06,2.67,.39)
	_poser([
		["inter_alarm_clock_01",-1.08,.813,-1.216,-.33,.88],
		["inter_adjustable_wrench",-2.606,.812,-.647,1.33],
		["inter_metal_toolbox",3.773,.799,-1.15,-1.76,1.,"coffre"],
		["wooden_table_02",3.74,0.,-.77,-PI*.5,1.,"",36.],
		["inter_handsaw_wood",3.744,.805,-.565,.067,.83],
		["inter_adjustable_wrench",3.517,.805,-.639,.18,.89],
		["inter_wooden_broom",3.891,0.,.466,-1.39],
		["inter_veste",1.231,.879,2.792,PI,1.06,"linge",24.],
		["inter_veste",1.99,.804,2.81,PI,.91,"linge",24.],
		["inter_corde",3.475,1.04,1.456,PI,1.,"corde"],
		["inter_rubber_boots",1.099,.004,2.508,2.84],
		["inter_throw_pillows_01",-3.571,.479,1.775,1.31,.86],
		["inter_vintage_suitcase",-3.65,0.,2.452,2.8,.91,"coffre"],
		["inter_vintage_electric_kettle",-1.584,.729,2.356,2.55,.707],
		["wooden_crate_02",.966,.01,-2.569,PI*.5,.89,"coffre"],
		["inter_metal_toolbox",.821,.421,-2.605,-.12,.88,"coffre"],
		["vintage_flashlight",1.243,.42,-2.488,.41,1.,"pile"],
		["metal_jerrycan",2.319,0.,-1.6,-.26,.91],
		["inter_binder_notebook",-1.278,.906,-.76,-.07,.82],
		["inter_industrial_wall_lamp",1.331,1.838,-2.886],
		["inter_food_apple_01",-1.676,.846,-1.139,1.329,.83,"ration"],
		["inter_wooden_spoon",-1.528,.808,-1.14,.16,.79],
		["inter_corde",-3.801,1.12,-1.51,1.56,1.,"corde"],
		["inter_rubber_boots",-2.878,0.,1.832,-1.29],
		["wicker_basket_01",-3.484,0.,-.263,.92,.79,"coffre"],
		["inter_vintage_suitcase",2.762,2.23,2.047,-.2,.72],
		["inter_vintage_radio_transceiver",-3.47,2.05,-2.579,.052,.74]])
	Outils.solide(g,Vector3(.67,.79,1.12),Vector3(3.74,.395,-.77))
	_garde_manger(Vector3(-2.378,.73,2.38),2)

func _station() -> void:
	_jour(Vector3(-2.64,1.81,3.418),Vector3(-2.84,.67,.46),4.3)
	_jour(Vector3(2.74,1.78,3.378),Vector3(3.53,.84,.12),3.84,false)
	_passage(.18,3.33,.19)
	_calendrier(Vector3(-3.48,1.53,-.985))
	_point("siege",Vector3(-2.15,.42,-.14))
	_point("table",Vector3(-3.12,1.05,.94))
	_point("coffre",Vector3(-3.88,.45,-2.36))
	_poser([
		["inter_metal_toolbox",-4.135,1.044,.747,-.072,.99,"coffre"],
		["inter_binder_notebook",-2.248,1.046,.66,.06,.92],
		["inter_adjustable_wrench",-3.775,1.043,.934,1.42],
		["inter_vintage_telephone_wall_clock",-1.692,1.26,-.926],
		["inter_vintage_suitcase",-4.68,.0,-2.99,.37,.98,"coffre"],
		["inter_rubber_boots",-3.822,.006,-.456,-.72],
		["inter_veste",-4.374,.93,-.861,.08,1.,"linge"],
		["inter_wooden_broom",-.777,0.,-.705,.09],
		["inter_corde",1.12,1.28,-.899,0.,1.,"corde"],
		["inter_industrial_wall_lamp",.888,1.941,-.947],
		["wooden_table_02",3.944,0.,-2.885,.03,1.,"etabli"],
		["inter_handsaw_wood",3.744,.805,-2.957,1.438],
		["inter_metal_toolbox",4.269,.806,-2.896,-.144,.91,"coffre"],
		["inter_wooden_broom",4.931,0.,-2.053,-PI*.5],
		["inter_veste",1.218,.785,-3.317,.027,.93,"linge"],
		["inter_vintage_suitcase",1.38,.0,-3.015,-.22,.954,"coffre"],
		["inter_portable_generator",-2.23,0.,-2.82,-.26,.95],
		["inter_adjustable_wrench",3.564,.805,-2.678,1.45,.94],
		["inter_corde",-2.083,1.29,-3.334,0.,1.,"corde"]])
	_lampe(-3.147,1.04,.584)
	_objet("wooden_crate_02",-4.739,.01,.58,.03,.84,"coffre")
	_objet("inter_vintage_suitcase",-4.68,.016,-.165,1.6,.68,"coffre")
	_objet("wicker_basket_01",-.36,1.631,-.697,.23,.69,"coffre")
	_objet("inter_metal_toolbox",.218,.366,-.666,.037,.79,"coffre")
	_objet("inter_vintage_electric_kettle",.204,1.642,-.656,.17,.758)
	_garde_manger(Vector3(-1.412,1.277,-3.049),5)
	_garde_manger(Vector3(-1.413,.968,-3.069),4)
	_garde_manger(Vector3(-1.24,.676,-3.065),4,.135)
	_garde_manger(Vector3(-1.361,.359,-3.078),4,.205)
	_garde_manger(Vector3(-.51,1.297,-.67),5)

func _cabane() -> void:
	_jour(Vector3(-1.42,1.82,2.053),Vector3(-.89,.63,-.58),3.5)
	_passage(.09,1.926,.11)
	_plinthes(2.557,2.126)
	_buches(-.57,-1.827,.04)
	_point("siege",Vector3(1.63,.43,-.29))
	_point("table",Vector3(1.45,.82,-1.22))
	_lampe(2.043,.805,-1.508,.563)
	_poser([
		["inter_duvet",-2.023,.592,-.13,0.,.86,"",26.],
		["inter_throw_pillows_01",-1.99,.48,-.948,.18,.71],
		["inter_wooden_broom",2.328,0.,1.763,-1.66],
		["inter_rubber_boots",1.052,.006,1.847,-3.04],
		["inter_veste",1.168,.83,2.01,PI,.976,"linge",22.],
		["inter_corde",2.391,.91,.676,-PI*.5,1.,"corde"],
		["inter_vintage_suitcase",-1.18,0.,-1.746,.11,.86,"coffre"],
		["inter_alarm_clock_01",2.074,.801,-1.151,-.11,.82],
		["inter_handsaw_wood",1.269,.807,-1.299,.169,.71],
		["wooden_crate_02",-1.82,.012,1.452,PI*.5,.82,"coffre"],
		["inter_metal_toolbox",-1.72,.39,1.432,2.88,.86,"coffre"],
		["vintage_flashlight",-2.104,.391,1.528,.25,.71,"pile"],
		["metal_jerrycan",2.15,0.,.806,1.15,.83],
		["wicker_basket_01",.127,0.,-1.81,.061,.79,"coffre"],
		["inter_carved_wooden_plate",1.709,.805,-1.176,.3,.76],
		["inter_food_apple_01",1.712,.832,-1.162,.26,.84,"ration"],
		["inter_wooden_spoon",1.542,.818,-1.213,.08,.71],
		["inter_vintage_radio_transceiver",1.608,0.,-1.312,.228,.77],
		["inter_wooden_cutting_board",-.14,.035,-1.726,-1.12,.73],
		["inter_industrial_wall_lamp",-.57,1.681,-2.072,.11,.86],
		["inter_adjustable_wrench",-1.44,.392,1.43,.22,.84]])
	_calendrier(Vector3(1.241,1.621,-2.121))

func _chapelle() -> void:
	for s in [-1,1]:
		for i in 4: _point("siege",Vector3(s*1.79,.45,i*1.34-1.42))
		_objet("inter_industrial_wall_lamp",s*2.363,1.85,-4.259,0.,.93,"lampe")
		_objet("wooden_bucket_01",s*2.55,.03,-3.46,.45,.69)
		_objet("wicker_basket_01",s*1.7,.015,-3.22,.088,.88,"coffre")
	_objet("inter_binder_notebook",.075,1.097,-3.618,.032,.91)
	_objet("inter_veste",-2.734,.99,3.213,PI*.5,.94,"linge")
	_objet("inter_rubber_boots",-2.332,0.,3.515,2.67)
	_objet("inter_corde",2.882,1.15,-1.168,-PI*.5,1.,"corde")
	_objet("inter_wooden_broom",2.691,0.,3.773,-1.997)
	_objet("inter_vintage_suitcase",1.84,.008,3.718,.22,.91,"coffre")
	_passage(-.113,4.21,.05)
	# Maçonnerie saillante à assises coupées, avec joints en retrait.
	var relief:=Lot.new()
	var pierre:=Outils.pbr("falaise_granit",.49,Color(1.1,1.,.94)).duplicate() as StandardMaterial3D
	pierre.uv1_triplanar=true
	var rng:=RandomNumberGenerator.new()
	rng.seed=4170
	for mur in 3:
		for j in 13:
			var x:=-4.29 if mur<2 else -2.95
			var fin:=4.29 if mur<2 else 2.95
			while x<fin-.05:
				var longueur:=minf(rng.randf_range(.43,1.14),fin-x)
				var e:=rng.randf_range(.046,.108)
				var milieu:=x+longueur*.5
				var centre:=Vector3((-2.971 if mur==0 else 2.971),.148+j*.304,milieu) if mur<2 else Vector3(milieu,.148+j*.304,-4.374)
				relief.boite(Vector3(longueur-.012,.292,e),centre,pierre,Vector3(.012*cos(x),PI*.5 if mur<2 else 0.,.009*sin(j+x)))
				x+=longueur
	relief.finir(g,23.,false)

func _mine() -> void:
	_objet("inter_corde",1.132,1.067,1.066,-PI*.5,1.,"corde")
	_objet("inter_metal_toolbox",-1.114,.035,-1.801,1.44,.88,"coffre")
	_objet("inter_adjustable_wrench",-.947,.042,-1.385,.73)
	_objet("metal_jerrycan",-.976,.012,2.842,1.89,.95)
	_lampe(-.91,.035,-2.716,.58)
	for i in 13:
		var signe:=1. if i%2 else -1.
		_objet("namaqualand_stones_01",signe*1.136,.032,4.31-.697*i,i*1.44,.176+.049*cos(i))

func _maison() -> void:
	_jour(Vector3(.19,1.94,-.32),Vector3(-.56,.36,-2.52),2.24)
	_passage(.06,-.27,.067)
	_buches(-1.015,-4.819,.04)
	_objet("inter_rubber_boots",-.97,.005,-.438,2.31)
	_objet("inter_veste",-1.14,.877,-.228,PI,.962,"linge",24.)
	_objet("inter_corde",-1.86,1.19,-.311,PI,.94,"corde")
	_objet("inter_vintage_suitcase",1.84,.011,-.485,2.95,.91,"coffre")
	_objet("inter_binder_notebook",.011,.821,-3.221,.067,.79)
	_objet("inter_wooden_spoon",.111,.822,-2.777,.721,.83)
	_objet("inter_wooden_broom",2.329,0.,-.625,-1.17,.98)
	_objet("inter_metal_toolbox",-1.884,.01,-1.406,.57,.928,"coffre")
	_objet("metal_jerrycan",1.338,.0,-.612,2.202,.819)
	_objet("inter_alarm_clock_01",-.117,.822,-3.198,.45,.763)
	_lampe(-.519,.823,-2.754,.461)
	_calendrier(Vector3(1.37,1.524,-5.323))
	if piece=="scierie":
		_objet("inter_handsaw_wood",-2.182,.009,-1.864,.68,1.,"etabli")
		_objet("inter_adjustable_wrench",-1.867,.018,-1.745,.314)
	elif piece=="col":
		_objet("inter_vintage_radio_transceiver",-2.022,0.,-2.218,.96,.723)
	else:
		_objet("inter_throw_pillows_01",1.939,0.,-1.416,.13,.71)

func _dependances() -> void:
	_objet("inter_metal_toolbox",-1.4,.001,.083,1.18,.92,"coffre")
	_objet("inter_adjustable_wrench",-1.029,.023,.163,1.232)
	_objet("inter_corde",-1.774,.944,-.941,PI*.5,.96,"corde")
	if piece=="hangar":
		_buches(1.847,-1.27,0.)
		_objet("inter_handsaw_wood",1.881,.05,.519,.442,1.,"etabli")
	else:
		_objet("inter_vintage_radio_transceiver",1.562,.018,-.649,.137,.769)
		_objet("vintage_flashlight",1.283,.017,-.29,.34,.98,"pile")

func _contact(o: Vector3,x: float,z: float) -> void:
	var marque:=Decal.new()
	marque.texture_albedo=Outils.rond()
	marque.modulate=Color(.06,.046,.039,.65)
	marque.position=o+Vector3.UP*h
	marque.size=Vector3(x,.08,z)
	marque.distance_fade_enabled=true
	marque.distance_fade_begin=7.
	marque.distance_fade_length=3.
	g.add_child(marque)

func _finitions() -> void:
	var lot:=Lot.new()
	var sapin:=Outils.pbr("pin",1.32,Color(1.16,1.06,.95)).duplicate() as StandardMaterial3D
	sapin.set_meta("aubier",false)
	var fer:=Outils.pbr("",1.,Color("342e26"),.43)
	var blanc:=Outils.pbr("lambris",.63,Color(1.51,1.31,1.14)).duplicate() as StandardMaterial3D
	blanc.set_meta("aubier",true)
	# Côté intérieur des baies : jouées contre les madriers, traverse et tablette.
	if piece=="meules":
		for q in [[-2.8,-.186,1.4,0.],[3.05,-.186,1.30,0.],[-2.7,-7.814,1.,PI],[2.9,-7.814,1.,PI],[-4.309,-2.3,1.2,-PI/2.],[-4.309,-5.8,1.2,-PI/2.],[4.309,-2.,1.2,PI/2.],[4.309,-6.,1.2,PI/2.]]:
			var o:=Vector3(q[0],1.412,q[1])
			var a:float=q[3]
			var r:=Vector3(0,a,0)
			for s in [-1,1]:
				lot.boite(Vector3(.092,1.254,.166),o+Vector3(s*q[2]*.5,0,0).rotated(Vector3.UP,a),blanc,r)
				lot.boite(Vector3(q[2]+.16,.093,.162 if s==1 else .27),o+Vector3.UP*(s*.555),blanc,r)
			# Les petits bois suivent désormais le battant cassable de Fenetres.
		for y in [1.42,1.78]:
			lot.boite(Vector3(2.42,.061,.284),Vector3(2.9,y-.015,-3.783),sapin)
			for x in [1.84,2.88,3.98]:
				lot.barre(Vector3(x,y-.22,-3.929),Vector3(x,y-.041,-3.678),.035,.037,fer)
		_objet("inter_carved_wooden_plate",3.735,1.437,-3.76,.11,.853)
		_objet("wooden_bowl_01",3.72,1.466,-3.76,.53,.73)
		_objet("wooden_bowl_01",3.72,1.503,-3.76,.48,.72)
		_objet("pot_enamel_01",2.141,.007,-3.102,.83,1.28)
		_objet("inter_binder_notebook",3.761,.574,-6.331,-.56,.72)
		_contact(Vector3(3.74,.01,-6.58),1.31,2.32)
		_contact(Vector3(-.15,.011,-3.9),2.11,1.72)
		_contact(Vector3(-3.56,.011,-3.1),1.2,2.97)
		_objet("inter_veste",2.024,.916,-7.587,.2,.9,"linge",23.)
		_objet("inter_industrial_wall_lamp",3.837,1.51,-7.732,-.07,.69,"lampe")
		_objet("inter_vintage_telephone_wall_clock",1.625,1.14,-2.531,PI*.5,.92)
		# Le second occupant garde les guides et le matériel de lecture à sa tête.
		lot.boite(Vector3(.263,.044,1.366),Vector3(1.589,1.326,-6.931),sapin)
		for z in [-7.456,-6.386]:
			lot.barre(Vector3(1.504,1.112,z),Vector3(1.72,1.301,z),.026,.026,fer)
		_objet("book_encyclopedia_set_01",1.677,1.348,-7.246,PI/2.,.84)
		_objet("inter_alarm_clock_01",1.606,1.348,-6.414,1.24,.72)
		_objet("vintage_flashlight",1.606,1.35,-6.753,.12,.8,"pile")
		_objet("hanging_picture_frame_02",1.465,1.835,-6.831,PI/2.,.87)
		_objet("wicker_basket_01",3.078,.005,-6.786,-.283,.91,"coffre")
		_objet("inter_throw_pillows_01",3.054,.083,-6.729,-.843,.53)
		_objet("inter_wooden_broom",4.106,.013,-5.344,-1.13,.94)
		_objet("modified_thermos",2.187,.012,-4.371,-.42,.84)
		_objet("inter_metal_toolbox",2.454,.014,-7.531,.162,.75,"coffre")
		_objet("inter_adjustable_wrench",2.586,.016,-7.211,1.77,.91)
		_objet("wooden_bowl_01",2.25,.011,-4.88,.75,.73)
		_objet("inter_food_apple_01",2.227,.042,-4.888,.31,.81,"ration")
		_objet("inter_wooden_spoon",2.416,.013,-4.911,-.65,.71)
		_objet("inter_vintage_telephone_wall_clock",1.477,1.568,-5.875,PI/2.,.68)
		_objet("vintage_flashlight",2.784,.452,-7.364,-.07,.62,"pile")
		_objet("inter_corde",4.157,1.12,-6.924,-PI/2.,.79,"corde")
		_objet("inter_carved_wooden_plate",3.977,1.441,-3.787,-.01,.71)
		_objet("inter_carved_wooden_plate",3.977,1.459,-3.787,-.04,.71)
		_objet("modified_thermos",2.887,1.441,-3.765,.19,.76)
		_objet("inter_food_apple_01",3.589,1.004,-3.61,.3,.84,"ration")
		_objet("inter_food_apple_01",3.513,1.006,-3.575,-.27,.94,"ration")
		_objet("inter_food_apple_01",3.674,1.005,-3.654,-.19,.71,"ration")
		# Sur le cadre d'acier du dortoir, le coutil ferme l'espace sous la couverture.
		var matelas:=_objet("inter_duvet",3.75,.46,-6.687,.0,1.,"",26.)
		matelas.scale=Vector3(.889,.25,1.236)
		for maille in Outils.mailles(matelas):
			var coutil:=Outils.pbr("laine",2.,Color("c6baa0")).duplicate() as StandardMaterial3D
			coutil.uv1_triplanar=true
			for i in maille.mesh.get_surface_count(): maille.set_surface_override_material(i,coutil)
	if piece=="tour":
		lot.boite(Vector3(1.53,.122,.079),Vector3(-1.51,h+1.65,2.748),sapin)
		lot.boite(Vector3(.074,1.664,.083),Vector3(-2.234,h+1.7,2.765),sapin)
		lot.boite(Vector3(5.36,.063,.17),Vector3(-.005,h+.869,-2.681),sapin)
		_lampe(-2.463,.014,-.129,.56)
		_contact(Vector3(-2.328,.009,.82),1.14,2.27)
		_contact(Vector3(2.437,.009,.115),.83,1.38)
	if piece=="poste":
		lot.boite(Vector3(.095,2.734,.118),Vector3(1.44,1.367,-1.47),sapin)
		for y in [.103,.289,.478,.671,1.945,2.135,2.327,2.52,2.71]:
			lot.boite(Vector3(.094,.186,1.45),Vector3(1.44,y,-2.227),sapin)
		for i in 12:
			lot.tube(Vector3(1.44,.752,-1.504-.124*i),Vector3(1.44,1.88,-1.504-.124*i),.008,fer)
		_contact(Vector3(2.88,.01,-2.29),2.14,1.52)
		_contact(Vector3(-1.852,.01,-.962),2.92,1.66)
		lot.boite(Vector3(1.6,.107,.079),Vector3(1.635,1.747,2.933),sapin)
	if piece=="station":
		_contact(Vector3(-2.96,.008,.732),3.88,1.11)
	if piece=="galerie":
		for s in [-1,1]:
			for i in 6:
				lot.boite(Vector3(.361,.153,.354),Vector3(s*1.225,.083,5.08-2*i),fer)
	if piece=="cabane":
		_contact(Vector3(-1.97,.012,-.328),1.086,2.23)
		_objet("inter_metal_toolbox",.082,.031,-1.763,-.129,.791,"coffre")
	# Une patère relie chaque vêtement à son support.
	for n: Node3D in decors[piece]:
		if not n.scene_file_path.ends_with("inter_veste.glb"): continue
		var depart:=n.position+Vector3.UP*.841*n.scale.y
		lot.tube(depart-n.basis.z*.269,depart+n.basis.z*.064,.019,fer)
		lot.tube(depart+n.basis.z*.064,depart+n.basis.z*.061+Vector3.UP*.048,.014,fer)
	if not lot.surfaces.is_empty(): lot.finir(g,28.)
