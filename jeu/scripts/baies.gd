extends RefCounted
## En mètres dans les repères des GLB. Les trois vitres du comble du chalet
## donnent sur un volume fermé, sans plancher accessible aux joueurs.
## x, y, z, azimut extérieur, largeur, hauteur, hauteur du porche.
const PLANS := {
	meules = [
		[-2.8,1.415,-.04,0.,1.4,1.13,0.], [3.05,1.415,-.04,0.,1.3,1.13,0.],
		[-2.7,1.45,-7.96,PI,1.,1.,-1.14], [2.9,1.45,-7.96,PI,1.,1.,-1.14],
		[-4.46,1.415,-2.3,-PI/2,1.2,1.13,-1.14], [-4.46,1.415,-5.8,-PI/2,1.2,1.13,-1.14],
		[4.46,1.45,-2.,PI/2,1.2,1.,-1.14], [4.46,1.45,-6.,PI/2,1.2,1.,-1.14]],
	col = [
		[-2.21,1.44,-.025,0.,1.,1.15,0.], [2.21,1.44,-.025,0.,1.,1.15,0.],
		[-3.175,1.48,-2.842,-PI/2,1.36,1.15,-1.14], [3.175,1.48,-3.538,PI/2,1.36,1.15,-1.14]],
	scierie = [
		[-2.01,1.44,-.025,0.,1.,1.15,0.], [2.01,1.44,-.025,0.,1.,1.15,0.],
		[-2.975,1.48,-2.695,-PI/2,1.36,1.15,-1.14], [2.975,1.48,-3.355,PI/2,1.36,1.15,-1.14]],
	abandon = [
		[-1.71,1.44,-.025,0.,1.,1.15,0.], [1.71,1.44,-.025,0.,1.,1.15,0.],
		[-2.675,1.48,-3.087,-PI/2,1.36,1.15,-1.14], [2.675,1.48,-3.843,PI/2,1.36,1.15,-1.14]],
	poste = [
		[-2.51,1.586,3.10,0.,1.70,1.192,0.], [2.51,1.586,3.10,0.,1.70,1.192,0.],
		[-4.2,1.586,0.,-PI/2,1.676,1.192,-.55], [4.2,1.586,0.,PI/2,1.676,1.192,-.55]],
	cabane = [[-1.7,1.57,2.25,0.,1.96,1.16,-.45], [1.7,1.57,2.25,0.,1.96,1.16,-.45]]
}

## Désolidariser les vitrages, petits bois et anciens volets condamnés du
## maillage ET de la collision, avant la création des solides de Lieux.
## Le maillage importé et les bibliothèques de matériaux restent immuables.
static func preparer(nom: String, modele: Node3D) -> void:
	var volumes: Array[AABB] = []
	for a in PLANS[nom]:
		var demi := Vector3(a[4]*.5+.015,a[5]*.5+.012,.21)
		if absf(sin(a[3]))>.5: demi = Vector3(demi.z,demi.y,demi.x)
		volumes.append(AABB(Vector3(a[0],a[1],a[2])-demi,demi*2.))
	for obj in Outils.mailles(modele):
		var mesh := obj.mesh
		var neuf := ArrayMesh.new()
		if nom=="meules" and mesh.surface_get_material(0).resource_name not in ["VITRE","VERRE","CADRE"]: continue
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i)
			var a := mesh.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var m := mat.resource_name
			if m=="VITRE" or "ambre" in m: continue
			if m in ["VERRE","CADRE"] or "chêne" in m or "madriers" in m or "vert" in m:
				var reste := PackedInt32Array()
				for k in range(0,ix.size(),3):
					var c := (v[ix[k]]+v[ix[k+1]]+v[ix[k+2]])/3.
					var garder := true
					if c.y>.80 and c.y<2.1:
						for boite in volumes:
							if boite.has_point(c):
								garder=false
								break
					if garder: reste.append(ix[k]); reste.append(ix[k+1]); reste.append(ix[k+2])
				if reste.is_empty(): continue
				a[Mesh.ARRAY_INDEX]=reste
			neuf.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			neuf.surface_set_material(neuf.get_surface_count()-1,mat)
		if neuf.get_surface_count()>0: obj.mesh=neuf
		else:
			obj.get_parent().remove_child(obj)
			obj.free()

## Découpe en quatre pans du mur de collision des bâtiments procéduraux.
static func mur(g: Node3D, centre: Vector3, largeur: float, hauteur: float, epaisseur: float, baie: Vector3, l: float, h: float, lateral := false) -> void:
	var axe := Vector3.BACK if lateral else Vector3.RIGHT
	var travers := (Vector3.RIGHT if lateral else Vector3.BACK)*epaisseur
	var bas := baie.y-h*.5
	var haut := baie.y+h*.5
	Outils.solide(g,axe*largeur+travers+Vector3.UP*bas,centre+Vector3.UP*bas*.5)
	Outils.solide(g,axe*largeur+travers+Vector3.UP*(hauteur-haut),centre+Vector3.UP*(hauteur+haut)*.5)
	for s in [-1,1]:
		var t: float = (largeur-l)*.5+(centre-baie).dot(axe)*s
		Outils.solide(g,axe*t+travers+Vector3.UP*h,baie+axe*(l+t)*.5*s)
