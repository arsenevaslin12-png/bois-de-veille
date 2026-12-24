extends SceneTree
## Exercice dans la vraie forêt. La caméra est fixe sauf les changements de site
## explicites, la simulation avance à 60 Hz. Aucun chiffre de fluidité.
class Cadre extends Node3D:
	var monde := Monde.new()
	var lieux := Lieux.new()
	var ciel := Ciel.new()
	var moi = null

var p := Cadre.new()
var cam := Camera3D.new()
var petite := preload("res://scripts/petite_faune.gd").new()
var vus := {}
var observation := {}
var dossier: String
var images := false
var n := 0

func _initialize() -> void:
	dossier=ProjectSettings.globalize_path("res://../work/petite_faune/controle/")
	DirAccess.make_dir_recursive_absolute(dossier)
	images=DisplayServer.get_name()!="headless"
	demarrer.call_deferred()

func photo(nom: String) -> void:
	if not images: return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(dossier+nom+".jpg",.94)

func avancer(nombre: int, alerte := false) -> void:
	for i in nombre:
		petite.actualiser(1./60.,alerte)
		for b in petite.animaux:
			if b.noeud.visible:
				vus[b.espece+"."+b.etat]=true
				if not b.noeud.global_transform.is_finite(): push_error("Transformation invalide "+b.espece)
			if b.espece=="ecureuil" and b.etat=="grimpe":
				observation[b.arbre]=[b.angle,b.hauteur]
		if i%12==0: await process_frame

func placer(o: Vector3, dir: Vector3, h: float) -> void:
	cam.global_position=o
	cam.look_at(o+dir)
	p.ciel.heure=h
	p.ciel.maj()
	p.lieux.maj(p.ciel.nuit(),0.)
	p.monde.suivre(o)
	await physics_frame
	await process_frame

func demarrer() -> void:
	root.add_child(p)
	p.add_child(Sons.new())
	p.add_child(p.monde)
	p.add_child(p.ciel)
	p.ciel.vitesse=0.
	p.add_child(p.lieux)
	p.lieux.construire(p.monde)
	p.monde.sousbois(p.lieux)
	p.add_child(cam)
	cam.current=true
	cam.near=.023
	cam.fov=76.
	p.add_child(petite)
	petite.installer(p)
	petite._r.seed=931
	var angle: float=p.lieux.L.meules.a
	var dir := Basis(Vector3.UP,angle)*Vector3.FORWARD
	var origine: Vector3=p.lieux.L.meules.porte-dir*2.2
	origine.y=p.monde.sol(origine.x,origine.z)+1.64
	await placer(origine,dir,10.)
	await avancer(21)
	print("Départ ",origine, " cap ",dir)
	for b in petite.animaux:
		print(b.espece," ",b.etat," à ",snappedf(b.noeud.global_position.distance_to(origine),.1)," m ",b.arbre)
	await photo("depart")
	if images:
		for b in petite.animaux:
			if b.etat not in ["perche","pause"] or b.espece in ["souris","rapace"]: continue
			var o: Vector3=b.noeud.global_position
			var cote := (origine-o).normalized()
			if b.espece in ["ecureuil","pic"]: cote=cote.rotated(Vector3.UP,1.1)
			cote.y=.13
			cam.global_position=o+cote.normalized()*(.91 if b.espece=="mesange" else 1.24)
			cam.look_at(o+Vector3.UP*.075)
			cam.fov=37.
			n+=1
			for i in 4: await process_frame
			await photo("perchoir%d_%s"%[n,b.espece])
		cam.fov=76.
		await placer(origine,dir,10.)
		petite.tir(origine)
		await avancer(12)
		await photo("envol")
		var vol: Node3D=petite.animaux[0].noeud
		cam.global_position=vol.global_position+vol.global_basis*Vector3(1.16,.85,-2.16)
		cam.fov=39.
		cam.look_at(vol.global_position+Vector3.UP*.1)
		for i in 4: await process_frame
		await photo("ailes")
		var sol: Vector3=p.lieux.vers("abandon", Vector3(.1,1.52,-.65))
		await placer(sol, p.lieux.vers("abandon",Vector3(0.,0.,-2.5))-sol,13.)
		await avancer(52)
		var souris: Node3D=petite.animaux[-2].noeud
		cam.global_position=souris.global_position+Vector3(.32,.14,-.38)
		cam.look_at(souris.global_position+Vector3.UP*.03)
		for i in 4: await process_frame
		await photo("souris")
		await placer(origine,dir,17.)
		p.ciel.heure=22.
		await avancer(354)
		p.ciel.heure=16.
		p.ciel.maj()
		for b in petite.animaux:
			if b.espece=="chouette" and b.etat=="perche":
				cam.global_position=b.noeud.global_position-b.noeud.global_basis.z*1.21+Vector3.UP*.18
				cam.look_at(b.noeud.global_position+Vector3.UP*.113)
				for i in 4: await process_frame
				await photo("chouette")
				break
		await Sons.terminer_essai()
		quit()
		return
	for periode in [10.,23.]:
		for i in range(6):
			var point := Vector3((i-3)*34.,0.,(i-3)*20.)
			point.y=p.monde.sol(point.x,point.z)+1.64
			await placer(point,Vector3.FORWARD.rotated(Vector3.UP,i),periode)
			var a := petite.vus
			var s := petite.entendus
			await avancer(1800)
			print(periode," h, poste ",i," vus ",petite.vus-a," appels ",petite.entendus-s)
			if petite.entendus==s: push_error("Aucun appel audible")
		petite._prochain=0.
		await avancer(1)
		var appels := petite.entendus
		await avancer(370,true)
		for v in petite._voix:
			if v.playing: push_error("Voix active pendant l'alerte")
		if petite.entendus!=appels: push_error("Nouvel appel pendant l'alerte")
		await avancer(17)
		petite.tir(cam.global_position)
		await avancer(41)
	for maison in ["abandon","scierie"]:
		var sol: Vector3=p.lieux.vers(maison, Vector3(.1,1.52,-.65))
		await placer(sol, p.lieux.vers(maison,Vector3(0.,0.,-2.5))-sol,13.)
		await avancer(560)
	print("Activités ",vus)
	print("Écureuil ",observation.size()," troncs parcourus")
	print("Bilan ",petite.bilan())
	for action in ["mesange.perche","mesange.vol","corneille.vol","corneille.perche","chouette.perche","chouette.vol","pic.perche","rapace.plane","ecureuil.grimpe","souris.course"]:
		if not vus.has(action): push_error("Activité absente "+action)
	await Sons.terminer_essai()
	quit()
