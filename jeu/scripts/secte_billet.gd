extends Control
## Le billet relevé en main se rabaisse tout seul. Aucune fenêtre à fermer.
var encre := Color(.16,.109,.072)
var police := SystemFont.new()
var texte := ""
var duree := 0.
var bord := PackedVector2Array()
var ombre := PackedVector2Array()
var fibres := PackedVector2Array()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	police.font_names = PackedStringArray(["Segoe Print","Bradley Hand","Segoe Script","Lucida Handwriting","Arial"])
	police.font_italic = true
	rotation = -.046
	var rng := RandomNumberGenerator.new()
	rng.seed = 738982
	for i in 52: bord.append(Vector2(-260+i*10,-112+rng.randf_range(-1.,1.)))
	bord.append(Vector2(260,-109))
	bord.append(Vector2(258,80))
	bord.append(Vector2(229,105))
	for i in 49: bord.append(Vector2(228-i*10,105+rng.randf_range(-2.,2.)))
	for i in 20: bord.append(Vector2(-259+rng.randf_range(-4.,2.),102-i*10.6))
	for pt in bord: ombre.append(pt+Vector2(3,8))
	for i in 480: fibres.append(Vector2(rng.randf_range(-249,248),rng.randf_range(-107,89)))
	hide()
	set_process(false)

func ouvrir(nouveau: String) -> void:
	if visible and texte==nouveau: return
	texte = nouveau
	duree = 4.65
	modulate.a = 0.
	show()
	set_process(true)
	queue_redraw()

func _process(dt: float) -> void:
	duree -= dt
	modulate.a = smoothstep(0.,.31,duree)*(1.-smoothstep(4.43,4.65,duree))
	offset_left = 0.
	offset_top = 54.+(1.-modulate.a)*58.
	if duree<=0. or not visible:
		hide()
		set_process(false)

func _draw() -> void:
	draw_colored_polygon(ombre,Color(0,0,0,.25))
	draw_colored_polygon(bord,Color(.842,.771,.606))
	for f in fibres: draw_line(f,f+Vector2(5,-.4),Color(.27,.16,.03,.07))
	for i in range(-72,95,31): draw_line(Vector2(-255,i),Vector2(255,i+2),Color(.058,.17,.22,.123))
	draw_line(Vector2(-209,-111),Vector2(-207,105),Color(.51,.092,.03,.32))
	draw_line(Vector2(9,-111),Vector2(13,104),Color(.27,.18,.07,.07),2.)
	draw_line(Vector2(11,-111),Vector2(15,104),Color(1.,.98,.86,.23),1.)
	draw_colored_polygon(PackedVector2Array([Vector2(229,105),Vector2(229,79),Vector2(258,80)]),Color(.69,.61,.452))
	for i in texte.split("\n").size():
		var ligne: String = texte.split("\n")[i]
		var px := 28
		while px>18 and police.get_string_size(ligne,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>422.: px-=1
		draw_string(police,Vector2(-188+9*i,-12+59*i),ligne,HORIZONTAL_ALIGNMENT_LEFT,-1,px,encre)
