from ed import ed
ed('scripts/interface.gd',
('partie.ciel.env.ssao_enabled = partie.lieux.dedans(partie.moi.global_position) != ""\n','partie.ciel.env.ssao_enabled = ombre_fine or partie.lieux.dedans(partie.moi.global_position) != ""\n'),
('	var vise := echelle\n','	var vise := echelle\n	# Ombres de contact dehors seulement quand la carte graphique a vraiment de la marge.\n	if ips > 98. and echelle >= .74: ombre_fine = true\n	elif ips < 66.: ombre_fine = false\n'),
('func regler() -> void:\n','var ombre_fine := false\nfunc regler() -> void:\n'))
