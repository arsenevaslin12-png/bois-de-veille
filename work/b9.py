from ed import ed
ed('scripts/wendigo.gd',
('partie.monde.neige(global_position.x,global_position.z)<.24 or not _cache(global_position): return false','partie.monde.neige(global_position.x,global_position.z)<.24 or _regarde(): return false'),
('func _jaillir() -> void:','''func _regarde() -> bool: # quelqu'un l'a dans les yeux
	for j: Joueur in partie.debout():
		var v_ := global_position+Vector3.UP-j.tete.global_position
		if v_.length()<8. or (-j.global_basis.z).dot(v_.normalized())>.25 and partie.vue(j.tete.global_position,global_position+Vector3.UP): return true
	return false

func _jaillir() -> void:'''),
('		if delai_flair<=0. and sens.dernier_sens','		if delai_enfoui<=0. and connu and d>9. and _s_enfouir(c): return\n		if delai_flair<=0. and sens.dernier_sens'))
