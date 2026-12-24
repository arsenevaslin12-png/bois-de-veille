extends "../chutes/controle.gd"
## Suivre les extrémités du lièvre, indépendamment de la caméra.
func _tester() -> void:
	p=Partie.new()
	_sol_de_la_vallee()
	var b:=Bete.new(p,"lievre",Vector3.ZERO)
	root.add_child(b)
	b.rotation=Vector3.ZERO
	b.position=Vector3.ZERO
	var sk:=b.sk
	var maillage:MeshInstance3D=Outils.mailles(b.modele)[0]
	var liaison:=[]
	for j in maillage.skin.get_bind_count():
		var nom:=maillage.skin.get_bind_name(j)
		liaison.append(sk.find_bone(nom) if nom!="" else maillage.skin.get_bind_bone(j))
	var banc:=preload("res://outils/allures.gd").new()
	var sommets:=banc._echantillons(b)
	var abdo:=INF
	var mini:=INF
	var maximum:=-INF
	var avance:=-INF
	var extension:=-INF
	var hauteur_max:=-INF
	var masses:=[]
	for i in maillage.mesh.get_surface_count():
		var mat:=maillage.mesh.surface_get_material(i)
		if i>0 and mat.resource_name!="Membres-hiver":continue
		masses.append(maillage.mesh.surface_get_arrays(i))
	for k in 24:
		b.poser_cycle(7.,k/24.)
		b.posture._process_modification()
		var poses:=[]
		for j in liaison.size():
			poses.append(sk.global_transform*sk.get_bone_global_pose(liaison[j])*maillage.skin.get_bind_pose(j))
		var pattes:=[]
		for i in 4:
			var point:=Vector3.ZERO
			for s in sommets[i]: point+=banc._point(b,s)
			pattes.append(point/sommets[i].size())
		var avant:float=(pattes[0].z+pattes[1].z)*.5
		var arriere:float=(pattes[2].z+pattes[3].z)*.5
		avance=maxf(avance,arriere-avant)
		extension=maxf(extension,avant-arriere)
		var bas:=INF
		for i in masses.size():
			var a:Array=masses[i]
			var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
			var ind:PackedInt32Array=a[Mesh.ARRAY_BONES]
			var n:=int(w.size()/v.size())
			for m in v.size():
				var pt:=Vector3.ZERO
				for l in n:
					var j:=m*n+l
					pt+=(poses[ind[j]]*v[m])*w[j]
				if i==0: abdo=minf(abdo,pt.y)
				bas=minf(bas,pt.y)
		mini=minf(mini,bas)
		hauteur_max=maxf(hauteur_max,bas)
		print("BOND %02d | sol %5.1f | mains %6.1f | arrière %6.1f mm"%[k,1000.*bas,1000.*avant,1000.*arriere])
	print("LIÈVRE marge ventre %.1f mm, point bas %.1f, suspension %.1f, dépassement %.1f, extension %.1f mm"%[abdo*1000.,mini*1000.,hauteur_max*1000.,avance*1000.,extension*1000.])
	b.free()
	_liberer_banc()
	quit(0 if masses.size()==2 and mini>=-.011 and abdo>.035 and avance>.025 and extension>.36 and hauteur_max>.026 else 1)
