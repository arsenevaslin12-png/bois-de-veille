extends Node3D
## Les deux bits de chaque baie sont indépendants. Déclouer une planche
## ne reconstitue pas le verre. Les effets brefs ne sont jamais sauvegardés.
const Baies = preload("res://scripts/baies.gd")
const Lot = preload("res://scripts/architecture_lot.gd")
const BRIS := 1
const BARRE := 2
var p: Partie
var baies := {}
var etats := {}
var courants := {}
var tissus := {}
var verre := StandardMaterial3D.new()
var toile := StandardMaterial3D.new()
var eclat := StandardMaterial3D.new()
var debris := Node3D.new()

func installer(partie: Partie) -> void:
	p=partie
	add_child(debris)
	verre.albedo_color=Color(.55,.74,.84,.066)
	verre.roughness=.12
	verre.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	verre.cull_mode=BaseMaterial3D.CULL_DISABLED
	eclat=verre.duplicate()
	eclat.albedo_color=Color(.76,.87,.96,.58)
	eclat.emission_enabled=true
	eclat.emission=Color(.12,.17,.22)
	toile=Outils.pbr("laine",2.,Color(.53,.27,.15),.95).duplicate()
	toile.cull_mode=BaseMaterial3D.CULL_DISABLED
	toile.backlight_enabled=true
	toile.backlight=Color(.49,.26,.11)
	for nom in Baies.PLANS:
		var maison: Node3D=p.lieux.L[nom].noeud
		for i in Baies.PLANS[nom].size():
			var a: Array=Baies.PLANS[nom][i]
			var id := "%s/%d"%[nom,i]
			var racine := Node3D.new()
			add_child(racine)
			racine.global_transform=maison.global_transform*Transform3D(Basis(Vector3.UP,a[3]),Vector3(a[0],a[1],a[2]))
			var b := {id=id,nom=nom,g=racine,centre=racine.global_position,normal=racine.global_basis.z,
				largeur=a[4],hauteur=a[5],plancher=maison.global_position.y,porche=a[6],y=a[1],
				vitre=Node3D.new(),rideau=Node3D.new(),planche=null,vent=null,buee=null,restes=null}
			baies[id]=b
			_construire(b)

func _construire(b: Dictionary) -> void:
	var l: float=b.largeur
	var h: float=b.hauteur
	b.g.add_child(b.vitre)
	b.g.add_child(b.rideau)
	var mat := Outils.pbr("noyer",1.,Color(1.34,1.19,.96))
	var dormant := Lot.new()
	var ouvrant := Lot.new()
	for s in [-1,1]:
		dormant.boite(Vector3(.068,h+.13,.167),Vector3(s*l*.5,0,0),mat)
		dormant.boite(Vector3(l+.08,.075,.186),Vector3(0,s*h*.5,0),mat)
		ouvrant.boite(Vector3(l,.022,.04),Vector3(0,s*h*.292,-.007),mat)
	if l>1.14:
		for s in [-1,1]: ouvrant.boite(Vector3(.036,h,.06),Vector3(s*l*.241,0,0),mat)
	else: ouvrant.boite(Vector3(.043,h,.06),Vector3.ZERO,mat)
	dormant.tube(Vector3(-l*.59,h*.57,-.183),Vector3(l*.59,h*.57,-.183),.014,mat)
	dormant.finir(b.g,46.)
	ouvrant.finir(b.vitre,46.)
	var panneau := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size=Vector2(l,h)
	panneau.mesh=q
	panneau.material_override=verre
	panneau.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panneau.visibility_range_end=46.
	b.vitre.add_child(panneau)
	Outils.solide(b.vitre,Vector3(l,h,.022),Vector3.ZERO,Vector3.ZERO,"verre")
	b.rideau.position=Vector3(0,h*.57,-.184)
	# Les plis convergent au niveau de l'embrasse et tombent librement.
	var dimensions:=Vector2(l,h)
	if not tissus.has(dimensions):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in [-1,1]:
			for i in 16:
				for j in 9:
					for coin in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
						var u:float=(i+coin.x)/16.
						var v:float=(j+coin.y)/9.
						var pince:=exp(-pow((v-.66)*5.,2.))
						var x:float=s*l*(.56-u*(.205-.129*pince+.022*v))
						var z:float=sin(21.*u+.23*sin(v*4.))*(.044-.023*pince)-.025*v
						st.set_uv(Vector2(.32*u,v))
						st.add_vertex(Vector3(x,-h*v*1.193+.013*cos(u*21.)*v,z))
		st.generate_normals()
		st.generate_tangents()
		tissus[dimensions]=st.commit()
	var plis:=MeshInstance3D.new()
	plis.mesh=tissus[dimensions]
	plis.material_override=toile
	plis.visibility_range_end=31.
	b.rideau.add_child(plis)

func buee(b: Dictionary, intensite: float) -> void:
	if not b.buee and intensite>0.:
		var n:=MeshInstance3D.new()
		var q:=QuadMesh.new()
		q.size=Vector2(.48,.285)
		var m:=StandardMaterial3D.new()
		m.albedo_texture=Outils.rond()
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.roughness=.57
		n.mesh=q
		n.position=Vector3(-.052,-.079,-.012)
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.material_override=m
		b.vitre.add_child(n)
		b.buee=n
	if b.buee:
		b.buee.visible=intensite>.005
		b.buee.material_override.albedo_color=Color(.72,.86,.98,.30*intensite)
		b.buee.scale=Vector3.ONE*(.45+.56*intensite)

func _barricade(b: Dictionary) -> void:
	var l:float=b.largeur+.285
	var g:=Node3D.new()
	b.g.add_child(g)
	b.planche=g
	g.position.z=-.143
	g.rotation.z=.125
	var bois:=Outils.pbr("planches",.76,Color(.86,.64,.41))
	var fer:=Outils.pbr("",1.,Color(.12,.12,.13),.44)
	var lot:=Lot.new()
	lot.boite(Vector3(l,.236,.057),Vector3.ZERO,bois)
	for s in [-1,1]:
		for h in [-1,1]:
			var pos:=Vector3(s*(l*.5-.115),h*.071,-.034)
			lot.tube(pos,pos+Vector3.BACK*.034,.013,fer)
	lot.finir(g,55.)
	Outils.solide(g,Vector3(l,.236,.057),Vector3.ZERO)

func _rafale(b: Dictionary) -> void:
	var neige:=GPUParticles3D.new()
	neige.amount=35
	neige.lifetime=1.15
	neige.visibility_aabb=AABB(Vector3(-2,-2,-3),Vector3(4,4,4))
	var m:=ParticleProcessMaterial.new()
	m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents=Vector3(b.largeur*.42,.4,.06)
	m.direction=Vector3.FORWARD
	m.spread=24.
	m.gravity=Vector3(.1,-2.5,0)
	m.initial_velocity_min=.9
	m.initial_velocity_max=2.8
	m.scale_min=.45
	m.scale_max=1.3
	var q:=QuadMesh.new()
	q.size=Vector2(.018,.021)
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture=Outils.rond()
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	q.material=mat
	neige.local_coords=true
	neige.process_material=m
	neige.draw_pass_1=q
	b.g.add_child(neige)
	b.vent=neige

func _tesson(a: Vector3, b: Vector3, c: Vector3) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [a,b,c]: st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func _dentelle(b: Dictionary) -> void:
	# Fragments prisonniers du mastic. Le profil de rupture est aussi
	# conservé après une reprise, indépendamment des éclats physiques.
	var r:=RandomNumberGenerator.new()
	r.seed=b.id.hash()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var l:float=b.largeur*.5-.028
	var h:float=b.hauteur*.5-.03
	for s in [-1,1]:
		for i in 12:
			var u:float=(float(i)+.5)/6.-1.
			var dent:=r.randf_range(.017,.107)*(1.32 if absf(u)>.71 else .73)
			var biais:=r.randf_range(-.072,.072)
			st.add_vertex(Vector3(l*(u-.083),h*s,0))
			st.add_vertex(Vector3(l*(u+.083),h*s,0))
			st.add_vertex(Vector3(l*(u+biais),(h-dent)*s,r.randf_range(-.013,.003)))
			st.add_vertex(Vector3(l*s,h*(u-.083),0))
			st.add_vertex(Vector3(l*s,h*(u+.083),0))
			st.add_vertex(Vector3((l-dent)*s,h*(u-biais),r.randf_range(-.013,.003)))
	st.generate_normals()
	var bouts:=MeshInstance3D.new()
	bouts.mesh=st.commit()
	bouts.material_override=eclat
	bouts.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bouts.visibility_range_end=23.
	b.g.add_child(bouts)
	b.restes=bouts

func _bris(b: Dictionary) -> void:
	Sons.jouer("verre",b.centre,2.,.90,39.)
	Sons.jouer("choc_bois",b.centre,-3.,.78,31.)
	Effets.gerbe(debris,b.centre,-b.normal,"neige",1.17)
	Effets.gerbe(debris,b.centre,-b.normal,"bois",.84)
	var r:=RandomNumberGenerator.new()
	r.seed=b.id.hash()
	for i in 22:
		var corps:=RigidBody3D.new()
		corps.mass=.026
		corps.collision_layer=0
		corps.collision_mask=1
		corps.continuous_cd=true
		var v:=MeshInstance3D.new()
		var taille:=r.randf_range(.032,.118)
		v.mesh=_tesson(Vector3(-.47,-.72,0)*taille,Vector3(.61,-.32,0)*taille,Vector3(r.randf_range(-.4,.4),1.,0)*taille)
		v.material_override=eclat
		v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var collision:=CollisionShape3D.new()
		var forme:=BoxShape3D.new()
		forme.size=Vector3(.76*taille,1.3*taille,.012)
		collision.shape=forme
		corps.add_child(collision)
		corps.add_child(v)
		debris.add_child(corps)
		corps.global_transform=b.g.global_transform.translated_local(Vector3(r.randf_range(-.38,.38)*b.largeur,r.randf_range(-.37,.37),-.12))
		corps.linear_velocity=b.g.global_basis*Vector3(r.randf_range(-1.6,1.6),r.randf_range(-.3,2.4),r.randf_range(-4.3,-1.2))
		corps.angular_velocity=Vector3(r.randf_range(-12.,12.),r.randf_range(-17.,17.),r.randf_range(-16.,16.))
		get_tree().create_timer(12.).timeout.connect(corps.queue_free)
	var chute:=b.rideau.create_tween() as Tween
	chute.set_parallel()
	chute.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	chute.tween_property(b.rideau,"position",Vector3(.09,-b.y+.054,-.32),.58)
	chute.tween_property(b.rideau,"rotation:x",1.53,.61)
	chute.tween_property(b.rideau,"scale",Vector3(.88,.52,.7),.64)
	b.chute=chute

func modifier(id: String, etat: int) -> void:
	if not p.hote() or not baies.has(id): return
	if p.en_ligne(): _appliquer.rpc(id,etat,true)
	_appliquer(id,etat,true)

@rpc("authority","reliable")
func _appliquer(id: String, etat: int, effets: bool) -> void:
	if not baies.has(id): return
	var b: Dictionary=baies[id]
	var avant:int=etats.get(id,0)
	if etat==0: etats.erase(id)
	else: etats[id]=etat
	var brisee:=bool(etat&BRIS)
	var barree:=bool(etat&BARRE)
	b.vitre.visible=not brisee
	if brisee and not b.restes: _dentelle(b)
	if b.restes: b.restes.visible=brisee
	for c in b.vitre.get_children():
		if c is StaticBody3D: c.collision_layer=0 if brisee else 1
	if b.planche:
		b.planche.visible=barree
		for c in b.planche.get_children():
			if c is StaticBody3D: c.collision_layer=1 if barree else 0
	elif barree: _barricade(b)
	if brisee and not (avant&BRIS) and effets:
		_bris(b)
	elif not brisee or not effets:
		if b.has("chute") and b.chute.is_valid(): b.chute.kill()
		b.rideau.position=Vector3(.09,-b.y+.054,-.32) if brisee else Vector3(0,b.hauteur*.57,-.184)
		b.rideau.rotation.x=1.53 if brisee else 0.
		b.rideau.scale=Vector3(.88,.52,.7) if brisee else Vector3.ONE
	buee(b,0.)
	if brisee and not barree:
		if not b.vent: _rafale(b)
		courants[id]=b
	else: courants.erase(id)
	if b.vent: b.vent.emitting=brisee and not barree

func restaurer(d: Dictionary) -> void:
	for id in etats.keys(): _appliquer(id,0,false)
	for id in d: _appliquer(id,d[id],false)
	for n in debris.get_children(): n.queue_free()
	for b in baies.values(): buee(b,0.)

func cible(j: Joueur) -> String:
	var choix:=""
	var score:=.72
	for id in baies:
		var b: Dictionary=baies[id]
		var v: Vector3=b.centre-j.position-Vector3.UP*1.32
		if v.length_squared()>5.5 or v.dot(b.normal)<.06: continue
		v.y=0.
		var note:=(-j.global_basis.z).dot(v.normalized())-.032*v.length()
		if note>score:
			choix=id
			score=note
	return choix

func clouer(j: Joueur, s: Dictionary) -> bool:
	var id:=cible(j)
	if id=="": return false
	var code:int=etats.get(id,0)
	if p.wendigo and p.wendigo.entree.id==id and p.wendigo.entree.temps>=p.wendigo.entree.IMPACT:
		# Le joueur ne peut pas matérialiser une traverse dans le corps.
		return true
	if code&BARRE:
		s.planches+=1
		p.quotidien._dire(j,"Planche récupérée.")
	elif s.planches<=0:
		p.quotidien._dire(j,"Il faut une planche. U pour bricoler.")
		return true
	else:
		s.planches-=1
		p.quotidien._dire(j,"Fenêtre barricadée. L pour déclouer.")
	modifier(id,code^BARRE)
	p.rpc_tous("_son",["choc_bois",baies[id].centre,-2.])
	p.bruit(j.position,14.)
	return true

func perte(o: Vector3) -> float:
	if courants.is_empty(): return 0.
	var nom:=p.lieux.dedans(o)
	var froid:=0.
	for b in courants.values():
		if b.nom==nom: froid+=.074+.15*(1.-smoothstep(1.,6.,o.distance_to(b.centre)))
	return minf(.52,froid)*(1.+.48*p.vivants.tempete)
