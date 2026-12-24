extends SkeletonModifier3D
## La surface des quatre appuis détermine l'assiette du corps. Les jambes
## absorbent séparément les petits décrochements pendant les temps d'appui.
const Relief = preload("res://scripts/chute_bete.gd")
const Pieds = preload("res://scripts/appuis_betes.gd")
var bete: Bete
var poids := 0.
var vise := 0. # 1 : il veut baisser la tête
var encolure := preload("res://scripts/encolure.gd").new()
var foulee := preload("res://scripts/foulee.gd").new()
var indices := PackedInt32Array()
var pattes: Array = []
var hauteur := 0.
var roulis := 0.
var assiette := 0.
var decal: Decal
var premier := true
var sol_t:=0.
var precedent:=Vector3.INF
var ombre: Texture2D

func _ready() -> void:
	var sk := get_skeleton()
	var genre := bete.espece
	var vertebres: Array = {"cerf":["neck_01","neck_02","neck1","neck2"],"renard":["cou","tete"],"loup":["neck_01","neck1","neck2"]}.get(genre,[])
	for n in vertebres: indices.append(sk.find_bone(n))
	var rest := bete.modele.global_transform.affine_inverse()*sk.global_transform
	ombre = Outils.rond()
	decal = _ombre(.76*bete.S.l,1.29*bete.S.l,.39)
	for i in 4:
		var n := "pied%d"%i
		if genre in ["cerf","loup"]:
			n=("front" if i<2 else "rear")+("Horselink" if genre=="loup" and i<2 else "Foot")+(".L" if i%2==0 else ".R")
		var id := sk.find_bone(n)
		var base := Vector3.ZERO
		var nb := 0.
		for point: Vector3 in Pieds.PIEDS[genre][i]:
			if point.y>24.: continue
			nb+=1.
			base+=point*.001
		base/=maxf(nb,1.)
		var inverse:Transform3D=(rest*sk.get_bone_global_rest(id)).affine_inverse()
		var local: Vector3=inverse*base
		var bords:=PackedVector3Array()
		for q0:Vector3 in Pieds.PIEDS[genre][i]:
			if q0.y<=26.: bords.append(inverse*(q0*.001))
		var largeur := clampf(float(bete.S.rayon)*.91,.165,.31)
		var epaule:="cuisse%d"%i
		if genre in ["cerf","loup"]:
			epaule=("front" if i<2 else "rear")+"Upr"+(".L" if i%2==0 else ".R")
		pattes.append([id,base,local,_ombre(largeur,largeur*1.27,.79),sk.find_bone(epaule),bords])
		var q: Decal = pattes[-1][3]
		q.position=base

	foulee.preparer(bete,pattes)
	encolure.preparer(self)

func _ombre(x: float,z: float, densite:float) -> Decal:
	var d:=Decal.new()
	d.texture_albedo=ombre
	d.modulate=Color(.045,.064,.105,densite)
	d.size=Vector3(x,.82,z)
	d.cull_mask=2
	d.normal_fade=.13
	d.upper_fade=.18
	d.lower_fade=.18
	d.distance_fade_enabled=true
	d.distance_fade_begin=9.
	d.distance_fade_length=6.
	bete.add_child(d)
	return d

func terrain(dt: float) -> void:
	var o:=bete.global_position
	sol_t-=dt
	if not premier and sol_t>0. and precedent.distance_squared_to(o)<.085: return
	sol_t=.046 if bete.v>.1 else .185
	var w:=bete.partie.monde
	var alt:=PackedFloat32Array()
	var appuis:=PackedVector3Array()
	var centre:=Vector3.ZERO
	var y:=0.
	for p in pattes:
		var v:Vector3=p[1]
		var point:=bete.to_global(v)
		var h:=Relief.surface(w,point)-o.y-.008
		alt.append(h)
		appuis.append(v)
		centre+=v*.25
		y+=h*.25
	var xx:=.00001
	var xz:=0.
	var zz:=.00001
	var xy:=0.
	var zy:=0.
	for i in 4:
		var a:=appuis[i]-centre
		var b:=alt[i]-y
		xx+=a.x*a.x
		zz+=a.z*a.z
		xz+=a.x*a.z
		xy+=a.x*b
		zy+=a.z*b
	var det:=maxf(xx*zz-xz*xz,.000001)
	var dx:=clampf((xy*zz-zy*xz)/det,-.31,.31)
	var dz:=clampf((zy*xx-xy*xz)/det,-.72,.72)
	var k:=1. if premier or precedent.distance_squared_to(o)>4. else .66
	var enfoncement:=minf(.018,w.neige(o.x,o.z)*.18)
	# Quand le pied s'avance sous la hanche sur une pente, le ventre redescend.
	if bete.espece in ["sanglier","cerf"]:
		var longueur:=.48 if bete.espece=="sanglier" else .97
		enfoncement+=minf(.106,longueur*(dx*dx+dz*dz)*.32)*(1.-smoothstep(1.7,4.8,bete.v))
	if bete.espece=="loup":
		enfoncement-=minf(.077,.125*(dx*dx+dz*dz))
		dz*=.74
	hauteur=lerpf(hauteur,clampf(y-centre.x*dx-centre.z*dz-enfoncement,-.22,.22),k)
	roulis=lerpf(roulis,atan(dx)*.7,k)
	assiette=lerpf(assiette,-atan(dz)*.95,k)
	precedent=o
	premier=false
	decal.position=Vector3(centre.x,hauteur,centre.z)

func _process_modification() -> void:
	if not bete or bete.mort or not bete.visible: return
	var sk := get_skeleton()
	if foulee.energie>.001 and bete.etat!="mulote" and bete.couché<.025 and not (bete.espece=="loup" and bete.mord>.6):
		# Les angles de locomotion sont absolus, indépendants du clip éloigné.
		sk.reset_bone_poses()
	foulee.animer_corps()
	if bete.espece=="cerf" and bete.couché>.001:
		# Chaque angle est mesuré depuis la verticale descendante. L'épaule
		# se ferme vers l'arrière, le canon se replie sous l'avant-bras.
		for k in 4:
			var avant:=k<2
			var cote:=(".L" if k%2==0 else ".R")
			var chaine:=("front" if avant else "rear")
			var pli:=bete.couché
			var angles:=[-1.37,1.12,-1.52] if avant else [.98,-1.14,1.48]
			var segments:=["Upr","Lwr","Horselink","Foot"]
			for j in 3:
				var a:=sk.find_bone(chaine+segments[j]+cote)
				var b:=sk.find_bone(chaine+segments[j+1]+cote)
				var d:=sk.get_bone_global_pose(b).origin-sk.get_bone_global_pose(a).origin
				_flechir(sk,a,angle_difference(angles[j],atan2(d.z,-d.y))*pli)
	if bete.partie.moi and bete.position.distance_squared_to(bete.partie.moi.position)<289.:
		if bete.espece=="renard" and bete.etat=="mulote":
			var progression:=clampf((1.58-bete.t)/.64,0.,1.)
			var plie:=sin(PI*progression)
			var allonge:=sin(TAU*progression)
			for k in 4:
				var avant:=k<2
				_flechir(sk,sk.find_bone("cuisse%d"%k),(-.39 if avant else .59)*plie-.27*allonge)
				_flechir(sk,sk.find_bone("jambe%d"%k),(.97 if avant else -.85)*plie+.19*allonge)
				_flechir(sk,sk.find_bone("pied%d"%k),(-.26 if avant else .29)*plie)
			_flechir(sk,sk.find_bone("queue"),.48*plie)
	if bete.couché>.001 and bete.espece!="cerf":
		for k in 4:
			var sens:=1. if k<2 else -1.
			var pli:=bete.couché
			_flechir(sk,pattes[k][4],sens*1.16*pli)
			_flechir(sk,sk.get_bone_parent(pattes[k][0]),-sens*2.15*pli)
			_flechir(sk,pattes[k][0],sens*1.17*pli)
	foulee.membres(pattes)
	if absf(bete.regard)>.009:
		var col:=indices
		if col.is_empty(): col=PackedInt32Array([sk.find_bone("cou")])
		for i in col:
			if i>=0: _incliner(sk,i,Basis(Vector3.UP,bete.regard*.72/col.size()))
	if bete.espece=="cerf" and bete.etat in ["guette","retour"]:
		# La tête suit le bruit, indépendamment de la direction du corps.
		var bruit:=bete.to_local(bete.alerte_source)
		var regard:=clampf(atan2(bruit.x,bruit.z),-.62,.62)
		var attention:=1.-poids
		for i in indices:
			var axe:=sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.orthonormalized()
			var mouvement:=Basis(Vector3.UP,regard*.25*attention)
			sk.set_bone_pose_rotation(i,(axe.inverse()*mouvement*axe).get_rotation_quaternion()*sk.get_bone_pose_rotation(i))
	encolure.appliquer(get_process_delta_time())

func _flechir(sk:Skeleton3D,id:int,angle:float) -> void:
	_incliner(sk,id,Basis(Vector3.RIGHT,angle))

func _incliner(sk:Skeleton3D,id:int,rotation:Basis) -> void:
	var axe:=sk.get_bone_global_pose(sk.get_bone_parent(id)).basis.orthonormalized()
	sk.set_bone_pose_rotation(id,(axe.inverse()*rotation*axe).get_rotation_quaternion()*sk.get_bone_pose_rotation(id))
