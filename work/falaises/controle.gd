extends SceneTree

# Utiliser la carte chargée sans lancer de caméra ni modifier la partie.
class Terrain:
	var c := {}
	var h := PackedFloat32Array()
	var v := PackedFloat32Array()
	var n := 0
	var pas := 1.
	func _init() -> void:
		c = JSON.parse_string(lire("carte.json").get_string_from_utf8())
		h = lire("sol.bin").to_float32_array()
		v = lire("voie.bin").to_float32_array()
		n = roundi(sqrt(h.size()))
		pas = (n-1)/420.
	func lire(f: String) -> PackedByteArray:
		return FileAccess.get_file_as_bytes("res://carte/"+f)
	func tx(nom: String) -> Texture2D:
		return load("res://tex/"+nom+".jpg")
	func sol(x: float, z: float) -> float:
		var a := clampf((x+210.)*pas,0.,n-1.001)
		var b := clampf((z+210.)*pas,0.,n-1.001)
		var k := int(b)*n+int(a)
		return lerpf(lerpf(h[k],h[k+1],a-int(a)),lerpf(h[k+n],h[k+n+1],a-int(a)),b-int(b))
	func voie(x: float, z: float) -> Vector4:
		var k := (clampi(roundi((z+210.)*pas),0,n-1)*n+clampi(roundi((x+210.)*pas),0,n-1))*4
		return Vector4(v[k],v[k+1],v[k+2],v[k+3])
	func pente(x: float,z: float) -> float:
		return Vector2(sol(x+1.,z)-sol(x-1.,z),sol(x,z+1.)-sol(x,z-1.)).length()*.5
	func neige(_x: float,_z: float) -> float:
		return .17

func _initialize() -> void:
	call_deferred("_tester")

func _tester() -> void:
	var m := Terrain.new()
	var f = load("res://scripts/falaises.gd").new()
	root.add_child(f)
	var depart := Time.get_ticks_msec()
	f.installer(m,null)
	print("Installation ",Time.get_ticks_msec()-depart," ms. Barres ",f._barres.size(),", gros blocs ",f.nb_blocs,", autres ",f.nb_cailloux)
	var loc := []
	for o in f.get_children():
		if o is MeshInstance3D:
			var p: Vector3 = o.position
			var d: Vector3 = o.basis.z.normalized()
			var b: AABB = o.mesh.get_aabb()
			var n: Vector3 = p+d*b.end.z*o.scale.z
			var y: float = p.y+b.end.y*o.scale.y
			loc.append([p.x,p.y,p.z,d.x,d.z,b.size.x*o.scale.x,b.size.z*o.scale.z,y,m.sol(p.x,p.z),m.sol(n.x,n.z)])
	print("Premières falaises ",loc.slice(0,4))
	var fichier := FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	fichier.store_string(JSON.stringify(loc))
	fichier.close()
	var collisions := 0
	var controles := 0
	for r in m.c.routes:
		var chemin: Array = r[1]
		for k in range(1,chemin.size()):
			var a := Vector2(chemin[k-1][0],chemin[k-1][1])
			var b := Vector2(chemin[k][0],chemin[k][1])
			for i in 12:
				var p := a.lerp(b,i/12.)
				if f.bloque(p.x,p.y,1. if r[0] == "sentier" else 2.45):
					collisions += 1
				controles += 1
	print("Contrôles des axes avec marge ",controles,". Empiètements ",collisions)
	print("Combien d'obstacles reconnus à leur centre ? ",Array(f._barres).filter(func(p): return f.bloque(p.x,p.y,0.)).size())
	f.free()
	quit(1 if collisions > 0 else 0)
