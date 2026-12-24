class_name Lieux
extends Node3D
## Chalet, campement, refuges, scierie, gare, passerelles.
var W: Monde
var L := {}            # nom -> {p, a, noeud, foyer, ...}
var vitres: Array[StandardMaterial3D] = []
var foyers := []       # {pos, feu, noeud, lum}
var portes := []

func construire(m: Monde) -> void:
	W = m; for k in W.c.sites: var s: Array = W.c.sites[k]; L[k] = {nom = k, p = Vector3(s[0], W.sol(s[0], s[1]), s[1]), r = float(W.c.rayons[k])}
	chalet(); maison("col", "lieu02"); maison("scierie", "lieu04"); maison("abandon", "lieu05"); gare(); camp()
	L.camp.foyer=foyers.back()
	ponts(); route()
func face(k: String) -> float: # l'avant regarde l'arrivée du chemin
	var s: Vector3 = L[k].p; var d := Vector2.ZERO; for r in W.c.routes: for q in r[1]: var v := Vector2(q[0] - s.x, q[1] - s.z); var l := v.length(); if l > 6 and l < 17: d += v / l
	return atan2(d.x, d.y) if d.length() > .1 else 0.
func vers(k: String, v: Vector3) -> Vector3: return L[k].noeud.global_transform * v

func chalet() -> void:
	var l: Dictionary = L.meules; l.a = W.c.get("angle_meules",face("meules")); var g := Node3D.new(); add_child(g); l.noeud = g; g.rotation.y = l.a; g.position = l.p + Vector3(0, 1.14, 0) + Basis(Vector3.UP, l.a) * Vector3(0, 0, 3.0)
	var o := Outils.modele("chalet"); g.add_child(o); var B := Color(.80, .72, .64)
	var M := {BOIS = Outils.pbr("vieuxbois", 1, B, .85), PLANCHE = Outils.pbr("vieuxbois", 1, Color(.86, .74, .62), .85), PLANCHER = Outils.pbr("vieuxbois", 1, Color(.72, .66, .60), .7), PIERRE = Outils.pbr("mur", 1, Color(.80, .78, .75), .95, 1.4), CADRE = Outils.pbr("vieuxbois", 1, Color(1., .86, .68), .7), VOLET = Outils.pbr("vieuxbois", 1, Color(.62, .13, .09), .75), PORTE = Outils.pbr("vieuxbois", 1, Color(.60, .42, .30), .7), SKI = Outils.pbr("", 1, Color(.45, .06, .05), .35), ECORCE = Outils.pbr("ecorce", 1, Color(.6, .56, .52)), BOUT = Outils.pbr("vieuxbois", 1, Color(1.5, 1.2, .9)), METAL = Outils.pbr("", 1, Color(.05, .05, .055), .45), TISSU = Outils.pbr("laine", 4, Color(.62, .12, .10)), NEIGE = Outils.pbr("neige", 1, Color(1.05, 1.08, 1.14), .75, .6)}
	M.PLANCHER = Outils.boiserie("lames", {teinte = Color(1.05, .97, .88), gris = .16, coupe = 2.35, cire = 1., ecart = .16, relief = .9})
	M.PLANCHE = Outils.boiserie("lames", {teinte = Color(1.12, 1.04, .96), gris = .10, coupe = 3.1, ecart = .13, suie = .22})
	M.BOIS = Outils.boiserie("madrier", {teinte = Color(.80, .66, .52), gris = .0, ecart = .15, relief = 1.25, suie = .18})
	M.CADRE = Outils.boiserie("madrier", {teinte = Color(.98, .88, .74), ecart = .08})
	M.PORTE = Outils.pbr("lambris",1.,Color(.61,.74,.68))
	M.TISSU = Outils.pbr("tapis",1.1,Color(1.5,1.45,1.4),.97)
	M.METAL.metallic = .7; var gl := StandardMaterial3D.new(); gl.albedo_color = Color(.72, .84, .93, .55); gl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gl.roughness = .08; M.GLACE = gl; var ve := StandardMaterial3D.new(); ve.albedo_color = Color(.63,.78,.85,.088); ve.roughness = .17; ve.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; M.VERRE = ve
	for n in ["VITRE", "VITRE_HAUT", "LAMPE"]: var v := StandardMaterial3D.new(); v.albedo_color = Color(.10, .10, .11); v.roughness = .08; v.emission_enabled = true; v.emission = Color(1., .58, .22); v.emission_texture = rideau() if n != "LAMPE" else null; v.set_meta("force", {VITRE = 1.5, VITRE_HAUT = .8, LAMPE = 6.}[n]); vitres.append(v); M[n] = v
	M.VITRE.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	M.VITRE.albedo_color.a=.12
	preload("res://scripts/baies.gd").preparer("meules",o)
	for x in Outils.mailles(o): for i in x.mesh.get_surface_count(): var mt := x.mesh.surface_get_material(i); x.set_surface_override_material(i, M.get(mt.resource_name, M.BOIS))
	Outils.solides(o, ["NEIGE", "GLACE", "ECORCE", "TISSU", "SKI", "BOUT", "LAMPE"]); Outils.solide(g, Vector3(1.7, .3, 2.35), Vector3(0, -.735, 2.72), Vector3(.555, 0, 0)); Outils.solide(g, Vector3(2.2, .95, .55), Vector3(-3.3, .47, .35))
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://carte/chalet.json")); var T: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://modeles/tailles.json"))
	for f in d.meubles:
		var q := Outils.modele(f[0]); q.position = Vector3(f[1], f[5], f[2]); q.rotation.y = f[3]; q.scale = Vector3.ONE * float(f[4]); g.add_child(q); if f[5] > .3 or f[0] == "wooden_bucket_01": continue
		var a: Array = T[f[0]].min; var b: Array = T[f[0]].max; var t := Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]); var s := StaticBody3D.new(); var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = t; c.shape = bx; c.position = Vector3(a[0], a[1], a[2]) + t * .5; s.add_child(c); s.set_meta("matiere", "bois"); q.add_child(s)
	foyer(g, Vector3(-1.42, .62, -6.92), .5, 1); lampe(g, Vector3(-1.6, 2.0, -3.6), 5.5, 2.2, true); lampe(g, Vector3(2.9, 2.1, -2.0), 4.5, 1.1); lampe(g, Vector3(3.0, 1.9, -6.0), 4.5, .9); lampe(g, Vector3(.85, 1.95, .5), 7, 1.6, true)
	ambiance(g, Vector3(0, 1.3, -4), Vector3(9, 2.7, 8.2), Color(1., .74, .48), .55)
	for q in [Vector3(-2.6, 1.7, -2.2), Vector3(-1.4, 1.7, -5.4)]: lampe(g, q, 7., .55)
	Outils.fumee(g, Vector3(-1.4, 7.7, -7.0), 5., 1.6, 30); l.porte = g.global_transform * Vector3(0, -1.1, 5.2); l.dedans = g.global_transform * Vector3(-1.2, 0, -2.2); l.demi = Vector3(4.6, 4, 8.1)
var _ri: Texture2D
func rideau() -> Texture2D: # halo de lampe et ombres de rideaux, pour que la fenêtre ne soit pas un carré uni
	if _ri: return _ri
	var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64: for x in 64: var u := x / 63.; var v := y / 63.; var r := 1. - smoothstep(.05, .75, Vector2(u - .38, v - .42).length()); var c := absf(u - .5) * 2.; var p := smoothstep(.45, .62, c) * (.55 + .25 * sin(u * 70.)); var k := (.22 + r) * (1. - p * .75) * (.6 + .4 * (1. - v)); im.set_pixel(x, y, Color(k, k * .92, k * .8))
	_ri = ImageTexture.create_from_image(im); return _ri
var lampes := []
func lampe(g: Node3D, o: Vector3, r: float, e: float, ombre := false) -> void: var l := OmniLight3D.new(); l.position = o; l.omni_range = r; l.light_energy = e; l.light_color = Color(1., .76, .52); l.shadow_enabled = ombre; l.shadow_caster_mask = 1; l.set_meta("e", e); g.add_child(l); lampes.append(l)
func ambiance(g: Node3D, o: Vector3, t: Vector3, c: Color, e: float) -> void: var r := ReflectionProbe.new(); r.position = o; r.size = t; r.interior = true; r.box_projection = true; r.ambient_mode = ReflectionProbe.AMBIENT_COLOR; r.ambient_color = c; r.ambient_color_energy = e; r.max_distance = 12; r.update_mode = ReflectionProbe.UPDATE_ONCE; g.add_child(r)
func foyer(g: Node3D, o: Vector3, taille: float, feu: float) -> void: var f := Outils.flammes(g, o, taille, 2.4); foyers.append({noeud = f, pos = g.global_transform * o, feu = 400. * feu, depart = feu > 0., e = 2.4}); f.visible = feu > 0
func maison(k: String, nom: String) -> void:
	var l: Dictionary = L[k]; l.a = face(k); var g := Node3D.new(); add_child(g); l.noeud = g; g.rotation.y = l.a; g.position = l.p + Vector3(0, 1.14, 0) + Basis(Vector3.UP, l.a) * Vector3(0, 0, 3.2); var o := Outils.modele(nom); g.add_child(o)
	preload("res://scripts/baies.gd").preparer(k,o)
	var loin := Outils.modele(nom + "_loin"); g.add_child(loin)
	for x in Outils.mailles(o): x.visibility_range_end = 46.
	for x in Outils.mailles(loin): x.visibility_range_begin = 46.
	var B := {madriers = ["vieuxbois", .5, Color(.60, .56, .52)], "chêne" = ["pin", 1.25, Color(1.22, 1.12, 1.04)], plancher = ["parquet", .5, Color(1.14, 1.09, 1.02)], pierre = ["mur", .5, Color(.7, .7, .7)], brique = ["mur", .5, Color(.6, .5, .45)]}
	for x in Outils.mailles(o) + Outils.mailles(loin): for i in x.mesh.get_surface_count():
		var mt := x.mesh.surface_get_material(i) as BaseMaterial3D; if not mt: continue
		for q in B: if q in mt.resource_name: var m := StandardMaterial3D.new(); m.albedo_texture = load("res://tex/%s.jpg" % B[q][0]); m.normal_enabled = true; m.normal_texture = load("res://tex/%s_n.jpg" % B[q][0]); m.albedo_color = B[q][2]; m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * float(B[q][1]); m.roughness = .9; x.set_surface_override_material(i, m)
		if "neige" in mt.resource_name: x.set_surface_override_material(i, Outils.pbr("neige", 1, Color(1.05, 1.08, 1.14), .75, .5))
		if "ambre" in mt.resource_name: var v := StandardMaterial3D.new(); v.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; v.albedo_color = Color(.61, .71, .86, .15); v.roughness = .1; v.emission_enabled = true; v.emission = Color(1., .6, .25); v.set_meta("force", .0 if k != "col" else .7); vitres.append(v); x.set_surface_override_material(i, v)
	Outils.solides(o, ["neige", "linge", "vin", "papier", "verre"]); Outils.solide(g, Vector3(1.5, .3, 2.5), Vector3(0, -.78, 1.55), Vector3(.53, 0, 0)); foyer(g, Vector3(-1.75, .45, -4.95), .4, 0); if k == "col": lampe(g, Vector3(0, 2., -2.8), 5., 1.2, true)
	ambiance(g, Vector3(0, 1.4, -2.9), Vector3(5.2, 3.2, 5.8), Color(.75, .78, .85) if k != "col" else Color(1., .76, .52), .10 if k != "col" else .26); l.porte = g.global_transform * Vector3(0, -1.1, 4.4); l.dedans = g.global_transform * Vector3(0, 0, -2.2); l.demi = Vector3(3.1, 3.5, 5.7)
func gare() -> void:
	var l: Dictionary = L.gare; l.a = 0.; var g := Node3D.new(); add_child(g); l.noeud = g; g.position = l.p; var b := Outils.pbr("vieuxbois", 1, Color(.72, .66, .6)); var so := Outils.pbr("", 1, Color(.05, .05, .05), .8)
	for i in 26: Outils.boite(g, Vector3(.33, .07, 6.5), Vector3(-4.4 + i * .352, .26 + sin(i * 3.7) * .008, 0), b)
	Outils.solide(g, Vector3(9.3, .4, 6.5), Vector3(0, .09, 0)); Outils.solide(g, Vector3(3., .1, 1.4), Vector3(0, .12, -3.75), Vector3(-.2, 0, 0))
	for p in [[-4.3, -3], [4.3, -3], [-4.3, 3], [4.3, 3], [0, 3]]: Outils.boite(g, Vector3(.22, 3.6, .22), Vector3(p[0], 2.0, p[1]), b, true); var k := Outils.boite(g, Vector3(.11, 1.1, .11), Vector3(p[0] * .9, 3.35, p[1] * .82), b); k.rotation.z = signf(p[0]) * .8
	for i in 14: Outils.boite(g, Vector3(8.6, .19, .05), Vector3(0, .5 + i * .205, 3.1), b, i == 5)
	Outils.solide(g, Vector3(8.7, 3, .1), Vector3(0, 1.7, 3.1)); var t := Node3D.new(); t.position = Vector3(0, 3.9, 0); t.rotation.x = -.13; g.add_child(t); for i in 30: Outils.boite(t, Vector3(.34, .05, 7.9), Vector3(-4.95 + i * .341, 0, 0), b)
	for i in 9: Outils.boite(t, Vector3(.1, .16, 7.8), Vector3(-4.6 + i * 1.15, -.11, 0), b)
	var pl := PlaneMesh.new(); pl.size = Vector2(10.4, 8.1); pl.subdivide_width = 40; pl.subdivide_depth = 32; var st := SurfaceTool.new(); st.create_from(pl, 0); var a := st.commit_to_arrays(); var v: PackedVector3Array = a[0]; for i in v.size(): var e := clampf(minf(5.2 - absf(v[i].x), 4.05 - absf(v[i].z)) / .4, 0., 1.); v[i].y = (.30 + .06 * sin(v[i].x * 1.3 + 1) * cos(v[i].z * 1.1)) * sqrt(1. - (1. - e) * (1. - e)) + .02
	a[0] = v; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); st = SurfaceTool.new(); st.create_from(am, 0); st.generate_normals(); st.generate_tangents(); var ne := MeshInstance3D.new(); ne.mesh = st.commit(); ne.material_override = Outils.pbr("neige", 3, Color(1.05, 1.08, 1.14), .75, .5); t.add_child(ne)
	var cb := Outils.modele("cabine"); var col := {rouge = Color(.42, .05, .04), noir = Color(.03, .03, .035), acier = Color(.35, .37, .4), bronze = Color(.35, .26, .15), verre = Color(.08, .1, .12), neige = Color(.9, .93, 1.)}; for x in Outils.mailles(cb): for i in x.mesh.get_surface_count(): var n := x.mesh.surface_get_material(i).resource_name; var m := Outils.pbr("", 1, col.get(n, Color(.2, .2, .2)), .15 if n == "verre" else .5); x.set_surface_override_material(i, m)
	cb.position = Vector3(1.9, 4.05, -.9); g.add_child(cb); l.cabine = cb; Outils.solide(g, Vector3(2.0, 2.6, 2.2), Vector3(1.9, 1.5, -.9))
	var ca := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = .03; cy.bottom_radius = .03; cy.height = 150; ca.mesh = cy; ca.material_override = so; ca.position = Vector3(1.9, 4.05 + 16, -.9 - 72); ca.rotation.x = PI / 2 - .22; g.add_child(ca)
	var tr := Node3D.new(); tr.position = Vector3(-3, .3, 1.9); g.add_child(tr); Outils.boite(tr, Vector3(1.1, .9, .7), Vector3(0, .45, 0), Outils.pbr("", 1, Color(.13, .19, .16), .5), true); var vo := MeshInstance3D.new(); var to := TorusMesh.new(); to.inner_radius = .38; to.outer_radius = .46; vo.mesh = to; vo.material_override = so; vo.position = Vector3(0, .75, -.42); vo.rotation.x = PI / 2; tr.add_child(vo); l.volant = vo; var lv := Outils.boite(tr, Vector3(.05, .8, .05), Vector3(.7, .8, -.1), Outils.pbr("", 1, Color(.5, .06, .04), .4)); lv.rotation.z = -.35; l.levier = lv; l.treuil = g.global_transform * Vector3(-3, .3, .9); l.porte = l.p + Vector3(-.5, 0, -5); l.dedans = l.p + Vector3(-1.5, .3, 0); l.demi = Vector3(4.6, 4, 3.2); lampe(g, Vector3(-1, 3.2, .4), 9, 1.8, true)
	for q in [["wooden_barrels_01", 5.7, 1.6, 1.], ["metal_jerrycan", -1.7, 2.6, .5], ["wooden_crate_02", 3.9, 2.3, .2]]: var x := Outils.modele(q[0]); g.add_child(x); x.position = Vector3(q[1], (.3 if absf(q[1]) < 4.6 else W.sol(l.p.x + q[1], l.p.z + q[2]) - l.p.y), q[2]); x.rotation.y = q[3]; Outils.habiller(x, .5 if absf(q[1]) > 4.6 else 0.)
func camp() -> void:
	var l: Dictionary = L.camp; l.a = 0.; var g := Node3D.new(); g.position = l.p; add_child(g); l.noeud = g; l.porte = l.p + Vector3(0, 0, 3); l.dedans = l.p + Vector3(1.4, 0, 1.4); l.demi = Vector3(6, 3, 6)
	var y := func(x: float, z: float) -> float: return W.sol(l.p.x + x, l.p.z + z) - l.p.y
	var M := {TOILE = Outils.pbr("laine", 3, Color(1.05, .92, .70), .95), NEIGE = Outils.pbr("neige", 2, Color(1.05, 1.08, 1.14), .75, .5), DUVET = Outils.pbr("laine", 5, Color(.22, .34, .24)), PERCHE = Outils.pbr("ecorce", 1, Color(.75, .66, .56)), CORDE = Outils.pbr("", 1, Color(.5, .45, .36)), ECORCE = Outils.pbr("ecorce", 1, Color(.6, .56, .52)), BOUT = Outils.pbr("vieuxbois", 1, Color(1.5, 1.2, .9)), METAL = Outils.pbr("", 1, Color(.05, .05, .055), .45), PLANCHER = Outils.pbr("vieuxbois", 1, Color(.72, .66, .6))}
	var to: StandardMaterial3D = M.TOILE; to.cull_mode = BaseMaterial3D.CULL_DISABLED; to.backlight_enabled = true; to.backlight = Color(.55, .45, .30); M.DUVET.cull_mode = BaseMaterial3D.CULL_DISABLED; l.mat = M
	for t in [[-3.9, -2.2, .75], [3.6, -3.4, -.55]]:
		var o := Outils.modele("tente"); for x in Outils.mailles(o): for i in x.mesh.get_surface_count(): x.set_surface_override_material(i, M[x.mesh.surface_get_material(i).resource_name])
		o.position = Vector3(t[0], y.call(t[0], t[1]) + .10, t[1]); o.rotation.y = t[2]; g.add_child(o); Outils.solides(o, ["NEIGE", "CORDE", "DUVET"]); lampe(o, Vector3(0, 1.25, -1.6), 3.2, 1.4, true)
	var f := Outils.modele("feu"); for x in Outils.mailles(f): for i in x.mesh.get_surface_count(): x.set_surface_override_material(i, M[x.mesh.surface_get_material(i).resource_name])
	f.position.y = .10; g.add_child(f); Outils.solides(f, ["METAL", "PERCHE"]); foyer(g, Vector3(0, .32, 0), .85, 1); foyers[-1].e = 4.; Outils.fumee(g, Vector3(0, 1., 0), 4., 1.3, 24, Color(.5, .52, .56, .14))
	for q in [["stone_fire_pit", 0, 0, 0, 1., .22], ["pot_enamel_01", 0, 0, .4, 1.25, .72], ["wooden_axe_03", 2.75, -1.35, .6, 1.1, .5], ["folding_wooden_stool", 1.2, -1.9, 2.4, 1, 0], ["old_military_crate", -2.9, 1.2, .5, .75, 0], ["wooden_crate_02", 4.4, -.9, 1.2, 1, 0], ["russian_food_cans_01", 1.9, 1.35, .3, 1, .40], ["modified_thermos", -.6, 1.8, 0, 1, .40], ["vintage_oil_lamp", -1.75, .3, 0, .55, .38], ["wicker_basket_01", -2.6, -3.7, .3, 1, .06], ["ammo_box", -2.7, 1.1, .8, 1.2, .24]]: var x := Outils.modele(q[0]); x.position = Vector3(q[1], y.call(q[1], q[2]) + q[5] + (.08 if q[5] < .1 else 0.), q[2]); x.rotation.y = q[3]; x.scale = Vector3.ONE * float(q[4]); g.add_child(x)
	var so := Outils.modele("tree_stump_01"); so.position = Vector3(2.75, y.call(2.75, -1.35), -1.35); g.add_child(so); Outils.habiller(so, .5)
func ponts() -> void:
	for p in W.c.ponts:
		var o := Outils.modele("pont"); o.position = Vector3(p[0], p[3] + .22, p[1]); o.rotation.y = p[2]; add_child(o); for x in Outils.mailles(o): for i in x.mesh.get_surface_count(): x.set_surface_override_material(i, L.camp.mat[x.mesh.surface_get_material(i).resource_name])
		Outils.solide(o, Vector3(1.6, .16, 5.9), Vector3(0, .07, 0)); for s in [-1, 1]: Outils.solide(o, Vector3(1.6, .16, 2.2), Vector3(0, -.13, s * 3.85), Vector3(s * .22, 0, 0)); Outils.solide(o, Vector3(.08, 1., 5.7), Vector3(s * .78, .6, 0))
func route() -> void: # jalons de déneigement et poteaux
	var R: Array = W.c.routes[0][1]; var b := Outils.pbr("vieuxbois", 1, Color(.6, .55, .5)); var r := Outils.pbr("", 1, Color(.55, .05, .03), .5); var mj := CylinderMesh.new(); mj.top_radius = .035; mj.bottom_radius = .04; mj.height = 1.7; var t := []; var u := []
	for i in range(6, R.size() - 2, 9): var a := Vector2(R[i + 1][0] - R[i - 1][0], R[i + 1][1] - R[i - 1][1]).normalized(); for s in [-1, 1]: var x: float = R[i][0] + a.y * s * 4.2; var z: float = R[i][1] - a.x * s * 4.2; t.append(Transform3D(Basis(), Vector3(x, W.sol(x, z) + .75, z))); u.append(Transform3D(Basis.from_scale(Vector3(1.15, .13, 1.15)), Vector3(x, W.sol(x, z) + 1.42, z)))
	for k in 2: var o := W.multi(mj, t.size()); o.material_override = [b, r][k]; for i in t.size(): o.multimesh.set_instance_transform(i, [t, u][k][i])

func maj(nuit: float, dt: float) -> void:
	var k := .15 + .85 * nuit
	for v in vitres: v.emission_energy_multiplier = float(v.get_meta("force")) * k
	for l in lampes: l.light_energy = float(l.get_meta("e")) * (.35 + .65 * nuit)
	for f in foyers:
		f.feu = maxf(0., f.feu - dt); f.noeud.visible = f.feu > 0.
		if f.feu > 0.: f.noeud.get_node("Lum").light_energy = f.e * lerpf(.13, 1., nuit) * smoothstep(0., 20., f.feu) * (1. + .16 * sin(Time.get_ticks_msec() * .011) + .10 * sin(Time.get_ticks_msec() * .027))
var abris := []
var visites := {}
func dedans(p: Vector3) -> String:
	if p.x > 500.: return "galerie"
	for b in visites.values():
		if b.centre.distance_squared_to(p)>72.: continue
		var v:Vector3=b.g.to_local(p)
		if absf(v.x)<b.demi.x and absf(v.z)<b.demi.z and v.y>=b.hauteur-.23 and v.y<b.hauteur+b.demi.y: return b.nom
	for g in abris:
		var a: Vector3 = g.to_local(p)
		if absf(a.x)<1.17 and a.z>-.95 and a.z<.93 and a.y>-.45 and a.y<2.35: return "abri"
	for k in ["meules", "col", "scierie", "abandon"]: var q: Vector3 = L[k].noeud.global_transform.affine_inverse() * p; var d: Vector3 = L[k].demi; if absf(q.x) < d.x and q.z < .1 and q.z > -d.z and q.y > -.6 and q.y < 3.2: return k
	return ""
func libre(x: float, z: float, marge := 0.) -> bool:
	for k in L: if Vector2(x - L[k].p.x, z - L[k].p.z).length() < L[k].r + marge: return false
	return true
