extends RefCounted
## Le corps du Wendigo. Les gestes viennent d'animations calculées ; ce script les choisit,
## puis pose chaque patte sur le vrai relief, les mains sur le vrai tronc et le regard sur sa proie.
const CADENCE := {marche = .98, marche_b = .90, rodeur = 1.55, rodeur_b = 1.10, piste = 1.05, trot = 3.9, galop = 8.2, galop_d = 8.2, rampe = .95, court = 5.2, bondit = 6.4}
const BOUCLES := ["attend", "repos", "marche", "marche_b", "rodeur", "rodeur_b", "piste", "trot", "galop", "galop_d", "rampe", "court", "bondit", "recule", "enfoui", "pivot", "pivot_d", "tourne", "tourne_d", "grimpe", "accroche", "epie", "epie_d", "epieb", "epieb_d", "mange"]
const QUATRE := ["attend", "rodeur", "rodeur_b", "piste", "trot", "galop", "galop_d", "rampe", "mange", "bond", "pivot", "pivot_d", "elan", "freine", "ecoute", "ecoute_d", "renifle", "etire", "ebroue", "bondit", "recule", "enfoui", "esquive", "esquive_d", "plonge"]
const TRONC := ["grimpe", "accroche", "epie", "epie_d", "epie_entre", "epie_entre_d", "epie_sort", "epie_sort_d", "epieb", "epieb_d", "epieb_entre", "epieb_entre_d", "epieb_sort", "epieb_sort_d", "gratte", "gratte_d"]
const REGARD := {repos = .85, attend = .8, marche = .8, marche_b = .7, rodeur = .75, rodeur_b = .9, trot = .7, galop = .65, galop_d = .65, court = .6, accroche = .5, epie = .35, epie_d = .35, epieb = .35, epieb_d = .35, rampe = .5, frappe = .4, frappe_d = .4, frappe_b = .3, cri = .5, cri_b = .25, touche = .3, touche_d = .3, pivot = .35, pivot_d = .35, tourne = .35, tourne_d = .35, dresse = .3, baisse = .4, freine = .5, elan = .6, craque = .2, craque_d = .2, mains = .2, mains_d = .2, bondit = .6, recule = .95, esquive = .5, esquive_d = .5, plonge = .35, jaillit = .3}
# Un même acte ne se joue jamais deux fois de suite de la même façon.
const VARIANTES := {cri = ["cri", "cri_b"], frappe = ["frappe", "frappe_d", "frappe_b"], touche = ["touche", "touche_d"], flaire = ["flaire", "flaire_d"], gratte = ["gratte", "gratte_d"], quatre = ["ecoute", "ecoute_d", "renifle", "ecoute", "ebroue", "ecoute_d", "renifle", "etire"], deux = ["craque", "craque_d", "mains", "mains_d"]}
const OISIFS := ["ecoute", "ecoute_d", "renifle", "etire", "craque", "craque_d", "mains", "mains_d"]
const PASSAGES := ["dresse", "baisse"]
const CALMES := ["rode", "cherche", "guette", "embuscade", "tourne", "imite", "rabat"]
const SEUL := ["fenetre", "sort", "ressort", "dedans", "saute", "epie", "mort", "essai", "depece", "esquive", "recule", "plonge", "enfoui", "jaillit", "prise"] # le geste y est imposé
const MONTEE := .7931 # m/s de l'escalade à vitesse normale
const R0 := .30       # rayon du tronc et distance pour lesquels les gestes ont été réglés
const Z0 := .80
const ZG := 1.55      # il griffe à bout de bras
var w: Wendigo
var modele: Node3D
var sk: Skeleton3D
var ap: AnimationPlayer
var id := {}
var par: Array[int] = []
var rq: Array[Quaternion] = []
var rp := PackedVector3Array()
var p := PackedVector3Array()
var q: Array[Quaternion] = []
var origine := PackedVector3Array()
var suite := {}     # os -> lui et tous ses descendants
var ordre: Array[int] = []
var clip := ""
var geste := ""     # geste joué une fois, prioritaire
var fin_geste := 0.
var rythme := 1.
var tete_y := 0.
var tete_x := 0.
var ecarts := {mainG = 0., mainD = 0., piedG = 0., piedD = 0.}
var pose_au_sol := {mainG = true, mainD = true, piedG = true, piedD = true}
var pente := 0.
var assise := 0.
var poils: Array[ShaderMaterial] = []
var peau: ShaderMaterial
var loin := false
var corps_m: MeshInstance3D
var haleine := 2.
var fiche := {}
var noms: Array = []     # même ordre sur toutes les machines, pour le réseau
var hasard := RandomNumberGenerator.new()
var joues := {}      # dernière variante jouée de chaque acte
var file := []       # gestes à enchaîner
var nb_gestes := 0   # suivi par les invités
var oisif := 5.
var guet_bas := false
var boiteux := false
var guide_t := 0.
# Transitions par inertie : la pose affichée garde sa vitesse et rejoint le nouveau geste, sans mélange.
var vu: Array[Quaternion] = []
var vu_avant: Array[Quaternion] = []
var vu_p := Vector3.ZERO
var vu_pa := Vector3.ZERO
var dt_vu := .016
var reste := PackedVector3Array()
var reste_v := PackedVector3Array()
var reste_p := Vector3.ZERO
var reste_pv := Vector3.ZERO
var reste_t := -1.
var raideur := 14.
# Élan du corps
var cap := INF
var lacet := 0.
var allure_avant := 0.
var frein := 0.
var pointe := 0.
var leve_avant := 0.
var enfonce := 0.     # profondeur sous la neige quand il se tapit
var courbe := Vector3.ZERO    # virage, inclinaison, tangage
var courbe_v := Vector3.ZERO
var mou := Vector3.ZERO       # tête et bois, en retard sur le corps
var mou_v := Vector3.ZERO
var tete_monde := Vector3.INF
var tete_vit := Vector3.ZERO
var brut := {}
var brut_q := {}
# Appuis verrouillés dans la neige
var tenu := {mainG = false, mainD = false, piedG = false, piedD = false}
var rattrape := {mainG = false, mainD = false, piedG = false, piedD = false}
var lache_t := {mainG = 1., mainD = 1., piedG = 1., piedD = 1.}
var leve_patte := {mainG = 0., mainD = 0., piedG = 0., piedD = 0.}
var depart := {mainG = Vector3.ZERO, mainD = Vector3.ZERO, piedG = Vector3.ZERO, piedD = Vector3.ZERO}
var ancre := {}
var glisse := {mainG = Vector3.ZERO, mainD = Vector3.ZERO, piedG = Vector3.ZERO, piedD = Vector3.ZERO}

func installer(animal: Wendigo) -> void:
	w = animal
	hasard.randomize()
	modele = Outils.modele("wendigo3")
	w.add_child(modele)
	sk = modele.find_children("*", "Skeleton3D", true, false)[0]
	ap = modele.find_children("*", "AnimationPlayer", true, false)[0]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for n in ap.get_animation_list():
		var a := ap.get_animation(n)
		a.loop_mode = Animation.LOOP_LINEAR if n in BOUCLES else Animation.LOOP_NONE
		fiche[n] = a.length
	noms = fiche.keys()
	noms.sort()
	for i in sk.get_bone_count():
		id[sk.get_bone_name(i)] = i
		par.append(sk.get_bone_parent(i))
		var g := sk.get_bone_global_rest(i)
		rq.append(g.basis.get_rotation_quaternion())
		rp.append(g.origin)
		q.append(rq[i])
		p.append(rp[i])
		origine.append(sk.get_bone_rest(i).origin)
	var restant := range(sk.get_bone_count())
	while restant.size():
		for i: int in restant.duplicate():
			if par[i] < 0 or par[i] in ordre:
				ordre.append(i)
				restant.erase(i)
	for n in ["bassin", "col1", "col2", "col3", "thorax", "cou1", "cou2", "tete", "clavG", "clavD", "brasG", "brasD", "avantG", "avantD", "mainG", "mainD", "cuisseG", "cuisseD", "jambeG", "jambeD", "metatG", "metatD", "piedG", "piedD", "machG", "machD"]:
		var l: Array[int] = []
		for i in ordre:
			if i == id[n] or (par[i] in l): l.append(i)
		suite[n] = l
	_matieres()
	jouer("attend", 0.)

func _matieres() -> void:
	for x in Outils.mailles(modele):
		x.extra_cull_margin = 3.
		x.custom_aabb = AABB(Vector3(-2.2, -1.2, -2.6), Vector3(4.4, 5.2, 5.4))
		var corps := "corps" in x.name
		var a := x.mesh.surface_get_arrays(0) # la forme au repos sert de repère au pelage
		var c := PackedFloat32Array()
		for v: Vector3 in a[Mesh.ARRAY_VERTEX]: c.append_array([v.x, v.y, v.z])
		a[Mesh.ARRAY_CUSTOM0] = c
		var n := ArrayMesh.new()
		n.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		x.mesh = n
		var s := ShaderMaterial.new()
		s.shader = load("res://ombres/wendigo_peau.gdshader")
		var nom := "corps" if corps else "tete"
		for t in ["couleur", "rugosite", "relief", "creux"]: s.set_shader_parameter(t, load("res://tex/wendigo_%s_%s.jpg" % [nom, t]))
		s.set_shader_parameter("tete", 0. if corps else 1.)
		x.set_surface_override_material(0, s)
		if not corps: continue
		peau = s
		corps_m = x
		for k in 14:
			var f := ShaderMaterial.new()
			f.shader = load("res://ombres/wendigo_poil.gdshader")
			f.set_shader_parameter("couche", (k + 1.) / 14.)
			f.set_shader_parameter("couleur", load("res://tex/wendigo_corps_couleur.jpg"))
			poils.append(f)
	_coquilles(1)

func _coquilles(pas: int) -> void: # moins de couches de poil quand il est loin
	var avant: ShaderMaterial
	for k in range(poils.size() - 1, -1, -1):
		if k % pas != pas - 1: continue
		poils[k].next_pass = avant
		avant = poils[k]
	peau.next_pass = avant

# ---------- Choix du geste
func jouer(n: String, fondu := .25, vitesse := 1.) -> void:
	rythme = vitesse
	if n == clip: return
	var phase := 0.
	if clip in CADENCE and n in CADENCE and ap.current_animation != "": phase = ap.current_animation_position / maxf(.01, ap.current_animation_length)
	elif n in ["attend", "repos"] and fondu > 0.: phase = hasard.randf()
	clip = n
	ap.play(n, 0.)
	var debut := phase * float(fiche[n])
	ap.seek(debut, true)
	if fondu <= 0. or vu.is_empty():
		reste_t = -1.
		return
	# Écart de pose et de vitesse avec ce qu'on voyait juste avant : il s'éteint tout seul.
	var a: Array[Quaternion] = []
	for i in sk.get_bone_count(): a.append(sk.get_bone_pose_rotation(i))
	var pa := sk.get_bone_pose_position(ordre[0])
	ap.seek(debut + .016, true)
	reste.resize(a.size())
	reste_v.resize(a.size())
	for i in a.size():
		reste[i] = _angle(vu[i] * a[i].inverse())
		reste_v[i] = (_angle(vu[i] * vu_avant[i].inverse()) / dt_vu - _angle(sk.get_bone_pose_rotation(i) * a[i].inverse()) / .016 * vitesse).limit_length(14.)
	reste_p = vu_p - pa
	reste_pv = ((vu_p - vu_pa) / dt_vu - (sk.get_bone_pose_position(ordre[0]) - pa) / .016 * vitesse).limit_length(4.)
	ap.seek(debut, true)
	raideur = 4.4 / maxf(.05, fondu)
	reste_t = 0.

func _angle(r: Quaternion) -> Vector3: # rotation -> axe × angle, par le plus court
	if r.w < 0.: r = -r
	var s := Vector3(r.x, r.y, r.z)
	var l := s.length()
	return s * (2. if l < 1e-5 else 2. * atan2(l, r.w) / l)

func faire(n: String, fondu := .18, vitesse := 1.) -> void: # un geste entier, puis retour au comportement
	if geste == n and fin_geste > .05: return
	file.clear()
	_lancer(n, fondu, vitesse)

func _lancer(n: String, fondu: float, vitesse: float) -> void:
	geste = n
	nb_gestes += 1
	fin_geste = float(fiche[n]) / vitesse
	if n.begins_with("epie"): guet_bas = n.begins_with("epieb")
	clip = ""
	jouer(n, fondu, vitesse)

func enchainer(suite_: Array) -> void: # [geste, fondu, vitesse], l'un après l'autre
	var a: Array = suite_[0]
	faire(a[0], a[1], a[2])
	file = suite_.slice(1)

func varier(acte: String) -> String:
	var l: Array = VARIANTES[acte]
	var n: String = l[hasard.randi() % l.size()]
	if n == joues.get(acte, ""): n = l[(l.find(n) + 1 + hasard.randi() % (l.size() - 1)) % l.size()]
	joues[acte] = n
	return n

func debout() -> bool: return clip not in QUATRE and clip != "baisse"
func fige() -> bool: # le corps change de posture : les appuis ne doivent pas avancer
	return geste == "baisse" and fin_geste > .50 or geste == "dresse" and fin_geste > .30

func _abandonner(dt: float) -> bool: # un geste d'attente ou de passage cède dès que la suite presse
	if geste in OISIFS: return w.v > .25 or w.etat not in CALMES + ["film", "essai"] or (w.leve > .5) != debout()
	if geste == "baisse": return w.hauteur > .02 or w.v > .9 and fin_geste < .52
	if geste == "dresse": return w.hauteur > .02 or w.v > .5 and fin_geste < .30
	if geste == "freine": return w.v > 1.2 and w.v > allure_avant + dt
	return false

func choisir(dt: float) -> void:
	var monte := w.leve - leve_avant
	leve_avant = w.leve
	var libre := w.etat not in SEUL and w.hauteur < .02 and not w.en_l_air and not w.bas
	if geste != "":
		fin_geste -= dt
		var seuil := 0. if geste.contains("entre") or geste in ["mort", "dresse", "baisse", "elan"] else .10
		if fin_geste > seuil and not _abandonner(dt):
			if clip != geste: jouer(geste, .15)
			return
		if geste == "mort": return
		if not file.is_empty():
			var a: Array = file.pop_front()
			var suivants := file.duplicate()
			_lancer(a[0], a[1], a[2])
			file = suivants
			return
		geste = ""
	var v := w.v
	pointe = maxf(v, pointe - dt * 7.)
	if libre and w.partie.hote():
		# Le passage de quatre à deux pattes est un vrai mouvement, pas un fondu.
		var haut := w.leve > .05 if monte > .0005 else w.leve > .95 if monte < -.0005 else w.leve > .5
		if haut != debout() and v < 1.6:
			_lancer("dresse" if haut else "baisse", .16, 1.)
			return
		if pointe > 4.6 and v < pointe - 1.8 and frein < -5. and w.vit < 1. and clip in ["galop", "galop_d", "trot"]:
			pointe = 0.
			_lancer("freine", .12, 1.)
			w.partie.neige.kick(w.global_transform * Vector3(0, .1, 1.1), w.global_basis.z * 3. + Vector3.UP * 2.2, 30)
			return
		if v < .12 and absf(lacet) < .15 and w.etat in CALMES:
			oisif -= dt
			if oisif < 0.:
				oisif = hasard.randf_range(2.5, 8.)
				_lancer(varier("deux" if debout() else "quatre"), .30, hasard.randf_range(.92, 1.10))
				return
	if w.hauteur > .02:
		var m := absf(w.vitesse_montee)
		if m > .06: jouer("grimpe", .30, w.vitesse_montee / MONTEE)
		else: jouer("accroche", .5)
	elif w.etat == "epie": jouer(("epieb" if guet_bas else "epie") + ("" if w.cote > 0. else "_d"), .2)
	elif w.etat == "prise":
		var g: String = w.partie.prises.genre()
		if g == "neige": jouer("main_tient", .10)
		elif g == "traine": jouer("traine", .30, clampf(v / 1.75, .25, 1.6))
		else: jouer("repos", .4)
	elif w.etat == "depece": jouer("mange", .35)
	elif w.etat == "enfoui": jouer("enfoui", .7)
	elif v < -.12: jouer("recule", .3, clampf(-v / 1.7, .5, 1.6))
	elif w.bas: jouer("rampe", .4, maxf(v / CADENCE.rampe, .0))
	elif w.leve > .5:
		if v > (2.4 if clip == "court" else 3.1): jouer("court", .30, v / CADENCE.court)
		elif v > .16:
			if not clip.begins_with("marche"): boiteux = w.vie < 120. or hasard.randf() < .3
			var pas := "marche_b" if boiteux else "marche"
			jouer(pas, .34, clampf(v / float(CADENCE[pas]), .55, 1.9))
		elif absf(lacet) > (.22 if clip.begins_with("tourne") else .5): jouer("tourne" if lacet > 0. else "tourne_d", .28, clampf(absf(lacet) / 1.45, .6, 2.2))
		else: jouer("repos", .5)
	elif v < .14:
		if absf(lacet) > (.22 if clip.begins_with("pivot") else .5): jouer("pivot" if lacet > 0. else "pivot_d", .26, clampf(absf(lacet) / 1.3, .6, 2.2))
		else: jouer("attend", .45)
	else:
		var galope := clip.begins_with("galop") or clip == "bondit"
		var allure := "piste" if w.nez and v < 2.1 else "rodeur" if v < (2.3 if clip == "trot" or galope else 2.9) else "trot" if v < (4.8 if galope else 5.7) else "galop"
		if allure == "rodeur" and w.etat in ["cache", "embuscade"] and v < (2.5 if clip == "rodeur_b" else 1.8): allure = "rodeur_b"
		if allure == "galop": # il change de pied du côté où il tourne
			guide_t -= dt
			allure = clip if clip.begins_with("galop") else varier_galop()
			if clip.begins_with("galop") and guide_t < 0. and absf(lacet) > .9: allure = "galop_d" if lacet > 0. else "galop"
			if allure != clip: guide_t = 2.5
			# Poudreuse profonde : il ne court plus, il la franchit par bonds.
			if w.partie.monde.neige(w.global_position.x, w.global_position.z) > (.20 if clip == "bondit" else .27) and v < 9.: allure = "bondit"
		jouer(allure, .36, v / float(CADENCE[allure]))

func varier_galop() -> String: return "galop" if hasard.randf() < .5 else "galop_d"

# ---------- Élan : tout ce que le corps fait parce qu'il pèse son poids
func _mesurer(dt: float) -> void:
	var c := w.global_rotation.y
	if cap == INF: cap = c
	lacet = lerpf(lacet, clampf(angle_difference(cap, c) / dt, -5., 5.), 1. - exp(-dt * 12.))
	cap = c
	frein = lerpf(frein, clampf((w.v - allure_avant) / dt, -30., 30.), 1. - exp(-dt * 14.))
	allure_avant = w.v

func _inertie(dt: float) -> void:
	for n in ecarts:
		brut[n] = p[id[n]]
		brut_q[n] = q[id[n]]
	if w.etat in SEUL or clip in TRONC or w.en_l_air:
		courbe *= exp(-dt * 8.)
		courbe_v = Vector3.ZERO
	var h := minf(dt, .034)
	var bas := not debout()
	var veut := Vector3(clampf(lacet * (.17 if bas else .08), -.46, .46), clampf(lacet * w.v * .017, -.21, .21), clampf(-frein * .011, -.13, .16))
	courbe_v += ((veut - courbe) * 62. - courbe_v * 9.5) * h
	courbe += courbe_v * h
	if courbe.length_squared() > 1e-6 and w.etat not in SEUL and clip not in TRONC:
		glisser("bassin", Vector3(courbe.y * .22, -absf(courbe.y) * .12, 0.))
		tourner("bassin", Quaternion(Vector3.BACK, -courbe.y) * Quaternion(Vector3.UP, -courbe.x * .30))
		for n in ["col1", "col2", "col3", "thorax"]: tourner(n, Quaternion(Vector3.UP, courbe.x * .34) * Quaternion(Vector3.RIGHT, courbe.z * .25))
	# Le crâne et ses bois pèsent lourd : ils traînent derrière chaque à-coup.
	var o := w.global_transform * p[id.tete]
	if tete_monde.is_finite() and dt > 0.:
		var vit := (o - tete_monde) / dt
		var acc := w.global_basis.inverse() * ((vit - tete_vit) / dt).limit_length(45.) if vit.length() < 20. else Vector3.ZERO
		tete_vit = vit
		mou_v += (Vector3(-acc.y, -acc.x, acc.x) * .26 - mou * 120. - mou_v * 11.) * h
		mou = (mou + mou_v * h).limit_length(.16)
	tete_monde = o
	tourner("cou2", Quaternion(Vector3.RIGHT, mou.x * .5) * Quaternion(Vector3.UP, mou.y * .4))
	tourner("tete", Quaternion(Vector3.RIGHT, mou.x * .6) * Quaternion(Vector3.UP, mou.y * .5) * Quaternion(Vector3.BACK, mou.z * .6))
	for g in ["machG", "machD"]: tourner(g, Quaternion(Vector3.RIGHT, mou.x * .8))

func _verrouiller(gt: Transform3D, quatre: bool, libre: bool, dt: float) -> void:
	# Une patte posée ne glisse plus : elle reste où elle a touché la neige, jusqu'à ce que le pas la lève.
	# Si le corps tourne trop, elle fait un petit pas de rattrapage au lieu de déraper.
	for n in ecarts:
		var main: bool = n.begins_with("main")
		var o: Vector3 = gt * (brut[n] as Vector3)
		var haut: float = brut[n].y
		var bas: bool = haut < (.150 if main else .112) if not tenu[n] else haut < (.182 if main else .142)
		if libre or main and not quatre or clip in ["freine", "mort", "bond", "esquive", "esquive_d", "plonge", "jaillit"]: bas = false
		leve_patte[n] = 0.
		if bas and lache_t[n] > .20:
			if not tenu[n]:
				tenu[n] = true
				ancre[n] = o + glisse[n]
			var e: Vector3 = (ancre[n] as Vector3) - o
			e.y = 0.
			glisse[n] = e.limit_length(.40)
			if e.length_squared() > .09:
				tenu[n] = false
				rattrape[n] = true
				depart[n] = glisse[n]
				lache_t[n] = 0.
		else:
			if tenu[n]:
				tenu[n] = false
				depart[n] = glisse[n]
				lache_t[n] = 0.
				rattrape[n] = false
			lache_t[n] += dt
			var u: float = lache_t[n] * (21. if rattrape[n] else 14.)
			glisse[n] = (depart[n] as Vector3) * (1. + u) * exp(-u)
			if rattrape[n]: leve_patte[n] = .075 * sin(PI * clampf(lache_t[n] / .20, 0., 1.))

# ---------- Lecture, corrections, écriture
func _lire(dt: float) -> void:
	var fondu := reste_t >= 0.
	var k := 0.
	if fondu:
		reste_t += dt
		k = exp(-raideur * reste_t)
		if k * (1. + raideur * reste_t) < .004: fondu = false; reste_t = -1.
	var neuf := vu.size() != ordre.size()
	if neuf:
		vu.resize(ordre.size())
		vu_avant.resize(ordre.size())
	vu_pa = vu_p
	dt_vu = maxf(dt, .004)
	for i in ordre:
		var l := sk.get_bone_pose_rotation(i)
		var o := sk.get_bone_pose_position(i)
		var a := par[i]
		if fondu:
			var r := (reste[i] + (reste_v[i] + reste[i] * raideur) * reste_t) * k
			var m := r.length()
			if m > 1e-4: l = Quaternion(r / m, m) * l
			if a < 0: o += (reste_p + (reste_pv + reste_p * raideur) * reste_t) * k
		vu_avant[i] = l if neuf else vu[i]
		vu[i] = l
		if a < 0:
			vu_p = o
			if neuf: vu_pa = o
		if a < 0:
			q[i] = l
			p[i] = o
		else:
			q[i] = q[a] * l
			p[i] = p[a] + q[a] * o

func _ecrire() -> void:
	for i in ordre:
		var a := par[i]
		if a < 0:
			sk.set_bone_pose_position(i, p[i])
			sk.set_bone_pose_rotation(i, q[i])
		else:
			sk.set_bone_pose_rotation(i, (q[a].inverse() * q[i]).normalized())

func tourner(n: String, r: Quaternion) -> void:
	var pivot := p[id[n]]
	for i: int in suite[n]:
		p[i] = pivot + r * (p[i] - pivot)
		q[i] = r * q[i]

func glisser(n: String, d: Vector3) -> void:
	for i: int in suite[n]: p[i] += d

func plier(a: String, b: String, c: String, but: Vector3) -> void: # amène c sur but, le coude garde son côté
	var S := p[id[a]]
	var M := p[id[b]]
	var F := p[id[c]]
	if F.distance_squared_to(but) < 1e-6: return
	var l1 := S.distance_to(M)
	var l2 := M.distance_to(F)
	var d := but - S
	var D := clampf(d.length(), absf(l1 - l2) + .02, (l1 + l2) * .995)
	var u := d.normalized()
	var axe := (F - S).normalized()
	var pole := M - S - axe * (M - S).dot(axe)
	pole = Quaternion(axe, u) * pole
	pole = (pole - u * pole.dot(u)).normalized()
	var x := (l1 * l1 - l2 * l2 + D * D) / (2. * D)
	var m2 := S + u * x + pole * sqrt(maxf(0., l1 * l1 - x * x))
	tourner(a, Quaternion((M - S).normalized(), (m2 - S).normalized()))
	tourner(b, Quaternion((p[id[c]] - p[id[b]]).normalized(), (S + u * D - p[id[b]]).normalized()))

static func _h21(x: float, z: float) -> float: # le même hasard que l'ombreur des arbres
	var h := ((int(x) & 0xFFFFFFFF) * 1597334677 + (int(z) & 0xFFFFFFFF) * 3812015801) & 0xFFFFFFFF
	h = ((h ^ (h >> 16)) * 2246822519) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 3266489917) & 0xFFFFFFFF
	return float(h ^ (h >> 16)) / 4294967296.

var _arbre_vu := Vector3.INF
var _pousse := Vector2.ZERO
func fut(h: float) -> Vector3: # les troncs sont courbes : où est l'écorce à cette hauteur
	if w.arbre != _arbre_vu:
		_arbre_vu = w.arbre
		_pousse = Vector2(_h21(w.arbre.x, w.arbre.z) - .5, _h21(w.arbre.z + 17., w.arbre.x + 17.) - .5)
	h = maxf(0., h)
	var k := .45 * smoothstep(.04, 3.8, h) + .053 * h + .27 * sin(h * .68) * smoothstep(0., 2., h)
	return w.arbre + Vector3(_pousse.x * k, 0., _pousse.y * k)

func animer(dt: float) -> void:
	if dt <= 0.: return
	_mesurer(dt)
	choisir(dt)
	ap.advance(dt * rythme)
	_lire(dt)
	if w.etat != "mort" and geste != "mort":
		_silhouette(dt)
		_inertie(dt)
		_regarder(dt)
	else:
		for n in ecarts:
			brut[n] = p[id[n]]
			brut_q[n] = q[id[n]]
	_appuis(dt)
	var vise := .97 if w.etat == "enfoui" else 0.
	var sous := w.partie.prises.sous()
	if sous != cache_tete: # sous la neige, seul le bras doit dépasser
		cache_tete = sous
		for x in Outils.mailles(modele): if x != corps_m: x.visible = not sous
	if sous:
		vise = Prises.FOND
		enfonce = vise
		modele.position.y = -vise
	elif enfonce > 1. and w.etat != "enfoui": # déjà sous la neige : il ne remonte pas, il n'y est plus
		vise = enfonce if w.etat in ["prise", "absent"] else 0.
	if vise != enfonce:
		enfonce = move_toward(enfonce, vise, dt * (.34 if vise > 0. else 5.))
		modele.position.y = -enfonce
		if vise > 0. and fmod(enfonce, .05) < dt * .34: # il s'ensevelit en se secouant
			w.partie.neige.kick(w.global_position + Vector3.UP * .25, Vector3(hasard.randf_range(-1, 1), 1.3, hasard.randf_range(-1, 1)), 10)
	_ecrire()
	_souffler(dt)
	var d := w.partie.moi.global_position.distance_to(w.global_position) if w.partie.moi else 0.
	if (d > 24.) != loin:
		loin = not loin
		_coquilles(3 if loin else 1)

var cache_tete := false
var penche := 0.
func _silhouette(dt: float) -> void:
	var e = w.entree
	var choc := maxf(e.chute, sin(PI * sqrt(e.heurt)))
	if e.id != "" and e.temps > 1.2: glisser("bassin", Vector3.UP * .21 * smoothstep(1.2, 2.4, e.temps) * (1. - smoothstep(9., 10.2, e.temps)))
	if choc > .001:
		glisser("bassin", Vector3(.1 * choc, -.20 * choc, 0.))
		tourner("col2", Quaternion(Vector3.BACK, -.34 * choc) * Quaternion(Vector3.RIGHT, .16 * choc))
	if e.seuil > .001: # il baisse le dos sous un linteau
		glisser("bassin", Vector3.DOWN * .15 * e.seuil)
		tourner("cou1", Quaternion(Vector3.RIGHT, .55 * e.seuil))
	if e.bois > .001: # une pointe de bois après l'autre passe le cadre
		tourner("thorax", Quaternion(Vector3.BACK, .28 * e.bois))
		tourner("cou1", Quaternion(Vector3.UP, .25 * e.bois) * Quaternion(Vector3.RIGHT, .30 * e.bois))
		tourner("tete", Quaternion(Vector3.UP, 1.05 * e.bois) * Quaternion(Vector3.RIGHT, .35 * e.bois))
	# Plus l'arbre est gros, plus il doit se pencher pour voir : la tête sort toujours du même pas.
	penche = lerpf(penche, 0. if not clip.begins_with("epie") else clampf(w.rayon_tronc - R0 + .20, .06, .52) * (smoothstep(.35, .85, 1. - fin_geste / float(fiche[clip])) if clip.contains("_entre") else 1. - smoothstep(0., .4, 1. - fin_geste / float(fiche[clip])) if clip.contains("_sort") else 1.), 1. - exp(-dt * 12.))
	if penche > .003:
		glisser("bassin", Vector3.RIGHT * w.cote * penche)
		tourner("thorax", Quaternion(Vector3.BACK, -w.cote * penche * .22))
	if w.secoue > .01: tourner("thorax", Quaternion(Vector3.BACK, .10 * w.secoue * sin(w.secoue * 31.)))
	if w.ouv > .02 and clip not in ["cri", "cri_b", "frappe", "frappe_d", "frappe_b", "mange"]:
		for g in [["machG", 1.], ["machD", -1.]]: tourner(g[0], Quaternion(Vector3.RIGHT, w.ouv * .34) * Quaternion(Vector3.UP, g[1] * w.ouv * .10))

func _regarder(dt: float) -> void:
	var force: float = REGARD.get(clip, 0.)
	var ty := 0.
	var tx := 0.
	if force > 0. and w.regard != Vector3.ZERO and w.entree.bois < .1:
		var t: int = id.tete
		var devant := q[t] * rq[t].inverse() * Vector3(0, 0, 1)
		var l := w.to_local(w.regard) - p[t]
		if l.length() > .6:
			ty = clampf(wrapf(atan2(l.x, l.z) - atan2(devant.x, devant.z), -PI, PI), -1.15, 1.15) * force
			tx = clampf(-atan2(l.y, Vector2(l.x, l.z).length()) + asin(clampf(devant.y, -1., 1.)), -.7, .75) * force
	# Un animal ne suit pas en continu : la tête part vite, puis se fige.
	var k := 1. - exp(-dt * (9. if absf(ty - tete_y) > .22 else 2.2))
	tete_y = lerpf(tete_y, ty, k)
	tete_x = lerpf(tete_x, tx, 1. - exp(-dt * 5.))
	for g in [["cou1", .26], ["cou2", .30], ["tete", .44]]:
		var axe := Basis(Vector3.UP, atan2((q[id.tete] * rq[id.tete].inverse() * Vector3.BACK).x, (q[id.tete] * rq[id.tete].inverse() * Vector3.BACK).z)) * Vector3.RIGHT
		tourner(g[0], Quaternion(Vector3.UP, tete_y * float(g[1])) * Quaternion(axe, tete_x * float(g[1])))

func _appuis(dt: float) -> void:
	var gt := w.global_transform
	var base := gt.origin.y - w.hauteur
	var tronc := clip in TRONC and w.arbre.is_finite()
	var grimpe := clip in ["grimpe", "accroche"]
	var quatre := clip in QUATRE or clip == "baisse" and fin_geste < .58 or clip == "dresse" and fin_geste > 1.0
	var lisse := 1. - exp(-dt * 16.)
	if not grimpe:
		var libre := w.etat == "fenetre" and w.entree.temps > 1.2 or w.en_l_air
		_verrouiller(gt, quatre, libre, dt)
		for n in ecarts:
			var o: Vector3 = gt * (brut[n] as Vector3) + glisse[n]
			var dy := 0. if libre else clampf(w.sol(o.x, o.z) - base, -.75, .75)
			ecarts[n] = lerpf(ecarts[n], dy, lisse)
		var arriere: float = (ecarts.piedG + ecarts.piedD) * .5
		var avant: float = (ecarts.mainG + ecarts.mainD) * .5
		if quatre: # le dos suit la pente
			pente = lerpf(pente, atan2(avant - arriere, 1.05), lisse * .6)
			assise = lerpf(assise, arriere, lisse * .6)
		else:
			pente = lerpf(pente, 0., lisse * .6)
			assise = lerpf(assise, minf(ecarts.piedG, ecarts.piedD) * .85 + maxf(ecarts.piedG, ecarts.piedD) * .15, lisse * .6)
		var buts := {}
		var vers := gt.basis.inverse()
		for n in ecarts: buts[n] = (brut[n] as Vector3) + vers * (glisse[n] as Vector3) + Vector3.UP * float(leve_patte[n])
		glisser("bassin", Vector3.UP * assise)
		if absf(pente) > .002: tourner("bassin", Quaternion(Vector3.RIGHT, -pente * .92))
		for c in ["G", "D"]:
			var pied: Quaternion = brut_q["pied" + c]
			var cible: Vector3 = buts["pied" + c] + Vector3.UP * float(ecarts["pied" + c])
			var F := p[id["pied" + c]]
			var rm := Quaternion(Vector3.RIGHT, pente * .92 if quatre else 0.)
			var jarret := p[id["metat" + c]]
			plier("cuisse" + c, "jambe" + c, "metat" + c, cible + rm * (jarret - F))
			var f2 := p[id["pied" + c]]
			tourner("metat" + c, Quaternion((f2 - p[id["metat" + c]]).normalized(), (cible - p[id["metat" + c]]).normalized()))
			var t := pied * q[id["pied" + c]].inverse()
			tourner("pied" + c, _sur_pente(gt, p[id["pied" + c]], libre) * Quaternion.IDENTITY.slerp(rm, 1.) * t if quatre else _sur_pente(gt, p[id["pied" + c]], libre) * t)
			if quatre and not (clip == "mange" and c == "D"):
				var main: Quaternion = brut_q["main" + c]
				plier("bras" + c, "avant" + c, "main" + c, buts["main" + c] + Vector3.UP * float(ecarts["main" + c]))
				tourner("main" + c, _sur_pente(gt, p[id["main" + c]], libre) * rm * main * q[id["main" + c]].inverse())
		_empreintes(gt, quatre, base)
	if tronc: # recoller mains et pieds à l'écorce du tronc réel
		var bas_ := w.global_position.y - w.arbre.y
		for n in (["mainG", "mainD", "piedG", "piedD"] if grimpe else ["mainG", "mainD"]):
			var o := p[id[n]]
			var r := Vector3(o.x, 0., o.z - (Z0 if not clip.begins_with("gratte") else ZG))
			var l := r.length()
			if l < .01 or l > R0 + .62: continue
			var axe := w.to_local(fut(bas_ + o.y))
			var but := Vector3(axe.x, o.y, axe.z) + r / l * (w.rayon_tronc + l - R0)
			var tenue := q[id[n]]
			if n.begins_with("main"):
				var s := 1. if n[4] == "G" else -1.
				if clip.begins_with("gratte"): plier("bras" + n[4], "avant" + n[4], n, but)
				else:
					var pris := 1. - smoothstep(.10, .26, l - R0)
					if not grimpe: # à l'affût, les deux mains tiennent l'arbre du début à la fin du guet
						var f_ := 1. - fin_geste / maxf(.1, float(fiche[clip]))
						pris = smoothstep(.22 if s * w.cote < 0. else .40, .42 if s * w.cote < 0. else .62, f_) if clip.contains("_entre") else 1. - smoothstep(.12, .45, f_) if clip.contains("_sort") else 1.
					var a := maxf(s * atan2(r.x, -r.z), .30)
					a = lerpf(a, clampf(a, .95, 1.45) if grimpe else 1.25 if s * w.cote < 0. else 1.42, pris)
					plier("bras" + n[4], "avant" + n[4], n, but)
					if pris > .01: _empoigner(n[4], s, a, o.y, bas_, pris, .42 if grimpe else .12)
				continue
			else: # les griffes des pieds mordent l'écorce, talon décollé, genou ouvert
				var s := 1. if n[4] == "G" else -1.
				var a := clampf(s * atan2(r.x, -r.z), .38, .75)
				var u := Vector3(sin(a) * s, 0., -cos(a))
				var pose_ := axe * Vector3(1, 0, 1) + Vector3.UP * o.y + u * (w.rayon_tronc + .075 + maxf(0., l - R0 - .16))
				var talon := (p[id["metat" + n[4]]] - o).length()
				plier("cuisse" + n[4], "jambe" + n[4], "metat" + n[4], pose_ + (Vector3.DOWN * .72 + u * .70).normalized() * talon)
				var m: int = id["metat" + n[4]]
				tourner("metat" + n[4], Quaternion((p[id[n]] - p[m]).normalized(), (pose_ - p[m]).normalized()))
				var sens := (_triedre(Vector3.UP * .92 - u * .38 + Vector3(s * .10, 0, 0), -u) * _triedre(Vector3.BACK, Vector3.DOWN).inverse()).get_rotation_quaternion() * rq[id[n]]
				tourner(n, (sens * q[id[n]].inverse()).normalized())
				continue
			tourner(n, tenue * q[id[n]].inverse())
	if w.etat in ["fenetre", "ressort", "dedans"]: # mains sur la vitre, le rebord, un meuble
		for g in [["D", -1.], ["G", 1.]]:
			var o := p[id["main" + g[0]]]
			var but: Vector3 = w.entree.appui(g[1], o)
			if but.distance_to(o) > .01: plier("bras" + g[0], "avant" + g[0], "main" + g[0], but)
			if g[1] < 0. and w.entree.main > .02 and not w.entree.b.is_empty(): _paume(w.entree.b, w.entree.main)

## La main se referme sur le fût : paume à plat, puis chaque phalange suit la courbe de l'écorce.
func _empoigner(c: String, s: float, a: float, h: float, bas_: float, k: float, monte: float) -> void:
	var R := w.rayon_tronc
	var axe := func(y: float) -> Vector3: return w.to_local(fut(bas_ + y)) * Vector3(1, 0, 1) + Vector3.UP * y
	var ecorce := func(ang: float, y: float, marge: float) -> Vector3: return (axe.call(y) as Vector3) + Vector3(sin(ang) * s, 0., -cos(ang)) * (R + marge)
	var paume := .19 / (R + .04)                     # l'arc couvert par la paume
	var a0 := a - paume * .5
	var poignet: Vector3 = ecorce.call(a0, h - monte * .10, .052)
	var jointure: Vector3 = ecorce.call(a0 + paume, h + monte * .10, .046)
	plier("bras" + c, "avant" + c, "main" + c, p[id["main" + c]].lerp(poignet, k))
	var i: int = id["main" + c]
	var repos := _triedre(Vector3(.10 * s, -1., .16), Vector3(-.80 * s, 0., .45))
	var am := a0 + paume * .5
	var pose := _triedre(jointure - poignet, Vector3(-sin(am) * s, 0., cos(am)))
	var veut := (pose * repos.inverse()).get_rotation_quaternion() * rq[i]
	tourner("main" + c, Quaternion.IDENTITY.slerp((veut * q[i].inverse()).normalized(), k))
	for d in 5:
		var pouce := d == 4
		for x in ["a", "b", "c"]:
			var n := "doigt%d%s%s" % [d, x, c]
			var j: int = id[n]
			var o := p[j]
			var bout: Vector3
			if x == "c": bout = o + (q[j] * rq[j].inverse()) * (rp[j] - rp[par[j]])
			else: bout = p[id["doigt%d%s%s" % [d, "b" if x == "a" else "c", c]]]
			var long := o.distance_to(bout)
			var e: Vector3 = o - (axe.call(o.y) as Vector3)
			var ao := s * atan2(e.x, -e.z)
			if ao < -1.2: ao += TAU
			var file := (1.5 - d) * .055 + monte * .5    # les doigts s'écartent un peu
			var but: Vector3
			if pouce: but = ecorce.call(ao + .35 * long / R, o.y + long * .9, .020)
			else: but = ecorce.call(ao + long / (R + .02) * cos(file), o.y + long * sin(file), .012 if x == "c" else .024)
			_tourner_doigt(j, Quaternion.IDENTITY.slerp(Quaternion((bout - o).normalized(), (but - o).normalized()), k))

func _tourner_doigt(i: int, r: Quaternion) -> void:
	var l := [i]
	for j in range(ordre.find(i) + 1, ordre.size()):
		if par[ordre[j]] in l: l.append(ordre[j])
	var o := p[i]
	for j: int in l:
		p[j] = o + r * (p[j] - o)
		q[j] = (r * q[j]).normalized()

func _paume(baie: Dictionary, k: float) -> void: # la main droite s'ouvre à plat sur le verre
	var inv := w.global_basis.inverse()
	var dehors: Vector3 = (inv * (baie.normal as Vector3)).normalized()
	var haut := (inv * Vector3.UP).normalized()
	var repos := _triedre(Vector3(-.10, -1., .16), Vector3(.80, 0., .45))
	var pose := _triedre(haut, -dehors)
	var i: int = id.mainD
	var veut := (pose * repos.inverse()).get_rotation_quaternion() * rq[i]
	tourner("mainD", Quaternion.IDENTITY.slerp((veut * q[i].inverse()).normalized(), k))
	var vitre: Vector3 = w.to_local(baie.centre)
	var bout := p[id.doigt1cD]
	var ecart := (bout - vitre).dot(dehors) - .014
	var bras := bout - p[i]
	tourner("mainD", Quaternion(haut.cross(dehors).normalized(), -asin(clampf(ecart / maxf(.05, bras.length()), -.9, .9)) * k))

func _triedre(a: Vector3, b: Vector3) -> Basis:
	a = a.normalized()
	b = (b - a * b.dot(a)).normalized()
	return Basis(a, b, a.cross(b))

func _sur_pente(gt: Transform3D, o: Vector3, libre: bool) -> Quaternion:
	if libre: return Quaternion.IDENTITY
	var a := gt * o
	var n := Vector3(w.sol(a.x - .16, a.z) - w.sol(a.x + .16, a.z), .32, w.sol(a.x, a.z - .16) - w.sol(a.x, a.z + .16)).normalized()
	return Quaternion(Vector3.UP, (gt.basis.inverse() * n).normalized().slerp(Vector3.UP, .3))

var _pieds_avant := {}
func _empreintes(gt: Transform3D, quatre: bool, base: float) -> void:
	for n in ecarts: # dans le torrent, chaque patte frappe l'eau et la soulève
		var ici: Vector3 = gt * p[id[n]] + Vector3.DOWN * (.06 if n.begins_with("pied") else .02)
		var vp: Vector3 = (ici - _pieds_avant.get(n, ici)) / maxf(dt_vu, .004)
		_pieds_avant[n] = ici
		if vp.length() < 30.: w.partie.remous.pied("w" + n, ici, vp, 1.)
	for n in ecarts:
		var main: bool = n.begins_with("main")
		if main and not quatre: continue
		var o := p[id[n]]
		var bas: bool = brut[n].y < (.175 if main else .135)
		if bas and not pose_au_sol[n] and w.v > .1 and not w.en_l_air and w.etat not in ["epie", "embuscade"]:
			var m := gt * (o + Vector3(0, 0, .10))
			w.partie.pas_bete(m, w.rotation.y, .085, .15, w.v, "wendigo")
			if clip == "bondit" and n.begins_with("pied"):
				var g := w.global_basis.z * w.v * .28 + Vector3.UP * 2.6
				w.partie.neige.kick(m + Vector3.UP * .15, g, 26)
				Effets.nuage(w.partie, m + Vector3.UP * .25, .55, Color(.90, .93, .97, .22), g * .35, 9)
		pose_au_sol[n] = bas

func _souffler(dt: float) -> void: # buée dans le froid, plus courte et plus forte à la course
	haleine -= dt
	if haleine > 0. or not w.visible or w.etat == "mort": return
	if enfonce > .5: # sous la neige, un filet de buée trahit sa place
		haleine = 3.4
		var s := w.global_transform * p[id.tete]
		s.y = w.sol(s.x, s.z) + .06
		if w.etat == "enfoui": Effets.nuage(w.partie, s, .16, Color(.80, .85, .92, .035), Vector3.UP * .35, 4)
		return
	haleine = .85 if w.v > 5. else 2.5 if not clip.begins_with("flaire") and clip != "renifle" else .55
	if w.partie.moi and w.partie.moi.global_position.distance_to(w.global_position) > 30.: return
	var t: int = id.tete
	var devant := q[t] * rq[t].inverse() * Vector3(0, -.25, 1).normalized()
	Effets.nuage(w.partie, w.global_transform * (p[t] + devant * .42), .26, Color(.80, .85, .92, .045), w.global_basis * devant * .9 + Vector3.UP * .2, 5)

func bouche() -> Vector3:
	return w.global_transform * (p[id.tete] + q[id.tete] * rq[id.tete].inverse() * Vector3(0, -.05, .40))
