extends RefCounted
## Garder la composante tangentielle de la glisse, même dans un coin.
const LIMITE := 205.0
const DEBUT := 187.0

static func freiner(p: Vector3, v: Vector3, dt: float) -> Vector3:
	for axe in [0, 2]:
		var cote := signf(p[axe])
		var sortant: float = v[axe] * cote
		if sortant <= 0.: continue
		var distance := absf(p[axe])
		var poids := smoothstep(DEBUT, LIMITE, distance)
		var vitesse := sortant * exp(-dt * 6. * poids)
		v[axe] = cote * minf(vitesse, maxf(0., LIMITE - distance) * 2.)
	return v

static func contenir(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x,-LIMITE,LIMITE), p.y, clampf(p.z,-LIMITE,LIMITE))

static func installer(monde: Node3D) -> void:
	# Piquets de mélèze et doubles bagues ocre. Trois lots pour toute la vallée.
	var bois := CylinderMesh.new()
	bois.top_radius = .047
	bois.bottom_radius = .069
	bois.height = 2.45
	bois.radial_segments = 8
	bois.rings = 1
	bois.material = Outils.pbr("vieuxbois", 2., Color(.52,.38,.26))
	var bague := CylinderMesh.new()
	bague.top_radius = .055
	bague.bottom_radius = .057
	bague.height = .105
	bague.radial_segments = 8
	bague.rings = 1
	bague.material = Outils.pbr("", 1., Color(.95,.23,.055))
	var chapeau := SphereMesh.new()
	chapeau.radius = .067
	chapeau.height = .082
	chapeau.radial_segments = 8
	chapeau.rings = 4
	chapeau.material = Outils.pbr("", 1., Color(.85,.89,.93))
	var poses: Array[Transform3D] = []
	for cote in 4:
		var b := Basis(Vector3.UP, cote * PI * .5)
		for i in 41:
			var p := b * Vector3(-205. + 10. * i, 0., 205.)
			p.y = monde.sol(p.x, p.z)
			poses.append(Transform3D(b * Basis(Vector3.FORWARD, .042 * sin(float(i*9+cote))), p))
	for modele in [bois, bague, chapeau]:
		var hauteurs := [.88] if modele == bois else [1.71,1.93] if modele == bague else [2.105]
		var lot := MultiMesh.new()
		lot.transform_format = MultiMesh.TRANSFORM_3D
		lot.mesh = modele
		lot.instance_count = poses.size() * hauteurs.size()
		var index := 0
		for pose in poses:
			for h in hauteurs:
				lot.set_instance_transform(index, pose.translated_local(Vector3.UP * h))
				index += 1
		var objet := MultiMeshInstance3D.new()
		objet.multimesh = lot
		objet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		monde.add_child(objet)
