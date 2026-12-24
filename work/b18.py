from ed import ed
ed('scripts/sons.gd',('static func jouer(n: String','## Le son précis s\'il existe, sinon celui qui s\'en approche.\nstatic func ou(n: String, sinon_: String) -> String: return n if existe(n) else sinon_\nstatic func jouer(n: String'))
ed('scripts/joueur.gd',
('		if dans_eau: Sons.jouer("ruisseau", global_position, db - 6., 1.3, 20.)\n','		if dans_eau: Sons.jouer(Sons.ou("pas_eau", "plouf"), global_position, db - 2., 1., 20.)\n		elif Vector2(global_position.x - 95., global_position.z - 103.).length() < 4.: # la glace travaille sous le poids\n			Sons.jouer("pas_pierre", global_position, db - 5., 1.1, 18.)\n			if randf() < .22: Sons.jouer(Sons.ou("glace_craque", "lac"), global_position, -9., 1., 40.)\n'),
('		else: Sons.jouer("pas_neige", global_position, db, .97, 26.)\n','		else: Sons.jouer(Sons.ou("pas_neige_court", "pas_neige") if court else "pas_neige", global_position, db, .97, 26.)\n'))
ed('scripts/partie.gd',
('	if v > 1.: Sons.jouer("pas_neige", o, -12. + minf(v, 7.), .75 if larg > .06 else 1.2, 30.)','	if genre == "wendigo": Sons.jouer(Sons.ou("bete_pas", "pas_neige"), o, -9. + minf(v, 7.), 1. if Sons.existe("bete_pas") else .75, 34.)\n	elif v > 1.: Sons.jouer("pas_neige", o, -12. + minf(v, 7.), .75 if larg > .06 else 1.2, 30.)'),
('	foret.tomber(o + Vector3.UP * 3.)\n	Sons.jouer("choc_mou", o, 6., .7, 60.)\n','	foret.tomber(o + Vector3.UP * 3.)\n	Sons.jouer(Sons.ou("bete_jaillit", "choc_mou"), o, 6., 1., 80.)\n'))
ed('scripts/wendigo.gd',
('		Sons.jouer("branche",o,-3.,.85,33.)\n','		Sons.jouer(Sons.ou("griffe","branche"),o,-1.,1.,40.)\n'),
('				partie.rpc_tous("_son",["choc_mou",global_position,2.])\n				partie.neige.kick(global_position+global_basis.z*1.1','				partie.rpc_tous("_son",[Sons.ou("bete_bond","choc_mou"),global_position,3.])\n				partie.neige.kick(global_position+global_basis.z*1.1'),
('partie.rpc_tous("_son",["choc_mou",global_position,2.])\n		partie.rpc_tous("_son",["bete_grogne"','partie.rpc_tous("_son",[Sons.ou("bete_bond","choc_mou"),global_position,3.])\n		partie.rpc_tous("_son",["bete_grogne"'),
('partie.cri("bete_cri", global_position)\n	if vie>0.','partie.cri("bete_cri", global_position); partie.rpc_tous("_son",[Sons.ou("impact_chair","chair"),global_position,2.])\n	if vie>0.'))
ed('scripts/bete.gd',('			var loin:=global_position.distance_to(b.global_position)\n','			var loin:=global_position.distance_to(b.global_position)\n			if urgence and b==guide and espece=="cerf" and Sons.existe("cerf_souffle"):\n				partie.rpc_tous("_son",["cerf_souffle",global_position+Vector3.UP*1.4,-2.])\n				partie.rpc_tous("_son",["sabots",global_position,-4.])\n'))
