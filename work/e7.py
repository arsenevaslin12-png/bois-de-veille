import re
from ed import ed
f='../jeu/scripts/secte_porteur.gd'; t=open(f,encoding='utf8',newline='').read(); crlf='\r\n' in t; t=t.replace('\r\n','\n')
def q(a,b,n=1):
    global t
    assert t.count(a)==n,(t.count(a),a[:80]); t=t.replace(a,b)
q('		if nom in ["TR_Charbon","BV_Tricot","TR_Laine","TR_Goudron"]: continue\n','')
i=t.index("			if nom==\"BV_Visage\":"); j=t.index("			elif \"Corn\" in nom:"); t=t[:i]+"			if nom==\"BV_Visage\":\n				mat = mat.duplicate() # le froid et la faim : teint gris, un peu cireux\n				mat.albedo_color = mat.albedo_color*[Color(.86,.84,.82),Color(.92,.88,.84),Color(.80,.80,.80),Color(.95,.90,.88),Color(.84,.82,.82),Color(.78,.78,.79)][rang]\n"+t[j:]
q("""			var points: PackedVector3Array = tab[Mesh.ARRAY_VERTEX]
			for j in points.size():
				var v := points[j]
				var k_epaule := smoothstep(.3,.55,v.y)
				v.x *= 1.-.145*k_epaule
				v.z *= 1.-.18*k_epaule
				v.y -= .044*k_epaule
				points[j] = v
			tab[Mesh.ARRAY_VERTEX] = points
""","")
q("			# Les épaules tombent à l'intérieur de la pèlerine. La couture du\n			# trappeur seule ressortirait à travers la fourrure en flexion.\n","")
q("	masque.mesh = tissus[n][0]\n	manteau.mesh = tissus[n][1]\n","")
q("	for m in [corps,masque,manteau]:\n","	for m in [corps]+habits.values():\n")
q("	masque = _ancrer(\"head\")\n	manteau = _ancrer(\"spine_03\")\n","	_vetir()\n")
q("func _ancrer(os: String) -> MeshInstance3D:","""var habits := {}
var nocturne := -1
static var _patron: Node3D
static var _poils: Array = []
static func _poil(m: ArrayMesh, l: float) -> ArrayMesh: # la peau de loup garde ses vrais poils
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c := PackedFloat32Array()
	var ta := PackedFloat32Array()
	for i in v.size():
		var d := (Vector3.DOWN-n[i]*Vector3.DOWN.dot(n[i])+Vector3(v[i].x,0.,v[i].z)*.35)
		d = (d-n[i]*d.dot(n[i])).normalized()
		c.append_array([v[i].x,v[i].y,v[i].z,l*(.7+.5*sin(v[i].x*23.+v[i].z*17.)*sin(v[i].y*19.))])
		ta.append_array([d.x,d.y,d.z,1.])
	a[Mesh.ARRAY_CUSTOM0] = c
	a[Mesh.ARRAY_TANGENT] = ta
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return r

static func _bure(c: Color) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load("res://ombres/bure.gdshader")
	s.set_shader_parameter("laine",load("res://tex/laine.jpg"))
	s.set_shader_parameter("laine_n",load("res://tex/laine_n.jpg"))
	s.set_shader_parameter("teinte",Vector3(c.r,c.g,c.b))
	return s

## Le jour, des gens du coin en vieux manteaux. La nuit, la cape, la peau de bête et le crâne.
func _vetir() -> void:
	if not _patron: _patron = Outils.modele("secte_habits")
	var sombres := [Color(.075,.062,.050),Color(.110,.072,.045),Color(.060,.060,.066),Color(.050,.058,.050),Color(.115,.040,.032),Color(.090,.082,.070)]
	var peaux := [Color(.30,.27,.24),Color(.21,.16,.12),Color(.42,.40,.38),Color(.16,.14,.13),Color(.11,.095,.09),Color(.34,.27,.20)]
	var os := StandardMaterial3D.new()
	os.albedo_color = [Color(.66,.58,.45),Color(.52,.45,.36),Color(.70,.66,.58),Color(.46,.39,.31),Color(.74,.66,.52),Color(.58,.50,.40)][rang]
	os.albedo_texture = load("res://tex/mur.jpg")
	os.uv1_triplanar = true
	os.uv1_scale = Vector3.ONE*3.
	os.roughness = .66
	os.cull_mode = BaseMaterial3D.CULL_DISABLED
	for source in Outils.mailles(_patron):
		var nom := str(source.name)
		if nom=="bois" and rang!=4: continue
		var m := MeshInstance3D.new()
		m.name = "Habit_"+nom
		m.mesh = source.mesh
		m.skin = source.skin
		match nom:
			"cape","capuche": m.material_override = _bure(sombres[rang])
			"pans": m.material_override = _bure(Color(TEINTES[rang])*.55)
			"masque","bois": m.material_override = os
			"pelisse":
				if _poils.is_empty(): _poils.append(_poil(source.mesh,.052))
				m.mesh = _poils[0]
				var avant: ShaderMaterial = null
				for k in range(16,0,-1):
					var s := ShaderMaterial.new()
					s.shader = load("res://ombres/pelage.gdshader")
					s.set_shader_parameter("couche",k/16.)
					s.set_shader_parameter("teinte",Vector3(peaux[rang].r,peaux[rang].g,peaux[rang].b))
					s.set_shader_parameter("finesse",300.)
					s.set_shader_parameter("pointe",Vector3(1.5,1.45,1.35))
					s.next_pass = avant
					avant = s
				m.material_override = avant
		humain.sk.add_child(m)
		m.skeleton = m.get_path_to(humain.sk)
		m.visibility_range_end = 122. if nom!="pelisse" else 45.
		habits[nom] = m
	manteau = habits.cape
	masque = habits.masque
	costume(false)

func costume(nuit: bool) -> void:
	if nocturne==int(nuit): return
	nocturne = int(nuit)
	for n in habits: habits[n].visible = nuit and n!="pans" or not nuit and n=="pans" and rang in [0,2,4,5]
	for f in formes.size(): # le bonnet disparaît sous la capuche
		for k in formes[f].get_surface_count():
			var c: String = noms_formes[f][k]
			if c in ["TR_Charbon","BV_Tricot","TR_Laine","TR_Goudron"]: corps.set_surface_override_material(k,_invisible if nuit and f==niveau else null)
	niveau = -1

func _ancrer(os: String) -> MeshInstance3D:""")
q("			formes[n].surface_set_material(formes[n].get_surface_count()-1,mat)\n","			formes[n].surface_set_material(formes[n].get_surface_count()-1,mat)\n			noms_formes[n].append(nom)\n")
q("var formes: Array[ArrayMesh] = []\n","var formes: Array[ArrayMesh] = []\nvar noms_formes := [[],[],[]]\nstatic var _invisible: StandardMaterial3D\n")
q("	corps.mesh = formes[n]\n","""	corps.mesh = formes[n]
	if not _invisible:
		_invisible = StandardMaterial3D.new()
		_invisible.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_invisible.albedo_color = Color(0,0,0,0)
	for k in formes[n].get_surface_count(): corps.set_surface_override_material(k,_invisible if nocturne==1 and noms_formes[n][k] in ["TR_Charbon","BV_Tricot","TR_Laine","TR_Goudron"] else null)
""")
i=t.index("	for f in formes.size(): # le bonnet"); j=t.index("	niveau = -1\n",i); t=t[:i]+t[j:]
q("	manteau.scale.y = 1.-(.31*repos_actif if accroupi else 0.)\n	manteau.rotation.x = -.019*minf(2.,absf(humain.vis))+.025*sin(humain.ph*TAU)*minf(1.,absf(humain.vis))\n","")
q("	var accroupi:= tache in [\"cuisine\",\"dort\",\"prie\",\"repare\"]\n","")
open(f,'w',encoding='utf8',newline='').write(t.replace('\n','\r\n') if crlf else t)
s=open('../jeu/scripts/secte.gd',encoding='utf8').read(); i=s.index('func _incarner(dt: float, force := false) -> void:'); print(s[i:i+1700])
