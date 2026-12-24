extends SceneTree
func _initialize():
    call_deferred("_tester")
func _tester():
    for nom in ["cerf","sanglier","loup","lievre","renard"]:
        var m := Outils.modele(nom)
        root.add_child(m)
        var s : Skeleton3D = m.find_children("*","Skeleton3D",true,false)[0]
        var a : AnimationPlayer = m.find_children("*","AnimationPlayer",true,false)[0]
        print(nom, " ", s.global_transform," ",a.get_animation_list())
        for mesh in Outils.mailles(m):
            print("  ",mesh.name," ",mesh.mesh.get_aabb()," ",mesh.global_transform," ",mesh.skin.get_bind_count() if mesh.skin else 0)
        s.reset_bone_poses()
        for i in s.get_bone_count():
            var t := s.global_transform * s.get_bone_global_pose(i)
            print(i, " ", s.get_bone_name(i)," ",s.get_bone_parent(i)," ", t.origin.snapped(Vector3.ONE*.001))
        m.free()
    quit()
