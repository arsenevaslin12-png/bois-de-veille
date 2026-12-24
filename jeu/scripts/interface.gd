class_name Interface
extends CanvasLayer
## Accueil et affichage en jeu. Un seul mot quand il faut, rien sinon.
## Balancement de la caméra en marchant. Faible par défaut : il donnait la nausée.
var mouvement := .15
var grain := .50
## Force de la caméra de poitrine. Tout se coupe à zéro.
var teinte := .80
var voix := preload("res://scripts/voix.gd").new()
var micro := Micro.new()
var partie: Partie; var prete := false; var fige := false; var police := SystemFont.new(); var menu := VBoxContainer.new(); var racine := Control.new(); var voile := ColorRect.new(); var hud: Hud; var titre_l := Label.new(); var sous := Label.new(); var barre := ColorRect.new(); var rouge := 0.; var msg := Label.new(); var t_msg := 0.; var page := ""; var liste: VBoxContainer; var degrade := TextureRect.new()
func _ready() -> void:
	# Chemin de nœud identique chez l'hôte et les invités.
	name = "Interface"
	voix.name = "Appels"
	add_child(voix)
	voix.installer(partie)
	micro.name = "Micro"
	add_child(micro)
	micro.installer(self)
	# Les boutons et la touche Échap restent actifs en pause solo.
	process_mode = Node.PROCESS_MODE_ALWAYS
	police.font_names = PackedStringArray(["Bahnschrift", "DIN Condensed", "Oswald", "Arial Narrow", "Arial"]); police.font_weight = 600; police.font_stretch = 75; layer = 5; racine.set_anchors_preset(Control.PRESET_FULL_RECT); racine.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(racine)
	hud = Hud.new(); hud.I = self; hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.visible = false; racine.add_child(hud)
	var g := GradientTexture2D.new(); var d := Gradient.new(); d.set_color(0, Color(.01, .015, .02, .88)); d.set_color(1, Color(.01, .015, .02, 0)); g.gradient = d; g.fill_to = Vector2(.62, 0); degrade.texture = g; degrade.set_anchors_preset(Control.PRESET_FULL_RECT); degrade.stretch_mode = TextureRect.STRETCH_SCALE; degrade.mouse_filter = Control.MOUSE_FILTER_IGNORE; racine.add_child(degrade)
	voile.color = Color(0, 0, 0, 1); voile.set_anchors_preset(Control.PRESET_FULL_RECT); voile.mouse_filter = Control.MOUSE_FILTER_IGNORE; racine.add_child(voile)
	texte(titre_l, 86); titre_l.text = "BOIS DE VEILLE"; titre_l.position = Vector2(92, 210); racine.add_child(titre_l); texte(sous, 22); sous.position = Vector2(96, 316); sous.modulate = Color(1, 1, 1, .7); racine.add_child(sous)
	barre.color = Color.WHITE; barre.position = Vector2(96, 330); barre.size = Vector2(0, 3); racine.add_child(barre); menu.position = Vector2(92, 372); menu.add_theme_constant_override("separation", 4); racine.add_child(menu); texte(msg, 24); msg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; msg.grow_horizontal = Control.GROW_DIRECTION_BOTH; msg.offset_top = -210; msg.offset_bottom = -170; racine.add_child(msg)
func texte(l: Control, t: int) -> void: l.add_theme_font_override("font", police); l.add_theme_font_size_override("font_size", t); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .55)); l.add_theme_constant_override("shadow_offset_y", 2)
func bouton(n: String, f: Callable, t := 30) -> Button:
	var b := Button.new(); b.text = n; b.flat = true; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; texte(b, t); b.focus_mode = Control.FOCUS_ALL; b.add_theme_color_override("font_color", Color(1, 1, 1, .72)); b.add_theme_color_override("font_hover_color", Color.WHITE); b.add_theme_color_override("font_focus_color", Color.WHITE); b.add_theme_stylebox_override("focus", StyleBoxEmpty.new()); var h := StyleBoxFlat.new(); h.bg_color = Color(1, 1, 1, .0); h.border_width_left = 4; h.border_color = Color(.85, .20, .12); h.content_margin_left = 14; var v := StyleBoxEmpty.new(); v.content_margin_left = 14; b.add_theme_stylebox_override("normal", v); b.add_theme_stylebox_override("hover", h); b.add_theme_stylebox_override("pressed", h); b.pressed.connect(func(): Sons.jouer("choc_bois", null, -20, .8)); b.pressed.connect(f); menu.add_child(b); return b
func etiquette(n: String, t := 20, a := .6) -> Label: var l := Label.new(); l.text = n; texte(l, t); l.modulate = Color(1, 1, 1, a); var m := MarginContainer.new(); m.add_theme_constant_override("margin_left", 14); m.add_child(l); menu.add_child(m); return l
func vider() -> void:
	for e in menu.get_children(): menu.remove_child(e); e.queue_free()
	titre_l.position.y=210
	sous.position.y=316
	menu.position.y=372
	menu.size=Vector2.ZERO

func resserrer() -> void:
	titre_l.position.y=42
	sous.position.y=143
	menu.position.y=181
func chargement(k: float) -> void: barre.size.x = 420 * k; voile.color.a = 1.
func pret() -> void: regler(); prete = true; barre.visible = false; titre()
func montrer(o: bool, noir_ := 0.) -> void: menu.visible = o; titre_l.visible = o; degrade.visible = o; sous.visible = o; create_tween().tween_property(voile, "color:a", noir_, .8)
func titre(m := "") -> void:
	voix.fermer()
	micro.vider()
	page = "titre"; fige = false; montrer(true); hud.visible = false; titre_l.text = "BOIS DE VEILLE"; sous.text = m; vider()
	if partie.sauvegarde.disponible(false):
		bouton("Continuer seul", func(): partie.sauvegarde.reprendre(false)).grab_focus()
		bouton("Nouvelle partie", func(): partie.seul())
	else: bouton("Jouer seul", func(): partie.seul()).grab_focus()
	bouton("Créer une partie", creer); bouton("Rejoindre", rejoindre); bouton("Commandes", commandes); bouton("Quitter", func(): get_tree().quit())
func commandes(retour := Callable()) -> void:
	vider()
	resserrer()
	var touches := [["Z Q S D", "marcher"], ["Maj", "courir"], ["C", "s'accroupir"], ["E", "agir (maintenir)"], ["1  2  3", "lampe, arc, fusil"], ["Clic", "tirer"], ["Clic droit", "viser"], ["R", "recharger"], ["H", "manger"], ["F", "allumer la lampe"], ["G", "poser le chargement"], ["V", "abri ou feu"], ]
	touches.append(["J  /  M", "jumelles  /  carte de la tour"])
	touches.append(["V", "déchausser les skis"])
	touches.append(["X  /  W", "parler  /  talkie (maintenir)"])
	touches.append(["Tab", "autre geste à portée"])
	touches.append(["N  /  I", "objectif suivant  /  état physique"])
	touches.append(["Y  /  L", "eau  /  autre geste près du feu ou de la porte"])
	touches.append(["U  /  K", "recette suivante  /  fabriquer"])
	for l in touches:
		var h := HBoxContainer.new()
		var a := Label.new()
		a.text = l[0]
		a.custom_minimum_size.x = 170
		texte(a, 20)
		var b := Label.new()
		b.text = l[1]
		texte(b, 20)
		b.modulate.a = .65
		h.add_child(a)
		h.add_child(b)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 14)
		m.add_child(h)
		menu.add_child(m)
	bouton("Retour", retour if retour.is_valid() else func(): titre())
func champ() -> LineEdit: var e := LineEdit.new(); e.placeholder_text = "Ton prénom"; e.max_length = 14; e.text = partie.mon_nom if partie.mon_nom != "Trappeur" else ""; texte(e, 24); e.custom_minimum_size = Vector2(320, 48); e.text_changed.connect(func(t): partie.mon_nom = t.strip_edges() if t.strip_edges() != "" else "Trappeur"); var m := MarginContainer.new(); m.add_theme_constant_override("margin_left", 14); m.add_theme_constant_override("margin_bottom", 10); m.add_child(e); menu.add_child(m); return e
func creer() -> void: page = "creer"; vider(); champ(); bouton("Ouvrir la partie", func(): if not partie.creer(): sous.text = "Une partie est déjà ouverte sur ce PC"); bouton("Retour", func(): titre())
func maj_salon() -> void:
	if partie.en_jeu: return
	page = "salon"; vider(); for i in partie.salon.size(): var l := etiquette(partie.salon[i][1], 28, 1.); l.add_theme_color_override("font_color", Partie.COULEURS[i % 4].lerp(Color.WHITE, .55))
	if partie.hote():
		sous.text = "Tes amis sur le même Wi-Fi cliquent sur Rejoindre"; bouton("Partir" if partie.salon.size() > 1 else "Partir seul", func(): partie.lancer()); if partie.salon.size() >= 3: bouton("Traître : " + ("oui" if partie.traitre_voulu else "non"), func(): partie.traitre_voulu = not partie.traitre_voulu; maj_salon(), 24)
		if partie.sauvegarde.disponible(true):
			bouton("Reprendre la garde", func(): partie.sauvegarde.reprendre(true),24)
	else: sous.text = "L'hôte lance la partie"
	micro.reglages(maj_salon)
	choix_appels()
	bouton("Quitter la partie", func(): partie.quitter(), 24)
func choix_appels() -> void:
	var texte_choix := func(): return "La bête imite ma voix   " + ("oui" if voix.accord else "non")
	var b := bouton(texte_choix.call(), func():
		voix.choisir(not voix.accord)
		menu.get_node("ChoixAppels").text = texte_choix.call(), 23)
	b.name = "ChoixAppels"
func rejoindre() -> void: page = "rejoindre"; vider(); champ(); partie.chercher(); sous.text = "Recherche sur le Wi-Fi…"; liste = VBoxContainer.new(); menu.add_child(liste); bouton("Retour", func(): titre())
func maj_trouvees() -> void:
	if page != "rejoindre": return
	for e in liste.get_children(): e.queue_free()
	sous.text = ""; for ip in partie.trouvees: var q: Array = partie.trouvees[ip]; var b := bouton("Partie de %s  (%d/4)" % [q[0], q[1]], func(): sous.text = "Connexion…"; partie.rejoindre(ip)); menu.remove_child(b); liste.add_child(b)
func debut(traitre: bool) -> void:
	voix.debut()
	Allegement.appliquer([partie.lieux, partie.veille, partie.secte, partie.rn])
	page = "jeu"; montrer(false); voile.color.a = 1.; hud.visible = true; hud.t = 0.; msg.text = ""; if traitre: dire("Tu es le traître. Empêche-les de partir. B : attirer la bête", 9.)
func noir(d := 2.5) -> void: voile.color.a = 1.; create_tween().tween_property(voile, "color:a", 0., d)
func dire(t: String, d := 3.2) -> void:
	msg.text = t; t_msg = d
func trou_noir(attente: float) -> void: # tout s'éteint net
	await get_tree().create_timer(attente).timeout
	noir()
func coup(f: float) -> void: rouge = minf(1., rouge + .25 + f * .02)
func mort_locale() -> void: dire("Tu es mort", 5.); var v := partie.debout(); if v.size(): var j: Joueur = v[0]; var c := Camera3D.new(); j.tete.add_child(c); c.position.z = .3; c.current = true
func fin(g: bool, tx: String) -> void:
	voix.fermer()
	micro.vider()
	page = "fin"; await get_tree().create_timer(1.6).timeout; partie.en_jeu = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; hud.visible = false; msg.text = ""; montrer(true, .55); titre_l.text = "FIN DE GARDE" if g else "PERDU"; sous.text = tx if tx != "" else "%d nuit%s" % [partie.jour, "s" if partie.jour > 1 else ""]; vider(); if partie.hote(): bouton("Rejouer", func(): partie.lancer())
	if partie.en_ligne(): choix_appels()
	bouton("Accueil", func(): partie.quitter())
func curseur(nom: String, valeur: float, changer: Callable) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 20)
	menu.add_child(ligne)
	var titre := Label.new()
	titre.custom_minimum_size.x = 195
	texte(titre, 23)
	ligne.add_child(titre)
	var reglage := HSlider.new()
	reglage.custom_minimum_size = Vector2(192, 34)
	reglage.max_value = 1.
	reglage.step = .05
	reglage.value = valeur
	reglage.accessibility_name = nom
	ligne.add_child(reglage)
	var actualiser := func(n: float):
		titre.text = "  %s   %s" % [nom, ("%d %%" % roundi(n * 100.)) if n > 0 else "sans"]
		changer.call(n)
	reglage.value_changed.connect(actualiser)
	actualiser.call(valeur)

func pause() -> void:
	page = "pause"; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; montrer(true, .25); titre_l.text = "PAUSE"; sous.text = ""; vider(); if partie.moi: partie.moi.bouge = false; if not partie.en_ligne(): get_tree().paused = true
	resserrer()
	bouton("Reprendre", reprendre).grab_focus()
	if partie.hote():
		bouton("Sauvegarder", func():
			sous.text = "Partie sauvegardée" if partie.sauvegarde.ecrire() else "Échec de la sauvegarde",24)
	var q := ["Auto", "Basse", "Moyenne", "Haute", "Cinéma"]
	bouton("Qualité : " + q[qualite], func(): qualite = (qualite + 1) % 5; regler(); pause())
	curseur("Balancement", mouvement, func(n): mouvement = n)
	curseur("Grain", grain, func(n): grain = n)
	curseur("Filtre caméra", teinte, func(n): teinte = n)
	micro.reglages(pause)
	if micro.mode: choix_appels(); curseur("Voix", micro.volume, func(n): micro.volume = n)
	bouton("Souris : %d %%" % int(partie.sensibilite * 100), func(): partie.sensibilite = .5 if partie.sensibilite >= 2. else partie.sensibilite + .25; pause())
	bouton("Commandes", func(): commandes(pause))
	bouton("Abandonner", func(): get_tree().paused = false; partie.quitter())
var qualite := 0 # automatique
var echelle := .70
var _releve := 0.
var _images := 0
var ombre_fine := false
func regler() -> void:
	var v := get_viewport()
	var n := qualite - 1 if qualite else 1
	v.scaling_3d_scale = echelle if qualite == 0 else [.55, .70, .90, 1.][n]
	var e := partie.ciel.env
	e.volumetric_fog_enabled = n > 0
	e.ssao_enabled = n > 1
	# La lumière qui rebondit : la neige éclaire le dessous des branches et des visages.
	e.ssil_enabled = n > 2
	e.ssil_radius = 4.2
	e.ssil_intensity = 1.15
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_HIGH if n > 2 else RenderingServer.ENV_SSIL_QUALITY_MEDIUM, n < 3, .5, 4, 50., 300.)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH if n > 2 else RenderingServer.ENV_SSAO_QUALITY_LOW, n < 3, .5, 2, 50., 300.)
	RenderingServer.environment_set_volumetric_fog_volume_size(160 if n > 2 else 72, 128 if n > 2 else 64)
	RenderingServer.directional_shadow_atlas_set_size(8192 if n > 2 else 2560, true)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if n > 2 else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH, RenderingServer.SHADOW_QUALITY_SOFT_ULTRA][n])
	var s := partie.ciel.soleil
	s.directional_shadow_max_distance = [45., 72., 110., 130.][n]
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if n == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
## En automatique, la finesse suit la carte graphique : elle baisse avant que ça saccade.
func adapter(dt: float) -> void:
	# L'occlusion coûte cher dehors et ne se voit que dans les pièces.
	if page == "jeu" and partie.moi and qualite in [0, 2]: partie.ciel.env.ssao_enabled = ombre_fine or partie.lieux.dedans(partie.moi.global_position) != ""
	if qualite or page != "jeu" or partie.arg.size(): return
	_releve += dt
	_images += 1
	if _releve < 2.5: return
	var ips := _images / _releve
	_releve = 0.
	_images = 0
	var vise := echelle
	# Ombres de contact dehors seulement quand la carte graphique a vraiment de la marge.
	if ips > 98. and echelle >= .74: ombre_fine = true
	elif ips < 66.: ombre_fine = false
	if ips < 56.: vise = maxf(.50, echelle - .08)
	elif ips > 78.: vise = minf(.95, echelle + .04)
	if vise != echelle:
		echelle = vise
		get_viewport().scaling_3d_scale = echelle
func reprendre() -> void: page = "jeu"; get_tree().paused = false; montrer(false); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; if partie.moi: partie.moi.bouge = true
func vote(l: Array) -> void:
	page = "vote"; partie.moi.bouge = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; montrer(true, .3); titre_l.text = "QUI RESTE ?"; sous.text = ""; vider(); for j in l: bouton(j[1], func(): partie.demander("voter", [j[0]]); vider(); sous.text = "Les autres votent")
func _input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and prete:
		if page == "jeu": pause()
		elif page == "pause": reprendre()
	if e is InputEventKey and e.pressed and e.physical_keycode == KEY_B and page == "jeu" and partie.moi and partie.moi.traitre: partie.demander("appeler", [])
func _process(dt: float) -> void:
	adapter(dt)
	if t_msg > 0.: t_msg -= dt; msg.modulate.a = clampf(t_msg * 2., 0., 1.)
	else: msg.modulate.a = 0.
	rouge = maxf(0., rouge - dt * .9); if hud.visible: hud.t += dt; hud.queue_redraw()
