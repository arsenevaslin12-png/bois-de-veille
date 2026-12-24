def rep(f,*q):
    t=open(f,encoding='utf8',newline='').read(); nl='\r\n' if '\r\n' in t else '\n'; t=t.replace('\r\n','\n')
    for a,b in q: assert t.count(a)==1,(f,a[:90],t.count(a)); t=t.replace(a,b)
    open(f,'w',encoding='utf8',newline='').write(t.replace('\n',nl))
rep('jeu/scripts/wendigo_corps.gd',("	if w.secoue > .01: tourner(","""	# Plus l'arbre est gros, plus il doit se pencher pour voir : la tête sort toujours du même pas.
	penche = lerpf(penche, 0. if not clip.begins_with("epie") else clampf(w.rayon_tronc - R0 + .20, .06, .52) * (smoothstep(.35, .85, 1. - fin_geste / float(fiche[clip])) if clip.begins_with("epie_entre") else 1. - smoothstep(0., .4, 1. - fin_geste / float(fiche[clip])) if clip.begins_with("epie_sort") else 1.), 1. - exp(-dt * 12.))
	if penche > .003:
		glisser("bassin", Vector3.RIGHT * w.cote * penche)
		tourner("thorax", Quaternion(Vector3.BACK, -w.cote * penche * .22))
	if w.secoue > .01: tourner("""),("func _silhouette(_dt: float) -> void:","var penche := 0.\nfunc _silhouette(dt: float) -> void:"))
rep('jeu/outils/sauvage_film.gd',("	cam.current = true\n	cam.global_position = a\n","	cam.current = true\n	P.moi.visible = false\n	cam.global_position = a\n"),
("	P.moi.lampe_on = false\n	P.moi.accroupi = false\n	call(","	P.moi.lampe_on = false\n	P.moi.accroupi = false\n	P.moi.visible = true\n	call("),
("if n in [0, 8, 11] else 0.","if n in [0, 8] else 1. if n == 11 else 0."),
("	voir(sol(arbre_a.pied + v * 6.6 + cote * 2.4, 1.05) + bouge(1.)","""	if une("vue"):
		var m := 1e9
		for i in 36:
			var q := v.rotated(Vector3.UP, i * TAU / 36.)
			var c := sol(a + q * 4.7, 1.0)
			var nt: float = absf(angle_difference(i * TAU / 36., .45)) + R.arbres_sur(c, a, .9) * 4. + (5. if P.monde.interdit(c.x, c.z, .5) else 0.) + absf(c.y - a.y - 1.) * 1.6
			if nt < m: m = nt; fait["d"] = c
	voir(fait.d + bouge(1.)"""))
