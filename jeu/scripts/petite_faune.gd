extends Node3D
## Les petits animaux sont locaux. Le silence est un état commun imposé par
## l'hôte. Aucun de ces animaux ne décide de dégâts ou de butin.
const TAILLE := {mesange=.16, pic=.24, corneille=.49, chouette=.43, rapace=1.28, ecureuil=.42, souris=.13}
const DISTANCE := {mesange=2.7, pic=3.55, corneille=4.5, chouette=4.1}
const CADENCE := {mesange=10.4, pic=6.9, corneille=4.6, chouette=3.7, rapace=3.1}
const CHANTS := {
	mesange=["mesange1","mesange2","mesange3"], pic=["pic1","pic2"],
	chouette=["chouette1","chouette2","chouette3","hibou_hululement"], corneille=["corneille"]
}
var animaux: Array[Dictionary] = []
var vus := 0
var entendus := 0
var silence := false
var _totaux := {}
var _p
var _monde: Monde
var _formes := preload("res://scripts/oiseaux_formes.gd").new()
var _r := RandomNumberGenerator.new()
var _camera: Camera3D
var _oreille := Vector3.ZERO
var _ancre := Vector3.INF
var _arbres: Array[int] = []
var _voix: Array[AudioStreamPlayer3D] = []
var _retombees: Array[CPUParticles3D] = []
var _rameaux: Array[Node3D] = []
var _prochain_rameau := 0
var _t := 0.
var _prochain := 0.
var _dernier := ""
var _nuit := false
var _sonde := 0.
var _fuite := .0
var _balcon_libre := true

func installer(partie) -> void:
	_p = partie
	_monde = partie.monde
	_r.randomize()
	for espece in ["corneille","mesange","ecureuil","pic","mesange","corneille","chouette","chouette","rapace","souris","souris"]:
		var b := _formes.creer(espece,self)
		b.merge({arbre=-1, etat="cache", phase=_r.randf_range(0.,TAU), attente=0., action=0.,
			observé=false, eteint=false, branche=null, dernier_regard=0., cap=0., roule=0.,
			hauteur=0., sens=1., angle=0., nid=Vector3.ZERO, delai=0., pic=0., balcon=false, repas=false, sol=false, repere=0., prochaine_inspection=0., cachette=Vector2.INF})
		if espece in DISTANCE:
			_formes.ailes(b,0.,0.)
			if espece != "pic": b.branche = _formes.creer("rameau%d"%(animaux.size()%3),self).noeud
		if espece=="souris":
			b.maison = "abandon" if animaux[-1].espece!="souris" else "scierie"
			b.chemin = [Vector3(-2.27,.005,-.74),Vector3(-.72,.005,-.92),Vector3(.32,.005,-1.23),
				Vector3(1.75,.005,-1.32), Vector3(2.19,.005,-2.36), Vector3(2.29,.005,-3.95)]
			b.index = 0
		animaux.append(b)
	for i in 2:
		var v := AudioStreamPlayer3D.new()
		v.unit_size = 8.
		v.max_distance = 42.
		v.attenuation_filter_cutoff_hz = 10200.
		add_child(v)
		v.add_to_group("sources_audio")
		_voix.append(v)
	for i in 5: _retombees.append(_formes.neige(self))
	for i in 9: _rameaux.append(_formes.creer("rameau%d"%(i%3),self).noeud)
	vider()

func _cacher(b: Dictionary, duree: float) -> void:
	b.noeud.visible = false
	if b.branche: b.branche.visible = false
	b.arbre = -1
	b.etat = "cache"
	b.balcon = false
	b.sol=false
	b.repas=false
	b.repere=0.
	b.cachette=Vector2.INF
	b.eteint = false
	b.delai = duree
	b.observé = false

func vider() -> void:
	for b in animaux: _cacher(b,0.)
	for v in _voix: v.stop()
	for m in _rameaux: m.hide()
	for f in _retombees:
		f.emitting = false
		f.visible = false
	_ancre = Vector3.INF
	_arbres.clear()
	_balcon_libre = true
	_prochain = _r.randf_range(3.,7.)
	_t = 0.
	_fuite = 0.
	_sonde = 0.
	silence = false
	vus = 0
	entendus = 0
	_totaux = {}

func bilan() -> Dictionary:
	return _totaux.duplicate(true)

func _noter(espece: String, canal: String) -> void:
	if not _totaux.has(espece): _totaux[espece]={vus=0, entendus=0}
	_totaux[espece][canal] += 1
	if canal=="vus": vus+=1
	else: entendus+=1

func _ligne_libre(a: Vector3, b: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(a,b,1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _observer(b: Dictionary) -> void:
	# Un mouvement compté une seule fois après contrôle de la direction, de la
	# taille apparente (au moins quatre pixels) et de l'occultation physique.
	if b.observé or not b.noeud.visible: return
	if b.etat not in ["vol","plane","grimpe","course"] and b.pic<=0.: return
	var taille: float = TAILLE[b.espece]
	var x: Vector3 = b.noeud.global_position + b.noeud.global_basis.y*taille*.18
	if not _camera.is_position_in_frustum(x): return
	var pixels := get_viewport().get_visible_rect().size.y*taille/(2.*tan(deg_to_rad(_camera.fov*.5))*maxf(.1,x.distance_to(_oreille)))
	if pixels<4. or not _ligne_libre(_oreille,x): return
	b.observé = true
	_noter(b.espece,"vus")

func _chant(espece: String, pos: Vector3) -> bool:
	if silence or _fuite>0. or Sons.moi == null or Sons.moi.en_fermeture: return false
	var d := _oreille.distance_to(pos)
	if d>29.: return false
	var voix: AudioStreamPlayer3D
	for v in _voix:
		if not v.playing:
			voix=v
			break
	if not voix: return false
	var choix: Array = CHANTS[espece]
	var index := _r.randi_range(0,choix.size()-1)
	if choix[index]==_dernier and choix.size()>1: index=(index+1)%choix.size()
	_dernier=choix[index]
	voix.global_position=pos
	voix.stream=_formes.sons[_dernier]
	voix.volume_db=-5. if espece=="pic" else -10. if espece=="mesange" else -8.
	voix.pitch_scale=_r.randf_range(.975,1.025)
	voix.play()
	if voix.playing: _noter(espece,"entendus")
	return voix.playing

func _appeler() -> void:
	var choix: Array[Dictionary] = []
	for b in animaux:
		if b.etat=="perche" and b.noeud.global_position.distance_squared_to(_oreille)<24.*24.:
			choix.append(b)
	if not choix.is_empty():
		var b: Dictionary = choix[_r.randi_range(0,choix.size()-1)]
		if _chant(b.espece,b.noeud.global_position):
			if b.espece=="pic":
				b.pic=2.86
				b.observé=false
			return
	# Les gorges et clairières découvertes peuvent n'avoir aucun perchoir proche.
	# Placer l'appel derrière la lisière la plus proche, y compris au-delà du LOD.
	var source := Vector3.INF
	var mini := 28.*28.
	for j in _arbres:
		if _monde.coupes.has(j): continue
		var spot := _base(j)+Vector3.UP*3.1
		var d := spot.distance_squared_to(_oreille)
		if d<mini and d>6.*6.:
			source=spot
			mini=d
	if source.is_finite(): _chant("chouette" if _nuit else "mesange",source)

func _neige(origine: Vector3) -> void:
	if origine.distance_squared_to(_oreille)>23.*23.: return
	for n in _retombees:
		if n.visible and n.emitting: continue
		var h := origine.y-_monde.sol(origine.x,origine.z)
		if h<.35: return
		n.global_position=origine
		n.visible=true
		n.lifetime=clampf(sqrt(2.*h/6.2),.36,1.48)
		n.restart()
		n.emitting=true
		return

var _chutes := []
## Une balle ou une flèche passe : l'oiseau tombe pour de vrai, les autres s'envolent.
func toucher(o: Vector3, d: Vector3, portee: float, serre: float) -> bool:
	for b in animaux:
		if b.etat=="cache" or not b.noeud.visible: continue
		var v: Vector3=b.noeud.global_position-o
		var l:=v.dot(d)
		if l<0. or l>portee or (v-d*l).length()>TAILLE.get(b.espece,.3)*.5+serre*(1.+l*.03): continue
		var ou: Vector3=b.noeud.global_position
		var c:=_formes.creer(b.espece,self)
		c.noeud.global_transform=b.noeud.global_transform
		c.noeud.visible=true
		_cacher(b,150.)
		_chutes.append({n=c.noeud,v=d*2.2+Vector3.UP*1.4,r=Vector3(_r.randf_range(-9,9),_r.randf_range(-6,6),_r.randf_range(-9,9)),t=0.})
		if b.espece in ["ecureuil","souris"]: Effets.gerbe(_p,ou,Vector3.UP,"sang",.5)
		else: Effets.plumes(_p,ou,d,14)
		Sons.jouer("gicle",ou,-8.,1.5,30.)
		tir(ou)
		return true
	return false
func _tomber(dt: float) -> void:
	for c in _chutes:
		c.t+=dt
		var q: Vector3=c.n.global_position
		var bas:=_monde.sol(q.x,q.z)+_monde.neige(q.x,q.z)*.85+.03
		if c.v!=Vector3.ZERO:
			c.v.y-=9.8*dt
			q+=c.v*dt
			c.n.rotation+=c.r*dt
			if q.y<=bas:
				q.y=bas
				c.v=Vector3.ZERO
				Effets.gerbe(_p,q,Vector3.UP,"neige",.4)
				Sons.jouer("choc_mou",q,-14.,1.5,14.)
			c.n.global_position=q
		if c.t>120.: c.n.queue_free()
	_chutes=_chutes.filter(func(c): return c.t<=120.)

func tir(origine: Vector3) -> void:
	if not _camera or _oreille.distance_squared_to(origine)>65.*65.: return
	_fuite=6.
	for v in _voix: v.stop()
	for b in animaux:
		if b.etat=="cache" or b.noeud.global_position.distance_squared_to(origine)>31.*31.: continue
		if b.etat=="perche": _envol(b,true)
		elif b.espece=="ecureuil": _monter(b,true)
		elif b.espece=="souris": b.attente=0.
	var n := 0
	for id in _arbres:
		if _base(id).distance_squared_to(origine)>14.*14. or _monde.coupes.has(id): continue
		var q := _branche(id,origine)
		if q.is_finite():
			_neige(q)
			n+=1
			if n==3: break

func _base(id: int) -> Vector3:
	var a := id*6
	return Vector3(_monde.A[a],_monde.A[a+1],_monde.A[a+2])

func _indexer() -> void:
	_ancre=_oreille
	_arbres.clear()
	var case := Vector2i(floori(_oreille.x/8.),floori(_oreille.z/8.))
	for i in range(-4,5):
		for j in range(-4,5):
			for id in _monde.cases.get(case+Vector2i(i,j),[]):
				if not _monde.coupes.has(id) and _base(id).distance_squared_to(_oreille)<30.*30.: _arbres.append(id)
	_arbres.sort_custom(func(a: int,b: int): return _base(a).distance_squared_to(_oreille)<_base(b).distance_squared_to(_oreille))

func _hachage(x: float,z: float) -> float:
	# Même arithmétique uint32 que h21 dans commun.gdshaderinc.
	var h := (int(x)*1597334677+int(z)*3812015801)&0xffffffff
	h=((h^(h>>16))*2246822519)&0xffffffff
	h=((h^(h>>13))*3266489917)&0xffffffff
	return float(h^(h>>16))/4294967296.

func _courbure(o: Vector3,h: float) -> Vector3:
	var derive := .45*smoothstep(.04,3.8,h)+.053*h+.27*sin(h*.68)*smoothstep(0.,2.,h)
	return Vector3(_hachage(o.x,o.z)-.5,0.,_hachage(o.z+17.,o.x+17.)-.5)*derive

func _tronc(id: int,h: float,angle:=0.) -> Vector4:
	var o := _base(id)
	var k := _monde.A[id*6+3]
	var description: Dictionary = _formes.perches[int(_monde.A[id*6+5])]
	var f: Array = description.fut
	var n := 1
	while n<f.size()-1 and f[n][1]*k<h: n+=1
	var a: Array=f[n-1]
	var b: Array=f[n]
	var u := clampf((h/k-a[1])/(b[1]-a[1]),0.,1.)
	# C'est le sommet de chaque anneau qui passe par le shader. Interpoler
	# ensuite sa déformation, comme le fait le rasteriseur entre deux anneaux.
	var ka := k*(1.+.46*(1.-smoothstep(0.,.78,a[1]*k)))
	var kb := k*(1.+.46*(1.-smoothstep(0.,.78,b[1]*k)))
	var axe := Vector3(lerpf(a[0]*ka,b[0]*kb,u),h,lerpf(a[2]*ka,b[2]*kb,u))
	var orientation := _monde.A[id*6+4]
	axe = o+axe.rotated(Vector3.UP,orientation)+_courbure(o,a[1]*k).lerp(_courbure(o,b[1]*k),u)
	# Intersection du rayon et du côté réel du polygone. Les racines, en
	# particulier, ne s'approchent pas assez bien avec un cylindre moyen.
	var ra: Array = description.rayons[n-1]
	var rb: Array = description.rayons[n]
	var pas := TAU/ra.size()
	var az := fposmod(angle+orientation,TAU)
	var i := floori(az/pas)%ra.size()
	var j := (i+1)%ra.size()
	var r1 := lerpf(ra[i]*ka,rb[i]*kb,u)
	var r2 := lerpf(ra[j]*ka,rb[j]*kb,u)
	var r := r1*r2*sin(pas)/(r1*sin(az-i*pas)+r2*sin((i+1)*pas-az))
	return Vector4(axe.x,axe.y,axe.z,r)

func _ecorce(id: int,h: float,angle: float) -> Vector3:
	var v := _tronc(id,h,angle)
	return Vector3(v.x,v.y,v.z)+Vector3(cos(angle),0.,sin(angle))*(v.w-.006)

func _branche(id: int, vers: Vector3) -> Vector3:
	var o := _base(id)
	var k := _monde.A[id*6+3]
	var axes: Array = _formes.perches[int(_monde.A[id*6+5])].perches
	var inv := Basis(Vector3.UP,-_monde.A[id*6+4])*(vers-o)
	var meilleur := Vector3.INF
	var score := INF
	for a in axes:
		var v := Vector3(a[0],a[1],a[2])*k
		if v.y<1.12 or v.y>5.85 or v.length_squared()<.2: continue
		var s := v.distance_to(inv)+absf(v.y-clampf(inv.y+.65,1.58,3.45))*.72
		if s<score:
			score=s
			meilleur=v
	if not meilleur.is_finite(): return Vector3.INF
	var point := o+meilleur.rotated(Vector3.UP,_monde.A[id*6+4])+_courbure(o,meilleur.y)
	if point.y<_monde.sol(point.x,point.z)+.75: return Vector3.INF
	return point

func _candidat(b: Dictionary, nouvelle: bool) -> int:
	var occupe := {}
	for autre in animaux:
		if autre.arbre>=0: occupe[autre.arbre]=true
	var tronc: bool = b.espece in ["pic","ecureuil"]
	var centre := -_camera.global_basis.z
	var gagne := -1
	var mini := INF
	var i := 0
	var distance := _r.randf_range(3.05,7.85) if not nouvelle else _r.randf_range(5.2,12.4)
	for id in _arbres:
		if occupe.has(id) or _monde.coupes.has(id): continue
		var delta := _base(id)-_oreille
		delta.y+=1.55
		var r := delta.length()
		if r>19.5: break
		if r<2.1 or (tronc and _monde.rayon(id)<.113): continue
		if nouvelle:
			var d: float = _base(id).distance_to(b.noeud.global_position)
			if d<4. or d>15.: continue
		var critere := absf(r-distance)+_r.randf_range(0.,2.8)-centre.dot(delta.normalized())*4.4
		if critere<mini:
			mini=critere
			gagne=id
		i+=1
		if i>=19: break
	return gagne

func _poser(b: Dictionary) -> void:
	var n: Node3D = b.noeud
	n.visible=true
	b.etat="perche"
	b.attente=_r.randf_range(7.,23.) if b.espece!="chouette" else _r.randf_range(9.,27.)
	b.pic=0.
	b.observé=false
	_formes.ailes(b,0.,0.)
	n.global_position=b.nid
	var delta: Vector3 = b.nid-_base(b.arbre)
	if b.espece=="pic":
		var haut := _ecorce(b.arbre,b.hauteur+.11,b.angle)-_ecorce(b.arbre,b.hauteur-.11,b.angle)
		n.global_basis=Basis.looking_at(haut,Vector3(cos(b.angle),0,sin(b.angle)))
		b.attente+=13.
	else:
		var fut := _tronc(b.arbre,delta.y+.08)
		var debut := Vector3(fut.x,fut.y,fut.z)
		var bout: Vector3=b.nid-Vector3.UP*.009
		var dir := bout-debut
		var rameau: Node3D = b.branche
		rameau.visible=true
		rameau.global_transform=Transform3D(Basis.looking_at(dir).scaled_local(Vector3(1.,1.,dir.length())),debut)
		n.rotation=Vector3(0.,atan2(-dir.x,-dir.z)+(_r.randf_range(1.38,1.76) if _r.randf()<.5 else _r.randf_range(-1.76,-1.38)),0.)

func _placer(b: Dictionary) -> void:
	# Le garde-corps est un perchoir indépendant de la grille des sapins.
	# En début de partie il offre une observation à hauteur d'yeux, avant de
	# s'aventurer dans les bois. La corneille ne réapparaît pas sur la rambarde.
	if _balcon_libre and b.espece=="corneille" and _p.lieux.L.meules.porte.distance_squared_to(_oreille)<81.:
		_balcon_libre=false
		b.balcon=true
		b.sens=1. if _r.randf()<.5 else -1.
		b.nid=_p.lieux.vers("meules",Vector3(b.sens*_r.randf_range(1.43,2.52),.99,1.72))
		b.noeud.global_position=b.nid
		b.noeud.rotation=Vector3(0.,_p.lieux.L.meules.a+b.sens*1.83,0.)
		b.noeud.visible=true
		b.etat="perche"
		b.attente=_r.randf_range(5.4,11.3)
		_formes.ailes(b,0.,0.)
		return
	var id := _candidat(b,false)
	b.delai = _r.randf_range(1.,2.3)
	if id<0: return
	var x := _base(id)
	if b.espece in ["pic","ecureuil"]:
		b.angle=atan2(_oreille.z-x.z,_oreille.x-x.x)+_r.randf_range(-.92,.92)
		b.hauteur=_r.randf_range(1.62,3.18) if b.espece=="pic" else _r.randf_range(.49,1.5)
		b.nid=_ecorce(id,b.hauteur,b.angle)
	else:
		b.nid=_branche(id,_oreille)
		if not b.nid.is_finite() or b.nid.distance_to(_oreille)<DISTANCE[b.espece]*.62: return
	b.arbre=id
	if b.espece=="ecureuil":
		b.sens=1.
		b.etat="pause"
		b.attente=_r.randf_range(.18,3.85)
		b.noeud.visible=true
		_ecureuil(b,0.)
	else: _poser(b)

func _envol(b: Dictionary, alerte: bool) -> void:
	if b.etat!="perche": return
	var o: Vector3 = b.noeud.global_position
	if b.branche and not b.balcon and not b.sol:
		_neige(o)
		# Laisser l'ancien perchoir en place quand l'oiseau rejoint un voisin.
		b.branche.set_meta("arbre",b.arbre)
		var reserve := _rameaux[_prochain_rameau]
		_rameaux[_prochain_rameau]=b.branche
		b.branche=reserve
		reserve.hide()
		_prochain_rameau=(_prochain_rameau+1)%_rameaux.size()
	b.depart=o
	b.axe_depart=b.noeud.global_basis.orthonormalized()
	b.repas=false
	b.sol=false
	b.etat="vol"
	b.observé=false
	b.pic=0.
	b.action=0.
	var id := -1
	var arrivee := Vector3.INF
	if not alerte and b.espece!="pic" and not b.balcon:
		id=_candidat(b,true)
		if id>=0: arrivee=_branche(id,_oreille)
	if not arrivee.is_finite() or arrivee.distance_squared_to(_oreille)<18.:
		id=-1
		var vecteur := (o-_oreille).normalized()
		vecteur.y=0.
		vecteur=vecteur.normalized().rotated(Vector3.UP,_r.randf_range(-.97,.97))
		if b.balcon: vecteur=Basis(Vector3.UP,_p.lieux.L.meules.a)*Vector3(b.sens*.87,0.,.49)
		arrivee=o+vecteur*_r.randf_range(24.,32.)
		arrivee.y=maxf(o.y+10.,_monde.sol(arrivee.x,arrivee.z)+10.)
	b.arbre=id
	b.nid=arrivee
	var delta := arrivee-o
	var arc := _r.randf_range(1.2,2.85)
	var lateral := delta.cross(Vector3.UP).normalized()*_r.randf_range(-1.55,1.55)
	b.controle_a=o+delta*.27+lateral+Vector3.UP*arc*.7
	b.controle_b=o+delta*.69+lateral*.74+Vector3.UP*arc
	if b.balcon:
		b.controle_a=o+Basis(Vector3.UP,_p.lieux.L.meules.a)*Vector3(b.sens*4.5,.57,6.6)
		b.controle_b=o+delta*.68+Vector3.UP*1.34
	# Garde au-dessus des crêtes et des chalets lors des vols traversants.
	for i in range(3 if b.balcon else 1,8):
		var u := i*.125
		var pt := o.bezier_interpolate(b.controle_a,b.controle_b,arrivee,u)
		var garde := 1.15 if _p.lieux.libre(pt.x,pt.z,-2.) else 6.7
		var ecart := _monde.sol(pt.x,pt.z)+garde-pt.y
		if ecart>0.:
			var correction := Vector3.UP*minf(4.5,ecart/(3.*u*(1.-u)))
			b.controle_a+=correction
			b.controle_b+=correction
	b.duree=maxf(3./float(CADENCE[b.espece])+.58,delta.length()/_r.randf_range(6.7,9.85))
	b.roule=_r.randf_range(-.34,.34)

func _reperer(b: Dictionary) -> void:
	if b.espece not in ["corneille","mesange"] or b.sol or silence or _nuit or b.balcon: return
	if _t<b.prochaine_inspection: return
	b.prochaine_inspection=_t+1.6
	var o:Vector3=b.noeud.global_position
	var cible:=Vector3.INF
	if b.espece=="corneille":
		var v:Dictionary=_p.vivants.repas(o,"corneille",23.)
		if not v.is_empty(): cible=v.pos
	else:
		# Au départ des loups, les mésanges viennent chercher les miettes.
		for trace in _p.pistes.signes:
			if trace[0]=="repas" and _p.t_jeu-trace[3]>8. and o.distance_squared_to(trace[1])<256.:
				cible=trace[1]
				break
	if not cible.is_finite() or cible.distance_squared_to(_oreille)<24. or cible.distance_squared_to(_oreille)>441.: return
	cible+=Vector3(cos(b.phase),0,sin(b.phase))*(.48 if b.espece=="corneille" else .23)
	cible.y=_monde.sol(cible.x,cible.z)+_monde.neige(cible.x,cible.z)+.026
	var apex:=o.lerp(cible,.55)+Vector3.UP*2.7
	if not _ligne_libre(o,apex) or not _ligne_libre(apex,cible+Vector3.UP*.13): return
	_envol(b,true)
	b.repas=true
	b.nid=cible
	b.controle_a=o.lerp(apex,.84)
	b.controle_b=apex.lerp(cible,.49)
	b.duree=maxf(3./float(CADENCE[b.espece])+.58,o.distance_to(cible)/6.7)

func _oiseau(b: Dictionary, dt: float) -> void:
	var n: Node3D = b.noeud
	var h:float=_formes.ECHELLE[b.espece]
	var phase: float = b.phase
	if b.etat=="perche": _reperer(b)
	if b.etat=="vol":
		b.action+=dt
		var r:=minf(1.,b.action/b.duree)
		var atteint:bool=b.arbre>=0 or b.repas
		# La poussée quitte la branche au premier coup. Réduire la vitesse
		# tangentielle avant d'étendre les serres et d'amortir le contact.
		var u:=r*(1.+r-r*r) if atteint else r
		var origine:Vector3=b.depart
		var x:=origine.bezier_interpolate(b.controle_a,b.controle_b,b.nid,u)
		var v:=origine.bezier_derivative(b.controle_a,b.controle_b,b.nid,u)
		var a:float=b.action
		var t:float=b.duree-a
		var frein:=smoothstep(.42,.113,t)*(1.-smoothstep(.078,.0,t)) if atteint else 0.
		var pose:=smoothstep(0.,minf(.144,.64/float(CADENCE[b.espece])),a)
		if atteint: pose*=smoothstep(.0,.163,t)
		var plane:=smoothstep(3.,3.58,a*float(CADENCE[b.espece]))*smoothstep(.27,.44,t)
		var angle:float=b.roule*sin(PI*u*2.)
		n.global_position=x+Vector3.UP*h*.16*frein
		if b.espece=="pic":
			var cycle:=a*float(CADENCE.pic)/5.
			var onde:=.127*sin(TAU*cycle-2.32)*smoothstep(.0,.32,a)*smoothstep(.14,.37,t)
			n.global_position.y+=onde
		if v.length_squared()>.001:
			var cible:=Basis.looking_at(v.normalized())*Basis(Vector3.BACK,angle)
			if atteint:
				var plat:=Vector3(v.x,0.,v.z)
				if plat.length_squared()>.001:
					cible=cible.slerp(Basis.looking_at(plat.normalized()),smoothstep(.47,.08,t))
			n.global_basis=b.axe_depart.slerp(cible,smoothstep(.0,.193,a))*Basis(Vector3.RIGHT,frein*.43)
		_formes.battements(b,a,pose,plane,frein)
		if u>=1.:
			if b.repas and not silence:
				b.repas=false
				b.sol=true
				b.etat="perche"
				b.attente=7.6
				n.rotation=Vector3(0.,atan2(cos(b.phase),sin(b.phase)),0.)
				_formes.ailes(b,0.,0.)
				if b.espece=="corneille": _chant("corneille",b.nid)
			elif b.arbre>=0 and not silence and not _monde.coupes.has(b.arbre): _poser(b)
			else: _cacher(b,_r.randf_range(7.,19.))
		return
	var d := Vector2(_oreille.x-n.global_position.x,_oreille.z-n.global_position.z).length()
	b.attente-=dt
	var approche: float = DISTANCE[b.espece]*(.75 if _p.moi and _p.moi.accroupi else 1.)
	if d<approche or b.attente<=0. or _monde.coupes.has(b.arbre) or silence:
		_envol(b,silence or d<approche)
		return
	if _t>b.dernier_regard:
		var limite:=1.96 if b.espece=="chouette" else .13 if b.espece=="pic" else 1.01
		b.cap=_r.randf_range(-limite,limite)
		b.dernier_regard=_t+_r.randf_range(.41,2.48)
	var avance:=10. if b.espece=="chouette" else 28.
	b.regard=lerp_angle(float(b.get("regard",0.)),b.cap,1.-exp(-dt*avance))
	var bec:=pow(maxf(.0,sin(_t*6.86+phase)),3.) if b.sol else 0.
	var frappe:=0.
	if b.espece=="pic":
		b.pic=maxf(0.,b.pic-dt)
		if b.pic<=0. and b.attente>5. and _r.randf()<dt*.24:
			b.pic=_r.randf_range(.46,1.09)
			b.observé=false
		frappe=pow(maxf(0.,cos(b.pic*36.)),2.) if b.pic>0. else .0
		n.global_position=b.nid-n.global_basis.y*.008*frappe
	_formes.repos(b,_t+phase,b.regard,frappe,bec)

func _monter(b: Dictionary, peur: bool) -> void:
	b.etat="grimpe"
	b.observé=false
	if peur or b.hauteur<1.1: b.sens=1.
	elif b.hauteur>3.7: b.sens=-1.
	b.action=_r.randf_range(.46,1.15) if not peur else 2.4
	b.eteint=peur
	b.roule=_r.randf_range(1.22,2.95)*(-1. if _r.randf()<.5 else 1.)

func _ecureuil(b: Dictionary, dt: float) -> void:
	var n: Node3D = b.noeud
	if _monde.coupes.has(b.arbre):
		_cacher(b,3.)
		return
	var fuite := silence or _base(b.arbre).distance_squared_to(_oreille)<2.55*2.55
	if not b.cachette.is_finite():
		b.cachette=Vector2(b.angle,b.hauteur)
	# À l'alerte l'écureuil fige le museau un instant avant de se
	# dérober à l'arrière du tronc. Au calme il retrouve son écorce.
	if fuite and not b.eteint:
		b.repere+=dt
		_formes.regard(b,.05,signf(sin(b.angle))*.59,.061)
		if b.repere>.19 or silence: _monter(b,true)
		else: return
	elif not fuite: b.repere=.0
	var actif: bool = b.etat=="grimpe"
	var rythme := _t*(32. if actif else 4.)+float(b.phase)
	if actif:
		var vitesse := (2.65 if b.eteint else 1.48)*(.91+.42*sin(rythme))
		b.hauteur=clampf(b.hauteur+vitesse*dt*b.sens,.48,6.45)
		b.angle+=b.roule*dt
		b.action-=dt
		if b.action<=0. or b.hauteur<=.48 or b.hauteur>=6.4:
			if b.eteint:
				_cacher(b,_r.randf_range(12.,27.))
				return
			b.etat="pause"
			b.attente=_r.randf_range(1.7,6.6)
	else:
		b.attente-=dt
		if b.attente<=0.:
			_monter(b,false)
			if b.hauteur>b.cachette.y+1. and b.sens<0.:
				b.action=(b.hauteur-b.cachette.y)/1.48
				b.roule=angle_difference(b.angle,b.cachette.x)/maxf(.42,b.action)
	var normal := Vector3(cos(b.angle),0.,sin(b.angle))
	# Suivre la pente de l'écorce entre les épaules et le bassin. Le retard
	# angulaire de l'ancienne pose écartait les pattes arrière dans les virages.
	var bas:=_ecorce(b.arbre,b.hauteur-.09*b.sens,b.angle)
	var haut:=_ecorce(b.arbre,b.hauteur+.09*b.sens,b.angle)
	n.global_basis=Basis.looking_at((haut-bas).normalized(),normal)
	# La face intérieure du scan est posée dans le plan des quatre prises.
	n.global_position=(haut+bas)*.5+normal*.002
	_formes.rongeur(b,rythme,1. if actif else 0.,dt)
	if not actif: _formes.regard(b,-.252,.42*sin(_t*1.65+b.phase),.02)
	for cle in ["maind","maing","piedd","piedg"]:
		var i:int=b.os[cle]
		var point:Vector3=b.sk.get_bone_pose_position(i)
		var doigt:=n.to_global(Vector3(point.x,.0,point.z))
		var h:=doigt.y-_base(b.arbre).y
		var fut:=_tronc(b.arbre,h,b.angle)
		var az:=atan2(doigt.z-fut.z,doigt.x-fut.x)
		var cible:=_ecorce(b.arbre,h,az)
		point.y+=clampf((cible-doigt).dot(n.global_basis.y),-.02,.022)
		b.sk.set_bone_pose_position(i,point)

func _souris(b: Dictionary, dt: float) -> void:
	var n: Node3D = b.noeud
	if _p.lieux.L[b.maison].dedans.distance_squared_to(_oreille)>10.*10.:
		if n.visible: _cacher(b,0.)
		b.delai=.74
		return
	if b.etat=="cache":
		b.etat="pause"
		b.attente=.45
		b.index=0
		b.sens=1.
		n.visible=true
		n.global_position=_p.lieux.vers(b.maison,b.chemin[0])
	if b.etat=="pause":
		b.attente-=dt
		if b.attente<=0. or n.global_position.distance_squared_to(_oreille)<2.1*2.1:
			if b.index==0: b.sens=1.
			elif b.index==b.chemin.size()-1: b.sens=-1.
			b.index+=int(b.sens)
			b.nid=_p.lieux.vers(b.maison,b.chemin[b.index])
			n.look_at(b.nid)
			b.etat="course"
			b.observé=false
	else:
		n.global_position=n.global_position.move_toward(b.nid,dt*1.63)
		if n.global_position.distance_squared_to(b.nid)<.00001:
			b.etat="pause"
			b.attente=_r.randf_range(3.2,12.) if b.index in [0,b.chemin.size()-1] else _r.randf_range(.03,.46)
	_formes.rongeur(b,_t*39.+b.phase,1. if b.etat=="course" else .05)

func _rapace(b: Dictionary, dt: float) -> void:
	var n: Node3D=b.noeud
	if b.etat=="cache":
		n.visible=true
		b.etat="plane"
		b.observé=false
		b.nid=_oreille+Vector3(-32.,62.,-21.)
		b.angle=_r.randf_range(0.,TAU)
	b.angle+=dt*.106
	var a: float=b.angle
	var h := 7.*sin(a*.74)+3.*cos(a*1.83)
	var x: Vector3=b.nid+Vector3(63.*cos(a),h,52.*sin(a))
	x.y=maxf(_monde.sol(x.x,x.z)+26.,x.y)
	n.global_position=x
	n.global_basis=Basis.looking_at(Vector3(-63.*sin(a),4.*cos(a*.74),52.*cos(a)))*Basis(Vector3.BACK,.29+.085*sin(a*3.))
	_formes.battements(b,_t,1.,1.-smoothstep(.88,.96,sin(_t*.69)),0.)

func actualiser(dt: float, alerte: bool) -> void:
	_camera=get_viewport().get_camera_3d()
	if not _camera: return
	_oreille=_camera.global_position
	_t+=dt
	_tomber(dt)
	_fuite=maxf(0.,_fuite-dt)
	_nuit=_p.ciel.nuit()>.5
	if alerte and not silence:
		for v in _voix: v.stop()
		_prochain=_r.randf_range(4.,8.)
	silence=alerte
	var deplacement := _ancre.distance_squared_to(_oreille)
	if deplacement>24.*24.:
		for b in animaux: _cacher(b,0.)
		for v in _voix: v.stop()
	if deplacement>3.5*3.5: _indexer()
	_sonde-=dt
	var observer := _sonde<=0.
	if observer:
		_sonde=.12
		for m in _rameaux:
			if m.visible and (m.global_position.distance_squared_to(_oreille)>24.*24. or _monde.coupes.has(m.get_meta("arbre",-1))):
				m.hide()
	var places := 0
	for b in animaux:
		b.delai-=dt
		if b.etat=="cache" and b.delai>0.: continue
		if b.espece=="souris":
			_souris(b,dt)
		elif b.espece=="rapace":
			if _nuit or silence:
				if b.etat!="cache": _cacher(b,1.)
			else: _rapace(b,dt)
		else:
			if b.etat=="cache":
				if silence or _fuite>0. or (b.espece=="chouette")!=_nuit: continue
				if places>=1: continue
				_placer(b)
				places+=1
				continue
			if b.etat!="vol" and b.noeud.global_position.distance_squared_to(_oreille)>23.*23.:
				_cacher(b,1.)
				continue
			if b.espece=="ecureuil":
				if _nuit and not b.eteint: _monter(b,true)
				_ecureuil(b,dt)
			else:
				if b.etat=="perche" and (b.espece=="chouette")!=_nuit: _envol(b,true)
				_oiseau(b,dt)
		if observer and b.noeud.visible:
			_formes.niveau(b,b.noeud.global_position.distance_to(_oreille))
			_observer(b)
	if not silence and _fuite<=0.:
		_prochain-=dt
		if _prochain<=0.:
			var avant := entendus
			_appeler()
			_prochain=_r.randf_range(9.,19.) if entendus!=avant else 1.
