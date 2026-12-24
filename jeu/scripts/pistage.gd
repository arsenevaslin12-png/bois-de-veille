extends Node3D
## Deux mémoires distinctes. Les odeurs restent sur l'hôte même hors caméra.
## Les indices visibles sont projetés sur le relief dans un rayon de 22 m.
var P: Partie
var odeurs: Array = []
var pas: Array = []
var signes: Array = []
var textures := {}
var prochain := 0.
var index := 0
var file: Array[Decal] = []
const TAILLE := {"cerf":.168, "sanglier":.183, "loup":.152, "renard":.097, "lievre":.24, "sang":.155, "crottes":.26, "repas":.58, "poils":.22, "ecorce":.53, "fouille":.53}

func installer(p: Partie) -> void:
	P = p
	for k in TAILLE: textures[k] = _dessin(k)
	for i in 168:
		var d := Decal.new()
		d.distance_fade_enabled = true
		d.distance_fade_begin = 14.
		d.distance_fade_length = 7.
		d.normal_fade = .45
		d.visible = false
		add_child(d)
		file.append(d)

func vider() -> void:
	odeurs.clear()
	pas.clear()
	signes.clear()
	prochain = 0.
	for d in file: d.hide()

func _tache(im: Image, xy: Vector2, dim: Vector2, a: float, couleur: Color) -> void:
	var r := ceili(dim.length()+1.)
	for y in range(maxi(0,int(xy.y)-r), mini(96,int(xy.y)+r+1)):
		for x in range(maxi(0,int(xy.x)-r), mini(96,int(xy.x)+r+1)):
			var uv := (Vector2(x,y)-xy).rotated(-a)/dim
			var h := uv.length()
			if h > 1.: continue
			var c := couleur.lightened(.12*maxf(0.,uv.y))
			c.a *= 1.-smoothstep(.75,1.,h)
			im.set_pixel(x,y,im.get_pixel(x,y).blend(c))

func _dessin(k: String) -> Texture2D:
	var im := Image.create_empty(96,96,false,Image.FORMAT_RGBA8)
	var ombre := Color(.115,.151,.20,.74)
	var rng := RandomNumberGenerator.new()
	rng.seed = 612+k.hash()
	match k:
		"cerf","sanglier":
			for s in [-1,1]:
				_tache(im,Vector2(48+s*12,52),Vector2(11 if k=="cerf" else 13,27),.16*s,ombre)
				if k=="sanglier": _tache(im,Vector2(48+s*23,22),Vector2(6,9),-.4*s,ombre)
		"loup","renard":
			var l := 1. if k=="loup" else .73
			_tache(im,Vector2(48,33),Vector2(20*l,14),0.,ombre)
			for s in [-1,1]:
				_tache(im,Vector2(48+22*l*s,52),Vector2(7*l,10),.28*s,ombre)
				_tache(im,Vector2(48+8*l*s,65),Vector2(7*l,11),.12*s,ombre)
				_tache(im,Vector2(48+8*l*s,79),Vector2(2,5),.1*s,ombre)
		"lievre":
			for s in [-1,1]:
				_tache(im,Vector2(48+s*17,64),Vector2(7,22),-.09*s,ombre)
				_tache(im,Vector2(48+s*6,22+s*7),Vector2(6,9),0.,ombre)
		"fouille":
			for j in 35: _tache(im,Vector2(48+rng.randfn()*15,52+rng.randfn()*9),Vector2(7,15),rng.randf(),Color(.27,.18,.11,.58))
		"repas":
			for j in 44: _tache(im,Vector2(48+rng.randfn()*16,48+rng.randfn()*12),Vector2(5,12),rng.randf()*3.,Color(.27,.085,.044,.53))
			for j in 7: _tache(im,Vector2(48+rng.randfn()*12,48+rng.randfn()*9),Vector2(2,13),rng.randf()*3.,Color(.89,.80,.62,.94))
		_:
			for j in (38 if k in ["poils","ecorce"] else 13):
				var xy := Vector2(48+rng.randfn()*13,48+rng.randfn()*12)
				match k:
					"sang": _tache(im,xy,Vector2.ONE*rng.randf_range(1.3,8.5),0.,Color(.47,.018,.009,.97))
					"crottes":
						_tache(im,xy,Vector2(5,7),rng.randf(),Color(.11,.065,.035,.97))
						_tache(im,xy-Vector2(1,2),Vector2(2,3),0.,Color(.38,.26,.12,.87))
					"poils": _tache(im,xy,Vector2(.86,15),.41+rng.randfn()*.28, Color(.33,.19,.085,.88))
					"ecorce": _tache(im,xy,Vector2(rng.randf_range(1.,4.),rng.randf_range(10.,31.)),rng.randfn()*.13, Color(.87,.58,.32,.82))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func indice(k: String,o: Vector3,cap: float,arbre := false) -> void:
	if not arbre: o.y = P.monde.sol(o.x,o.z)+P.monde.neige(o.x,o.z)
	signes.append([k,o,cap,P.t_jeu,arbre])
	if signes.size()>52: signes.pop_front()

func marquer(b: Bete,o: Vector3,cap: float) -> void:
	var sang := b.vie < float(b.S.vie)
	if P.hote() and b.espece != "loup":
		odeurs.append([o,P.t_jeu,sang,b])
		if odeurs.size()>660: odeurs.pop_front()
	var ep := P.monde.neige(o.x,o.z)
	if ep > .042:
		o.y = P.monde.sol(o.x,o.z)+ep
		pas.append([b.espece,o,cap,P.t_jeu,false])
		if pas.size()>1800: pas.pop_front()
	if sang and b.numero_pas%3==0: indice("sang",o+Vector3(.06,0,.03),cap)
	if b.numero_pas%69==9 and b.espece in ["cerf","sanglier","lievre"]:
		indice("crottes",o,cap)
	if b.numero_pas%41==15 and b.espece in ["cerf","renard","loup"]:
		indice("poils",o,cap)
	if b.espece=="cerf" and not b.biche and b.numero_pas%13==2:
		for tr in P.troncs(o,1.9):
			var pied := Vector3(tr.x,P.monde.sol(tr.x,tr.y),tr.y)
			var vers := Vector3(o.x-tr.x,0,o.z-tr.y).normalized()
			indice("ecorce",pied+Vector3.UP*1.04+vers*tr.z,atan2(vers.x,vers.z),true)
			break

func flair(o: Vector3,apres: float,proie: Bete) -> Array:
	var meilleur := -INF
	var res := []
	for i in range(odeurs.size()-1,-1,-1):
		var a: Array = odeurs[i]
		var age: float = P.t_jeu-a[1]
		if age>110.: break
		if a[1]<=apres and a[3]==proie: continue
		var distance := o.distance_to(a[0])
		if distance < 1.1 or distance > (33. if a[2] else 17.): continue
		var score := (65. if a[2] else 0.)+(19. if a[3]==proie else 0.)-distance-age*.39
		if score>meilleur:
			res = a
			meilleur = score
	return res

func actualiser(dt: float) -> void:
	prochain -= dt
	if prochain>0.: return
	prochain = .24
	var oeil := P.moi.global_position
	var n := 0
	for liste in [signes,pas]:
		while liste.size() and P.t_jeu-liste[0][3]>155.: liste.pop_front()
		for i in range(liste.size()-1,-1,-1):
			var a: Array = liste[i]
			if oeil.distance_squared_to(a[1])>484.: continue
			var d := file[n]
			var t: float = TAILLE[a[0]]
			d.texture_albedo = textures[a[0]]
			d.size = Vector3(t,.65 if a[4] else maxf(.28,t*1.15),t)
			d.basis = Basis(Vector3.UP,a[2])*Basis(Vector3.RIGHT,PI*.5 if a[4] else 0.)
			d.position = a[1]
			d.modulate = Color(1.,1.,1.,1.-smoothstep(68.,155.,P.t_jeu-a[3]))
			d.show()
			n += 1
			if n==file.size():
				index = n
				return
	for j in range(n,index): file[j].hide()
	index = n
