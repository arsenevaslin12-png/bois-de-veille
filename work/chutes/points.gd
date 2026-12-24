extends SceneTree
func _initialize():
    call_deferred("_tester")
func _tester():
    for nom in ["cerf","sanglier","loup","lievre","renard"]:
        var m := Outils.modele(nom)
        root.add_child(m)
        var s : Skeleton3D = m.find_children("*","Skeleton3D",true,false)[0]
        s.reset_bone_poses()
        var fich := FileAccess.open(OS.get_cmdline_user_args()[0]+"/appuis-"+nom+".bin",FileAccess.WRITE)
        for mesh in Outils.mailles(m):
            var binds := []
            var ids := []
            for j in mesh.skin.get_bind_count():
                var n := mesh.skin.get_bind_name(j)
                var i := s.find_bone(n) if n != "" else mesh.skin.get_bind_bone(j)
                binds.append(s.global_transform * s.get_bone_global_pose(i) * mesh.skin.get_bind_pose(j))
                ids.append(i)
            for surf in mesh.mesh.get_surface_count():
                var a := mesh.mesh.surface_get_arrays(surf)
                var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
                var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
                var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
                var count := b.size()/v.size()
                for k in v.size():
                    var p := Vector3.ZERO
                    var id := -1
                    var best := 0.
                    for h in count:
                        var j := count*k+h
                        if w[j] > best:
                            id = ids[b[j]]
                            best = w[j]
                        p += (binds[b[j]] * v[k])*w[j]
                    fich.store_float(p.x)
                    fich.store_float(p.y)
                    fich.store_float(p.z)
                    fich.store_float(id)
                    fich.store_float(best)
        fich.close()
        m.free()
    quit()
