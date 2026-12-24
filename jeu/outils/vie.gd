extends RefCounted
## Chaque position est tirée avant de regarder la faune. Même direction jour et nuit.
func lancer(e: Node) -> void:
	var p: Partie=e.P
	var rng:=RandomNumberGenerator.new()
	rng.seed=int(p.arg.get("graine","2276122"))
	var faune=p.petite_faune
	faune._r.seed=rng.seed+19
	var j:=p.moi
	j.invul=1e6
	j.set_physics_process(false)
	j.visible=false
	p.interface.visible=false
	p.wendigo.etat="film"
	p.wendigo.visible=false
	var points: Array=[]
	for i in 10:
		for tentative in 400:
			var x:=rng.randf_range(-181.,181.)
			var z:=rng.randf_range(-181.,181.)
			if i%2:
				var chemin: Array=p.monde.c.routes[rng.randi_range(0,6)][1]
				var pos: Array=chemin[rng.randi_range(4,chemin.size()-5)]
				x=pos[0]
				z=pos[1]
			var pied:=Vector3(x,p.monde.sol(x,z)+.04,z)
			if p.monde.interdit(x,z,.65) or p.monde.pente(x,z)>.68 or not p.troncs(pied,.76).is_empty() or not p.lieux.libre(x,z,1.): continue
			var cap:=rng.randf_range(-PI,PI)
			var oeil:=pied+Vector3.UP*1.6
			if not p.vue(oeil,oeil+Vector3.FORWARD.rotated(Vector3.UP,cap)*1.5): continue
			points.append([pied,cap])
			break
	e.verification(points.size()==10,"10 points tirés avant observation")
	var valides:=0
	var visibles:=0
	var audibles:=0
	var grands:=0
	var pires:=0.
	var debut:=Time.get_ticks_msec()
	for h in [10.5,22.]:
		for i in points.size():
			var pied:Vector3=points[i][0]
			j.position=pied
			j.rotation.y=points[i][1]
			j.tete.rotation=Vector3(-.052,0.,0.)
			j.lampe_on=h>20.
			if j.armes: j.armes.visible=false
			p.ciel.heure=h
			p.ciel.vitesse=0.
			p.ciel.maj()
			p.monde.suivre(pied)
			await e.img(5)
			var t0:=p.t_jeu
			var dernier:=t0
			var marques: Dictionary={}
			var vu:int=faune.vus
			var oui:int=faune.entendus
			var notes:=vu+oui
			var controle:=0.
			var ecart:=0.
			while p.t_jeu-t0<30.:
				await p.get_tree().process_frame
				if p.t_jeu>=controle:
					controle=p.t_jeu+.16
					for b in p.betes:
						if not b.visible or b.mort or b.v<.46 or marques.has(b): continue
						var centre:=b.global_position+Vector3.UP*float(b.S.h)
						if centre.distance_to(pied)<minf(43.,b.S.l*35.) and j.cam.is_position_in_frustum(centre) and p.vue(j.cam.global_position,centre):
							marques[b]=b.espece
				var nouveau:int=faune.vus+faune.entendus+marques.size()
				if nouveau!=notes:
					ecart=maxf(ecart,p.t_jeu-dernier)
					dernier=p.t_jeu
					notes=nouveau
			ecart=maxf(ecart,p.t_jeu-dernier)
			pires=maxf(pires,ecart)
			var nv:int=faune.vus-vu
			var ns:int=faune.entendus-oui
			visibles+=nv
			audibles+=ns
			grands+=marques.size()
			if nv+ns+marques.size()>0: valides+=1
			print("VIE %.1fh %02d x=%.2f z=%.2f cap=%.1f duree=%.2f vus=%d gibier=%d sons=%d sans_evenement_max=%.2f" % [h,i+1,pied.x,pied.z,rad_to_deg(j.rotation.y),p.t_jeu-t0,nv,marques.size(),ns,ecart])
	print("VIE BILAN ",valides,"/20, mouvements=",visibles," gibier=",grands," sons=",audibles," pire intervalle=",snappedf(pires,.01),"s / mur=", (Time.get_ticks_msec()-debut)*.001)
	print("VIE espèces, transitions comprises : ",faune.bilan())
	e.verification(valides==20,"20 fenêtres de 30 secondes animées sans prédateur surnaturel")
	p.wendigo.visible=true
	p.wendigo.global_position=j.position+Vector3(10,0,10)
	p.wendigo.regard=j.position
	await e.img(10)
	var silencieux:bool=p.silence and faune.silence
	var compteur:int=faune.entendus
	await e.attendre(21.)
	for voix in faune._voix: silencieux=silencieux and not voix.playing
	e.verification(silencieux and compteur==faune.entendus,"Wendigo à proximité, interruption des voix et aucun nouvel appel pendant 21 s")
	p.wendigo.visible=false
	await e.attendre(23.)
	e.verification(not p.silence and faune.entendus>compteur,"retour des oiseaux après la fuite du Wendigo")
