class_name Armes
extends Node3D
## Ce que le joueur tient, vu par ses yeux : lampe, arc, fusil à pompe. Tout bouge avec des ressorts.
var J: Joueur
var mains := {}; var lampe := Node3D.new(); var arc := Node3D.new(); var fusil := Node3D.new(); var spot := SpotLight3D.new(); var eclair := OmniLight3D.new()
var encoche: Node3D; var branches: Array[MeshInstance3D] = []; var os_fusil: Skeleton3D; var gauche: Node3D; var fleche: Array[Node3D] = []; var pr := {}
var tend := 0.; var sort := 0.; var visee := 0.; var cycle := 9.; var rech := 0.; var tire_avant := false; var vibre := 0.
var pos := Vector3.ZERO; var vp := Vector3.ZERO; var rot := Vector3.ZERO; var vr := Vector3.ZERO   # ressorts de l'arme
var cr := Vector3.ZERO; var cv := Vector3.ZERO    # ressorts de la caméra
var regard := Vector2.ZERO; var ecart := Vector2.ZERO; var cour := "lampe"; var ejecte := true
func main(a_gauche: bool) -> Gant: return Gant.new(a_gauche, Joueur.VESTES[posmod(J.variante, 4)]) # la manche a la couleur de la veste
func voiler(m: MeshInstance3D) -> void: m.visible = false # les anciens gants fondus dans l'arme
func preparer(j: Joueur) -> void:
	J = j; var f := Outils.modele("fusil"); fusil.add_child(f); add_child(fusil); os_fusil = f.find_children("*", "Skeleton3D", true, false)[0]
	for m in Outils.mailles(f):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.name.begins_with("PRISE"): voiler(m)
	for b in ["pompe", "culasse", "cartouche"]: var i := os_fusil.find_bone(b); pr[b] = [i, os_fusil.get_bone_rest(i).origin]
	mains.crosse = main(false); fusil.add_child(mains.crosse); mains.crosse.tenir("crosse", Vector3(0, -.045, .335), Vector3(0, .62, -.78), Vector3(0, -.78, -.62), Vector3(.28, -.5, .82))
	mains.pompe = main(true); gauche = Node3D.new(); gauche.add_child(mains.pompe); fusil.add_child(gauche); mains.pompe.tenir("pompe", Vector3(0, .002, .01), Vector3(0, 0, -1), Vector3(1, .05, 0), Vector3(-.40, -.52, .76))
	var a := Outils.modele("arc_vue"); arc.add_child(a); add_child(arc)
	for m in Outils.mailles(a):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.name.begins_with("PRISE"): voiler(m)
		if m.get_blend_shape_count() > 0: branches.append(m)
	encoche = a.find_children("Encoche*", "Node3D", true, false)[0]
	mains.arc = main(true); arc.add_child(mains.arc); mains.arc.tenir("arc", Vector3(0, -.028, .002), Vector3.UP, Vector3(.30, 0, -1), Vector3(-.40, -.55, .74))
	mains.corde = main(false); encoche.add_child(mains.corde); mains.corde.tenir("corde", Vector3(0, -.004, 0), Vector3.UP, Vector3(-.25, 0, -1), Vector3(.45, -.42, .80))
	for n in encoche.get_children():
		if n.name.begins_with("GEO"): fleche.append(n)
	for q in a.find_children("*", "AnimationPlayer", true, false): q.queue_free()
	for q in f.find_children("*", "AnimationPlayer", true, false): q.queue_free()
	var t := Outils.modele("torche"); t.rotation = Vector3(0, PI, 0); lampe.add_child(t)
	for m in Outils.mailles(t): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mains.lampe = main(false); lampe.add_child(mains.lampe); mains.lampe.tenir("lampe", Vector3(0, 0, .02), Vector3(0, 0, -1), Vector3(-1, .1, 0), Vector3(.25, -.80, .60)); add_child(lampe)
	spot.light_color = Color(1., .95, .86); spot.spot_range = 46.; spot.spot_angle = 27.; spot.spot_angle_attenuation = 1.6; spot.spot_attenuation = .9; spot.light_energy = 6.; spot.shadow_enabled = true; spot.shadow_bias = .03; spot.light_volumetric_fog_energy = 1.6; add_child(spot)
	eclair.light_color = Color(1., .72, .36); eclair.omni_range = 16.; eclair.light_energy = 0.; add_child(eclair)
func choisir(n: String) -> void:
	if n != "lampe" and J.partie.prises.manque.has(J.id): return
	if n == cour or (J.partie.ski.dehors and n != "lampe"): return
	cour = n; sort = 0.; tend = 0.; Sons.jouer("tissu", null, -15)
func tir_fusil() -> void:
	if cycle < .82 or rech > 0. or J.partie.interface.micro.radio: return
	if J.cartouches <= 0: Sons.jouer("declic", null, -9); cycle = .5; return
	J.cartouches -= 1; cycle = 0.; ejecte = false
	# Recul : l'arme recule et se cabre, l'épaule encaisse, la caméra suit avec un temps de retard.
	var k := .72 if visee > .5 else 1.; vp += Vector3(randf_range(-.15, .15), .55, 4.1) * k; vr += Vector3(5.2, randf_range(-1.1, 1.1), randf_range(-1.6, 1.6)) * k; cv += Vector3(2.5, randf_range(-.6, .6), randf_range(-1.1, 1.1)) * k; J.pitch += .030 * k; J.rotation.y += randf_range(-.010, .010); J.velocity += J.global_transform.basis.z * 1.15
	eclair.position = fusil.position + Vector3(0, .05, -.55); eclair.light_energy = 34.; J.tirer("fusil", 1.); J.partie.veille.camera.taper(.55); J.partie.veille.camera.eblouir()
	var bout := fusil.global_transform * Vector3(0, .06, -.50); Effets.tir(J.partie, bout, -fusil.global_transform.basis.z.normalized(), fusil); Sons.jouer("fusil", null, 3.)
func recharger() -> void:
	if cour == "fusil" and rech <= 0. and J.reserve > 0 and J.cartouches < 5 and cycle > .8: rech = .62
func _process(dt: float) -> void:
	if not J or not J.local or not visible: return
	dt = minf(dt, .05); var v := J.vitesse_sol(); var am := clampf(v / 5., 0., 1.); var ph := J.corps.ph * TAU; var agit := J.agit; sort = minf(1., sort + dt * 2.6); var so := (1. - sort) * (1. - sort)
	visee = move_toward(visee, 1. if J.vise and cour == "fusil" and rech <= 0. else 0., dt * 5.); var vi := visee * visee * (3. - 2. * visee)
	# ressorts amortis
	for i in 2: var h := dt * .5; vp += (-pos * 210. - vp * 21.) * h; pos += vp * h; vr += (-rot * 170. - vr * 17.) * h; rot += vr * h; cv += (-cr * 130. - cv * 16.) * h; cr += cv * h
	ecart = ecart.lerp(Vector2.ZERO, 1. - exp(-dt * 9.)); ecart += regard * .55; ecart = ecart.limit_length(.10); regard = Vector2.ZERO
	var bal := Vector3(cos(ph) * .011, absf(sin(ph)) * -.013, 0.) * am * (.35 + .65 * J.partie.interface.mouvement) * (1. - vi * .75); var souf := sin(Time.get_ticks_msec() * .0016) * .0022 * (1. + (1. - J.souffle) * 3.); var base := Vector3(ecart.x * .35, -ecart.y * .3 + souf - so * .42 - agit * .16, 0.) + bal + pos * Vector3(1, 1, 1) * .5 ; var r := Vector3(rot.x - ecart.y * .5 - so * .6 + agit * .15, rot.y - ecart.x * .7, rot.z - ecart.x * .5 + cos(ph) * .012 * am) + (Vector3(-.10, .18, .05) if J.court else Vector3.ZERO)
	var libres: bool = not J.partie.interface.micro.radio # le talkie prend la main gauche
	var skis: bool = J.partie.ski.dehors
	lampe.visible = cour == "lampe" and not skis; arc.visible = cour == "arc" and libres and not skis; fusil.visible = cour == "fusil" and libres and not skis
	lampe.position = Vector3(.24, -.235, -.46) + base; lampe.rotation = r + Vector3(.02, .05, 0.)
	# Arc
	if cour == "arc":
		var veut: bool = J.tire and J.fleches > 0 and sort >= .98 and agit < .1
		if veut and tend == 0.: Sons.jouer("arc_tension", null, -8)
		if veut: tend = minf(1., tend + dt / .9)
		elif tend > 0.:
			if tend > .28: J.fleches -= 1; J.tirer("arc", tend); vp += Vector3(0, .1, -1.6 * tend); vr += Vector3(-1.1, .5, 1.4) * tend; vibre = 1.; sort = .35; Sons.jouer("arc_lacher", null, -2)
			tend = 0.
		vibre = move_toward(vibre, 0., dt * 3.)
	var te := tend * tend * (3. - 2. * tend); var tb := sin(Time.get_ticks_msec() * .045) * .0016 * maxf(0., tend - .8) * 5. * (1.4 - J.souffle)
	arc.position = Vector3(.105, -.135, -.60).lerp(Vector3(.052 + tb, -.105 + tb, -.66), te) + base; arc.rotation = r + Vector3(.0, .0, lerpf(-.42, -.16, te)); encoche.position.z = lerpf(.202, .682, tend) + sin(Time.get_ticks_msec() * .09) * .006 * vibre
	for f in fleche: f.visible = J.fleches > 0 and sort > .55
	mains.corde.manche.visible = te < .45 # au plein tir, le bras passe derrière l'œil
	for m in branches:
		var n := m.get_blend_shape_count(); var x := clampf(tend + sin(Time.get_ticks_msec() * .09) * .03 * vibre, 0., 1.) * n
		for i in n: m.set_blend_shape_value(i, clampf(1. - absf(x - (i + 1)), 0., 1.))
	# Fusil : la main gauche actionne la pompe, la douille saute, la suivante monte
	cycle += dt; var pm := 0.
	if cycle < .82: pm = smoothstep(.20, .36, cycle) * (1. - smoothstep(.46, .66, cycle))
	if cycle > .22 and not ejecte and cycle < 1.: Sons.jouer("pompe", null, -3); J.get_tree().create_timer(.42).timeout.connect(func(): Sons.jouer("douille", J.global_position, -6., 1., 9.))
	if cycle > .22 and not ejecte: ejecte = true; vr += Vector3(-.5, .3, .9); var g := fusil.global_transform.basis; Effets.douille(J.partie, fusil.global_transform * Vector3(.035, .045, .19), g.x * randf_range(1.7, 2.4) + g.y * randf_range(1.2, 1.9) + J.velocity)
	if rech > 0.:
		rech -= dt
		if rech <= 0.:
			J.reserve -= 1; J.cartouches += 1; Sons.jouer("loquet", null, -11, 1.2)
			if J.cartouches < 5 and J.reserve > 0 and not J.tire: rech = .55
	var ch := sin(clampf(rech / .58, 0., 1.) * PI); os_fusil.set_bone_pose_position(pr.pompe[0], pr.pompe[1] - Vector3(.088 * pm, 0, 0)); os_fusil.set_bone_pose_position(pr.culasse[0], pr.culasse[1] - Vector3(.07 * pm, 0, 0)); gauche.position = Vector3(ch * .03, -ch * .09, .088 * pm + ch * .15)
	fusil.position = Vector3(.135, -.165, -.42).lerp(Vector3(0., -.108, -.36), vi) + base * (1. - vi * .6) + Vector3(0, ch * .02, 0); fusil.rotation = r * (1. - vi * .35) + Vector3(.03, .04, 0) * (1. - vi) + Vector3(ch * .16, ch * .10, -ch * .38) + Vector3(0, 0, pm * .05)
	eclair.light_energy = maxf(0., eclair.light_energy - dt * 420.); spot.visible = J.lampe_on; spot.position = lampe.position + Vector3(0, .01, -.12) if cour == "lampe" else Vector3(.10, -.18, -.12); spot.rotation = lampe.rotation * .8 if cour == "lampe" else Vector3(rot.x * .3, 0, 0); spot.light_energy = 6. if cour == "lampe" else 4.5
	J.cam.fov = lerpf(J.cam.fov, 76. + 11. * J.partie.interface.teinte - 20. * vi - 12. * te + ((5. if J.court and not skis else 0.)) * (.3 + .7 * J.partie.interface.mouvement), 1. - exp(-dt * 9.))
	tire_avant = J.tire
