extends RefCounted
## Où part le temps : appels par famille, puis coût GPU de chaque réglage, seul.
func tester(E: Node) -> void:
	if E.P.arg.has("familles"): await familles(E); return
	if E.P.arg.has("lourds"): await lourds(E); return
	if E.P.arg.has("poids"): await poids(E); return
	var P: Partie = E.P
	E.heure(10.)
	for q in [["camp", Vector3(6, 0, 7), .7], ["meules", Vector3(-6, 0, 10), 2.6], ["poste", Vector3(9, 0, 9), .8]]:
		await E.placer(P.lieux.L[q[0]].p + q[1], q[2], -.05)
		await E.attendre(1.)
		print("== ", q[0])
		var cam := P.moi.cam
		var tri := {}
		for n in E.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			var g: GeometryInstance3D = n
			if not g.is_visible_in_tree(): continue
			var d := g.global_position.distance_to(cam.global_position)
			if g.visibility_range_end > 0. and d > g.visibility_range_end + 20.: continue
			var a: Node = g
			while a.get_parent() != P and a.get_parent() != E.get_tree().root and a.get_parent().get_parent(): a = a.get_parent()
			var s := 1
			if g is MeshInstance3D and g.mesh: s = g.mesh.get_surface_count()
			if g is MultiMeshInstance3D: s = g.multimesh.mesh.get_surface_count()
			var k: String = a.name + " " + a.get_class() + " " + str(a.get_script().resource_path.get_file() if a.get_script() else "")
			if not tri.has(k): tri[k] = [0, 0]
			tri[k][0] += s
			if g.cast_shadow: tri[k][1] += s
		var l := tri.keys()
		l.sort_custom(func(x, y): return tri[x][0] > tri[y][0])
		for k in l.slice(0, 14): print("  %-52s %5d surfaces, %5d avec ombre" % [k, tri[k][0], tri[k][1]])
		await E.mesure("tout")
		var e := P.ciel.env
		var cas := {
			"ciel incrémental": [func(): e.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL, func(): e.sky.process_mode = Sky.PROCESS_MODE_REALTIME],
			"SSAO coupé": [func(): e.ssao_enabled = false, func(): e.ssao_enabled = true],
			"brume coupée": [func(): e.volumetric_fog_enabled = false, func(): e.volumetric_fog_enabled = true],
			"ombre 2 tranches": [func(): P.ciel.soleil.directional_shadow_mode = 1, func(): P.ciel.soleil.directional_shadow_mode = 2],
			"ombre 55 m": [func(): P.ciel.soleil.directional_shadow_max_distance = 55., func(): P.ciel.soleil.directional_shadow_max_distance = 80.],
			"ombre coupée": [func(): P.ciel.soleil.shadow_enabled = false, func(): P.ciel.soleil.shadow_enabled = true],
			"halo coupé": [func(): e.glow_enabled = false, func(): e.glow_enabled = true],
			"bilinéaire": [func(): E.get_viewport().scaling_3d_mode = 0, func(): E.get_viewport().scaling_3d_mode = 2],
			"interface coupée": [func(): P.interface.visible = false, func(): P.interface.visible = true],
			"sol caché": [func(): P.monde.proche.visible = false; P.monde.m_sol.shader = Shader.new(), func(): P.monde.proche.visible = true; P.monde.m_sol.shader = load("res://ombres/sol.gdshader")],
		}
		for k in cas:
			cas[k][0].call()
			await E.mesure(k)
			cas[k][1].call()
		if q[0] == "camp": await E.img(5)
func familles(E: Node) -> void:
	var P: Partie = E.P
	await E.placer(P.lieux.L.camp.p + Vector3(6, 0, 7), .7, -.05)
	var c := {}
	for m in P.monde.find_children("*", "MultiMeshInstance3D", true, false):
		var g: MultiMeshInstance3D = m
		if not g.multimesh or not g.multimesh.mesh or g.multimesh.visible_instance_count == 0: continue
		var d := (g.global_transform * g.get_aabb().get_center()).distance_to(P.moi.global_position)
		var k := g.multimesh.mesh.resource_path.get_file() + "|" + g.multimesh.mesh.resource_name + " r%d" % g.visibility_range_end + (" O" if g.cast_shadow else "")
		if not c.has(k): c[k] = [0, 0, 0, 0]
		c[k][0] += 1
		if g.visibility_range_end <= 0. or d < g.visibility_range_end + 13.:
			c[k][1] += g.multimesh.mesh.get_surface_count()
			c[k][2] += maxi(g.multimesh.instance_count if g.multimesh.visible_instance_count < 0 else g.multimesh.visible_instance_count, 0)
		c[k][3] = g.multimesh.mesh.get_faces().size() / 3
	var l := c.keys()
	l.sort_custom(func(a, b): return c[a][1] > c[b][1])
	for k in l.slice(0, 45): print("  %-60s lots %4d, à portée %4d surfaces %6d objets, %6d tri" % [k, c[k][0], c[k][1], c[k][2], c[k][3]])
## Triangles et temps rendus par famille, en la cachant.
func poids(E: Node) -> void:
	var P: Partie = E.P
	E.heure(10.)
	await E.placer(P.lieux.L.camp.p + Vector3(6, 0, 7), .7, -.05)
	await E.attendre(1.)
	var fam := {}
	var ajout := func(k, n):
		if not fam.has(k): fam[k] = []
		fam[k].append(n)
	for n in P.monde.get_children():
		if n in P.monde.mm[0].map(func(x): return x): ajout.call("arbres 24 m", n)
		elif n in P.monde.mm[1]: ajout.call("arbres 72 m", n)
		elif n in P.monde.om[0]: ajout.call("ombres 24 m", n)
		elif n in P.monde.om[1]: ajout.call("ombres 72 m", n)
		elif n == P.monde.proche: ajout.call("sol fin", n)
		elif n is MeshInstance3D and n.material_override == P.monde.m_sol: ajout.call("sol", n)
		elif n is MultiMeshInstance3D and n.visibility_range_end <= 0.: ajout.call("silhouettes", n)
		elif n is MultiMeshInstance3D: ajout.call("sous-bois " + n.multimesh.mesh.resource_path.get_file().get_slice(".", 0), n)
		elif n is Node3D: ajout.call("monde/" + (n.get_script().resource_path.get_file() if n.get_script() else n.get_class()), n)
	for n in P.get_children(): if n is Node3D and n != P.monde and n != P.moi and n != P.ciel: ajout.call("jeu/" + (n.get_script().resource_path.get_file() if n.get_script() else n.name), n)
	var info := func(): return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000
	var v := E.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(v, true)
	var gpu := func() -> float:
		var g := 0.
		for i in 14:
			await E.get_tree().process_frame
			if i > 3: g += RenderingServer.viewport_get_measured_render_time_gpu(v) * .1
		return g
	var g0: float = await gpu.call()
	var t0: int = info.call()
	var a0: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("total %d k, GPU %.2f, appels %d" % [t0, g0, a0])
	for k in fam:
		var vus: Array = fam[k].filter(func(n): return n.visible)
		for n in vus: n.visible = false
		var g: float = await gpu.call()
		print("  %-44s %6d k tri  %5.2f ms  %5d appels" % [k, t0 - int(info.call()), g0 - g, a0 - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		for n in vus: n.visible = true
	await E.img(4)
func lourds(E: Node) -> void:
	var P: Partie = E.P
	await E.placer(P.lieux.L.camp.p + Vector3(6, 0, 7), .7, -.05)
	var l := []
	for n in P.find_children("*", "MeshInstance3D", true, false):
		var g: MeshInstance3D = n
		if P.monde.is_ancestor_of(g) or not g.is_visible_in_tree(): continue
		var t := 0
		for i in g.mesh.get_surface_count(): t += g.mesh.surface_get_array_index_len(i) / 3 if g.mesh is ArrayMesh else 12
		l.append([t, g.get_path().get_concatenated_names().right(70), g.mesh.get_surface_count(), g.visibility_range_end, g.global_position.distance_to(P.moi.global_position)])
	l.sort_custom(func(a, b): return a[0] > b[0])
	for x in l.slice(0, 26): print("  %7d tri %d surf portée %4d dist %4d  %s" % [x[0], x[2], x[3], x[4], x[1]])
	print("nombre ", l.size(), " surfaces ", l.reduce(func(a, x): return a + x[2], 0))
