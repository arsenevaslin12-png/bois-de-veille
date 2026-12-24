extends "../chutes/controle.gd"
func _tester() -> void:
	p=Partie.new()
	_sol_de_la_vallee()
	var banc:=preload("res://outils/allures.gd").new()
	var ok:=banc.mesurer(p,root,OS.get_cmdline_user_args()[0])
	_liberer_banc()
	quit(0 if ok else 1)
