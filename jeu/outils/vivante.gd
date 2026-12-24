extends RefCounted
## Montre une rafale qui traverse la forêt, la neige qui tombe, les cristaux, puis mesure la fluidité.
func lancer(e) -> void:
	var P: Partie = e.P
	e.heure(float(P.arg.get("heure", "10.2")))
	if P.arg.has("cinema"):
		P.interface.qualite = 4
		P.interface.regler()
	var g: Dictionary = P.lieux.L.meules
	await e.placer(g.porte + Basis(Vector3.UP, g.a) * Vector3(-14, 0, 9), g.a + PI + .5, .10)
	for m in Outils.mailles(P.moi.armes): m.visible = false
	var f = P.foret
	f.attente = 0.
	await e.attendre(.2)
	for i in 8:
		await e.photo("viv-%d" % i)
		await e.attendre(.9)
	print("VIVANTE front ", f.front, " arbres touchés ", f.passes.size())
	var t := Time.get_ticks_usec()
	for i in 180: await e.get_tree().process_frame
	print("VIVANTE ", roundi(180e6 / (Time.get_ticks_usec() - t)), " images/s, GPU ", snappedf(RenderingServer.viewport_get_measured_render_time_gpu(e.get_viewport().get_viewport_rid()), .1))
