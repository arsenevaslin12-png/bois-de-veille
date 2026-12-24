extends Control
## Le registre d'Anselme : un nom, un poids, une date. La dernière page porte les noms des joueurs.
const HIVER := [["R. Vasseur", 71, "3 mars"], ["Odile Perrin", 54, "9 mars"], ["le pisteur", 80, "14 mars"], ["M. Kern", 66, "21 mars"], ["Mme Kern", 58, "21 mars"], ["J. Tissot", 77, "2 avril"]]
const SUITE := [["l’Anglais", 83, "déc. 94"], ["les deux frères", 139, "janv. 03"], ["la randonneuse", 57, "fév. 11"], ["l’équipe télé", 214, "déc. 19"]]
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
func _ligne(y: float, nom: String, k, d: String, raye: bool, frais := false) -> void:
	var e := Color(.07, .075, .13, .92) if not frais else Color(.05, .05, .09)
	var px := 37
	draw_string(_p, Vector2(92 + _r.randf_range(-4, 4), y), nom, HORIZONTAL_ALIGNMENT_LEFT, 400, px, e)
	if str(k) != "": draw_string(_p, Vector2(512 + _r.randf_range(-4, 4), y + _r.randf_range(-2, 2)), "%s kg" % k, HORIZONTAL_ALIGNMENT_LEFT, -1, px, e)
	draw_string(_p, Vector2(668, y + _r.randf_range(-3, 3)), d, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, e)
	if raye:
		var a := PackedVector2Array()
		for i in 24: a.append(Vector2(80 + i * 24.5, y - 12 + sin(i * .7) * 2.4 + _r.randf_range(-1.5, 1.5)))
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
	draw_line(Vector2(76, 0), Vector2(76, 1240), Color(.55, .14, .12, .42), 2.)
	draw_string(_p, Vector2(92, 102), "Hiver 87. Nous étions 31.", HORIZONTAL_ALIGNMENT_LEFT, -1, 41, Color(.07, .075, .13, .92))
	var y := 164.
	for l in HIVER:
		_ligne(y, l[0], l[1], l[2], true)
		y += 62
	draw_string(_p, Vector2(92, y), "Il en reste sept. On a faim.", HORIZONTAL_ALIGNMENT_LEFT, -1, 37, Color(.07, .075, .13, .92))
	y += 62
	for l in SUITE:
		_ligne(y, l[0], l[1], l[2], true)
		y += 62
	y += 22
	for g in gens:
		_ligne(y, g[0], g[1], "24 déc.", g[2], true)
		y += 62
	if vierge: draw_string(_p, Vector2(668, y), "jeudi", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(.05, .05, .09))
