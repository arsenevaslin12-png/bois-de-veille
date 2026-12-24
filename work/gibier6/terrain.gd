extends "../chutes/controle.gd"
## Série indépendante des planches. L'animal démarre, accélère puis freine en courbe
## sur la carte de la vallée. On passe par Bete.montrer au lieu de poser_cycle.
const DT:=1./60.
func _tester()->void:
	seed(23122026)
	p=Partie.new()
	_sol_de_la_vallee()
	var banc:=preload("res://outils/allures.gd").new()
	var tableau:=FileAccess.open(OS.get_cmdline_user_args()[0]+"/appuis-terrain.csv",FileAccess.WRITE)
	tableau.store_csv_line(["espece","image","vitesse","patte","contact","derive_mm"])
	for e in ESPECES:
		var b:=Bete.new(p,"cerf" if e=="biche" else e,Vector3.ZERO)
		b.biche=e=="biche"
		root.add_child(b)
		b.rotation=Vector3.ZERO
		b.position=Vector3(26.,0.,-37.)
		var points:=banc._echantillons(b)
		var maximum:=.0
		var distances:=PackedFloat32Array()
		var ancres:=[[],[],[],[]]
		var nb:=0
		var precedents:=[.0,.0,.0,.0]
		for k in range(330):
			p.t_jeu=k*DT
			b.v=float(b.S.fuite)*smoothstep(10.,94.,k)*(1.-smoothstep(213.,309.,k))
			b.etat="fuit" if b.v>float(b.S.marche) else "va" if b.v>.05 else "broute"
			b.rotation.y=.72*sin(p.t_jeu*.91)
			b.position+=b.global_basis.z.normalized()*b.v*DT
			b.position.y=p.monde.sol(b.position.x,b.position.z)+p.monde.neige(b.position.x,b.position.z)*.87
			b.dernier_pas=Vector3.INF
			b.montrer(DT)
			b.ap.advance(DT)
			b.posture._process_modification()
			for i in 4:
				if not b.posture.foulee.contacts[i]:
					ancres[i].clear()
					continue
				var mouvement:=.0
				for j in points[i].size():
					var point:=banc._point(b,points[i][j])
					if j==ancres[i].size(): ancres[i].append(point)
					var ecart:Vector3=point-ancres[i][j]
					mouvement=maxf(mouvement,ecart.slide(Vector3.UP).length()*1000.)
				tableau.store_csv_line(PackedStringArray([e,k,b.v,i,b.posture.foulee.contacts[i],mouvement]))
				distances.append(mouvement)
				if mouvement>=15.:nb+=1
				maximum=maxf(maximum,mouvement)
				precedents[i]=mouvement
		distances.sort()
		print("VIRAGE ",e," ",distances.size()," appuis mesurés dont ",nb," hors tolérance, max %.3f mm, p95 %.3f mm"%[maximum,distances[int(.95*distances.size())]])
		if maximum>=15. or distances.size()<100: erreurs+=1
		b.free()
	tableau.close()
	_liberer_banc()
	quit(1 if erreurs else 0)
