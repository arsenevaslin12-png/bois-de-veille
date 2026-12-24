extends Node3D
## L'hôte réveille la colonie. Le vol complet se rejoue sur chaque machine
## à partir d'une seule date et du même repère, sans envoyer les poses.
const AILES := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D plumage : source_color, filter_linear_mipmap_anisotropic;
uniform bool rapace = false;
instance uniform float phase = 0.0;
instance uniform float repli = 0.0;
instance uniform float effort = 1.0;

mat2 tourne(float a) {
	float s=sin(a);
	float c=cos(a);
	return mat2(vec2(c,s),vec2(-s,c));
}
void vertex() {
	// Les deux GLB regardent vers +Z. Un coude déphasé propage l'onde
	// de l'épaule au bout de l'aile sans étirer le bord de fuite.
	float cote=sign(VERTEX.x);
	float x=abs(VERTEX.x);
	float membrane=smoothstep(0.115,0.245,x);
	if (rapace) { membrane*=smoothstep(-0.19,-0.05,VERTEX.y); }
	float battement=sin(phase)+0.13*sin(2.0*phase-0.8);
	float epaule=rapace ? (-0.22+0.29*effort*battement) : (-0.12+0.82*battement);
	float poignet=rapace ? 0.09+0.23*effort*sin(phase-1.08) : 0.45*sin(phase-1.13);
	epaule=mix(epaule,-1.34,repli);
	poignet=mix(poignet,-1.48,repli);
	epaule*=membrane*cote;
	poignet*=smoothstep(0.41,0.60,x)*cote;
	vec2 joint=vec2(0.465*cote,0.108);
	vec2 origine=vec2(0.14*cote,0.038);
	vec2 a=joint+tourne(poignet)*(VERTEX.xy-joint);
	VERTEX.xy=origine+tourne(epaule)*(a-origine);
	NORMAL.xy=tourne(epaule+poignet)*NORMAL.xy;
	if (!rapace) {
		VERTEX.z+=0.038*membrane*(1.0-repli)*cos(phase-0.4);
		// Membranes rabattues le long du corps, tête vers le bas.
		VERTEX.yz=tourne(0.83*repli*membrane)*VERTEX.yz;
		NORMAL.yz=tourne(0.83*repli*membrane)*NORMAL.yz;
	}
}
void fragment() {
	vec3 c=texture(plumage,UV).rgb;
	if (rapace) {
		// Le modèle source est un pygargue. Teinter la tête et les
		// rectrices blanches donne un grand rapace brun de montagne.
		float clair=smoothstep(0.17,0.66,min(c.r,min(c.g,c.b)));
		c*=mix(vec3(1.0),vec3(0.23,0.119,0.046),clair);
	}
	ALBEDO=c;
	ROUGHNESS=0.87;
	SPECULAR=0.18;
}
"""
const ECHELLES := [.176,.159,.186,.166]
const ATTENTES := [0.,.37,.79,1.12]
const DUREE := 6.26
var monde:Partie
var galerie:Node3D
var rapace:MeshInstance3D
var colonie:Array[MeshInstance3D]=[]
var debut:=-1000.
var horloge:=0.
var controle:=.0
var dernier_vol:=-1000.
var pres:=false
var altitude:=.0
var ailes:=Shader.new()

func _modele(nom:String, grand:bool) -> MeshInstance3D:
	var scene:=Outils.modele(nom)
	var original:=Outils.mailles(scene)[0]
	var surface:=original.mesh.surface_get_material(0) as BaseMaterial3D
	var mat:=ShaderMaterial.new()
	mat.shader=ailes
	mat.set_shader_parameter("plumage",surface.albedo_texture)
	mat.set_shader_parameter("rapace",grand)
	var n:=MeshInstance3D.new()
	n.mesh=original.mesh
	n.material_override=mat
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin=.87
	n.lod_bias=.36 if grand else .59
	n.hide()
	add_child(n)
	scene.free()
	return n

func installer(p:Partie) -> void:
	monde=p
	galerie=p.veille.sites.galerie.g
	ailes.code=AILES
	rapace=_modele("aigle_vol",true)
	# Une même orbite peut être vue depuis les deux versants. La hauteur
	# reste continue au-dessus d'un versant au relief très découpé.
	altitude=galerie.global_position.y+46.
	for i in 80:
		var q:=_orbite(i*TAU/80.)
		altitude=maxf(altitude,p.monde.sol(q.x,q.z)+34.)
	for i in ECHELLES.size():
		var n:MeshInstance3D
		if i==0: n=_modele("pipistrelle",false)
		else:
			n=colonie[0].duplicate() as MeshInstance3D
			add_child(n)
		colonie.append(n)
	vider()

func vider() -> void:
	horloge=0.
	debut=-1000.
	dernier_vol=-1000.
	controle=.0
	pres=false
	for n in colonie: n.hide()
	if rapace: rapace.hide()

func _orbite(a:float) -> Vector3:
	return Vector3(-62.+112.*cos(a)+13.*sin(2.*a),altitude+6.*sin(a*2.)-4.*cos(a),18.+95.*sin(a))

func _plane() -> void:
	rapace.visible=not monde.silence and monde.ciel.nuit()<.48 and monde.vivants.tempete<.82
	if not rapace.visible: return
	var a:=horloge*.124
	var o:=_orbite(a)
	var tangente:=_orbite(a+.004)-o
	var roulis:=.24+.085*sin(a*2.7)
	var pose:=Basis.looking_at(tangente,Vector3.UP,true)*Basis(Vector3.BACK,roulis)*Basis(Vector3.RIGHT,.32)
	rapace.global_transform=Transform3D(pose.scaled_local(Vector3.ONE*1.14),o)
	rapace.set_instance_shader_parameter("phase",horloge*18.6)
	rapace.set_instance_shader_parameter("effort",.05+.95*smoothstep(.72,.96,sin(a*3.4)))

@rpc("authority","reliable")
func _reveil(date:float) -> void:
	debut=date
	dernier_vol=date

func _ecouter() -> void:
	var gite:=galerie.to_global(Vector3(0.,2.15,-3.14))
	var alerte:=false
	for j:Joueur in monde.joueurs.values():
		if not j.vivant() or j.position.distance_squared_to(gite)>225.: continue
		var r:=galerie.to_local(j.position)
		if absf(r.x)<1.86 and absf(r.y)<2. and r.z>-5.2 and r.z<6.45:
			alerte=true
			break
	var brusque:=monde.entend(gite)>1.65 or monde.eclaire(gite)>.35
	if horloge-dernier_vol>83. and ((alerte and not pres) or brusque):
		_reveil(horloge)
		if monde.en_ligne(): _reveil.rpc(horloge)
	pres=alerte

func _gite(i:int) -> Vector3:
	# Les traverses occupent z=5,08-2n. Les pieds arrivent sous la poutre.
	return Vector3((i-1.5)*.323,2.218,-2.92-2.*(i%2))

func _trajet(i:int,t:float) -> Vector3:
	var origine:=_gite(i)
	var signe:=-1. if i%2 else 1.
	var x:=signe*(.30+.055*i)
	var sortie:=Vector3(x,1.75+.06*i,5.55)
	var retour:=Vector3(-x,1.91-.07*i,5.56)
	var sommet:=Vector3(signe*(1.48+.31*i),3.22+i*.27,10.94+.34*i)
	var q:Vector3
	if t<1.83:
		q=origine.bezier_interpolate(origine+Vector3(.0,-.96,1.85),sortie+Vector3(-x*.68,-.25,-3.5),sortie,t/1.83)
	elif t<3.13:
		q=sortie.bezier_interpolate(sortie+Vector3(x*.74,.19,2.4),sommet+Vector3(-signe*1.72,-.63,.24),sommet,(t-1.83)/1.30)
	elif t<4.37:
		q=sommet.bezier_interpolate(sommet+Vector3(signe*1.56,.63,-.24),retour+Vector3(.12,.23,2.94),retour,(t-3.13)/1.24)
	else:
		q=retour.bezier_interpolate(retour+Vector3(-.12,-.23,-3.46),origine+Vector3(-x*.28,-1.14,1.75),origine,(t-4.37)/(DUREE-4.37))
	q.x+=.105*sin(6.89*t+i)*sin(PI*t/DUREE)
	q.y+=.087*sin(8.7*t+2.*i)*sin(PI*t/DUREE)
	return q

func _vol(i:int,age:float) -> void:
	var n:=colonie[i]
	var t:=clampf(age-ATTENTES[i],0.,DUREE)
	var repli:=1.-smoothstep(.0,.24,t)*(1.-smoothstep(DUREE-.24,DUREE,t))
	var r:=Basis(Vector3.RIGHT,PI*.5)
	var o:=_gite(i)
	if repli<1.:
		o=_trajet(i,t)
		var d:=_trajet(i,minf(t+.011,DUREE))-_trajet(i,maxf(t-.011,0.))
		var bank:=.23*sin(5.5*t+i)+.49*sin(PI*clampf((t-1.83)/2.54,.0,1.))
		var vol:=Basis.looking_at(d,Vector3.UP,true)*Basis(Vector3.BACK,bank)*Basis(Vector3.RIGHT,.48)
		r=vol.slerp(r,repli)
	n.global_transform=galerie.global_transform*Transform3D(r.scaled_local(Vector3.ONE*ECHELLES[i]),o)
	n.set_instance_shader_parameter("phase",t*(52.5+i*1.67)+i*1.61)
	n.set_instance_shader_parameter("repli",repli)
	n.show()

func actualiser(dt:float) -> void:
	if not monde.moi: return
	horloge+=dt
	var ecart:=monde.vivants.horloge-horloge
	horloge+=ecart if absf(ecart)>.26 else ecart*minf(1.,dt*5.)
	_plane()
	controle-=dt
	if controle<=0.:
		controle=.15
		if monde.hote(): _ecouter()
	var proche:=monde.moi.global_position.distance_squared_to(galerie.global_position)<40.*40.
	var age:=horloge-debut
	if not proche:
		if colonie[0].visible:
			for n in colonie: n.hide()
		return
	if age>DUREE+1.25 and colonie[0].visible and colonie[0].get_meta("posee",false): return
	for i in colonie.size(): _vol(i,age)
	colonie[0].set_meta("posee",age>DUREE+1.25)
