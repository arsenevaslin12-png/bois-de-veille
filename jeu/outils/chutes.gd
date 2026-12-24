extends RefCounted

# Cadrages de contrôle. Même emplacement et même tir que l'essai chasse,
# puis vues rapprochées pour examiner les appuis des cinq espèces.
func vues(essai: Node) -> void:
	var p: Partie = essai.P
	p.get_window().content_scale_size = Vector2i(1920,1080)
	p.get_viewport().scaling_3d_scale = 1.
	p.get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	p.get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	essai.heure(9.5)
	await essai.placer(p.lieux.L.gare.p+Vector3(-12,0,-16),.9,-.03)
	p.set_process(false)
	p.cam.make_current()
	p.cam.fov = 54.
	p.moi.visible = false
	p.interface.visible = false
	for e in ["cerf","sanglier","loup","renard","lievre","biche","pente"]:
		var espece: String = "cerf" if e in ["biche","pente"] else e
		var b: Bete = p.betes.filter(func(x): return x.espece == espece and not x.mort and x.biche == (e=="biche"))[0]
		b.activite(5.,5.)
		essai.devant(b,5.)
		b.rotation.y = p.moi.rotation.y+1.3
		if e == "pente":
			b.global_position = Vector3(-36.5,p.monde.sol(-36.5,3.5),3.5)
			b.rotation.y = -.63
			print("Pente du talus = %.1f deg" % rad_to_deg(atan(p.monde.pente(-36.5,3.5))))
		b.montrer(.016)
		await essai.attendre(.25)
		b.tomber(-p.moi.global_transform.basis.z*3.,b.global_position+Vector3.UP*b.S.h)
		await essai.attendre(1.05)
		var c: Vector3 = b.modele.global_transform*b.chute.centre
		var taille: float = b.S.l
		p.cam.global_position = c+b.global_basis*Vector3(b.chute.cote*1.13,.91,.85)*taille
		if e == "pente":
			p.cam.global_position = c+Vector3(2.64,.72,-.03)
		p.cam.look_at(c+b.global_basis*Vector3(b.chute.cote*.075,-.015,.035)*taille)
		p.monde.suivre(c)
		await essai.img(12)
		await essai.photo("flanc-"+e)
		if e == "cerf":
			p.cam.global_position = c+b.global_basis*Vector3(-b.chute.cote*1.36,.98,.69)*taille
			p.cam.look_at(c+b.global_basis*Vector3(0.,-.015,.02)*taille)
			await essai.img(12)
			await essai.photo("flanc-cerf-bois")
		b.visible = false
	p.moi.cam.make_current()
	p.moi.visible = true
	p.interface.visible = true
	p.set_process(true)
