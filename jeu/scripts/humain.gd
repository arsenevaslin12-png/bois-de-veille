class_name Humain
extends Node3D
## Un corps humain animé par de vrais mouvements captés (mocap.cs.cmu.edu), mélangés selon la vitesse.
const CAP := {Hips = "pelvis", LowerBack = "spine_01", Spine = "spine_02", Spine1 = "spine_03", Neck1 = "neck_01", Head = "head", LeftShoulder = "clavicle_l", LeftArm = "upperarm_l", LeftForeArm = "lowerarm_l", LeftHand = "hand_l", RightShoulder = "clavicle_r", RightArm = "upperarm_r", RightForeArm = "lowerarm_r", RightHand = "hand_r", LeftUpLeg = "thigh_l", LeftLeg = "calf_l", LeftFoot = "foot_l", LeftToeBase = "ball_l", RightUpLeg = "thigh_r", RightLeg = "calf_r", RightFoot = "foot_r", RightToeBase = "ball_r"}
const SUITE := {pelvis = "spine_01", spine_01 = "spine_02", spine_02 = "spine_03", spine_03 = "neck_01", neck_01 = "head", clavicle_l = "upperarm_l", upperarm_l = "lowerarm_l", lowerarm_l = "hand_l", hand_l = "middle_01_l", clavicle_r = "upperarm_r", upperarm_r = "lowerarm_r", lowerarm_r = "hand_r", hand_r = "middle_01_r", thigh_l = "calf_l", calf_l = "foot_l", foot_l = "ball_l", thigh_r = "calf_r", calf_r = "foot_r", foot_r = "ball_r"}
static var C := {}; static var J: Array; static var REP: Dictionary; static var REF := 0.
static func charger() -> void:
	if C.size(): return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://carte/mocap.json")); J = d.j; REP = d.repos
	for k in d:
		if k in ["j", "repos"]: continue
		var q := Marshalls.base64_to_raw(d[k].q); var r := Marshalls.base64_to_raw(d[k].r); var n := int(d[k].n); var Q: Array[Quaternion] = []; var R := PackedVector3Array()
		for i in n * J.size(): Q.append(Quaternion(q.decode_s16(i * 8), q.decode_s16(i * 8 + 2), q.decode_s16(i * 8 + 4), q.decode_s16(i * 8 + 6)).normalized())
		for i in n: R.append(Vector3(r.decode_s16(i * 6), r.decode_s16(i * 6 + 2), r.decode_s16(i * 6 + 4)) / 8192.)
		C[k] = {n = n, v = float(d[k].v), boucle = bool(int(d[k].boucle)), d = n / 30., q = Q, r = R, dep = 0.}
	var g := J.find("LeftUpLeg"); var dr := J.find("RightUpLeg") # phase commune : pied gauche au plus loin devant
	for k in ["furtif", "neige", "marche", "trot", "course", "boite", "raide"]:
		var c: Dictionary = C[k]; var m := -9.
		for i in c.n: var e: float = (c.q[i * J.size() + g] * Vector3.DOWN).z - (c.q[i * J.size() + dr] * Vector3.DOWN).z; if e > m: m = e; c.dep = i / float(c.n)
	for v in C.attente.r: REF += v.y / C.attente.n
var exterieur := preload("res://scripts/mouvement_exterieur.gd").new()
var interne := false
var epaisseur := 0.
var sk: Skeleton3D; var modele: Node3D
var ordre := []       # [os, parent, source, rotation de calage]
var rep := []         # transformations de repos locales
var id := {}
var q: Array[Quaternion] = []; var p := PackedVector3Array()   # pose courante dans le repère du squelette
var jambe := 1.; var ph := randf(); var vis := 0.; var t := randf() * 9.; var gestes := []
var pose_q: Array[Quaternion] = []; var pose_r := Vector3.ZERO
var pieds := [Vector3.ZERO, Vector3.ZERO]
func _init(teinte := Color.WHITE, brassard := Color(0, 0, 0, 0), variante := 0) -> void:
	charger()
	# Les quatre modèles partagent les mêmes 53 os, noms et poses de repos.
	modele = Outils.modele("trappeur_%d" % (posmod(variante, 4) + 1))
	add_child(modele)
	sk = modele.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count(): id[sk.get_bone_name(i)] = i; rep.append(sk.get_bone_rest(i)); q.append(Quaternion.IDENTITY)
	p.resize(sk.get_bone_count()); var inv := {}; for k in CAP: inv[CAP[k]] = k
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i); var g := sk.get_bone_global_rest(i); var s: int = J.find(inv[n]) if inv.has(n) else -1; var k := Quaternion.IDENTITY
		if s >= 0:
			var r := g.basis.get_rotation_quaternion(); k = r
			if SUITE.has(n): var d := (sk.get_bone_global_rest(id_de(SUITE[n])).origin - g.origin).normalized(); var a: Array = REP[inv[n]]; var v := Vector3(a[0], a[1], a[2]).normalized(); if not ("spine" in n or "pelvis" in n or "neck" in n or "clavicle" in n): k = Quaternion(d, v) * r
		ordre.append([i, sk.get_bone_parent(i), s, k])
	jambe = rest("thigh_l").distance_to(rest("calf_l")) + rest("calf_l").distance_to(rest("foot_l")); pose_q.resize(J.size())
	for m in Outils.mailles(modele): for i in m.mesh.get_surface_count():
		var b := m.mesh.surface_get_material(i) as BaseMaterial3D; if not b: continue
		b = b.duplicate(); var n := b.resource_name
		if "Carreau" in n: b.albedo_color = teinte
		elif "Mains" in n or "Ongle" in n: b.albedo_texture = load("res://tex/laine.jpg"); b.albedo_color = Color(.42, .36, .30); b.uv1_scale = Vector3(4, 4, 4)
		# Conserver la brillance de la cornée et les couleurs des fils de laine.
		if not n.begins_with("BV_"): b.roughness = maxf(b.roughness, .75)
		m.set_surface_override_material(i, b)
	if brassard.a > 0.: var a := BoneAttachment3D.new(); a.bone_name = "upperarm_l"; sk.add_child(a); var z := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .074; c.bottom_radius = .078; c.height = .08; z.mesh = c; z.material_override = Outils.pbr("", 1, brassard, .7); z.position.y = .16; a.add_child(z)
func id_de(n: String) -> int: return sk.find_bone(n)
func rest(n: String) -> Vector3: return sk.get_bone_global_rest(id_de(n)).origin
func lire(c: Dictionary, x: float, k: float) -> void: # mélange la capture dans la pose, avec le poids k
	var f: float = fposmod(x, 1.) * float(c.n) if c.boucle else clampf(x * 30., 0., c.n - 1.001); var i := int(f); var u := f - i; var j: int = (i + 1) % int(c.n) if c.boucle else mini(i + 1, c.n - 1); var N := J.size(); var Q: Array[Quaternion] = c.q
	for b in N: var a := Q[i * N + b].slerp(Q[j * N + b], u); pose_q[b] = a if k >= 1. else pose_q[b].slerp(a, k)
	var r: Vector3 = c.r[i].lerp(c.r[j], u); pose_r = r if k >= 1. else pose_r.lerp(r, k)
func geste(nom: String, vit := 1., haut := false) -> void: gestes = gestes.filter(func(g): return g.nom != nom); gestes.append({nom = nom, c = C[nom], t = 0., vit = vit, haut = haut, k = 0., vu = true})
## v : vitesse au sol, signée. humeur : "", "furtif", "boite", "froid".
func poser(v: float, dt: float, humeur := "", tete := 0., buste := 0., resoudre_appuis := true) -> void:
	vis = lerpf(vis,v,minf(1.,dt*9.) if interne else 1.-exp(-dt*11.)); t += dt; var s := absf(vis); var noms: Array = ["attente", "furtif", "neige", "marche", "trot", "course"] if humeur == "furtif" else ["attente", "boite"] if humeur == "boite" else ["attente", "neige", "marche", "trot", "course"]
	var vi := noms.map(func(n): return C[n].v * jambe); vi[0] = 0.; var i := 0
	while i < noms.size() - 2 and s > vi[i + 1]: i += 1
	var k := clampf((s - vi[i]) / (vi[i + 1] - vi[i]), 0., 1.); var a: Dictionary = C[noms[i]]; var b: Dictionary = C[noms[i + 1]]; var fa: float = a.v * jambe * a.d; var fb: float = b.v * jambe * b.d; ph += vis * dt / (lerpf(fa, fb, k) if i else fb * (.55 + .45 * k))
	var at: Dictionary = C["froid" if interne and humeur == "froid" else "attente"]
	if i == 0: lire(at, t / at.d, 1.); if k > .01: lire(b, ph + b.dep, k * k * (3. - 2. * k))
	if i > 0: lire(a, ph + a.dep, 1.); lire(b, ph + b.dep, k)
	for g in gestes: g.t += dt * g.vit; g.k = clampf(g.k + (dt * 5. if g.t < g.c.d - .3 else -dt * 4.), 0., 1.); lire(g.c, g.t, g.k * g.k * (3. - 2. * g.k)); if g.nom != "chute": pose_r.x *= 1. - g.k; pose_r.z *= 1. - g.k
	gestes = gestes.filter(func(g): return g.t < g.c.d)
	if not interne:
		exterieur.preparer(self,dt,humeur,epaisseur)
		if gestes.is_empty():
			exterieur.inertie(self,dt)
			exterieur._style(self,dt)
	fk(tete, buste)
	if not interne and resoudre_appuis: exterieur.appuis(self)
func fk(tete := 0., buste := 0.) -> void:
	for o in ordre:
		var i: int = o[0]; var pa: int = o[1]; var l: Transform3D = rep[i]; var pq := q[pa] if pa >= 0 else Quaternion.IDENTITY; p[i] = (p[pa] if pa >= 0 else Vector3.ZERO) + pq * l.origin; q[i] = pose_q[o[2]] * o[3] if o[2] >= 0 else pq * l.basis.get_rotation_quaternion() * doigt(i)
		if i == id.pelvis: p[i] += Vector3(pose_r.x, pose_r.y - REF, pose_r.z) * jambe
		if buste != 0. and sk.get_bone_name(i) in ["spine_01", "spine_02", "spine_03"]: q[i] = Quaternion(Vector3.RIGHT, buste * [.33, .66, 1.][["spine_01", "spine_02", "spine_03"].find(sk.get_bone_name(i))]) * q[i]
		if i == id.head: q[i] = Quaternion(Vector3.RIGHT, tete) * q[i]
func refaire(i0: int) -> void: # recalcule la descendance d'un os déjà orienté
	for o in ordre:
		var i: int = o[0]; var pa: int = o[1]
		if pa < 0: continue
		if pa == i0 or _suite.has(pa): p[i] = p[pa] + q[pa] * rep[i].origin; if _suite.has(pa) or pa == i0: q[i] = (q[pa] * (sk_rel[i] as Quaternion)).normalized(); _suite[i] = true
	_suite.clear()
var poings := {l = 0., r = 0.}; var _dg := {}
func doigt(i: int) -> Quaternion:
	if not _dg.has(i):
		var n := sk.get_bone_name(i); var m := 0.; for d in ["index", "middle", "ring", "pinky"]: if n.begins_with(d): m = [.95, 1.35, .8][int(n.substr(d.length() + 2, 1)) - 1]
		if n.begins_with("thumb"): m = [.25, .45, .45][int(n.substr(7, 1)) - 1]
		_dg[i] = [n.right(1), m]
	var g: Array = _dg[i]; return Quaternion(Vector3.RIGHT, g[1] * poings[g[0]]) if g[1] > 0. else Quaternion.IDENTITY
var _suite := {}; var sk_rel := {}
func figer() -> void: for o in ordre: sk_rel[o[0]] = (q[o[1]].inverse() * q[o[0]]) if o[1] >= 0 else q[o[0]]
func tourner(n: String, r: Quaternion) -> void: var i: int = id[n]; q[i] = (r * q[i]).normalized(); refaire(i)
## Deux os vers une cible (repère du squelette), coude ou genou vers le pôle.
func deux_os(h: String, c: String, m: String, cible: Vector3, pole: Vector3) -> void:
	figer(); var S := p[id[h]]; var l1 := S.distance_to(p[id[c]]); var l2 := p[id[c]].distance_to(p[id[m]]); var D := cible - S; var d := clampf(D.length(), .1, l1 + l2 - .004); D = D.normalized(); var ax := D.cross(pole).normalized(); if ax.length() < .5: return
	var an := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2. * l1 * d), -1., 1.)); var E := S + D.rotated(ax, an) * l1; tourner(h, Quaternion((p[id[c]] - S).normalized(), (E - S).normalized())); figer(); var V := S + D * d; tourner(c, Quaternion((p[id[m]] - p[id[c]]).normalized(), (V - p[id[c]]).normalized()))
func saisir(n: String, cible: Vector3, axe: Vector3, doigts: Vector3) -> void: # la main empoigne un manche orienté selon axe
	var cote := Vector3.LEFT if n == "r" else Vector3.RIGHT; deux_os("upperarm_" + n, "lowerarm_" + n, "hand_" + n, cible, (Vector3.DOWN + cote * .55).normalized()); figer(); var m := p[id["hand_" + n]]; tourner("hand_" + n, Quaternion((p[id["middle_01_" + n]] - m).normalized(), doigts.normalized())); figer()
	var w := doigts.normalized(); var tr := p[id["index_01_" + n]] - p[id["pinky_01_" + n]]; tr = (tr - w * tr.dot(w)).normalized(); var vo := (axe - w * axe.dot(w)).normalized(); if tr.length() > .5 and vo.length() > .5: tourner("hand_" + n, Quaternion(tr, vo))
## La tige de la botte suit le mollet : au-delà d'un certain pli, c'est le talon qui se lève.
var chevilles := true
var _tige := {}
func _bottes() -> void:
	for n in ["l", "r"]:
		var f: int = id["foot_" + n]
		var c: int = id["calf_" + n]
		if not _tige.has(n):
			var g := sk.get_bone_global_rest(f)
			_tige[n] = g.basis.get_rotation_quaternion().inverse() * (g.origin - sk.get_bone_global_rest(c).origin).normalized()
		var mollet := (p[f] - p[c]).normalized()
		var tige: Vector3 = q[f] * (_tige[n] as Vector3)
		var a := tige.angle_to(mollet)
		if a < .34: continue
		figer()
		tourner("foot_" + n, Quaternion(tige.cross(mollet).normalized(), (a - .34) * .92))
func ecrire() -> void:
	if chevilles: _bottes()
	for o in ordre: var i: int = o[0]; var pa: int = o[1]; sk.set_bone_pose_rotation(i, (q[pa].inverse() if pa >= 0 else Quaternion.IDENTITY) * q[i])
	sk.set_bone_pose_position(id.pelvis, q[ordre[id.pelvis][1]].inverse() * (p[id.pelvis] - p[ordre[id.pelvis][1]]))
	pieds = [os_monde("ball_l"), os_monde("ball_r")]
func os_monde(n: String) -> Vector3: return sk.global_transform * p[id[n]]
## Pose les semelles sur le terrain ; le bassin descend si une jambe doit aller plus bas.
func terrain(sol: Callable) -> void:
	var base := global_position.y; var h := []; var bas := 0.
	for n in ["l", "r"]: var f := os_monde("foot_" + n); var d := clampf(sol.call(f.x, f.z) - base, -.35, .40); h.append(d); bas = minf(bas, d)
	for i in range(id.pelvis,p.size()): p[i].y += bas
	for k in 2: if absf(h[k] - bas) > .012: var n: String = ["l", "r"][k]; var r := q[id["foot_" + n]]; deux_os("thigh_" + n, "calf_" + n, "foot_" + n, p[id["foot_" + n]] + Vector3(0, h[k] - bas, 0), Vector3.BACK); figer(); tourner("foot_" + n, r * q[id["foot_" + n]].inverse())
# ---------- Ce qu'on peut perdre
var _moignon: MeshInstance3D
var _bandage: MeshInstance3D
var sans := false
static var _chair: ShaderMaterial
static func chair() -> ShaderMaterial:
	if not _chair:
		_chair = ShaderMaterial.new()
		_chair.shader = load("res://ombres/chair.gdshader")
	return _chair
func _plaie(r: float) -> MeshInstance3D: # chair sombre, os au milieu
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 1.3
	s.radial_segments = 20
	s.rings = 10
	m.mesh = s
	m.material_override = chair()
	return m
static var _reste := {}      # par variante : le visage, les mains, le bonnet, sans les anciens habits
static var _tenue: Node3D
var tenue := {}
## Doudoune, surpantalon, chaussures, sac. Mêmes os, même pose de repos.
func habiller(veste: Color, bas_: Color, sac_: Color, avec_sac := true, seul := true) -> void:
	if not _tenue: _tenue = Outils.modele("tenue")
	var m: MeshInstance3D = Outils.mailles(modele)[0]
	if seul:
		if not _reste.has(m.mesh):
			var n := ArrayMesh.new()
			for s in m.mesh.get_surface_count():
				var nom := m.mesh.surface_get_material(s).resource_name
				if not (nom.begins_with("BV_") or "Mains" in nom or "Ongle" in nom): continue
				var a := m.mesh.surface_get_arrays(s)
				n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size() == 8 else 0)
				n.surface_set_material(n.get_surface_count() - 1, m.mesh.surface_get_material(s))
			_reste[m.mesh] = n
		var avant := {}
		for s in m.mesh.get_surface_count(): avant[m.mesh.surface_get_material(s).resource_name] = m.get_surface_override_material(s)
		m.mesh = _reste[m.mesh]
		for s in m.mesh.get_surface_count(): m.set_surface_override_material(s, avant[m.mesh.surface_get_material(s).resource_name])
	var i := 0
	for nom in ["veste", "pantalon", "bottes", "sac"]:
		if nom == "sac" and not avec_sac: continue
		var src: MeshInstance3D
		for x in Outils.mailles(_tenue): if str(x.name) == nom: src = x
		var o := MeshInstance3D.new()
		o.name = "Tenue_" + nom
		o.mesh = src.mesh
		o.skin = src.skin
		var s := ShaderMaterial.new()
		s.shader = load("res://ombres/tenue.gdshader")
		var c: Color = [veste, bas_, Color(.085, .062, .044), sac_][["veste", "pantalon", "bottes", "sac"].find(nom)]
		s.set_shader_parameter("teinte", Vector3(c.r, c.g, c.b))
		if nom == "sac": s.set_shader_parameter("teinte2", Vector3(veste.r, veste.g, veste.b) * .5)
		s.set_shader_parameter("genre", ["veste", "pantalon", "bottes", "sac"].find(nom))
		o.material_override = s
		sk.add_child(o)
		o.skeleton = o.get_path_to(sk)
		tenue[nom] = o
		i += 1

func couper(c: String) -> RigidBody3D: # l'avant-bras quitte le corps et devient un objet
	var os: int = id["lowerarm_" + c]
	var garde := {os: true}
	for i in sk.get_bone_count(): if garde.has(sk.get_bone_parent(i)): garde[i] = true
	var inv := sk.get_bone_global_rest(os).affine_inverse()
	var n := _extraire(garde, inv)
	var objet := RigidBody3D.new()
	objet.mass = 3.
	objet.collision_layer = 8
	objet.collision_mask = 1
	objet.freeze = true
	objet.continuous_cd = true
	objet.linear_damp = .4
	objet.angular_damp = 2.
	var main := inv * sk.get_bone_global_rest(id["hand_" + c]).origin
	var vue := MeshInstance3D.new()
	vue.mesh = n
	objet.add_child(vue)
	vue.basis = Basis(Quaternion(main.normalized(), Vector3.UP))
	vue.position = -(vue.basis * main) * .6
	var bout_ := _plaie(.050)
	bout_.position = vue.position
	objet.add_child(bout_)
	var forme := CollisionShape3D.new()
	var k := CapsuleShape3D.new()
	k.radius = .055
	k.height = .46
	forme.shape = k
	objet.add_child(forme)
	sk.set_bone_pose_scale(os, Vector3.ONE * .001)
	if not is_instance_valid(_moignon):
		var a := BoneAttachment3D.new()
		a.bone_name = "upperarm_" + c
		sk.add_child(a)
		_moignon = _plaie(.064)
		a.add_child(_moignon)
		_moignon.position = sk.get_bone_rest(os).origin * .97
	_moignon.material_override = chair()
	bander(false)
	return objet
func moignon() -> Vector3: return _moignon.global_position if is_instance_valid(_moignon) else global_position + Vector3.UP
func bander(oui: bool) -> void:
	if is_instance_valid(_bandage): _bandage.queue_free()
	_bandage = null
	if not oui or not is_instance_valid(_moignon): return
	_bandage = MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = .074
	c.height = .21
	_bandage.mesh = c
	_bandage.material_override = Outils.pbr("laine", 3., Color(.62, .55, .48), .95)
	_moignon.add_child(_bandage)
	var axe := _moignon.position.normalized()
	_bandage.basis = Basis(Quaternion(Vector3.UP, axe))
	_bandage.position = axe * -.05
func recoudre(c: String) -> void: # il reste un manchon de gaze autour du coude
	sk.set_bone_pose_scale(id["lowerarm_" + c], Vector3.ONE)
	bander(true)
func montrer_tete(oui: bool) -> void:
	if not sans: sk.set_bone_pose_scale(id.neck_01, Vector3.ONE * (1. if oui else .001))
func sans_tete() -> void:
	sans = true
	sk.set_bone_pose_scale(id.head, Vector3.ONE * .001)
	var a := BoneAttachment3D.new()
	a.bone_name = "neck_01"
	sk.add_child(a)
	var cou := _plaie(.068)
	a.add_child(cou)
	cou.position = sk.get_bone_rest(id.head).origin * .85
func _extraire(garde: Dictionary, inv: Transform3D) -> ArrayMesh: # la partie du corps portée par ces os, détachée
	var n := ArrayMesh.new()
	for m: MeshInstance3D in Outils.mailles(modele):
		if not m.skin or _vues.size() and m == _vues[1]: continue
		var liens := {}
		for i in m.skin.get_bind_count(): liens[i] = sk.find_bone(m.skin.get_bind_name(i)) if m.skin.get_bind_name(i) != "" else m.skin.get_bind_bone(i)
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			if a[Mesh.ARRAY_BONES] == null: continue
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var bo = a[Mesh.ARRAY_BONES]
			var w = a[Mesh.ARRAY_WEIGHTS]
			var nb: int = bo.size() / v.size()
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var dedans := PackedByteArray()
			dedans.resize(v.size())
			for i in v.size():
				var g := 0.
				var fort := 0
				for e in nb:
					if garde.has(liens[int(bo[i * nb + e])]): g += w[i * nb + e]
					if w[i * nb + e] > w[i * nb + fort]: fort = e
				if g <= .5: continue
				dedans[i] = 1
				var lien := int(bo[i * nb + fort])
				var x: Transform3D = inv * sk.get_bone_global_rest(liens[lien]) * m.skin.get_bind_pose(lien)
				v[i] = x * v[i]
				no[i] = (x.basis * no[i]).normalized()
			var l := PackedInt32Array()
			for i in range(0, ix.size(), 3): if dedans[ix[i]] and dedans[ix[i + 1]] and dedans[ix[i + 2]]: l.append_array([ix[i], ix[i + 1], ix[i + 2]])
			if l.is_empty(): continue
			var b := []
			b.resize(Mesh.ARRAY_MAX)
			b[Mesh.ARRAY_VERTEX] = v
			b[Mesh.ARRAY_NORMAL] = no
			b[Mesh.ARRAY_TEX_UV] = a[Mesh.ARRAY_TEX_UV]
			b[Mesh.ARRAY_TEX_UV2] = a[Mesh.ARRAY_TEX_UV2]
			b[Mesh.ARRAY_COLOR] = a[Mesh.ARRAY_COLOR]
			b[Mesh.ARRAY_INDEX] = l
			n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
			var mat: Material = m.material_override if m.material_override else m.get_surface_override_material(s)
			n.surface_set_material(n.get_surface_count() - 1, mat if mat else m.mesh.surface_get_material(s))
	return n
func trancher() -> RigidBody3D: # tout ce qui est sous la ceinture
	var garde := {id.pelvis: true}
	for i in sk.get_bone_count(): if garde.has(sk.get_bone_parent(i)) and not "spine" in sk.get_bone_name(i): garde[i] = true
	var a := sk.get_bone_global_rest(id.pelvis)
	var r := RigidBody3D.new()
	r.mass = 24.
	r.collision_layer = 8
	r.collision_mask = 1
	r.freeze = true
	r.linear_damp = .3
	r.angular_damp = 1.6
	var vue := MeshInstance3D.new()
	vue.mesh = _extraire(garde, Transform3D(Basis(), a.origin).affine_inverse())
	vue.position.y = .42
	r.add_child(vue)
	var pl := _plaie(.125)
	pl.position = Vector3(0, .50, 0)
	r.add_child(pl)
	for k in 2:
		var c := CollisionShape3D.new()
		var s := CapsuleShape3D.new()
		s.radius = .085
		s.height = .95
		c.shape = s
		c.position = Vector3(.10 - .20 * k, 0, 0)
		r.add_child(c)
	for n in ["thigh_l", "thigh_r"]: sk.set_bone_pose_scale(id[n], Vector3.ONE * .001)
	for n in ["pantalon", "bottes"]: if tenue.has(n): tenue[n].visible = false
	var b := BoneAttachment3D.new()
	b.bone_name = "spine_01"
	sk.add_child(b)
	var haut := _plaie(.135)
	b.add_child(haut)
	haut.position.y = -.10
	for k in 5: # ce qui pend
		var l := _plaie(.022 + .012 * randf())
		b.add_child(l)
		l.scale = Vector3(1., 3.2 + randf() * 3., 1.)
		l.position = Vector3(randf_range(-.08, .08), -.20 - randf() * .10, randf_range(-.06, .06))
	return r
var _vues := []
## Le joueur local redevient entier quand on le filme de l'extérieur.
func vue_complete(oui: bool) -> void:
	if _vues.is_empty(): return
	_vues[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if oui else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_vues[1].visible = not oui
	_vues[2].visible = not oui
	for n in ["veste", "sac"]: if tenue.has(n): tenue[n].cast_shadow = _vues[0].cast_shadow
## Vue subjective : on ne garde que bassin et jambes, le reste n'existe qu'en ombre.
func premiere_personne() -> void:
	interne = true
	var m: MeshInstance3D = Outils.mailles(modele)[0]; var bas := ArrayMesh.new(); var garde := {}; var sk2 := m.skin
	for b in sk2.get_bind_count(): var n := sk2.get_bind_name(b); if n == "": n = sk.get_bone_name(sk2.get_bind_bone(b))
	for b in sk2.get_bind_count(): var n := String(sk2.get_bind_name(b)); n = n if n != "" else sk.get_bone_name(sk2.get_bind_bone(b)); garde[b] = "pelvis" in n or "thigh" in n or "calf" in n or "foot" in n or "ball" in n or n == "spine_01"
	for s in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(s); var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var bo = a[Mesh.ARRAY_BONES]; var w = a[Mesh.ARRAY_WEIGHTS]; var nb: int = bo.size() / a[Mesh.ARRAY_VERTEX].size(); var l := PackedInt32Array()
		for i in range(0, ix.size(), 3):
			var ok := true
			for j in 3: var g := 0.; var v := ix[i + j]; for e in nb: g += w[v * nb + e] if garde[bo[v * nb + e]] else 0.
			for j in 3: var g := 0.; for e in nb: g += w[ix[i + j] * nb + e] if garde[bo[ix[i + j] * nb + e]] else 0.; ok = ok and g > .55
			if ok: l.append_array([ix[i], ix[i + 1], ix[i + 2]])
		if l.is_empty(): continue
		a[Mesh.ARRAY_INDEX] = l; bas.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if nb == 8 else 0); bas.surface_set_material(bas.get_surface_count() - 1, m.get_surface_override_material(s))
	var col := BoneAttachment3D.new(); col.bone_name = "spine_02"; sk.add_child(col); var ec := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = .172; sp.height = .22; ec.mesh = sp; ec.scale = Vector3(1., 1., .74); ec.position = Vector3(0, -.02, 0);
	for s in m.mesh.get_surface_count():
		if "Carreau" in m.mesh.surface_get_material(s).resource_name: ec.material_override = m.get_surface_override_material(s)
	
	for n in ["veste", "sac"]: if tenue.has(n): tenue[n].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if tenue.size(): ec.visible = false; ec.scale *= .001
	ec.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; col.add_child(ec)
	var o := MeshInstance3D.new(); o.mesh = bas; o.skin = m.skin; m.get_parent().add_child(o); o.skeleton = o.get_path_to(sk); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; _vues = [m, o, ec]
