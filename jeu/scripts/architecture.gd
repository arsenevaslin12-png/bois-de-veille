extends RefCounted
## Plans en mètres. L'origine du poste est son plancher, celle du guet le pied
## des marches. La façade et l'arrivée sont du côté +Z dans les deux cas.
const Lot = preload("res://scripts/architecture_lot.gd")
const H := 12.80
const PENTE := 3.2/5.1
var g: Node3D
var monde: Monde
var gros := Lot.new()
var fin := Lot.new()
var verre := Lot.new()
var murs := StaticBody3D.new()
var m := {}
var d := {}

func construire(parent: Node3D, nom: String, terrain: Monde) -> Dictionary:
	g = parent
	monde = terrain
	g.add_child(murs)
	murs.set_meta("matiere", "bois")
	d = {points = {}, chemin = [], hauteur = H if nom == "tour" else 0., lampes = []}
	_matieres()
	if nom == "tour":
		d.demi = Vector3(2.9, 2.8, 2.9)
		_charpente()
		_escalier()
		_vigie()
		_mobilier_tour()
	else:
		d.demi = Vector3(4.2, 2.8, 3.1)
		_poste()
		_mobilier_poste()
	gros.finir(g)
	fin.finir(g, 58., false)
	verre.finir(g, 115., false)
	return d

func _texture(n: String, e: float, couleur: Color, rug := .85) -> StandardMaterial3D:
	var mat := Outils.pbr(n, e, couleur, rug, .72).duplicate() as StandardMaterial3D
	if n in ["vieuxbois","pin","parquet","lambris","planches","noyer"]:
		mat.set_meta("aubier",n in ["planches","lambris"])
	else: mat.uv1_triplanar = true
	return mat

func _emission(couleur: Color, valeur: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = couleur
	mat.emission_enabled = true
	mat.emission = couleur
	mat.emission_energy_multiplier = valeur
	return mat

func _matieres() -> void:
	m = {
		poutre = _texture("vieuxbois", .52, Color(.83,.74,.67)),
		chene = _texture("pin", 1.15, Color(1.41,1.32,1.24)),
		parquet = _texture("parquet", .492, Color(1.48,1.37,1.28)),
		ocre = _texture("planches", .85, Color(1.65,.53,.30)),
		vert = _texture("lambris", .62, Color(.52,.85,.77)),
		blanc = _texture("vieuxbois", .76, Color(1.94,2.14,2.25)),
		pierre = _texture("mur", .56, Color(.85,.89,.92)),
		neige = _texture("neige", .66, Color(1.14,1.16,1.20)),
		tissu = _texture("laine", 3.5, Color(.47,.69,.65)),
		brique = _texture("laine", .95, Color(.91,.34,.23)),
		toile = _texture("laine", 1.15, Color(1.51,1.30,1.13)),
		acier = Outils.pbr("", 1., Color("495052"), .48),
		noir = Outils.pbr("", 1., Color("1b2022"), .49),
		rouge = Outils.pbr("", 1., Color("a53a1e"), .58),
		laiton = Outils.pbr("", 1., Color("bd9658"), .28),
		ivoire = Outils.pbr("", 1., Color("dac9a4"), .85),
		carton = Outils.pbr("", 1., Color("98754c"), .8),
		ampoule = _emission(Color("ffb060"), 4.),
		voyant = _emission(Color("ff4216"), 4.),
		glace = StandardMaterial3D.new()
	}
	m.glace.albedo_color = Color(.50,.66,.72,.080)
	m.glace.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.glace.roughness = .11
	m.glace.metallic_specular = .3

func _solide(taille: Vector3, centre: Vector3, rotation := Vector3.ZERO) -> void:
	var forme := BoxShape3D.new()
	forme.size = taille
	var cs := CollisionShape3D.new()
	cs.shape = forme
	cs.position = centre
	cs.rotation = rotation
	murs.add_child(cs)

func _altitude(x: float, z: float) -> float:
	var o := g.to_global(Vector3(x,0,z))
	return monde.sol(o.x,o.z) - g.global_position.y

func _accessoire(nom: String, p: Vector3, a := 0., e := 1., portee := 32.) -> Node3D:
	var o := Outils.modele(nom)
	o.position = p
	o.rotation.y = a
	o.scale = Vector3.ONE*e
	for maille in Outils.mailles(o):
		maille.visibility_range_end = portee
		maille.visibility_range_end_margin = 3.
		maille.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(o)
	return o

func _lumiere(p: Vector3, rayon: float, force: float, teinte := Color("ffc589")) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = rayon
	l.light_energy = force
	l.light_color = teinte
	l.light_volumetric_fog_energy = .42
	if rayon>=5.:
		l.shadow_enabled=true
		l.shadow_normal_bias=.55
		l.shadow_bias=.046
		l.distance_fade_shadow=10.
	l.distance_fade_enabled = true
	l.distance_fade_begin = 16. if rayon>=5. else 48.
	l.distance_fade_length = 9.
	l.set_meta("e", force)
	g.add_child(l)
	d.lampes.append(l)
	return l

func _pancarte(p: Vector3, texte: String, taille: float, couleur: Color, angle := 0., portee := 45.) -> void:
	var o := Label3D.new()
	o.position = p
	o.rotation.y = angle
	o.text = texte
	o.modulate = couleur
	o.font_size = 64
	o.pixel_size = taille / 47.
	o.outline_size = 0
	o.double_sided = false
	o.shaded = true
	o.visibility_range_end = portee
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(o)

func _charpente() -> void:
	# Les quatre jambes sont évasées au pied. Les massifs descendent au sol réel.
	for x in [-1,1]:
		for z in [-1,1]:
			var sol := minf(1.8,_altitude(x*3.65,z*3.65))
			var pied := Vector3(x*3.65,sol+.36,z*3.65)
			var tete := Vector3(x*2.88,H-.25,z*2.88)
			gros.boite(Vector3(.91,1.35,.91),pied-Vector3(0,.66,0),m.pierre)
			gros.boite(Vector3(.54,.44,.54),pied+Vector3(0,.21,0),m.acier)
			gros.barre(pied,tete,.395,.395,m.poutre)
			var up := (tete-pied).normalized()
			_solide(Vector3(.43,pied.distance_to(tete),.43),(pied+tete)*.5,Basis(Quaternion(Vector3.UP,up)).get_euler())
			_solide(Vector3(.91,1.35,.91),pied-Vector3(0,.66,0))
			for j in 3:
				var bas := j*4. + .38
				var haut := (j+1)*4. + .34
				var a := 3.65 - bas*.060
				var b := 3.65 - haut*.060
				var base := Vector3(x*a,bas,z*a)
				gros.barre(base, Vector3(-x*b,haut,z*b), .145,.21,m.chene)
				gros.barre(base, Vector3(x*b,haut,-z*b), .145,.21,m.chene)
				if j == 0:
					for bout in [Vector3(-x*b,haut,z*b), Vector3(x*b,haut,-z*b)]:
						var axe: Vector3 = bout-base
						_solide(Vector3(.145,.21,axe.length()),(base+bout)*.5,Basis.looking_at(axe).get_euler())
				gros.boite(Vector3(.45,.44,.45),base,m.acier)
				for h in [-.12,.12]:
					fin.tube(base+Vector3(0,h,0),base+Vector3(0,h,z*.26),.035,m.noir)
				if x == 1: gros.boite(Vector3(b*2+.32,.23,.22),Vector3(0,haut,z*b),m.poutre)
				if z == 1: gros.boite(Vector3(.22,.23,b*2+.32),Vector3(x*b,haut,0),m.poutre)
			gros.barre(Vector3(x*3.05,H-2.4,z*3.05),Vector3(x*3.98,H-.24,z*3.98),.22,.25,m.poutre)
	for i in 12:
		gros.boite(Vector3(8.15,.25,.16),Vector3(0,H-.265,-3.96+i*.72),m.chene)
	for i in 41:
		gros.boite(Vector3(.196,.14,8.2),Vector3(-4.+.20*i,H-.07,0),m.parquet)
	_solide(Vector3(8.2,.23,8.2),Vector3(0,H-.115,0))
	for s in [-1,1]:
		gros.boite(Vector3(8.35,.37,.11),Vector3(0,H-.22,s*4.08),m.ocre)
		gros.boite(Vector3(.11,.37,8.2),Vector3(s*4.08,H-.22,0),m.ocre)
		_garde_corps(Vector3(s*4.02,H,-4.02),Vector3(s*4.02,H,4.02))
	_garde_corps(Vector3(-4.02,H,-4.02),Vector3(4.02,H,-4.02))
	_garde_corps(Vector3(-2.51,H,4.02),Vector3(4.02,H,4.02))

func _garde_corps(a: Vector3, b: Vector3) -> void:
	var n := ceili(a.distance_to(b)/1.44)
	for i in range(n+1):
		gros.boite(Vector3(.082,1.12,.082),a.lerp(b,float(i)/n)+Vector3(0,.497,0),m.poutre)
	for h in [.38,.73,1.03]:
		gros.barre(a+Vector3(0,h,0),b+Vector3(0,h,0),.107 if h>1. else .055,.074,m.chene if h>1. else m.poutre)
	gros.barre(a+Vector3(0,1.083,0),b+Vector3(0,1.083,0),.103,.035,m.neige)
	_solide(Vector3(absf(a.x-b.x)+.07,1.08,absf(a.z-b.z)+.07),(a+b)*.5+Vector3(0,.54,0))

func _rampe(a: Vector3, b: Vector3, largeur: float, montrer: bool) -> void:
	# Une surface continue exactement entre les nez des marches. Le décalage
	# normal de la demi-épaisseur élimine le ressaut au palier dans les deux sens.
	var axe := b-a
	var rot := Vector3(-atan2(axe.y*signf(axe.z),absf(axe.z)) if axe.z else 0.,0.,atan2(axe.y*signf(axe.x),absf(axe.x)) if axe.x else 0.)
	var taille := Vector3(axe.length(),.14,largeur) if axe.x else Vector3(largeur,.14,axe.length())
	var p := (a+b)*.5-Basis.from_euler(rot).y*.07
	_solide(taille,p,rot)
	if montrer:
		gros.boite(taille,p,m.parquet,rot)
		for s in [-1,1]:
			var cote: Vector3 = (Vector3.FORWARD if axe.x else Vector3.RIGHT)*(largeur*.5-.05)*s
			gros.barre(a+cote,b+cote,.095,.10,m.chene)

func _escalier() -> void:
	var debut := Vector3(-6.05,_altitude(-6.05,6.50)-.10,6.5)
	_rampe(debut,Vector3(-4.15,0,6.50),1.59,true)
	d.chemin.append(debut+Vector3(0,.13,0))
	d.chemin.append(Vector3(-3.35,0,6.50))
	for i in 5:
		var s := -1. if i%2 == 0 else 1.
		var y := 3.2*i
		var z := 6.50 if i==0 else 4.90 if i==4 else 5.70
		var longueur := 1.6 if i==0 or i==4 else 3.2
		var o := Vector3(s*3.35,y-.105,z)
		gros.boite(Vector3(1.60,.21,longueur),o,m.parquet)
		_solide(Vector3(1.60,.21,longueur),o)
		for bord in [-1,1]:
			gros.boite(Vector3(1.60,.21,.115),o+Vector3(0,-.17,bord*(longueur*.5-.058)),m.poutre)
		if i>0:
			_garde_corps(Vector3(s*4.07,y,4.14),Vector3(s*4.07,y,5.68 if i==4 else 7.24))
			if i<4: _garde_corps(Vector3(s*4.07,y,4.14),Vector3(s*2.59,y,4.14))
			var arriere := 5.68 if i==4 else 7.24
			_garde_corps(Vector3(s*4.07,y,arriere),Vector3(s*2.59,y,arriere))
		if i == 4: break
		var piste := 6.50 if i%2==0 else 4.90
		var a := Vector3(s*2.55,y,piste)
		var b := Vector3(-s*2.55,y+3.2,piste)
		_rampe(a,b,1.60,false)
		for j in 18:
			var c := a.lerp(b,(j+.5)/18.)
			gros.boite(Vector3(.312,.083,1.55),c-Vector3(0,.029,0),m.parquet if j%3 else m.chene)
			fin.boite(Vector3(.03,.022,1.41),c+Vector3(s*.126,.014,0),m.acier)
		for cote in [-1,1]:
			var depart := a+Vector3(0,0,cote*.752)
			var finie := b+Vector3(0,0,cote*.752)
			for h in [-.13,.53,1.03]:
				gros.barre(depart+Vector3(0,h,0),finie+Vector3(0,h,0),.11 if h<0 else .072,.205 if h<0 else .075,m.poutre if h<1. else m.chene)
			for j in 5:
				gros.boite(Vector3(.075,1.21,.075),depart.lerp(finie,j*.25)+Vector3(0,.456,0),m.poutre)
			_solide(Vector3(a.distance_to(b),1.17,.085),(depart+finie)*.5+Vector3(0,.47,0),Vector3(0,0,-s*atan(PENTE)))
		d.chemin.append(Vector3(-s*3.35,y+3.2,piste))
		if i < 3: d.chemin.append(Vector3(-s*3.35,y+3.2,11.4-piste))
	# Échafaudage extérieur, hors de l'ouverture du premier palier.
	for s in [-1,1]:
		for z in [4.17,7.22]:
			var x: float = s*4.05
			var haut := (12.50 if z<5 else 6.2) if s<0 else 9.40
			var bas := _altitude(x,z)-.35
			gros.boite(Vector3(.22,haut-bas,.22),Vector3(x,(haut+bas)*.5,z),m.poutre)
			gros.boite(Vector3(.46,.79,.46),Vector3(x,bas+.31,z),m.pierre)
			_solide(Vector3(.23,haut-bas,.23),Vector3(x,(haut+bas)*.5,z))
		for y in ([6.4] if s<0 else [3.2,9.6]):
			_applique(Vector3(s*3.96,y+.83,5.72),.64)
	d.chemin.append_array([Vector3(-3.35,H,3.46),Vector3(0,H,3.46),Vector3(0,H,1.47),Vector3(0,H,0)])

func _applique(p: Vector3, force: float) -> void:
	gros.tube(p-Vector3(0,.086,0),p+Vector3(0,.086,0),.059,m.ampoule)
	for s in [-1,1]:
		gros.tube(p+Vector3(0,.083*s,0),p+Vector3(0,.114*s,0),.084,m.noir)
		fin.barre(p+Vector3(.066*s,-.09,0),p+Vector3(.066*s,.09,0),.009,.009,m.noir)
	_lumiere(p,3.9,force)

func _battant(h: float, z: float, couleur: Material) -> void:
	var porte := Node3D.new()
	porte.name = "Battant"
	porte.position = Vector3(-.726,h,z)
	g.add_child(porte)
	d.porte = porte
	d.points.porte = Vector3(0,h+1.06,z)
	var lot := Lot.new()
	# Pose des panneaux autour d'un oculus vitré et des renforts de serrure.
	for j in 9:
		var long := 2.201 if j==0 or j==8 else 1.15
		lot.boite(Vector3(.159,long,.062),Vector3(.08+j*.16,.018+long*.5,0),couleur)
	lot.boite(Vector3(1.13,.205,.064),Vector3(.72,2.117,0),couleur)
	lot.boite(Vector3(1.135,.86,.008),Vector3(.72,1.59,0),m.glace)
	for zc in [-.043,.043]:
		for y in [.18,1.115,2.07]:
			lot.boite(Vector3(1.42,.103,.038),Vector3(.72,y,zc),m.chene)
		lot.boite(Vector3(.036,.86,.029),Vector3(.72,1.593,zc),m.chene)
		lot.boite(Vector3(.088,.21,.032),Vector3(1.305,.966,zc),m.acier)
		lot.tube(Vector3(1.305,1.,zc),Vector3(1.305,1.,zc*2.7),.027,m.laiton)
		lot.tube(Vector3(1.305,1.,zc*2.7),Vector3(1.165,1.,zc*2.7),.022,m.laiton)
	for y in [.31,1.84]:
		lot.tube(Vector3(.01,y,-.041),Vector3(.01,y+.18,-.041),.026,m.noir)
		lot.boite(Vector3(.275,.06,.02),Vector3(.14,y+.09,-.054),m.noir)
	lot.finir(porte,140.)
	Outils.solide(porte,Vector3(1.442,2.2,.085),Vector3(.72,1.12,0))
	for s in [-1,1]:
		gros.boite(Vector3(.135,2.35,.245),Vector3(s*.805,h+1.175,z),m.chene)
	gros.boite(Vector3(1.83,.148,.265),Vector3(0,h+2.301,z),m.chene)

func _fenetre(p: Vector3, longueur: float, hauteur: float, cote: bool, nb: int) -> void:
	var u := Vector3.BACK if cote else Vector3.RIGHT
	var n := Vector3.RIGHT if cote else Vector3.BACK
	var dv := Vector3.UP*hauteur*.5
	var du := u*longueur*.5
	if nb!=3: verre.boite(u*longueur+n*.006+Vector3.UP*hauteur,p,m.glace)
	for s in [-1,1]:
		gros.barre(p-du+dv*s,p+du+dv*s,.235,.079,m.blanc)
	for j in range(nb+1):
		if nb==3 and j!=0 and j!=nb: continue # Petits bois cassables du poste.
		var c := p-du+u*longueur*(float(j)/nb)
		var taille := .089 if j==0 or j==nb else .051
		gros.boite(u*taille+n*.13+Vector3.UP*hauteur,c,m.blanc)

func _toit(h: float, x: float, z: float, saillie: float, pente: float, avant: float) -> void:
	# Toit à deux versants. La longueur de l'avant-toit est indépendante du mur.
	var large := x+saillie
	var longueur := 2.*z+saillie+avant
	var decal := (avant-saillie)*.5
	var faitage := h+x*pente
	var pente_totale := large*sqrt(1.+pente*pente)
	for s in [-1,1]:
		var angle := Vector3(0,0,-s*atan(pente))
		var normale := Basis.from_euler(angle).y
		var centre := Vector3(large*.5*s,faitage-large*.5*pente,decal)
		gros.boite(Vector3(pente_totale+.06,.166,longueur),centre,m.parquet,angle)
		gros.boite(Vector3(pente_totale+.08,.103,longueur+.07),centre+normale*.112,m.acier,angle)
		gros.boite(Vector3(pente_totale+.044,.159,longueur+.045),centre+normale*.227,m.neige,angle)
		gros.boite(Vector3(.126,.237,longueur+.08),Vector3(large*s,h-saillie*pente+.02,decal),m.ocre)
		for j in range(13):
			var q: Vector3 = centre+Vector3(0,0,(j/12.-.5)*(longueur-.085))
			gros.boite(Vector3(pente_totale,.166,.101),q-normale*.145,m.poutre,angle)
			if j==0 or j==12:
				gros.boite(Vector3(pente_totale+.16,.246,.104),q+Vector3(0,.04,signf(q.z)*.108),m.ocre,angle)
		for j in range(17):
			var len := longueur/17.
			var q := Vector3(s*(large+.042),h-saillie*pente+.247,decal-longueur*.5+len*(j+.5))
			gros.boite(Vector3(.126+.046*sin(j*4.),.108+.045*sin(j*3.4),len+.003),q,m.neige,angle)
		# Lattis dans les deux pignons.
		var n := ceili((faitage-h)/.15)
		for j in n:
			var pas := (faitage-h)/n
			gros.boite(Vector3(2*x*(1.-(j+.24)/n),pas+.005,.12),Vector3(0,h+(j+.50)*pas-.03,z*s),m.parquet)
		gros.boite(Vector3(2*x+.22,.21,.21),Vector3(0,h-.06,z*s),m.poutre)
		gros.boite(Vector3(.14,faitage-h+.07,.175),Vector3(0,(faitage+h)*.5,z*s),m.chene)
	for x0 in [-x*.66,0.,x*.66]:
		gros.boite(Vector3(.15,.24,longueur+.11),Vector3(x0,faitage-absf(x0)*pente-.27,decal),m.poutre)
	_solide(Vector3(2*x,.15,2*z),Vector3(0,h+.075,0))

func _vigie() -> void:
	_battant(H,2.9,m.ocre)
	for s in [-1,1]:
		for z in [-2.9,2.9]:
			gros.boite(Vector3(.184,2.8,.184),Vector3(2.90*s,H+1.4,z),m.poutre)
		for i in 6:
			var y := H+.075+i*.15
			gros.boite(Vector3(.148,.147,5.8),Vector3(s*2.9,y,0),m.ocre)
			gros.boite(Vector3(2.1,.147,.147),Vector3(s*1.85,y,2.9),m.ocre)
			if s<0: gros.boite(Vector3(5.8,.147,.147),Vector3(0,y,-2.9),m.ocre)
		gros.boite(Vector3(.23,.24,5.85),Vector3(s*2.9,H+2.57,0),m.poutre)
		gros.boite(Vector3(5.8,.24,.23),Vector3(0,H+2.57,s*2.9),m.poutre)
		gros.boite(Vector3(.18,.95,5.65),Vector3(s*2.848,H+.465,0),m.parquet)
		gros.boite(Vector3(2.08,.95,.18),Vector3(s*1.85,H+.465,2.849),m.parquet)
		_fenetre(Vector3(s*2.9,H+1.71,0),5.70,1.55,true,4)
		_fenetre(Vector3(s*1.847,H+1.71,2.9),2.08,1.55,false,2)
		_solide(Vector3(.16,2.68,5.8),Vector3(s*2.9,H+1.34,0))
		_solide(Vector3(2.19,2.68,.16),Vector3(s*1.83,H+1.34,2.9))
	gros.boite(Vector3(5.69,.95,.17),Vector3(0,H+.465,-2.847),m.parquet)
	gros.boite(Vector3(1.57,.26,.16),Vector3(0,H+2.43,2.9),m.ocre)
	_solide(Vector3(5.8,2.68,.16),Vector3(0,H+1.34,-2.9))
	_solide(Vector3(1.55,.45,.16),Vector3(0,H+2.46,2.9))
	_fenetre(Vector3(0,H+1.71,-2.90),5.70,1.55,false,4)
	_toit(H+2.72,2.9,2.9,.77,.234,.78)
	# Parafoudre, antenne directionnelle et balise de crête.
	var base := Vector3(-1.96,H+2.72,-1.62)
	gros.tube(base,base+Vector3(0,3.88,0),.047,m.acier)
	for j in 5:
		var p := base+Vector3(0,2.33+j*.23,0)
		var demi := .53-j*.058
		gros.tube(p-Vector3(demi,0,.07),p+Vector3(demi,0,.07),.016,m.noir)
	for s in [-1,1]:
		gros.tube(base+Vector3(0,2.08,0),base+Vector3(.39,.73,1.63*s),.009,m.acier)
	gros.tube(base+Vector3(0,3.85,0),base+Vector3(0,4.04,0),.086,m.voyant)
	_applique(Vector3(0,H+2.47,3.105),1.16)
	_pancarte(Vector3(1.923,H+.54,3.003),"G U E T    0 7",.193,Color("eed9ae"))
	_pancarte(Vector3(0,H+.54,-3.003),"0 7",.48,Color("eed9ae"),PI,90.)

func _table(p: Vector3, largeur: float, prof: float, hauteur := .84) -> void:
	var table := _accessoire("wooden_table_02",p,0.,1.,45.)
	table.scale=Vector3(largeur/1.134,hauteur/.799,prof/.706)
	_solide(Vector3(largeur,hauteur,prof),p+Vector3(0,hauteur*.5,0))

func _luminaire(p: Vector3, force: float) -> void:
	gros.tube(p+Vector3(0,.15,0),p+Vector3(0,1.10,0),.012,m.noir)
	gros.tube(p+Vector3(0,.106,0),p+Vector3(0,.237,0),.072,m.acier)
	gros.tube(p+Vector3(0,.085,0),p+Vector3(0,.146,0),.215,m.vert)
	gros.tube(p+Vector3(0,.064,0),p+Vector3(0,.085,0),.195,m.ampoule)
	gros.tube(p-Vector3(0,.022,0),p+Vector3(0,.073,0),.059,m.ampoule)
	_lumiere(p-Vector3(0,.21,0),5.45,force*.67,Color("ffcc98"))

func _carte(p: Vector3) -> void:
	# Tracé de la véritable vallée, avec courbes d'altitude, eau et chemins.
	var im := Image.create(421,421,false,Image.FORMAT_RGB8)
	var brun := Color("a28961")
	var encre := Color("524739")
	var eau := Color("527777")
	var papier := Color("e1d3ab")
	var sous_bois := Color("a8ac86")
	var route := Color("a14c36")
	for j in 421:
		for i in 421:
			var k := (j*841+i)*2
			var t := monde.H[k]
			var v := k*4
			var couleur := papier.lerp(sous_bois,clampf(monde.V[v+3]*1.3,0.,1.))
			if i%42==0 or j%42==0: couleur = couleur.lerp(encre,.19)
			if fposmod(t,5.)<.47: couleur = brun
			if monde.V[v+1]<.90: couleur = encre
			if absf(monde.V[v])<1.6: couleur = route
			if monde.V[v+2]<.16: couleur = eau
			im.set_pixel(i,j,couleur)
	for q in [[-130,-22],[-134,145],[57,143],[-77,45],[-28,8],[-113,-5],[-132,68],[43,83],[-148,-25],[5,172],[-121,74],[55,80],[15,-45],[130,-35]]:
		var point := Vector2i(q[0]+210,q[1]+210)
		im.fill_rect(Rect2i(point-Vector2i(3,3),Vector2i(7,7)),encre)
		im.fill_rect(Rect2i(point-Vector2i(2,2),Vector2i(5,5)),papier)
	im.generate_mipmaps()
	var carte := StandardMaterial3D.new()
	carte.albedo_texture = ImageTexture.create_from_image(im)
	carte.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	carte.roughness = .95
	d.carte = carte.albedo_texture
	var plan := PlaneMesh.new()
	plan.size = Vector2(.878,.878)
	fin.boite(Vector3(.931,.006,.93),p+Vector3(0,.003,0),m.ivoire)
	fin.ajouter(plan,Transform3D(Basis.IDENTITY,p+Vector3(0,.007,0)),carte)
	for q in [Vector3(-.36,0,-.35),Vector3(.42,0,.402),Vector3(-.27,0,-.046)]:
		fin.tube(p+q,p+q+Vector3(0,.023,0),.013,m.rouge)
	for j in 2:
		var a := p+Vector3(.50,.008,.18+j*.045)
		fin.tube(a,a+Vector3(.15,0,.03+j*.023),.007,m.rouge if j==0 else m.laiton)

func _radio(p: Vector3) -> void:
	_accessoire("inter_vintage_radio_transceiver",p,-.09,.91,24.)

func _jumelles(p: Vector3) -> void:
	var table := fin
	fin = Lot.new()
	for s in [-1,1]:
		var base := p+Vector3(s*.046,.034,0)
		fin.tube(base+Vector3(0,0,-.083),base+Vector3(0,0,.038),.034,m.noir)
		fin.tube(base+Vector3(0,0,-.09),base+Vector3(0,0,-.065),.039,m.acier)
		fin.tube(base+Vector3(0,0,.016),base+Vector3(-s*.013,0,.079),.024,m.noir)
		fin.tube(base+Vector3(-s*.013,0,.060),base+Vector3(-s*.013,0,.090),.023,m.acier)
		fin.tube(base+Vector3(-s*.013,0,.089),base+Vector3(-s*.013,0,.091),.017,m.noir)
	fin.boite(Vector3(.091,.027,.063),p+Vector3(0,.035,.01),m.acier)
	fin.tube(p+Vector3(0,.042,-.01),p+Vector3(0,.042,.037),.017,m.noir)
	var prev := p+Vector3(-.077,.018,.02)
	for j in 16:
		var t := float(j+1)/16.
		var q := p+Vector3(-.077+.154*t-.15*sin(t*TAU),.01,.015+.119*sin(t*PI))
		fin.barre(prev,q,.011,.005,m.poutre)
		prev=q
	d.optiques = fin.finir(g,29.,false)
	fin = table

func _poele(p: Vector3) -> void:
	gros.boite(Vector3(1.05,.031,.91),p+Vector3(0,.016,0),m.acier)
	_solide(Vector3(.78,1.,.61),p+Vector3(0,.502,0))
	for s in [-1,1]:
		for z in [-.20,.20]:
			fin.boite(Vector3(.075,.24,.073),p+Vector3(.26*s,.138,z),m.noir)
	gros.boite(Vector3(.619,.626,.491),p+Vector3(0,.517,0),m.noir)
	for y in [.21,.51,.84]:
		gros.boite(Vector3(.68,.045,.54),p+Vector3(0,y,0),m.acier)
	fin.boite(Vector3(.503,.332,.048),p+Vector3(0,.58,-.267),m.acier)
	fin.boite(Vector3(.42,.255,.016),p+Vector3(0,.58,-.294),m.noir)
	fin.tube(p+Vector3(-.269,.52,-.30),p+Vector3(-.269,.68,-.30),.022,m.laiton)
	fin.tube(p+Vector3(.021,.34,-.261),p+Vector3(.021,.34,-.298),.066,m.acier)
	for i in 6:
		fin.boite(Vector3(.009,.058,.012),p+Vector3(-.023+i*.017,.34,-.299),m.noir)
	var v := Node3D.new()
	g.add_child(v)
	v.position = p
	v.visible = false
	d.braises = v
	Outils.boite(v,Vector3(.405,.235,.011),Vector3(0,.58,-.305),_emission(Color("f45f21"),1.8))
	for i in 6:
		fin.boite(Vector3(.016,.256,.023),p+Vector3(-.17+i*.068,.58,-.321),m.noir)
	var l := OmniLight3D.new()
	l.position = Vector3(0,.58,-.48)
	l.light_color = Color("ffad66")
	l.omni_range = 2.85
	l.light_energy = 1.18
	v.add_child(l)
	gros.tube(p+Vector3(0,.83,.10),p+Vector3(0,4.27,.10),.095,m.noir)
	for y in [.92,1.84,2.77,3.54,4.20]:
		gros.tube(p+Vector3(0,y,.10),p+Vector3(0,y+.045,.10),.118,m.acier)
	gros.tube(p+Vector3(0,4.33,.10),p+Vector3(0,4.38,.10),.181,m.acier)
	for s in [-1,1]: fin.tube(p+Vector3(.09*s,4.22,.1),p+Vector3(.09*s,4.35,.1),.012,m.noir)
	_accessoire("pot_enamel_01",p+Vector3(.176,.864,-.084),.32,.82)
	for i in 5:
		var q := p+Vector3(-.513+(i%3)*.080,.08+.104*floorf(i/3.),-.13)
		fin.tube(q,q+Vector3(.002,.003,.43),.055,m.chene)

func _mobilier_tour() -> void:
	var depart := Vector3(0,H,0)
	var p: Dictionary = d.points
	p.radio = depart+Vector3(1.78,.945,-2.16)
	p.jumelles = depart+Vector3(-1.61,.91,-2.103)
	p.carte = depart+Vector3(.045,.814,-1.96)
	p.lit = depart+Vector3(-2.27,.53,.80)
	p.poele = depart+Vector3(2.065,.61,2.217)
	_table(depart+Vector3(.045,0,-1.96),1.46,1.021,.802)
	_carte(p.carte-Vector3(0,.012,0))
	_table(depart+Vector3(1.722,0,-2.308),1.85,.746,.839)
	_table(depart+Vector3(-1.606,0,-2.33),1.79,.746,.839)
	_radio(depart+Vector3(1.78,.842,-2.29))
	_jumelles(depart+Vector3(-1.61,.842,-2.118))
	_accessoire("modified_thermos",depart+Vector3(-2.133,.843,-2.398),-.72)
	_accessoire("vintage_oil_lamp",depart+Vector3(1.076,.842,-2.38),-.20,.65)
	_lumiere(depart+Vector3(1.076,1.104,-2.335),2.65,.59)
	_accessoire("folding_wooden_stool",depart+Vector3(.93,0,-1.37),.19)
	_accessoire("vintage_day_bed",depart+Vector3(-2.354,0,.80),PI*.5)
	_solide(Vector3(.878,.73,1.98),p.lit-Vector3(0,.17,0))
	_accessoire("wooden_bucket_01",depart+Vector3(-2.238,0,2.22),.6,.79)
	_accessoire("wooden_crate_02",depart+Vector3(2.403,.01,.102),.056,.88)
	_solide(Vector3(.532,.44,1.05),depart+Vector3(2.403,.211,.102))
	_accessoire("russian_food_cans_01",depart+Vector3(2.403,.421,.281),.37)
	_poele(depart+Vector3(2.065,0,2.217))
	_luminaire(depart+Vector3(-.079,2.366,.328),2.04)
	# Une étoffe de récupération sur les lames du plancher.
	fin.boite(Vector3(1.846,.011,1.547),depart+Vector3(-.229,.007,.43),m.brique,Vector3(0,.026,0))
	for s in [-1,1]:
		for dist in [.534,.585,.615,.69]:
			fin.boite(Vector3(1.796,.002,.023),depart+Vector3(-.229+s*.026*dist,.014,.43+s*dist),m.tissu if dist!=.585 else m.toile,Vector3(0,.026,0))
		for j in 35:
			var x := -.86+.05*j
			fin.boite(Vector3(.029,.006,.078+.029*sin(j*3.1)),depart+Vector3(-.229+s*.02+x,.008,.43+s*.794-x*.026),m.toile,Vector3(0,.026,0))
	for i in 12:
		var x := -.99+i*.138
		for s in [-1,1]:
			var pt := depart+Vector3(x,.015,.43-.026*(x+.229)+s*.32)
			fin.barre(pt-Vector3(.069,0,0),pt+Vector3(0,0,.076*s),.018,.003,m.toile)
			fin.barre(pt+Vector3(.069,0,0),pt+Vector3(0,0,.076*s),.016,.003,m.toile)

func _poste() -> void:
	# Soubassement et galerie couverte. Le plan du porche reste affleurant.
	gros.boite(Vector3(8.44,2.36,6.20),Vector3(0,-1.34,0),m.pierre)
	gros.boite(Vector3(8.57,.18,7.77),Vector3(0,-.09,.698),m.parquet)
	_solide(Vector3(8.56,.63,7.77),Vector3(0,-.315,.698))
	_battant(0.,3.10,m.vert)
	var pied := Vector3(0,_altitude(0,6.70)-.12,6.70)
	d.chemin = [pied+Vector3(0,.135,0),Vector3(0,0,4.27),Vector3(0,0,2.04),Vector3(0,0,.03)]
	_rampe(pied,Vector3(0,0,4.574),1.96,true)
	_toit(2.84,4.2,3.10,.66,.42,1.81)
	for s in [-1,1]:
		# Chaque baie a son propre chevêtre, ses appuis et deux volets rabattus.
		for i in 17:
			var y := (i+.5)*.167
			var mat: Material = m.poutre if i in [0,5,13,16] else m.chene
			if i<6 or i>=13:
				gros.boite(Vector3(3.43,.164,.160),Vector3(2.51*s,y,3.10),mat)
				gros.boite(Vector3(.16,.164,6.21),Vector3(4.20*s,y,0),mat)
			else:
				for t in [-1,1]:
					gros.boite(Vector3(.875,.164,.16),Vector3(2.51*s+1.28*t,y,3.10),mat)
					gros.boite(Vector3(.16,.164,2.292),Vector3(4.20*s,y,1.971*t),mat)
			if s<0: gros.boite(Vector3(8.4,.164,.16),Vector3(0,y,-3.1),mat)
		_fenetre(Vector3(2.51*s,1.586,3.1),1.70,1.192,false,3)
		_fenetre(Vector3(4.2*s,1.586,0),1.676,1.192,true,3)
		for t in [-1,1]:
			gros.boite(Vector3(.750,1.268,.065),Vector3(2.51*s+t*1.275,1.589,3.244),m.vert)
			for y in [1.13,2.04]:
				gros.boite(Vector3(.697,.089,.045),Vector3(2.51*s+t*1.275,y,3.296),m.poutre)
			gros.boite(Vector3(.191,2.84,.215),Vector3(4.2*s,1.40,3.09*t),m.poutre)
		gros.boite(Vector3(1.98,.095,.345),Vector3(2.51*s,.953,3.13),m.chene)
		gros.boite(Vector3(.32,.08,1.922),Vector3(4.20*s,.953,0),m.chene)
		gros.boite(Vector3(.279,.065,1.89),Vector3(4.256*s,1.011,0),m.neige)
		preload("res://scripts/baies.gd").mur(g,Vector3(2.48*s,0.,3.10),3.50,2.83,.19,Vector3(2.51*s,1.586,3.10),1.70,1.192)
		preload("res://scripts/baies.gd").mur(g,Vector3(4.20*s,0.,0),6.2,2.83,.18,Vector3(4.20*s,1.586,0.),1.676,1.192,true)
		for x in [1.44,4.056]:
			gros.boite(Vector3(.166,3.52,.166),Vector3(x*s,1.023,4.418),m.poutre)
			gros.boite(Vector3(.315,.926,.315),Vector3(x*s,-.218,4.418),m.pierre)
			_solide(Vector3(.22,2.8,.22),Vector3(x*s,1.4,4.418))
			for t in [-1,1]:
				gros.barre(Vector3(x*s,1.99,4.42),Vector3(x*s+.536*t,2.59,4.42),.095,.135,m.chene)
		_garde_corps(Vector3(1.461*s,0,4.422),Vector3(4.046*s,0,4.422))
		gros.boite(Vector3(.128,2.444,.146),Vector3(1.446*s,3.28,4.42),m.poutre)
		for j in 6:
			gros.boite(Vector3(.036,.413,.023),Vector3(j*.081*s,3.316,3.269),m.noir)
	gros.boite(Vector3(1.72,.49,.18),Vector3(0,2.56,3.10),m.parquet)
	gros.boite(Vector3(8.93,.245,.238),Vector3(0,2.65,4.418),m.poutre)
	gros.boite(Vector3(3.263,.45,.121),Vector3(0,2.662,4.567),m.vert)
	for s in [-1,1]:
		gros.boite(Vector3(3.264,.025,.021),Vector3(0,2.662+s*.21,4.629),m.blanc)
	_pancarte(Vector3(0,2.659,4.646),"POSTE FORESTIER",.213,Color("eed9ae"))
	_solide(Vector3(8.4,2.84,.19),Vector3(0,1.42,-3.1))
	_solide(Vector3(1.52,.56,.18),Vector3(0,2.54,3.1))
	_applique(Vector3(0,2.445,3.42),1.03)
	# Solivage apparent et plafond qui coupe la neige du pignon.
	gros.boite(Vector3(8.39,.093,6.117),Vector3(0,2.80,0),m.chene)
	for i in 9:
		gros.boite(Vector3(.15,.193,6.24),Vector3(i-4.,2.708,0),m.poutre)
	gros.boite(Vector3(.47,2.13,.545),Vector3(3.43,3.645,-2.16),m.pierre)
	gros.boite(Vector3(.59,.125,.695),Vector3(3.43,4.71,-2.16),m.acier)
	gros.boite(Vector3(.47,.092,.60),Vector3(3.43,4.797,-2.16),m.neige)
	_accessoire("wooden_bucket_01",Vector3(-1.837,0,3.544),.72)
	_accessoire("wooden_crate_02",Vector3(3.318,.018,3.897),PI*.5,.92)
	_accessoire("wooden_axe_03",Vector3(2.77,.376,3.75),-.34)

func _tableau(p: Vector3) -> void:
	gros.boite(Vector3(1.45,1.04,.094),p,m.vert)
	fin.boite(Vector3(1.06,.144,.101),p+Vector3(0,.653,-.024),m.poutre)
	for s in [-1,1]:
		fin.boite(Vector3(1.58,.081,.152),p+Vector3(0,.52*s,0),m.chene)
		fin.boite(Vector3(.073,1.093,.165),p+Vector3(.74*s,0,0),m.chene)
	for i in 6:
		for j in 3:
			var q := p+Vector3(-.547+i*.218,.297-j*.294,.053)
			fin.boite(Vector3(.116,.055,.013),q+Vector3(0,.080,0),m.ivoire)
			fin.tube(q,q+Vector3(0,.008,.077),.008,m.noir)
			if i*3+j in [2,3,7,10,12,17]: continue
			var cle: Material = m.laiton if i%2 else m.acier
			var a := q+Vector3(.003,-.023,.046)
			for k in 9:
				var debut := k*TAU/9.
				var finie := (k+1)*TAU/9.
				fin.tube(a+Vector3(sin(debut),cos(debut),0)*.023,a+Vector3(sin(finie),cos(finie),0)*.023,.004,cle)
			var b := a+Vector3((i%3-1)*.025,-.119,0)
			fin.tube(a-Vector3(0,.018,0),b,.006,cle)
			fin.boite(Vector3(.019,.024,.009),b+Vector3(.007,.008,0),cle)
			fin.boite(Vector3(.041,.062,.010),a+Vector3(-.023,-.042,-.011),m.rouge if i%2 else m.ivoire,Vector3(0,0,-.31))
	_pancarte(p+Vector3(0,.653,.03),"CLÉS   /   SECTEUR  07",.083,Color("e3cb96"),0.,14.)

func _groupe(p: Vector3) -> void:
	_solide(Vector3(1.35,1.12,.93),p+Vector3(0,.56,0))
	_accessoire("inter_portable_generator",p,0.,1.51,42.)
	fin.boite(Vector3(.26,.418,.124),p+Vector3(-1.164,1.776,-.56),m.acier)
	fin.boite(Vector3(.201,.303,.026),p+Vector3(-1.164,1.776,-.486),m.noir)
	for s in [-1,1]:
		fin.boite(Vector3(.048,.104,.065),p+Vector3(-1.164+.041*s,1.738,-.455),m.ivoire,Vector3(.28,0,0))
		fin.tube(p+Vector3(-1.164+.041*s,1.98,-.531),p+Vector3(-1.164+.041*s,2.73,-.531),.014,m.noir)
	fin.tube(p+Vector3(-1.164,1.57,-.531),p+Vector3(-1.164,.793,-.531),.014,m.noir)
	fin.tube(p+Vector3(-1.164,.793,-.531),p+Vector3(-.49,.548,-.222),.014,m.noir)
	gros.boite(Vector3(.83,.79,.147),p+Vector3(.286,1.665,-.636),m.noir)
	for j in 8:
		gros.boite(Vector3(.757,.044,.127),p+Vector3(.286,1.37+.08*j,-.532),m.acier,Vector3(.32,0,0))
	_accessoire("metal_jerrycan",p+Vector3(-1.008,0,.203),-.25)

func _bureau(p: Vector3) -> void:
	_table(p,2.23,1.018,.805)
	gros.boite(Vector3(.753,.676,.811),p+Vector3(-.588,.344,-.039),m.parquet)
	for i in 2:
		gros.boite(Vector3(.727,.192,.075),p+Vector3(-.589,.158+i*.199,.392),m.chene)
		fin.boite(Vector3(.163,.029,.035),p+Vector3(-.589,.170+i*.199,.452),m.laiton)
	var tiroir := Node3D.new()
	g.add_child(tiroir)
	d.tiroir = tiroir
	var lot := Lot.new()
	var f := p+Vector3(-.589,.56,.432)
	lot.boite(Vector3(.747,.189,.067),f,m.chene)
	lot.boite(Vector3(.166,.029,.038),f+Vector3(0,0,.053),m.laiton)
	lot.boite(Vector3(.693,.023,.541),f+Vector3(0,-.071,-.296),m.poutre)
	for s in [-1,1]: lot.boite(Vector3(.018,.138,.55),f+Vector3(.33*s,0,-.296),m.parquet)
	lot.boite(Vector3(.214,.016,.249),f+Vector3(.097,-.037,-.175),m.ivoire,Vector3(0,-.14,0))
	lot.tube(f+Vector3(-.204,-.02,-.159),f+Vector3(-.085,-.02,-.124),.014,m.laiton)
	lot.finir(tiroir,30.)
	d.points.tiroir = f
	d.points.dossiers = p+Vector3(.606,.855,.157)
	for j in 4:
		var q := p+Vector3(.59,.812+.022*j,.123)
		var a := Vector3(0,-.11+.074*j,0)
		fin.boite(Vector3(.466,.018,.331),q,m.ivoire,a)
		fin.boite(Vector3(.475,.006,.342),q+Vector3(0,.011,0),m.carton,a)
		fin.boite(Vector3(.145,.006,.035),q+Vector3(-.136,.01,.163),m.rouge if j==3 else m.ivoire,a)
	for i in 6:
		fin.boite(Vector3(.122,.003,.006),p+Vector3(.606,.894,.047+i*.013),m.noir)
	_accessoire("vintage_oil_lamp",p+Vector3(-.765,.807,-.19),-.37,.684)
	_accessoire("vintage_flashlight",p+Vector3(-.277,.807,.259),-1.11)
	_accessoire("wooden_bowl_01",p+Vector3(.146,.807,-.223),.63,.65)
	_lumiere(p+Vector3(-.765,1.139,-.143),3.49,.885)

func _mobilier_poste() -> void:
	d.points.cles = Vector3(.398,1.507,-2.934)
	d.points.generateur = Vector3(2.88,.613,-2.003)
	d.points.cachette = Vector3(3.05,.816,2.026)
	_tableau(d.points.cles)
	_groupe(Vector3(2.88,0,-2.37))
	_bureau(Vector3(-1.85,0,-.911))
	_accessoire("ArmChair_01",Vector3(-1.783,0,-1.993),-.15)
	_solide(Vector3(.735,.897,.732),Vector3(-1.783,.45,-1.993))
	_accessoire("wooden_bookshelf_worn",Vector3(-3.52,0,-2.651),0.)
	_solide(Vector3(1.351,2.034,.593),Vector3(-3.52,1.017,-2.651))
	for j in 5:
		var hauteur: float = [.393,.674,.964,1.284,1.665][j]
		for i in range(5+j%3):
			var t := .195+.032*sin(i+j)+.011*j
			var x := -4.033+.094*i+(0. if j%2 else .476)
			var q := Vector3(x,hauteur+t*.5,-2.591+.024*cos(i*13.))
			fin.boite(Vector3(.09,t,.262),q,[m.carton,m.vert,m.chene,m.ocre][(i+j)%4])
			fin.boite(Vector3(.054,.075,.005),q+Vector3(0,.034,.133),m.ivoire)
			fin.boite(Vector3(.026,.021,.005),q+Vector3(0,-.045,.133),m.noir)
	_accessoire("book_encyclopedia_set_01",Vector3(-4.063,1.665,-2.528),0.,.77,18.)
	_accessoire("painted_wooden_sofa",Vector3(-3.558,0,1.126),PI*.5,.93)
	_solide(Vector3(.87,1.052,2.25),Vector3(-3.558,.525,1.126))
	_accessoire("wooden_table_02",Vector3(-2.01,0,2.21),-.06,.902)
	_solide(Vector3(1.036,.72,.657),Vector3(-2.01,.36,2.21))
	_accessoire("book_encyclopedia_set_01",Vector3(-2.395,.725,2.172),-.081)
	_accessoire("modified_thermos",Vector3(-1.705,.725,2.146),-.532)
	_accessoire("hanging_picture_frame_02",Vector3(-1.987,1.752,-2.991))
	_luminaire(Vector3(-.431,2.217,-.27),2.203)
	_luminaire(Vector3(1.605,2.27,.28),1.202)
	# Casier avec un vantail ouvert. L'intérieur libre accueille une capsule.
	var p: Vector3 = d.points.cachette-Vector3(0,.816,0)
	gros.boite(Vector3(1.54,2.175,.105),p+Vector3(0,1.086,.679),m.vert)
	_solide(Vector3(1.54,2.175,.105),p+Vector3(0,1.086,.679))
	for s in [-1,1]:
		gros.boite(Vector3(.085,2.173,1.14),p+Vector3(s*.718,1.086,.149),m.parquet)
		_solide(Vector3(.085,2.173,1.14),p+Vector3(s*.718,1.086,.149))
	gros.boite(Vector3(1.63,.092,1.237),p+Vector3(0,2.178,.149),m.chene)
	gros.boite(Vector3(.473,2.126,.076),p+Vector3(.478,1.069,-.413),m.vert)
	_solide(Vector3(.473,2.126,.076),p+Vector3(.478,1.069,-.413))
	gros.boite(Vector3(.067,2.127,.92),p+Vector3(-.708,1.069,-.877),m.vert)
	_solide(Vector3(.067,2.127,.92),p+Vector3(-.708,1.069,-.877))
	for i in 6:
		fin.boite(Vector3(.323,.021,.022),p+Vector3(.479,1.671+i*.05,-.46),m.noir)
	fin.tube(p+Vector3(.324,1.002,-.456),p+Vector3(.324,1.002,-.53),.026,m.laiton)
	_accessoire("wicker_basket_01",p+Vector3(.403,2.228,.238),.23)
