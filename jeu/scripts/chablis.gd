extends Node3D
## Racines apparentes, arbres déracinés et bois mort. Les amas sont regroupés par parcelle.
var monde: Monde
var rng := RandomNumberGenerator.new()
var lots := {}
var modeles := []
var solides := StaticBody3D.new()
var obstacles := {}
var troncs := 0

func installer(m: Monde, lieux: Lieux) -> void:
	monde = m
	rng.seed = 7839
	solides.set_meta("matiere", "bois")
	add_child(solides)
	modeles.append([racine(), Outils.pbr("ecorce", 1., Color(.42,.345,.27))])
	for nom in ["dead_tree_trunk", "root_cluster_01", "dry_branches_medium_01"]:
		var o := Outils.modele(nom)
		var mesh: Mesh = Outils.mailles(o)[0].mesh
		modeles.append([mesh, Outils.enneiger(mesh.surface_get_material(0), .54 if nom == "dead_tree_trunk" else .18, false, Color(.72,.67,.60))])
		o.free()
	for i in int(m.c.narbres):
		if m.absents.has(i) or m.rayon(i) < .166: continue
		var p := Vector3(m.A[i*6],m.A[i*6+1],m.A[i*6+2])
		var r := minf(.32, m.rayon(i))
		for j in rng.randi_range(3,5):
			var a := m.A[i*6+4] + j * 1.53 + rng.randf_range(-.4,.4)
			var u := Vector3(cos(a),0,sin(a))
			var fin := p + u * clampf(r * rng.randf_range(3.1,5.25),.50,1.50)
			fin.y = m.sol(fin.x,fin.z) - .128
			if absf(fin.y-p.y) > .84: continue
			var debut := p + Vector3.UP * r * .68
			var mi := debut.lerp(fin,.51) + u.cross(Vector3.UP) * rng.randf_range(-.09,.09)
			mi.y = m.sol(mi.x,mi.z) + r * .022
			tige(debut,mi,r*.50)
			tige(mi,fin,r*.29)
	for essai in 1450:
		if troncs >= 132: break
		var a := rng.randf_range(-PI,PI)
		var u := Vector3(cos(a),0,sin(a))
		var p := Vector3(rng.randf_range(-196,196),0,rng.randf_range(-196,196))
		var l := rng.randf_range(4.65,8.35)
		var q := p + u * l
		p.y = m.sol(p.x,p.z)
		q.y = m.sol(q.x,q.z)
		if absf(p.y - q.y) > l * .55: continue
		var passe := true
		for i in 12:
			var f := p.lerp(q,i/11.)
			var v := m.voie(f.x,f.z)
			if absf(v.x) < 4.9 or v.y < 2.45 or v.z < 1.2 or not lieux.libre(f.x,f.z,1.95) or m.falaises.bloque(f.x,f.z,.85):
				passe = false
				break
			if absf(m.sol(f.x,f.z)-f.y) > .41 or bloque(f.x,f.z,1.1):
				passe = false
				break
		if passe: coucher(p,q)
	for k in lots:
		var instances: Array = lots[k]
		var o := monde.multi(modeles[k.z][0], instances.size())
		for j in instances.size(): o.multimesh.set_instance_transform(j, instances[j])
		o.material_override = modeles[k.z][1]
		o.visibility_range_end = 39. if k.z == 0 else 76.
		o.visibility_range_end_margin = 4.
		if k.z == 0 or k.z == 3: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lots.clear()

func racine() -> ArrayMesh:
	# La première section est enterrée dans le collet, la pointe dans la litière.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var u := i / 3.
		for j in 7:
			var a := j * TAU / 6.
			var r := (1.-.50*u) * (1. + .075*cos(a*3.+4.*u))
			st.set_uv(Vector2(u*.72,j/6.))
			st.set_normal(Vector3(.08,cos(a),sin(a)).normalized())
			st.add_vertex(Vector3(u*1.14-.07,cos(a)*r+.12*sin(PI*u),sin(a)*r+.25*sin(PI*u)))
			if i and j:
				var k := i*7+j
				for v in [k-8,k-1,k,k-8,k,k-7]: st.add_index(v)
	st.generate_tangents()
	return st.commit()

func poser(k: int, b: Basis, p: Vector3) -> void:
	var cle := Vector3i(floori(p.x/24.),floori(p.z/24.),k)
	if not lots.has(cle): lots[cle] = []
	lots[cle].append(Transform3D(b,p))

func tige(p: Vector3, q: Vector3, r: float) -> void:
	var x := (q-p).normalized()
	var z := x.cross(Vector3.UP).normalized()
	if z.length_squared() < .9: z = Vector3.RIGHT
	poser(0,Basis(x*p.distance_to(q),z.cross(x)*r,z*r),p)

func coucher(p: Vector3, q: Vector3) -> void:
	troncs += 1
	var x := (q-p).normalized()
	var z := x.cross(Vector3.UP).normalized()
	var y := z.cross(x)
	var r := rng.randf_range(.19,.34)
	var l := q.distance_to(p)
	var tr := Basis(x,y,z)
	var base := p + y * (r + .09)
	var bout := q + y * r * .56
	var centre := base.lerp(bout,.5)
	poser(1, Basis(Quaternion(Vector3.RIGHT,(bout-base).normalized())) * Basis.from_scale(Vector3(l/3.04,r/.14,r/.14)),centre-y*r*.82)
	# Galette de terre arrachée, réseau de racines brisées et branches latérales.
	poser(2, Basis(z,y,-x).scaled(Vector3.ONE * (r*2.7)),p-x*.18-y*.08)
	for j in 11:
		var a := rng.randf_range(-.48,PI+.48)
		var f := (y*sin(a)+z*cos(a))*rng.randf_range(.66,1.36)
		var d := base + f - x*rng.randf_range(.15,.55)
		tige(base,d,r*rng.randf_range(.24,.56))
		tige(d,d+f*.42+x*rng.randf_range(-.4,.32),r*.13)
	for j in 7:
		var a := rng.randf_range(.13,.96)
		var e := base.lerp(bout,a)
		var s := -1. if j%2 else 1.
		var fin := e + z*s*rng.randf_range(.28,.92) + y*rng.randf_range(.04,.48) + x*.38
		tige(e,fin,r*.34)
		if j%2: poser(3,tr.rotated(x,s*.89),fin)
	var c := CollisionShape3D.new()
	var forme := CapsuleShape3D.new()
	forme.radius = r
	forme.height = l
	c.shape = forme
	c.transform = Transform3D(Basis(Quaternion(Vector3.UP,(bout-base).normalized())),centre)
	solides.add_child(c)
	var galette := CollisionShape3D.new()
	var disque := CylinderShape3D.new()
	disque.radius = r*2.5
	disque.height = .51
	galette.shape = disque
	galette.transform = Transform3D(Basis(Quaternion(Vector3.UP,x)),base-x*.2)
	solides.add_child(galette)
	for i in ceili(l*2.)+1:
		var pt := p.lerp(q, minf(1.,i*.5/l))
		var cle := Vector2i(floori(pt.x/8.),floori(pt.z/8.))
		for a in range(-1,2):
			for b in range(-1,2):
				var case := cle+Vector2i(a,b)
				if not obstacles.has(case): obstacles[case]=[]
				obstacles[case].append(Vector3(pt.x,pt.z,r*2.7 if i==0 else r+.07))

func bloque(x: float, z: float, marge: float) -> bool:
	var cle := Vector2i(floori(x/8.),floori(z/8.))
	if not obstacles.has(cle): return false
	for v in obstacles[cle]:
		if Vector2(v.x-x,v.y-z).length_squared() < (v.z+marge)*(v.z+marge): return true
	return false
