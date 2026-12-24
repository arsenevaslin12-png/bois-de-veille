extends RefCounted
## La caméra de poitrine dans chaque situation, filtre au réglage de départ.
func tester(E: Node) -> void:
	var P: Partie = E.P
	var C: CameraCorps = P.veille.camera
	var force: float = P.interface.teinte
	E.heure(11.)
	var g: Node3D = P.lieux.L.meules.noeud
	await E.placer(P.lieux.L.camp.p + Vector3(6, 0, 9), .55)
	await E.attendre(1.5)
	await E.photo("cam-jour")
	P.interface.teinte = 0.
	await E.attendre(1.)
	await E.photo("cam-sans")
	P.interface.teinte = force
	C.taper(1.)
	C.salir(1.)
	await E.attendre(.12)
	await E.photo("cam-choc")
	await E.attendre(1.2)
	P.moi.chaleur = 8.
	await E.photo("cam-neige")
	C.vider()
	await E.attendre(.6)
	await E.photo("cam-froid")
	P.moi.chaleur = 100.
	var a: Vector3 = g.global_transform * Vector3(-3.4, 0, -6.6)
	var d: Vector3 = g.global_transform * Vector3(1., 1.2, -.6) - a
	await E.placer(a, atan2(-d.x, -d.z), -.1)
	await E.attendre(1.5)
	await E.photo("cam-dedans")
	E.heure(22.)
	P.moi.lampe_on = true
	await E.placer(P.lieux.L.camp.p + Vector3(6, 0, 9), .55)
	await E.attendre(2.)
	await E.photo("cam-nuit")
