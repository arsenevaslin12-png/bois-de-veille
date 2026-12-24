from ed import ed
ed('scripts/humain.gd',('var _vues := []\n','''# ---------- Ce qu'on peut perdre
var _moignon: MeshInstance3D
var _bandage: MeshInstance3D
var sans := false
static var _chair: ShaderMaterial
static func chair() -> ShaderMaterial:
	if not _chair:
		_chair = ShaderMaterial.new()
		_chair.shader = load("res://ombres/chair.gdshader")
	return _chair
func _plaie(r: float) -> MeshInstance3D: # chair sombre, os au milieu
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 1.3
	s.radial_segments = 20
	s.rings = 10
	m.mesh = s
	m.material_override = chair()
	return m
func couper(c: String) -> RigidBody3D: # l'avant-bras quitte le corps et devient un objet
	var os: int = id["lowerarm_" + c]
	var garde := {os: true}
	for i in sk.get_bone_count(): if garde.has(sk.get_bone_parent(i)): garde[i] = true
	var inv := sk.get_bone_global_rest(os).affine_inverse()
	var n := ArrayMesh.new()
	for m: MeshInstance3D in Outils.mailles(modele):
		if not m.skin or _vues.size() and m == _vues[1]: continue
		var liens := {}
		for i in m.skin.get_bind_count(): liens[i] = sk.find_bone(m.skin.get_bind_name(i)) if m.skin.get_bind_name(i) != "" else m.skin.get_bind_bone(i)
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			if a[Mesh.ARRAY_BONES] == null: continue
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var bo = a[Mesh.ARRAY_BONES]
			var w = a[Mesh.ARRAY_WEIGHTS]
			var nb: int = bo.size() / v.size()
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var dedans := PackedByteArray()
			dedans.resize(v.size())
			for i in v.size():
				var g := 0.
				var fort := 0
				for e in nb:
					if garde.has(liens[int(bo[i * nb + e])]): g += w[i * nb + e]
					if w[i * nb + e] > w[i * nb + fort]: fort = e
				if g <= .5: continue
				dedans[i] = 1
				var lien := int(bo[i * nb + fort])
				var x: Transform3D = inv * sk.get_bone_global_rest(liens[lien]) * m.skin.get_bind_pose(lien)
				v[i] = x * v[i]
				no[i] = (x.basis * no[i]).normalized()
			var l := PackedInt32Array()
			for i in range(0, ix.size(), 3): if dedans[ix[i]] and dedans[ix[i + 1]] and dedans[ix[i + 2]]: l.append_array([ix[i], ix[i + 1], ix[i + 2]])
			if l.is_empty(): continue
			var b := []
			b.resize(Mesh.ARRAY_MAX)
			b[Mesh.ARRAY_VERTEX] = v
			b[Mesh.ARRAY_NORMAL] = no
			b[Mesh.ARRAY_TEX_UV] = a[Mesh.ARRAY_TEX_UV]
			b[Mesh.ARRAY_INDEX] = l
			n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
			var mat := m.get_surface_override_material(s)
			n.surface_set_material(n.get_surface_count() - 1, mat if mat else m.mesh.surface_get_material(s))
	var objet := RigidBody3D.new()
	objet.mass = 3.
	objet.collision_layer = 8
	objet.collision_mask = 1
	objet.freeze = true
	objet.continuous_cd = true
	objet.linear_damp = .4
	objet.angular_damp = 2.
	var main := inv * sk.get_bone_global_rest(id["hand_" + c]).origin
	var vue := MeshInstance3D.new()
	vue.mesh = n
	objet.add_child(vue)
	vue.basis = Basis(Quaternion(main.normalized(), Vector3.UP))
	vue.position = -(vue.basis * main) * .6
	var bout_ := _plaie(.050)
	bout_.position = vue.position
	objet.add_child(bout_)
	var forme := CollisionShape3D.new()
	var k := CapsuleShape3D.new()
	k.radius = .055
	k.height = .46
	forme.shape = k
	objet.add_child(forme)
	sk.set_bone_pose_scale(os, Vector3.ONE * .001)
	if not is_instance_valid(_moignon):
		var a := BoneAttachment3D.new()
		a.bone_name = "upperarm_" + c
		sk.add_child(a)
		_moignon = _plaie(.064)
		a.add_child(_moignon)
		_moignon.position = sk.get_bone_rest(os).origin * .97
	_moignon.material_override = chair()
	bander(false)
	return objet
func moignon() -> Vector3: return _moignon.global_position if is_instance_valid(_moignon) else global_position + Vector3.UP
func bander(oui: bool) -> void:
	if is_instance_valid(_bandage): _bandage.queue_free()
	_bandage = null
	if not oui or not is_instance_valid(_moignon): return
	_bandage = MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = .074
	c.height = .21
	_bandage.mesh = c
	_bandage.material_override = Outils.pbr("laine", 3., Color(.62, .55, .48), .95)
	_moignon.add_child(_bandage)
	var axe := _moignon.position.normalized()
	_bandage.basis = Basis(Quaternion(Vector3.UP, axe))
	_bandage.position = axe * -.05
func recoudre(c: String) -> void: # il reste un manchon de gaze autour du coude
	sk.set_bone_pose_scale(id["lowerarm_" + c], Vector3.ONE)
	bander(true)
func montrer_tete(oui: bool) -> void:
	if not sans: sk.set_bone_pose_scale(id.head, Vector3.ONE * (1. if oui else .001))
func sans_tete() -> void:
	sans = true
	sk.set_bone_pose_scale(id.head, Vector3.ONE * .001)
	var a := BoneAttachment3D.new()
	a.bone_name = "neck_01"
	sk.add_child(a)
	var cou := _plaie(.068)
	a.add_child(cou)
	cou.position = sk.get_bone_rest(id.head).origin * .85
var _vues := []
'''))
ed('scripts/joueur.gd',('''	if partie.en_jeu and local: piloter(dt)
	elif not local: suivre(dt)''','''	if partie.prises.tient(id): partie.prises.corps[id].piloter(dt)
	elif partie.en_jeu and local: piloter(dt)
	elif not local: suivre(dt)'''),
('func animer(dt: float) -> void:\n','''func animer(dt: float) -> void:
	if partie.prises.tient(id):
		if tenu: tenu.visible = false
		partie.prises.corps[id].animer(dt)
		return
'''),
('	if not vivant() or not bouge: return\n','	if not vivant() or not bouge or partie.prises.tient(id): return\n'))
ed('scripts/partie.gd',('var ski := Ski.new()\n','var ski := Ski.new()\nvar prises := Prises.new()\n'),
('	ski.installer(self)\n	add_child(ski)\n','	ski.installer(self)\n	add_child(ski)\n	prises.installer(self)\n	add_child(prises)\n'),
('	ski.debut()\n','	ski.debut()\n	prises.vider()\n'),('	ski.vider()\n','	ski.vider()\n	prises.vider()\n'),
('	ski.actions(j,aj)\n','	ski.actions(j,aj)\n	prises.actions(j,aj)\n'),
('''	if l.is_empty():
		j.choix_geste=""
''','''	var soi := prises.action_propre(j)
	if soi.size() and (l.is_empty() or soi.k == "garrot"): return soi
	if l.is_empty():
		j.choix_geste=""
'''),
('	if k == "ski":\n','	if prises.demander(k,a,j): return\n	if k == "ski":\n'),
('	pistes.actualiser(dt)\n','	pistes.actualiser(dt)\n	prises.actualiser(dt)\n'),
('func pres_du_feu(','func cours_neige(id: int) -> bool: return prises.cours.has(id) and prises.cours[id].genre == "neige"\nfunc pres_du_feu('),
('func chute_de_neige(','''@rpc("authority", "call_local", "reliable")
func _gerbe_main(o: Vector3) -> void:
	neige.kick(o, Vector3(0, 3., 0), 24)
	Effets.gerbe(self, o, Vector3.UP, "neige", 1.)
	Sons.jouer("neige_glisse", o, 3., 1.2, 40.)
	Sons.jouer("choc_mou", o, 3., 1.1, 40.)
func chute_de_neige('''))
ed('scripts/armes.gd',('	if n == cour or (','	if n != "lampe" and J.partie.prises.manque.has(J.id): return\n	if n == cour or ('))
ed('scripts/interface.gd',('func coup(f: float)','''func trou_noir(attente: float) -> void: # tout s'éteint net
	await get_tree().create_timer(attente).timeout
	noir()
func coup(f: float)'''))
ed('scripts/ski.gd',('## Le corps finit sa course tout seul.\n','''func choc_arbre(o: Vector3, choc: float) -> void:
	if P.en_ligne(): _choc_arbre.rpc(o, choc)
	else: _choc_arbre(o, choc)
@rpc("any_peer", "call_local", "reliable")
func _choc_arbre(o: Vector3, choc: float) -> void:
	Sons.jouer("choc_tronc", o + Vector3.UP, clampf(choc - 4., 0., 6.), .8, 50.)
	Sons.jouer("os", o + Vector3.UP, 0., .9, 30.)
	for k in 4: Effets.nuage(P, o + Vector3(randf_range(-1.2, 1.2), randf_range(3., 5.5), randf_range(-1.2, 1.2)), .7, Color(.88, .91, .96, .34), Vector3(0, -2.4, 0), 11)

## Le corps finit sa course tout seul.
'''))
# le sang : des gouttes lourdes qui tachent la neige là où elles retombent
ed('scripts/effets.gd',('static func matiere_de(','''static var _sang: ShaderMaterial
static func _gouttes(p: Node, o: Vector3, d: Vector3, n: int, v: float) -> void:
	var f := GPUParticles3D.new()
	f.one_shot = true
	f.explosiveness = .82
	f.amount = n
	f.lifetime = 1.5
	var m := ParticleProcessMaterial.new()
	m.direction = d
	m.spread = 34.
	m.initial_velocity_min = v * .35
	m.initial_velocity_max = v
	m.gravity = Vector3(0, -9.8, 0)
	m.damping_min = .2
	m.damping_max = .9
	m.scale_min = .35
	m.scale_max = 1.5
	m.particle_flag_align_y = true
	var q := CapsuleMesh.new()
	q.radius = .0085
	q.height = .046
	q.radial_segments = 6
	q.rings = 2
	var t := StandardMaterial3D.new()
	t.albedo_color = Color(.20, .006, .005)
	t.roughness = .12
	t.metallic_specular = .7
	q.material = t
	f.process_material = m
	f.draw_pass_1 = q
	f.emitting = true
	p.add_child(f)
	f.global_position = o
	f.finished.connect(f.queue_free)
static func giclure(p: Partie, o: Vector3, d: Vector3, force := 1.) -> void:
	d = d.normalized()
	_gouttes(p, o, d, int(70 * force), 4.6 * force)
	nuage(p, o, .16 * force, Color(.24, .012, .01, .30), d * 1.6, 6)
	for i in int(9 * force): # chaque tache est à l'endroit où la goutte serait tombée
		var v := (d + Vector3(randf_range(-.5, .5), randf_range(-.2, .5), randf_range(-.5, .5))) * randf_range(1.2, 4.2) * force
		var h := maxf(.1, o.y - p.monde.sol(o.x, o.z))
		var u := (v.y + sqrt(maxf(0., v.y * v.y + 19.6 * h))) / 9.8
		tache(p, o + Vector3(v.x, 0., v.z) * u, randf_range(.10, .42) * force, u * .8)
static func goutte(p: Partie, o: Vector3) -> void:
	_gouttes(p, o, Vector3.DOWN, 3, .8)
	tache(p, o + Vector3(randf_range(-.12, .12), 0, randf_range(-.12, .12)), randf_range(.05, .13), .4)
static var _taches: Array[Decal] = []
static var _tex: Texture2D
static func tache(p: Partie, o: Vector3, r: float, attente := 0.) -> void:
	if not _tex: _tex = load("res://tex/sang_tache.png")
	var d := Decal.new()
	d.texture_albedo = _tex
	d.modulate = Color(1., 1., 1., 0.)
	d.size = Vector3(r * 2., .7, r * 2.)
	d.normal_fade = .2
	d.distance_fade_enabled = true
	d.distance_fade_begin = 30.
	d.distance_fade_length = 10.
	p.rn.add_child(d)
	d.global_position = Vector3(o.x, p.monde.sol(o.x, o.z) + p.monde.neige(o.x, o.z) * .8, o.z)
	d.rotation.y = randf() * TAU
	d.create_tween().tween_property(d, "modulate:a", 1., .06).set_delay(attente)
	_taches = _taches.filter(func(x): return is_instance_valid(x))
	_taches.append(d)
	if _taches.size() > 90: _taches.pop_front().queue_free()
static func matiere_de('''))
open('../jeu/ombres/chair.gdshader','w',encoding='utf8',newline='\n').write('''shader_type spatial;
// Une plaie : muscle sombre et humide, l'os clair au centre, des lambeaux autour.
varying vec3 o;
float h(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){o=NORMAL;VERTEX*=1.+.34*(b(NORMAL*4.)-.5)+.20*(b(NORMAL*11.)-.5);}
void fragment(){float n=b(o*5.),m=b(o*17.);float os=smoothstep(.93,.96,abs(o.y)+.05*(m-.5));vec3 c=mix(vec3(.075,.004,.004),vec3(.26,.020,.016),n*.7+m*.3);ALBEDO=mix(c,vec3(.50,.42,.33),os*.8);ROUGHNESS=mix(.16,.5,m);SPECULAR=.7;}
''')
from PIL import Image,ImageFilter
import numpy as np
r=np.random.default_rng(4); N=256; y,x=np.mgrid[:N,:N]/N*2-1; a=np.zeros((N,N))
def rond(cx,cy,q,e=1.,an=0.):
    u=(x-cx)*np.cos(an)+(y-cy)*np.sin(an); v=-(x-cx)*np.sin(an)+(y-cy)*np.cos(an); return np.clip((1-np.hypot(u/q,v/(q*e)))*8,0,1)
for i in range(9): a=np.maximum(a,rond(r.normal(0,.13),r.normal(0,.13),r.uniform(.12,.30)))
for i in range(46): t=r.uniform(0,6.28); d=r.uniform(.3,.92); a=np.maximum(a,rond(d*np.cos(t),d*np.sin(t),r.uniform(.012,.06),r.uniform(.3,1.),t+1.57))
im=Image.fromarray((a*255).astype('u1')).filter(ImageFilter.GaussianBlur(1.3)); b=np.asarray(im)/255.; bord=np.asarray(im.filter(ImageFilter.GaussianBlur(9)))/255.
c=np.zeros((N,N,4)); c[...,0]=.42-.20*bord; c[...,1]=.016; c[...,2]=.012; c[...,3]=np.clip(b*.94+.22*bord*(1-b),0,1); Image.fromarray((c*255).astype('u1')).save('../jeu/tex/sang_tache.png')
