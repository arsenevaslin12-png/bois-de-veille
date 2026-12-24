from ed import ed
ed('outils/univers_film.gd',
('	marcheur.position.y = P.monde.sol(marcheur.position.x, marcheur.position.z) + .02\n','	marcheur.position.y = P.monde.sol(marcheur.position.x, marcheur.position.z) + P.monde.neige(marcheur.position.x, marcheur.position.z) * .55\n'),
('	marcheur.terrain(P.monde.sol)\n','	marcheur.terrain(func(x: float, z: float) -> float: return P.monde.sol(x, z) + P.monde.neige(x, z) * .55)\n'),
('/ maxf(.05, e), 0., 1.) * .3\n','/ maxf(.05, e), 0., 1.) * .34\n'),
('''	var ou: Vector3 = S[0][1] + c * 1.35 + d * (-.9 + t * .52)
	voir(sol(ou, .42) + bouge(.6), marcheur.position + d * .1 + Vector3.UP * lerpf(.30, .62, smoothstep(2., 5., t)), 40.)
''','''	# De trois quarts arrière : on voit la semelle quitter la neige et l'empreinte rester.
	var ou: Vector3 = marcheur.position - d * lerpf(1.5, 2.5, smoothstep(0., 5., t)) + c * lerpf(.95, .55, smoothstep(0., 5., t))
	voir(sol(ou, lerpf(.62, 1.0, smoothstep(0., 5., t))) + bouge(.6), marcheur.position - d * .35 + Vector3.UP * lerpf(.10, .28, smoothstep(1., 5., t)), 42.)
'''),
('	if w.etat == "plonge" and w.vol.get("t", 0.) > .60 and t > 6.8: fait["noir"] = true\n','''	var r := w.global_position.distance_to(P.moi.global_position)
	if t > 4.5 and not fait.has("noir") and (w.etat == "plonge" and w.vol.get("t", 0.) > .58 or w.etat == "frappe" and w.t < .50) and r < 3.2:
		fait["noir"] = true
		Sons.jouer("choc_mou", P.moi.tete.global_position, 7., .7, 40.)
		t = maxf(t, float(PLANS[n][1]) - .7)
'''))
ed('scripts/partie.gd',('1.1, Color(.92, .94, .98, .34)','1.1, Color(.80, .84, .90, .13)'))
ed('scripts/joueur.gd',('corps.position = Vector3(0, 0, .17 if local else 0.); corps.poser(v, dt,','corps.position = Vector3(0, 0. if local or dedans or partie.ski.chausse(id) or global_position.y - W.sol(global_position.x, global_position.z) > .2 else W.neige(global_position.x, global_position.z) * .42, .17 if local else 0.); corps.poser(v, dt,'),
('corps.terrain(W.sol) if absf(','corps.terrain(W.sol if local else func(x: float, z: float) -> float: return W.sol(x, z) + W.neige(x, z) * .42) if absf('))
