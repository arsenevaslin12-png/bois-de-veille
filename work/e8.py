from ed import ed
ed('scripts/secte_porteur.gd',('''	var os := StandardMaterial3D.new()
	os.albedo_color = [''','''	var os := ShaderMaterial.new()
	os.shader = load("res://ombres/os.gdshader")
	var ivoire: Color = ['''),('''	os.albedo_texture = load("res://tex/mur.jpg")
	os.uv1_triplanar = true
	os.uv1_scale = Vector3.ONE*3.
	os.roughness = .66
	os.cull_mode = BaseMaterial3D.CULL_DISABLED
''','''	os.set_shader_parameter("teinte",Vector3(ivoire.r,ivoire.g,ivoire.b)*.92)
'''),('			"masque","bois": m.material_override = os\n','			"masque","bois":\n				m.material_override = os\n				m.mesh = _ajuste(source.mesh)\n'),
('range(16,0,-1)','range(26,0,-1)'),('k/16.)','k/26.)'),('"finesse",300.','"finesse",400.'),('Vector3(1.5,1.45,1.35)','Vector3(1.12,1.10,1.06)'),
('static func _bure(','''static var _ajustes := {}
static func _ajuste(m: ArrayMesh) -> ArrayMesh: # le crâne épouse le visage
	if not _ajustes.has(m):
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size(): v[i] = Vector3(v[i].x*1.20,v[i].y+.004,v[i].z-.040)
		a[Mesh.ARRAY_VERTEX] = v
		var r := ArrayMesh.new()
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		_ajustes[m] = r
	return _ajustes[m]

static func _bure('''))
s=open('../jeu/ombres/bure.gdshader',encoding='utf8').read(); s=s.replace("smoothstep(.62,.45,r.y)*smoothstep(.48,.66,b3(r*24.))*givre","smoothstep(.60,.22,r.y)*smoothstep(.40,.85,b3(r*15.)*.6+b3(r*47.)*.4)*givre*.6"); open('../jeu/ombres/bure.gdshader','w',encoding='utf8',newline='\n').write(s)
ed('scripts/carnage.gd',('''		_mat_os = StandardMaterial3D.new()
		_mat_os.albedo_color = Color(.62, .47, .36)
		_mat_os.roughness = .38
		_mat_os.uv1_triplanar = true
		_mat_os.albedo_texture = load("res://tex/mur.jpg")
''','''		_mat_os = ShaderMaterial.new()
		_mat_os.shader = load("res://ombres/os.gdshader")
		_mat_os.set_shader_parameter("teinte", Vector3(.55, .42, .32))
		_mat_os.set_shader_parameter("sang", .9)
'''),('static var _mat_os: StandardMaterial3D','static var _mat_os: ShaderMaterial'))
ed('scripts/grottes.gd',('''	var mo := StandardMaterial3D.new()
	mo.albedo_color = Color(.62, .54, .41)
	mo.roughness = .72
	mo.vertex_color_use_as_albedo = false
	mo.uv1_triplanar = true
	mo.albedo_texture = load("res://tex/mur.jpg")
	mo.uv1_scale = Vector3.ONE * 2.
''','''	var mo := ShaderMaterial.new()
	mo.shader = load("res://ombres/os.gdshader")
	mo.set_shader_parameter("teinte", Vector3(.56, .48, .36))
	mo.set_shader_parameter("sang", .25)
'''))
