from ed import ed
ed('outils/univers_film.gd',
('	P.ski._vue(P.moi, false)\n','''	P.ski._vue(P.moi, false)
	P.ski.corps.erase(P.moi.id)
	P.moi.corps.chevilles = true
	P.moi.corps.rotation = Vector3(0, PI, 0)
	P.moi.corps.position = Vector3(0, 0, .17)
	for i in 30: P.moi.corps.poser(0., .05)
	P.moi.corps.ecrire()
'''),
('func _pose_camp() -> void:\n	super()\n','''func _pose_debout() -> void:
	super()
	P.moi.hauteur = 1.64
	P.moi.tete.position.y = 1.64
	P.moi.corps.visible = false
func _pose_boyau() -> void:
	super()
	P.moi.corps.visible = false
'''),('["loup", 4.6]','["loup", 4.0]'))
