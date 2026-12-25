extends RefCounted
## Depuis la place passager : où voit-on quelqu'un courir entre les arbres ?
func lancer(e) -> void:
	var P: Partie = e.P
	var V: Van = P.histoire.van
	for s in range(30, int(V.arrivee()), 4):
		V.s = s
		V._placer(0.)
		var oeil := V.to_global(Van.OEIL[0])
		var l := ""
		for k in [28., 24., 20., 16., 13.]:
			var n := 0
			for av in [0., 3., 6., 9.]:
				var z: Vector3 = V.lieu(s + av) + V.sens(s + av).cross(Vector3.UP).normalized() * float(k)
				z.y = P.monde.sol(z.x, z.z) + 1.2
				if P.derive._degage(oeil, z, z): n += 1
			l += " %d" % n
		print("PERCEE s %d t %.0f : %s" % [s, 7. + (s - 3.) / 4.7 - 7., l])
	print("PERCEE arrivée ", V.arrivee())
	var a := V.arrivee()
	for x in [6., 9., 12., 15., 18.]:
		var q := V.lieu(a + x)
		print("PERCEE devant +%d : sol %.1f (arrêt %.1f)" % [x, q.y, V.lieu(a - 3.).y])
		for n in P.find_children("*", "MeshInstance3D", true, false):
			if n.is_visible_in_tree() and n.global_position.distance_to(q) < 3.2 and n.get_aabb().size.length() < 9.: print("PERCEE    ", n.get_path(), " ", n.global_position.round())
