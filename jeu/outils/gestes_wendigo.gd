extends RefCounted
## Photographie chaque geste du Wendigo dans la forêt, avec un vrai tronc quand il en faut un.
func lancer(e) -> void:
	var P: Partie = e.P
	var w := P.wendigo
	e.heure(float(P.arg.get("heure", "15.5")))
	var g: Dictionary = P.lieux.L.meules
	var liste: Array = str(P.arg.get("gestes", "attend,rodeur,piste,trot,galop,repos,marche,flaire,cri,frappe,gratte,grimpe,accroche,epie_entre,epie,mange,secoue,bond,mort")).split(",")
	await e.placer(g.porte + Basis(Vector3.UP, g.a) * Vector3(-14, 0, 9), g.a + PI + .5, -.02)
	# un tronc assez gros, dégagé, à bonne distance
	var tronc := Vector3.INF
	var note := INF
	for a in P.troncs(P.moi.global_position, 45.):
		if a.z < .20: continue
		var n: float = absf(Vector2(a.x - P.moi.global_position.x, a.y - P.moi.global_position.z).length() - 20.) - a.z * 20. + P.monde.pente(a.x, a.y) * 30.
		if n < note: note = n; tronc = a
	P.set_process(false)
	P.moi.set_physics_process(false)
	P.moi.set_process(false)
	P.moi.lampe_on = float(P.arg.get("heure", "15.5")) > 18.
	for m in Outils.mailles(P.moi.armes): m.visible = false
	P.interface.visible = false
	w.visible = true
	w.etat = "essai"
	var cam := Camera3D.new()
	e.add_child(cam)
	cam.fov = 42.
	cam.current = true
	var temps := 0
	var nb := 0
	for n: String in liste:
		var sur_tronc: bool = n in w.corps3d.TRONC
		var o := Vector3(P.moi.global_position.x, 0, P.moi.global_position.z) - P.moi.global_basis.z * 7.
		var cap := P.moi.rotation.y + 2.1
		w.hauteur = 0.
		if sur_tronc:
			w.arbre = Vector3(tronc.x, P.monde.sol(tronc.x, tronc.y), tronc.y)
			w.rayon_tronc = tronc.z
			var vers := Vector3(P.moi.global_position.x - tronc.x, 0, P.moi.global_position.z - tronc.y).normalized()
			o = w.arbre - vers * (tronc.z + (1.25 if n.begins_with("gratte") else .50))
			cap = atan2(vers.x, vers.z)
			if n in ["grimpe", "accroche"]: w.hauteur = 1.6
		w.global_position = Vector3(o.x, P.monde.sol(o.x, o.z) + w.hauteur, o.z)
		w.rotation.y = cap
		P.monde.suivre(w.global_position)
		w.v = float(w.corps3d.CADENCE.get(n, 0.))
		w.leve = 0. if n in w.corps3d.QUATRE else 1.
		var cible := w.global_position + Vector3.UP * (.95 if n in w.corps3d.QUATRE else 1.45)
		var f := w.global_basis.z
		var d := f.rotated(Vector3.UP, {galop = 1.25, trot = 1.3, piste = 1.1, rampe = .7, grimpe = 2.2, accroche = 1.45, epie_entre = .30, epie = .22, gratte = 2.3, bond = 1.1}.get(n, .75))
		cam.global_position = cible + d * (5.2 if not n.begins_with("epie") else 5.8) + Vector3.UP * .15
		cam.global_position.y = maxf(cam.global_position.y, P.monde.sol(cam.global_position.x, cam.global_position.z) + .7)
		cam.look_at(cible)
		w.regard = cam.global_position
		w.corps3d.geste = ""
		if n in w.corps3d.BOUCLES: w.corps3d.geste = n; w.corps3d.fin_geste = 1e9; w.corps3d.clip = ""
		else: w.corps3d.faire(n, 0.)
		var duree: float = w.corps3d.fiche[n]
		var vues := 4
		for i in vues * 12:
			var t0 := Time.get_ticks_usec()
			w.animer(duree / (vues * 12.))
			temps += Time.get_ticks_usec() - t0
			nb += 1
			if i % 12 == 6:
				for k in 2: await e.get_tree().process_frame
				await e.photo("w3-%s-%d" % [n, i / 12])
	print("GESTES coût moyen ", snappedf(temps / 1000. / maxi(1, nb), .001), " ms")
	w.visible = false
