class_name Joueur
extends CharacterBody3D
## Un joueur. Sur sa propre machine il est piloté au clavier ; chez les autres il suit ce que le réseau envoie.
var variante := 0
var rondins := 0
var plan := "abri"
var fagot: Node3D
# Temps locaux, seul l’hôte accepte les demandes et fixe la position.
var prochain_signal := -1.
var signal_fin := -1.
var point_equipe := Vector3.ZERO
var secours_fin := -1.
var dernier_geste := ""
var choix_geste := ""
var attente_e := false
var haleine := 0.
var partie: Partie; var id := 1; var nom := "Trappeur"; var couleur := Color(.55, .10, .08); var local := false
var corps: Humain; var cam: Camera3D; var armes: Armes; var tete := Node3D.new(); var capsule := CollisionShape3D.new(); var forme := CapsuleShape3D.new()
var vie := 100.; var chaleur := 100.; var faim := 100.; var souffle := 1.; var terre := 0.; var mort := false; var traitre := false
var viande := 0; var cuite := 0; var fleches := 10; var cartouches := 0; var reserve := 0; var a_fusil := false; var porte := ""   # pièce portée
var pitch := 0.; var accroupi := false; var court := false; var epuise := false; var lampe_on := false; var tire := false; var vise := false; var agit := 0.; var action := {}; var progres := 0.; var bouge := true
var hauteur := 1.64; var plonge := 0.; var vplonge := 0.; var airs := 0.; var pas_ph := 0.; var vy := 0.; var froid := false; var dans_eau := false; var invul := 0.
var cible_p := Vector3.ZERO; var cible_r := 0.; var vue_v := 0.; var arme_vue := "lampe"; var tend_vue := 0.   # réseau
var viseur := Vector2.ZERO # la caméra est sur la poitrine : la main vise, le buste suit
const VESTES := [Color(.235, .060, .030), Color(.050, .078, .050), Color(.036, .058, .105), Color(.250, .150, .040)]
const BAS := [Color(.035, .037, .042), Color(.075, .068, .055), Color(.040, .042, .048), Color(.045, .055, .050)]
const SACS := [Color(.05, .065, .060), Color(.17, .075, .025), Color(.060, .058, .055), Color(.040, .055, .085)]
var tenu: Node3D; var tenu_nom := ""; var lum: SpotLight3D

func _ready() -> void:
	collision_layer = 2; collision_mask = 1 | 2; forme.radius = .30; forme.height = 1.76; capsule.shape = forme; capsule.position.y = .88; add_child(capsule); floor_snap_length = .45; floor_max_angle = deg_to_rad(52); add_child(tete); tete.position.y = hauteur
	corps = Humain.new(couleur.lerp(Color(.30, .27, .24), .32) * 2., Color(0, 0, 0, 0), variante); corps.habiller(VESTES[posmod(variante, 4)], BAS[posmod(variante, 4)], SACS[posmod(variante, 4)]); add_child(corps); corps.rotation.y = PI; add_to_group("joueurs")
	if local:
		cam = Camera3D.new(); cam.fov = 76; cam.near = .04; cam.far = 14000; tete.add_child(cam); cam.current = true; armes = Armes.new(); cam.add_child(armes); armes.preparer(self); corps.premiere_personne(); add_to_group("Player")
	else: lum = SpotLight3D.new(); lum.spot_range = 30.; lum.spot_angle = 26.; lum.light_energy = 6.; lum.shadow_enabled = false; lum.light_volumetric_fog_energy = 1.2; tete.add_child(lum); lum.position = Vector3(.2, -.2, -.3)
func vitesse_sol() -> float: return Vector2(velocity.x, velocity.z).length()
func vivant() -> bool: return not mort and terre <= 0.

func _unhandled_input(e: InputEvent) -> void:
	if not local or not partie.en_jeu or mort: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k := .0021 * (.45 if armes.visee > .5 else .7 if armes.tend > .3 else 1.) * partie.sensibilite; rotation.y -= e.relative.x * k; var avant := pitch; pitch = clampf(pitch - e.relative.y * k, -1.45, 1.40); viseur += Vector2(-e.relative.x * k, pitch - avant); armes.regard += Vector2(e.relative.x, e.relative.y) * .0011
	if not vivant() or not bouge or partie.prises.tient(id): return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_MIDDLE:
		partie.demander("baliser", [-cam.global_basis.z])
		return
	if partie.veille.jumelles: return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_TAB:
		choix_geste=action.get("autre","")
		progres=0.
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_N:
		choix_geste=""
		if not partie.histoire.mene(): partie.recit.suivant()
		return
	if partie.quotidien.touche(self,e): return
	if rondins>0:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.physical_keycode==KEY_G: partie.demander("deposer")
			if e.physical_keycode==KEY_V and rondins>=2:
				plan = "feu" if plan=="abri" else "abri"
				progres = 0.
				attente_e = true
		return
	if action.get("k","")=="couper" and progres>0.: return
	if partie.eaux.prises.has(id):
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT: partie.demander("ferrer")
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			tire = e.pressed
			if e.pressed and armes.cour == "fusil": armes.tir_fusil()
		if e.button_index == MOUSE_BUTTON_RIGHT: vise = e.pressed
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: var l := ["lampe", "arc"] + (["fusil"] if a_fusil else []); armes.choisir(l[posmod(l.find(armes.cour) + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), l.size())])
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_1: armes.choisir("lampe")
			KEY_2: armes.choisir("arc")
			KEY_3: if a_fusil: armes.choisir("fusil")
			KEY_F: lampe_on = not lampe_on; Sons.jouer("declic", null, -10, 1.)
			KEY_V: partie.demander("ski", [-1])
			KEY_R: armes.recharger()
			KEY_T: partie.boules.lancer(self)
			KEY_Q, KEY_A: pass
			KEY_H: manger()
			KEY_G:
				if porte != "": partie.demander("poser", [global_position - global_transform.basis.z * .8])
				elif viande>0: partie.demander("appat")
			KEY_C: accroupi = not accroupi
			KEY_SPACE: if is_on_floor() and not partie.ski.tombe(id) and not partie.ski.chausse(id) and souffle > .15 and not accroupi: velocity.y = 3.7; souffle -= .08
func manger() -> void:
	if cuite <= 0: return
	cuite -= 1; faim = minf(100., faim + 45.); chaleur = minf(100., chaleur + 10.); vie = minf(100., vie + 12.); Sons.jouer("manger", null, -10)

func _physics_process(dt: float) -> void:
	if partie.prises.tient(id): partie.prises.corps[id].piloter(dt)
	elif partie.en_jeu and local: piloter(dt)
	elif not local: suivre(dt)
	else: velocity = Vector3.ZERO
	animer(dt)
func piloter(dt: float) -> void:
	var av := Vector2.ZERO; var ok := vivant() and bouge
	if ok: av = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))) + partie.auto_dir; av = av.limit_length(1.)
	var W := partie.monde; var p := global_position; var ep := W.neige(p.x, p.z) if partie.lieux.dedans(p) == "" and p.y < W.sol(p.x, p.z) + .25 else 0.; var he := W.eau(p.x, p.z); dans_eau = he > p.y + .02
	court = ok and not rondins and (Input.is_physical_key_pressed(KEY_SHIFT) or partie.auto_court) and av.y < -.3 and not accroupi and souffle > .04 and not epuise and faim > 0. and not vise and armes.tend < .1
	souffle = clampf(souffle + (-dt / 10. if court else dt / 6.), 0., 1.)
	if souffle < .05: epuise = true
	if souffle > .4: epuise = false
	haleine -= dt
	var glisse: bool = partie.ski.chausse(id)
	if partie.ski.tombe(id):
		ok = false
		partie.ski.choir(self, dt)
	elif glisse: partie.ski.glisser(self, av, ok, dt)
	else: marcher(av, ep, dt)
	var vh := Vector3(velocity.x, 0, velocity.z)
	for i in get_slide_collision_count(): # on bouscule ce qui est léger
		var c := get_slide_collision(i); var r := c.get_collider() as RigidBody3D; if r: r.apply_impulse(-c.get_normal() * vh.length() * minf(r.mass, 3.) * .25, c.get_position() - r.global_position)
	if not Grottes.dans(global_position):
		var bord := preload("res://scripts/lisiere_vallee.gd")
		velocity = bord.freiner(global_position, velocity, dt)
		# Filet de sécurité pour les chutes et les téléportations.
		global_position = bord.contenir(global_position)
	var s := W.sol(global_position.x, global_position.z); if global_position.y < s - .5: global_position.y = s + .1
	var h := 1.02 if accroupi else .34 if terre > 0. else 1.53; h = partie.quotidien.hauteur(self,h); hauteur = lerpf(hauteur, h, 1. - exp(-dt * 8.)); forme.height = maxf(.7, hauteur + .12); capsule.position.y = forme.height * .5; vplonge += (-plonge * 190. - vplonge * 19.) * dt; plonge += vplonge * dt
	viseur = (viseur * exp(-dt * lerpf(5.4, 15., armes.visee))).limit_length(.20) * (1. if partie.interface.teinte > .05 else 0.)
	armes.rotation = Vector3(viseur.y, viseur.x, -viseur.x * .35); armes.position = Vector3(-viseur.x * .16, viseur.y * .12, 0.)
	var ph := corps.ph * TAU; var am := 0. if glisse else clampf(vitesse_sol() / 5., 0., 1.) * partie.interface.mouvement; var sf := sin(Time.get_ticks_msec() * .0016) * (.003 + (1. - souffle) * .010) * partie.interface.mouvement; var fr := sin(Time.get_ticks_msec() * .047) * .0012 * clampf((30. - chaleur) / 30., 0., 1.); tete.position = Vector3(cos(ph) * .022 * am, hauteur + plonge + absf(sin(ph)) * .045 * am + sf, -.06); tete.rotation = Vector3(pitch - viseur.y + sin(ph * 2.) * .006 * am + armes.cr.x * .55 + fr, armes.cr.y * .4 - viseur.x, cos(ph) * .007 * am - av.x * .012 * partie.interface.mouvement + armes.cr.z * .35 + (.75 if terre > 0. else 0.))
	survivre(dt); agir(dt)
func marcher(av: Vector2, ep: float, dt: float) -> void:
	floor_snap_length = .45
	var v := 5.3 if court else 1.25 if accroupi else 2.9; v *= 1. - ep * 1.05; v *= .66 if rondins else .8 if porte != "" else 1.; v *= .75 if vie < 35. else 1.; v *= .55 if dans_eau else 1.; v *= .6 if vise or armes.tend > .1 else 1.
	v *= partie.quotidien.allure(self,ep)
	var d := (global_transform.basis * Vector3(av.x, 0, av.y)); d.y = 0; var vh := Vector3(velocity.x, 0, velocity.z); var acc := 9. if is_on_floor() else 1.6; acc *= .55 if ep > .2 else 1.; vh = vh.lerp(d * v, 1. - exp(-dt * acc)); velocity.x = vh.x; velocity.z = vh.z
	if is_on_floor():
		if airs > .12: plonge_de(minf(vy * .30, 2.4)); if vy > 9.: blesser((vy - 9.) * 9., "")
		airs = 0.
	else: airs += dt; velocity.y -= 14. * dt; vy = -velocity.y
	move_and_slide()
	if court: partie.ski.cogner(self, vh.length() - vitesse_sol())
func plonge_de(f: float) -> void: vplonge -= f
func survivre(dt: float) -> void:
	if not vivant(): return
	var ab := partie.lieux.dedans(global_position); var chaud := partie.pres_du_feu(global_position); var nu: float = partie.ciel.nuit(); invul -= dt
	faim = maxf(0., faim - dt * 100. / 1150. * (1.6 if court else 1.)); var perte := 0. if ab != "" else lerpf(100. / 1500., 100. / 560., nu); perte *= 1.7 if faim <= 0. else 1.; if dans_eau: perte += 100. / 55.
	chaleur = clampf(chaleur + dt * (4.5 if chaud else -perte), 0., 100.); froid = chaleur < 28.
	if chaleur <= 0. or faim <= 0.: vie = maxf(0., vie - dt * (1.6 if chaleur <= 0. else .35)); if vie <= 0.: partie.demander("tombe", [])
	elif chaleur > 40. and faim > 30.: vie = minf(100., vie + dt * .55)
func blesser(f: float, _par: String) -> void:
	if not local or not vivant() or invul > 0.: return
	vie -= f; invul = .6; armes.cv += Vector3(-3., randf_range(-2, 2), randf_range(-4, 4)); partie.interface.coup(f); partie.veille.camera.taper(.45 + f * .015); Sons.jouer("douleur", global_position, -6, 1.); if vie <= 0.: vie = 0.; partie.demander("tombe", [])
func agir(dt: float) -> void: # maintenir E ; tout s'arrête si on lâche
	action = partie.actions(self) if vivant() and bouge and armes.tend < .1 else {}; var e := Input.is_physical_key_pressed(KEY_E) or partie.auto_e
	var geste := str(action.get("k",""))+str(action.get("a",[]))
	if geste!=dernier_geste: progres=0.
	dernier_geste=geste
	if not e: attente_e=false
	if action.is_empty() or not e or attente_e: progres = 0.; agit = move_toward(agit, 0., dt * 5.); return
	agit = move_toward(agit, 1., dt * 5.); progres += dt / float(action.d)
	if progres >= 1.:
		attente_e = action.k in ["recit","quotidien","couper","bois","batir","veille","lire_billet","effacer_marque","pecher","ferrer","vider_truite","cuire_truite"]
		progres = 0.
		partie.auto_e = false
		choix_geste=""
		partie.demander(action.k, action.get("a", []))
## Balles, plombs et flèches partent des yeux, là où l'on vise.
func tirer(quoi: String, force: float) -> void:
	var b := Transform3D(Basis.from_euler(Vector3(pitch + armes.cr.x * .55, rotation.y + armes.cr.y * .4, 0.)), cam.global_position); partie.tir(self, quoi, b.origin - b.basis.z * .3, -b.basis.z, force)
# Trois bits purement visuels dans la trame existante. Les objets et
# récompenses restent décidés par l'hôte.
var geste_recu := 0
var salue := 0. # la main levée, paume ouverte
var hache_vue: Node3D
func geste_exterieur() -> int:
	if not vivant() or rondins or partie.ski.chausse(id): return 0
	if progres>0.:
		var k: String = action.get("k","")
		var args: Array = action.get("a",[])
		if k=="couper": return 1
		if k=="quotidien" and not args.is_empty() and args[0] in ["fondre","secher"]: return 3
		if k in ["quotidien","veille","recit","fouiller","ramasser","vider_truite","depecer"]: return 2
	return 0

func suivre(dt: float) -> void:
	var k := 1. - exp(-dt * 12.); var a := global_position; global_position = cible_p if a.distance_to(cible_p) > 5. else a.lerp(cible_p, k); rotation.y = lerp_angle(rotation.y, cible_r, k); velocity = (global_position - a) / maxf(dt, .001); tete.rotation.x = pitch; tete.position.y = lerpf(tete.position.y, 1.0 if accroupi else 1.6, k); lum.visible = lampe_on and vivant()
	if tenu_nom != arme_vue:
		if tenu: tenu.queue_free()
		tenu_nom = arme_vue; tenu = Node3D.new(); add_child(tenu); var m := Outils.modele({lampe = "torche", arc = "arc", fusil = "fusil"}[arme_vue]); tenu.add_child(m)
		if arme_vue == "fusil":
			for x in Outils.mailles(m): x.visible = not x.name.begins_with("PRISE")
		if arme_vue == "arc": m.rotation = Vector3(0, PI, PI / 2)
	tenu.visible = vivant() and not rondins
func _gestes_distants(dt: float, vitesse: float) -> bool:
	var a:=corps.exterieur
	var s: Dictionary=partie.quotidien.sacs.get(id,{})
	var siege: String=s.get("assis","")
	var assise: Dictionary=partie.quotidien.points.get(siege,{})
	var base:=Vector3.ZERO
	if not assise.is_empty():
		base=corps.to_local(assise.pos)
		base.y=clampf(base.y-.44,-.06,.08)
		base.z+=.165
	a.asseoir(corps,dt,not assise.is_empty(),base)
	var ligne: Dictionary=partie.eaux.lignes.get(id,partie.eaux.remontees.get(id,{}))
	var demande:=geste_recu
	if not ligne.is_empty(): demande=4
	elif rondins or partie.ski.chausse(id) or a.assis>.01: demande=0
	elif demande==0 and not lampe_on and arme_vue=="lampe" and vitesse<.12 and partie.pres_du_feu(position,2.25):
		for feu in partie.lieux.foyers:
			if feu.feu>0. and position.distance_squared_to(feu.pos)<5.07 and corps.to_local(feu.pos).z>.24:
				demande=3
				break
	if demande==1 and not hache_vue:
		hache_vue=Outils.modele("wooden_axe_03")
		corps.add_child(hache_vue)
	a.vert.y=clampf(-pitch,0.,1.)
	a.occuper(corps,dt,demande,ligne.get("manche"),hache_vue)
	var mains_libres:=a.assis>.001 or a.poids>.001 or (froid and not lampe_on and arme_vue=="lampe" and vitesse<.35 and not rondins)
	if mains_libres:
		tenu.hide()
		corps.poings.l=.87 if a.action in [1,4] else .18
		corps.poings.r=corps.poings.l
	return mains_libres

func animer(dt: float) -> void:
	if partie.prises.tient(id):
		if tenu: tenu.visible = false
		partie.prises.corps[id].animer(dt)
		return
	var v := -(global_transform.basis.inverse() * velocity).z; var s := vitesse_sol(); v = s if v > -.2 else -s; var dedans := partie.lieux.dedans(global_position) != ""; var W := partie.monde
	if partie.ski.animer(self, dt): return
	if not local: corps.epaisseur = W.neige(global_position.x,global_position.z) if not dedans and not partie.ski.chausse(id) else 0.
	corps.position = Vector3(0, 0. if local or dedans or partie.ski.chausse(id) or global_position.y - W.sol(global_position.x, global_position.z) > .2 else W.neige(global_position.x, global_position.z) * .42, .17 if local else 0.); corps.poser(v, dt, "furtif" if accroupi else "froid" if froid else "", -pitch * .5 if not local else 0., clampf(-pitch * .25, -.2, .3) if not local else 0.)
	if not local and not vivant() and hache_vue: hache_vue.hide()
	if not local and vivant() and not _gestes_distants(dt,s):
		var o := Vector3(0, (1.36 if not accroupi else .95)+.009*corps.exterieur.souffle, 0); var d := Vector3(0, sin(pitch), cos(pitch)); corps.poings.l = 1.; corps.poings.r = 1.
		if rondins:
			for cote in [-1,1]:
				corps.saisir("l" if cote>0 else "r",Vector3(.32*cote,1.02,.45),Vector3.UP,Vector3(.65*cote,.55,.57))
		elif arme_vue == "lampe": corps.poings.l = .25; var c := o + Vector3(-.24, -.22, .34); corps.saisir("r", c, d, Vector3(0, .5, .6)); tenu.transform = Transform3D(Basis(Vector3.UP, 0.).rotated(Vector3.RIGHT, pitch), Vector3(.24, c.y + .0, -c.z - .08)); tenu.rotation = Vector3(pitch, PI, 0)
		elif arme_vue == "fusil": var g := o + d * .50 + Vector3(-.05, -.04, 0); var r := o + d * .16 + Vector3(-.13, -.07, 0); corps.saisir("l", g, d, Vector3(-.7, .4, .5)); corps.saisir("r", r, d, Vector3(.4, .4, .7)); tenu.transform = Transform3D(Basis(Vector3.RIGHT, pitch), Vector3(.08, g.y, -g.z))
		else: var g := o + d * .58 + Vector3(.10, .04, 0); var r := g - d * (.18 + .40 * tend_vue) + Vector3(-.03 - .06 * tend_vue, 0, 0); corps.saisir("l", g, Vector3.UP, Vector3(-.5, 0, .8)); corps.saisir("r", r, Vector3.UP, Vector3(.6, 0, .75)); tenu.position = Vector3(-g.x, g.y, -g.z); tenu.rotation.x = pitch
	if not local: partie.interface.micro.geste(self)
	if not dedans and is_inside_tree() and not W.eau(global_position.x, global_position.z) > global_position.y: corps.terrain(W.sol if local else func(x: float, z: float) -> float: return W.sol(x, z) + W.neige(x, z) * .42) if absf(global_position.y - W.sol(global_position.x, global_position.z)) < .4 else null
	if salue > 0.:
		var c0: Vector3 = corps.p[corps.id.hand_r]
		corps.deux_os("upperarm_r", "lowerarm_r", "hand_r", c0.lerp(corps.p[corps.id.neck_01] + Vector3(-.40, .40 + .012 * sin(corps.t * 2.), .14), salue), Vector3(-.7, -.6, -.1))
	corps.ecrire(); empreintes(dedans, s)
var pied_avant := [Vector3.ZERO, Vector3.ZERO]
func empreintes(dedans: bool, s: float) -> void:
	var W := partie.monde; var n := floori(corps.ph * 2.); var nouveau := n != int(pas_ph) and s > .5; pas_ph = n
	if nouveau:
		var bas := accroupi; var db := -17. if bas else -4. if court else -9.
		if dans_eau: Sons.jouer(Sons.ou("pas_eau", "plouf"), global_position, db - 2., 1., 20.)
		elif Vector2(global_position.x - 95., global_position.z - 103.).length() < 4.: # la glace travaille sous le poids
			Sons.jouer("pas_pierre", global_position, db - 5., 1.1, 18.)
			if randf() < .22: Sons.jouer(Sons.ou("glace_craque", "lac"), global_position, -9., 1., 40.)
		elif dedans or global_position.y > W.sol(global_position.x, global_position.z) + .2:
			var dalle: bool = partie.lieux.dedans(global_position) in ["galerie", "chapelle", "station"]
			Sons.jouer("pas_pierre" if dalle else "pas_bois", global_position, db + (2. if dalle else 0.), 1., 22.)
		elif W.neige(global_position.x, global_position.z) < .05: Sons.jouer("pas_pierre" if W.pente(global_position.x, global_position.z) > .55 else "pas_terre", global_position, db - 2., 1., 22.)
		else: Sons.jouer(Sons.ou("pas_neige_court", "pas_neige") if court else "pas_neige", global_position, db, .97, 26.)
		if local and not partie.ski.dehors: # le harnais encaisse chaque pas : un petit heurt sec, jamais un balancement
			var k_ := (.55 if court else .24) * partie.interface.mouvement * clampf(partie.interface.teinte, 0., 1.)
			armes.cv += Vector3(-.55, randf_range(-.25, .25), .75 if n % 2 else -.75) * k_
		if n % 2 == 0: Sons.jouer("tissu", global_position, db - 13., 1.05, 9.)
		if local: partie.bruit(global_position, 5. if bas else 30. if court else 14.)
	if dedans or not partie.neige: return
	for k in 2:
		var f: Vector3 = corps.pieds[k]
		if W.eau(f.x, f.z) > -1e8 and partie.remous.pied("j%d%d" % [id, k], f, (f - pied_avant[k]) / maxf(get_physics_process_delta_time(), .004), .62):
			pied_avant[k] = f
			continue
		var g := W.sol(f.x, f.z); var e := W.neige(f.x, f.z); if e < .025: continue
		var d := clampf(1. - (f.y - .03 - g) / e, 0., 1.) * .3
		# Le pied qui avance ne fait que rayer la poudreuse ; le pied posé imprime talon et semelle.
		var va: float = Vector2(f.x - pied_avant[k].x, f.z - pied_avant[k].z).length() / maxf(get_physics_process_delta_time(), .004)
		pied_avant[k] = f
		if d < .01: continue
		if va < .9: partie.empreinte(Vector3(f.x, g, f.z), rotation.y + PI, "botte" if k == 1 else "botte_g", minf(d, .19))
		elif d > .10: partie.neige.add_footprint(Vector3(f.x, g, f.z), rotation.y, .040, .070, (d - .09) * .8)
		if nouveau and k == n % 2 and s > 1.2 and local: partie.neige.kick(f + Vector3(0, e, 0), -global_transform.basis.z * s * .55 + Vector3(0, .8, 0), int(6 + s * 3.2))
