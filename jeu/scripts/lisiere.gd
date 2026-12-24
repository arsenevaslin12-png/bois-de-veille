extends Node3D
## Touffes de graminées sèches. Les racines suivent l'épaisseur de neige locale.
## Une poignée de maillages partagés, sans corps physique ni carte transparente.
var rng := RandomNumberGenerator.new()

func touffe() -> ArrayMesh:
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 23:
		var az := rng.randf_range(-PI,PI)
		var d := Vector3(sin(az),0.,cos(az))
		var cote := d.cross(Vector3.UP)
		var h := rng.randf_range(.15,.43)
		var port := rng.randf_range(.20,1.04)
		var large := rng.randf_range(.004,.012)
		var racine := d*rng.randf_range(0.,.10) - Vector3.UP*.042
		var variation := rng.randf_range(.63,1.18)
		var sec := Color(.63,.49,.30).lerp(Color(.78,.68,.46),rng.randf())*variation
		for k in 4:
			var u := float(k)/3.
			var centre := racine + Vector3.UP*h*(u-.48*port*u*u*u)+d*(h*port*(.3*u+.63*u*u))
			var ecart := cote.rotated(Vector3.UP, .57*u)*large*(1.-.94*u)
			var n := (Vector3.UP*(.46+.76*u)-d*.74).normalized()
			for signe in [-1,1]:
				outil.set_normal(n)
				outil.set_color(Color(sec*(.32+.68*u),1.))
				outil.add_vertex(centre+ecart*signe)
			if k:
				var p := 8*i+2*k
				for v in [p-2,p,p+1,p-2,p+1,p-1]: outil.add_index(v)
	return outil.commit()

func installer(m: Monde, li: Lieux) -> void:
	rng.seed = 604211
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .92
	mat.backlight_enabled = true
	mat.backlight = Color(.39,.30,.21)
	var mailles := [touffe(),touffe(),touffe()]
	var lots := {}
	for i in 6700:
		var x := rng.randf_range(-203.,203.)
		var z := rng.randf_range(-203.,203.)
		if i<1820:
			var route: Array = m.c.routes[i%7][1]
			var k := rng.randi_range(1,route.size()-2)
			var d := Vector2(route[k+1][0]-route[k-1][0],route[k+1][1]-route[k-1][1]).normalized()
			var ecart := (3.85 if i%7==0 else .96)+rng.randf_range(0.,1.62)
			if rng.randf()<.5: ecart *= -1.
			x = route[k][0]-d.y*ecart
			z = route[k][1]+d.x*ecart
		if not li.libre(x,z,1.4) or m.pente(x,z)>.94 or m.falaises.bloque(x,z,.05): continue
		var force := rng.randf_range(.48,1.05)
		for a in rng.randi_range(2,6):
			var u := x+rng.randfn(0.,.38)
			var v := z+rng.randfn(0.,.33)
			var q := m.voie(u,v)
			if absf(q.x)<3.24 or q.y<.63 or q.z<.16 or q.w>.87 or m.neige(u,v)>.285: continue
			var h := m.sol(u,v)+m.neige(u,v)*.67
			var cle := Vector3i(floori(u/18.),floori(v/18.),rng.randi_range(0,2))
			if not lots.has(cle): lots[cle]=[]
			var taille := force*rng.randf_range(.62,1.06)
			var repere := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*taille)
			lots[cle].append(Transform3D(repere,Vector3(u,h,v)))
	var total := 0
	for k in lots:
		var lot := MultiMesh.new()
		lot.transform_format = MultiMesh.TRANSFORM_3D
		lot.mesh = mailles[k.z]
		lot.instance_count = lots[k].size()
		total+=lot.instance_count
		for idx in lot.instance_count: lot.set_instance_transform(idx,lots[k][idx])
		var objet := MultiMeshInstance3D.new()
		objet.multimesh = lot
		objet.material_override = mat
		objet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		objet.visibility_range_end = 31.
		objet.visibility_range_end_margin = 3.
		add_child(objet)
	print("Touffes sèches : ",total)
