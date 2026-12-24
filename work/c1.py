from ed import ed
ed('scripts/wendigo_corps.gd',('''			var tenue := q[id[n]]
			if n.begins_with("main"): plier("bras" + n[4], "avant" + n[4], n, but)
			else:
''','''			var tenue := q[id[n]]
			if n.begins_with("main"):
				if clip.begins_with("gratte"): plier("bras" + n[4], "avant" + n[4], n, but)
				else:
					var pris := 1. - smoothstep(.10, .26, l - R0)
					var s := 1. if n[4] == "G" else -1.
					var a := maxf(s * atan2(r.x, -r.z), .30)
					a = lerpf(a, clampf(a, .95, 1.45) if grimpe else 1.25 if s * w.cote < 0. else 1.42, pris)
					plier("bras" + n[4], "avant" + n[4], n, but)
					if pris > .01: _empoigner(n[4], s, a, o.y, bas_, pris, .42 if grimpe else .12)
				continue
			else:
'''),('''func _paume(baie: Dictionary''','''## La main se referme sur le fût : paume à plat, puis chaque phalange suit la courbe de l'écorce.
func _empoigner(c: String, s: float, a: float, h: float, bas_: float, k: float, monte: float) -> void:
	var R := w.rayon_tronc
	var axe := func(y: float) -> Vector3: return w.to_local(fut(bas_ + y)) * Vector3(1, 0, 1) + Vector3.UP * y
	var ecorce := func(ang: float, y: float, marge: float) -> Vector3: return (axe.call(y) as Vector3) + Vector3(sin(ang) * s, 0., -cos(ang)) * (R + marge)
	var paume := .19 / (R + .04)                     # l'arc couvert par la paume
	var a0 := a - paume * .5
	var poignet: Vector3 = ecorce.call(a0, h - monte * .10, .052)
	var jointure: Vector3 = ecorce.call(a0 + paume, h + monte * .10, .046)
	plier("bras" + c, "avant" + c, "main" + c, p[id["main" + c]].lerp(poignet, k))
	var i: int = id["main" + c]
	var repos := _triedre(Vector3(.10 * s, -1., .16), Vector3(-.80 * s, 0., .45))
	var am := a0 + paume * .5
	var pose := _triedre(jointure - poignet, Vector3(-sin(am) * s, 0., cos(am)))
	var veut := (pose * repos.inverse()).get_rotation_quaternion() * rq[i]
	tourner("main" + c, Quaternion.IDENTITY.slerp((veut * q[i].inverse()).normalized(), k))
	for d in 5:
		var pouce := d == 4
		for x in ["a", "b", "c"]:
			var n := "doigt%d%s%s" % [d, x, c]
			var j: int = id[n]
			var o := p[j]
			var bout: Vector3
			if x == "c": bout = o + (q[j] * rq[j].inverse()) * (rp[j] - rp[par[j]])
			else: bout = p[id["doigt%d%s%s" % [d, "b" if x == "a" else "c", c]]]
			var long := o.distance_to(bout)
			var e: Vector3 = o - (axe.call(o.y) as Vector3)
			var ao := s * atan2(e.x, -e.z)
			if ao < -1.2: ao += TAU
			var file := (1.5 - d) * .055 + monte * .5    # les doigts s'écartent un peu
			var but: Vector3
			if pouce: but = ecorce.call(ao + .35 * long / R, o.y + long * .9, .020)
			else: but = ecorce.call(ao + long / (R + .02) * cos(file), o.y + long * sin(file), .012 if x == "c" else .024)
			_tourner_doigt(j, Quaternion.IDENTITY.slerp(Quaternion((bout - o).normalized(), (but - o).normalized()), k))

func _tourner_doigt(i: int, r: Quaternion) -> void:
	var l := [i]
	for j in range(ordre.find(i) + 1, ordre.size()):
		if par[ordre[j]] in l: l.append(ordre[j])
	var o := p[i]
	for j: int in l:
		p[j] = o + r * (p[j] - o)
		q[j] = (r * q[j]).normalized()

func _paume(baie: Dictionary'''))
ed('outils/gros_plans.gd',('"-a" % [vus, mode])','"-a" % [vus, mode])\n			viser(pied - vers * 2.2 + Vector3.UP * (h + .2), pied + Vector3.UP * h, 48.)\n			await e.img(4)\n			await e.photo("gp-tronc-%d-%s-f" % [vus, mode])')) if 0 else None
t=open('../jeu/outils/gros_plans.gd',encoding='utf8').read()
t=t.replace('''			viser(pied + vers.rotated(Vector3.UP, 1.3)''','''			viser(pied - vers * 1.9 + Vector3.UP * (1.7 if mode == "epie" else 1.2), pied + Vector3.UP * (1.5 if mode == "epie" else 1.), 50.)
			await e.img(4)
			await e.photo("gp-tronc-%d-%s-f" % [vus, mode])
			viser(pied + vers.rotated(Vector3.UP, 1.3)''')
open('../jeu/outils/gros_plans.gd','w',encoding='utf8').write(t)
