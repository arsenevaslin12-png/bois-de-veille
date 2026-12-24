def rep(f,*q):
    t=open(f,encoding='utf8',newline='').read(); nl='\r\n' if '\r\n' in t else '\n'; t=t.replace('\r\n','\n')
    for a,b in q: assert t.count(a)==1,(f,a[:90],t.count(a)); t=t.replace(a,b)
    open(f,'w',encoding='utf8',newline='').write(t.replace('\n',nl))
rep('jeu/scripts/wendigo.gd',("not partie.troncs(but_,.6).is_empty()","not partie.troncs(but_,1.15).is_empty()"))
rep('jeu/outils/sauvage_film.gd',("cote * .55 + Vector3.UP * 2.0","cote * .55 + Vector3.UP * 2.35"),("cote * lerpf(1.7, .85, smoothstep(0., 3., t)) + Vector3.UP * 1.65","cote * lerpf(1.7, .85, smoothstep(0., 3., t)) + Vector3.UP * 1.95"),
("	var a: Vector3 = sol(arbre_a.pied + v * 2.1 + cote * 1.7, -.05)\n","""	if une("ou"):
		var mieux := 1e9
		for i in 40: for d in [2.4, 3.2, 4.]:
			var q := sol(arbre_a.pied + v.rotated(Vector3.UP, i * TAU / 40.) * d, -.05)
			var nq: float = P.troncs(q, 2.4).size() * 2. + absf(q.y - arbre_a.pied.y) + (6. if P.monde.interdit(q.x, q.z, .8) else 0.) + d * .1
			for k in 24:
				var c := sol(q + Vector3.BACK.rotated(Vector3.UP, k * TAU / 24.) * 5., 1.05)
				var nt: float = nq + R.arbres_sur(c, q, 1.5) * 3. + (5. if P.monde.interdit(c.x, c.z, .5) else 0.) + absf(c.y - q.y - 1.) * 1.5 + (2. if (c - q).normalized().dot((arbre_a.pied - q).normalized()) > .2 else 0.)
				if nt < mieux: mieux = nt; fait["a"] = q; fait["d"] = c
		w.rotation.y = atan2(fait.d.x - fait.a.x, fait.d.z - fait.a.z)
	var a: Vector3 = fait.a
"""),
("			w.rotation.y = cap + .3\n",""))
t=open('jeu/outils/sauvage_film.gd',encoding='utf8',newline='').read(); a=t.index('	if une("vue"):\n		var m := 1e9\n		for i in 36:'); b=t.index('	voir(fait.d + bouge(1.)'); t=t[:a]+t[b:]; open('jeu/outils/sauvage_film.gd','w',encoding='utf8',newline='').write(t)
