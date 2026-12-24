extends "../chutes/controle.gd"
func _tester()->void:
	p=Partie.new()
	_sol_de_la_vallee()
	var b:=Bete.new(p,"renard",Vector3.ZERO)
	root.add_child(b)
	b.rotation=Vector3.ZERO
	b.position=Vector3.ZERO
	var sk:=b.sk
	var maillage:MeshInstance3D=Outils.mailles(b.modele)[0]
	b.poser_cycle(7.4,22./24.)
	b.posture._process_modification()
	var poses:=[]
	var origines:=[]
	var noms:=[]
	for j in maillage.skin.get_bind_count():
		var nom:=maillage.skin.get_bind_name(j)
		var id:=sk.find_bone(nom) if nom!="" else maillage.skin.get_bind_bone(j)
		poses.append(sk.global_transform*sk.get_bone_global_pose(id)*maillage.skin.get_bind_pose(j))
		origines.append(sk.global_transform*sk.get_bone_global_rest(id)*maillage.skin.get_bind_pose(j))
		noms.append(nom)
	var a:=maillage.mesh.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
	var ind:PackedInt32Array=a[Mesh.ARRAY_BONES]
	var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var n:=int(w.size()/v.size())
	var pts:=PackedVector3Array()
	var init:=PackedVector3Array()
	var os:=[]
	for i in v.size():
		var q:=Vector3.ZERO
		var texte:=""
		for k in n:
			var j:=i*n+k
			q+=(poses[ind[j]]*v[i])*w[j]
			if w[j]>.1: texte+=str(noms[ind[j]]," ",snappedf(w[j],.01)," ")
		pts.append(q)
		init.append(origines[ind[i*n]]*v[i])
		os.append(texte)
	var d:=[]
	for i in range(0,idx.size(),3):
		for j in 3:
			var u:=idx[i+j]
			var t:=idx[i+(j+1)%3]
			if minf(pts[u].z,pts[t].z)>-.24:continue
			d.append([pts[u].distance_to(pts[t]),init[u],os[u],init[t],os[t]])
	d.sort_custom(func(x,y):return x[0]>y[0])
	for k in range(0,50,3): print(d[k])
	b.free()
	_liberer_banc()
	quit()
