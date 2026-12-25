class_name Monde
extends Node3D
## La carte : relief IGN, forêt, ruisseau, sous-bois. Tout est lu dans res://carte.
const T := 420
const N := T * 2 + 1
var couvert_sol := PackedByteArray()
var falaises
var pierriers
var chablis
var detour := preload("res://scripts/detour.gd").new()
var gradient := PackedFloat32Array()
var absents := {}
var coupes := {}
var silhouettes := {}
func abattre(i: int, lot: int) -> void:
	var l: Array = silhouettes[i]
	var multi_loin: MultiMesh = l[0]
	var t := multi_loin.get_instance_transform(l[1])
	coupes[i] = {t=t,lot=lot}
	t.origin.y -= 500.
	multi_loin.set_instance_transform(l[1],t)
	dernier = Vector3(1e9,0,0)

func retendre() -> void:
	for i in coupes:
		var l: Array = silhouettes[i]
		l[0].set_instance_transform(l[1],coupes[i].t)
	coupes.clear()
	dernier = Vector3(1e9,0,0)

const PRES := 24.0    # arbres complets
const MOYEN := 72.0   # arbres allégés ; au-delà, silhouettes
var c := {}
var H := PackedFloat32Array()
var V := PackedFloat32Array()   # distance à la route, sentier, berge, couvert
var A := PackedFloat32Array()   # x, y, z, échelle, angle, espèce
var cases := {}                 # arbres par case de 8 m
var mailles := []               # [espèce][niveau] -> ArrayMesh
var om := [[], []]
var mm := [[], []]              # multimaillages proches et moyens
var m_sol: ShaderMaterial
var proche: MeshInstance3D
var dernier := Vector3(1e9, 0, 0)
var tableaux := []

func lire(f: String) -> PackedByteArray: return FileAccess.get_file_as_bytes("res://carte/" + f)
static func tx(n: String) -> Texture2D: return load("res://tex/" + n + ".jpg")

func sol(x: float, z: float) -> float:
	if x > 500. and Grottes.moi: return Grottes.moi.sol(x, z)
	var u := clampf(x * 2. + T, 0, N - 1.001); var v := clampf(z * 2. + T, 0, N - 1.001); var i := int(u); var j := int(v); var a := u - i; var b := v - j; var k := j * N + i
	return lerpf(lerpf(H[k], H[k + 1], a), lerpf(H[k + N], H[k + N + 1], a), b)
func voie(x: float, z: float) -> Vector4:
	var k := (clampi(roundi(z * 2. + T), 0, N - 1) * N + clampi(roundi(x * 2. + T), 0, N - 1)) * 4
	return Vector4(V[k], V[k + 1], V[k + 2], V[k + 3])
func pente(x: float, z: float) -> float: return Vector2(sol(x + 1, z) - sol(x - 1, z), sol(x, z + 1) - sol(x, z - 1)).length() * .5
## Même manteau neigeux pour le déplacement, les traces et le sol à l'écran.
func neige(x: float, z: float) -> float:
	if x > 500.: return 0.
	var i := clampi(roundi(x * 4.) + 840, 0, 1680)
	var j := clampi(roundi(z * 4.) + 840, 0, 1680)
	return couvert_sol[(j * 1681 + i) * 4] / 510.
## Contrôle en mètres. Même test pour le choix du cap et chaque sous-pas réel des animaux.
func interdit(x: float, z: float, marge: float) -> bool:
	if x > 500. and Grottes.moi: return Grottes.moi.bloque(x, z, marge)
	if maxf(absf(x), absf(z)) > 205.: return true
	var i := 2 * (roundi(2.*z+420.) * N + roundi(2.*x+420.))
	if gradient[i]*gradient[i] + gradient[i+1]*gradient[i+1] > 1.02: return true
	return falaises.bloque(x,z,marge) or chablis.bloque(x,z,marge)

func passage(a: Vector3, b: Vector3, marge: float, marche := .43) -> bool:
	var n := maxi(1, ceili(Vector2(b.x-a.x,b.z-a.z).length()/.38))
	var h := sol(a.x,a.z)
	for i in range(1,n+1):
		var p := a.lerp(b, i/float(n))
		if interdit(p.x,p.z,marge): return false
		var y := sol(p.x,p.z)
		if absf(y-h) > marche: return false
		h = y
	return true

var mat_eau: ShaderMaterial
func eau(x: float, z: float) -> float: # hauteur de l'eau si on est dedans, sinon -1e9
	if x > 500. and Grottes.moi: return Grottes.moi.eau(x, z)
	if absf(x+119.)<3. and absf(z-45.)<2.2 and sol(x,z)<117.84: return 117.84
	if voie(x, z).z > .15: return -1e9
	var m := 1e9; var y := -1e9
	for q in c.ruisseau: var d := Vector2(q[0] - x, q[1] - z).length_squared(); if d < m: m = d; y = q[2]
	return y if m < 9. else -1e9

func _ready() -> void:
	c = JSON.parse_string(lire("carte.json").get_string_from_utf8()); H = lire("sol.bin").to_float32_array(); V = lire("voie.bin").to_float32_array(); A = lire("arbres.bin").to_float32_array()
	couvert_sol = lire("litiere.bin")
	gradient = lire("pente.bin").to_float32_array()
	preload("res://scripts/emprises.gd").installer(self)
	Grottes.creuser(self)
	preload("res://scripts/eaux.gd").creuser(self)
	terrain()
	lointain()
	preload("res://scripts/lisiere_vallee.gd").installer(self)
	falaises = preload("res://scripts/falaises.gd").new()
	add_child(falaises)
	falaises.installer(self, null)
	foret()
	ruisseau()

func terrain() -> void:
	var ih := ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RF, H.to_byte_array())); var iv := ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RGBAF, V.to_byte_array()))
	m_sol = ShaderMaterial.new(); m_sol.shader = load("res://ombres/sol.gdshader")
	var p := {grille = float(N), litiere = ImageTexture.create_from_image(Image.create_from_data(1681, 1681, false, Image.FORMAT_RGBA8, couvert_sol)), t_aiguilles = tx("aiguilles"), n_aiguilles = tx("aiguilles_n"), pentes = ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RGF, gradient.to_byte_array())), hauteur = ih, voie = iv, t_mousse = tx("mousse"), n_mousse = tx("mousse_n"), t_gravier = tx("gravier"), n_gravier = tx("gravier_n"), t_roche = tx("roche"), n_roche = tx("roche_n"), t_eboulis = tx("eboulis"), n_eboulis = tx("eboulis_n"), poudreuse = load("res://tex/poudreuse.png"), paquets = load("res://tex/paquets.png"), bord = load("res://tex/bord.png"), congere = load("res://tex/congere.png"), croute = load("res://tex/croute.png"), grains = load("res://tex/grains.png"), etincelles = load("res://tex/etincelles.png")}
	for k in p: m_sol.set_shader_parameter(k, p[k])
	var pl := PlaneMesh.new(); pl.size = Vector2(30, 30); pl.subdivide_width = 59; pl.subdivide_depth = 59
	var gros := PlaneMesh.new(); gros.size = Vector2(30, 30); gros.subdivide_width = 29; gros.subdivide_depth = 29
	for i in 14: for j in 14:
		var o := MeshInstance3D.new(); o.mesh = pl; o.material_override = m_sol; o.layers = 2; o.position = Vector3(i * 30 - 195, 0, j * 30 - 195); var a := 1e9; var b := -1e9
		for q in range(0, 61, 2): for r in range(0, 61, 2): var h := H[(j * 60 + r) * N + i * 60 + q]; a = minf(a, h); b = maxf(b, h)
		o.custom_aabb = AABB(Vector3(-15, a - 2, -15), Vector3(30, b - a + 4, 30)); add_child(o)
		# Au loin, une maille d'un mètre suffit et ne porte plus d'ombre.
		var l := o.duplicate(); l.mesh = gros; l.custom_aabb = o.custom_aabb; l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(l)
		o.visibility_range_end = 78.; l.visibility_range_begin = 78.
	var m2: ShaderMaterial = m_sol.duplicate(); m2.set_shader_parameter("pres", true); var fin := PlaneMesh.new(); fin.size = Vector2(32, 32); fin.subdivide_width = 383; fin.subdivide_depth = 383
	proche = MeshInstance3D.new(); proche.mesh = fin; proche.material_override = m2; proche.custom_aabb = AABB(Vector3(-16, -200, -16), Vector3(32, 400, 32)); proche.layers = 2; proche.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(proche)
	var s := HeightMapShape3D.new(); s.map_width = N; s.map_depth = N; var relief := H.duplicate()
	# Échelle uniforme pour Jolt, altitude en demi-mètres dans la forme.
	for i in relief.size(): relief[i] *= 2.
	s.map_data = relief
	var cs := CollisionShape3D.new(); cs.shape = s; cs.scale = Vector3.ONE * .5; var b := StaticBody3D.new(); b.name = "Sol"; b.collision_layer = 1; b.add_child(cs); b.set_meta("matiere", "neige"); add_child(b)

func lointain() -> void:
	var d := lire("loin.bin").to_float32_array(); var R: int = int(c.anneaux[0]); var M: int = int(c.anneaux[1]); var P := PackedVector3Array(); var K := PackedColorArray(); var I := PackedInt32Array(); P.resize(R * M); K.resize(R * M)
	for i in R * M: P[i] = Vector3(d[i * 4], d[i * 4 + 1], d[i * 4 + 2]); K[i] = Color(d[i * 4 + 3], 0, 0)
	for r in R - 1: for q in M: var a := r * M + q; var b := r * M + (q + 1) % M; I.append_array([a, a + M, b, b, a + M, b + M])
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in P.size(): st.set_color(K[i]); st.add_vertex(P[i])
	for i in I: st.add_index(i)
	st.generate_normals(); var o := MeshInstance3D.new(); o.mesh = st.commit(); var ma := ShaderMaterial.new(); ma.shader = load("res://ombres/loin.gdshader"); o.material_override = ma; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)

static func brut(chemin: String, d: Array) -> ArrayMesh: # maille écrite par arbres.py
	var m := ArrayMesh.new()
	for s in d:
		if int(s.ni) == 0: continue
		var b := FileAccess.get_file_as_bytes(chemin + s.f); var n := int(s.nv); var a := []; a.resize(Mesh.ARRAY_MAX); var o := 0
		a[Mesh.ARRAY_VERTEX] = b.slice(0, n * 12).to_vector3_array(); o = n * 12; a[Mesh.ARRAY_NORMAL] = b.slice(o, o + n * 12).to_vector3_array(); o += n * 12; a[Mesh.ARRAY_TEX_UV] = b.slice(o, o + n * 8).to_vector2_array(); o += n * 8; a[Mesh.ARRAY_COLOR] = b.slice(o, o + n * 16).to_color_array(); o += n * 16; var ix := b.slice(o).to_int32_array(); ix.reverse(); a[Mesh.ARRAY_INDEX] = ix
		var st := SurfaceTool.new(); st.create_from_arrays(a); st.generate_tangents(); st.commit(m)
	return m

func foret() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arbres/arbres.json")); var sh: Shader = load("res://ombres/arbre.gdshader"); var br: Texture2D = load("res://arbres/branches.png"); var bn: Texture2D = load("res://arbres/branches_n.png"); var bor := [[-2., -1.], [PRES - 4, PRES], [MOYEN - 8, MOYEN]]; var fins := [[PRES - 4, PRES], [MOYEN - 8, MOYEN], [430., 470.]]
	for e in c.especes.size():
		var nom: String = c.especes[e]; mailles.append([]); var sec: bool = nom in ["bouleau", "chandelle"]
		for l in 3:
			var m := brut("res://arbres/", d[nom][l]); for s in m.get_surface_count():
				var q := ShaderMaterial.new(); q.shader = sh; var f := s == 1; for z in ["hauteur", "litiere", "grille"]: q.set_shader_parameter(z, m_sol.get_shader_parameter(z)); q.set_shader_parameter("bord", load("res://tex/bord.png")); q.set_shader_parameter("tex", br if f else tx("ecorce")); q.set_shader_parameter("nor", bn if f else tx("ecorce_n")); q.set_shader_parameter("feuille", f); q.set_shader_parameter("trans", .28); q.set_shader_parameter("debut", Vector2(bor[l][0], bor[l][1])); q.set_shader_parameter("fin", Vector2(fins[l][0], fins[l][1]))
				q.set_shader_parameter("teinte", Color(.80, .78, .74) if sec and not f else Color(.50, .47, .43) if not f else Color(1.05, .98, .92) if sec else Color(.74, .82, .66)); q.set_shader_parameter("neige", .30 if not f else .25 if sec else .78); m.surface_set_material(s, q)
			mailles[e].append(m)
	var cel := {}; var n: int = c.ntotal
	for i in n:
		var o := i * 6; var x := A[o]; var z := A[o + 2]; var e := int(A[o + 5]); var k := A[o + 3]; var b := Basis(Vector3.UP, A[o + 4]).scaled(Vector3(k, k, k)); var y := A[o + 1]; tableaux.append(PackedFloat32Array([b.x.x, b.y.x, b.z.x, x, b.x.y, b.y.y, b.z.y, y, b.x.z, b.y.z, b.z.z, z]))
		if absents.has(i) or (i < int(c.narbres) and falaises and falaises.bloque(x, z, .04)):
			absents[i] = true
			continue
		# Peu de grands lots : une case de 140 m, et 180 m sans les troncs pour l'horizon.
		var loin := maxf(absf(x), absf(z)) > 300.
		var q := Vector4i(floori(x / 180.), floori(z / 180.), [0, 1, 0, 1, 4, 4, 4, 7, 7][e], 1) if loin else Vector4i(floori(x / 140.), floori(z / 140.), e, 0)
		if not cel.has(q): cel[q] = PackedInt32Array()
		cel[q].append(i)
		if i < int(c.narbres): var g := Vector2i(floori(x / 8.), floori(z / 8.)); if not cases.has(g): cases[g] = PackedInt32Array()
		if i < int(c.narbres): cases[Vector2i(floori(x / 8.), floori(z / 8.))].append(i)
	var feuillages := {}
	for e in [0, 1, 4, 7]:
		var plein: ArrayMesh = mailles[e][2]
		var cime := ArrayMesh.new()
		cime.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, plein.surface_get_arrays(plein.get_surface_count() - 1))
		cime.surface_set_material(0, plein.surface_get_material(plein.get_surface_count() - 1))
		feuillages[e] = cime
	for q in cel: # silhouettes fixes
		var o := multi(feuillages[q.z] if q.w else mailles[q.z][2], cel[q].size()); var t := PackedFloat32Array(); for i in cel[q]: t.append_array(tableaux[i])
		o.multimesh.buffer = t; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if q.w == 0 and q.z in [4,5,6]:
			for idx in cel[q].size():
				var id: int = cel[q][idx]
				if id<int(c.narbres): silhouettes[id] = [o.multimesh,idx]
	for l in 2: for e in c.especes.size(): # ombres : des arbres simplifiés, invisibles eux-mêmes
		var m := brut("res://arbres/", d[c.especes[e]][l + 3]); var q := ShaderMaterial.new(); q.shader = load("res://ombres/ombre_arbre.gdshader"); for s in m.get_surface_count(): m.surface_set_material(s, q)
		var o := multi(m, [160, 700][l]); o.multimesh.visible_instance_count = 0; o.custom_aabb = AABB(Vector3(-2000, -500, -2000), Vector3(4000, 1500, 4000)); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; om[l].append(o)
	for l in 2: for e in c.especes.size(): var o := multi(mailles[e][l], [160, 700][l]); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.multimesh.visible_instance_count = 0; o.custom_aabb = AABB(Vector3(-2000, -500, -2000), Vector3(4000, 1500, 4000)); mm[l].append(o)
	# troncs solides autour du joueur seulement
	corps.name = "Troncs"; corps.collision_layer = 1; corps.set_meta("matiere", "bois"); add_child(corps)
	for i in 60: var s := CollisionShape3D.new(); s.shape = CylinderShape3D.new(); s.shape.height = 9.; s.disabled = true; corps.add_child(s)
var corps := StaticBody3D.new()
func multi(m: Mesh, n: int) -> MultiMeshInstance3D:
	var o := MultiMeshInstance3D.new(); o.multimesh = MultiMesh.new(); o.multimesh.transform_format = MultiMesh.TRANSFORM_3D; o.multimesh.mesh = m; o.multimesh.instance_count = n; o.layers = 2; add_child(o); return o
func rayon(i: int) -> float: var h: float = c.hauteurs[int(A[i * 6 + 5])]; return (.012 * h + .03) * A[i * 6 + 3] * 1.15

func suivre(p: Vector3) -> void:
	RenderingServer.global_shader_parameter_set("centre_joueur", p); var g := .125; proche.position = Vector3(snappedf(p.x, g), 0, snappedf(p.z, g)); proche.custom_aabb = AABB(Vector3(-16, p.y - 30, -16), Vector3(32, 60, 32))
	if Vector2(p.x - dernier.x, p.z - dernier.z).length() < 1.5: return
	dernier = p; if p.x > 500.: return
	var t := [[], []]; for l in 2: for e in c.especes.size(): t[l].append(PackedFloat32Array())
	var r := ceili(MOYEN / 8.) + 1; var ci := floori(p.x / 8.); var cj := floori(p.z / 8.); var pr := []
	for a in range(-r, r + 1): for b in range(-r, r + 1):
		if a * a + b * b > (r + 1) * (r + 1): continue
		for i in cases.get(Vector2i(ci + a, cj + b), []):
			if coupes.has(i): continue
			var dx := A[i * 6] - p.x; var dz := A[i * 6 + 2] - p.z; var d := dx * dx + dz * dz
			if d > (MOYEN + 3) * (MOYEN + 3): continue
			var e := int(A[i * 6 + 5]); if d < (PRES + 3) * (PRES + 3): t[0][e].append_array(tableaux[i])
			if d > (PRES - 7) * (PRES - 7): t[1][e].append_array(tableaux[i])
			if d < 90: pr.append(i)
	# Écrire le même lot pour les arbres et leurs ombres. Aucun aller-retour GPU.
	for l in 2:
		for e in c.especes.size():
			var visible_arbres: MultiMesh = mm[l][e].multimesh
			var ombres: MultiMesh = om[l][e].multimesh
			var tampon: PackedFloat32Array = t[l][e]
			var n := mini(tampon.size()/12,visible_arbres.instance_count)
			if n:
				tampon.resize(visible_arbres.instance_count*12)
				visible_arbres.buffer = tampon
				ombres.buffer = tampon
			visible_arbres.visible_instance_count = n
			ombres.visible_instance_count = n
	for k in corps.get_child_count():
		var s: CollisionShape3D = corps.get_child(k); s.disabled = k >= pr.size(); if k < pr.size(): var i: int = pr[k]; s.shape.radius = rayon(i); s.position = Vector3(A[i * 6], A[i * 6 + 1] + 4, A[i * 6 + 2])
func ruisseau() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var liste: Array = c.ruisseau
	var s := 0.
	const K := 14
	var rng := RandomNumberGenerator.new()
	rng.seed = 1924
	var modele := Outils.modele("namaqualand_boulder_06")
	var pierre: Mesh = Outils.mailles(modele)[0].mesh
	var mat := Outils.enneiger(pierre.surface_get_material(0),.38,false,Color(.48,.51,.51))
	var lit := StaticBody3D.new()
	lit.set_meta("matiere","pierre")
	add_child(lit)
	var forme := pierre.create_convex_shape(true,true)
	var embruns := 0.
	for i in liste.size():
		var q: Array = liste[i]
		var a: Array = liste[maxi(i-1,0)]
		var b: Array = liste[mini(i+1,liste.size()-1)]
		var d := Vector2(b[0]-a[0],b[1]-a[1])
		var pente_eau: float = (a[2]-b[2])/maxf(.01,d.length())
		d = d.normalized()
		if i: s += Vector3(q[0]-a[0],q[2]-a[2],q[1]-a[1]).length()
		var pied: bool = a[2]-q[2]>.69 and q[2]-b[2]<.69
		embruns = 1. if pied else embruns*.55
		var rapide := smoothstep(.24,1.02,pente_eau)
		for k in K+1:
			var u := k/float(K)*2.-1.
			var w: float = q[3]+.71
			var h: float = q[2]+(.065*sin(s*.93+u*7.3)+.042*cos(s*3.2-u*4.))*rapide
			st.set_color(Color(rapide,d.x*.5+.5,d.y*.5+.5,embruns))
			st.set_uv(Vector2(u,s))
			st.set_normal(Vector3(d.x*pente_eau,1.,d.y*pente_eau).normalized())
			st.add_vertex(Vector3(q[0]-d.y*u*w,h,q[1]+d.x*u*w))
		if i:
			for k in K:
				var e := (i-1)*(K+1)+k
				for v in [e,e+1,e+K+1,e+1,e+K+2,e+K+1]: st.add_index(v)
		if pied:
			var brume := Outils.fumee(self,Vector3(q[0],q[2]+.03,q[1]),.46,.63,18,Color(.74,.87,.94,.18))
			brume.visibility_range_end = 48.
			brume.process_material.gravity = Vector3(d.x,-.82,d.y)
			brume.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			brume.process_material.emission_box_extents = Vector3(.66,.09,.19)
			brume.rotation.y = atan2(d.x,d.y)
		if rapide > .32 or i%7 == 0:
			for cote in [-1,1]:
				if rapide > .32 and rng.randf()<.33: continue
				var u: float = (q[3] * rng.randf_range(.87,1.43)) * cote
				var x: float = q[0]-d.y*u
				var z: float = q[1]+d.x*u
				var v := voie(x,z)
				if absf(v.x)<4.8 or v.y<3.6: continue
				var taille := rng.randf_range(.80,1.57) * (1.32 if rapide>.32 else .66)
				var roche := MeshInstance3D.new()
				roche.mesh = pierre
				roche.material_override = mat
				roche.visibility_range_end = 78.
				roche.rotation = Vector3(rng.randf_range(-.25,.25),rng.randf_range(0.,TAU),rng.randf_range(-.27,.27))
				roche.scale = Vector3(taille*1.18,taille*1.26,taille*1.14)
				roche.position = Vector3(x,minf(q[2]-.29*taille,sol(x,z)-.38*taille),z)
				add_child(roche)
				var col := CollisionShape3D.new()
				col.shape = forme
				col.transform = roche.transform
				lit.add_child(col)
	modele.free()
	var o := MeshInstance3D.new()
	o.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://ombres/eau.gdshader")
	m.set_shader_parameter("vague",load("res://tex/onde_n.png"))
	m.set_shader_parameter("dentelle",load("res://tex/croute.png"))
	m.set_shader_parameter("cristaux",load("res://tex/grains.png"))
	m.set_shader_parameter("galets",load("res://tex/galets.jpg"))
	mat_eau = m
	o.material_override = m
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)

## Sous-bois : tout ce qui jonche une vraie forêt. Appelé après les lieux, pour ne rien poser dessus.
func sousbois(li: Lieux) -> void:
	chablis = preload("res://scripts/chablis.gd").new()
	add_child(chablis)
	chablis.installer(self, li)
	var herbes := preload("res://scripts/lisiere.gd").new()
	add_child(herbes)
	herbes.installer(self,li)
	pierriers = preload("res://scripts/pierriers.gd").new()
	add_child(pierriers)
	pierriers.installer(self, li)
	detour.initialiser(self)
	print("Blocs : ",falaises.nb_blocs,", petits : ",falaises.nb_cailloux,", parois : ",falaises._barres.size())
	print("Forêt : ", int(c.narbres)-absents.size(), " arbres, ", chablis.troncs, " chablis")
	var r := RandomNumberGenerator.new(); r.seed = 11; var pierres := StaticBody3D.new(); pierres.set_meta("matiere", "pierre"); add_child(pierres)
	# modèle, nombre, taille min/max, enfoncement, portée visible, neige, plante, condition(couvert, pente, berge, route), solide
	var S := [["grass_medium_02", 10800, 1.1, 2.6, .03, 26., .25, true, func(v, p): return v.w < .72 and p < .7, false],
		["fern_02", 3450, .75, 1.35, .02, 28., .35, true, func(v, p): return v.w > .35 and p < .8, false],
		["shrub_02", 620, .45, 1.0, .05, 40., .4, true, func(v, p): return v.w < .8 and p < .7, false],
		["shrub_04", 5200, 1.0, 2.6, .02, 22., .3, true, func(v, p): return p < .8, false],
		["dead_quiver_branch_01", 1700, .7, 1.7, .03, 32., .3, false, func(v, p): return true, false],
		["dead_quiver_branch_02", 1700, .7, 1.9, .03, 32., .3, false, func(v, p): return true, false],
		["dry_branches_medium_01", 1100, .7, 1.4, .0, 26., .4, false, func(v, p): return v.w > .3, false],
		["bark_debris_01", 900, .6, 1.2, .0, 28., .3, false, func(v, p): return v.w > .45, false],
		["dead_tree_trunk", 210, .9, 1.9, .06, 75., .7, false, func(v, p): return p < .55, true],
		["dead_tree_trunk_02", 150, .8, 1.5, .10, 75., .7, false, func(v, p): return p < .5, true],
		["tree_stump_01", 340, 1., 1.65, .08, 60., .7, false, func(v, p): return p < .6, true],
		["tree_stump_02", 350, 1., 1.65, .08, 60., .7, false, func(v, p): return p < .6, true],
		["pine_roots", 260, .7, 1.2, .08, 48., .4, false, func(v, p): return v.w > .4, false],
		["root_cluster_01", 90, .5, .9, .15, 60., .5, false, func(v, p): return p > .4, false],
		["rock_moss_set_01", 520, .22, .85, .18, 95., .75, false, func(v, p): return true, true],
		["rock_moss_set_02", 520, .22, .8, .18, 95., .75, false, func(v, p): return true, true],
		["rock_07", 420, .5, 2.2, .12, 60., .7, false, func(v, p): return true, true],
		["rock_09", 420, .5, 2.2, .12, 60., .7, false, func(v, p): return true, true],
		["boulder_01", 46, .9, 2.3, .35, 170., .8, false, func(v, p): return p > .25, true],
		["namaqualand_boulder_02", 90, .7, 1.9, .2, 120., .75, false, func(v, p): return true, true],
		["namaqualand_boulder_05", 150, .7, 2.2, .15, 100., .75, false, func(v, p): return true, true],
		["namaqualand_boulder_06", 150, .7, 2.2, .15, 100., .75, false, func(v, p): return true, true],
		["rock_07", 900, .10, .55, .06, 40., .45, false, 1, false], ["rock_09", 900, .10, .55, .06, 40., .45, false, 1, false], ["rock_moss_set_02", 420, .10, .42, .2, 75., .5, false, 1, true], ["namaqualand_boulder_06", 130, .5, 1.3, .3, 75., .55, false, 1, true], ["namaqualand_stones_01", 2600, .9, 3.2, .01, 20., .2, false, 1, false]]
	var bois_mort := {}
	for s in S:
		var o := Outils.modele(s[0]); var ms := Outils.mailles(o); var b := []; for k in ms: var a := k.mesh.get_aabb(); b.append([k.mesh, Vector3(a.get_center().x, 0, a.get_center().z), a]); 
		var cel := {}; var mi := 0; var n: int = s[1]; var plante: bool = s[7]; var tr := Color(.80, .66, .46) if s[0].begins_with("grass") else Color(.72, .56, .38) if s[0] == "fern_02" else Color(.62, .56, .44) if plante else Color(.78, .78, .80)
		for q in n * 6:
			if mi >= n: break
			var x: float; var z: float; var au_bord: bool = typeof(s[8]) == TYPE_INT
			if au_bord: var i := r.randi_range(2, c.ruisseau.size() - 3); var g: Array = c.ruisseau[i]; var d := Vector2(c.ruisseau[i + 2][0] - c.ruisseau[i - 2][0], c.ruisseau[i + 2][1] - c.ruisseau[i - 2][1]).normalized(); var e: float = r.randfn(0., 1.) * 1.2 + (g[3] + .2) * signf(r.randf() - .5); x = g[0] - d.y * e; z = g[1] + d.x * e
			else: x = r.randf_range(-207, 207); z = r.randf_range(-207, 207)
			if absf(x) > 208 or absf(z) > 208: continue
			var v := voie(x, z); if absf(v.x) < 4.2 or v.y < 1.2 or (not au_bord and v.z < .9) or not li.libre(x, z, .5): continue
			var pe := pente(x, z)
			if not au_bord and not s[8].call(v, pe): continue
			if pe > .34 and (s[0] == "namaqualand_boulder_02" or s[0].begins_with("rock_moss") or s[0] == "namaqualand_stones_01"): continue
			if pe > 1.1 or (falaises and falaises.bloque(x, z, .0)): continue
			var h := r.randi_range(0, b.size() - 1); if not s[9]: h = absi(floori(x / 24.) * 7 + floori(z / 24.) * 13) % b.size()
			var t: float = r.randf_range(s[2], s[3]) if not plante else r.randf_range(s[2], s[3]) * r.randf_range(.8, 1.); var y: float = sol(x, z) - s[4] * t; var bs := Basis(Vector3.UP, r.randf() * TAU)
			if s[0] == "namaqualand_boulder_02" or s[0].begins_with("rock_moss") or s[0] == "namaqualand_stones_01" or s[0].contains("trunk") or s[0].contains("bark") or s[0].contains("roots") or s[0].contains("branches") or s[0].contains("stump"): var nr := Vector3(sol(x - 1, z) - sol(x + 1, z), 2, sol(x, z - 1) - sol(x, z + 1)).normalized(); bs = Basis(Quaternion(Vector3.UP, nr)) * bs
			elif not plante: bs = bs.rotated(Vector3.RIGHT, r.randf_range(-.25, .25)).rotated(Vector3.BACK, r.randf_range(-.25, .25))
			var fourche: bool = s[0].contains("quiver")
			if fourche:
				# Ces fragments ne se stabilisent ni sur les talus raides, ni en piles.
				# Conserver la séquence des tirages pour les objets solides situés plus loin.
				var angle_bois := r.randf()*TAU
				var cellule := Vector2i(floori(x/2.5),floori(z/2.5))
				var libre := pe<.52 and absf(sol(x-.32,z)+sol(x+.32,z)-2.*sol(x,z))<.085
				for a in range(-1,2):
					for dz in range(-1,2):
						var autre := cellule+Vector2i(a,dz)
						if bois_mort.has(autre) and Vector2(x,z).distance_squared_to(bois_mort[autre])<6.25: libre=false
				if not libre:
					mi+=1
					continue
				bois_mort[cellule] = Vector2(x,z)
				var normale := Vector3(sol(x-.28,z)-sol(x+.28,z),.56,sol(x,z-.28)-sol(x,z+.28)).normalized()
				bs = Basis(Quaternion(Vector3.UP,normale))*Basis(Vector3.UP,angle_bois)*Basis(Vector3.RIGHT,PI*.5)
				y = sol(x,z)-.018*t
				tr = Color(.60,.54,.49)
			var demi: float = maxf(b[h][2].size.x, b[h][2].size.z) * t * .5
			if s[9] and (v.y < demi + .97 or absf(v.x) < demi + 3.65 or not li.libre(x, z, demi)): continue
			if plante or s[0].contains("quiver") or s[0].contains("branches") or s[0].contains("bark"): y += neige(x, z) * .66
			bs = bs.scaled(Vector3(t, t, t))
			var pivot: Vector3 = b[h][2].get_center() if fourche else b[h][1]
			var f := Transform3D(bs, Vector3(x, y, z))*Transform3D(Basis(),-pivot)
			var pas := 38. if s[9] else 24.
			var k := Vector3i(floori(x / pas), floori(z / pas), h); if not cel.has(k): cel[k] = []
			mi += 1
			if Vector2(x+119.,z-45.).length()<2.3 or Vector2(x-95.,z-103.).length()<4.25: continue
			cel[k].append(f)
			if s[9] and t * b[h][2].size.length() > .55: if not b[h].size() > 3: b[h].append(b[h][0].create_convex_shape(true, true))
			if s[9] and t * b[h][2].size.length() > .55: var sh := CollisionShape3D.new(); sh.shape = b[h][3]; sh.transform = f; pierres.add_child(sh)
		for k in cel: var m := multi(b[k.z][0], cel[k].size()); for i in cel[k].size(): m.multimesh.set_instance_transform(i, cel[k][i])
		for k in get_children().slice(-cel.size()) if cel.size() else []: k.visibility_range_end = s[5] + 6.; k.visibility_range_end_margin = 6.; k.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED; k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if s[9] and s[2] > .4 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; k.material_override = Outils.enneiger(k.multimesh.mesh.surface_get_material(0), s[6], plante, tr, s[0].contains("rock") or s[0].contains("boulder") or s[0].contains("stones"))
		o.free()
