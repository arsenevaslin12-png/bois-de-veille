class_name Remous
extends Node
## Une patte, une botte, une pierre entre dans l'eau : gerbe, ronds qui partent dans le courant, écume qui reste.
const NB := 12
var P: Partie
var l: Array = []
var _suivi := {}
func installer(p: Partie) -> void:
	P = p
	name = "Remous"
func vider() -> void:
	l = []
	_suivi = {}
func toucher(o: Vector3, force: float, elan := Vector3.ZERO) -> void:
	var h := P.monde.eau(o.x, o.z)
	if h < -1e8: return
	o.y = h
	l.append([o, 0., clampf(force, .1, 1.)])
	if l.size() > NB: l.pop_front()
	if force < .3 or not P.moi or P.moi.global_position.distance_to(o) > 40.: return
	Effets.eclabousse(P, o, elan, force)
## Un pied dans l'eau, à chaque image : on ne marque qu'à l'entrée, puis un sillage régulier.
func pied(cle: String, o: Vector3, v: Vector3, poids: float) -> bool:
	var h := P.monde.eau(o.x, o.z)
	var dedans := h > -1e8 and o.y < h + .03
	var s: Dictionary = _suivi.get(cle, {})
	if not dedans:
		if s.size(): # il ressort en ruisselant
			_suivi.erase(cle)
			Effets.egoutte(P, o, v)
		return false
	if s.is_empty():
		_suivi[cle] = {t = 0., o = o}
		toucher(o, poids * clampf(.45 + maxf(0., -v.y) * .25 + Vector2(v.x, v.z).length() * .10, .3, 1.), v)
		Sons.jouer("plouf" if poids > .7 else Sons.ou("pas_eau", "plouf"), o, lerpf(-9., 2., poids), lerpf(1.2, .8, poids), 40.)
		return true
	s.t += get_process_delta_time()
	if s.t > .16 and (s.o as Vector3).distance_to(o) > .10:
		s.t = 0.
		s.o = o
		toucher(o, .24 * poids + .02, v)
	return true
func actualiser(dt: float) -> void:
	for x in l: x[1] += dt
	l = l.filter(func(x): return x[1] < 3.6)
	var m := P.monde.mat_eau
	if not m: return
	var a := PackedVector4Array()
	var f := PackedFloat32Array()
	for i in NB:
		a.append(Vector4(l[i][0].x, l[i][0].y, l[i][0].z, l[i][1]) if i < l.size() else Vector4.ZERO)
		f.append(l[i][2] if i < l.size() else 0.)
	m.set_shader_parameter("remous", a)
	m.set_shader_parameter("remous_f", f)
