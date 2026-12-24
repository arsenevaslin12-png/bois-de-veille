extends RefCounted
## Le cou et la tête. Rien n'est joué en boucle : chaque vertèbre suit la précédente avec un retard,
## le museau cherche vraiment la neige, et l'animal arrache, mâche, relève la tête, écoute quand il veut.
const FLEXION := {cerf = [.40, .26, .14, .0], loup = [.30, .24, .12], renard = [.34, .10], sanglier = [.22, .08], lievre = [.34, .10]}
const FACE := {cerf = 1.02, loup = .95, renard = 1., sanglier = .80, lievre = .85} # inclinaison du chanfrein quand le museau est au sol
const POINTES := {} # espèce -> bout du museau dans le repère de l'os de la tête
static var _pointes := {}
var post
var b: Bete
var os := PackedInt32Array()
var tete := -1
var machoire := -1
var oreilles := []
var pointe := Vector3.ZERO
var atlas := -1            # là où le crâne pivote vraiment
var poitrail := 0.   # l'avant-main descend avec le cou, les antérieurs fléchissent
const PLONGE := {cerf = .27, loup = .24, renard = .22, sanglier = .10, lievre = .14}
var h := RandomNumberGenerator.new()
var f := PackedFloat32Array()      # abaissement de chaque vertèbre, 0 à 1
var vf := PackedFloat32Array()
var lacet := 0.; var vlacet := 0.; var lacet_but := 0.
var roulis := 0.; var vroulis := 0.; var roulis_but := 0.
var coup := 0.; var vcoup := 0.    # petite secousse quand il arrache
var niveau := 0.                   # 0 levée, 1 au sol
var corr := 0.
var acte := "leve"
var t := 0.
var restes := 0
var mache := 0.
var ph := 0.
var infos := []
var or_t := [1., 1.4]; var or_but := [0., 0.]; var or_a := [0., 0.]

func preparer(p) -> void:
	post = p
	b = p.bete
	h.randomize()
	var sk: Skeleton3D = p.get_skeleton()
	var grand := b.espece in ["cerf", "loup"]
	for n in (["neck_01", "neck_02", "neck1", "neck2"] if b.espece == "cerf" else ["neck_01", "neck1", "neck2"] if b.espece == "loup" else ["cou", "tete"]): os.append(sk.find_bone(n))
	tete = sk.find_bone("head" if grand else "tete")
	if grand: atlas = sk.find_bone("neck2")
	machoire = sk.find_bone("jaw_01" if grand else "machoire")
	for n in (["ear.L_01", "ear.R_01"] if grand else ["oreille0", "oreille1"] if b.espece != "lievre" else ["oreille-1", "oreille1"]): oreilles.append(sk.find_bone(n))
	f.resize(os.size())
	vf.resize(os.size())
	t = h.randf_range(0., 3.)
	var cle := b.espece + str(b.biche)
	if not _pointes.has(cle):
		var repere := b.modele.global_transform.affine_inverse() * sk.global_transform
		var plafond := (repere * sk.get_bone_global_rest(tete).origin).y
		var mieux := -INF
		var crane := {tete: true}
		for i in sk.get_bone_count():
			var j := sk.get_bone_parent(i)
			if crane.has(j) and not "ear" in sk.get_bone_name(i) and not "oreille" in sk.get_bone_name(i): crane[i] = true
		for m in Outils.mailles(b.modele):
			if not m.skin or m.name.begins_with("Pelage"): continue
			var liens := {} # indice dans la peau -> os
			for i in m.skin.get_bind_count():
				liens[i] = sk.find_bone(m.skin.get_bind_name(i)) if m.skin.get_bind_name(i) != "" else m.skin.get_bind_bone(i)
			for s in m.mesh.get_surface_count():
				var a := m.mesh.surface_get_arrays(s)
				if a[Mesh.ARRAY_BONES] == null: continue
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var bo = a[Mesh.ARRAY_BONES]
				var w = a[Mesh.ARRAY_WEIGHTS]
				var nb: int = bo.size() / v.size()
				for i in range(0, v.size(), 2):
					var poids := 0.
					var lien := 0
					for k in nb:
						var x: int = liens[int(bo[i * nb + k])]
						if crane.has(x):
							poids += w[i * nb + k]
							lien = int(bo[i * nb + k])
					if poids < .6: continue
					var ici: Vector3 = sk.get_bone_global_rest(liens[lien]) * (m.skin.get_bind_pose(lien) * v[i])
					var o := repere * ici
					if o.y > plafond + (0. if b.espece == "cerf" else .02): continue
					var q := o.z - .55 * absf(o.x) # le bout du nez, pas une pointe de bois
					if q > mieux: mieux = q; _pointes[cle] = sk.get_bone_global_rest(tete).affine_inverse() * ici
		if not _pointes.has(cle): _pointes[cle] = Vector3.ZERO
	pointe = _pointes[cle]

func _ressort(x: float, v: float, but: float, w: float, z: float, dt: float) -> Vector2:
	v += (w * w * (but - x) - 2. * z * w * v) * dt
	return Vector2(x + v * dt, v)

func _decider(dt: float) -> void:
	t -= dt
	var bas: bool = post.vise > .5
	if not bas:
		if acte != "leve":
			acte = "leve"
			t = h.randf_range(.3, 1.2)
		if t < 0.: # debout : un coup d'œil, une pause, jamais un balancement
			t = h.randf_range(.5, 3.8)
			var alerte: bool = b.etat in ["guette", "retour", "fuit"]
			lacet_but = h.randfn(0., .16 if alerte else .30) if h.randf() < .75 else 0.
			roulis_but = h.randfn(0., .07)
		niveau = 0.
		mache = maxf(0., mache - dt * .5)
		return
	if acte == "leve":
		acte = "descend"
		t = h.randf_range(.7, 1.2)
		restes = h.randi_range(2, 6)
		lacet_but = h.randf_range(-.18, .18)
	if t < 0.:
		match acte:
			"descend", "avance":
				acte = "arrache"
				t = h.randf_range(.25, .9)
			"arrache":
				restes -= 1
				if restes > 0: # il tire, le museau saute un peu, puis revient à côté
					vcoup += h.randf_range(1.1, 2.3) * (.6 if b.etat == "boit" else 1.)
					vlacet += h.randf_range(-.9, .9)
					vroulis += h.randf_range(-.8, .8)
					mache = 1.
					t = h.randf_range(.35, 1.3)
					if h.randf() < .3:
						acte = "avance"
						lacet_but = clampf(lacet_but + h.randf_range(-.34, .34), -.42, .42)
						roulis_but = h.randf_range(-.10, .10)
						t = h.randf_range(.5, .9)
				elif h.randf() < .6 and b.etat not in ["boit", "piste"]:
					acte = "mache"
					t = h.randf_range(1.3, 4.2)
					lacet_but = h.randf_range(-.55, .55)
				else:
					acte = "avance"
					lacet_but = h.randf_range(-.36, .36)
					restes = h.randi_range(2, 7)
					t = h.randf_range(.5, 1.1)
			"mache":
				if h.randf() < .35:
					lacet_but = h.randf_range(-.6, .6)
					t = h.randf_range(.6, 1.8)
					acte = "ecoute"
				else:
					acte = "descend"
					restes = h.randi_range(2, 6)
					lacet_but = h.randf_range(-.3, .3)
					t = h.randf_range(.8, 1.3)
			_:
				acte = "descend"
				restes = h.randi_range(2, 6)
				t = h.randf_range(.8, 1.3)
	niveau = {descend = 1., avance = .90, arrache = 1., mache = .52, ecoute = .16}.get(acte, 1.)
	if acte == "mache": mache = 1.
	elif acte != "arrache": mache = maxf(0., mache - dt)

func _pencher(sk: Skeleton3D, r: Basis) -> void: # le crâne tourne autour de l'atlas, le cou garde sa longueur
	if atlas < 0:
		post._incliner(sk, tete, r)
		return
	var g := sk.get_bone_global_pose(tete)
	var o := sk.get_bone_global_pose(atlas).origin
	var h_ := Transform3D(r * g.basis, o + r * (g.origin - o))
	var l := sk.get_bone_global_pose(sk.get_bone_parent(tete)).affine_inverse() * h_
	sk.set_bone_pose_rotation(tete, l.basis.get_rotation_quaternion())
	sk.set_bone_pose_position(tete, l.origin)

func appliquer(dt: float) -> void:
	if atlas >= 0: post.get_skeleton().set_bone_pose_position(tete, post.get_skeleton().get_bone_rest(tete).origin)
	var sk: Skeleton3D = post.get_skeleton()
	dt = minf(dt, .05)
	_decider(dt)
	var pas := maxi(1, ceili(dt / .012))
	var d := dt / pas
	var peur: bool = b.etat in ["fuit", "guette"]
	var w0 := 8.5 if peur else 5.2 if niveau < f[0] else 3.7
	for q in pas:
		for k in f.size():
			var r := _ressort(f[k], vf[k], niveau if k == 0 else f[k - 1], w0 * (1. + .75 * k), .82, d)
			f[k] = r.x
			vf[k] = r.y
		var l := _ressort(lacet, vlacet, lacet_but, 7.5 if niveau < .3 else 4.6, .72, d)
		lacet = l.x
		vlacet = l.y
		l = _ressort(roulis, vroulis, roulis_but, 6., .55, d)
		roulis = l.x
		vroulis = l.y
		l = _ressort(coup, vcoup, 0., 15., .42, d)
		coup = l.x
		vcoup = l.y
	var moyen := 0.
	for x in f: moyen += x / f.size()
	post.poids = clampf(moyen, 0., 1.)
	poitrail = float(PLONGE[b.espece]) * f[0] * (1. - b.couché)
	var calme: float = 1. - b.couché * .72
	var A: Array = FLEXION[b.espece]
	if b.etat != "fouille" or b.espece != "sanglier":
		for k in os.size():
			if os[k] < 0: continue
			var angle: float = A[k] * f[k] * calme + corr * calme * (.6 if k == 0 else .4 / maxf(1., os.size() - 1.)) - coup * (.10 + .10 * k)
			post._incliner(sk, os[k], Basis(Vector3.UP, lacet * (.34 if k else .22) * (1. if niveau < .6 else .8)) * Basis(Vector3.RIGHT, angle))
	_pencher(sk, Basis(Vector3.BACK, roulis + .5 * coup * signf(roulis_but + .01)) * Basis(Vector3.UP, lacet * .25) * Basis(Vector3.RIGHT, -.5 * coup))
	# Le chanfrein garde un angle naturel : le cou descend, la tête ne se replie pas sous le poitrail.
	var bas_: float = f[f.size() - 1] * calme
	if bas_ > .02 and b.espece != "lievre":
		var g := sk.global_transform * sk.get_bone_global_pose(tete)
		var nez := b.global_basis.inverse() * (g * pointe - g.origin)
		var pente := atan2(-nez.y, Vector2(nez.x, nez.z).length() * signf(nez.z + .001))
		_pencher(sk, Basis(Vector3.RIGHT, clampf(float(FACE[b.espece]) - pente, -1.3, 1.) * bas_))
	# Le museau s'arrête sur la vraie surface, quelle que soit la pente.
	if b.partie.arg.has("essai"):
		var g_ := sk.global_transform * sk.get_bone_global_pose(tete)
		infos = [g_ * pointe, g_.origin, corr]
	if post.vise > .5 and niveau > .85 and f[f.size() - 1] > .55 and b.etat not in ["dort", "blesse", "fouille"]:
		var m := sk.global_transform * (sk.get_bone_global_pose(tete) * pointe)
		var haut: float = m.y - post.Relief.surface(b.partie.monde, m)
		corr = clampf(corr + clampf(haut - .015, -.25, .25) * dt * 10. / maxf(.4, float(b.S.l)), -.6, 1.15)
	else: corr = lerpf(corr, 0., 1. - exp(-dt * 2.5))
	ph += dt * (9.5 if b.espece != "cerf" else 8.2) * (1. + .12 * sin(ph * .31))
	if machoire >= 0 and mache > .01: # les ruminants broient de côté
		var ouvre := maxf(0., sin(ph)) * mache
		post._incliner(sk, machoire, Basis(Vector3.UP, .10 * mache * sin(ph * .5) * (1. if b.espece == "cerf" else .3)) * Basis(Vector3.RIGHT, .16 * ouvre))
	for i in 2: # une oreille à la fois, d'un coup sec
		or_t[i] -= dt
		if or_t[i] < 0.:
			or_t[i] = h.randf_range(.3, 4.5)
			or_but[i] = h.randf_range(-.55, .55) if h.randf() < .7 else 0.
		or_a[i] = lerpf(or_a[i], or_but[i], 1. - exp(-dt * 19.))
		if oreilles[i] >= 0: post._incliner(sk, oreilles[i], Basis(Vector3.UP, or_a[i]) * Basis(Vector3.RIGHT, -1.15 * f[0] if b.espece == "lievre" else 0.))
