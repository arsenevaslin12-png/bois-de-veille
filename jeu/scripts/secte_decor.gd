extends RefCounted
## La marque est une empreinte imaginaire de mâchoire, avec deux dents décalées.
## Le même dessin est cousu dans les lés puis frotté à l'ocre sur le bois.
const TRACES := [
	[Vector2(.16,.33),Vector2(.24,.54),Vector2(.48,.65),Vector2(.76,.52),Vector2(.84,.29)],
	[Vector2(.32,.23),Vector2(.39,.46),Vector2(.47,.37)],
	[Vector2(.55,.41),Vector2(.64,.51),Vector2(.74,.19)],
	[Vector2(.47,.64),Vector2(.41,.78)],
	[Vector2(.58,.61),Vector2(.54,.72)]
]
var s
var bois := Outils.pbr("ecorce",1.,Color(.58,.46,.38))
var os := Outils.pbr("vieuxbois",1.,Color(1.48,1.43,1.26),.8,.26)
var bistre := Outils.pbr("vieuxbois",1.,Color(.23,.18,.15))
var corde := Outils.pbr("laine",1.,Color(.73,.56,.38))
var lie := Outils.pbr("laine",2.,Color(.26,.10,.075))
var charbon := Outils.pbr("laine",2.,Color(.14,.099,.074))
var toile := Outils.pbr("laine",2.,Color(.59,.43,.27))
var craie := Outils.pbr("laine",2.,Color(.94,.77,.50))
var ocre := Outils.pbr("vieuxbois",2.,Color(1.82,.38,.07))
var lots := {}
var cyl := CylinderMesh.new()
var sphere := SphereMesh.new()
var police := SystemFont.new()

func _init() -> void:
	cyl.top_radius = .91
	cyl.bottom_radius = 1.
	cyl.height = 1.
	cyl.radial_segments = 8
	cyl.rings = 0
	sphere.radial_segments = 8
	sphere.rings = 4
	sphere.radius = 1.
	sphere.height = 2.
	police.font_names = PackedStringArray(["Segoe Print","Bradley Hand","Segoe Script","Lucida Handwriting","Arial"])
	police.font_italic = true

func _surface(m: Material) -> SurfaceTool:
	if not lots.has(m):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(m)
		lots[m] = st
	return lots[m]

func _lot(parent: Node3D, distance := 62.) -> void:
	var mesh := ArrayMesh.new()
	for st in lots.values(): st.commit(mesh)
	var geo := MeshInstance3D.new()
	geo.mesh = mesh
	geo.visibility_range_end = distance
	geo.visibility_range_end_margin = 3.
	parent.add_child(geo)
	lots.clear()

func _tige(a: Vector3,b: Vector3,r: float,m: Material) -> void:
	var d := b-a
	var mat := Basis(Quaternion(Vector3.UP,d.normalized()))*Basis.from_scale(Vector3(r,d.length(),r))
	_surface(m).append_from(cyl,0,Transform3D(mat,(a+b)*.5))

func _boule(p: Vector3,dim: Vector3,m: Material) -> void:
	_surface(m).append_from(sphere,0,Transform3D(Basis.from_scale(dim),p))

func _noeud(g: Node3D, pos: Vector3, cap := 0.) -> Node3D:
	var n := Node3D.new()
	g.add_child(n)
	n.position = pos
	n.rotation.y = cap
	return n

func _objet(g: Node3D, nom: String, pos: Vector3, cap := 0., taille := 1., dist := 40.) -> Node3D:
	var n := Outils.modele(nom)
	g.add_child(n)
	n.position = pos
	n.rotation.y = cap
	n.scale = Vector3.ONE*taille
	for m in Outils.mailles(n):
		m.visibility_range_end = dist
		m.visibility_range_end_margin = 2.
	return n

func _terre(x: float,z: float) -> Vector3:
	var y: float = s.p.monde.sol(s.camp.x+x,s.camp.z+z)
	var neige: float = s.p.monde.neige(s.camp.x+x,s.camp.z+z)
	return Vector3(x,y-s.camp.y+neige*.84,z)

func _os(a: Vector3,b: Vector3,r: float) -> void:
	var axe := (b-a).normalized()
	var e := axe.cross(Vector3.BACK if absf(axe.z)<.87 else Vector3.RIGHT).normalized()
	var milieu := (a+b)*.5+e*.006
	_tige(a,milieu,r,os)
	_tige(b,milieu,r*.88,os)
	for bout: Vector3 in [a,b]:
		for i: float in [-.73,.73]:
			_boule(bout+e*r*i,Vector3(1.27,1.39,1.26)*r,os)

func _bois_de_cerf(o: Vector3, taille: float) -> void:
	# Les andouillers sont courbés et de longueurs différentes de chaque côté.
	for cote: int in [-1,1]:
		var a := o
		for i in 7:
			var t := (i+1.)/7.
			var b := o+Vector3(cote*(.058+sin(t*2.15)*.29),.43*t+.012*cote,.10*sin(t*4.3))*taille
			_tige(a,b,(.021-.014*t)*taille,os)
			if i in [1,3,4,5]:
				var c := b+Vector3(-cote*.042,.06+.06*sin(i*2.6+cote),.027)*taille
				_tige(b,c,.011*taille,os)
				_tige(c,c+Vector3(-cote*.012,.065,.028)*taille,.0065*taille,os)
			a=b

func _mobile(o: Vector3, taille: float) -> void:
	var gauche := o+Vector3(-.26,-.46,.01)*taille
	var droite := o+Vector3(.28,-.38,-.045)*taille
	_tige(o,gauche,.0065,corde)
	_tige(o,droite,.006,corde)
	_tige(gauche,droite,.023*taille,bois)
	for i in 4:
		var p := gauche.lerp(droite,.08+i*.27)
		var q := p+Vector3(.028*sin(i*2.),-.14-.08*sin(4.5*i+.3),.015)*taille
		_tige(p,q,.005,corde)
		_os(q,q+Vector3(.026*sin(i),-.17+.042*cos(i*4.),.024)*taille,.013*taille)
		_boule(q+Vector3.UP*.021,Vector3(.021,.017,.021)*taille,lie)

func _drap(u: float,v: float,w: float,h: float) -> Vector3:
	var bas := pow(maxf(0.,v),12.)
	var plis := sin(17.*u+v*.63)+.47*sin(39.*u-v*1.1)+.14*sin(82.*u+v*1.3)
	var bords := .023*sin(v*5.2+u*5.)+.014*sin(v*13.+u)
	return Vector3((u-.5)*w+bords*v,-v*h-.155*sin(PI*u)+bas*(.21*absf(u-.43)+.055*sin(28.*u)+.032*sin(95.*u)),.066*plis*(.65+.35*v)+.095*sin(v*3.1+u*2.)*v)

func _tricoter(st: SurfaceTool, uv: Vector2, w: float, h: float, ep: float) -> void:
	st.set_uv(uv)
	st.add_vertex(_drap(uv.x,uv.y,w,h)+Vector3.BACK*ep)

func _fin_tissu(g: Node3D, st: SurfaceTool, m: Material) -> void:
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	var mat: StandardMaterial3D = m.duplicate()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.backlight_enabled = true
	mat.backlight = Color(.24,.12,.064)
	n.material_override = mat
	n.visibility_range_end = 122.
	g.add_child(n)

func _tenture(g: Node3D, w: float, h: float, tissu: Material, broderie: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 42:
		for j in 17:
			if (i==8 and j>=15) or (i in [27,38] and j==16): continue
			for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				_tricoter(st,(Vector2(i,j)+uv)/Vector2(42,17),w,h,0.)
	_fin_tissu(g,st,tissu)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ligne in TRACES:
		for i in range(1,ligne.size()):
			var a: Vector2 = ligne[i-1]
			var b: Vector2 = ligne[i]
			var d := (b-a).orthogonal().normalized()
			for j in 14:
				for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
					var t := (j+uv.x)/14.
					var c := a.lerp(b,t)+d*(uv.y-.5)*(.038+.006*sin(27.*t+2.*i))
					_tricoter(st,c,w,h,.009)
	_fin_tissu(g,st,broderie)
	for i in 9:
		var q := _drap(i/8.,0.,w,h)
		_tige(q+Vector3(0,-.07,.004),Vector3(q.x,.045,.02),.009,corde)

func _portique(centre: Vector3, cap: float, w: float, h: float, tissu: Material, broderie: Material) -> void:
	var g := _noeud(s,centre+s.camp,cap)
	var a := Vector3(-w*.5-.29,h,.03)
	var b := Vector3(w*.5+.29,h,-.005)
	for i in 2:
		var sommet := (a if i==0 else b)
		var pied := Vector3(sommet.x*.92,-.55,.09*i)
		_tige(pied,sommet+Vector3.UP*(.19+.23*i),.063,bois)
		var coin := pied.lerp(sommet,.57)
		_tige(coin,coin+Vector3(.17,.24,-.11),.023,bois)
		for j in 5: _tige(sommet+Vector3(0,.026*j-.056,0),sommet+Vector3(0,.026*j-.033,0),.078,corde)
		Outils.solide(g,Vector3(.12,h+.25,.12),Vector3((sommet.x+pied.x)*.5,h*.5,.02))
	_tige(a-Vector3.RIGHT*.15,b+Vector3.RIGHT*.21,.034,bois)
	_mobile(Vector3(.5*w+.21,h,.04),.85)
	var interieur := _noeud(g,Vector3(0,h-.039,.035))
	_lot(g)
	_tenture(interieur,w,h-.39,tissu,broderie)
	_lot(interieur)
	Outils.solide(g,Vector3(w,h-.44,.055),Vector3(0,h*.5+.13,0))

func _brasier(g: Node3D, o: Vector3, taille: float, energie: float) -> void:
	var sol := _noeud(g,o)
	var cercle := _objet(sol,"stone_fire_pit",Vector3.UP*.079,.33,taille,67.)
	Outils.habiller(cercle,.23)
	for i in 9:
		var d := Vector3(cos(i*2.4),0,sin(i*2.4))
		_tige((d*.39+Vector3.UP*.16)*taille,(Vector3.UP*(.23+.053*i)-d*.13)*taille,.053*taille,bistre if i%2 else bois)
	_lot(sol,69.)
	var f := Outils.flammes(sol,Vector3.UP*.29*taille,taille,energie)
	var lampe: OmniLight3D = f.get_node("Lum")
	lampe.shadow_enabled = taille > .7 # sans ombre, la lumière traversait les corps et teignait tout le cercle
	lampe.omni_attenuation = 1.5
	lampe.set_meta("base",energie)
	lampe.light_color = Color(1.,.64,.34)
	lampe.light_volumetric_fog_energy = .63
	for n in f.get_children():
		if not n is GPUParticles3D: continue
		n.visibility_range_end = 135.
		# La neige redistribue déjà la lumière du foyer. Réduire les quads additifs
		# pour garder le bord rouge des flammes au lieu d'un seul disque blanc.
		if n.amount==46:
			n.amount = 26 if taille>.7 else 17
			n.draw_pass_1.material.albedo_color = Color(1.,.78,.5,.75)
			n.process_material.scale_max = 1.11 if taille>.7 else .95
			n.process_material.scale_min = .53
			n.process_material.gravity = Vector3(.16,.29,.03)
	var fumee := Outils.fumee(f,Vector3.UP*.75,3.8,1.1,14,Color(.31,.28,.25,.13))
	fumee.visibility_range_end = 62.
	s.feux.append(f)

func _billet(g: Node3D, pos: Vector3, cap: float, i: int) -> void:
	var n := _noeud(g,pos,cap)
	var papier := Outils.pbr("vieuxbois",1.,Color(1.7,1.59,1.3),.98,.11)
	var page := Outils.boite(n,Vector3(.23,.004,.161),Vector3.ZERO,papier)
	page.visibility_range_end = 22.
	var txt := Label3D.new()
	txt.text = s.BILLETS[i]
	txt.font = police
	txt.font_size = 27
	txt.outline_size = 0
	txt.modulate = Color(.105,.068,.041)
	txt.pixel_size = .00047
	txt.rotation.x = -PI*.5
	txt.position.y = .0032
	txt.visibility_range_end = 6.
	txt.shaded = true
	n.add_child(txt)
	s.billets.append(n.global_position)

func _offrande(g: Node3D) -> void:
	_objet(g,"wicker_basket_01",Vector3.ZERO,-.2,1.45,26.)
	for i in 6:
		var a := Vector3(-.18,.098+.017*i,.072*sin(i*4.5))
		var b := Vector3(.21,.105+.016*i,.106*cos(i*.9))
		if i<3: _tige(a,b,.027,bois)
		else: _os(a,b,.015)
	_bois_de_cerf(Vector3(.046,.125,-.04),.79)
	for i in 4:
		var k := Vector3(.021*i,.23,.12)
		_tige(k,k+Vector3(.008,-.15,.09),.009,lie)
	_lot(g,27.)

func _marquer(g: Node3D) -> void:
	var signe := _noeud(g,Vector3(.762,1.36,.157))
	var plaque := Outils.boite(signe,Vector3(.35,.52,.025),Vector3(0,0,-.023),Outils.pbr("vieuxbois",1.,Color(.59,.41,.30)))
	plaque.visibility_range_end = 33.
	for ligne in TRACES:
		for i in range(1,ligne.size()):
			var a: Vector2 = ligne[i-1]
			var b: Vector2 = ligne[i]
			var u := Vector3((a.x-.5)*.406,(.5-a.y)*.596,.003)
			var v := Vector3((b.x-.5)*.406,(.5-b.y)*.596,.003)
			_tige(u,v,.014,ocre)
			_tige(u+Vector3(.004,.003,.008),v+Vector3(.003,.004,.008),.006,craie)
	_lot(signe,33.)
	s.signe = signe

func _pietinement(g: Node3D) -> void:
	# Une semelle, un talon et des chevrons partiellement comblés par la poudreuse.
	var dessin := Image.create_empty(48,96,false,Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 81432
	for y in range(4,92):
		for x in range(4,44):
			var q := Vector2(x-24,y-48)
			var forme := minf(((q+Vector2(0,14))/Vector2(17,28)).length(),((q-Vector2(0,27))/Vector2(13,15)).length())
			if forme>1.: continue
			var crans := .58 if fposmod(q.y-absf(q.x)*.42,8.)<2.1 else 1.
			var a := (1.-smoothstep(.75,1.,forme))*rng.randf_range(.43,.88)*crans
			dessin.set_pixel(x,y,Color(.071,.077,.091,a))
	dessin.generate_mipmaps()
	var empreinte := ImageTexture.create_from_image(dessin)
	for approche in [true,false]:
		for i in (12 if approche else 9):
			var a := i*.318-1.11
			var sens := -1. if i%2 else 1.
			var x := -.56+sin(a)*(1.73+.13*sens)
			var z := .44+cos(a)*(1.61+.13*sens)
			if approche:
				x = .27+.44*sin(i*.42)+.114*sens
				z = 6.84-i*.45
			var d := Decal.new()
			d.texture_albedo = empreinte
			d.size = Vector3(.186,.76,.362)
			d.cull_mask = 2
			d.distance_fade_enabled = true
			d.distance_fade_begin = 17.
			d.distance_fade_length = 6.
			d.modulate.a = rng.randf_range(.52,.89)
			g.add_child(d)
			d.position = _terre(x,z)
			d.rotation.y = (-.29*cos(i*.42) if approche else a-PI*.5)+.138*sens

func _panier_renverse(g: Node3D) -> void:
	var coin := _terre(-1.29,2.77)
	var panier := _objet(g,"wicker_basket_01",coin+Vector3.UP*.189,.83,1.53,31.)
	panier.rotation.z = -1.96
	for i in 5:
		var a := coin+Vector3(.19+.097*i,.076,.228*sin(i*3.48))
		var b := a+Vector3(.13*cos(i*4.3),-.006,.33*sin(1.47*i+.48))
		if i<2: _os(a,b,.018)
		else: _tige(a,b,.025,bois)
	for i in 7:
		var o := coin+Vector3(.35*cos(i*3.),.079,.32*sin(i*2.7))
		_boule(o,Vector3(.036,.024,.038),bistre)
	_lot(g,31.)

func installer(module) -> void:
	s = module
	var campement := _noeud(s,s.camp)
	_portique(_terre(-.29,-3.67),-.12,2.48,3.35,lie,craie)
	_portique(_terre(-3.46,-1.84),1.15,1.36,2.21,toile,lie)
	_portique(_terre(3.24,-2.36),-.52,1.97,2.83,charbon,craie)
	_brasier(campement,_terre(-.44,.52),.99,1.68)
	_brasier(campement,_terre(3.85,1.17),.47,.74)
	_pietinement(campement)
	_panier_renverse(campement)
	var table := _noeud(campement,_terre(-.56,-2.16)+Vector3.UP*.048,-.13)
	_objet(table,"wooden_table_02",Vector3.ZERO,0.,1.24,56.)
	Outils.solide(table,Vector3(1.39,.97,.86),Vector3.UP*.48)
	_objet(table,"wooden_bowl_01",Vector3(-.36,.99,-.11),.26,1.45)
	_bois_de_cerf(Vector3(-.35,1.03,-.11),1.32)
	_objet(table,"vintage_oil_lamp",Vector3(.52,.989,-.23),.74,.56)
	for i in 4:
		_os(Vector3(-.57,1.02+i*.015,.21),Vector3(-.09,1.019+i*.012,.19+sin(i)*.089),.016)
	_lot(table,37.)
	_objet(campement,"folding_wooden_stool",_terre(-2.34,-1.23)+Vector3.UP*.026,-.65)
	_objet(campement,"wooden_bucket_01",_terre(-2.44,-.3)+Vector3.UP*.06,.51)
	_objet(campement,"wooden_crate_02",_terre(3.71,-.58)+Vector3.UP*.04,-.41)
	_objet(campement,"old_military_crate",_terre(-3.64,.34)+Vector3.UP*.05,.89,.76)
	_objet(campement,"pot_enamel_01",_terre(-1.65,.43)+Vector3.UP*.07,.3,1.26)
	# Un fil tendu entre deux montants avec des pendeloques en os.
	for coté in [-1,1]:
		var a := _terre(-3.42,2.73) if coté<0 else _terre(4.58,2.21)
		var b := _terre(-4.15,-.72) if coté<0 else _terre(4.68,-1.82)
		var dernier := Vector3.ZERO
		for i in 13:
			var t := i/12.
			var u := a.lerp(b,t)+Vector3.UP*(2.27+.29*t-.38*sin(t*PI))
			if i>0: _tige(dernier,u,.012,corde)
			if i==0 or i==12:
				_tige(a.lerp(b,t)-Vector3.UP*.25,u+Vector3.UP*.24,.046,bois)
			if (i==3 and coté<0) or i==9: _mobile(u,.76+.18*cos(i*1.52+coté))
			dernier = u
	_lot(campement,53.)
	var chalet: Node3D = s.p.lieux.L.meules.noeud
	_marquer(chalet)
	s.depot = _noeud(s,Vector3.ZERO)
	_offrande(s.depot)
	s.offres.append(chalet.to_global(Vector3(2.81,.018,1.29)))
	s.offres.append(chalet.to_global(Vector3(.81,.021,.43)))
	var col: Node3D = s.p.lieux.L.col.noeud
	var plateau := _noeud(col,Vector3(1.55,0.,.39),-.21)
	_offrande(plateau)
	_billet(chalet,Vector3(-.157,1.012,-3.668),.19,0)
	_billet(col,Vector3(-.63,.829,-2.84),-.12,1)
	_billet(table,Vector3(.246,1.,.165),-.26,2)
