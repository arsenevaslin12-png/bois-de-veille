extends RefCounted
## Chute articulée. Les appuis se calculent une fois au tir. Aucune physique
## ni animation ne reste active une fois l'animal posé sur la neige.

# Repères en mètres dans la pose de repos, mesurés après application des skins.
# Les sabots ne sont pas au bout de l'os du pied sur ces cinq squelettes.
const Appuis := preload("res://scripts/appuis_betes.gd")
const MORPHO := {
	"cerf": [Vector3(.113, 1.035, -.16), .238, "hips"],
	"loup": [Vector3(-.027, .61, -.015), .164, "hips"],
	"lievre": [Vector3(0, .146, .005), .066, "bassin"],
	"renard": [Vector3(.144, .4, .005), .121, "bassin"],
	"sanglier": [Vector3(0, .532, -.094), .195, "bassin"]
}

# Extrémités et bords extérieurs des deux bois, points du maillage du cerf.
const BOIS := [
	Vector3(-.169,1.689,.832),Vector3(-.255,1.785,.66),Vector3(-.31,1.875,.585),
	Vector3(-.503,2.,.388),Vector3(-.553,2.028,.29),Vector3(-.468,2.12,.47),
	Vector3(-.446,2.219,.221),Vector3(-.404,2.106,.662),Vector3(-.343,1.945,.802),
	Vector3(.37,1.67,.593),Vector3(.398,1.79,.427),Vector3(.522,1.881,.558),
	Vector3(.533,1.902,.575),Vector3(.547,2.096,.294),Vector3(.532,2.122,.315),
	Vector3(.429,2.243,.316),Vector3(.421,1.97,-.065),Vector3(.444,1.981,.037),
	Vector3(.465,2.06,.132),Vector3(.304,1.887,.812),Vector3(.367,1.898,.71)
]

var sk: Skeleton3D
var modele: Node3D
var monde: Monde
var espece: String
var morpho: Array
var repos: Transform3D
var avant: Transform3D
var apres: Transform3D
var centre: Vector3
var cote: float
var taille: float
var biche: bool
var id_bassin: int
var debut: Array[Transform3D]
var fin: Array[Transform3D]
var genoux := {}
var termine := false
var hors_portee := false
var thorax := -1
var museau := -1
var force_choc := .0
var elan := Vector3.ZERO

# Même interpolation de la litière et du relief proche que sol.gdshader.
# Les marques éphémères de la texture GPU ne modifient pas les appuis.
static func surface(m: Monde, p: Vector3) -> float:
	var x := p.x
	var z := p.z
	var a := clampf(x*4.+840.,0.,1679.999)
	var b := clampf(z*4.+840.,0.,1679.999)
	var k := (int(b)*1681+int(a))*4
	var c := m.couvert_sol
	var ep := lerpf(lerpf(c[k], c[k+4], a-int(a)), lerpf(c[k+6724], c[k+6728], a-int(a)), b-int(b))/510.
	var voisins := m.sol(x+.185,z)+m.sol(x-.185,z)+m.sol(x,z+.185)+m.sol(x,z-.185)
	return lerpf(m.sol(x,z), voisins*.25, .55)+ep+.008

func lieu() -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(id_bassin).origin

func _tourner(i: int, rotation: Basis) -> void:
	var r := sk.get_bone_global_pose(i)
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(i))
	var local := parent.basis.inverse() * rotation * r.basis
	sk.set_bone_pose_rotation(i, local.get_rotation_quaternion())

func _patte(k: int, bruit: float) -> void:
	var haute := "cuisse%d" % k
	var basse := "jambe%d" % k
	var devant := k < 2
	if espece in ["loup","cerf"]:
		var chaine := "front" if devant else "rear"
		var suffixe := ".L" if k%2 == 0 else ".R"
		haute = chaine+"Upr"+suffixe
		basse = chaine+"Lwr"+suffixe
	var i := sk.find_bone(haute)
	var j := sk.find_bone(basse)
	var a := repos * sk.get_bone_global_rest(i).origin
	var b := repos * sk.get_bone_global_rest(j).origin
	var dessus := signf(a.x-centre.x) == cote
	var sens := -1. if devant else 1.
	var flex := (.49 if dessus else .08)+bruit*.07
	var coude := -.30 if dessus else -.23
	if espece == "cerf":
		# Pose de repos asymétrique. Écarter les deux jarrets sans raidir la patte.
		flex += [.08,-.08,-.11,.11][k]
	if espece in ["lievre","sanglier","renard"]:
		flex *= .76
		coude *= .69
	var r := Basis(Vector3.RIGHT, sens*flex)
	var q := Basis(Vector3.RIGHT, sens*coude)
	var jarret := -1
	var pli := .0
	var c := b
	if espece == "cerf":
		var chaine := "front" if devant else "rear"
		jarret = sk.find_bone(chaine+"Horselink"+(".L" if k%2 == 0 else ".R"))
		c = repos*sk.get_bone_global_rest(jarret).origin
		pli = (.89 if dessus else .18) if devant else (.19 if dessus else -.68)
	var bouts := PackedVector3Array()
	var articulation := Basis(Vector3.RIGHT, pli)
	for appui: Vector3 in Appuis.PIEDS[espece][k]:
		var sabot := c+articulation*(appui*.001-c)
		bouts.append(r*(b+q*(sabot-b)-a))
	var pivot := modele.global_transform * a
	# Gravité : on laisse l'extrémité descendre jusqu'au contact, en gardant
	# les longueurs des segments. Le genou se plie pendant l'affaissement.
	var borne_basse := -.85
	var borne_haute := 1.32
	var ecart := .0
	for passe in 10:
		var angle := (borne_basse+borne_haute)*.5
		var bascule := modele.global_basis*Basis(Vector3.BACK,-cote*angle)
		ecart = INF
		for bout in bouts:
			var point := pivot+bascule*bout
			ecart = minf(ecart,point.y-surface(monde, point)+.003*taille)
			if ecart < 0.: break
		if ecart > 0.:
			borne_basse = angle
		else:
			borne_haute = angle
	if absf(ecart) > .035: hors_portee = true
	var devers := Basis(Vector3.BACK, -cote*borne_haute)
	_tourner(i,devers*r)
	_tourner(j,Basis(devers.x,sens*coude))
	if jarret >= 0: _tourner(jarret,Basis(devers.x,pli))
	genoux[j] = sens*.25

func _cou(bruit: float) -> void:
	var id := sk.find_bone("neck_01" if espece in ["cerf","loup"] else "cou")
	var a := repos * sk.get_bone_global_rest(id).origin
	var appuis: Array = []
	var rayon := .0
	match espece:
		"cerf":
			appuis = [Vector3(.07,1.52,.83)] if biche else BOIS
			rayon = .112 if biche else .064
		"loup":
			appuis = [Vector3(-.045,.824,.607)]
			rayon = .117
		"renard":
			appuis = [Vector3(.16,.525,.397)]
			rayon = .111
		"lievre":
			appuis = [Vector3(0,.297,.127)]
			rayon = .043
		"sanglier":
			appuis = [Vector3(0,.546,.54)]
			rayon = .124
	var r := Basis(Vector3.RIGHT, (.36 if espece == "cerf" else .13) + .1*bruit)
	var axis := Vector3.BACK if espece in ["cerf","lievre"] else Vector3.DOWN
	var lo := -.39 if espece == "cerf" else -.85
	var hi := 1.18
	for passe in 10:
		var angle := (lo+hi)*.5
		var pose := Basis(axis, -cote*angle)*r
		var libre := true
		for p: Vector3 in appuis:
			var q := modele.global_transform * (a+pose*(p-a))
			if q.y < surface(monde,q)+rayon*taille:
				libre = false
				break
		if libre: hi = angle
		else: lo = angle
	if hi > 1.05: hors_portee = true
	_tourner(id, Basis(axis,-cote*hi)*r)

func commencer(b: Bete, impact: Vector3, ou: Vector3) -> void:
	espece = b.espece
	taille = b.global_basis.get_scale().x
	biche = b.biche
	sk = b.sk
	modele = b.modele
	monde = b.partie.monde
	morpho = MORPHO[espece]
	centre = morpho[0]
	id_bassin = sk.find_bone(morpho[2])
	repos = modele.global_transform.affine_inverse() * sk.global_transform
	avant = modele.transform
	for i in sk.get_bone_count(): debut.append(sk.get_bone_pose(i))
	thorax=sk.find_bone("chest" if espece in ["loup","cerf"] else "dos")
	museau=sk.find_bone("jaw_01" if espece=="cerf" else "machoire")
	var local := b.global_basis.inverse()*impact
	force_choc=clampf(local.length()/5.4,.15,1.)
	elan=local.slide(Vector3.UP).limit_length(5.4)*.009*float(b.S.l)
	var levier := b.to_local(ou)-centre
	cote = -1. if local.x+.12*levier.x > 0 else 1.
	var bruit := sin(ou.x*6.28+ou.z*4.12+local.y)
	var cap := clampf((local.x*levier.z-local.z*levier.x)*.063,-.2,.2)
	# Au bord d'une rupture de pente les appuis peuvent devenir inaccessibles.
	# Si un membre arrive en butée, essayer l'autre flanc puis pivoter sur le sol.
	var flanc := cote
	for essai in 5:
		hors_portee = false
		cote = flanc * [1.,-1.,1.,-1.,1.][essai]
		sk.reset_bone_poses()
		_poser(b,cap+[.0,.0,.36,-.36,-.42][essai],bruit,local.z)
		if not hors_portee: break
	for i in sk.get_bone_count(): fin.append(sk.get_bone_pose(i))
	animer(0.)
	var duree := .23+sqrt(2.*centre.y/9.81)*1.28
	var chute:=b.create_tween()
	chute.tween_method(animer, 0., 1., duree)
	# Un seul soulèvement du thorax puis relâchement. Aucun calcul permanent.
	chute.tween_method(_souffle,.0,1.,.61+.28*centre.y)

func _souffle(u:float) -> void:
	var gonfle:=smoothstep(.0,.24,u)*(1.-smoothstep(.24,1.,u))
	var cage:=fin[thorax]
	cage.basis=cage.basis.scaled_local(Vector3(1.+.021*gonfle,1.+.006*gonfle,1.))
	sk.set_bone_pose(thorax,cage)
	if museau>=0:
		var levre:=fin[museau]
		levre.basis*=Basis(Vector3.RIGHT,gonfle*.056)
		sk.set_bone_pose(museau,levre)

func _poser(b: Bete, cap: float, bruit: float, recul: float) -> void:
	var repere := b.global_basis.orthonormalized() * Basis(Vector3.UP, cap)
	var l := float(b.S.l)*taille
	var milieu := b.to_global(centre)+repere*Vector3(-cote*centre.y*.34*taille,0.,recul*.042*l)
	var long := l*.27
	var travers := float(morpho[1])*taille
	var devant := surface(monde,milieu+repere.z*long)
	var derriere := surface(monde,milieu-repere.z*long)
	var cote_d := surface(monde,milieu+repere.x*travers)
	var cote_g := surface(monde,milieu-repere.x*travers)
	var z := (repere.z+Vector3.UP*((devant-derriere)/(2.*long))).normalized()
	var y := z.cross(repere.x+Vector3.UP*((cote_d-cote_g)/(2.*travers))).normalized()
	var plan := Basis(y.cross(z),y,z)
	milieu.y = lerpf(surface(monde,milieu),(devant+derriere)*.5,.67) + travers/maxf(y.y,.58)
	var face := (plan * Basis(Vector3.BACK, cote*(PI*.5-.045+bruit*.025))).scaled(Vector3.ONE*taille)
	apres = b.global_transform.affine_inverse() * Transform3D(face, milieu-face*centre)
	modele.transform = apres
	for k in 4: _patte(k, sin(bruit*3.+k*1.72))
	_cou(bruit)

func animer(t: float) -> void:
	var u := minf(1., t/.78)
	var roulis := smoothstep(.025,.87,t)
	var sol := u*u
	var rebond := sin((t-.78)*PI/.22) if t > .78 else 0.
	var bascule := avant.basis.slerp(apres.basis,roulis)
	bascule*=Basis(Vector3.BACK,-cote*.055*rebond*force_choc)
	var point := (avant*centre).lerp(apres*centre,roulis)
	point+=elan*sin(PI*u)
	point.y = lerpf((avant*centre).y, (apres*centre).y, sol)+rebond*centre.y*.039
	modele.transform = Transform3D(bascule,point-bascule*centre)
	for i in sk.get_bone_count():
		var retard:=.086 if genoux.has(i) else .0
		var pose := debut[i].interpolate_with(fin[i], smoothstep(.02+retard,.91+retard,t))
		if genoux.has(i):
			pose.basis *= Basis(Vector3.RIGHT, float(genoux[i])*sin(t*PI))
		sk.set_bone_pose(i,pose)
	termine = t >= 1.
