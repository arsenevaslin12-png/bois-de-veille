extends "../chutes/controle.gd"
func _tester() -> void:
	p=Partie.new()
	_sol_de_la_vallee()
	for e in ["lievre","loup","cerf","sanglier","renard"]:
		var b:=Bete.new(p,e,Vector3.ZERO)
		root.add_child(b)
		b.rotation=Vector3.ZERO
		b.position=Vector3.ZERO
		var sk:=b.sk
		var mesh:MeshInstance3D=Outils.mailles(b.modele)[0]
		var ids:=[]
		var initial:=[]
		for j in mesh.skin.get_bind_count():
			var nom:=mesh.skin.get_bind_name(j)
			var id:=sk.find_bone(nom) if nom!="" else mesh.skin.get_bind_bone(j)
			ids.append(id)
			initial.append(sk.global_transform*sk.get_bone_global_rest(id)*mesh.skin.get_bind_pose(j))
		var a:=mesh.mesh.surface_get_arrays(0)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var ind:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var n:=int(ind.size()/v.size())
		for vitesse:float in [b.S.marche,b.S.fuite]:
			var pire:=INF
			var os:=""
			var rel:=Vector3.ZERO
			for i in 24:
				b.poser_cycle(vitesse,i/24.)
				b.posture._process_modification()
				var poses:=[]
				for j in mesh.skin.get_bind_count():
					poses.append(sk.global_transform*sk.get_bone_global_pose(ids[j])*mesh.skin.get_bind_pose(j))
				var minimum:=INF
				var nb:=0
				var ht:=""
				for k in range(0,v.size(),3):
					var pt:=Vector3.ZERO
					var bind:=0
					var masse:=-1.
					for j in n:
						var m:=k*n+j
						if w[m]>masse:
							bind=ind[m]
							masse=w[m]
						pt+=(poses[ind[m]]*v[k])*w[m]
					if pt.y<minimum:
						minimum=pt.y
						ht=sk.get_bone_name(ids[bind])
					if pt.y<pire:
						pire=pt.y
						os=sk.get_bone_name(ids[bind])
						rel=initial[bind]*v[k]
					if pt.y<-.01:nb+=1
				if e=="lievre": print("POSE ",i," ",snappedf(1000.*minimum,.1), " mm ",ht," : ",nb)
			print("SOL ",e," ",vitesse," ",snappedf(pire*1000,.1)," mm ",os," ",rel)
		b.free()
	_liberer_banc()
	quit()
