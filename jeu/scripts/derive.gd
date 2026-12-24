class_name Derive
extends Node3D
## La vie normale, et ce qui cloche. Quelqu'un se tient entre les arbres. On frappe, et personne n'est là.
## Une photo de toi, prise d'où tu ne regardais pas. Rien n'attaque, rien n'est annoncé.
var P: Partie
var o: Node3D            # celui qui regarde
var tronc := Vector3.ZERO
var cible: Joueur
var vu := 0.
var pas_vu := 0.
var rapproches := 0
var actif := false
var retrait := 0.
var cliche: ImageTexture
var _vue: SubViewport
var _oeil: Camera3D
var _photo: MeshInstance3D
var _repos := 70.
var _toc := 60.
var _nuit_toc := -1
var _cote := 1.
var _attend_photo := -1.
var _traces: Array[Decal] = []

func installer(p: Partie) -> void:
	P = p
	name = "Derive"
	_vue = SubViewport.new()
	_vue.size = Vector2i(560, 440)
	_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vue.world_3d = P.get_world_3d()
	add_child(_vue)
	_oeil = Camera3D.new()
	_oeil.cull_mask = 1048575 & ~(1 << 10) # sans les mains de la vue subjective
	_vue.add_child(_oeil)

func vider() -> void:
	actif = false
	cliche = null
	if is_instance_valid(o): o.visible = false
	if is_instance_valid(_photo): _photo.queue_free()
	for d in _traces: if is_instance_valid(d): d.queue_free()
	_traces = []
	_repos = 70.
	_toc = 60.
	_nuit_toc = -1
	_attend_photo = -1.

func _corps() -> void:
	if is_instance_valid(o): return
	o = preload("res://scripts/secte_porteur.gd").new()
	add_child(o)
	o.preparer(4)
	o.costume(false)
	o.visible = false

func actualiser(dt: float) -> void:
	if not P.moi or P.arg.has("essai") and P.arg.essai != "derive": return
	if actif and is_instance_valid(o):
		o.geste("", false, false)
		var d := P.moi.tete.global_position - o.position
		if retrait > 0.: # il rentre derrière le tronc, sans se presser
			retrait -= dt
			o.position += o.basis.x * _cote * dt * .85
			if retrait <= 0. and P.hote(): _disparaitre()
		o.marcher(.5 if retrait > 0. else 0., dt, P.monde, d.length_squared(), 1., clampf(-(d.y - 1.5) / maxf(1., d.length()), -.3, .3), true, o.basis.inverse() * d)
	if P.hote(): _mener(dt)

# ---------- Celui qui regarde
func _regarde(j: Joueur, q: Vector3, serre: float) -> bool:
	var d := q - j.tete.global_position
	var axe := -(j.cam.global_basis.z if j.local and j.cam.current else Basis(Vector3.UP, j.rotation.y).z)
	return axe.dot(d.normalized()) > serre and P.vue(j.tete.global_position, q)

func _degage(a: Vector3, b: Vector3, sauf: Vector3) -> bool: # aucune branche entre eux
	var u := Vector2(b.x - a.x, b.z - a.z)
	var l := u.length()
	u /= l
	for k in range(1, 12): # la neige aussi cache : une bosse suffit
		var q := a.lerp(b + Vector3.UP * .75, k / 12.)
		if q.y < P.monde.sol(q.x, q.z) + P.monde.neige(q.x, q.z) + .12: return false
	for t in P.troncs((a + b) * .5, l * .5 + 2.):
		if Vector2(t.x - sauf.x, t.y - sauf.z).length() < .3: continue
		var v := Vector2(t.x - a.x, t.y - a.z)
		var s := v.dot(u)
		if s > -1. and s < l + 1.2 and absf(v.cross(u)) < (1.9 if t.z < .16 else 1.1): return false
	return true

func _choisir(j: Joueur, dmin: float, dmax: float) -> bool:
	var oeil := j.tete.global_position
	var f := -j.global_basis.z
	var mieux := INF
	for a in P.troncs(j.global_position, dmax):
		if a.z < .15: continue
		var pied := Vector3(a.x, P.monde.sol(a.x, a.y), a.y)
		var v := (pied - oeil) * Vector3(1, 0, 1)
		if v.length() < dmin: continue
		var ang := f.angle_to(v.normalized())
		if ang < .20 or ang > .95: continue
		for s: float in [1., -1.]:
			var q: Vector3 = pied + v.normalized() * .25 + v.normalized().cross(Vector3.UP) * s * (a.z + .24)
			if P.monde.interdit(q.x, q.z, .3) or not P.lieux.libre(q.x, q.z, 3.): continue
			q.y = P.monde.sol(q.x, q.z) + P.monde.neige(q.x, q.z) * .68
			if not _degage(oeil, q, pied) or not P.vue(oeil, q + Vector3.UP * 1.55) or not P.vue(oeil, q + Vector3.UP * .9): continue
			var n := absf(ang - .5) * 6. + absf(v.length() - (dmin + dmax) * .5) * .12 + randf()
			if n < mieux:
				mieux = n
				tronc = pied
				_cote = s
				set_meta("ici", q)
	return mieux < INF

func _mener(dt: float) -> void:
	var h := P.ciel.heure
	var calme: bool = not P.silence and P.wendigo.etat in ["absent", "rode"] and P.prises.cours.is_empty() and not P.avalanche.active()
	if not actif:
		_repos -= dt
		if _repos <= 0. and calme and P.debout().size():
			_repos = 3.
			var j: Joueur = P.debout()[randi() % P.debout().size()]
			if not Grottes.dans(j.global_position) and P.lieux.dedans(j.global_position) == "" and not P.ski.chausse(j.id) and _choisir(j, 15. if rapproches else 22., 38.):
				cible = j
				var q: Vector3 = get_meta("ici")
				var r := atan2(j.global_position.x - q.x, j.global_position.z - q.z)
				if P.en_ligne(): _montrer.rpc(q, r, h > 20.5 or h < 5.5, _cote)
				else: _montrer(q, r, h > 20.5 or h < 5.5, _cote)
				vu = 0.
				pas_vu = 0.
	else:
		var yeux := o.position + Vector3.UP * 1.5
		var observe := false
		var pres := INF
		for j: Joueur in P.debout():
			if _regarde(j, yeux, .965): observe = true
			pres = minf(pres, j.global_position.distance_to(o.position))
		if observe:
			vu += dt
			pas_vu = 0.
		else: pas_vu += dt
		if retrait <= 0.:
			if pres < 11. and observe or vu > 7.:
				if P.en_ligne(): _reculer.rpc()
				else: _reculer()
			elif vu > .8 and pas_vu > .5: # on a tourné la tête : il n'est plus là. Ou il est plus près.
				_disparaitre()
				rapproches += 1
				_repos = randf_range(1.2, 3.) if rapproches < 3 and randf() < .6 else randf_range(230., 420.)
				if _repos > 100.: rapproches = 0
			elif pas_vu > 40.: _disparaitre()
	_frapper(dt, h, calme)
	if _attend_photo > 0.:
		_attend_photo -= dt
		var porte: Vector3 = P.lieux.L.meules.porte
		if _attend_photo <= 0.:
			var loin := true
			for j: Joueur in P.debout(): if j.global_position.distance_to(porte) < 34.: loin = false
			if not loin: _attend_photo = 6.
			elif P.en_ligne(): _epingler.rpc()
			else: _epingler()

@rpc("authority", "call_local", "reliable")
func _montrer(q: Vector3, r: float, nuit: bool, s: float) -> void:
	_corps()
	actif = true
	retrait = 0.
	_cote = s
	o.position = q
	o.rotation.y = r
	o.costume(nuit)
	o.visible = true
	_prendre()
@rpc("authority", "call_local", "reliable")
func _reculer() -> void: retrait = 1.5
func _disparaitre() -> void:
	if P.en_ligne(): _cacher.rpc()
	else: _cacher()
	if cliche and not is_instance_valid(_photo) and _attend_photo < 0.: _attend_photo = 45.
	if _repos < 0.: _repos = randf_range(200., 380.)
@rpc("authority", "call_local", "reliable")
func _cacher() -> void:
	actif = false
	retrait = 0.
	if is_instance_valid(o): o.visible = false

# ---------- La photo
func _prendre() -> void: # ce qu'il voyait à cet instant, pour de vrai
	if DisplayServer.get_name() == "headless": return
	var j := P.moi
	var a := o.position + Vector3.UP * 1.62 + o.basis.z * .35
	_oeil.global_position = a
	_oeil.look_at(j.global_position + Vector3.UP * 1.05)
	_oeil.fov = clampf(rad_to_deg(2. * atan(2.1 / a.distance_to(j.global_position))), 5., 60.)
	for m in Outils.mailles(j.armes): m.layers = 1 << 10
	j.corps.vue_complete(true)
	_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not P.ski.dehors and not P.prises.tient(j.id): j.corps.vue_complete(false)
	var i := _vue.get_texture().get_image()
	if not i or i.is_empty(): return
	i.convert(Image.FORMAT_RGB8)
	i.adjust_bcs(1.25, 1.12, .32)
	cliche = ImageTexture.create_from_image(i)

func cliche_de(a: Vector3, b: Vector3) -> ImageTexture: # un tirage depuis n'importe où
	var j := P.moi
	_oeil.global_position = a
	_oeil.look_at(b, Vector3.UP if absf((b - a).normalized().y) < .98 else Vector3.RIGHT)
	_oeil.fov = clampf(rad_to_deg(2. * atan(1.25 / a.distance_to(b))), 18., 72.)
	for m in Outils.mailles(j.armes): m.layers = 1 << 10
	var entier: bool = j.visible and not P.ski.dehors and not P.prises.tient(j.id)
	if entier: j.corps.vue_complete(true)
	_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if entier: j.corps.vue_complete(false)
	var i := _vue.get_texture().get_image()
	if not i or i.is_empty(): return null
	i.convert(Image.FORMAT_RGB8)
	i.adjust_bcs(1.35, 1.15, .22)
	return ImageTexture.create_from_image(i)

@rpc("authority", "call_local", "reliable")
func _epingler() -> void:
	if not cliche: return
	var m: Dictionary = P.lieux.L.meules
	var dehors: Vector3 = (m.porte as Vector3) - (m.dedans as Vector3)
	dehors.y = 0.
	dehors = dehors.normalized()
	var de: Vector3 = (m.porte as Vector3) + dehors * 1.6 + dehors.cross(Vector3.UP) * .92
	de.y = (m.dedans as Vector3).y + 1.5
	var t := P.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, de - dehors * 3.4, 1))
	var ou: Vector3 = t.position if not t.is_empty() else de - dehors * 1.5
	_photo = photo(cliche)
	add_child(_photo)
	_photo.global_transform = Transform3D((Basis.looking_at(-dehors, Vector3.UP) * Basis(Vector3.BACK, .07)).scaled(Vector3.ONE * 1.35), ou + dehors * .012)
static func photo(tex: Texture2D) -> MeshInstance3D: # un tirage carré, bord blanc jauni, une punaise
	var n := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(.115, .125, .0015)
	n.mesh = q
	n.scale = Vector3.ONE * 1.35
	var papier := StandardMaterial3D.new()
	papier.albedo_color = Color(.50, .47, .40)
	papier.roughness = .7
	n.material_override = papier
	var i := MeshInstance3D.new()
	var r := QuadMesh.new()
	r.size = Vector2(.100, .079)
	i.mesh = r
	var im := StandardMaterial3D.new()
	im.albedo_texture = tex
	im.roughness = .45
	im.albedo_color = Color(.62, .62, .60)
	i.material_override = im
	i.position = Vector3(0, .012, .0012)
	n.add_child(i)
	var p := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = .0042
	s.height = .006
	p.mesh = s
	var ro := StandardMaterial3D.new()
	ro.albedo_color = Color(.12, .10, .09)
	ro.metallic = .8
	ro.roughness = .4
	p.material_override = ro
	p.position = Vector3(0, .056, .002)
	n.add_child(p)
	return n

# ---------- On frappe
func _frapper(dt: float, h: float, calme: bool) -> void:
	_toc -= dt
	if _toc > 0. or not calme or _nuit_toc == P.jour or h < 20.8 and h > 4.5: return
	_toc = 5.
	for j: Joueur in P.debout():
		if P.lieux.dedans(j.global_position) != "meules" or randf() > .12: continue
		_nuit_toc = P.jour
		if P.en_ligne(): _toquer.rpc()
		else: _toquer()
		return
@rpc("authority", "call_local", "reliable")
func _toquer() -> void:
	var m: Dictionary = P.lieux.L.meules
	var porte: Vector3 = m.porte + Vector3.UP * 1.3
	_venir(m.porte, (((m.porte as Vector3) - (m.dedans as Vector3)) * Vector3(1, 0, 1)).normalized())
	for i in 3:
		Sons.jouer("toc", porte, 2., 1., 40.)
		await get_tree().create_timer(.62 if i == 0 else .95).timeout
func _venir(seuil: Vector3, dehors: Vector3) -> void: # des pas arrivent jusqu'au seuil. Aucun ne repart.
	for d in _traces: if is_instance_valid(d): d.queue_free()
	_traces = []
	for i in 26:
		var q: Vector3 = seuil + dehors * (.9 + i * .62) + dehors.cross(Vector3.UP) * (.13 * (1. if i % 2 else -1.) + sin(i * .23) * .5)
		q.y = P.monde.sol(q.x, q.z) + P.monde.neige(q.x, q.z)
		var d := Decal.new()
		d.texture_albedo = Outils.rond()
		d.size = Vector3(.13, .6, .30)
		d.modulate = Color(.06, .08, .11, .8)
		d.cull_mask = 2
		d.distance_fade_enabled = true
		d.distance_fade_begin = 20.
		d.distance_fade_length = 6.
		add_child(d)
		d.global_position = q
		d.rotation.y = atan2(-dehors.x, -dehors.z)
		_traces.append(d)
		P.neige.add_footprint(Vector3(q.x, P.monde.sol(q.x, q.z), q.z), atan2(-dehors.x, -dehors.z), .075, .17, .22)
