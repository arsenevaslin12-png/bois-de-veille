class_name Reperes
extends Node3D
## Se repérer sans carte : chaque bois a son nom, chaque croisement a son poteau.
const NOMS := {meules = "Refuge", gare = "Téléphérique", scierie = "Scierie", col = "Le col", tour = "Tour de guet"}
var P: Partie
var zones := []
var ici := ""
var vues := {}
var t := 9.
var _c := 0.

func installer(p: Partie) -> void:
	P = p
	zones = JSON.parse_string(FileAccess.get_file_as_string("res://carte/zones.json"))
	var L := P.lieux.L
	for q in [["meules", 13.], ["gare", 11.], ["scierie", 11.], ["col", 11.]]:
		var porte: Vector3 = L[q[0]].porte if L[q[0]].has("porte") else L[q[0]].p
		var o := Vector3.INF
		for i in 90: # au bord du chemin, jamais dessus
			var v := porte + Vector3(0, 0, 1).rotated(Vector3.UP, i * 2.4) * (float(q[1]) * .55 + i * .22)
			var c := P.monde.voie(v.x, v.z)
			if minf(absf(c.x), absf(c.y)) > 1.1 and minf(absf(c.x), absf(c.y)) < 3. and P.lieux.libre(v.x, v.z, .8) and not P.monde.interdit(v.x, v.z, .4) and P.troncs(v, .8).is_empty():
				o = v
				break
		if o.is_finite(): _poteau(o, q[0])
	_poteau(Vector3(-46.5, 0, 63.5), "camp")
func _poteau(o: Vector3, sauf: String) -> void:
	var g := Node3D.new()
	add_child(g)
	g.position = Vector3(o.x, P.monde.sol(o.x, o.z), o.z)
	var bois := Outils.pbr("vieuxbois", 1, Color(.62, .54, .46))
	Outils.boite(g, Vector3(.13, 2.7, .13), Vector3(0, 1.35, 0), bois, true)
	var h := 2.45
	for k in NOMS:
		if k == sauf: continue
		var but: Vector3 = P.lieux.L[k].p
		var d := Vector2(but.x - o.x, but.z - o.z)
		var a := Node3D.new()
		g.add_child(a)
		a.position.y = h
		a.rotation.y = -d.angle() # la planche pointe vers le lieu
		Outils.boite(a, Vector3(.86, .17, .035), Vector3(.50, 0, .07), bois)
		var pointe := Outils.boite(a, Vector3(.12, .12, .034), Vector3(.93, 0, .07), bois)
		pointe.rotation.z = PI * .25
		for s in [1., -1.]:
			var l := Label3D.new()
			l.text = "%s  %d m" % [NOMS[k], roundi(d.length() / 10.) * 10]
			l.font_size = 46
			l.pixel_size = .0019
			l.outline_size = 0
			l.modulate = Color(.93, .90, .80)
			l.shaded = true
			l.position = Vector3(.50, 0, .07 + .0195 * s)
			l.rotation.y = 0. if s > 0. else PI
			l.visibility_range_end = 22.
			a.add_child(l)
		h -= .23
func vider() -> void:
	ici = ""
	vues = {}
	t = 9.
func actualiser(dt: float) -> void:
	t += dt
	_c -= dt
	if _c > 0. or not P.moi: return
	_c = .5
	var o := P.moi.global_position
	var n := ""
	if P.lieux.dedans(o) == "" and not Grottes.dans(o) and P.histoire.scene not in ["van", "epilogue"]:
		for z in zones: if Vector2(o.x - z[1], o.z - z[2]).length() < z[3] - 7.: n = z[0]
	if n != "" and n != ici and not vues.has(n) and P.en_jeu:
		vues[n] = true
		t = 0.
	if n != "": ici = n
func dessiner(h: Control, police: Font, S: Vector2) -> void: # le nom du bois, une seule fois, en entrant
	if t > 5. or ici == "" or P.histoire.scene in ["van", "epilogue"]: return
	var a := smoothstep(0., .8, t) * (1. - smoothstep(3.8, 5., t))
	h.draw_string_outline(police, Vector2(0, S.y * .24), ici, HORIZONTAL_ALIGNMENT_CENTER, S.x, 44, 6, Color(0, 0, 0, .4 * a))
	h.draw_string(police, Vector2(0, S.y * .24), ici, HORIZONTAL_ALIGNMENT_CENTER, S.x, 44, Color(1, 1, 1, .92 * a))
