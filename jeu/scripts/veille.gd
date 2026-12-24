extends Node3D
## Le tour de garde. Les objets et les incidents sont arbitrés par l'hôte.
const Plan=preload("res://scripts/emprises.gd")
const LIBELLES={
	cles="Décrocher la clé",dossiers="Feuilleter le dossier",generateur="Relancer le groupe",tiroir="Tirer le tiroir",
	jumelles="Prendre les jumelles",carte="Relever les positions",radio="Régler la radio",lit="Se reposer",
	poele="Charger le poêle",cachette="Se cacher",munitions="Prendre les cartouches",ration="Prendre la conserve",
	buches="Prendre deux rondins",relais="Basculer sur la batterie",registre="Lire le registre",fleches="Récupérer les flèches"
}
const UNIQUE=["cles","tiroir","generateur","munitions","ration","buches","fleches","relais","jumelles"]
var p:Partie
var sites:Dictionary={}
var fait:Dictionary={}
var caches:Dictionary={}
var jumelles:=false
var incidents:=0
var phare:Node3D
var filtre:ColorRect
var bande:=ShaderMaterial.new()
var guette:=0.
var vu:=false
var ouverte:=false
var matin:=-1
var traces:Node3D
var foyer:Dictionary
var carte:=false
var depart_tiroir:=Vector3.ZERO
var prochain:=0.
var dernier:=Vector3.INF

func installer(partie:Partie)->void:
	p=partie
	var secondaires:=preload("res://scripts/annexes.gd").new()
	for nom in Plan.PLAN:
		if nom=="repaire": continue
		var s:Array=Plan.PLAN[nom]
		var l:Dictionary=p.lieux.L[nom]
		var g:=Node3D.new()
		g.name=nom
		add_child(g)
		g.position=l.p+Vector3.UP*(.55 if nom=="poste" else .45)
		if nom=="tour": g.position.y=110.05
		g.rotation.y=s[2]
		l.noeud=g
		l.a=g.rotation.y
		var b:Dictionary
		if nom in ["tour","poste"]:
			b=load("res://scripts/architecture.gd").new().construire(g,nom,p.monde)
		else:
			b=secondaires.construire(g,nom,s,p.monde)
		sites[nom]=b
		b.g=g
		b.ouvert=false
		b.nom=nom
		l.demi=b.demi
		l.porte=g.to_global(b.chemin[0])
		l.dedans=g.to_global(Vector3.UP*b.hauteur)
		b.centre=l.dedans
		for k in b.points: b.points[k]=g.to_global(b.points[k])
		for a in b.lampes: a.set_meta("veille",a.light_energy)
		if nom=="poste": depart_tiroir=b.tiroir.position
	p.lieux.visites=sites
	# Source thermique du poêle. La lumière se trouve dans le corps en fonte.
	var o:Vector3=sites.tour.points.poele
	p.lieux.foyer(self,o,.14,0.)
	foyer=p.lieux.foyers[-1]
	foyer.e=.64
	phare=Node3D.new()
	add_child(phare)
	var lueur:=OmniLight3D.new()
	lueur.light_color=Color("f8b776")
	lueur.light_energy=5.5
	lueur.omni_range=5.
	phare.add_child(lueur)
	var m:=StandardMaterial3D.new()
	m.emission_enabled=true
	m.emission=Color("ffb35a")
	m.emission_energy_multiplier=13.
	var point:=MeshInstance3D.new()
	var globe:=SphereMesh.new()
	globe.radius=.172
	globe.height=.344
	point.mesh=globe
	point.material_override=m
	phare.add_child(point)
	traces=Node3D.new()
	add_child(traces)
	var toile:=CanvasLayer.new()
	toile.layer=2
	add_child(toile)
	filtre=ColorRect.new()
	filtre.mouse_filter=Control.MOUSE_FILTER_IGNORE
	filtre.set_anchors_preset(Control.PRESET_FULL_RECT)
	bande.shader=load("res://ombres/veille.gdshader")
	bande.set_shader_parameter("grains",load("res://tex/grains.png"))
	bande.set_shader_parameter("eclats",load("res://tex/sang_e2.png"))
	bande.set_shader_parameter("eclats2",load("res://tex/sang_e4.png"))
	filtre.material=bande
	toile.add_child(filtre)
	vider()

func vider()->void:
	fait.clear()
	caches.clear()
	jumelles=false
	carte=false
	incidents=0
	guette=0.
	matin=-1
	ouverte=false
	vu=false
	phare.hide()
	filtre.hide()
	for n in traces.get_children(): n.queue_free()
	for b in sites.values():
		b.ouvert=false
		if b.has("porte"): b.porte.rotation.y=0.
	sites.poste.tiroir.position=depart_tiroir
	sites.tour.braises.hide()
	_energie()

func debut()->void:
	if p.hote():
		var choix:=[3,5,6,7]
		_anomalies(choix.pick_random())
		if p.en_ligne(): _anomalies.rpc(incidents)
@rpc("authority","reliable")
func _anomalies(tirage:int)->void:
	incidents=tirage

func objectif()->Array:
	if not fait.has("radio"):
		var pied:Vector3=p.lieux.L.tour.porte
		if p.moi.global_position.y>sites.tour.centre.y-2. and p.moi.global_position.distance_to(sites.tour.centre)<10.: pied=sites.tour.points.radio
		return ["Prends la veille à la tour",pied]
	if not fait.has("generateur"): return ["Relance le groupe au poste",sites.poste.points.generateur]
	return []

func actions(j:Joueur,aj:Callable)->void:
	var interieur:=p.lieux.dedans(j.global_position)
	for nom in sites:
		var b:Dictionary=sites[nom]
		if b.centre.distance_squared_to(j.global_position)>120.: continue
		for k in b.points:
			if k=="lit": continue # Le repos est arbitré par Quotidien.
			if k!="porte" and interieur!=nom: continue
			if k in UNIQUE and fait.has(k): continue
			if k=="poele" and foyer.feu>90.: continue
			if k=="buches" and j.porte!="": continue
			var txt:String=LIBELLES.get(k,"")
			if k=="porte": txt="Fermer" if b.ouvert else "Ouvrir"
			if k=="cachette" and caches.has(j.id): txt="Sortir de la cachette"
			if k=="radio" and fait.has("radio"): txt="Écouter la fréquence"
			if txt=="": continue
			aj.call(b.points[k],1.85 if k=="porte" else 1.62,txt,"veille",[String(nom),String(k)],2.4 if k in ["generateur","poele","lit"] else .42)

func demander(a:Array,j:Joueur)->void:
	if a.size()!=2 or not sites.has(a[0]) or not sites[a[0]].points.has(a[1]): return
	var b:Dictionary=sites[a[0]]
	var k:String=a[1]
	var o:Vector3=b.points[k]
	if k!="porte" and p.lieux.dedans(j.global_position)!=b.nom: return
	if j.global_position.distance_to(o)>2.85 or (k in UNIQUE and fait.has(k)): return
	if k=="lit" and p.ciel.nuit()>.6:
		if p.wendigo.visible and p.wendigo.global_position.distance_to(j.global_position)<40.:
			_message(j,"Des pas dehors.")
			return
		p.rpc_tous("_matin",[])
		return
	if k=="porte" and b.ouvert:
		for autre in p.joueurs.values():
			if (autre.global_position+Vector3.UP).distance_to(o)<.82: return
	if k=="buches" and (j.porte!="" or j.rondins>0): return
	if k=="tiroir" and not fait.has("cles"):
		_message(j,"Le tiroir est fermé à clé.")
		return
	if k in ["munitions","tiroir"]: p.donner(j,{reserve=5})
	if k=="fleches": p.donner(j,{fleches=4})
	_diffuser(a[0],k,j.id)

func _message(j:Joueur,texte:String)->void:
	if j.local: _dire(texte)
	else: _dire.rpc_id(j.id,texte)
@rpc("authority","reliable")
func _dire(texte:String)->void: p.interface.dire(texte)
func _diffuser(nom:String,k:String,id:int)->void:
	if p.en_ligne(): _faire.rpc(nom,k,id)
	else: _faire(nom,k,id)
@rpc("authority","call_local","reliable")
func _faire(nom:String,k:String,id:int)->void:
	var b:Dictionary=sites[nom]
	var o:Vector3=b.points[k]
	var j:Joueur=p.joueurs.get(id)
	var local:bool=j!=null and j.local
	var lettre:=""
	if k!="porte": fait[k]=true
	match k:
		"porte":
			b.ouvert=not b.ouvert
			Sons.jouer("porte_ouvre" if b.ouvert else "porte_ferme",o,-4.,.92,24.); if b.ouvert and randf()<.5: Sons.jouer("grince",o,-10.,.8,20.)
		"tiroir":
			b.tiroir.position=depart_tiroir+Vector3.BACK*.32
			Sons.jouer("planche",o,-10.,.8,12.)
		"cles":
			lettre="Clé du tiroir."
			Sons.jouer("loquet",o,-6.,1.3,12.)
		"radio":
			Sons.jouer("talkie",o,-8.,.92,9.)
			lettre="Relais hors tension." if not _alimente() else "Quelqu’un respire sur le canal de garde."
		"carte":
			carte=true
			Sons.jouer("page",o,-6.,1.,10.)
			lettre="Maintiens M pour consulter la carte."
		"jumelles": lettre="Maintiens J pour observer."
		"generateur","relais":
			_energie()
			Sons.jouer("choc_metal",o,-4.,.7,25.)
			lettre="Le courant est revenu."
		"poele":
			foyer.feu=450.
			Sons.jouer("feu",o,-6.,1.,14.)
		"lit":
			if local: j.souffle=1.
			if not p.en_ligne() and p.ciel.heure<17.5:
				p.interface.noir()
				p.ciel.heure=17.7
		"dossiers": lettre="Trois nuits. La même paire de bottes."
		"registre": lettre="Il manque encore deux quartiers de viande."
		"ration":
			if local: j.cuite+=1
			lettre="Une ration. H pour manger."
		"buches":
			if j: p.survie.charger(j,2)
		"cachette":
			if caches.has(id): caches.erase(id)
			elif j: caches[id]=j.global_position
			if j: j.accroupi=caches.has(id)
	if local and lettre!="": p.interface.dire(lettre)
func _alimente()->bool: return fait.has("generateur") or fait.has("relais")
func _energie()->void:
	for nom in ["poste","relais","station"]:
		for l in sites[nom].lampes: l.light_energy=float(l.get_meta("veille"))*(1. if _alimente() else .29)
var camera:=CameraCorps.new()
func _film()->void:
	var i:=p.interface
	camera.vivre(p,bande,get_process_delta_time())
	var valeurs:=Vector3(i.grain,i.teinte,float(jumelles))
	if valeurs==dernier and filtre.visible: return
	dernier=valeurs
	filtre.visible=valeurs!=Vector3.ZERO
	bande.set_shader_parameter("grain",i.grain)
	bande.set_shader_parameter("teinte",i.teinte)
	bande.set_shader_parameter("jumelles",jumelles)

func actualiser(dt:float)->void:
	var j:=p.moi
	var zoom:=fait.has("jumelles") and j.vivant() and j.bouge and Input.is_physical_key_pressed(KEY_J)
	if zoom!=jumelles:
		jumelles=zoom
		j.armes.visible=not zoom
		j.tire=false
	if jumelles: j.cam.fov=lerpf(j.cam.fov,19.,1.-exp(-dt*13.))
	_film()
	for b in sites.values():
		if b.has("porte"):
			var but:=1.575 if b.ouvert else 0.
			if b.porte.rotation.y!=but: b.porte.rotation.y=move_toward(b.porte.rotation.y,but,dt*3.1)
	sites.tour.braises.visible=foyer.feu>0.
	sites.tour.optiques.visible=not fait.has("jumelles")
	for id in caches.keys():
		var q:Joueur=p.joueurs.get(id)
		if not q or q.global_position.distance_to(caches[id])>.85 or q.lampe_on or (q.local and not q.accroupi): caches.erase(id)
	if not p.hote(): return
	prochain-=dt
	if prochain>0.: return
	prochain=.12
	if p.ciel.nuit()>.58:
		if incidents&1 and not vu: _lueur()
		if incidents&2 and not ouverte and p.ciel.heure>=19.:
			for nom in ["cabane","station","poste"]:
				var o:Vector3=sites[nom].points.porte
				if not sites[nom].ouvert and not p.voit_joueur(o) and p.debout().all(func(q): return q.global_position.distance_to(o)>7.):
					_diffuser(nom,"porte",0)
					ouverte=true
					break
	else:
		if phare.visible: _annoncer(Vector3.ZERO)
		if incidents&4 and p.jour>0 and matin!=p.jour:
			matin=p.jour
			if p.en_ligne(): _pas.rpc()
			else: _pas()

func _annoncer(o:Vector3)->void:
	if p.en_ligne(): _changer.rpc(o)
	else: _changer(o)
@rpc("authority","call_local","reliable")
func _changer(o:Vector3)->void:
	phare.visible=o!=Vector3.ZERO
	phare.global_position=o
func _lueur()->void:
	if not phare.visible:
		for j in p.debout():
			var yeux:Vector3=j.global_position+Vector3.UP*1.6
			for i in 12:
				var axe:Vector3=(-j.global_basis.z).rotated(Vector3.UP,randf_range(-.62,.62))
				var o:Vector3=yeux+axe*randf_range(34.,68.)
				if maxf(absf(o.x),absf(o.z))>201.: continue
				o.y=p.monde.sol(o.x,o.z)+1.55
				if p.vue(yeux,o):
					_annoncer(o)
					return
		return
	var observe:=false
	for j in p.debout():
		var yeux:Vector3=j.global_position+Vector3.UP*1.6
		var axe:=Basis(Vector3.UP,j.rotation.y)*Basis(Vector3.RIGHT,j.pitch)*Vector3.FORWARD
		if axe.dot(yeux.direction_to(phare.global_position))>.988 and p.vue(yeux,phare.global_position): observe=true
	guette=guette+.12 if observe else 0.
	if guette>.55:
		vu=true
		_annoncer(Vector3.ZERO)
@rpc("authority","call_local","reliable")
func _pas()->void:
	for n in traces.get_children(): n.queue_free()
	for i in 35:
		var a:=i*.154+.12
		var r:=8.32+.11*(1 if i%2 else -1)+.19*sin(i*.91)
		var o:Vector3=p.lieux.vers("meules",Vector3(r*sin(a),0,r*cos(a)-3.4))
		o.y=p.monde.sol(o.x,o.z)+p.monde.neige(o.x,o.z)
		for s in [0.,.15]:
			var d:=Decal.new()
			d.texture_albedo=Outils.rond()
			d.size=Vector3(.144 if s==0. else .114,.62,.178 if s==0. else .11)
			d.modulate=Color(.065,.083,.11,.73)
			d.cull_mask=2
			d.distance_fade_enabled=true
			d.distance_fade_begin=22.
			d.distance_fade_length=6.
			traces.add_child(d)
			d.rotation.y=p.lieux.L.meules.a+a+PI/2.
			d.global_position=o+d.global_basis.z*s
