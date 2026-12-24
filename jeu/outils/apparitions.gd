extends RefCounted
## Mesurer un passage de hors-champ au premier plan sans lecture GPU ni PNG
## au milieu de l'échantillon. Le coût du photographe est isolé ensuite.
var P: Partie
var test: Node
var viewport: RID
func lancer(e: Node) -> void:
	test = e
	P = e.P
	seed(81275)
	e.heure(9.5)
	await e.placer(P.lieux.L.gare.p + Vector3(-12, 0, -16), .9, -.03)
	P.set_process(false)
	P.moi.set_physics_process(false)
	for b in P.betes: b.hide()
	viewport = P.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport,true)
	print("PROTOCOLE ",P.get_viewport().size," echelle=",P.get_viewport().scaling_3d_scale," qualite=",P.interface.qualite)
	await e.img(90)
	await mesurer("decor",null)
	for espece in ["cerf","sanglier","loup","renard","lievre"]:
		var b: Bete = P.betes.filter(func(x):return x.espece == espece)[0]
		b.rotation.y = P.moi.rotation.y + 1.3
		await mesurer(espece,b)
		var start := Time.get_ticks_usec()
		var img := P.get_viewport().get_texture().get_image()
		var lu := Time.get_ticks_usec()
		img.save_png(P.arg.sortie + "/profil-" + espece + ".png")
		print("PHOTO ",espece," lecture_ms=", (lu-start)*.001," png_ms=",(Time.get_ticks_usec()-lu)*.001)
		await e.img(12)
		for m in Outils.mailles(b.modele): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		await e.img(15)
		await mesurer(espece+"-sans_ombre",b,45)
		b.hide()
		await e.img(20)
	P.set_process(true)
func mesurer(n: String,b: Bete,taille := 90) -> void:
	var precedent := Time.get_ticks_usec()
	var cumul := 0.
	var pic := 0.
	var numero := 0
	var gpu := 0.
	var cpu := 0.
	var draw := 0.
	var chronos := PackedFloat32Array()
	var compil := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
	for i in taille:
		if b:
			if not i:
				test.devant(b,5. if b.espece=="cerf" else 3.2)
				b.show()
				b.ap.active = true
				b.activite(3.,3.)
			b.montrer(.016)
		await P.get_tree().process_frame
		var fin := Time.get_ticks_usec()
		var ms := (fin-precedent)*.001
		if ms > pic:
			pic = ms
			numero = i
		cumul += ms
		chronos.append(ms)
		precedent = fin
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		draw += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
		cpu += Performance.get_monitor(Performance.TIME_PROCESS)*1000.
	var delta := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)-compil
	print("MESURE %s max=%.3f frame=%d moyenne=%.3f ips=%.1f GPU=%.2f dessin=%.2f process=%.2f compil=%d" % [n,pic,numero,cumul/taille,1000.*taille/cumul,gpu/taille,draw/taille,cpu/taille,delta])
	print("INTERVALLES ",n," ",chronos)
