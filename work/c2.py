from ed import ed
ed('scripts/wendigo_corps.gd',('''					var pris := 1. - smoothstep(.10, .26, l - R0)
''','''					var pris := 1. - smoothstep(.10, .26, l - R0)
					if not grimpe: # à l'affût, les deux mains tiennent l'arbre du début à la fin du guet
						var f_ := 1. - fin_geste / maxf(.1, float(fiche[clip]))
						pris = smoothstep(.22 if s * w.cote < 0. else .40, .42 if s * w.cote < 0. else .62, f_) if clip.contains("_entre") else 1. - smoothstep(.12, .45, f_) if clip.contains("_sort") else 1.
'''),('''			else:
				plier("cuisse" + n[4], "jambe" + n[4], "metat" + n[4], p[id["metat" + n[4]]] + but - o)
			tourner(n, tenue * q[id[n]].inverse())
''','''			else: # les griffes des pieds mordent l'écorce, talon décollé, genou ouvert
				var s := 1. if n[4] == "G" else -1.
				var a := clampf(s * atan2(r.x, -r.z), .38, .75)
				var u := Vector3(sin(a) * s, 0., -cos(a))
				var pose_ := axe * Vector3(1, 0, 1) + Vector3.UP * o.y + u * (w.rayon_tronc + .075 + maxf(0., l - R0 - .16))
				var talon := (p[id["metat" + n[4]]] - o).length()
				plier("cuisse" + n[4], "jambe" + n[4], "metat" + n[4], pose_ + (Vector3.DOWN * .72 + u * .70).normalized() * talon)
				var m: int = id["metat" + n[4]]
				tourner("metat" + n[4], Quaternion((p[id[n]] - p[m]).normalized(), (pose_ - p[m]).normalized()))
				var sens := (_triedre(Vector3.UP * .92 - u * .38 + Vector3(s * .10, 0, 0), -u) * _triedre(Vector3.BACK, Vector3.DOWN).inverse()).get_rotation_quaternion() * rq[id[n]]
				tourner(n, (sens * q[id[n]].inverse()).normalized())
				continue
			tourner(n, tenue * q[id[n]].inverse())
'''))
t=open('../jeu/outils/gros_plans.gd',encoding='utf8').read()
t=t.replace('w.regard = pied - vers * 9. + Vector3.UP * 1.6','w.regard = pied - vers * 9. + Vector3.UP * 1.6\n				w.corps3d.oisif = 9.')
t=t.replace('''		viser(pied + vers.rotated(Vector3.UP, 1.2) * 3. + Vector3.UP * 4.2, pied + Vector3.UP * 4.1, 48.)''','''		viser(pied + vers.rotated(Vector3.UP, 1.2) * 3.4 + Vector3.UP * 4.2, pied + vers * .3 + Vector3.UP * 4.1, 58.)''')
open('../jeu/outils/gros_plans.gd','w',encoding='utf8').write(t)
