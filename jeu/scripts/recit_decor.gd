extends Node3D
## Les lieux du carnet sont des objets du monde. Les coordonnées de la tour suivent son plancher.
const PAPIERS:={
	poste=Vector3(-2.07,.729,2.38),station=Vector3(-2.8,1.046,.91),
	chapelle=Vector3(-.52,1.098,-3.22),cabane=Vector3(1.37,.807,-1.52),
	tour=Vector3(-1.06,.847,-2.36),galerie=Vector3(.66,.508,-3.16)}
const MALLES:={poste=Vector3(1.68,.016,2.52),cabane=Vector3(.87,.014,-1.75),
	relais=Vector3(1.87,.016,.48),hangar=Vector3(-.45,.014,-1.43)}
var p:Partie
var points:={}
var quotidien:Node3D
var randonneur:Humain
var engin:Node3D
var balise:Node3D
var coffre:Node3D
var jour:=-1
var galerie:Array[Node3D]=[]
var dernier:={}
var papiers:=[]
var provenance:=[]
var auteur:=""

func _objet(parent:Node3D,modele:String,lieu:Vector3,angle:float,echelle:float,distance:=38.)->Node3D:
	var n:=Outils.modele(modele)
	parent.add_child(n)
	n.global_position=lieu
	n.rotation.y=angle
	n.scale=Vector3.ONE*echelle
	for m in Outils.mailles(n):
		m.visibility_range_end=distance
		m.visibility_range_end_margin=3.
	return n

func _lettre(lieu:String,texte:String)->Node3D:
	var n:=Node3D.new()
	add_child(n)
	var table:Vector3=PAPIERS[lieu]
	table.y+=p.veille.sites[lieu].hauteur
	n.global_position=p.lieux.vers(lieu,table)
	n.rotation.y=p.lieux.L[lieu].a-.18
	var mat:=Outils.pbr("vieuxbois",1.,Color(1.74,1.66,1.38),.99,.09)
	var papier:=Outils.boite(n,Vector3(.253,.003,.17),Vector3.ZERO,mat)
	papier.visibility_range_end=20.
	var encre:=Label3D.new()
	encre.text=texte
	encre.pixel_size=.00049
	encre.font_size=24
	encre.modulate=Color(.19,.109,.04)
	encre.outline_size=0
	encre.rotation.x=-PI*.5
	encre.position.y=.0024
	encre.shaded=true
	encre.visibility_range_end=6.
	n.add_child(encre)
	return n

func _papiers(d:Dictionary)->void:
	if provenance==d.indices and auteur==d.decision: return
	for i in 3:
		if i<provenance.size() and provenance[i]==d.indices[i] and (i<2 or auteur==d.decision): continue
		var mot:=_lettre(d.indices[i],p.recit.carnet.billet(i))
		if i<papiers.size():
			papiers[i].queue_free()
			papiers[i]=mot
		else: papiers.append(mot)
		points["indice%d"%i]=mot.global_position
	provenance=d.indices.duplicate()
	auteur=d.decision

func sol(o:Vector3)->Vector3:
	return Vector3(o.x,p.monde.sol(o.x,o.z)+p.monde.neige(o.x,o.z)*.85,o.z)

func abords(lieu:String,decalage:float)->Vector3:
	var l:Dictionary=p.lieux.L[lieu]
	var base:Vector3=l.porte+Basis(Vector3.UP,l.a)*Vector3(decalage,0,1.35)
	var libre:Vector2i=p.monde.detour.libre(Vector2(base.x,base.z))
	return sol(Vector3(libre.x,0,libre.y))

func installer(partie:Partie,carnet)->void:
	p=partie
	var d:Dictionary=carnet.d
	var cache:Vector3=p.lieux.vers(d.cache,MALLES[d.cache])
	coffre=_objet(self,"old_military_crate",cache,p.lieux.L[d.cache].a+.04,.68)
	points.cache=cache+Vector3.UP*.28
	# Côté gauche de la station, à l'écart de la rampe et des deux îlots.
	var ici:=sol(p.lieux.vers("station",Vector3(-6.48,0,4.91)))
	engin=_objet(self,"recit_motoneige",ici,p.lieux.L.station.a+.21,1.,67.)
	Outils.solide(engin,Vector3(.82,.83,2.17),Vector3(0,.5,-.05))
	points.moteur=ici+engin.basis.z*.76+Vector3.UP*.72
	points.depart=ici-engin.basis.z*.55+Vector3.UP*.86
	points.essence=p.lieux.vers("station",Vector3(-3.,.84,7.53))
	points.puits=p.lieux.vers("galerie",Vector3(-.48,.65,-4.18))
	for n in p.veille.sites.galerie.g.get_children():
		if n is Node3D and absf(n.position.z+4.68)<.025 and n.position.y<.2 and n.scene_file_path.ends_with("namaqualand_boulder_04.glb"):
			galerie.append(n)
	points.signal=abords("gare",-4.1)
	points.decouverte=abords("col",2.4)
	points.aide=sol(p.secte.camp+Vector3(-2.44,0,-.3))
	points.offrande=sol(p.secte.camp+Vector3(-.44,0,.52))
	points.voeu=p.veille.sites.chapelle.points.registre
	points.temoignage=p.veille.sites.poste.points.dossiers
	points.radio=p.veille.sites.tour.points.radio
	points.ligne=p.lieux.vers("relais",Vector3(-1.35,1.28,-1.17))
	points.reserve=p.lieux.vers("relais",Vector3(1.41,1.28,-1.17))
	points.comptoir=p.lieux.vers("station",Vector3(-2.67,1.04,.74))
	points.recueil=p.lieux.vers("poste",Vector3(-2.14,.73,2.2))
	points.brasier=p.lieux.L.camp.foyer.pos
	_objet(self,"stone_fire_pit",points.signal,1.14,.83)
	balise=Node3D.new()
	add_child(balise)
	balise.global_position=points.signal
	var flamme:=Outils.flammes(balise,Vector3.UP*.17,.76,3.8)
	flamme.get_node("Lum").shadow_enabled=false
	Outils.fumee(balise,Vector3.UP*.58,6.,1.4,22,Color(.11,.11,.13,.48))
	maj(d)

func _mission(d:Dictionary)->void:
	jour=d.jour
	randonneur=null
	if quotidien: quotidien.queue_free()
	quotidien=Node3D.new()
	add_child(quotidien)
	var o:=abords(d.terrain,-1.75)
	points.terrain=o
	match d.garde:
		"pièges":
			_objet(quotidien,"wicker_basket_01",o,.81,.74)
			var lien:=TorusMesh.new()
			lien.inner_radius=.21
			lien.outer_radius=.221
			var fil:=MeshInstance3D.new()
			fil.mesh=lien
			fil.material_override=Outils.pbr("",1.,Color("855537"),.32)
			quotidien.add_child(fil)
			fil.position=o+Vector3(.32,.021,.18)
			fil.visibility_range_end=16.
		"sentier":
			_objet(quotidien,"dry_branches_medium_01",o,.85,1.44)
			_objet(quotidien,"dead_quiver_branch_01",o+Vector3.UP*.03,-.52,1.17)
		"secours":
			randonneur=Humain.new(Color(.92,.44,.27),Color(.70,.56,.16),posmod(d.verite,4))
			quotidien.add_child(randonneur)
			randonneur.global_position=o
			randonneur.rotation.y=p.lieux.L[d.terrain].a
			randonneur.poser(0.,.04,"froid")
			randonneur.ecrire()
			for m in Outils.mailles(randonneur): m.visibility_range_end=68.
		"braises":
			_objet(quotidien,"dry_branches_medium_01",o,.85,.85)
			var feu:=Outils.flammes(quotidien,o+Vector3.UP*.1,.6,2.5)
			feu.get_node("Lum").shadow_enabled=false
			Outils.fumee(quotidien,o+Vector3.UP*.35,4.,1.4,20,Color(.12,.12,.13,.55))
		"colis":
			_objet(quotidien,"wooden_crate_02",o,.12,.57)

func maj(d:Dictionary)->void:
	_papiers(d)
	if jour!=d.jour: _mission(d)
	quotidien.visible=d.etape<2
	balise.visible=d.fait.has("signal")
	p.secte.depot.visible=not d.choix.has("vol")
	for n in galerie: n.visible=not d.fait.has("deblayer")
	if d.fait.has("reparer") and not dernier.has("reparer"):
		var joueurs:=engin.find_children("*","AnimationPlayer",true,false)
		if not joueurs.is_empty() and joueurs[0].has_animation("open"): joueurs[0].play("open")
	dernier=d.fait.duplicate()

func actualiser(dt:float)->void:
	if randonneur and quotidien.visible and p.moi.global_position.distance_squared_to(randonneur.global_position)<48.*48.:
		randonneur.poser(0.,dt,"froid")
		var vers := randonneur.to_local(p.moi.tete.global_position)-randonneur.p[randonneur.id.head]
		randonneur.exterieur.suivre(randonneur,vers,dt,1.-smoothstep(4.,13.,vers.length()))
		randonneur.terrain(p.monde.sol)
		randonneur.ecrire()

func liberer()->void:
	for n in galerie:
		if is_instance_valid(n): n.visible=true
	if is_instance_valid(p.secte.depot): p.secte.depot.visible=true
