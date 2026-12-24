extends RefCounted
## Mesurer les extrémités animées du squelette et le déplacement du nœud de jeu.
## Aucun rendu n'est nécessaire. Les planches de diagnostic utilisent les mêmes os.
func lancer(e:Node)->void:
	var f=e.P.petite_faune
	var formes=f._formes
	var atelier:=Node3D.new()
	f.add_child(atelier)
	var avant:bool=f.silence
	var fuite:float=f._fuite
	f.silence=false
	f._fuite=8.
	for espece in formes.CADENCE:
		var b:Dictionary=formes.creer(espece,atelier)
		b.noeud.show()
		var sk:Skeleton3D=b.sk
		var taille:float=formes.ECHELLE[espece]
		var rythme:float=formes.CADENCE[espece]
		var triangles:=[]
		var propre:=true
		for d in [.1,taille*17.+2.1,100.]:
			formes.niveau(b,d)
			var m:ArrayMesh=b.mailles[0].mesh
			triangles.append(m.surface_get_array_index_len(0)/3)
			for morceau in b.mailles:
				var a:Array=morceau.mesh.surface_get_arrays(0)
				var poids:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
				var os:PackedInt32Array=a[Mesh.ARRAY_BONES]
				for i in range(0,poids.size(),4):
					var somme:=0.
					for j in 4:
						somme+=poids[i+j]
						if os[i+j]>=sk.get_bone_count(): propre=false
					if absf(somme-1.)>.0002: propre=false
		e.verification(propre and triangles[0]>triangles[1] and triangles[1]>triangles[2],"%s, poids et LOD du corps %s"%[espece,triangles])
		formes.niveau(b,.1)
		if espece in ["ecureuil","souris"]:
			var maxi:=0.
			formes.studio(b,0.,false)
			var repos:=sk.get_bone_global_pose(b.os.bout).origin
			var extension:=0.
			var separation:=0.
			for i in 48:
				formes.studio(b,i/(48.*rythme),true)
				var patte:=sk.get_bone_global_pose(b.os.maind).origin
				maxi=maxf(maxi,patte.distance_to(b.points.maind))
				var opposee:=sk.get_bone_global_pose(b.os.maing).origin
				separation=maxf(separation,absf(patte.z-opposee.z))
				extension=maxf(extension,sk.get_bone_global_pose(b.os.bout).origin.z-repos.z)
			if espece=="ecureuil":
				e.verification(extension>.135 and separation>.021,"écureuil, panache déroulé de %.1f mm et griffes décalées de %.1f mm"%[extension*1000.,separation*1000.])
			e.verification(maxi>taille*.1,"%s, excursion de la patte antérieure %.1f mm"%[espece,maxi*1000.])
			continue
		var duree:=3./rythme+1.18
		var pas:=1./(rythme*80.)
		var origine:=Vector3(-1.,1.4,0.)
		var but:=Vector3(-1.,1.6,-7.)
		b.noeud.global_position=origine
		b.merge({depart=origine,arbre=-1,repas=true,nid=but,phase=.3,roule=.12,etat="vol",duree=duree,action=0.,controle_a=origine+Vector3(0.,2.,-2.),controle_b=but+Vector3(.4,1.3,1.1),axe_depart=Basis.IDENTITY})
		var inf:=INF
		var sup:=-INF
		var ancien:=0.
		var pente:=0.
		var cretes:=0
		var flexion:=0.
		var plane:=0.
		var vitesse:=0.
		var derniere:=0.
		var i:=0
		var convergent:=true
		var ailes_plaquees:=false
		var reprise:=false
		while b.etat=="vol" and i<2500:
			i+=1
			var pos:Vector3=b.noeud.global_position
			var dt:=minf(pas,duree-b.action+.0000001)
			f._oiseau(b,dt)
			var distance:=pos.distance_to(b.noeud.global_position)
			var changement:float=distance/dt
			vitesse=maxf(vitesse,changement)
			derniere=changement
			var bout:=sk.get_bone_global_pose(b.os.pointesd).origin
			var epaule:=sk.get_bone_global_pose(b.os.brasd).origin
			var gauche:=sk.get_bone_global_pose(b.os.pointesg).origin
			var y:=bout.y-epaule.y
			convergent=convergent and bout.is_finite() and gauche.is_finite() and absf(gauche.y-bout.y)<.001
			if i<=240:
				if pente>0. and y<ancien: cretes+=1
				pente=y-ancien
				ancien=y
				inf=minf(inf,y)
				sup=maxf(sup,y)
				flexion=maxf(flexion,sk.get_bone_pose_rotation(b.os.poignetd).get_angle())
			if b.action>=3.65/rythme and duree-b.action>.48:
				if espece=="pic":
					if b.ouverture<.022: ailes_plaquees=true
					if ailes_plaquees and b.ouverture>.975: reprise=true
				else: plane=maxf(plane,absf(y))
		print("ENVOL ",espece," crêtes = ",cretes," débattement mm = ",snappedf(1000.*(sup-inf),.1)," vitesse max/contact = ",snappedf(vitesse,.01),"/",snappedf(derniere,.01))
		e.verification(convergent and cretes==3 and sup-inf>taille and flexion>.12,"%s, trois poussées et poignets articulés"%espece)
		if espece=="pic":
			e.verification(ailes_plaquees and reprise,"pic, vol balistique à ailes plaquées et reprise sans arrêt")
		e.verification((espece=="pic" or plane<(sup-inf)*.36) and b.etat=="perche" and b.noeud.global_position.distance_to(but)<.001 and derniere<vitesse*.1 and not b.mailles[1].visible,"%s, plané, freinage et repli au point prévu"%espece)
	f.silence=avant
	f._fuite=fuite
	atelier.free()
