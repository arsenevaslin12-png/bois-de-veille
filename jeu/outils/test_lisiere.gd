extends SceneTree

const Bord = preload("res://scripts/lisiere_vallee.gd")

func _init() -> void:
	for fps in [30, 60, 120]:
		var dt := 1. / float(fps)
		for sens in [-1.,1.]:
			var p := Vector3(185.*sens, 2., 0.)
			var v := Vector3(23.*sens, -1., 4.)
			for i in range(fps*3):
				p += v*dt
				v = Bord.freiner(p,v,dt)
				assert(absf(p.x) < Bord.LIMITE)
				assert(v.y == -1. and v.z == 4.)
			var retour := Vector3(-4.*sens,0.,0.)
			assert(Bord.freiner(p, retour, dt) == retour)
	assert(Bord.contenir(Vector3(-250,1,206)) == Vector3(-205,1,205))
	print("OK lisière à 30, 60 et 120 Hz")
	quit()
