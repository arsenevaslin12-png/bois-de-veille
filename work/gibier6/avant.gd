extends "../chutes/controle.gd"
# Mesurer le déplacement horizontal entre le début et la fin d'un appui continu.
func _tester() -> void:
	p = Partie.new()
	_sol_de_la_vallee()
	for e in ESPECES:
		var b := Bete.new(p,"cerf" if e=="biche" else e,Vector3.ZERO)
		b.biche = e=="biche"
		root.add_child(b)
		b.posture.active=false
		b.rotation=Vector3.ZERO
		for anim in ["marche","fuite"]:
			var v:float=b.S.marche if anim=="marche" else b.S.fuite
			b.jouer(anim,v/(b.S.vm if anim=="marche" else b.S.vf))
			b.ap.advance(.5)
			var ancres:=[Vector3.INF,Vector3.INF,Vector3.INF,Vector3.INF]
			var pire:=0.
			var nb:=0
			for i in 240:
				b.ap.advance(1./120.)
				b.position=Vector3(0,0,i*v/120.)
				for j in 4:
					var membre:Array=b.posture.pattes[j]
					var point:Vector3=b.sk.global_transform*b.sk.get_bone_global_pose(membre[0])*membre[2]
					if point.y>.032:
						ancres[j]=Vector3.INF
					elif ancres[j].is_finite():
						pire=maxf(pire,(point-ancres[j]).slide(Vector3.UP).length())
						nb+=1
					else: ancres[j]=point
			print("AVANT ",e," ",anim," ",v," m/s ; dérive max au repère de la sole sous 32 mm ",snappedf(pire*1000,.1)," mm, ",nb," mesures")
		b.free()
	_liberer_banc()
	quit()
