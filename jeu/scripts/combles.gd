class_name Combles
extends Node3D
## Quelqu'un vit au-dessus du chalet. Il mange les restes, il écoute, il photographie ceux qui dorment, et il tient le registre.
## La première nuit on l'entend. Le lendemain la trappe n'est plus tenue de l'intérieur.
const SOL := 2.64
const BAS := Vector3(-3.35, .05, -1.55)
const HAUT := Vector3(-2.6, SOL + .05, -1.6)
const LIVRE := Vector3(.55, SOL + .505, -3.55)
var P: Partie
var g: Node3D
var haut: Node3D # tout l'étage : rien à dessiner tant qu'on n'y est pas
var page: Control
var vue := SubViewport.new()
var feuille := TextureRect.new()
var tirages: Array[MeshInstance3D] = []
var lampe: OmniLight3D
var veilleuse: OmniLight3D
var haut_vitres: Array[StandardMaterial3D] = []
var bols: Array[Node3D] = []
var _pas := 0.
var _marche: Array = []
var _photo_t := 40.
var _k := 0
var _lit := false

func installer(p: Partie) -> void:
	P = p
	name = "Combles"
	page = preload("res://scripts/registre.gd").new()
	vue.size = Vector2i(900, 1240)
	vue.disable_3d = true
	vue.render_target_update_mode = SubViewport.UPDATE_ONCE
	vue.add_child(page)
	add_child(vue)
	feuille.texture = vue.get_texture()
	feuille.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	feuille.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	feuille.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	feuille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feuille.visible = false
	P.interface.add_child(feuille)
	g = Node3D.new()
	(P.lieux.L.meules.noeud as Node3D).add_child(g)
	haut = Node3D.new()
	g.add_child(haut)
	_meubler()

func _pose(nom: String, o: Vector3, r := 0., e := 1., rot := Vector3.ZERO) -> Node3D:
	var m := Outils.modele(nom)
	(haut if o.y > 2. else g).add_child(m)
	m.position = o
	m.rotation = Vector3(rot.x, r, rot.z)
	m.scale = Vector3.ONE * e
	for x in Outils.mailles(m): x.visibility_range_end = 16.
	return m
func _lum(o: Vector3, r: float, e: float, c: Color, ombre := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = o
	l.omni_range = r
	l.light_energy = e
	l.light_color = c
	l.shadow_enabled = ombre
	l.distance_fade_enabled = true
	l.distance_fade_begin = 14.
	l.distance_fade_length = 4.
	haut.add_child(l)
	return l
func _meubler() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 31
	_pose("wooden_ladder", Vector3(-3.95, 0., -1.75), PI * .5, 1., Vector3(0, 0, 0))
	# son lit, tourné vers la fente du plancher
	var duvet := _pose("inter_duvet", Vector3(2.2, SOL, -6.0), .12)
	for x in Outils.mailles(duvet): x.material_override = Outils.pbr("laine", 2., Color(.20, .19, .17), .95)
	_pose("inter_throw_pillows_01", Vector3(2.3, SOL + .02, -6.9), 2.2, .8)
	_pose("vintage_oil_lamp", Vector3(1.35, SOL, -6.5), .4, .8)
	# la table du registre
	_pose("wooden_crate_02", Vector3(.55, SOL, -3.55), .06, 1.)
	_pose("folding_wooden_stool", Vector3(.5, SOL, -2.75), .3)
	for i in 5: _pose("russian_food_cans_01", Vector3(3.0 + r.randf() * .5, SOL, -4.6 + i * .42), r.randf() * 6., 1.)
	for i in 3: _pose("inter_vintage_suitcase", Vector3(-2.9 + i * .1, SOL + i * .19, -6.4), .2 + r.randf() * .5)
	_pose("inter_vintage_suitcase", Vector3(-2.0, SOL, -6.9), 1.1)
	# les affaires des autres, rangées avec soin
	for i in 9: _pose("inter_rubber_boots", Vector3(-3.35, SOL, -2.7 - i * .36), PI * .5 + r.randf_range(-.06, .06), r.randf_range(.9, 1.05))
	var corde := Outils.pbr("", 1, Color(.16, .12, .08), .9)
	Outils.boite(haut, Vector3(3.9, .012, .012), Vector3(.3, SOL + 1.86, -5.05), corde)
	for i in 6:
		var v := _pose("inter_veste", Vector3(-1.35 + i * .58, SOL + .98, -5.05), PI * .5 + r.randf_range(-.25, .25), r.randf_range(.95, 1.05))
		v.set_meta("i", i)
	# le fil des photos, à hauteur d'yeux
	Outils.boite(haut, Vector3(3.3, .008, .008), Vector3(.45, SOL + 1.56, -4.25), corde)
	var pap := preload("res://scripts/derive.gd")
	for i in 9:
		var t := pap.photo(null)
		haut.add_child(t)
		t.position = Vector3(-1.0 + i * .36, SOL + 1.47 + r.randf_range(-.02, .01), -4.24)
		t.rotation = Vector3(r.randf_range(-.05, .05), 0, r.randf_range(-.11, .11))
		t.scale = Vector3.ONE * 1.6
		t.visible = false
		tirages.append(t)
	# la fente : une planche manque au-dessus de la table du bas
	var f := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(.05, .62)
	f.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1., .66, .34)
	m.emission_enabled = true
	m.emission = Color(1., .6, .28)
	m.emission_energy_multiplier = 1.6
	f.material_override = m
	f.position = Vector3(1.35, SOL + .004, -5.35)
	f.rotation.x = -PI * .5
	f.visibility_range_end = 14.
	haut.add_child(f)
	_lum(Vector3(1.35, SOL + .12, -5.35), 2.1, .55, Color(1., .62, .30))
	veilleuse = _lum(Vector3(1.35, SOL + .34, -6.45), 4.2, .5, Color(1., .60, .28))
	lampe = _lum(Vector3(.85, SOL + .95, -3.4), 5., .9, Color(1., .70, .42), true)
	# le livre ouvert
	var c := Outils.pbr("", 1, Color(.09, .045, .025), .7)
	Outils.boite(haut, Vector3(.46, .022, .33), LIVRE + Vector3(0, -.012, 0), c)
	for s in [-1., 1.]:
		var pg := MeshInstance3D.new()
		var qp := QuadMesh.new()
		qp.size = Vector2(.216, .298)
		pg.mesh = qp
		var mp := StandardMaterial3D.new()
		mp.roughness = .85
		if s > 0.: mp.albedo_texture = vue.get_texture()
		else: mp.albedo_color = Color(.60, .54, .42)
		pg.material_override = mp
		pg.position = LIVRE + Vector3(.112 * s, .008, 0)
		pg.rotation = Vector3(-PI * .5, 0, 0)
		haut.add_child(pg)
	# en bas : le couvert est toujours mis. Un bol de trop.
	for i in 5:
		var b := _pose("wooden_bowl_01", [Vector3(-.75, .985, -4.2), Vector3(.0, .985, -4.35), Vector3(.45, .985, -3.6), Vector3(-.5, .985, -3.5), Vector3(-.1, .985, -3.55)][i], i * 1.3, .8)
		b.visible = false
		bols.append(b)
	for x in Outils.mailles(P.lieux.L.meules.noeud):
		if not x.mesh: continue
		for i in x.mesh.get_surface_count():
			var mt := x.mesh.surface_get_material(i)
			var ov := x.get_surface_override_material(i)
			if mt and mt.resource_name == "VITRE_HAUT" and ov is StandardMaterial3D:
				var n := ov.duplicate() as StandardMaterial3D
				n.emission_energy_multiplier = 0.
				x.set_surface_override_material(i, n)
				haut_vitres.append(n)
	allumer(false)

func vider() -> void:
	_marche = []
	_pas = 0.
	_k = 0
	_photo_t = 40.
	feuille.visible = false
	for t in tirages: t.visible = false
	allumer(false)
	tenir()
func gens() -> Array:
	var l := []
	for j: Joueur in P.joueurs.values(): l.append([j.nom, preload("res://scripts/registre.gd").kilos(j.nom), j.mort, P.histoire.attend.get(j.id, "personne") if P.histoire and P.histoire.attend.get(j.id, "") != "" else "personne"])
	return l
func tenir(libre := false) -> void: # le registre est à jour. Il l'est toujours.
	page.ecrire(gens(), libre)
	vue.render_target_update_mode = SubViewport.UPDATE_ONCE
func allumer(oui: bool) -> void: # vu du dehors : quelqu'un a de la lumière, là-haut
	_lit = oui
	for m in haut_vitres: m.emission_energy_multiplier = 1.1 if oui else 0.
	if lampe: lampe.visible = oui or dedans(P.moi)
	haut.visible = dedans(P.moi)
func dedans(j: Joueur) -> bool:
	if not is_instance_valid(j) or not g or not j.is_inside_tree(): return false
	var o := g.to_local(j.global_position)
	return o.y > SOL - .4 and o.y < SOL + 2.6 and absf(o.x) < 4.4 and o.z < .3 and o.z > -8.2
func ouverte() -> bool: return P.jour > 0 or P.histoire.mene() and P.histoire.apres("pas")

func actions(j: Joueur, aj: Callable) -> void:
	if j.global_position.distance_squared_to(g.global_position) > 200.: return
	if dedans(j):
		aj.call(g.to_global(HAUT), 1.5, "Descendre", "combles", [0], .5)
		aj.call(g.to_global(LIVRE), 1.5, "Lire", "combles", [2], .3)
	else:
		if ouverte(): aj.call(g.to_global(BAS + Vector3.UP * 1.1), 1.7, "Monter", "combles", [1], .7)
		if _seul(j): aj.call(g.to_global(Vector3(.45, 1., -3.3)), 1.6, "S'asseoir et manger", "combles", [3], 3.)
func _seul(j: Joueur) -> bool:
	var h := P.ciel.heure
	return P.joueurs.size() > 1 and P.jour > 0 and (h > 19. or h < 7.) and P.joueurs.values().all(func(x): return x == j or x.mort)
func demander(a: Array, j: Joueur) -> void: # hôte
	if a.is_empty(): return
	var q := int(a[0])
	if q == 1 and (not ouverte() or j.global_position.distance_to(g.to_global(BAS)) > 3.) or q in [0, 2] and not dedans(j) or q == 3 and not _seul(j): return
	P.rpc_tous("_combles", [j.id, q])
func passer(id: int, q: int) -> void:
	var j: Joueur = P.joueurs.get(id)
	if not j: return
	if q == 2:
		if j.local:
			tenir()
			feuille.visible = true
			Sons.jouer("page", null, -6.)
		P.histoire.lu()
		return
	if q == 3:
		if P.hote(): P.rpc_tous("_fin", [false, "Il restait une place à table.\nLe prochain groupe arrive jeudi."])
		return
	Sons.jouer("grince", g.to_global(BAS + Vector3.UP * 2.), -4., 1., 16.)
	if not j.local: return
	j.velocity = Vector3.ZERO
	j.global_position = g.to_global(HAUT if q == 1 else BAS)
	j.rotation.y = g.global_rotation.y + (-PI * .30 if q == 1 else PI * .5)

func actualiser(dt: float) -> void:
	if not P.moi: return
	var ici := dedans(P.moi)
	lampe.visible = _lit or ici
	haut.visible = ici
	if feuille.visible and (not ici or P.moi.velocity.length() > .4): feuille.visible = false
	var h := P.ciel.heure
	var nuit := h > 20.5 or h < 5.
	var v := 0
	for j: Joueur in P.joueurs.values(): if not j.mort: v += 1
	for i in bols.size(): bols[i].visible = (h > 17.5 or h < 9.) and i < v + (1 if v == P.joueurs.size() else 0)
	_photo_t -= dt
	if _photo_t < 0.:
		_photo_t = 50.
		if nuit and not ici and P.lieux.dedans(P.moi.global_position) == "meules": tirer()
	for m in _marche:
		m[1] -= dt
		if m[1] <= 0.:
			Sons.jouer("pas_bois", m[0], m[2], .82, 15.)
	_marche = _marche.filter(func(m): return m[1] > 0.)
	if not P.hote() or P.arg.has("essai") or P.histoire.mene(): return
	_pas -= dt
	if _pas > 0.: return
	_pas = randf_range(70., 150.)
	if not nuit or not P.prises.cours.is_empty(): return
	var bas_ := false
	var dehors := false
	for j: Joueur in P.debout():
		if dedans(j): return
		if P.lieux.dedans(j.global_position) == "meules": bas_ = true
		elif j.global_position.distance_to(g.global_position) < 70.: dehors = true
	if bas_: P.rpc_tous("_combles_pas", [randi() % 3])
	elif dehors: P.rpc_tous("_combles_lampe", [true])
	else: P.rpc_tous("_combles_lampe", [false])
func marcher(i: int) -> void: # il traverse, s'arrête au-dessus de quelqu'un, et ne repart pas
	var a := Vector3([-2.8, 2.6, 2.4][i], SOL, [-6.4, -6.2, -1.2][i])
	var b := g.to_local(P.moi.global_position)
	b = Vector3(clampf(b.x, -3., 3.), SOL, clampf(b.z, -7., -.8))
	var n := maxi(3, int(a.distance_to(b) / .62))
	for k in n + 1: _marche.append([g.to_global(a.lerp(b, float(k) / n)), .05 + k * (.74 + .05 * sin(k * 2.1)), -3.])
	_marche.append([g.to_global(b), n * .76 + 1.9, -9.])

func tirer(depuis = null, vers = null) -> void: # vu par la fente
	if DisplayServer.get_name() == "headless": return
	var a: Vector3 = depuis if depuis != null else g.to_global(Vector3(1.35, SOL - .12, -5.35))
	var b: Vector3 = vers if vers != null else P.moi.global_position + Vector3.UP * .8
	if a.distance_to(b) < .3: return
	var t: ImageTexture = await P.derive.cliche_de(a, b)
	if not t: return
	poser_tirage(_k % tirages.size(), t)
	_k += 1
func poser_tirage(i: int, t: Texture2D) -> void:
	var x := tirages[i]
	(x.get_child(0) as MeshInstance3D).material_override.albedo_texture = t
	x.visible = true
