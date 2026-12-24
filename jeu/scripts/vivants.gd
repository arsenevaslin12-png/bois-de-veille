extends Node3D
## Indices physiques communs. Seul l’hôte pose et efface les indices jouables.
var p: Partie
var horloge := 0.
var vent := Vector3.RIGHT
var tempete := 0.
var traces: Array[Dictionary] = []
var viandes: Array[Dictionary] = []
var dernier := {}
var serie := 0
var pas := 0.
var cout := 0
var images := 0
var pointe := 0

func vider() -> void:
	for v in viandes:
		if v.has("objet"): v.objet.queue_free()
	viandes.clear()
	traces.clear()
	dernier.clear()
	serie = 0
	horloge = 0.
	pas = 0.
	cout = 0
	images = 0
	pointe = 0

func actualiser(dt: float) -> void:
	horloge += dt
	pas -= dt
	if pas > 0.: return
	pas = .14
	var h := horloge*.007
	vent = Vector3.RIGHT.rotated(Vector3.UP,.76*h+.41*sin(2.4*h))
	tempete = smoothstep(.61,.96,sin(h*1.72-.88))
	RenderingServer.global_shader_parameter_set("courant_air",Vector2(vent.x,vent.z))
	RenderingServer.global_shader_parameter_set("vent",.67+1.23*tempete)
	if not p.hote(): return
	while not traces.is_empty() and (horloge-traces.front().t>88.-tempete*54. or traces.size()>380):
		traces.pop_front()
	for j: Joueur in p.joueurs.values():
		var o := j.global_position
		if not j.vivant() or o.distance_squared_to(dernier.get(j.id,Vector3.INF))<2.1: continue
		dernier[j.id]=o
		if p.monde.neige(o.x,o.z)<.027 or absf(o.y-p.monde.sol(o.x,o.z))>.52 or p.lieux.dedans(o)!="": continue
		traces.append({pos=o,id=j.id,t=horloge})
	for v in viandes.duplicate():
		if (v.bete>=0 and p.betes[v.bete].vide) or (v.bete<0 and horloge-v.t>260.): consommer(v)

func ajouter(o: Vector3, index := -1) -> void:
	if not p.hote(): return
	serie+=1
	_poser(serie,o,index,horloge)
	if p.en_ligne(): _poser.rpc(serie,o,index,horloge)

@rpc("authority","reliable")
func _poser(numero: int, o: Vector3, index: int, t: float) -> void:
	var v := {pos=o,t=t,bete=index,numero=numero}
	viandes.append(v)
	if index<0:
		var g := Node3D.new()
		add_child(g)
		g.global_position=Vector3(o.x,p.monde.sol(o.x,o.z)+p.monde.neige(o.x,o.z)*.8,o.z)
		v.pos=g.global_position
		if index==-2:
			# Le ballot du porteur quitte la main, bascule puis déverse son contenu.
			var sac:=MeshInstance3D.new()
			sac.mesh=p.secte.groupe[1].sac.mesh
			g.add_child(sac)
			sac.global_position=o
			var chute:=sac.create_tween()
			chute.tween_property(sac,"position",Vector3(.13,.21,.03),.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			chute.parallel().tween_property(sac,"rotation:z",-.74,.36)
			chute.tween_property(sac,"position",Vector3(-.035,.112,.032),.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			chute.parallel().tween_property(sac,"rotation:z",-1.56,.26)
		else:
			var bol:=Outils.modele("wooden_bowl_01")
			g.add_child(bol)
			bol.scale=Vector3.ONE*1.4
		for i in 3:
			var morceau:=MeshInstance3D.new()
			morceau.mesh=SphereMesh.new()
			morceau.scale=Vector3(.138,.067,.095)
			morceau.position=Vector3(.036*cos(i*2.1),.072+.019*i,.048*sin(i*2.1))
			morceau.rotation.y=i*1.2
			morceau.material_override=Outils.pbr("",1.,Color(.39+.07*i,.074,.068),.52)
			g.add_child(morceau)
			if index==-2:
				morceau.hide()
				morceau.position=Vector3(.028,.102,.056)
				var roule:=morceau.create_tween()
				roule.tween_interval(.41+.05*i)
				roule.tween_callback(morceau.show)
				roule.tween_property(morceau,"position",Vector3(.09+.057*i,.043,.08+.105*i),.27).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		v.objet=g
		p.pistes.indice("sang",v.pos,0.)

func repas(o: Vector3, espece: String, rayon: float) -> Dictionary:
	var choix := {}
	var d2 := rayon*rayon
	for v in viandes:
		if horloge-v.t<float({"corneille":0.,"renard":10.,"loup":25.,"wendigo":50.}.get(espece,INF)): continue
		var d := o.distance_squared_to(v.pos)
		if d<d2:
			d2=d
			choix=v
	return choix

func consommer(v: Dictionary) -> void:
	if not p.hote() or not v in viandes: return
	if v.bete>=0 and not p.betes[v.bete].vide: p.rpc_tous("_vide",[v.bete])
	_retirer(v.numero)
	if p.en_ligne(): _retirer.rpc(v.numero)

@rpc("authority","reliable")
func _retirer(numero: int) -> void:
	for v in viandes:
		if v.numero!=numero: continue
		if v.has("objet"): v.objet.queue_free()
		viandes.erase(v)
		return

func mesurer(debut: int) -> void:
	var us := Time.get_ticks_usec()-debut
	cout+=us
	images+=1
	pointe=maxi(pointe,us)
