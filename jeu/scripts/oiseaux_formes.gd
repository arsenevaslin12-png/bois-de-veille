extends RefCounted
## Les os sont partagés par les trois maillages. Le parent est exprimé dans
## le repère du corps, pieds en y=0, regard vers -Z. Un atlas par LOD.
const BASE := "res://bosquet/"
const CADENCE := {chouette=3.7,corneille=4.6,mesange=10.4,pic=6.9,rapace=3.1,ecureuil=5.1,souris=6.2}
const ECHELLE := {chouette=.32,corneille=.35,mesange=.074,pic=.073,rapace=.36,ecureuil=.12,souris=.05}
const INCLINAISON := {chouette=-.71,corneille=-.59,mesange=-.17,pic=.018,rapace=-.67}
var morceaux := {}
var perches: Array
var sons := {}
var scans := {}

func _init() -> void:
	perches=JSON.parse_string(FileAccess.get_file_as_string(BASE+"perchoirs.json"))
	var inventaire:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(BASE+"anatomie.json"))
	var brut:=FileAccess.get_file_as_bytes(BASE+"anatomie.bin")
	var bois:=StandardMaterial3D.new()
	bois.vertex_color_use_as_albedo=true
	bois.roughness=.84
	bois.metallic_specular=.25
	var detail:=Image.create_from_data(512,512,false,Image.FORMAT_L8,FileAccess.get_file_as_bytes(BASE+"bois.bin"))
	detail.convert(Image.FORMAT_RGB8)
	detail.generate_mipmaps()
	bois.albedo_texture=ImageTexture.create_from_image(detail)
	for nom in inventaire:
		if not nom.begins_with("rameau"): continue
		var q:Array=inventaire[nom].corps
		var k:=int(q[0])
		var n:=int(q[1])
		var m:=ArrayMesh.new()
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=brut.slice(k,k+12*n).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=brut.slice(k+12*n,k+24*n).to_vector3_array()
		a[Mesh.ARRAY_COLOR]=brut.slice(k+24*n,k+40*n).to_color_array()
		a[Mesh.ARRAY_TEX_UV]=brut.slice(k+40*n,k+48*n).to_vector2_array()
		a[Mesh.ARRAY_INDEX]=brut.slice(k+48*n,k+48*n+4*int(q[2])).to_int32_array()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		m.surface_set_material(0,bois)
		morceaux[nom]=m
	for nom in ["mesange1","mesange2","mesange3","pic1","pic2","chouette1","chouette2","chouette3"]:
		var extrait:=AudioStreamWAV.new()
		extrait.mix_rate=24000
		extrait.format=AudioStreamWAV.FORMAT_16_BITS
		extrait.data=FileAccess.get_file_as_bytes(BASE+nom+".bin")
		sons[nom]=extrait
	for nom in ["corneille","hibou_hululement"]:
		sons[nom]=load("res://sons/%s.mp3"%nom)

func _tranche(data:PackedByteArray,segment:Array)->PackedByteArray:
	return data.slice(int(segment[0]),int(segment[0])+int(segment[1]))

func _texture(data:PackedByteArray,segment:Array)->ImageTexture:
	var im:=Image.new()
	var erreur:=im.load_webp_from_buffer(_tranche(data,segment))
	assert(erreur==OK)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _lire(nom:String)->void:
	var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(BASE+nom+"_scan.json"))
	var data:=FileAccess.get_file_as_bytes(BASE+nom+"_scan.bin")
	var lod:=[]
	for niveau in meta.niveaux:
		var pieces:=[]
		for article in niveau:
			var q:Array=article[0]
			var a:=[]
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX]=_tranche(data,q[0]).to_vector3_array()
			a[Mesh.ARRAY_NORMAL]=_tranche(data,q[1]).to_vector3_array()
			a[Mesh.ARRAY_TEX_UV]=_tranche(data,q[2]).to_vector2_array()
			a[Mesh.ARRAY_TANGENT]=_tranche(data,q[3]).to_float32_array()
			a[Mesh.ARRAY_INDEX]=_tranche(data,q[4]).to_int32_array()
			a[Mesh.ARRAY_BONES]=_tranche(data,q[5]).to_int32_array()
			a[Mesh.ARRAY_WEIGHTS]=_tranche(data,q[6]).to_float32_array()
			var m:=ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			var mat:=StandardMaterial3D.new()
			mat.albedo_texture=_texture(data,article[1][0])
			var relief:=_texture(data,article[1][1])
			mat.normal_enabled=true
			mat.normal_texture=relief
			mat.normal_scale=.58
			mat.ao_enabled=true
			mat.ao_texture=relief
			mat.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE
			mat.roughness_texture=relief
			mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_ALPHA
			mat.metallic_specular=.35
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			if not pieces.is_empty():
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold=.43
			m.surface_set_material(0,mat)
			pieces.append(m)
		lod.append(pieces)
	scans[nom]={niveaux=lod,os=meta.os}

func creer(nom:String,parent:Node3D)->Dictionary:
	var modele:=Node3D.new()
	modele.name=nom
	parent.add_child(modele,true)
	modele.visible=false
	if nom.begins_with("rameau"):
		var rameau:=MeshInstance3D.new()
		rameau.mesh=morceaux[nom]
		rameau.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		modele.add_child(rameau)
		return {noeud=modele,espece=nom}
	if not scans.has(nom): _lire(nom)
	var scan:Dictionary=scans[nom]
	var sk:=Skeleton3D.new()
	sk.name="Squelette"
	modele.add_child(sk)
	var ids:={}
	var points:={}
	for nom_os in scan.os:
		var desc:Array=scan.os[nom_os]
		var i:=sk.add_bone(nom_os)
		ids[nom_os]=i
		var p:=Vector3(desc[1][0],desc[1][1],desc[1][2])
		points[nom_os]=p
		if desc[0]!="":
			sk.set_bone_parent(i,ids[desc[0]])
			p-=points[desc[0]]
		sk.set_bone_rest(i,Transform3D(Basis.IDENTITY,p))
	sk.reset_bone_poses()
	var peau:=sk.create_skin_from_rest_transforms()
	var meshes:Array[MeshInstance3D]=[]
	for i in scan.niveaux[0].size():
		var n:=MeshInstance3D.new()
		n.name="Ailes" if i else "Corps"
		n.mesh=scan.niveaux[0][i]
		n.skeleton=NodePath("..")
		n.skin=peau
		n.extra_cull_margin=.9
		if nom=="rapace": n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sk.add_child(n)
		meshes.append(n)
	var b:={espece=nom,noeud=modele,sk=sk,os=ids,points=points,mailles=meshes,lod=0,ouverture=0.}
	if meshes.size()>1: ailes(b,0.,0.)
	return b

func niveau(b:Dictionary,distance:float)->void:
	var seuil:=maxf(1.7,float(ECHELLE[b.espece])*13.)
	var ancien:int=b.lod
	var proche:=seuil*(1.12 if ancien==0 else .9)
	var loin:=seuil*(3.25 if ancien!=2 else 2.85)
	var indice:=0 if distance<proche else 1 if distance<loin else 2
	if ancien==indice: return
	var parts:Array=scans[b.espece].niveaux[indice]
	for i in parts.size(): b.mailles[i].mesh=parts[i]
	b.lod=indice

func _tourner(b:Dictionary,os:String,angles:Vector3)->void:
	b.sk.set_bone_pose_rotation(b.os[os],Quaternion.from_euler(angles))

func _decaler(b:Dictionary,os:String,v:Vector3)->void:
	var i:int=b.os[os]
	b.sk.set_bone_pose_position(i,b.sk.get_bone_rest(i).origin+v)

func regard(b:Dictionary,tangage:float,lacet:float,roulis:float)->void:
	var cou:=.47 if b.espece=="chouette" else .28
	var v:=Vector3(tangage,lacet,roulis)
	if b.espece=="pic": v.x+=1.17*float(b.get("vol",0.))
	if b.espece=="chouette": v.y+=.39
	_tourner(b,"cou",v*cou)
	_tourner(b,"tete",v*(1.-cou))

func ailes(b:Dictionary,ouverture:float,battement:float,retard:=0.,frein:=0.,retrait:=0.)->void:
	var vol:=clampf(ouverture,0.,1.)
	var o:=vol*(1.-retrait)
	b.vol=vol
	b.ouverture=o
	b.mailles[1].visible=o>.012
	var h:float=ECHELLE[b.espece]
	var inclinaison:=float(INCLINAISON[b.espece])*vol
	# Rotation autour du sternum. Les griffes sont libres dès la poussée.
	var pivot:=Vector3(0.,h*.53,0.)
	var r:=Basis(Vector3.RIGHT,inclinaison)
	_decaler(b,"thorax",pivot-r*pivot+Vector3.UP*h*.045*battement*o)
	_tourner(b,"thorax",Vector3(inclinaison,0.,0.))
	for signe in [1.,-1.]:
		var cote: String="d" if signe>0. else "g"
		var repli:=1.-o
		var lat:float=signe
		_tourner(b,"bras"+cote,Vector3(-inclinaison*.82+.16*frein,-lat*(1.36*repli-.16*frein),lat*(battement*o-.45*repli)))
		_tourner(b,"coude"+cote,Vector3(.095*frein,lat*(.18*repli+.114*retard*o),lat*(.25*retard*o-.12*repli)))
		_tourner(b,"poignet"+cote,Vector3(-.14*retard*o,-lat*(.31*repli+.13*retard*o),lat*(-.12*battement+.27*retard)*o))
		_tourner(b,"pointes"+cote,Vector3(-.089*retard*o,0.,lat*(-.13*battement+.19*retard)*o))
		var i:int=b.os["bras"+cote]
		b.sk.set_bone_pose_scale(i,Vector3(.18+.82*o,.48+.52*o,.43+.57*o))
		_tourner(b,"pied"+cote,Vector3(-1.26*vol+1.26*frein,0.,0.))
		var replie:=vol*(1.-frein)
		_decaler(b,"pied"+cote,Vector3(0.,h*.15*replie,h*.13*replie))
		b.sk.set_bone_pose_scale(b.os["pied"+cote],Vector3.ONE*(1.-.42*replie))
	regard(b,-inclinaison*.79+.04*battement,0.,0.)
	var creux:=(-.235 if b.espece=="mesange" else .13 if b.espece=="corneille" else .0)*vol
	_tourner(b,"queue",Vector3(.095*battement-.32*frein,.043*retard*vol,creux+.064*retard*vol))

func battements(b:Dictionary,temps:float,o:float,plane:float,frein:float)->void:
	var a:=temps*float(CADENCE[b.espece])*TAU
	# Descente motrice plus brève que la remontée. Le poignet suit le coude.
	var t:=a+.185*cos(a)
	var retrait:=0.
	if b.espece=="pic":
		# Trois battements suivis d'un court vol balistique à ailes plaquées.
		# Le bec, les serres et la posture gardent leur orientation de vol.
		var cycle:=fposmod(temps*float(CADENCE.pic),5.)
		retrait=smoothstep(3.,3.59,cycle)*smoothstep(4.88,4.17,cycle)*(1.-frein)
		plane=retrait
	var amplitude:float=lerpf(.88,.057,plane)
	var coup:=.095+amplitude*sin(t)+.21*frein
	ailes(b,o,coup,-cos(t)*(1.-.85*plane),frein,retrait)

func repos(b:Dictionary,t:float,cap:float,frappe:=0.,picore:=0.)->void:
	var h:float=ECHELLE[b.espece]
	var souffle:=sin(t*3.67)
	var gonfle:=smoothstep(.76,.985,sin(t*1.41))
	var hop:=0.
	if b.espece in ["mesange","corneille"]:
		var u:=clampf((fposmod(t,5.87)-3.15)/.193,0.,1.)
		hop=4.*u*(1.-u)
	var bascule:=-.295*picore-.07*hop
	_tourner(b,"thorax",Vector3(bascule,0.,.019*gonfle))
	_decaler(b,"thorax",Vector3(.032*h*hop,h*.21*hop,0.))
	b.sk.set_bone_pose_scale(b.os.thorax,Vector3(1.+.013*souffle+.064*gonfle,1.+.008*souffle+.031*gonfle,1.))
	regard(b,.048*sin(t*4.5)-.86*picore-.32*frappe,cap,.076*sin(t*2.15))
	_tourner(b,"queue",Vector3(.071*sin(t*3.7)+.09*hop,.036*sin(t*2.6),0.))

func rongeur(b:Dictionary,phase:float,effort:float,dt:=0.)->void:
	var souris:bool=b.espece=="souris"
	var h:float=ECHELLE[b.espece]
	var f:=sin(phase)*effort
	var v:=cos(phase)*effort
	var poids:=move_toward(float(b.get("effort",effort)),effort,dt*10.) if dt>0. else effort
	b.effort=poids
	var a:=poids*h
	_decaler(b,"thorax",Vector3(.024*h*f,.085*a*maxf(0.,v)+.089*a*absf(f),0.))
	_tourner(b,"thorax",Vector3(-.074*v,.039*f,.043*f))
	for s in [1.,-1.]:
		var cote:String="d" if s>0 else "g"
		var pas:=phase+float(s)*(.69 if not souris else PI*.5)
		for pied in [true,false]:
			var os:=("pied" if pied else "main")+cote
			var u:=pas+(PI*.79 if pied else 0.)
			var levee:=maxf(0.,sin(u))
			_tourner(b,os,Vector3(.39*cos(u)*poids,0.,float(s)*.054*levee))
			_decaler(b,os,Vector3(0.,.126*a*levee,-.23*a*cos(u)+float(s)*.042*h))
	if souris:
		_tourner(b,"queue",Vector3(.021-.099*v,.18*sin(phase*.51),.055*f))
		_tourner(b,"bout",Vector3(.133*sin(phase-.9),.16*sin(phase*.51-.86),0.))
	else:
		# Le panache se déroule en partant du bassin. La pointe répond en
		# dernier et s'enroule au-dessus de l'échine après le dernier bond.
		var pli:=poids*(.93+.055*cos(phase-.56))
		_tourner(b,"queue",Vector3(.057*pli-.062*v,.123*sin(phase*.51),.038*f))
		_decaler(b,"racine",Vector3.UP*.006*pli)
		_tourner(b,"racine",Vector3(1.175*pli+.076*sin(phase-.38),.052*f,0.))
		_tourner(b,"boucle",Vector3(1.014*pli+.09*sin(phase-.79),.038*f,0.))
		_tourner(b,"frange",Vector3(.707*pli+.093*sin(phase-1.08),.049*f,0.))
		_tourner(b,"bout",Vector3(.59*pli+.103*sin(phase-1.57),.085*sin(phase*.51-.86),0.))
	regard(b,-.32+.061*v+.039*sin(phase),.041*f+.41*sin(phase*.32)*(1.-poids),.046*f)

func studio(b:Dictionary,t:float,vol:bool=true,ouverture:float=-1.)->void:
	if b.espece in ["ecureuil","souris"]:
		rongeur(b,t*TAU*float(CADENCE[b.espece]),1. if vol else 0.)
		return
	if vol:
		battements(b,t,1. if ouverture<0. else ouverture,0.,0.)
	else:
		ailes(b,0.,0.)
		repos(b,t,0.)

func neige(parent: Node3D) -> CPUParticles3D:
	var neige_vole := CPUParticles3D.new()
	neige_vole.emitting = false
	neige_vole.amount = 49
	neige_vole.one_shot = true
	neige_vole.explosiveness = .89
	neige_vole.randomness = .34
	neige_vole.fixed_fps = 30
	neige_vole.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	neige_vole.emission_sphere_radius = .14
	neige_vole.direction = Vector3(.06,-.66,.08)
	neige_vole.spread = 83.
	neige_vole.initial_velocity_min = .32
	neige_vole.initial_velocity_max = 1.25
	neige_vole.gravity = Vector3(.23,-6.2,.07)
	neige_vole.scale_amount_min = .17
	neige_vole.scale_amount_max = 1.05
	neige_vole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2(.059,.055)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Outils.rond()
	q.material = m
	neige_vole.mesh = q
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.,.55,1.])
	g.colors = PackedColorArray([Color(1.,1.,1.,1.), Color(.91,.97,1.,.86), Color(.82,.92,1.,0.)])
	neige_vole.color_ramp = g
	parent.add_child(neige_vole)
	return neige_vole
