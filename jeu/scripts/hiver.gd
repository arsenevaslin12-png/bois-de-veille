extends Node3D
## Les nappes occupent les creux du ruisseau. Leurs centres suivent le lit,
## leur densité dépend de l'heure. Aucune source sonore en boucle.
var p: Partie
var nappes: Array[FogVolume] = []
var mat := FogMaterial.new()
var papillons: Array[Node3D] = []
var souffle := 2.4
var riviere := 0.
var feu := 0.
var mise_a_jour := 0.
var foyer := Vector3.INF
var rives: Array[Vector3] = []
var ailes: Array[MeshInstance3D] = []

func installer(partie: Partie) -> void:
	p=partie
	mat.albedo=Color(.78,.86,.92)
	mat.edge_fade=2.2
	mat.height_falloff=.56
	var lit: Array=p.monde.c.ruisseau
	var precedent:=Vector3.INF
	for q in lit:
		var centre:=Vector3(q[0],q[2],q[1])
		if centre.distance_squared_to(precedent)<110.: continue
		precedent=centre
		rives.append(centre)
		var n:=FogVolume.new()
		n.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		n.position=centre+Vector3.UP*1.35
		n.size=Vector3(26.,5.6,29.)
		n.material=mat
		n.visible=false
		add_child(n)
		nappes.append(n)
	# De petits papillons de nuit attirés par la lumière, dont les ailes se replient.
	var aile := SphereMesh.new()
	aile.radial_segments=6
	aile.rings=3
	aile.radius=.009
	aile.height=.028
	var teinte:=Outils.pbr("",1.,Color(.69,.53,.27))
	aile.material=teinte
	for i in 7:
		var n:=Node3D.new()
		add_child(n)
		papillons.append(n)
		n.hide()
		for s in [-1,1]:
			var m:=MeshInstance3D.new()
			m.mesh=aile
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(m)
			m.scale=Vector3(1.,1.,.12)
			m.position.x=.007*s
			ailes.append(m)

func actualiser(dt: float) -> void:
	var j := p.moi
	var o := j.global_position
	mise_a_jour -= dt
	feu -= dt
	riviere -= dt
	souffle -= dt
	if mise_a_jour<=0.:
		mise_a_jour=.35
		var h:=p.ciel.heure
		var force: float=smoothstep(5.8,7.3,h)*(1.-smoothstep(8.,10.4,h))
		mat.density=.098*force
		var eau:=Vector3.INF
		for i in nappes.size():
			var d:=o.distance_squared_to(rives[i])
			nappes[i].visible=force>.015 and d<10816.
			if d<225. and d<o.distance_squared_to(eau): eau=rives[i]
		if riviere<=0. and eau.is_finite():
			Sons.jouer("ruisseau",eau,-9.,1.,21.)
			riviere=randf_range(24.,38.)
		foyer=Vector3.INF
		for f in p.lieux.foyers:
			if f.feu>0. and o.distance_squared_to(f.pos)<110. and o.distance_squared_to(f.pos)<o.distance_squared_to(foyer): foyer=f.pos
		if foyer.is_finite() and feu<=0.:
			Sons.jouer("feu",foyer,-6.,1.,11.)
			feu=randf_range(21.,34.)
		for insecte in papillons: insecte.visible=foyer.is_finite()
	if foyer.is_finite():
		for i in papillons.size():
			var t:=p.t_jeu*(1.71+i*.096)+i*4.74
			var rayon:=.36+.19*sin(1.7*t)+.18*(i%3)
			var n:=papillons[i]
			n.global_position=foyer+Vector3(cos(t)*rayon,.77+.28*sin(1.67*t)+.083*sin(5.7*t),sin(t*1.07)*rayon)
			n.rotation=Vector3(.4*sin(t*4.),-t,.72)
			var angle:=.85+.71*cos(t*31.)
			ailes[2*i].rotation.y=angle
			ailes[2*i+1].rotation.y=-angle
	if souffle<=0.:
		souffle=randf_range(1.35,1.81) if j.court else randf_range(3.2,5.3)
		if j.vivant() and p.lieux.dedans(o)=="" and not p.pres_du_feu(o) and j.cam.current:
			var dir := -j.cam.global_basis.z
			var bouche:=j.cam.global_position+dir*.32-Vector3.UP*.17+j.cam.global_basis.x*.052
			Effets.nuage(self,bouche,.25,Color(.82,.89,.95,.077),dir*.7+Vector3.UP*.14,6)
