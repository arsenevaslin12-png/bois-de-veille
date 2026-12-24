from ed import ed
ed('scripts/wendigo_corps.gd',('	if w.partie.prises.sous():\n		vise = Prises.FOND\n','	var sous := w.partie.prises.sous()\n	if sous != cache_tete: # sous la neige, seul le bras doit dépasser\n		cache_tete = sous\n		for x in Outils.mailles(modele): if x != corps_m: x.visible = not sous\n	if sous:\n		vise = Prises.FOND\n'),('var penche := 0.\n','var cache_tete := false\nvar penche := 0.\n'))
ed('outils/prises.gd',('	for b in P.betes: b.visible = false\n','	for b in P.betes: b.queue_free()\n	P.betes.clear()\n'))
