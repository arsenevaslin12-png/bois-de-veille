extends RefCounted
## Mesure sur les vrais sommets pondérés, après modification du squelette.
## Le banc est horizontal. La neige, le dévers et la chute sont testés à part.
const ESPECES := ["cerf","biche","loup","renard","sanglier","lievre"]
const N := 96

func tester(essai) -> void:
	var conforme:=mesurer(essai.P,essai.P.get_tree().root,essai.P.arg.sortie)
	essai.verification(conforme,"allures : 6 morphologies × 3 vitesses, quatre soles à moins de 15 mm de dérive")

func _echantillons(b:Bete) -> Array:
	var liste:=[[],[],[],[]]
	var sk:=b.sk
	for mesh in Outils.mailles(b.modele):
		if not mesh.skin: continue
		var ids:=[]
		var initial:=[]
		for j in mesh.skin.get_bind_count():
			var nom:=mesh.skin.get_bind_name(j)
			var id:=sk.find_bone(nom) if nom!="" else mesh.skin.get_bind_bone(j)
			ids.append(id)
			initial.append(b.modele.global_transform.affine_inverse()*sk.global_transform*sk.get_bone_global_rest(id)*mesh.skin.get_bind_pose(j))
		for surface in mesh.mesh.get_surface_count():
			var a:=mesh.mesh.surface_get_arrays(surface)
			var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var ind:PackedInt32Array=a[Mesh.ARRAY_BONES]
			var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
			var n:=int(ind.size()/v.size())
			for k in v.size():
				var point:=Vector3.ZERO
				var maxi:=-1.
				var dominant:=-1
				for l in n:
					var j:=n*k+l
					if w[j]>maxi:
						maxi=w[j]
						dominant=ids[ind[j]]
					point+=(initial[ind[j]]*v[k])*w[j]
				if point.y>.025: continue
				var nom:=String(sk.get_bone_name(dominant))
				var i:=-1
				if nom.begins_with("front") or nom.begins_with("rear"):
					i=(0 if nom.begins_with("front") else 2)+(1 if nom.ends_with(".R") else 0)
				elif nom.begins_with("pied") or nom.begins_with("jambe"):
					i=int(nom.right(1))
				if i<0: continue
				var contributions:=[]
				for l in n:
					var j:=n*k+l
					if w[j]>.0: contributions.append([ids[ind[j]],mesh.skin.get_bind_pose(ind[j])*v[k],w[j]])
				liste[i].append([point.y,contributions])
	for i in 4:
		liste[i].sort_custom(func(a,c): return a[0]<c[0])
		# Huit points de peau à suivre sans resélection au cours de l'appui.
		liste[i].resize(mini(8,liste[i].size()))
	return liste

func _point(b:Bete,sommet:Array) -> Vector3:
	var p:=Vector3.ZERO
	var masse:=.0
	for poids in sommet[1]:
		p+=(b.sk.get_bone_global_pose(poids[0])*poids[1])*poids[2]
		masse+=poids[2]
	return b.sk.global_transform*(p/masse)

func mesurer(partie:Partie,parent:Node,dossier:String) -> bool:
	var csv:=FileAccess.open(dossier+"/allures.csv",FileAccess.WRITE)
	if not csv: return false
	csv.store_csv_line(["espece","vitesse_m_s","foulee_m","pied","poses_en_charge","derive_max_mm","ecart_sol_max_mm","suspension_images"])
	var conforme:=true
	for e in ESPECES:
		var b:=Bete.new(partie,"cerf" if e=="biche" else e,Vector3.ZERO)
		b.biche=e=="biche"
		parent.add_child(b)
		b.rotation=Vector3.ZERO
		var points:=_echantillons(b)
		for v:float in [b.S.marche,b.S.fuite*.49,b.S.fuite]:
			var longueur:=b.longueur_cycle(v)
			var ancres:=[[],[],[],[]]
			var mesures:=[0,0,0,0]
			var derive:=[.0,.0,.0,.0]
			var hauteur:=[.0,.0,.0,.0]
			var en_l_air:=0
			for k in range(2*N):
				var t:=float(k)/N
				b.position=Vector3(0,0,longueur*t)
				b.poser_cycle(v,t)
				# Pas de rendu nécessaire. On évalue le même modificateur que
				# Skeleton3D, avant que le moteur ne restaure la pose de base.
				b.posture._process_modification()
				var sol:=false
				for i in 4:
					if points[i].is_empty():
						conforme=false
						continue
					if not b.posture.foulee.contacts[i]:
						ancres[i].clear()
						continue
					sol=true
					var bas:=INF
					for j in points[i].size():
						var point:=_point(b,points[i][j])
						bas=minf(bas,point.y)
						if j==ancres[i].size(): ancres[i].append(point)
						var d:Vector3=point-ancres[i][j]
						derive[i]=maxf(derive[i],d.slide(Vector3.UP).length()*1000.)
					hauteur[i]=maxf(hauteur[i],absf(bas)*1000.)
					mesures[i]+=1
				if not sol: en_l_air+=1
			for i in 4:
				csv.store_csv_line(PackedStringArray([e,v,longueur,i,mesures[i],derive[i],hauteur[i],en_l_air]))
			var ok:bool=mesures.min()>=12 and derive.max()<15. and hauteur.max()<22. and (v<b.S.fuite or en_l_air>0)
			print("ALLURES ",e," ",snappedf(v,.01)," m/s | appuis ",mesures," dérive max %.3f mm, écart sol %.2f mm, suspension %d/%d "%[derive.max(),hauteur.max(),en_l_air,2*N],"OK" if ok else "ÉCHEC")
			conforme=conforme and ok
		b.free()
	csv.close()
	return conforme
