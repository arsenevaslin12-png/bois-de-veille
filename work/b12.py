from ed import ed
ed('scripts/encolure.gd',
('var pointe := Vector3.ZERO\n','var pointe := Vector3.ZERO\nvar poitrail := 0.   # l\'avant-main descend avec le cou, les antérieurs fléchissent\nconst PLONGE := {cerf = .27, loup = .24, renard = .22, sanglier = .10, lievre = .14}\n'),
('	post.poids = clampf(moyen, 0., 1.)\n','	post.poids = clampf(moyen, 0., 1.)\n	poitrail = float(PLONGE[b.espece]) * f[0] * (1. - b.couché)\n'),
('-.6, 1.15)','-.6, .80)'),
('if b.espece == "cerf" and o.y > plafond: continue','if o.y > plafond + (0. if b.espece == "cerf" else .02): continue'),
('	if bas_ > .02:\n','	if bas_ > .02 and b.espece != "lievre":\n'))
ed('scripts/foulee.gd',('	# Respiration thoracique discrète','	if b.posture and b.posture.encolure: _tourner(dos,Vector3.RIGHT,b.posture.encolure.poitrail)\n	# Respiration thoracique discrète'))
