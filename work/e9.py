from ed import ed
ed('scripts/secte.gd',('const BILLETS := [','var BILLETS := ['))
ed('scripts/partie.gd',('var remous := Remous.new()\n','var remous := Remous.new()\nvar anselme := FauxAmi.new()\nvar memoire := Memoire.new()\n'),
('	carnage.vider()\n	carnage.debut()\n','	carnage.vider()\n	carnage.debut()\n	if not anselme.P:\n		anselme.installer(self)\n		add_child(anselme)\n		add_child(memoire)\n		memoire.installer(self)\n	anselme.vider()\n'),
('	carnage.actualiser(dt)\n','	carnage.actualiser(dt)\n	anselme.actualiser(dt)\n'),
('	prises.actions(j,aj)\n','	prises.actions(j,aj)\n	anselme.actions(j,aj)\n'),
('	if k == "creuser":\n','	if k == "ami":\n		anselme.demander(a, j)\n		return\n	if k == "creuser":\n'),
('	if d.has("viande"):\n		moi.viande += d.viande\n','	if d.has("ragout"):\n		moi.faim = minf(100., moi.faim + 55.)\n		moi.chaleur = minf(100., moi.chaleur + 18.)\n		interface.dire("C\'est bon. C\'est même très bon.")\n	if d.has("viande"):\n		moi.viande += d.viande\n'))
t=open('../jeu/outils/gros_plans.gd',encoding='utf8').read()
t+='''func memoire() -> void:
	for i in P.memoire.morts.size():
		var h: Humain = P.memoire.morts[i]
		var f := h.global_basis.z.normalized()
		if Grottes.dans(h.global_position): continue
		viser(h.global_position + f.rotated(Vector3.UP, .5) * 1.9 + Vector3.UP * 1.0, h.global_position + Vector3.UP * .45, 48.)
		await e.img(8)
		await e.photo("gp-memoire-%d" % i)
	var a = P.anselme
	e.heure(11.)
	a.o.position = a._perron(1.)
	a.o.visible = true
	a.regard = a.o.position + Vector3(2, 1.5, 3)
	for i in 80: a.o.marcher(0., .033, P.monde, 9., 1., 0., true, Vector3(0, 0, 3))
	var d: Vector3 = a.o.global_basis.z.normalized()
	viser(a.o.position + d.rotated(Vector3.UP, -.4) * 2. + Vector3.UP * 1.6, a.o.position + Vector3.UP * 1.25, 50.)
	await e.img(8)
	await e.photo("gp-memoire-anselme")
'''
open('../jeu/outils/gros_plans.gd','w',encoding='utf8',newline='\n').write(t)
