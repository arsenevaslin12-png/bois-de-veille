extends Control
## Le registre d'Anselme : un nom, un poids, une date. La dernière page porte les noms des joueurs.
# nom, à l'arrivée, à la fin, attendu par
const AVANT := [["B. Lacaze", 74, 91, "personne"], ["Denis R.", 81, 96, "un frère, fâché"], ["Mme Oury", 62, 70, "ses voisins ?"], ["J. Tissot", 77, 102, "personne"], ["Claire M.", 57, 88, "son mari"], ["Paul M.", 78, 79, "sa femme"]]
var gens := [] # [nom, kilos, rayé]
var vierge := false # la ligne d'après, laissée libre
var _p := SystemFont.new()
var _r := RandomNumberGenerator.new()

func _init() -> void:
	size = Vector2(900, 1240)
	_p.font_names = PackedStringArray(["Segoe Print", "Bradley Hand", "Ink Free", "Lucida Handwriting", "Arial"])
static func kilos(nom: String) -> int: return 55 + absi(hash(nom)) % 31
func ecrire(l: Array, libre := false) -> void:
	gens = l
	vierge = libre
	queue_redraw()
func _mot(x: float, y: float, m: String, px: int, l := -1.) -> void:
	draw_string(_p, Vector2(x + _r.randf_range(-3, 3), y + _r.randf_range(-2, 2)), m, HORIZONTAL_ALIGNMENT_LEFT, l, px, Color(.07, .075, .13, .92))
func _ligne(y: float, l: Array, raye: bool) -> void:
	_mot(92, y, l[0], 36, 250.)
	_mot(330, y, str(l[1]), 36)
	_mot(446, y, str(l[2]), 36)
	_mot(566, y, l[3], 33, 330.)
	if raye:
		var a := PackedVector2Array()
		for i in 13: a.append(Vector2(84 + i * 18.5, y - 12 + sin(i * .7) * 2.4 + _r.randf_range(-1.5, 1.5)))
		draw_polyline(a, Color(.06, .05, .08, .95), 4.2, true)
func _draw() -> void:
	_r.seed = 87
	draw_rect(Rect2(Vector2.ZERO, size), Color(.70, .64, .50))
	for i in 900: # papier mangé par l'humidité et les doigts gras
		var q := Vector2(_r.randf() * size.x, _r.randf() * size.y)
		draw_circle(q, _r.randf_range(1., 5.), Color(.36, .26, .13, .035))
	for q in [Vector2(840, 1190), Vector2(60, 1100), Vector2(720, 90)]:
		for i in 14: draw_circle(q, 34. + i * 9., Color(.30, .17, .07, .022))
	for y in range(150, 1220, 62): draw_line(Vector2(0, y + 14), Vector2(900, y + 14), Color(.22, .30, .42, .30), 1.6)
	for x in [76, 316, 432, 550]: draw_line(Vector2(x, 0 if x == 76 else 100), Vector2(x, 1240), Color(.55, .14, .12, .42 if x == 76 else .22), 2.)
	_mot(92, 84, "Gardiens", 44)
	_mot(318, 146, "arrivé", 27)
	_mot(440, 146, "à la fin", 27)
	_mot(566, 146, "attendu par", 27)
	var y := 226.
	for l in AVANT:
		_ligne(y, l, l[0] == "Paul M.")
		y += 62
	_mot(566, y - 62 + 44, "plus personne", 26)
	y += 74
	for g in gens:
		_ligne(y, [g[0], g[1], "", g[3] if g.size() > 3 else "personne"], g[2])
		y += 62
	if vierge: _mot(92, y, "jeudi", 32)
