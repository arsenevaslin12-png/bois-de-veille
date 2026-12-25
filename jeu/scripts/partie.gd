class_name Partie
extends Node3D
## Le chef d'orchestre. L'hôte décide ; les autres reçoivent. Seul, on est son propre hôte.
const PORT := 7777
const COULEURS := [Color(.62, .11, .08), Color(.12, .34, .20), Color(.13, .22, .50), Color(.62, .40, .10)]
var monde := Monde.new()
var survie := preload("res://scripts/survie.gd").new()
var ciel := Ciel.new()
var lieux := Lieux.new()
var neige: SnowDeformation
var interface: Interface
var cam := Camera3D.new()
var arg := {}
var en_jeu := false
var joueurs := {}
var moi: Joueur
var betes: Array[Bete] = []
var wendigo: Wendigo
var t_jeu := 0.
var jour := 0
var sensibilite := 1.
var etait_nuit := false
var fini := false
var auto_dir := Vector2.ZERO
var auto_court := false
var auto_e := false
var pieces := {}
var cable := -1.
var fusil_libre := true
var boites := []
var fleches := []
var bruits := []
var rn: Node3D
var ski := Ski.new()
var prises := Prises.new()
var separe := Separe.new()
var boules := Boules.new()
var avalanche := Avalanche.new()
var derive := Derive.new()
var carnage := Carnage.new()
var remous := Remous.new()
var anselme := FauxAmi.new()
var combles := Combles.new()
var histoire := Histoire.new()
var reperes := Reperes.new()
var rencontres := preload("res://scripts/rencontres.gd").new()
var memoire := Memoire.new()
var salon := []
var traitre_voulu := false
var votes := {}
var t_vote := -1.
var env := 0.
var envm := 0.
var balise: PacketPeerUDP
var ecoute: PacketPeerUDP
var trouvees := {}
var t_bal := 0.
var mon_nom := "Trappeur"
var ambiance_t := 20.
var petite_faune := preload("res://scripts/petite_faune.gd").new()
var hiver := preload("res://scripts/hiver.gd").new()
var pistes := preload("res://scripts/pistage.gd").new()
var silence := false
var vols := preload("res://scripts/vols.gd").new()
var eaux := preload("res://scripts/eaux.gd").new()
var vivants := preload("res://scripts/vivants.gd").new()
var secte := preload("res://scripts/secte.gd").new()
var recit := preload("res://scripts/recit.gd").new()
var quotidien := preload("res://scripts/quotidien.gd").new()
var interieur := preload("res://scripts/interieurs.gd").new()
var sauvegarde := preload("res://scripts/sauvegarde.gd").new()
var veille := preload("res://scripts/veille.gd").new()
var fenetres := preload("res://scripts/fenetres.gd").new()
const TACTIQUES := ["","file","leurre","rabat","affut","arbre","harde","absence"]
const ETATS_BETES := ["broute","va","guette","fuit","mulote","fouille","encercle","attaque","piste","mort","boit","dort","blesse","charge","chasse","mange","cache","abri","teste","retour"]

func _ready() -> void:
	get_tree().auto_accept_quit = false
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		arg[q[0].trim_prefix("--")] = q[1] if q.size() > 1 else "1"
	add_child(Sons.new())
	interface = Interface.new()
	interface.partie = self
	add_child(interface)
	await etape(0.)
	add_child(monde)
	await etape(.35)
	add_child(ciel)
	add_child(lieux)
	lieux.construire(monde)
	veille.name="Veille"
	add_child(veille)
	veille.installer(self)
	fenetres.name="Fenetres"
	add_child(fenetres)
	fenetres.installer(self)
	vols.name="Vols"
	add_child(vols)
	vols.installer(self)
	await etape(.6)
	monde.sousbois(lieux)
	for obstacle in murs(): monde.detour.exclure(Vector2(obstacle.x,obstacle.y),obstacle.z+.55)
	vivants.name="Vivants"
	vivants.p=self
	add_child(vivants)
	eaux.name="Eaux"
	add_child(eaux)
	eaux.installer(self)
	secte.name="Secte"
	add_child(secte)
	secte.installer(self)
	await etape(.9)
	cam.fov = 76
	cam.near = .05
	cam.far = 14000
	add_child(cam)
	cam.current = true
	cam.add_to_group("Player")
	rn = Node3D.new()
	add_child(rn)
	add_child(pistes)
	pistes.installer(self)
	survie.installer(self)
	add_child(survie)
	for service in [quotidien, recit, sauvegarde]:
		service.name = service.get_script().resource_path.get_file().get_basename().capitalize()
		add_child(service)
		service.installer(self)
	interieur.installer(self)
	neige = SnowDeformation.new()
	neige.create_surface = false
	neige.snow_depth = .3
	neige.world_size = 40.
	neige.resolution = 2048
	neige.kick_burst = 14
	neige.kick_clump_size = .03
	neige.press_bodies = false
	neige.floor_layer = 0
	var pr := ReliefNeige.new()
	pr.W = monde
	neige.terrain_height_provider = pr
	add_child(neige)
	add_child(preload("res://scripts/flocons.gd").new())
	add_child(hiver)
	ski.installer(self)
	add_child(ski)
	prises.installer(self)
	add_child(prises)
	separe.installer(self)
	add_child(separe)
	boules.installer(self)
	add_child(avalanche)
	avalanche.installer(self)
	add_child(derive)
	derive.installer(self)
	add_child(boules)
	remous.installer(self)
	add_child(remous)
	carnage.installer(self)
	add_child(carnage)
	var ambiance := preload("res://scripts/ambiance.gd").new()
	ambiance.P = self
	ambiance.name = "Ambiance"
	add_child(ambiance)
	hiver.installer(self)
	add_child(petite_faune)
	petite_faune.installer(self)
	multiplayer.peer_connected.connect(_arrive)
	multiplayer.peer_disconnected.connect(_parti)
	multiplayer.server_disconnected.connect(func(): quitter("L'hôte est parti"))
	multiplayer.connection_failed.connect(func(): quitter("Connexion impossible"))
	multiplayer.connected_to_server.connect(func(): rpc_id(1, "_nom", mon_nom))
	interface.pret()
	if arg.has("vues"): vues()
	elif arg.has("diag"): diag()
	elif arg.has("fenetres") and arg.has("reseau"):
		var essai_fenetre:=preload("res://outils/fenetre_reseau.gd").new()
		essai_fenetre.P=self
		add_child(essai_fenetre)
	elif arg.has("prises") and arg.has("reseau"):
		var essai_prises: Node = load("res://outils/reseau_histoire.gd" if arg.prises == "histoire" else "res://outils/reseau_prises.gd").new()
		essai_prises.P = self
		essai_prises.name = "EssaiPrises"
		add_child(essai_prises)
	elif arg.has("essai") or arg.has("reseau") or arg.has("film"):
		var e: Node = load("res://outils/%s.gd" % ("essai" if arg.has("essai") else "reseau" if arg.has("reseau") else "recit_film" if arg.film=="recit" else "sauvage_film" if arg.film=="sauvage" else "fauve_film" if arg.film=="fauve" else "univers_film" if arg.film=="univers" else "cameras_film" if arg.film=="cameras" else "garde_film" if arg.film=="garde" else "registre_film" if arg.film=="registre" else "vivants_film" if arg.film=="vivants" else "veille_film" if arg.film=="veille" else "film")).new()
		e.set("P", self)
		add_child(e)
func etape(k: float) -> void:
	interface.chargement(k)
	await get_tree().process_frame
	await get_tree().process_frame

# ---------- Salon et réseau
func en_ligne() -> bool: return multiplayer.multiplayer_peer != null and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer
func hote() -> bool: return not en_ligne() or multiplayer.is_server()
func seul() -> void:
	salon = [[1, mon_nom]]
	lancer()
func creer() -> bool:
	var p := ENetMultiplayerPeer.new()
	if arg.has("reseau"): p.set_bind_ip("127.0.0.1")
	if p.create_server(PORT, 3) != OK: return false
	multiplayer.multiplayer_peer = p
	salon = [[1, mon_nom]]
	balise = PacketPeerUDP.new()
	balise.set_broadcast_enabled(not arg.has("reseau"))
	balise.set_dest_address("127.0.0.1" if arg.has("reseau") else "255.255.255.255", PORT + 1)
	interface.maj_salon()
	return true
func chercher() -> void:
	trouvees = {}
	ecoute = PacketPeerUDP.new()
	ecoute.bind(PORT + 1, "127.0.0.1" if arg.has("reseau") else "*")
func rejoindre(ip: String) -> void:
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, PORT) == OK: multiplayer.multiplayer_peer = p
func _arrive(i: int) -> void:
	if hote() and en_jeu: multiplayer.multiplayer_peer.disconnect_peer(i)
func _parti(i: int) -> void:
	if not hote(): return
	salon = salon.filter(func(s): return s[0] != i)
	rpc("_salon", salon)
	if joueurs.has(i): rpc("_depart", i)
@rpc("any_peer", "reliable")
func _nom(n: String) -> void:
	if en_jeu or salon.size() >= 4: return
	salon.append([multiplayer.get_remote_sender_id(), n.substr(0, 14)])
	rpc("_salon", salon)
@rpc("authority", "call_local", "reliable")
func _salon(l: Array) -> void:
	salon = l
	interface.maj_salon()
@rpc("authority", "call_local", "reliable")
func _depart(i: int) -> void:
	if not joueurs.has(i): return
	var j: Joueur = joueurs[i]
	survie.deposer(j)
	interface.dire("%s est parti" % j.nom)
	ski.oublier(i)
	for k in pieces:
		if pieces[k].porteur == i:
			pieces[k].porteur = 0
			pieces[k].noeud.global_position = j.global_position
	j.queue_free()
	joueurs.erase(i)
func lancer() -> void: # hôte
	var tr := -1
	if traitre_voulu and salon.size() >= 3: tr = salon.pick_random()[0]
	for s in salon:
		if s[0] != 1: rpc_id(s[0], "_demarrer", salon, s[0] == tr)
	_demarrer(salon, tr == 1)
	if tr != -1 and tr != 1 and joueurs.has(tr): joueurs[tr].set_meta("traitre", true)
@rpc("authority", "reliable")
func _demarrer(l: Array, traitre: bool) -> void:
	nettoyer()
	salon = l
	var d: Vector3 = lieux.L.meules.porte
	var a: float = lieux.L.meules.a
	var je := multiplayer.get_unique_id() if en_ligne() else 1
	for k in l.size():
		var j := Joueur.new()
		j.partie = self
		j.id = l[k][0]
		j.nom = l[k][1]
		j.couleur = COULEURS[k % 4]
		j.variante = k % 4
		j.local = j.id == je
		j.name = "J%d" % j.id
		var o := d + Basis(Vector3.UP, a) * Vector3((k - (l.size() - 1) * .5) * 1.3, 0, 2.2)
		j.position = Vector3(o.x, monde.sol(o.x, o.z) + .05, o.z)
		j.rotation.y = a
		j.cible_p = j.position
		j.cible_r = a
		if j.local:
			moi = j
			j.traitre = traitre
			cam.remove_from_group("Player")
		add_child(j)
		joueurs[j.id] = j
	neige._resolve_focus()
	neige.clear()
	ciel.heure = 8.6
	en_jeu = true
	fini = false
	t_jeu = 0.
	jour = 0
	etait_nuit = false
	cable = -1.
	votes = {}
	t_vote = -1.
	for i in lieux.foyers.size(): lieux.foyers[i].feu = 400. if lieux.foyers[i].depart else 0.
	poser_objets()
	peupler()
	interface.debut(traitre)
	veille.debut()
	ski.debut()
	prises.vider()
	separe.vider()
	separe.debut(hash(str(salon)))
	carnage.vider()
	carnage.debut()
	if not anselme.P:
		anselme.installer(self)
		add_child(anselme)
		add_child(combles)
		combles.installer(self)
		add_child(histoire)
		histoire.installer(self)
		add_child(rencontres)
		add_child(reperes)
		reperes.installer(self)
		rencontres.P = self
		add_child(memoire)
		memoire.installer(self)
	anselme.vider()
	combles.vider()
	remous.vider()
	boules.vider()
	avalanche.vider()
	derive.vider()
	quotidien.demarrer()
	if sauvegarde.attente.is_empty(): recit.debut()
	histoire.debut()
	memoire.visible = not histoire.mene() # les morts et les billets de l'ancien récit
	rencontres.vider()
	reperes.vider()
	sauvegarde.debut()
	if not arg.has("essai") and not arg.has("film") and not arg.has("reseau"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func nettoyer() -> void:
	ski.vider()
	prises.vider()
	separe.vider()
	boules.vider()
	avalanche.vider()
	derive.vider()
	vivants.vider()
	vols.vider()
	eaux.vider()
	recit.vider()
	quotidien.vider()
	veille.vider()
	secte.vider()
	petite_faune.vider()
	pistes.vider()
	silence=false
	survie.vider()
	monde.detour.attente = 0.
	for j in joueurs.values(): j.queue_free()
	for b in betes: b.queue_free()
	if wendigo: wendigo.queue_free()
	wendigo = null
	for e in rn.get_children():
		rn.remove_child(e)
		e.queue_free()
	joueurs = {}
	betes = []
	fleches = []
	boites = []
	bruits = []
	pieces = {}
func quitter(m := "") -> void:
	en_jeu = false
	nettoyer()
	if en_ligne(): multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	balise = null
	moi = null
	cam.current = true
	cam.add_to_group("Player")
	neige._resolve_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	interface.titre(m)

# ---------- Ce qu'on trouve
func poser_objets() -> void:
	var cuivre := Outils.pbr("", 1, Color(.72, .45, .2), .3)
	for q in [["fusible", "scierie", "le fusible"], ["courroie", "abandon", "la courroie"]]:
		var n := Node3D.new()
		rn.add_child(n)
		n.global_position = lieux.vers(q[1], Vector3(.45, .82, -2.95))
		if q[0] == "fusible":
			Outils.boite(n, Vector3(.20, .10, .13), Vector3(0, .05, 0), Outils.pbr("", 1, Color(.55, .30, .06), .5))
			for s in [-1, 1]: Outils.boite(n, Vector3(.03, .06, .09), Vector3(s * .115, .05, 0), cuivre)
		else:
			var o := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = .13
			t.outer_radius = .17
			o.mesh = t
			o.material_override = Outils.pbr("", 1, Color(.05, .05, .055), .5)
			o.position.y = .03
			n.add_child(o)
		var l := OmniLight3D.new()
		l.light_color = Color(1., .75, .4)
		l.omni_range = 1.6
		l.light_energy = .9
		l.position.y = .35
		n.add_child(l)
		pieces[q[0]] = {nom = q[2], lieu = q[1], noeud = n, porteur = 0, pose = false}
	fusil_libre = true
	var f := Outils.modele("fusil")
	f.name = "Fusil"
	rn.add_child(f)
	f.global_transform = lieux.L.meules.noeud.global_transform * Transform3D(Basis(), Vector3(-4.12, 1.36, -4.62))
	for m in Outils.mailles(f): m.visible = not m.name.begins_with("PRISE")
	for q in [["meules", Vector3(-3.55, 1.02, -.52)], ["col", Vector3(-.386, .82, -3.08)], ["camp", Vector3(-2.7, .42, 1.1)], ["scierie", Vector3(-.3, .82, -3.1)], ["gare", Vector3(-1.2, .3, 2.5)], ["abandon", Vector3(-.3, .82, -3.1)]]:
		var b := Outils.modele("ammo_box")
		rn.add_child(b)
		b.global_position = lieux.vers(q[0], q[1])
		boites.append({noeud = b, plein = true})
	for q in 9: # des bûches que l'on peut bousculer
		var a := q * .7
		var r := RigidBody3D.new()
		r.mass = 2.2
		r.collision_layer = 8
		r.collision_mask = 1 | 2 | 8
		r.set_meta("matiere", "bois")
		var s := CollisionShape3D.new()
		var y := CylinderShape3D.new()
		y.radius = .075
		y.height = .42
		s.shape = y
		r.add_child(s)
		var m := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = .072
		cy.bottom_radius = .078
		cy.height = .42
		m.mesh = cy
		m.material_override = Outils.pbr("ecorce", 1, Color(.7, .64, .58))
		r.add_child(m)
		rn.add_child(r)
		r.global_position = lieux.L.camp.p + Vector3(sin(a) * 4.6, .8 + q * .05, cos(a) * 4.6)
		r.rotation = Vector3(PI / 2, a, 0)
# Au repos, éviter un pierrier trop raide sous le poitrail ou la croupe.
# Les candidats de repli ont un générateur indépendant pour conserver les autres groupes.
func _repos_possible(q:Vector3,rayon:float) -> bool:
	if monde.pente(q.x,q.z)>.48 or monde.interdit(q.x,q.z,rayon): return false
	if not lieux.libre(q.x,q.z,4.) or not troncs(q,rayon+.19).is_empty(): return false
	var h:=monde.sol(q.x,q.z)
	for d in [Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT,Vector3.LEFT]:
		var bord:Vector3=q+d*rayon
		if absf(monde.sol(bord.x,bord.z)-h)>.53*rayon: return false
	for b in betes:
		if Vector2(q.x-b.position.x,q.z-b.position.z).length()<rayon+float(b.S.rayon)+.43: return false
	return true

func _repos_initial(depart:Vector3,groupe:Vector3,animal:String) -> Vector3:
	var rayon:=maxf(.42,float(Bete.ESPECES[animal].l)*.64)
	if _repos_possible(depart,rayon): return depart
	var choix:=RandomNumberGenerator.new()
	choix.seed=56322+betes.size()
	for i in 96:
		var diametre:=5. if i<32 else 9.
		var q:=groupe+Vector3(choix.randf_range(-diametre,diametre),0.,choix.randf_range(-diametre,diametre))
		if _repos_possible(q,rayon): return q
	return depart

func peupler() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for g in [["cerf", 3, 3], ["lievre", 7, 1], ["renard", 3, 1], ["sanglier", 2, 2], ["loup", 1, 4]]:
		for i in g[1]:
			var o := Vector3.ZERO
			for e in 80:
				o = Vector3(r.randf_range(-170, 170), 0, r.randf_range(-170, 170))
				var v := monde.voie(o.x, o.z)
				if v.w > .2 and v.w < .85 and v.z > 4. and monde.pente(o.x, o.z) < .6 and lieux.libre(o.x, o.z, 14.) and (g[0] != "loup" or o.distance_to(lieux.L.meules.p) > 130.): break
			var chef: Bete = null
			for k in g[2]:
				var depart := o
				for e in 80:
					depart = o + Vector3(r.randf_range(-7,7),0,r.randf_range(-7,7))
					if not monde.interdit(depart.x, depart.z, .75) and lieux.libre(depart.x,depart.z,4.) and troncs(depart,.85).is_empty(): break
				depart = _repos_initial(depart,o,g[0])
				var b := Bete.new(self, g[0], depart)
				b.biche = g[0]=="cerf" and k>0
				add_child(b)
				betes.append(b)
				b.chef = chef
				if not chef: chef = b
	wendigo = Wendigo.new()
	wendigo.partie = self
	wendigo.name="Wendigo"
	wendigo.position = Vector3(0, monde.sol(0, 0), 0)
	add_child(wendigo)
	grottes = Grottes.new()
	grottes.name = "Grottes"
	add_child(grottes)
	grottes.installer(self)
	foret = preload("res://scripts/foret_vivante.gd").new()
	foret.name = "ForetVivante"
	add_child(foret)
	foret.installer(self)

# ---------- Boucle
var grottes: Grottes
var foret
func _process(dt: float) -> void:
	if not interface or not interface.prete: return
	lieux.maj(ciel.nuit(), dt)
	reseau(dt)
	if not en_jeu:
		accueil()
		return
	if (not arg.has("essai") or arg.essai in ["histoire", "visite"]) and not arg.has("film"): ciel.vitesse = 24. / (22. * 60.) * histoire.vitesse()
	t_jeu += dt
	if moi: monde.suivre(moi.global_position)
	var nu := ciel.nuit() > .5
	if etait_nuit and not nu: jour += 1
	etait_nuit = nu
	for b in bruits: b[2] -= dt
	bruits = bruits.filter(func(b): return b[2] > 0.)
	if hote():
		var seuil := 61. if silence else 49.
		var alerte := false
		if wendigo and wendigo.visible and wendigo.etat!="mort":
			for j: Joueur in joueurs.values():
				if j.vivant() and j.global_position.distance_squared_to(wendigo.global_position)<seuil*seuil: alerte=true
		if alerte != silence: rpc_tous("_silence",[alerte])
	vivants.actualiser(dt)
	vols.actualiser(dt)
	eaux.actualiser(dt)
	petite_faune.actualiser(dt,silence)
	hiver.actualiser(dt)
	grottes.actualiser(dt)
	foret.actualiser(dt)
	pistes.actualiser(dt)
	prises.actualiser(dt)
	separe.actualiser(dt)
	boules.actualiser(dt)
	Sons.moi.piece = moi != null and lieux.dedans(moi.global_position) != ""
	avalanche.actualiser(dt)
	derive.actualiser(dt)
	carnage.actualiser(dt)
	anselme.actualiser(dt)
	combles.actualiser(dt)
	histoire.actualiser(dt)
	reperes.actualiser(dt)
	if not arg.has("film") and (not arg.has("essai") or arg.essai in ["histoire", "visite"]): rencontres.actualiser(dt)
	remous.actualiser(dt)
	var chrono := Time.get_ticks_usec()
	secte.actualiser(dt)
	var cout_secte:=Time.get_ticks_usec()-chrono
	veille.actualiser(dt)
	quotidien.actualiser(dt)
	recit.actualiser(dt)
	interieur.actualiser(dt)
	sauvegarde.actualiser(dt)
	for b in betes:
		var ici := b.global_position.distance_squared_to(moi.global_position)
		var d := ici
		if hote() and joueurs.size()>1:
			for j: Joueur in joueurs.values(): d=minf(d,b.global_position.distance_squared_to(j.global_position))
		b.activite(sqrt(d),sqrt(ici))
	if hote():
		chrono=Time.get_ticks_usec()
		decider(dt)
		vivants.mesurer(chrono-cout_secte)
	else: imiter(dt)
	for k in pieces: pieces[k].noeud.visible = not pieces[k].pose and pieces[k].porteur == 0
	if cable > 0.:
		lieux.L.gare.volant.rotation.y += dt * 6.
		lieux.L.gare.cabine.position.y = 4.05 + sin(t_jeu * 3.) * .015
## Le moteur plante en rangeant ses ressources graphiques. Tout est déjà écrit sur le disque : on coupe net.
func fermer() -> void:
	for v in get_tree().get_nodes_in_group("sources_audio"): v.stop()
	get_window().hide()
	await get_tree().create_timer(.15).timeout
	OS.kill(OS.get_process_id())
func _notification(q: int) -> void:
	if q == NOTIFICATION_WM_CLOSE_REQUEST and arg.is_empty(): fermer()
func accueil() -> void: # la caméra glisse lentement devant le chalet
	if arg.has("vues") or arg.has("diag"): return
	var a := Time.get_ticks_msec() * .00011
	var g: Node3D = lieux.L.meules.noeud
	var c := g.global_transform * Vector3(sin(a) * 2.5 - 4.5, .9, 13.5)
	cam.position = Vector3(c.x, maxf(c.y, monde.sol(c.x, c.z) + 1.5), c.z)
	cam.look_at(g.global_transform * Vector3(-4.0, 2.4, 0))
	monde.suivre(cam.position)
	ciel.vitesse = 0.
	ciel.heure = 17.3
func decider(dt: float) -> void:
	for b in betes:
		if not b.mort and not b.repos:
			b.penser(dt)
			b.bouger(dt)
	if wendigo and wendigo.etat != "mort":
		wendigo.penser(dt)
		if wendigo.visible: wendigo.bouger(dt)
	if cable > 0.:
		cable -= dt
		if cable <= 0.:
			cable = 0.
			arrivee()
	if t_vote > 0.:
		t_vote -= dt
		if t_vote <= 0.: compter()
	for j in joueurs.values():
		if j.terre > 0.:
			j.terre -= dt
			if j.terre <= 0.: rpc_tous("_mort", [j.id])
func glisser(n: Node3D, o: Vector3, r: float, dt: float) -> void:
	var k := 1. - exp(-dt * 9.)
	var vers := n.global_position.lerp(o, k)
	if n.global_position.distance_to(o) > 12. or not monde.passage(n.global_position,vers,.19):
		n.global_position = o
	else:
		n.global_position = vers
	n.rotation.y = lerp_angle(n.rotation.y, r, k)
func imiter(dt: float) -> void: # chez les invités
	for b in betes:
		if b.mort or b.net.is_empty(): continue
		glisser(b, b.net[0], b.net[1], dt)
		b.v = b.net[2]
		b.etat = ETATS_BETES[b.net[3]]
		b.t = b.net[4]
		b.vie = b.net[5]
		b.alerte_source=b.net[6]
		b.mord=b.net[7]
		b.blessure=b.net[8]
		b.montrer(dt)
	if wendigo and wendigo.net.size() and wendigo.etat != "mort":
		var n: Array = wendigo.net
		glisser(wendigo, n[0], n[1], dt)
		wendigo.v = n[2]
		wendigo.leve = lerpf(wendigo.leve, n[3], .2)
		wendigo.visible = n[4]
		wendigo.ouv = lerpf(wendigo.ouv, n[5], .2)
		wendigo.coup = n[6]
		wendigo.regard = n[7]
		wendigo.etat = n[8]
		wendigo.tactique=TACTIQUES[clampi(n[9],0,TACTIQUES.size()-1)]
		wendigo.hauteur=n[10]
		var pose:PackedFloat32Array=n[13]
		var vie_: Array=n[14].duplicate()
		vie_[0]=wendigo.corps3d.noms[vie_[0]] if vie_[0]>=0 else ""
		if vie_[8]!=wendigo.get_meta("geste_recu",-1): # chaque geste de l'hôte est joué une fois
			wendigo.set_meta("geste_recu",vie_[8])
			if vie_[0]!="": wendigo.corps3d.faire(vie_[0],.18,maxf(.05,vie_[7]))
		if vie_[0]=="" and wendigo.corps3d.geste in wendigo.corps3d.OISIFS: wendigo.corps3d.geste=""
		if vie_[0]!="" and wendigo.corps3d.geste==vie_[0]: wendigo.corps3d.rythme=vie_[7]
		wendigo.nez=vie_[1]
		wendigo.bas=vie_[2]
		wendigo.cote=vie_[3]
		wendigo.arbre=vie_[4]
		wendigo.rayon_tronc=vie_[5]
		wendigo.vitesse_montee=vie_[6]
		wendigo.en_l_air=wendigo.etat=="saute" and wendigo.global_position.y-monde.sol(wendigo.global_position.x,wendigo.global_position.z)>.3
		wendigo.entree.recevoir(n[12],pose[0])
		wendigo.t=pose[1]
		wendigo.entree.seuil=pose[2]
		wendigo.entree.heurt=pose[3]
		if pose.size()==11:
			wendigo.arbre=Vector3(pose[4],pose[5],pose[6])
			wendigo.perchoir=Vector3(pose[7],pose[8],pose[9])
			wendigo.rayon_tronc=pose[10]
		elif pose.size()==7:
			wendigo.entree.appui_meuble=Vector3(pose[4],pose[5],pose[6])
		if wendigo.visible: wendigo.animer(dt)
@rpc("authority","call_local","reliable")
func _silence(valeur: bool) -> void:
	silence=valeur

func reseau(dt: float) -> void:
	t_bal -= dt
	if balise and t_bal < 0. and not en_jeu:
		t_bal = 1.
		balise.put_packet(("BDV|%s|%d" % [mon_nom, salon.size()]).to_utf8_buffer())
	if ecoute:
		while ecoute.get_available_packet_count() > 0:
			var m := ecoute.get_packet().get_string_from_utf8().split("|")
			if m.size() == 3 and m[0] == "BDV":
				var neuf := not trouvees.has(ecoute.get_packet_ip())
				trouvees[ecoute.get_packet_ip()] = [m[1].substr(0, 14), clampi(int(m[2]), 1, 4)]
				if neuf: interface.maj_trouvees()
	if not en_jeu or not en_ligne() or not moi: return
	env -= dt
	envm -= dt
	if env < 0.:
		env = .05
		rpc("_etat", moi.global_position, moi.rotation.y, moi.pitch, int(moi.accroupi) | int(moi.lampe_on) << 1 | int(moi.court) << 2 | int(moi.froid) << 3 | (moi.geste_exterieur() << 4), moi.armes.cour, moi.armes.tend, moi.vie)
	if hote() and envm < 0.:
		envm = .085
		var b := PackedFloat32Array()
		# 5 bits d'état + 3 de blessure. Le paquet complet tient dans la MTU
		# ENet même quand les 26 animaux et le grimpeur sont tous visibles.
		for x in betes:
			var code:=maxi(0,ETATS_BETES.find(x.etat)) | ((x.blessure+1)<<5)
			b.append_array([x.global_position.x, x.global_position.y, x.global_position.z, x.rotation.y, x.v, code, x.t, x.vie,atan2(x.alerte_source.x-x.position.x,x.alerte_source.z-x.position.z),x.mord])
		var w := []
		if wendigo:
			var pose:=PackedFloat32Array([wendigo.entree.temps,wendigo.t,wendigo.entree.seuil,wendigo.entree.heurt])
			if wendigo.hauteur>.001:
				var a:=wendigo.arbre
				var r:=wendigo.perchoir
				pose.append_array([a.x,a.y,a.z,r.x,r.y,r.z,wendigo.rayon_tronc])
			elif wendigo.entree.heurt>0.:
				var a:=wendigo.entree.appui_meuble
				pose.append_array([a.x,a.y,a.z])
			var baie:=wendigo.entree.id if wendigo.entree.id!="" else wendigo.entree.sortie
			w = [wendigo.global_position, wendigo.rotation.y, wendigo.v, wendigo.leve, wendigo.visible, wendigo.ouv, wendigo.coup, wendigo.regard,wendigo.etat,maxi(0,TACTIQUES.find(wendigo.tactique)),wendigo.hauteur,vivants.horloge,baie,pose,[wendigo.corps3d.noms.find(wendigo.corps3d.geste),wendigo.nez,wendigo.bas,wendigo.cote,wendigo.arbre,wendigo.rayon_tronc,wendigo.vitesse_montee,wendigo.corps3d.rythme,wendigo.corps3d.nb_gestes]]
		var f := PackedFloat32Array()
		for x in lieux.foyers: f.append(x.feu)
		rpc("_etat_monde", ciel.heure, b, w, cable, f)
@rpc("any_peer", "unreliable_ordered")
func _etat(o: Vector3, r: float, p: float, d: int, arme: String, te: float, sante: float) -> void:
	var j: Joueur = joueurs.get(multiplayer.get_remote_sender_id())
	if not o.is_finite() or not is_finite(r) or not is_finite(p) or not is_finite(sante) or not is_finite(te): return
	if not Grottes.dans(o) and maxf(absf(o.x), absf(o.z)) > 210.: return
	if not j or j.local or not arme in ["lampe", "arc", "fusil"]: return
	j.cible_p = o
	j.cible_r = r
	j.pitch = clampf(p, -1.5, 1.5)
	j.accroupi = d & 1
	j.lampe_on = d & 2
	j.court = d & 4
	j.froid = d & 8
	j.geste_recu = (d >> 4) & 7
	j.arme_vue = arme
	j.tend_vue = te
	if j.vivant(): j.vie=clampf(sante,0.,100.)
	if hote() and j.velocity.length() > .6: bruit(o, 5. if j.accroupi else 30. if j.court else 14.)
@rpc("authority", "unreliable_ordered")
func _etat_monde(h: float, b: PackedFloat32Array, w: Array, c: float, f: PackedFloat32Array) -> void:
	ciel.heure = h
	cable = c
	for i in mini(b.size() / 10, betes.size()):
		var k := 10*i
		var code:=int(b[k+5])
		betes[i].net = [Vector3(b[k],b[k+1],b[k+2]),b[k+3],b[k+4],clampi(code&31,0,ETATS_BETES.size()-1),b[k+6],b[k+7],Vector3(b[k]+sin(b[k+8])*8.,b[k+1],b[k+2]+cos(b[k+8])*8.),b[k+9],(code>>5)-1]
	if wendigo:
		wendigo.net = w
		if w.size()>11: vivants.horloge=w[11]
	for i in mini(f.size(), lieux.foyers.size()): lieux.foyers[i].feu = f[i]
func rpc_tous(m: String, a: Array) -> void:
	if en_ligne(): callv("rpc", [m] + a)
	else: callv(m, a)

# ---------- Ce que les autres scripts demandent au monde
func debout() -> Array: return joueurs.values().filter(func(j): return not j.mort and j.terre <= 0.)
func bruit(o: Vector3, r: float) -> void: bruits.append([o, r, .5])
func entend(o: Vector3) -> float:
	var m := 0.
	for b in bruits: m = maxf(m, b[1] / maxf(1., o.distance_to(b[0])))
	return m
func vue(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()
func eclaire(o: Vector3) -> float:
	var m := 0.
	for j in joueurs.values():
		if not j.lampe_on or not j.vivant(): continue
		var t: Vector3 = j.global_position + Vector3.UP * 1.55
		var d := o - t
		var l := d.length()
		if l > 34. or l < .1: continue
		var dir := Basis(Vector3.UP, j.rotation.y) * Basis(Vector3.RIGHT, j.pitch) * Vector3.FORWARD
		var a := smoothstep(.88, .965, dir.dot(d / l)) * (1. - smoothstep(16., 34., l))
		if a > m and vue(t, o): m = a
	return m
func voit_joueur(o: Vector3) -> bool:
	for j in debout():
		var t: Vector3 = j.global_position + Vector3.UP * 1.6
		var d := o - t
		var l := maxf(d.length(), .1)
		if l < 75. and (Basis(Vector3.UP, j.rotation.y) * Vector3.FORWARD).dot(d / l) > .55 and vue(t, o): return true
	return false
func cours_neige(id: int) -> bool: return prises.cours.has(id) and prises.cours[id].genre == "neige"
func pres_du_feu(p: Vector3, r := 3.4) -> bool:
	for f in lieux.foyers:
		if f.feu > 0. and p.distance_to(f.pos) < r: return true
	return false
func troncs(o: Vector3, r: float) -> Array: # troncs proches : x, z, rayon
	var l := []
	var n := ceili(r / 8.)
	var i := floori(o.x / 8.)
	var j := floori(o.z / 8.)
	for a in range(-n, n + 1):
		for b in range(-n, n + 1):
			for k in monde.cases.get(Vector2i(i + a, j + b), []):
				if monde.coupes.has(k): continue
				var x: float = monde.A[k * 6]
				var z: float = monde.A[k * 6 + 2]
				if absf(x - o.x) < r and absf(z - o.z) < r: l.append(Vector3(x, z, monde.rayon(k)))
	return l
var _murs := []
func murs() -> Array: # les maisons, vues comme de gros obstacles ronds
	if _murs.is_empty():
		for k in ["meules", "col", "scierie", "abandon", "gare"]:
			var l: Dictionary = lieux.L[k]
			var c: Vector3 = l.noeud.global_transform * Vector3(0, 0, -l.demi.z * .5 if k != "gare" else 0.)
			_murs.append(Vector3(c.x, c.z, 6.6 if k == "meules" else 4.6))
		for b in veille.sites.values():
			if b.nom in ["galerie","hangar"]:
				for s in [-1,1]:
					var bord:float=b.demi.x if b.nom=="galerie" or s==1 else 1.24
					for i in ceili(2.*b.demi.z)+1:
						var r:Vector3=b.g.to_global(Vector3(s*bord,0,-b.demi.z+i))
						_murs.append(Vector3(r.x,r.z,.32))
				for i in ceili(2.*b.demi.x)+1:
					var r:Vector3=b.g.to_global(Vector3(-b.demi.x+i,0,-b.demi.z))
					_murs.append(Vector3(r.x,r.z,.36))
				continue
			var o:Vector3=b.centre
			_murs.append(Vector3(o.x,o.z,Vector2(b.demi.x,b.demi.z).length()))
	if lieux.abris.is_empty(): return _murs
	var resultat := _murs.duplicate()
	for g in lieux.abris: resultat.append(Vector3(g.position.x,g.position.z,1.63))
	return resultat
func eviter(o: Vector3, d: Vector3, loin: float) -> Vector3:
	var l := troncs(o, loin + 1.) + murs()
	for a in [0., .5, -.5, 1., -1., 1.6, -1.6]:
		var e := d.rotated(Vector3.UP, a)
		var ok := true
		for t in l:
			var v := Vector2(t.x - o.x, t.y - o.z)
			var s := v.dot(Vector2(e.x, e.z))
			if s > 0. and s < loin + t.z and (v - Vector2(e.x, e.z) * s).length() < t.z + .5:
				ok = false
				break
		if ok and monde.passage(o, o+e*loin, .48): return e
	return -d
func pousser(o: Vector3, r: float, avant: Vector3) -> Vector3:
	for t in troncs(o, 2.) + murs():
		var v := Vector2(o.x - t.x, o.z - t.y)
		var l := v.length()
		if l < t.z + r and l > .01:
			o.x = t.x + v.x / l * (t.z + r)
			o.z = t.y + v.y / l * (t.z + r)
	if not Grottes.dans(o):
		o.x = clampf(o.x, -205, 205)
		o.z = clampf(o.z, -205, 205)
	if monde.passage(avant,o,r): return o
	var pas := o-avant
	for angle in [.74,-.74,1.42,-1.42]:
		var cote := avant+pas.rotated(Vector3.UP,angle)*.65
		if monde.passage(avant,cote,r): return cote
	return avant
## Une vraie empreinte : coussinet et doigts, deux onglons, ou talon et semelle. Le bord se soulève un peu.
func empreinte(o: Vector3, r: float, genre: String, fond: float) -> void:
	var av := Vector3(sin(r), 0, cos(r))
	var co := Vector3(cos(r), 0, -sin(r))
	var y := monde.sol(o.x, o.z)
	var poser_ := func(x: float, z: float, l: float, h: float, p: float, a := 0.) -> void:
		var q := o + co * x + av * z
		neige.add_footprint(Vector3(q.x, y, q.z), r + a, l, h, p, .30, .16, .30)
	match genre:
		"wendigo":
			poser_.call(0., -.02, .066, .085, fond)
			for i in 4:
				var a := (i - 1.5) * .30
				poser_.call(sin(a) * .135, .10 + cos(a) * .055, .021, .058, fond * .92, a)
				poser_.call(sin(a) * .185, .185 + cos(a) * .055, .010, .030, fond * .55, a)
		"cerf", "sanglier":
			var k := 1. if genre == "cerf" else .75
			for s in [-1., 1.]: poser_.call(.026 * s * k, 0., .021 * k, .052 * k, fond, .10 * s)
			if fond > .16: for s in [-1., 1.]: poser_.call(.032 * s * k, -.085 * k, .012, .016, fond * .7)
		"loup", "renard":
			var k := 1. if genre == "loup" else .60
			poser_.call(0., -.022 * k, .032 * k, .027 * k, fond)
			for i in 4: poser_.call((i - 1.5) * .027 * k, (.042 if i in [1, 2] else .020) * k, .013 * k, .020 * k, fond * .9)
		"botte", "botte_g":
			var s := -1. if genre == "botte_g" else 1.
			poser_.call(0., -.088, .040, .048, fond)
			poser_.call(.008 * s, .062, .052, .098, fond * .94, .05 * s)
func pas_bete(o: Vector3, r: float, larg: float, lon: float, v: float, genre := "") -> void:
	if monde.eau(o.x, o.z) > -1e8:
		if genre != "wendigo" and moi and o.distance_to(moi.global_position) < 28.:
			remous.toucher(o, clampf(.22 + larg * 2.4 + v * .03, .2, .8), Vector3(sin(r), 0., cos(r)) * v)
			Sons.jouer(Sons.ou("pas_eau", "plouf"), o, -8., 1.1, 30.)
		return
	var e := monde.neige(o.x, o.z)
	if e < .03 or not moi or o.distance_to(moi.global_position) > 28.: return
	if genre != "": empreinte(o, r, genre, clampf(e * .7, .05, .20 if genre == "wendigo" else .13))
	else: neige.add_footprint(Vector3(o.x, monde.sol(o.x, o.z), o.z), r, larg, lon, .26)
	if v > 4.: neige.kick(o + Vector3.UP * e, Vector3(sin(r), .7, cos(r)) * v * .4, 9)
	if genre == "wendigo": Sons.jouer(Sons.ou("bete_pas", "pas_neige"), o, -9. + minf(v, 7.), 1. if Sons.existe("bete_pas") else .75, 34.)
	elif v > 1.: Sons.jouer("pas_neige", o, -12. + minf(v, 7.), .75 if larg > .06 else 1.2, 30.)
func leurre(o: Vector3) -> void: # la voix d'un copain si on l'a déjà entendue, sinon un simple bruit
	if not interface.voix.appeler_de(o): cri(["branche", "appel_bref"].pick_random(), o)
func cri(n: String, o: Vector3) -> void: rpc_tous("_cri", [n, o])
@rpc("authority", "call_local", "reliable")
func _cri(n: String, o: Vector3) -> void: var ton: float = {appel = .8, brame = .72, wapiti = .74, bete_cri = .76}.get(n, 1.); Sons.jouer(n, o + Vector3.UP * 1.6, 5., ton, 130.)

# ---------- Actions : la plus proche, dans la direction du regard
func reste() -> int:
	var n := 0
	for k in pieces: n += int(not pieces[k].pose)
	return n
@rpc("authority", "call_local", "reliable")
func _bucher(k: String, qui: int, i: int, n: int, o: Vector3, cap: float, lot: int) -> void:
	survie.appliquer(k,qui,i,n,o,cap,lot)

func actions(j: Joueur) -> Dictionary:
	if j.rondins>0: return survie.action(j)
	var o := j.global_position
	var f := -j.global_transform.basis.z
	var l := []
	var aj := func(p: Vector3, r: float, tx: String, k: String, a: Array, d: float) -> void:
		var v := p - o
		var dy := absf(v.y)
		v.y = 0
		var n := v.length()
		var c := v.normalized().dot(f) if n > .05 else 1.
		if n >= r or dy >= 2.4 or (n >= .7 and c <= .25): return
		var priorite := .4 if c>.85 else 0.
		if k=="effacer_marque": priorite+=1.3
		if k=="relever" or k=="monter": priorite+=1.
		if k=="histoire" or k=="prendre" and histoire.mene(): priorite+=1.8
		# À portée égale, viser le papier ou la commande de l’itinéraire choisi.
		if k=="recit" and a.size()==2 and a[0]==recit.fil and c>.80: priorite+=.72
		l.append({n=n-priorite,tx=tx,k=k,a=a,d=d})
	eaux.actions(j,aj)
	if eaux.prises.has(j.id): return {} if l.is_empty() else l[0]
	if not histoire.mene() or secte.marque: secte.actions(aj)
	if not separe.actions(j,aj): grottes.actions(j,aj)
	if not histoire.mene(): recit.actions(j,aj) # les billets au hasard brouillaient l'histoire
	quotidien.actions(j,aj)
	ski.actions(j,aj)
	prises.actions(j,aj)
	anselme.actions(j,aj)
	combles.actions(j,aj)
	histoire.actions(j,aj)
	veille.actions(j,aj)
	for x in joueurs.values():
		if x != j and x.terre > 0. and not x.mort: aj.call(x.global_position, 2., "Relever " + x.nom, "relever", [x.id], 3.)
	for i in betes.size():
		if betes[i].mort and not betes[i].vide: aj.call(betes[i].lieu(), 1.9, "Dépecer", "depecer", [i], 3.2)
	for k in pieces:
		if not pieces[k].pose and pieces[k].porteur == 0 and j.porte == "" and not (histoire.mene() and not histoire.apres(k)): aj.call(pieces[k].noeud.global_position, 1.9, "Prendre " + pieces[k].nom, "prendre", [k], .7)
	var tr: Vector3 = lieux.L.gare.treuil
	if j.porte != "" and pieces.has(j.porte): aj.call(tr, 2., "Monter " + pieces[j.porte].nom, "monter", [j.porte], 4.)
	elif reste() == 0 and cable < 0.: aj.call(tr, 2., "Démarrer le téléphérique", "levier", [], 5.)
	elif j.traitre and reste() < 2 and cable < 0.: aj.call(tr, 2., "Démonter une pièce", "saboter", [], 3.)
	for i in lieux.foyers.size():
		var x: Dictionary = lieux.foyers[i]
		if j.viande > 0 and x.feu > 0.: aj.call(x.pos, 2.9, "Cuire la viande", "cuire", [], 4.)
		elif x.feu < 90.: aj.call(x.pos, 2.9, "Allumer le feu" if x.feu <= 0. else "Remettre du bois", "feu", [i], 2.2)
	if fusil_libre and lieux.dedans(o)=="meules": aj.call(lieux.vers("meules", Vector3(-4.0, .2, -4.55)), 1.9, "Prendre le fusil", "fusil", [], .8)
	for i in boites.size():
		if boites[i].plein: aj.call(boites[i].noeud.global_position, 1.8, "Prendre les cartouches", "cartouches", [i], .7)
	for x in fleches:
		if x.plantee: aj.call(x.global_position, 1.7, "Reprendre la flèche", "fleche", [x.nom], .35)
	var soi := prises.action_propre(j)
	if soi.size() and (l.is_empty() or soi.k == "garrot"): return soi
	if l.is_empty():
		j.choix_geste=""
		return survie.action(j)
	l.sort_custom(func(a, b): return a.n < b.n)
	var index:=0
	if not j.choix_geste.is_empty():
		for i in l.size():
			if l[i].tx==j.choix_geste: index=i; break
		if l[index].tx!=j.choix_geste: j.choix_geste=""
	var resultat: Dictionary=l[index]
	if l.size()>1: resultat.autre=l[(index+1)%l.size()].tx
	return resultat
func demander(k: String, a := []) -> void:
	if hote(): executer(k, a, moi)
	else: rpc_id(1, "_demande", k, a)
@rpc("any_peer", "reliable")
func _demande(k: String, a: Array) -> void:
	var j: Joueur = joueurs.get(multiplayer.get_remote_sender_id())
	if hote() and j: executer(k, a, j)
func executer(k: String, a: Array, j: Joueur) -> void: # hôte : vérifie, puis annonce à tous
	if not en_jeu or not j or j.mort or j.terre > 0.: return
	if k == "baliser":
		if a.size() != 1 or not a[0] is Vector3 or t_jeu < j.prochain_signal: return
		var direction: Vector3 = a[0]
		if not direction.is_finite() or not is_equal_approx(direction.length_squared(), 1.): return
		j.prochain_signal = t_jeu + 1.5
		var origine := j.tete.global_position
		var rayon := PhysicsRayQueryParameters3D.create(origine, origine + direction * 90., 1, [j.get_rid()])
		var contact := get_world_3d().direct_space_state.intersect_ray(rayon)
		# Vers le ciel, demander le regroupement à sa propre position.
		var point: Vector3 = contact.get("position", j.global_position)
		rpc_tous("_balise_equipe", [j.id, point])
		return
	if prises.demander(k,a,j): return
	if k == "histoire":
		histoire.demander(a, j)
		return
	if k == "combles":
		combles.demander(a, j)
		return
	if k == "ami":
		anselme.demander(a, j)
		return
	if k == "creuser":
		separe.creuser(int(a[0]) if a.size() else -1, j)
		return
	if k == "": return
	if k == "ski":
		ski.demande(j, int(a[0]) if a.size() else -1)
		return
	if k == "grotte":
		grottes.demander(j, a)
		return
	if quotidien.demander(k,a,j): return
	if k in ["couper","bois","batir","deposer"]:
		survie.demande(k,a,j)
		return
	if j.rondins>0 and k not in ["tombe","voter"]: return
	var x = a[0] if a.size() else null
	match k:
		"recit": recit.demander(a,j)
		"pecher","ferrer","vider_truite","cuire_truite": eaux.demander(k,a,j)
		"effacer_marque","lire_billet": secte.demande(k,a,j)
		"veille":
			if a.size()==2 and a[1]=="porte" and a[0] is String and secte.retenue(a[0]): return
			veille.demander(a,j)
		"prendre":
			if pieces.has(x) and pieces[x].porteur == 0 and not pieces[x].pose and j.porte == "": rpc_tous("_piece", [x, j.id, false, Vector3.ZERO])
		"poser":
			if j.porte != "" and x is Vector3: rpc_tous("_piece", [j.porte, 0, false, x])
		"monter":
			if j.porte != "": rpc_tous("_piece", [j.porte, 0, true, Vector3.ZERO])
		"saboter":
			for q in pieces:
				if pieces[q].pose and j.porte == "":
					rpc_tous("_piece", [q, j.id, false, Vector3.ZERO])
					break
		"levier":
			if reste() == 0 and cable < 0.:
				rpc_tous("_levier", [])
				if ciel.nuit() > .3 and wendigo.etat in ["absent", "rode", "loin"]:
					wendigo.apparaitre(46.)
					wendigo.passer("rode", 40.)
		"feu":
			if x is int and x < lieux.foyers.size():
				lieux.foyers[x].feu = 420.
				rpc_tous("_son", ["allumette", lieux.foyers[x].pos, -4.]); rpc_tous("_son", ["feu", lieux.foyers[x].pos, -4.])
		"depecer":
			if x is int and x < betes.size() and betes[x].mort and not betes[x].vide:
				rpc_tous("_vide", [x])
				donner(j, {viande = int(betes[x].S.viande)})
		"appat":
			if j.viande>0:
				donner(j,{appat=1})
				vivants.ajouter(j.global_position-j.global_basis.z*.78)
		"cuire": donner(j, {cuire = 1})
		"fusil":
			if fusil_libre and lieux.dedans(j.position)=="meules" and j.position.distance_to(lieux.vers("meules",Vector3(-4.,.2,-4.55)))<2.8:
				rpc_tous("_fusil", [])
				donner(j, {fusil = 1, reserve = 4})
		"cartouches":
			if x is int and x < boites.size() and boites[x].plein:
				rpc_tous("_boite", [x])
				donner(j, {reserve = 5})
		"fleche":
			if fleches.any(func(f): return f.nom == x):
				rpc_tous("_ote_fleche", [x])
				donner(j, {fleches = 1})
		"relever":
			var victime: Joueur = joueurs.get(x)
			if victime and victime != j and victime.terre > 0. and not victime.mort:
				if victime.global_position.distance_squared_to(j.global_position) <= 2.6 * 2.6:
					rpc_tous("_releve", [x])
		"tombe": rpc_tous("_terre" if en_ligne() and debout().size() > 1 else "_mort", [j.id])
		"dormir": rpc_tous("_matin", [])
		"appeler":
			if (j.traitre or j.has_meta("traitre")) and wendigo.etat != "charge":
				wendigo.apparaitre(34.)
				wendigo.passer("rode", 60.)
		"voter":
			votes[j.id] = x
			if t_vote > 0. and votes.size() >= debout().size(): compter()
func donner(j: Joueur, d: Dictionary) -> void:
	if not j.local:
		j.viande+=int(d.get("viande",0))-int(d.get("appat",0))
		if d.has("cuire"): j.viande=0
		# La sauvegarde de l'hôte doit connaître le propriétaire dès l'attribution.
		# Les quantités consommées sont ensuite synchronisées par Sauvegarde.
		if d.has("fusil"):
			j.a_fusil=true
			j.cartouches=5
		j.reserve+=int(d.get("reserve",0))
		j.fleches+=int(d.get("fleches",0))
	if j.local: _recevoir(d)
	else: rpc_id(j.id, "_recevoir", d)
@rpc("authority", "reliable")
func _recevoir(d: Dictionary) -> void:
	if d.has("appat"): moi.viande=maxi(0,moi.viande-1)
	if d.has("ragout"):
		moi.faim = minf(100., moi.faim + 55.)
		moi.chaleur = minf(100., moi.chaleur + 18.)
		interface.dire("C'est bon. C'est même très bon.")
	if d.has("viande"):
		moi.viande += d.viande
		interface.dire("Viande crue : fais-la cuire sur un feu")
	if d.has("cuire"):
		moi.cuite += moi.viande
		moi.viande = 0
		interface.dire("Viande cuite : H pour manger")
	if d.has("fleches"): moi.fleches += d.fleches
	if d.has("reserve"): moi.reserve += d.reserve
	if d.has("fusil"):
		moi.a_fusil = true
		moi.cartouches = 5
		moi.armes.choisir("fusil")
	elif d.has("reserve"): interface.dire("+ %d cartouches" % d.reserve)
@rpc("authority", "call_local", "reliable")
func _piece(k: String, qui: int, pose: bool, ou: Vector3) -> void:
	var p: Dictionary = pieces[k]
	for j in joueurs.values():
		if j.porte == k: j.porte = ""
	p.porteur = qui
	p.pose = pose
	if joueurs.has(qui):
		joueurs[qui].porte = k
		Sons.jouer("sac", joueurs[qui].global_position, -4.)
	if ou != Vector3.ZERO: p.noeud.global_position = Vector3(ou.x, maxf(monde.sol(ou.x, ou.z) + monde.neige(ou.x, ou.z) * .5, ou.y), ou.z)
	if pose: Sons.jouer("choc_metal", lieux.L.gare.treuil, 0., .8)
@rpc("authority", "call_local", "reliable")
func _levier() -> void:
	cable = 50.
	Sons.jouer("generateur", lieux.L.gare.treuil, 4., .5, 90.)
@rpc("authority", "call_local", "reliable")
func _son(n: String, o: Vector3, db: float) -> void: Sons.jouer(n, o, db)
@rpc("authority", "call_local", "reliable")
func _vide(i: int) -> void:
	betes[i].vide = true
	pistes.indice("repas",betes[i].lieu(),betes[i].rotation.y)
	Sons.jouer("tranche", betes[i].lieu(), -4., .8)
@rpc("authority", "call_local", "reliable")
func _fusil() -> void:
	fusil_libre = false
	if rn.has_node("Fusil"): rn.get_node("Fusil").queue_free()
@rpc("authority", "call_local", "reliable")
func _boite(i: int) -> void:
	boites[i].plein = false
	boites[i].noeud.visible = false
@rpc("authority", "call_local", "reliable")
func _ote_fleche(n: String) -> void:
	for f in fleches.duplicate():
		if f.nom == n:
			fleches.erase(f)
			f.queue_free()
@rpc("authority", "call_local", "reliable")
func _balise_equipe(i: int, point: Vector3) -> void:
	var auteur: Joueur = joueurs.get(i)
	if not auteur or not auteur.vivant(): return
	auteur.point_equipe = point
	auteur.signal_fin = t_jeu + 9.
	Sons.jouer("declic", null, -16., 1.24)

@rpc("authority", "call_local", "reliable")
func _terre(i: int) -> void:
	var j: Joueur = joueurs[i]
	survie.deposer(j)
	j.terre = 45.
	j.secours_fin = t_jeu + j.terre
	j.signal_fin = -1.
	j.corps.geste("chute")
	Sons.jouer("douleur", j.global_position, 4., .92, 80.)
@rpc("authority", "call_local", "reliable")
func _releve(i: int) -> void:
	var j: Joueur = joueurs[i]
	j.terre = 0.
	j.vie = 40.
	j.chaleur = maxf(j.chaleur, 35.)
@rpc("authority", "call_local", "reliable")
func _mort(i: int) -> void:
	var j: Joueur = joueurs[i]
	survie.deposer(j)
	j.mort = true
	j.terre = 0.
	j.vie = 0.
	j.corps.geste("chute")
	if j.porte != "" and hote(): rpc_tous("_piece", [j.porte, 0, false, j.global_position])
	if debout().filter(func(x): return not x.has_meta("traitre") and not x.traitre).is_empty(): terminer(moi.traitre, "")
	elif j.local: interface.mort_locale()
@rpc("authority", "call_local", "reliable")
func _matin() -> void:
	interface.noir()
	ciel.heure = 7.6
	for j in joueurs.values():
		j.vie = minf(100., j.vie + 40.)
		j.faim = maxf(8., j.faim - 22.)
		j.chaleur = 90.
func blesser_joueur(j: Joueur, f: float) -> void:
	if j.local: j.blesser(f, "")
	else: rpc_id(j.id, "_blesse", f)
@rpc("authority", "reliable")
func _blesse(f: float) -> void:
	if moi: moi.blesser(f, "")
func traitre() -> Joueur:
	for j in joueurs.values():
		if j.traitre or j.has_meta("traitre"): return j
	return null
func arrivee() -> void: # la cabine est là
	if traitre():
		t_vote = 26.
		rpc_tous("_vote", [debout().map(func(j): return [j.id, j.nom])])
	elif histoire.mene(): histoire.finir()
	else: rpc_tous("_fin", [true, "La cabine a franchi le col."])
@rpc("authority", "call_local", "reliable")
func _vote(l: Array) -> void:
	if moi and moi.vivant(): interface.vote(l)
func compter() -> void:
	t_vote = -1.
	var n := {}
	for v in votes.values(): n[v] = n.get(v, 0) + 1
	var m := 0
	var q := 0
	for k in n:
		if n[k] > m:
			m = n[k]
			q = k
	var t := traitre()
	rpc_tous("_fin", [t == null or t.mort or q == t.id, "Le traître était %s" % t.nom if t else ""])
@rpc("authority", "call_local", "reliable")
func _combles(id: int, q: int) -> void: combles.passer(id, q)
@rpc("authority", "call_local", "reliable")
func _combles_pas(i: int) -> void: combles.marcher(i)
@rpc("authority", "call_local", "reliable")
func _combles_lampe(o: bool) -> void: combles.allumer(o)
@rpc("authority", "call_local", "reliable")
func _fin(g: bool, tx: String) -> void: terminer(g != (moi != null and moi.traitre), tx)
func terminer(g: bool, tx: String) -> void:
	if fini: return
	fini = true
	interface.fin(g, tx)
@rpc("authority", "call_local", "reliable")
func _grotte(id: int, n: int, entre: int) -> void: grottes.passer(id, n, entre)
func wendigo_mort() -> void: rpc_tous("_wendigo_mort", [])
@rpc("authority", "call_local", "reliable")
func _wendigo_mort() -> void:
	wendigo.etat = "mort"
	Sons.jouer("bete_cri", wendigo.global_position, 8., .7, 200.)
	wendigo.corps.collision_layer = 0
	wendigo.corps3d.faire("mort", .15)
	if not wendigo.visible: return
	await get_tree().create_timer(16.).timeout # il s'effondre, puis la neige le reprend
	if wendigo.etat != "mort": return
	Effets.nuage(self, wendigo.global_position + Vector3.UP * .5, 2.2, Color(.05, .05, .06, .7), Vector3.UP * .8, 24)
	wendigo.visible = false

# ---------- Tirs : tous voient la même gerbe, l'hôte seul compte les dégâts
func tir(j: Joueur, quoi: String, o: Vector3, d: Vector3, f: float) -> void:
	var g := randi()
	if en_ligne(): rpc("_tir", quoi, o, d, f, g)
	_faire_tir(j, quoi, o, d, f, g)
@rpc("any_peer", "reliable")
func _tir(quoi: String, o: Vector3, d: Vector3, f: float, g: int) -> void:
	var j: Joueur = joueurs.get(multiplayer.get_remote_sender_id())
	if j and j.vivant() and o.distance_to(j.cible_p) < 6.: _faire_tir(j, quoi, o, d.normalized(), clampf(f, 0., 1.), g)
func _faire_tir(j: Joueur, quoi: String, o: Vector3, d: Vector3, f: float, g: int) -> void:
	if j.rondins>0: return
	if quoi == "arc":
		var x := Fleche.new()
		x.partie = self
		x.de = j
		x.nom = "%d_%d" % [j.id, g]
		rn.add_child(x)
		x.partir(o, d, f)
		fleches.append(x)
		bruit(o, 9.)
		return
	bruit(o, 130.)
	if not petite_faune.toucher(o, d, 60., .16): petite_faune.tir(o)
	if not j.local:
		Sons.jouer("fusil", o, 6., 1., 260.)
		Effets.tir(self, o + d * .75 + Vector3.DOWN * .12, d, null)
	var r := RandomNumberGenerator.new()
	r.seed = g
	var e := get_world_3d().direct_space_state
	var bx := d.cross(Vector3.UP).normalized()
	var by := bx.cross(d)
	var touches := {}
	var vus := 0
	var ecart := .018 if j.local and j.armes.visee > .5 else .036
	for k in 9:
		var a := r.randf() * TAU
		var s := sqrt(r.randf()) * ecart
		var u := (d + bx * cos(a) * s + by * sin(a) * s).normalized()
		var h := e.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + u * 75., 1 | 2 | 4 | 8, [j.get_rid()]))
		if h.is_empty(): continue
		var c: Object = h.collider
		if c is RigidBody3D: c.apply_impulse(u * 1.6, h.position - c.global_position)
		if c.has_meta("bete") or c is Joueur:
			var fo := 8.5 * (1. - smoothstep(14., 60., o.distance_to(h.position)))
			touches[c] = [touches.get(c, [0.])[0] + fo, h.position]
			if vus < 3: Effets.gerbe(self, h.position, -u, "sang", .6)
			vus += 1
		elif k % 2 == 0:
			var m := Effets.matiere_de(c)
			Effets.gerbe(self, h.position, h.normal, m, .75)
			if c == monde.corps: get_tree().create_timer(.25).timeout.connect(chute_de_neige.bind(h.position))
	if hote():
		for c in touches: degats(c, touches[c][0], d, touches[c][1])
@rpc("authority", "call_local", "reliable")
func _gerbe_neige(o: Vector3) -> void: # la poudreuse explose
	for i in 5: neige.kick(o + Vector3(randf_range(-.8, .8), .3, randf_range(-.8, .8)), Vector3(randf_range(-2., 2.), 5., randf_range(-2., 2.)), 40)
	for i in 3: Effets.nuage(self, o + Vector3.UP * (.4 + .5 * i), 1.1, Color(.80, .84, .90, .13), Vector3(randf_range(-1., 1.), 2.2, randf_range(-1., 1.)), 16)
	foret.tomber(o + Vector3.UP * 3.)
	Sons.jouer(Sons.ou("bete_jaillit", "choc_mou"), o, 6., 1., 80.)
@rpc("authority", "call_local", "reliable")
func _egorger(o: Vector3, d: Vector3) -> void:
	Effets.giclure(self, o, d + Vector3.UP * .5, 1.5)
	Sons.jouer("chair", o, 4., .8, 50.)
	neige.kick(o, d * 2. + Vector3.UP * 2.4, 30)
@rpc("authority", "call_local", "reliable")
func _gerbe_main(o: Vector3) -> void:
	neige.kick(o, Vector3(0, 3., 0), 24)
	Effets.gerbe(self, o, Vector3.UP, "neige", 1.)
	Sons.jouer("neige_glisse", o, 3., 1.2, 40.)
	Sons.jouer("croute", o, 2., 1., 40.)
func chute_de_neige(o: Vector3) -> void: # l'arbre secoué lâche sa neige
	Effets.gerbe(self, o + Vector3(randf_range(-.6, .6), 3.5, randf_range(-.6, .6)), Vector3.DOWN, "neige", 1.8)
func degats(c: Object, f: float, d: Vector3, ou: Vector3) -> void:
	if c is Joueur:
		blesser_joueur(c, f * .8)
		return
	var b = c.get_meta("bete")
	if b is Bete: b.toucher(f, d, ou)
	else: b.toucher(f)
func diffuser_mort(b: Bete, im: Vector3, ou: Vector3) -> void: rpc_tous("_bete_morte", [betes.find(b), im, ou])
@rpc("authority", "call_local", "reliable")
func _bete_morte(i: int, im: Vector3, ou: Vector3) -> void:
	var animal := betes[i]
	if hote() and animal.espece in ["cerf","sanglier"]: animal.signaler(ou-im,true)
	pistes.indice("sang",animal.global_position,animal.rotation.y)
	betes[i].tomber(im, ou)
	if hote(): vivants.ajouter(animal.lieu(),i)
	if betes[i].espece == "cerf": Sons.jouer("wapiti", betes[i].global_position, -4., 1.1)
	elif betes[i].espece in ["sanglier", "loup"]: Sons.jouer("sanglier" if betes[i].espece == "sanglier" else "loup_grogne", betes[i].global_position, 0., 1., 50.)

# ---------- Contrôle
func tirage() -> String:
	# Quatre points en pleine forêt et quatre sur le réseau de chemins, sans sélection visuelle.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261222
	var prises := PackedStringArray()
	for i in 8:
		for essai in 300:
			var p := Vector2(rng.randf_range(-189., 189.), rng.randf_range(-189., 189.))
			if i % 2:
				var route: Array = monde.c.routes[rng.randi_range(0, 6)][1]
				var q: Array = route[rng.randi_range(6, route.size() - 7)]
				p = Vector2(q[0], q[1])
			if monde.pente(p.x, p.y) > .84 or monde.voie(p.x, p.y).z < .2: continue
			if monde.falaises and monde.falaises.bloque(p.x, p.y, .6): continue
			var oeil := Vector3(p.x, monde.sol(p.x, p.y) + 1.64, p.y)
			if monde.chablis.bloque(p.x,p.y,.45) or not troncs(oeil, .85).is_empty(): continue
			var cap := rng.randf_range(-180., 180.)
			var az := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(cap))
			if not vue(oeil, oeil + az * 1.25): continue
			prises.append("%.4f,%.4f,%.3f,%.3f,%.3f,1.64" % [p.x, p.y, cap, rng.randf_range(-13., -3.), rng.randf_range(9., 16.)])
			break
	assert(prises.size() == 8)
	return ";".join(prises)

func vues() -> void: # --vues=x,z,cap,tangage,heure;… : captures de contrôle
	var k := 0
	interface.visible = false
	# Le bureau peut réserver de la place à la barre des tâches. Le tampon rendu reste en 16:9.
	get_window().content_scale_size = Vector2i(1920,1080)
	get_viewport().scaling_3d_scale = 1.
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	await get_tree().physics_frame
	await get_tree().physics_frame
	var liste: String = tirage() if arg.vues == "hasard" else arg.vues
	print("Positions ", liste)
	var fpos := FileAccess.open(arg.sortie + "/tirage.txt", FileAccess.WRITE)
	fpos.store_line(liste)
	fpos.close()
	for v in liste.split(";"):
		if v.begins_with("@"): var g: PackedStringArray = v.substr(1).split(","); var l: Dictionary = lieux.L[g[0]]; var o: Vector3 = l.noeud.global_transform * Vector3(float(g[1]), float(g[2]), float(g[3])); v = "%f,%f,%f,%s,%s,%f" % [o.x, o.z, rad_to_deg(l.noeud.rotation.y) + float(g[4]), g[5], g[6], o.y - monde.sol(o.x, o.z)]
		var f: PackedFloat64Array = v.split_floats(","); var y := monde.sol(f[0], f[1]) + (f[5] if f.size() > 5 else 1.7); cam.position = Vector3(f[0], y, f[1]); cam.rotation = Vector3(deg_to_rad(f[3]), deg_to_rad(f[2]), 0); ciel.heure = f[4]; ciel.vitesse = 0; ciel.maj(); lieux.maj(ciel.nuit(), 0.); monde.suivre(cam.position)
		for i in 40: await get_tree().process_frame
		var d := Time.get_ticks_usec(); for i in 40: await get_tree().process_frame
		d = Time.get_ticks_usec() - d; get_viewport().get_texture().get_image().save_png("%s/v%d.png" % [arg.sortie, k]); print("vue ", k, " ", snappedf(40e6 / d, .1), " ips, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " primitives"); k += 1
	await Sons.terminer_essai()
	get_tree().quit()

func prim() -> int:
	for i in 4: await get_tree().process_frame
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
func diag() -> void:
	var g: Vector3 = lieux.L.meules.noeud.global_transform * Vector3(7.5, 1.2, 12); cam.position = g; cam.rotation.y = lieux.L.meules.a + .5; ciel.heure = 10.5; ciel.vitesse = 0; ciel.maj(); monde.suivre(g); for i in 60: await get_tree().process_frame
	print("total ", await prim() / 1000, " k"); var r := {}
	for l in get_tree().root.find_children("*", "OmniLight3D", true, false): l.shadow_enabled = false
	print("sans ombres des lampes ", await prim() / 1000); ciel.soleil.shadow_enabled = false; print("sans ombre du soleil ", await prim() / 1000); lieux.visible = false; print("sans lieux ", await prim() / 1000)
	for l in 3: for o in (monde.mm[l] if l < 2 else []): o.visible = false
	print("sans arbres proches ", await prim() / 1000)
	for o in monde.get_children(): if o is MultiMeshInstance3D and o.visibility_range_end > 0: o.visible = false
	print("sans sous-bois ", await prim() / 1000); monde.proche.visible = false; print("sans sol fin ", await prim() / 1000)
	for o in monde.get_children(): if o is MultiMeshInstance3D: o.visible = false
	print("sans silhouettes ", await prim() / 1000); get_tree().quit()

@rpc("authority","call_local","reliable")
func _bourdon(o: Vector3) -> void:
	eaux.insectes.appels+=1
	Sons.jouer("moustique",o,-7.,1.,3.8)

@rpc("authority","unreliable_ordered")
func _essaim(id: int, force: float) -> void:
	eaux.insectes.cible=id
	eaux.insectes.densite=force
