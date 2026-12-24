from ed import ed
p='../jeu/ombres/eau.gdshader'; s=open(p,encoding='utf8').read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:70]); s=s.replace(a,b)
r("uniform sampler2D cristaux : filter_linear_mipmap_anisotropic,repeat_enable;","""uniform sampler2D cristaux : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D galets : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
// Ce qui entre dans l'eau : xyz, puis l'âge de l'impact. Le courant emporte la marque.
uniform vec4 remous[12]; uniform float remous_f[12];""")
r("	vec3 n=normalize(haut+travers*vagues.x+aval*vagues.y);","""	vec2 onde=vec2(0.);float bouillon=0.;
	for(int i=0;i<12;i++){
		float fo=remous_f[i];if(fo<=0.)continue;
		float age=remous[i].w;vec2 de=monde.xz-remous[i].xz-courant*age*mix(.35,1.5,rapide);float d=length(de);
		if(d>2.6||abs(monde.y-remous[i].y)>1.2)continue;
		float front=age*1.35;float an=exp(-pow((d-front)*4.5,2.))+.55*exp(-pow((d-front*.62)*6.,2.));
		onde+=de/max(d,.02)*an*sin((d-front)*26.)*fo*exp(-age*1.5)*1.9;
		bouillon+=fo*exp(-age*1.15)*(1.-smoothstep(.10+.32*age,.34+.75*age,d+.20*(bruit(monde.xz*9.+TIME)-.5)));
		bouillon+=.55*fo*exp(-age*2.2)*an;
	}
	vagues+=vec2(dot(onde,travers.xz),dot(onde,aval.xz));
	vec3 n=normalize(haut+travers*vagues.x+aval*vagues.y);""")
r("*mix(.42,1.25,rapide);","*mix(.72,1.75,rapide);")
r("	vec3 lit=textureLod(ecran,suv,0.).rgb;","""	vec3 vu=textureLod(ecran,suv,0.).rgb;
	// Sous l'eau il n'y a pas de neige : un lit de galets, éclairé comme l'endroit que l'on voit.
	vec3 rayon=(INV_VIEW_MATRIX*vec4(normalize(VERTEX),0.)).xyz;
	vec2 fo_=monde.xz+rayon.xz*pr*1.1+n.xz*.10*pr;
	vec3 pierre=texture(galets,fo_*.62).rgb*mix(.75,1.15,bruit(fo_*1.7));
	float clair=dot(vu,vec3(.27,.62,.11));
	float caustique=pow(1.-abs(texture(vague,fo_*.55+TIME*.05).x+texture(vague,fo_*.61-TIME*.043).y-1.),14.);
	vec3 lit=mix(vu*.8,pierre*(.10+clair*1.05)*(1.+1.1*caustique*exp(-pr*2.)),smoothstep(.02,.10,pr));""")
r("vec3 absorbe=exp(-pr*vec3(2.9,1.05,.92));","vec3 absorbe=exp(-pr*vec3(3.1,1.25,1.15));")
r("	force=min(force,.92);","	force=min(force+bouillon*1.1,.98);")
r("smoothstep(.05,.35,force);","smoothstep(.05,.35,force);\n	// Des filets d'écume filent dans le courant : c'est eux qui montrent sa vitesse.\n	ecume=max(ecume,.62*smoothstep(.60,.86,filets+.10*rapide)*smoothstep(.04,.45,rapide)*(1.-.5*UV.x*UV.x));\n	ecume=max(ecume,clamp(bouillon,0.,1.)*smoothstep(.30,.62,tissu+.22*bouillon));")
r("float dent=(cr.b-.5)*.34+(texture(dentelle,monde.xz*.17).b-.5)*.40;","float dent=(texture(dentelle,monde.xz*.31).b-.5)*.20+(texture(dentelle,monde.xz*.13).b-.5)*.46;")
r("vec3 profond=vec3(.010,.050,.058);","vec3 profond=vec3(.006,.026,.028);")
open(p,'w',encoding='utf8',newline='\n').write(s)
ed('scripts/monde.gd',('	o.material_override = m\n	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF\n	add_child(o)\n\n## Sous-bois','	m.set_shader_parameter("galets",load("res://tex/galets.jpg"))\n	mat_eau = m\n	o.material_override = m\n	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF\n	add_child(o)\n\n## Sous-bois'),
('func eau(x: float, z: float) -> float: #','var mat_eau: ShaderMaterial\nfunc eau(x: float, z: float) -> float: #'))
open('../jeu/scripts/remous.gd','w',encoding='utf8',newline='\n').write('''class_name Remous
extends Node
## Une patte, une botte, une pierre entre dans l'eau : gerbe, ronds qui partent dans le courant, écume qui reste.
const NB := 12
var P: Partie
var l: Array = []
var _suivi := {}
func installer(p: Partie) -> void:
	P = p
	name = "Remous"
func vider() -> void:
	l = []
	_suivi = {}
func toucher(o: Vector3, force: float, elan := Vector3.ZERO) -> void:
	var h := P.monde.eau(o.x, o.z)
	if h < -1e8: return
	o.y = h
	l.append([o, 0., clampf(force, .1, 1.)])
	if l.size() > NB: l.pop_front()
	if force < .3 or not P.moi or P.moi.global_position.distance_to(o) > 40.: return
	Effets.eclabousse(P, o, elan, force)
## Un pied dans l'eau, à chaque image : on ne marque qu'à l'entrée, puis un sillage régulier.
func pied(cle: String, o: Vector3, v: Vector3, poids: float) -> bool:
	var h := P.monde.eau(o.x, o.z)
	var dedans := h > -1e8 and o.y < h + .03
	var s: Dictionary = _suivi.get(cle, {})
	if not dedans:
		if s.size(): # il ressort en ruisselant
			_suivi.erase(cle)
			Effets.egoutte(P, o, v)
		return false
	if s.is_empty():
		_suivi[cle] = {t = 0., o = o}
		toucher(o, poids * clampf(.45 + maxf(0., -v.y) * .25 + Vector2(v.x, v.z).length() * .10, .3, 1.), v)
		Sons.jouer("plouf" if poids > .7 else Sons.ou("pas_eau", "plouf"), o, lerpf(-9., 2., poids), lerpf(1.2, .8, poids), 40.)
		return true
	s.t += get_process_delta_time()
	if s.t > .16 and (s.o as Vector3).distance_to(o) > .10:
		s.t = 0.
		s.o = o
		toucher(o, .24 * poids + .02, v)
	return true
func actualiser(dt: float) -> void:
	for x in l: x[1] += dt
	l = l.filter(func(x): return x[1] < 3.6)
	var m := P.monde.mat_eau
	if not m: return
	var a := PackedVector4Array()
	var f := PackedFloat32Array()
	for i in NB:
		a.append(Vector4(l[i][0].x, l[i][0].y, l[i][0].z, l[i][1]) if i < l.size() else Vector4.ZERO)
		f.append(l[i][2] if i < l.size() else 0.)
	m.set_shader_parameter("remous", a)
	m.set_shader_parameter("remous_f", f)
''')
ed('scripts/effets.gd',('static var _sang: ShaderMaterial\n','''static func eclabousse(p: Partie, o: Vector3, elan: Vector3, force: float) -> void: # couronne de gouttes, puis une brume froide
	for c in 2:
		var f := GPUParticles3D.new()
		f.one_shot = true
		f.explosiveness = .9
		f.amount = int((70 if c == 0 else 26) * force) + 6
		f.lifetime = .95
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		m.emission_ring_axis = Vector3.UP
		m.emission_ring_radius = .16 + .10 * force
		m.emission_ring_inner_radius = .05
		m.emission_ring_height = .02
		m.direction = (Vector3.UP * (1.5 if c == 0 else 2.6) + Vector3(elan.x, 0., elan.z).limit_length(3.) * .22).normalized()
		m.spread = 44. if c == 0 else 18.
		m.radial_velocity_min = .4 * force
		m.radial_velocity_max = 1.7 * force
		m.initial_velocity_min = 1.1 * force + .5
		m.initial_velocity_max = (3.6 if c == 0 else 4.8) * force + .8
		m.gravity = Vector3(0, -9.8, 0)
		m.scale_min = .4
		m.scale_max = 1.7
		m.particle_flag_align_y = true
		var q := CapsuleMesh.new()
		q.radius = .007 if c == 0 else .011
		q.height = .030 if c == 0 else .075
		q.radial_segments = 6
		q.rings = 2
		q.material = _eau()
		f.process_material = m
		f.draw_pass_1 = q
		f.emitting = true
		p.add_child(f)
		f.global_position = o
		f.finished.connect(f.queue_free)
	nuage(p, o + Vector3.UP * .15, .42 * force, Color(.80, .86, .92, .15), Vector3(elan.x * .15, 1.1 * force, elan.z * .15), 8)
static func egoutte(p: Partie, o: Vector3, elan: Vector3) -> void:
	var f := GPUParticles3D.new()
	f.one_shot = true
	f.explosiveness = .1
	f.amount = 16
	f.lifetime = .7
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = .06
	m.direction = Vector3.DOWN
	m.spread = 12.
	m.initial_velocity_min = .1
	m.initial_velocity_max = .5
	m.gravity = Vector3(0, -9.8, 0)
	m.scale_min = .4
	m.scale_max = 1.1
	m.particle_flag_align_y = true
	var q := CapsuleMesh.new()
	q.radius = .006
	q.height = .026
	q.radial_segments = 5
	q.rings = 1
	q.material = _eau()
	f.process_material = m
	f.draw_pass_1 = q
	f.emitting = true
	p.add_child(f)
	f.global_position = o + elan * .02
	f.finished.connect(f.queue_free)
static var _mat_eau: StandardMaterial3D
static func _eau() -> StandardMaterial3D:
	if not _mat_eau:
		_mat_eau = StandardMaterial3D.new()
		_mat_eau.albedo_color = Color(.62, .72, .78, .55)
		_mat_eau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_eau.roughness = .04
		_mat_eau.metallic_specular = .9
		_mat_eau.rim_enabled = true
		_mat_eau.rim = .8
	return _mat_eau
static var _sang: ShaderMaterial
'''))
ed('scripts/partie.gd',('var carnage := Carnage.new()\n','var carnage := Carnage.new()\nvar remous := Remous.new()\n'),('	carnage.installer(self)\n','	remous.installer(self)\n	add_child(remous)\n	carnage.installer(self)\n'),('	carnage.vider()\n	carnage.debut()\n','	carnage.vider()\n	carnage.debut()\n	remous.vider()\n'),('	carnage.actualiser(dt)\n','	carnage.actualiser(dt)\n	remous.actualiser(dt)\n'))
ed('scripts/wendigo_corps.gd',('func _empreintes(gt: Transform3D, quatre: bool, base: float) -> void:\n	for n in ecarts:\n','''var _pieds_avant := {}
func _empreintes(gt: Transform3D, quatre: bool, base: float) -> void:
	for n in ecarts: # dans le torrent, chaque patte frappe l'eau et la soulève
		var ici: Vector3 = gt * p[id[n]] + Vector3.DOWN * (.06 if n.begins_with("pied") else .02)
		var vp: Vector3 = (ici - _pieds_avant.get(n, ici)) / maxf(dt_vu, .004)
		_pieds_avant[n] = ici
		if vp.length() < 30.: w.partie.remous.pied("w" + n, ici, vp, 1.)
	for n in ecarts:
'''))
ed('scripts/joueur.gd',('		var f: Vector3 = corps.pieds[k]; var g := W.sol(f.x, f.z); var e := W.neige(f.x, f.z); if e < .025: continue\n','		var f: Vector3 = corps.pieds[k]\n		if W.eau(f.x, f.z) > -1e8 and partie.remous.pied("j%d%d" % [id, k], f, (f - pied_avant[k]) / maxf(get_physics_process_delta_time(), .004), .62):\n			pied_avant[k] = f\n			continue\n		var g := W.sol(f.x, f.z); var e := W.neige(f.x, f.z); if e < .025: continue\n'))
ed('scripts/foulee.gd') if 0 else None
