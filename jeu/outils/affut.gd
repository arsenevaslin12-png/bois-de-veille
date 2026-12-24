extends RefCounted
## Quatre rencontres de gibier et quatre petits animaux. Individus, sites,
## position de l'observateur, heure et délai tirés avant lecture des images.
func lancer(e: Node) -> void:
	var p: Partie=e.P
	var f=p.petite_faune
	var r:=RandomNumberGenerator.new()
	r.seed=int(p.arg.get("graine","226713"))
	seed(r.seed+5)
	f._r.seed=r.seed+7
	var j:=p.moi
	j.visible=false
	j.set_physics_process(false)
	j.mort=true
	p.interface.visible=false
	p.interface.qualite=2
	p.interface.regler()
	p.cam.make_current()
	p.ciel.vitesse=0.
	p.wendigo.etat="film"
	p.wendigo.visible=false
	p.get_window().content_scale_size=Vector2i(1920,1080)
	p.get_viewport().scaling_3d_scale=1.
	p.get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	p.get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	var gros:=["cerf","sanglier","loup","renard","lievre"]
	var petit:=["mesange","corneille","pic","ecureuil"]
	gros.shuffle()
	petit.shuffle()
	for i in 8:
		var az:=r.randf_range(-PI,PI)
		p.ciel.heure=r.randf_range(8.7,16.3)
		var attente:=r.randi_range(18,44)
		var sujet: String
		var point:=Vector3.ZERO
		var cible: Node3D
		var vise:=Vector3.ZERO
		if i%2==0:
			sujet=gros.pop_back()
			var groupe:=p.betes.filter(func(b):return b.espece==sujet)
			var b: Bete=groupe[r.randi_range(0,groupe.size()-1)]
			cible=b
			vise=b.global_position+Vector3.UP*float(b.S.h)
			for k in 80:
				var dist:=r.randf_range(3.35,6.65) if b.S.l>=1. else r.randf_range(2.4,4.2)
				point=vise+Vector3.BACK.rotated(Vector3.UP,az+2.39996*k)*dist
				point.y=p.monde.sol(point.x,point.z)+1.64
				# Garder un angle de terrain aléatoire où l'on peut examiner la tête et les appuis.
				var avant:=b.global_basis.z.normalized()
				if (point-vise).normalized().dot(avant)<-.48: continue
				if not _libre(p,point) or not _ligne(p,point,vise+avant*float(b.S.l)*.45): continue
				if absf(point.y-vise.y)<2. and p.troncs(point,.62).is_empty() and _ligne(p,point,vise) and not p.monde.interdit(point.x,point.z,.4): break
			p.cam.fov=clampf(rad_to_deg(2.*atan(float(b.S.l)*1.35/point.distance_to(vise))),26.,64.)
		else:
			sujet=petit.pop_back()
			for k in 28:
				var x:=r.randf_range(-161.,161.)
				var z:=r.randf_range(-161.,161.)
				point=Vector3(x,p.monde.sol(x,z)+1.64,z)
				if p.monde.interdit(x,z,.6) or not p.troncs(point,1.05).is_empty() or not _libre(p,point): continue
				j.global_position=point-Vector3.UP*1.64
				p.cam.position=point
				p.cam.rotation=Vector3(0,az,0)
				p.cam.fov=76.
				f.vider()
				await e.img(19)
				var eligibles:Array=f.animaux.filter(func(a): return a.espece==sujet and a.etat in ["perche","pause","grimpe"] and a.noeud.global_position.distance_to(point)<12. and _ligne(p,point,a.noeud.global_position+Vector3.UP*.04))
				if eligibles.is_empty(): continue
				cible=eligibles[r.randi_range(0,eligibles.size()-1)].noeud
				vise=cible.global_position+Vector3.UP*.062
				break
			if not cible:
				push_error("Aucun perchoir accessible pour "+sujet)
				return
			p.cam.fov=clampf(rad_to_deg(2.*atan((.38+float(f.TAILLE[sujet]))/point.distance_to(vise))),7.5,38.)
		j.global_position=point-Vector3.UP*1.64
		p.cam.position=point
		p.cam.look_at(vise)
		p.monde.suivre(point)
		p.cam.reset_physics_interpolation()
		for q in attente:
			await e.img(1)
			vise=vise.lerp(cible.global_position+Vector3.UP*(float(cible.S.h) if cible is Bete else .062),.22)
			p.cam.look_at(vise)
		print("AFFUT ",i," ",sujet," depuis ",point," à ",p.ciel.heure," h, distance ",point.distance_to(vise))
		if cible is Bete: print("POSE ",sujet," ",cible.etat," vitesse ",snappedf(cible.v,.01)," m/s, animation ",cible.cour)
		await e.photo("affut-%02d"%i)

# Un rayon visuel seul ignore le cas où l'œil est déjà dans un bloc.
func _libre(p:Partie,oeil:Vector3) -> bool:
	var requete:=PhysicsShapeQueryParameters3D.new()
	var volume:=SphereShape3D.new()
	volume.radius=.38
	requete.shape=volume
	requete.transform.origin=oeil
	requete.collision_mask=1
	return p.get_world_3d().direct_space_state.intersect_shape(requete,1).is_empty()

func _ligne(p:Partie,oeil:Vector3,cible:Vector3) -> bool:
	if not p.vue(oeil,cible): return false
	var a:=Vector2(oeil.x,oeil.z)
	var d:=Vector2(cible.x,cible.z)-a
	var distance:=d.length()
	d=d.normalized()
	for arbre in p.troncs(oeil,distance+1.):
		var r:=Vector2(arbre.x,arbre.y)-a
		if r.dot(d)<=0. or r.dot(d)>=distance-.34: continue
		if absf(r.cross(d))<arbre.z+.28: return false
	return true
