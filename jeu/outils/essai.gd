extends Node
## Parties automatiques et captures : --essai=nom[,nom…] --sortie=dossier
var P: Partie
var k := 0
var photos: Array[int] = []
func _ready() -> void:
	P.mon_nom = "Marc"
	if P.arg.essai=="affut": seed(int(P.arg.get("graine","226713"))+3)
	P.seul()
	await img(30)
	var ok := true
	for n in P.arg.essai.split(","):
		print("--- ", n)
		await call(n)
	for tache in photos:
		if WorkerThreadPool.wait_for_task_completion(tache) != OK: get_tree().quit(1)
	await Sons.terminer_essai()
	if P.arg.has("fermer"): await P.fermer()
	get_tree().quit()
func img(n: int) -> void:
	for i in n: await get_tree().process_frame
func photo(n: String) -> void:
	await img(3)
	if DisplayServer.get_name()=="headless":
		print("Photo ignorée sans rendu : ",n)
		return
	# Lire la texture sur le fil de rendu. Chaque tâche possède sa copie indépendante.
	var image := get_viewport().get_texture().get_image()
	var chemin := "%s/e-%s.png" % [P.arg.sortie, n]
	photos.append(WorkerThreadPool.add_task(_png.bind(image,chemin)))
	print("photo ", n)
func _png(image: Image, chemin: String) -> void:
	if image.save_png(chemin) != OK: push_error("Écriture impossible "+chemin)
func heure(h: float) -> void:
	P.ciel.vitesse = 0.
	P.ciel.heure = h
func placer(o: Vector3, cap: float, tangage := 0.) -> void:
	P.moi.global_position = Vector3(o.x, maxf(o.y, P.monde.sol(o.x, o.z) + .02), o.z)
	P.moi.rotation.y = cap
	P.moi.pitch = tangage
	P.moi.velocity = Vector3.ZERO
	P.monde.suivre(P.moi.global_position)
	await img(45)
func attendre(s: float) -> void: await get_tree().create_timer(s).timeout
func secte() -> void:
	await load("res://outils/secte.gd").new().tester(self)
func batiments() -> void:
	await load("res://outils/batiments.gd").new().tester(self)
func talkie() -> void:
	await load("res://outils/talkie.gd").new().tester(self)
func mains() -> void:
	await load("res://outils/mains.gd").new().tester(self)
func profil() -> void:
	await load("res://outils/profil.gd").new().tester(self)
func paysage() -> void:
	await load("res://outils/paysage.gd").new().tester(self)
func pierres() -> void:
	await load("res://outils/pierres.gd").new().tester(self)
func sons() -> void:
	await load("res://outils/sons.gd").new().tester(self)
func fins() -> void:
	await load("res://outils/fins.gd").new().tester(self)
func histoires() -> void:
	await load("res://outils/histoires.gd").new().tester(self)
func survie_longue() -> void:
	await load("res://outils/survie_longue.gd").new().tester(self)
func interieurs() -> void:
	await load("res://outils/interieurs.gd").new().tester(self)
func reprise() -> void:
	await load("res://outils/reprise.gd").new().tester(self)
func ski() -> void:
	await load("res://outils/ski.gd").new().tester(self)
func feu() -> void:
	await load("res://outils/feu.gd").new().tester(self)
func froid() -> void:
	await load("res://outils/froid.gd").new().tester(self)
func bodycam() -> void:
	await load("res://outils/bodycam.gd").new().tester(self)
func glisse() -> void:
	await load("res://outils/glisse.gd").new().tester(self)
func corps() -> void:
	await load("res://outils/corps.gd").new().tester(self)
func maison() -> void:
	await load("res://outils/maison.gd").new().tester(self)
func defauts() -> void:
	await load("res://outils/defauts.gd").new().tester(self)
func ronde() -> void:
	heure(10.)
	P.moi.invul=1e7
	var sequence:=[
		["tour","carte",.02,-.88],["tour","jumelles",-1.39,-1.03],["tour","radio",1.82,-1.09],
		["tour","poele",1.62,1.36],["poste","cles",.47,-1.87],["poste","tiroir",-2.34,.53],
		["poste","generateur",2.76,-.85],["poste","cachette",2.42,1.15],["station","ration",-1.65,1.97],
		["relais","relais",0.,-.17],["chapelle","registre",0.,-2.25],["galerie","fleches",.13,-2.14],
		["cabane","munitions",1.28,-.43],["hangar","buches",-.46,1.08]]
	var rate:=0
	for q in sequence:
		var b:Dictionary=P.veille.sites[q[0]]
		var poste:Vector3=b.g.to_global(Vector3(q[2],b.hauteur+.06,q[3]))
		var dir:Vector3=b.points[q[1]]-poste
		await placer(poste,atan2(-dir.x,-dir.z),-.26)
		var act:Dictionary=P.moi.action
		if act.get("k","")!="veille" or act.a[1]!=q[1]:
			print("RONDE ECHEC ",q," reçu ",act)
			rate+=1
			continue
		P.auto_e=true
		await attendre(act.d+.29)
		P.auto_e=false
		if not P.veille.fait.has(q[1]):
			print("RONDE ECHEC ",q," action non appliquée")
			rate+=1
		else: print("RONDE OK ",q[0]," ",q[1])
		if q[1]=="cachette": P.moi.accroupi=false
	verification(rate==0,"quatorze actions de garde et de ravitaillement par E")
func marche() -> void:
	heure(10.)
	var c: Vector3 = P.lieux.L.camp.p
	await placer(c + Vector3(5, 0, 6), .7, -.12)
	P.auto_dir = Vector2(0, -1)
	await attendre(3.)
	await photo("marche")
	P.moi.rotation.y += PI
	P.moi.pitch = -.35
	P.auto_dir = Vector2.ZERO
	await attendre(1.)
	await photo("traces")
	P.moi.pitch = -1.2
	await attendre(.6)
	await photo("pieds")
func armes() -> void:
	heure(11.)
	var c: Vector3 = P.lieux.L.gare.p
	await placer(c + Vector3(-9, 0, -14), .4, 0.)
	await photo("lampe")
	P.moi.armes.choisir("arc")
	await attendre(.8)
	await photo("arc-repos")
	P.moi.tire = true
	await attendre(1.4)
	await photo("arc-tendu")
	P.moi.tire = false
	await attendre(.12)
	await photo("arc-lache")
	print("flèches ", P.moi.fleches, " en vol ", P.fleches.size())
	P._recevoir({fusil = 1, reserve = 4})
	await attendre(.9)
	await photo("fusil")
	P.moi.vise = true
	await attendre(.7)
	await photo("fusil-vise")
	P.moi.vise = false
	await attendre(.5)
	P.moi.armes.tir_fusil()
	await img(3)
	await photo("fusil-tir")
	await attendre(.12)
	await photo("fusil-pompe")
	await attendre(1.)
	P.moi.armes.recharger()
	await attendre(.3)
	await photo("fusil-recharge")
	print("cartouches ", P.moi.cartouches, " réserve ", P.moi.reserve)
func devant(n: Node3D, d: float, cote := 0.) -> void:
	var f := -P.moi.global_transform.basis.z
	var o := P.moi.global_position + f * d + P.moi.global_transform.basis.x * cote
	n.global_position = Vector3(o.x, P.monde.sol(o.x, o.z), o.z)
var instant_chasse:=0
var pic_chasse:=0
var images_chasse:=0
func _chronometrer_chasse() -> void:
	var heure_fin:=Time.get_ticks_usec()
	pic_chasse=maxi(pic_chasse,heure_fin-instant_chasse)
	instant_chasse=heure_fin
	images_chasse+=1

func chasse() -> void:
	heure(9.5)
	await placer(P.lieux.L.gare.p + Vector3(-12, 0, -16), .9, -.03)
	P.set_process(false)
	for e in ["cerf", "sanglier", "loup", "renard", "lievre"]:
		var b: Bete = P.betes.filter(func(x): return x.espece == e and not x.mort)[0]
		instant_chasse=Time.get_ticks_usec()
		pic_chasse=0
		images_chasse=0
		get_tree().process_frame.connect(_chronometrer_chasse)
		b.activite(3.,3.)
		b.v = 0.
		b.vit = 0.
		b.etat = "guette"
		b.alerte_source = P.moi.global_position
		devant(b, 5. if e == "cerf" else 3.2)
		b.rotation.y = P.moi.rotation.y + 1.3
		b.bouger(.36)
		await attendre(.3)
		await photo("bete-" + e)
		await img(4)
		get_tree().process_frame.disconnect(_chronometrer_chasse)
		print("APPARITION %s images=%d max_ms=%.3f photo_incluse" % [e, images_chasse, pic_chasse*.001])
		if e in ["cerf", "loup"]:
			b.tomber(-P.moi.global_transform.basis.z * 3., b.global_position + Vector3.UP * b.S.h)
			await attendre(2.2)
			await photo("mort-" + e)
			print("action : ", P.actions(P.moi).get("tx", "aucune"), " à ", snappedf(b.lieu().distance_to(P.moi.global_position), .1), " m")
		b.hide()
	P.set_process(true)
func monstre() -> void:
	heure(21.)
	var g: Dictionary = P.lieux.L.meules
	await placer(g.porte + Basis(Vector3.UP, g.a) * Vector3(-6, 0, 3), g.a + PI + .5, .03)
	for x in [P.moi.armes.lampe]: for m in Outils.mailles(x): m.visible = false
	P.moi.lampe_on = true
	P.set_process(false)
	var w := P.wendigo
	w.visible = true
	w.regard = P.moi.global_position + Vector3.UP * 1.6
	for q in [["quatre", 0., 0., 0., 5.5, 1.2], ["marche", 0., 2., 0., 5., 1.4], ["dresse", 1., 0., .25, 4.6, 0.], ["avance", 1., 1.4, .5, 4.2, 0.], ["charge", 0., 7.4, 1., 5., .3], ["frappe", .8, 0., 1., 2.6, 0.]]:
		devant(w, q[4])
		w.rotation.y = P.moi.rotation.y + q[5]
		w.leve = q[1]
		w.v = q[2]
		w.ouv = q[3]
		w.coup = .3 if q[0] == "frappe" else 0.
		for m in w.membres:
			m.pos = Vector3.ZERO
			m.vol = 0.
		for i in 50:
			if i > 38 or q[2] == 0.: pass
			w.global_position += w.global_transform.basis.z.normalized() * q[2] * .016 * (1. if i > 30 else 0.)
			w.global_position.y = P.monde.sol(w.global_position.x, w.global_position.z)
			w.animer(.016)
			await get_tree().process_frame
		await photo("wen-" + q[0])
	P.set_process(true)
func _debut_cout() -> void:
	P.vivants.cout=0
	P.vivants.images=0
	P.vivants.pointe=0

func _cout(lieu: String) -> void:
	print("COUT ",lieu," ",P.vivants.images," images, moyenne ",snappedf(float(P.vivants.cout)/maxi(1,P.vivants.images)/1000.,.001)," ms, pic ",P.vivants.pointe/1000.," ms")

func fluidite() -> void:
	for q in [["camp", 10., Vector3(6, 0, 7), .7], ["meules", 21., Vector3(-6, 0, 10), 2.6], ["col", 14., Vector3(9, 0, 9), .8], ["scierie", 11., Vector3(-14, 0, 6), 2.]]:
		heure(q[1])
		await placer(P.lieux.L[q[0]].p + q[2], q[3], -.05)
		await attendre(1.5)
		_debut_cout()
		var t := Time.get_ticks_usec()
		await img(90)
		print("%s : %.0f images/s, %d k triangles" % [q[0], 90e6 / (Time.get_ticks_usec() - t), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
		_cout(q[0])
	heure(11.)
	await placer(P.veille.sites.tour.centre+Vector3(.32,.08,.51),-1.42,-.19)
	await attendre(1.5)
	_debut_cout()
	var t_tour:=Time.get_ticks_usec()
	await img(90)
	print("tour : %.1f images/s, %d k triangles"%[90e6/(Time.get_ticks_usec()-t_tour),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)/1000])
	_cout("tour")
func mesure(n: String) -> void:
	await img(25)
	var v := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(v, true)
	var g := 0.
	var c := 0.
	var p := 0.
	var f := 0.
	var t := Time.get_ticks_usec()
	for i in 40:
		await get_tree().process_frame
		g += RenderingServer.viewport_get_measured_render_time_gpu(v) / 40.
		c += RenderingServer.viewport_get_measured_render_time_cpu(v) / 40.
		p += Performance.get_monitor(Performance.TIME_PROCESS) * 25.
		f += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 25.
	print("%-28s image %.1f ms | GPU %.1f | dessin CPU %.1f | scripts %.1f | physique %.1f | appels %d" % [n, (Time.get_ticks_usec() - t) / 40000., g, c, p, f, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
func ombres() -> void:
	heure(10.)
	await placer(P.lieux.L.camp.p + Vector3(6, 0, 7), .7, -.05)
	await mesure("tout")
	for l in 2: for o in P.monde.om[l]: o.visible = false
	await mesure("sans ombre des arbres")
	for o in P.monde.get_children(): if o is MeshInstance3D: o.cast_shadow = 0
	await mesure("sans ombre du terrain")
	for o in P.monde.get_children(): if o is MultiMeshInstance3D and o.visibility_range_end > 0.: o.cast_shadow = 0
	await mesure("sans ombre du sous-bois")
	for m in Outils.mailles(P.lieux): m.cast_shadow = 0
	await mesure("sans ombre des lieux")
	P.moi.corps.visible = false
	await mesure("sans ombre du joueur")
	for l in get_tree().root.find_children("*", "OmniLight3D", true, false): l.visible = false
	await mesure("sans lampes")
	P.ciel.soleil.shadow_enabled = false
	await mesure("sans ombre du soleil")
func freins() -> void:
	heure(10.)
	await placer(P.lieux.L.camp.p + Vector3(6, 0, 7), .7, -.05)
	await mesure("tout")
	var e := P.ciel.env
	e.volumetric_fog_enabled = false
	await mesure("sans brume volumique")
	e.ssao_enabled = false
	await mesure("sans SSAO")
	P.ciel.soleil.shadow_enabled = false
	await mesure("sans ombre du soleil")
	P.set_process(false)
	for b in P.betes: b.visible = false
	await mesure("sans bêtes ni partie")
	P.moi.set_physics_process(false)
	await mesure("sans joueur")
	P.neige.set_process(false)
	P.neige.set_physics_process(false)
	await mesure("sans neige déformable")
	for l in 2: for o in P.monde.mm[l]: o.visible = false
	await mesure("sans arbres proches")
	for o in P.monde.get_children(): if o is MultiMeshInstance3D: o.visible = false
	await mesure("sans autres plantes")
	P.monde.proche.visible = false
	await mesure("sans sol fin")
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	await mesure("sans FSR2")
## Une partie complète, jouée par un automate qui va droit au but.
func partie() -> void:
	P.ciel.vitesse = 24. / (22. * 60.)
	P.ciel.heure = 9.
	P.moi.invul = 1e9
	Engine.time_scale = 1.
	for but in [P.pieces.fusible.lieu, "gare", P.pieces.courroie.lieu, "gare", "gare"]:
		var l: Dictionary = P.lieux.L[but]
		await placer(l.porte + Vector3(0, .2, 0), l.a if but != "gare" else PI, 0.)
		var cible: Vector3 = l.treuil if but == "gare" else P.pieces.values().filter(func(p): return p.lieu == but)[0].noeud.global_position
		if but == "gare": P.moi.global_position = cible + Vector3(0, .3, -1.)
		P.moi.look_at(Vector3(cible.x, P.moi.global_position.y, cible.z))
		P.auto_dir = Vector2(0, -1)
		var t := 0.
		while t < 14. and (P.moi.action.is_empty() or not P.moi.action.k in ["prendre", "monter", "levier"]):
			P.moi.look_at(Vector3(cible.x, P.moi.global_position.y, cible.z))
			await get_tree().physics_frame
			t += 1. / 60.
		P.auto_dir = Vector2.ZERO
		print(but, " en ", snappedf(t, .1), " s : ", P.moi.action.get("tx", "RIEN"), "  y ", snappedf(P.moi.global_position.y - P.monde.sol(P.moi.global_position.x, P.moi.global_position.z), .01))
		if but == P.pieces.fusible.lieu: await photo("scierie")
		P.auto_e = true
		await attendre(6.5)
		P.auto_e = false
		print("  porte « ", P.moi.porte, " », reste ", P.reste(), ", câble ", snappedf(P.cable, .1))
	await photo("cable")
	P.cable = minf(P.cable, 2.)
	await attendre(6.)
	print("fini ", P.fini, " en jeu ", P.en_jeu)
	await photo("fin")
## Marche réelle le long des chemins, porte par porte, pour trouver où l'on reste coincé.
func trajet() -> void:
	heure(11.)
	P.moi.invul = 1e9
	Engine.time_scale = 4.
	for r in P.monde.c.routes:
		var pts: Array = r[1]
		var p0 := Vector3(pts[8][0], 0, pts[8][1])
		await placer(p0, 0.)
		var bloque := 0
		var i := 9
		var t := 0.
		var avant := P.moi.global_position
		P.auto_dir = Vector2(0, -1)
		P.auto_court = true
		while i < pts.size() - 8 and bloque < 3:
			var c := Vector3(pts[i][0], P.moi.global_position.y, pts[i][1])
			if Vector2(c.x - P.moi.global_position.x, c.z - P.moi.global_position.z).length() < 1.6:
				i += 1
				continue
			P.moi.look_at(c)
			P.moi.souffle = 1.
			await get_tree().physics_frame
			t += 1. / 60.
			if t > 3.:
				t = 0.
				if avant.distance_to(P.moi.global_position) < 1.:
					bloque += 1
					print("  coincé vers ", Vector3i(P.moi.global_position), " pente ", snappedf(P.monde.pente(P.moi.global_position.x, P.moi.global_position.z), .01))
					P.moi.global_position += (c - P.moi.global_position).normalized() * 2. + Vector3.UP
				avant = P.moi.global_position
		print(r[0], " de ", pts.size(), " points : arrivé au point ", i, ", blocages ", bloque)
	P.auto_dir = Vector2.ZERO
	P.auto_court = false
	Engine.time_scale = 1.
func gibier() -> void:
	heure(10.)
	await placer(P.lieux.L.gare.p + Vector3(-3, 0, -12), PI, 0.)
	P.moi.armes.choisir("arc")
	var b: Bete = P.betes.filter(func(x): return x.espece == "cerf" and not x.mort)[1]
	var n := 0
	while not b.mort and n < 6:
		# La trajectoire reste physique. Si le rayon traverse le talus, un mur
		# ou un arbre, choisir un autre axe à la même distance du tireur.
		var visee := false
		for i in 48:
			var axe := -P.moi.global_basis.z.rotated(Vector3.UP,i*TAU/48.)
			var but := P.moi.global_position+axe*13.
			but.y=P.monde.sol(but.x,but.z)
			if P.monde.interdit(but.x,but.z,.62) or not P.troncs(but,.83).is_empty(): continue
			if not P.vue(P.moi.cam.global_position,but+Vector3.UP*float(b.S.h)): continue
			if P.monde.pente(but.x,but.z)>.52: continue
			b.global_position=but
			visee=true
			print("GIBIER axe ",i,"  cible à 13 m ",but)
			break
		verification(visee,"ligne de tir vers le gibier dégagée")
		b.etat = "broute"
		b.t = 9.
		await attendre(.4)
		P.moi.tire = true
		for i in 90:
			# Viser le centre de la capsule et compenser le déplacement durant le vol.
			var c: Vector3 = b.corps.get_child(0).global_position
			var duree:=P.moi.cam.global_position.distance_to(c)/71.
			c+=b.global_basis.z.normalized()*b.v*duree+Vector3.UP*4.9*duree*duree
			P.moi.look_at(Vector3(c.x, P.moi.global_position.y, c.z))
			var rayon:=c-P.moi.cam.global_position
			P.moi.pitch = atan2(rayon.y,Vector2(rayon.x,rayon.z).length())
			b.etat = "broute"
			b.t = 9.
			await get_tree().physics_frame
		P.moi.tire = false
		n += 1
		await attendre(.6)
		if not P.fleches.is_empty() and is_instance_valid(P.fleches[-1]):
			print("GIBIER dernière flèche ",P.fleches[-1].position," cible ",b.corps.get_child(0).global_position)
		print("Tir %d · %d flèches restantes · cerf à %.1f m · vie %.1f"%[n,P.moi.fleches,P.moi.position.distance_to(b.position),b.vie])
	await attendre(2.)
	print("cerf mort ", b.mort, " en ", n, " flèches, vie ", b.vie)
	await photo("chasse")
	P.moi.global_position = b.lieu() + Vector3(.8, .3, .8)
	P.moi.look_at(Vector3(b.lieu().x, P.moi.global_position.y, b.lieu().z))
	await attendre(.4)
	print("action : ", P.moi.action.get("tx", "RIEN"))
	P.auto_e = true
	await attendre(4.)
	await photo("depece")
	print("viande ", P.moi.viande)
	# Le poêle de la tour est un foyer de plus. La cuisine de ce scénario
	# se fait toujours au feu de camp, à proximité de la zone de tir.
	var f: Vector3 = P.lieux.L.camp.foyer.pos
	verification(f.distance_to(P.lieux.L.camp.p)<1. and P.pres_du_feu(f),"feu de camp allumé")
	P.moi.global_position = f + Vector3(1.2, .4, 1.2)
	P.moi.look_at(Vector3(f.x, P.moi.global_position.y, f.z))
	P.moi.pitch = -.4
	P.moi.faim = 30.
	await attendre(.4)
	print("action : ", P.moi.action.get("tx", "RIEN"))
	P.auto_e = true
	await attendre(4.6)
	P.auto_e = false
	await photo("cuisine")
	var av := P.moi.faim
	P.moi.manger()
	print("cuite, faim ", roundi(av), " → ", roundi(P.moi.faim))
	verification(P.moi.faim>av+40.,"dépeçage, cuisson et repas")
	P._recevoir({fusil = 1, reserve = 4})
	var w := P.wendigo
	heure(22.)
	w.visible = true
	# Même cible et vraie dispersion. Une zone de tir dégagée, y compris sur terrain pentu.
	for k2 in 32:
		var b2 := P.moi.position + Vector3.BACK.rotated(Vector3.UP,k2*TAU/32.)*11.6
		b2.y = P.monde.sol(b2.x,b2.z)
		if P.monde.interdit(b2.x,b2.z,.58) or not P.troncs(b2,.72).is_empty(): continue
		if not P.vue(P.moi.cam.global_position,b2+Vector3.UP*1.5): continue
		w.global_position = b2
		break
	w.passer("guette", 30.)
	var v0 := w.vie
	for i in 60:
		P.moi.look_at(Vector3(w.global_position.x, P.moi.global_position.y, w.global_position.z))
		await get_tree().physics_frame
	P.moi.vise = true
	for k2 in 28:
		var milieu: Vector3 = w.corps.get_child(0).global_position
		var rayon := milieu-P.moi.cam.global_position
		P.moi.rotation.y = atan2(-rayon.x,-rayon.z)
		P.moi.pitch = atan2(rayon.y,Vector2(rayon.x,rayon.z).length())
		await get_tree().physics_frame
	P.moi.armes.tir_fusil()
	P.moi.vise = false
	await attendre(.5)
	print("Wendigo, vie ", v0, " → ", w.vie, ", état ", w.etat)
	verification(w.vie<v0,"dégâts du fusil")
## Une nuit dehors, sans rien faire : que se passe-t-il vraiment ?
func nuit() -> void:
	P.moi.invul = 0.
	P.moi.vie = 100.
	P.moi.faim = 100.
	P.moi.chaleur = 100.
	P.ciel.heure = 17.8
	P.ciel.vitesse = 24. / (22. * 60.)
	P.t_jeu = 200.
	await placer(P.lieux.L.scierie.p + Vector3(-16, 0, -6), 0., 0.)
	Engine.time_scale = 4.
	var der := ""
	var t := 0.
	while t < 640. and not P.fini:
		await get_tree().physics_frame
		t += 1. / 60.
		var e := P.wendigo.etat
		if e != der:
			der = e
			print("  %4d s  %05.2f h  Wendigo %-8s à %3d m   vie %d chaleur %d" % [t, P.ciel.heure, e, P.wendigo.global_position.distance_to(P.moi.global_position), P.moi.vie, P.moi.chaleur])
		P.moi.rotation.y += .004
	print("fin de la nuit : fini ", P.fini, " mort ", P.moi.mort, " vie ", roundi(P.moi.vie), " heure ", snappedf(P.ciel.heure, .1))
	Engine.time_scale = 1.
func fusillade() -> void:
	heure(12.)
	var g: Dictionary = P.lieux.L.meules
	await placer(g.porte + Basis(Vector3.UP, g.a) * Vector3(-6, 0, 3), g.a + PI + .5, 0.)
	P._recevoir({fusil = 1, reserve = 9})
	var w := P.wendigo
	P.set_process(false)
	for l in [0., 1.]:
		w.visible = true
		w.etat = "essai"
		devant(w, 8.)
		w.leve = l
		w.rotation.y = P.moi.rotation.y + (0. if l else 1.4)
		for i in 20:
			w.animer(.016)
			await get_tree().physics_frame
		var h := w.global_position + Vector3.UP * (1.9 if l else 1.25)
		P.moi.look_at(Vector3(h.x, P.moi.global_position.y, h.z))
		P.moi.pitch = atan2(h.y - P.moi.cam.global_position.y, 8.)
		await attendre(1.)
		var v0 := w.vie
		P.moi.armes.tir_fusil()
		await attendre(.3)
		print("fusil sur Wendigo ", "dressé" if l else "à quatre pattes", " : ", v0, " → ", w.vie, " puis ", w.etat)
	var b: Bete = P.betes.filter(func(x): return x.espece == "sanglier")[0]
	devant(b, 7.)
	b.etat = "broute"
	b.t = 20.
	await attendre(.3)
	devant(b, 7.)
	P.moi.pitch = atan2(b.global_position.y + .5 - P.moi.cam.global_position.y, 7.)
	await attendre(.8)
	devant(b, 7.)
	await get_tree().physics_frame
	P.moi.armes.tir_fusil()
	await attendre(1.5)
	P.set_process(true)
	print("sanglier : vie ", b.vie, " mort ", b.mort)
	await photo("sanglier")
	P.ciel.heure = 23.
	P.moi.global_position = P.lieux.vers("meules", Vector3(2.4, .3, -6.2))
	P.wendigo.visible = false
	await attendre(.3)
	P.moi.look_at(P.lieux.vers("meules", Vector3(3.6, .3, -6.7)))
	await attendre(.4)
	print("action au lit : ", P.moi.action.get("tx", "RIEN"))
	await photo("chambre")
	P.executer("dormir", [], P.moi)
	await attendre(1.)
	print("heure au réveil ", snappedf(P.ciel.heure, .1))
func fleches() -> void:
	heure(10.)
	await placer(P.lieux.L.gare.p + Vector3(-3, 0, -12), PI, 0.)
	P.moi.armes.choisir("arc")
	var b: Bete = P.betes.filter(func(x): return x.espece == "cerf" and not x.mort)[1]
	for n in 5:
		devant(b, 13.)
		await attendre(.4)
		P.moi.tire = true
		for i in 90:
			var c := b.global_position + Vector3.UP * 1.05
			P.moi.look_at(Vector3(c.x, P.moi.global_position.y, c.z))
			P.moi.pitch = atan2(c.y - P.moi.cam.global_position.y, 13.) + .016
			b.etat = "broute"
			b.t = 9.
			await get_tree().physics_frame
		var te := P.moi.armes.tend
		var o := b.global_position
		P.moi.tire = false
		var vu := false
		for i in 60:
			await get_tree().physics_frame
			if P.fleches.size() and not vu:
				vu = true
				print("tir ", n, " tension ", snappedf(te, .01), " départ ", P.fleches[-1].global_position, " vitesse ", P.fleches[-1].v, " cerf ", o)
		print("   cerf à ", b.global_position, " ", b.etat, " vie ", b.vie, "  flèche ", P.fleches[-1].global_position if P.fleches.size() else "consommée")

# Complément de l'essai de trajet. Marge de la capsule et escaliers compris.
func acces() -> void:
	heure(11.)
	P.moi.invul = 1e9
	var erreurs := 0
	for k in ["meules", "col", "scierie", "abandon"]:
		var l: Dictionary = P.lieux.L[k]
		var seuil: Vector3 = l.porte + Basis(Vector3.UP,l.a)*Vector3(0,0,.50)
		await placer(seuil, l.a)
		P.auto_dir = Vector2(0,-1.)
		for i in 300:
			await get_tree().physics_frame
			if P.lieux.dedans(P.moi.global_position) == k: break
		P.auto_dir = Vector2.ZERO
		var ok: bool = P.lieux.dedans(P.moi.global_position) == k
		print("Entrée ", k, " ", "OK" if ok else "BLOQUÉE", " à ", P.moi.global_position)
		if not ok:
			erreurs += 1
			await photo("entree-"+k)
			continue
		P.moi.rotation.y += PI
		P.auto_dir = Vector2(0,-1.)
		for i in 190:
			await get_tree().physics_frame
			if P.moi.global_position.distance_to(seuil) < .75: break
		P.auto_dir = Vector2.ZERO
		var sorti := P.lieux.dedans(P.moi.global_position) == "" and P.moi.global_position.distance_to(seuil) < 1.
		print("Sortie ", k, " ", "OK" if sorti else "BLOQUÉE")
		if not sorti: erreurs += 1
	print("Accès : ", erreurs, " erreurs")
	if erreurs: get_tree().quit(1)

func parois() -> void:
	var m := P.monde
	var erreurs := 0
	var essais := 0
	var arrets := 0
	var w := P.wendigo
	P.set_process(false)
	var b := P.betes[0]
	w.visible = true
	# Attaque frontale sur chaque paroi depuis 4 orientations. Les entités pilotent
	# leur déplacement habituel avec une forte vitesse initiale, sans aide de l'évitement.
	for centre in m.falaises._barres:
		for axe in [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]:
			var p: Vector2 = centre + axe * 14.
			if m.interdit(p.x,p.y,.55): continue
			for i in 68:
				var q: Vector2 = p - axe*.22
				if m.interdit(q.x,q.y,.52): break
				p = q
			if not m.falaises.bloque(p.x-axe.x*.7,p.y-axe.y*.7,.5): continue
			for animal in [b,w]:
				animal.global_position = Vector3(p.x,m.sol(p.x,p.y),p.y)
				animal.rotation.y = atan2(-axe.x,-axe.y)
				animal.v = 8.
				animal.vit = 8.
				essais += 1
				for f in 18:
					var avant: Vector3 = animal.global_position
					animal.bouger(1./60.)
					var apres: Vector3 = animal.global_position
					if m.falaises.bloque(apres.x,apres.z,.01):
						erreurs += 1
						break
					if (apres-avant).dot(Vector3(-axe.x,0,-axe.y)) < .07: arrets += 1
			if essais%12 == 0: await img(1)
	print("Approches cerf et Wendigo : ", essais, ", pas déviés ou arrêtés ", arrets, ", pénétrations ", erreurs)
	if erreurs or essais < 20: get_tree().quit(1)

func verification(ok: bool, quoi: String) -> void:
	print(("OK  " if ok else "ÉCHEC  ")+quoi)
	if not ok:
		push_error(quoi)
		get_tree().quit(1)

func agir_sur(k: String) -> bool:
	await attendre(.24)
	if P.moi.action.get("k","")!=k:
		verification(false, "%s attendu, reçu %s" % [k,str(P.moi.action)])
		return false
	P.auto_e = true
	await attendre(P.moi.action.d+.29)
	verification(not P.auto_e,"interaction "+k)
	return true

func chercher_sol(mode: String) -> bool:
	var j := P.moi
	for z in range(-85,95,2):
		for x in range(-85,95,2):
			if P.monde.pente(x,z)>.22 or P.monde.interdit(x,z,.6) or not P.troncs(Vector3(x,0,z),.7).is_empty(): continue
			j.position = Vector3(x,P.monde.sol(x,z)+.07,z)
			j.rotation.y = 0.
			if not P.survie.proposition(j,mode).ok: continue
			await placer(j.position,0.,-.25)
			if P.survie.proposition(j,mode).ok: return true
	return false

func survie() -> void:
	heure(12.)
	var j := P.moi
	var s := P.survie
	var m := P.monde
	var cible := -1
	j.invul = 1e6
	for i in m.silhouettes:
		var b := s.base(i)
		if absf(b.x)>115. or absf(b.z)>115. or m.pente(b.x,b.z)>.22: continue
		var o := b+Vector3.BACK*1.35
		o.y = m.sol(o.x,o.z)+.1
		if not m.passage(o,b,.14) or not P.troncs(o,.75).is_empty(): continue
		await placer(o,0.,-.26)
		if j.action.get("k","")=="couper" and s.jeune(j)==i:
			cible = i
			break
	verification(cible>=0,"sapin accessible")
	if cible<0: return
	print("Arbre ",cible," à ",s.base(cible))
	P.auto_e = true
	await attendre(.48)
	await photo("hache")
	await attendre(4.2)
	verification(m.coupes.has(cible) and s.piles.size()==1,"chute et création d’une pile")
	if s.piles.is_empty(): return
	j.pitch = -.58
	await photo("rondins")
	P.auto_dir = Vector2(0,-1)
	await attendre(.38)
	P.auto_dir = Vector2.ZERO
	if not await agir_sur("bois"): return
	verification(j.rondins==3,"transport des trois rondins")
	P.demander("deposer")
	verification(j.rondins==0 and s.piles.size()==1,"dépôt")
	if not await agir_sur("bois"): return
	verification(await chercher_sol("abri"),"emplacement d’abri valide")
	await photo("plan")
	if not await agir_sur("batir"): return
	verification(j.rondins==1 and j.plan=="feu" and P.lieux.abris.size()==1,"abri construit, un rondin restant")
	if P.lieux.abris.is_empty(): return
	var abri: Node3D = P.lieux.abris[0]
	print("Abri ",abri.position)
	P.demander("deposer")
	await attendre(.3)
	await photo("abri")
	j.chaleur = 50.
	P.auto_dir = Vector2(0,-1)
	for pas in 165:
		await get_tree().physics_frame
		if abri.to_local(j.position).z < .45: break
	P.auto_dir = Vector2.ZERO
	await attendre(.35)
	await photo("sous-abri")
	var chaud := j.chaleur
	await attendre(.66)
	print("Sous l’abri ",abri.to_local(j.position)," chaleur ",chaud," → ",j.chaleur)
	verification(P.lieux.dedans(j.position)=="abri" and is_equal_approx(chaud,j.chaleur),"entrée à pied et protection du froid")
	j.rotation.y = PI
	P.auto_dir = Vector2(0,-1)
	for pas in 165:
		await get_tree().physics_frame
		if abri.to_local(j.position).z > 2.5: break
	P.auto_dir = Vector2.ZERO
	await attendre(.2)
	verification(abri.to_local(j.position).z>2.42,"sortie à pied")
	for lot in s.piles.values():
		var obj: Node3D = lot.objet
		j.look_at(Vector3(obj.position.x,j.position.y,obj.position.z))
	if not await agir_sur("bois"): return
	verification(await chercher_sol("feu"),"emplacement de feu valide")
	j.chaleur = 30.
	if not await agir_sur("batir"): return
	await attendre(1.)
	verification(j.rondins==0 and P.lieux.foyers.size()==s.dotation+1 and P.pres_du_feu(j.position) and j.chaleur>31.,"foyer allumé et chaleur reçue")
	await photo("foyer")
	P.seul()
	await attendre(.5)
	verification(m.coupes.is_empty() and P.lieux.abris.is_empty() and P.lieux.foyers.size()==s.dotation and s.piles.is_empty(),"nouvelle partie, forêt et foyers restaurés")

func portraits() -> void:
	heure(11.)
	var g: Vector3 = P.lieux.L.camp.p
	await placer(g+Vector3(0,0,3.8),0.,0.)
	P.interface.visible=false
	P.moi.visible=false
	P.cam.make_current()
	for i in 4:
		var acteur := Humain.new(P.COULEURS[i]*2.6,P.COULEURS[i]*1.4,i)
		P.add_child(acteur)
		acteur.position = Vector3(g.x,P.monde.sol(g.x,g.z+2.7)+.09,g.z+2.7)
		acteur.rotation.y = -.28
		P.cam.position = acteur.position+Vector3(0,1.61,.91)
		P.cam.rotation = Vector3(-.055,0,0)
		P.cam.fov = 38.
		for k2 in 25:
			acteur.poser(0.,.017,"",0.,0.)
			acteur.ecrire()
			await img(1)
		await photo("visage%d" % i)
		acteur.queue_free()

## Les extrémités, exclues de l'ancien test de trajet pour éviter les bâtiments.
## On les parcourt ici sans saut ni déblocage automatique.
func liaisons() -> void:
	heure(12.)
	P.moi.invul = 1e6
	var total := 0
	Engine.time_scale = 3.
	for k2 in P.monde.c.routes.size():
		var pts: Array = P.monde.c.routes[k2][1]
		for bout in [0,1]:
			var i0 := 0 if bout==0 else pts.size()-13
			var fin := 13 if bout==0 else pts.size()
			var debut := Vector3(pts[i0][0],-200,pts[i0][1])
			P.auto_dir = Vector2.ZERO
			await placer(debut,0.)
			P.auto_dir = Vector2(0,-1)
			var ix := i0+1
			for tick in 750:
				var pos := P.moi.position
				var but := Vector3(pts[ix][0],pos.y,pts[ix][1])
				if pos.distance_to(but)<1.55:
					ix+=1
					if ix>=fin: break
					continue
				P.moi.look_at(but)
				await get_tree().physics_frame
			P.auto_dir = Vector2.ZERO
			print("Extrémité ",k2,"/",bout," : ",ix," sur ",fin," position ",P.moi.position)
			if ix==fin: total+=1
			else: await photo("bout-%d-%d"%[k2,bout])
	Engine.time_scale = 1.
	verification(total==14, "%d sur 14 extrémités parcourues" % total)

## Poursuivre la même cible immobile que dans l'épreuve de nuit. Ce test
## sépare le choix de l'itinéraire des délais aléatoires de la chasse.
func approche() -> void:
	heure(21.)
	var m := P.monde
	var w := P.wendigo
	var cible: Vector3 = P.lieux.L.scierie.p+Vector3(-16,0,-6)
	cible.y = m.sol(cible.x,cible.z)
	await placer(cible,0.,0.)
	P.set_process(false)
	var entrees := 0
	var essais := 0
	var traversees := 0
	w.visible = true
	for k2 in 24:
		var depart := cible+Vector3.BACK.rotated(Vector3.UP,k2*TAU/24.)*32.
		depart.y = m.sol(depart.x,depart.z)
		if m.interdit(depart.x,depart.z,.68) or not P.lieux.libre(depart.x,depart.z): continue
		if not P.troncs(depart,.80).is_empty(): continue
		w.global_position = depart
		w.rotation.y = atan2(cible.x-depart.x,cible.z-depart.z)
		w.v = 0.
		w.leve = 0.
		w.veut_leve = 0.
		w.passer("charge",14.)
		m.detour.attente = 0.
		essais+=1
		var distance := 32.
		for frame in 360:
			var ancien := w.position
			w.vit = 7.4
			w.aller(cible,1./30.,3.6)
			w.bouger(1./30.)
			if not m.passage(ancien,w.position,.42): traversees+=1
			distance = w.position.distance_to(cible)
			if distance<2.35:
				entrees+=1
				break
		print("Angle ",15*k2," distance finale ",snappedf(distance,.1))
		await img(1)
		if essais>=10: break
	print("Poursuites ",entrees,"/",essais," ; passages interdits ",traversees)
	verification(traversees==0 and entrees>0,"déplacements du Wendigo")

func apparitions() -> void:
	await load("res://outils/apparitions.gd").new().lancer(self)

func chutes() -> void:
	await load("res://outils/chutes.gd").new().vues(self)

func vie() -> void:
	await load("res://outils/vie.gd").new().lancer(self)

func affut() -> void:
	await load("res://outils/affut.gd").new().lancer(self)

func instinct() -> void:
	await load("res://outils/instinct.gd").new().lancer(self)

func ia_betes() -> void:
	await load("res://outils/ia_betes.gd").new().tester(self)

func ia_secte() -> void:
	await load("res://outils/ia_secte.gd").new().tester(self)

func gestes_wendigo() -> void:
	await load("res://outils/gestes_wendigo.gd").new().lancer(self)
func grottes() -> void:
	await load("res://outils/grottes_essai.gd").new().lancer(self)
func vivante() -> void:
	await load("res://outils/vivante.gd").new().lancer(self)
func traque() -> void:
	await load("res://outils/traque.gd").new().lancer(self)
func ia_wendigo() -> void:
	await load("res://outils/ia_wendigo.gd").new().tester(self)

func peche() -> void:
	await load("res://outils/peche.gd").new().tester(self)

func insectes() -> void:
	await load("res://outils/insectes.gd").new().tester(self)

func fenetre() -> void:
	await load("res://outils/fenetre.gd").new().tester(self)
func allures() -> void:
	await load("res://outils/allures.gd").new().tester(self)
func envols() -> void:
	await load("res://outils/envols.gd").new().lancer(self)
func humains() -> void:
	await load("res://outils/humains.gd").new().tester(self)
func atelier6() -> void:
	await load("res://outils/atelier6.gd").new().tester(self)
func fluide() -> void:
	await load("res://outils/fluide.gd").new().lancer(self)
func obstacles() -> void: # ce que rochers, chablis et bâtiments occupent, pour l'atelier de la carte
	var b := PackedByteArray()
	b.resize(841 * 841)
	var e := P.get_world_3d().direct_space_state
	var f := SphereShape3D.new()
	f.radius = .55
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f
	q.collision_mask = 1
	for z in 841:
		for x in 841:
			var o := Vector3(x * .5 - 210., 0, z * .5 - 210.)
			if maxf(absf(o.x), absf(o.z)) > 200.: b[z * 841 + x] = 1; continue
			var dur: bool = P.monde.falaises.bloque(o.x, o.z, .5) or P.monde.chablis.bloque(o.x, o.z, .5)
			if not dur:
				o.y = P.monde.sol(o.x, o.z) + 1.25
				q.transform.origin = o
				dur = e.intersect_shape(q, 1).size() > 0
			b[z * 841 + x] = int(dur)
	var s := FileAccess.open(str(P.arg.sortie) + "/obstacles.bin", FileAccess.WRITE)
	s.store_buffer(b)
	s.close()
	print("OBSTACLES ", b.count(1))
func avalanche() -> void:
	await load("res://outils/avalanche.gd").new().lancer(self)
func derive() -> void:
	await load("res://outils/derive.gd").new().lancer(self)
func histoire() -> void:
	await load("res://outils/histoire.gd").new().lancer(self)
func zones() -> void:
	await load("res://outils/zones.gd").new().lancer(self)
func retours() -> void:
	await load("res://outils/retours.gd").new().lancer(self)
func van() -> void:
	await load("res://outils/van.gd").new().lancer(self)
func percees() -> void:
	await load("res://outils/percees.gd").new().lancer(self)
func visite() -> void:
	await load("res://outils/visite.gd").new().lancer(self)
func bloque() -> void:
	await load("res://outils/bloque.gd").new().lancer(self)
func combles() -> void:
	await load("res://outils/combles.gd").new().lancer(self)
func gore() -> void:
	await load("res://outils/gore.gd").new().lancer(self)
func saut() -> void:
	await load("res://outils/saut.gd").new().lancer(self)
func allure() -> void:
	await load("res://outils/allure.gd").new().lancer(self)
func imprevu() -> void:
	await load("res://outils/imprevu.gd").new().lancer(self)
func tetes() -> void:
	await load("res://outils/tetes.gd").new().lancer(self)
func contact() -> void:
	await load("res://outils/contact.gd").new().lancer(self)
func eaux_photos() -> void:
	await load("res://outils/eaux_photos.gd").new().lancer(self)
func skidiag() -> void:
	await load("res://outils/skidiag.gd").new().lancer(self)
func gros_plans() -> void:
	await load("res://outils/gros_plans.gd").new().lancer(self)
func prises() -> void:
	await load("res://outils/prises.gd").new().lancer(self)
