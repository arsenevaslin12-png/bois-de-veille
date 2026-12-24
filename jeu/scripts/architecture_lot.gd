extends RefCounted
## Fusion des pièces fixes par matière et par portée de visibilité.
## Le bois utilise des coordonnées métriques, continues entre les assemblages.
var surfaces := {}
var cube := BoxMesh.new()
var cylindre := CylinderMesh.new()
var faces: Array

func _init() -> void:
	cube.size = Vector3.ONE
	faces = cube.get_mesh_arrays()
	cylindre.radial_segments = 12
	cylindre.rings = 0
	cylindre.top_radius = .5
	cylindre.bottom_radius = .5
	cylindre.height = 1.

func ajouter(forme: Mesh, t: Transform3D, mat: Material) -> void:
	if not surfaces.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat)
		surfaces[mat] = st
	if forme==cube and mat.has_meta("aubier"):
		_debiter(surfaces[mat],t,mat.get_meta("aubier"))
	else:
		surfaces[mat].append_from(forme, 0, t)

# Dérouler le fil le long de la pièce, même si elle est en biais. Décaler
# la coupe par madrier pour supprimer les motifs qui se continuent sur le suivant.
func _debiter(st: SurfaceTool,t: Transform3D,vertical: bool) -> void:
	var d:=t.basis.get_scale().abs()
	var long:=d.max_axis_index()
	var r:=t.basis.orthonormalized()
	var k:=t.origin.dot(Vector3(18.731,21.943,16.597))
	var origine:=Vector2(fposmod(k*.714,1.),fposmod(k*.237,1.))
	for i in faces[Mesh.ARRAY_INDEX]:
		var point: Vector3=faces[Mesh.ARRAY_VERTEX][i]
		var n: Vector3=faces[Mesh.ARRAY_NORMAL][i]
		var axe:=n.abs().max_axis_index()
		var u: int=long if long!=axe else (axe+1)%3
		var v: int=3-u-axe
		if vertical:
			var tmp:=u
			u=v
			v=tmp
		var signe:=signf(r[u].cross(r[v]).dot(r*n))
		st.set_normal(r*n)
		st.set_tangent(Plane(r[u],signe))
		st.set_uv(origine+Vector2(point[u]*d[u],point[v]*d[v]))
		st.add_vertex(t*point)

func boite(taille: Vector3, centre: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	ajouter(cube, Transform3D(Basis.from_euler(rot) * Basis.from_scale(taille), centre), mat)

func barre(a: Vector3, b: Vector3, largeur: float, hauteur: float, mat: Material) -> void:
	var d := b - a
	var repere := Basis.looking_at(d, Vector3.RIGHT if absf(d.normalized().y) > .999 else Vector3.UP)
	ajouter(cube, Transform3D(repere * Basis.from_scale(Vector3(largeur, hauteur, d.length())), (a+b)*.5), mat)

func tube(a: Vector3, b: Vector3, rayon: float, mat: Material) -> void:
	var d := b - a
	var repere := Basis(Quaternion(Vector3.UP, d.normalized()))
	ajouter(cylindre, Transform3D(repere * Basis.from_scale(Vector3(rayon*2., d.length(), rayon*2.)), (a+b)*.5), mat)

func finir(parent: Node3D, distance := 0., ombres := true) -> MeshInstance3D:
	var m := ArrayMesh.new()
	for st in surfaces.values():
		st.commit(m)
	surfaces.clear()
	var v := MeshInstance3D.new()
	v.mesh = m
	v.visibility_range_end = distance
	v.visibility_range_end_margin = minf(distance * .1, 4.)
	if not ombres: v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(v)
	return v
