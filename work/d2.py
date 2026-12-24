from ed import ed
ed('scripts/wendigo_corps.gd',('"depece", "esquive", "recule", "plonge", "enfoui", "jaillit"]','"depece", "esquive", "recule", "plonge", "enfoui", "jaillit", "prise"]'),
('	var vise := .60 if w.etat == "enfoui" else 0.\n	if vise != enfonce:\n','''	var vise := .97 if w.etat == "enfoui" else 0.
	if w.partie.prises.sous():
		vise = Prises.FOND
		if enfonce != vise:
			enfonce = vise
			modele.position.y = -vise
	elif enfonce > 1. and w.etat != "enfoui": # déjà sous la neige : il ne remonte pas, il n'y est plus
		vise = enfonce if w.etat in ["prise", "absent"] else 0.
	if vise != enfonce:
'''),
('	elif w.etat == "depece": jouer("mange", .35)\n','''	elif w.etat == "prise":
		var g: String = w.partie.prises.genre()
		if g == "neige": jouer("main_tient", .10)
		elif g == "traine": jouer("traine", .30, clampf(v / 1.75, .25, 1.6))
		else: jouer("repos", .4)
	elif w.etat == "depece": jouer("mange", .35)
'''),
('''	haleine = .85 if w.v > 5.''','''	if enfonce > .5: # sous la neige, un filet de buée trahit sa place
		haleine = 3.4
		var s := w.global_transform * p[id.tete]
		s.y = w.sol(s.x, s.z) + .06
		if w.etat == "enfoui": Effets.nuage(w.partie, s, .16, Color(.80, .85, .92, .035), Vector3.UP * .35, 4)
		return
	haleine = .85 if w.v > 5.'''))
ed('scripts/wendigo.gd',
('	if etat in ["esquive","plonge","jaillit","recule","enfoui"]:\n		_surprendre(dt)\n','''	if etat=="prise":
		if partie.prises.cours.is_empty(): passer("guette",2.)
		return
	if etat=="rafle":
		_rafler(dt)
		return
	if etat in ["esquive","plonge","jaillit","recule","enfoui"]:
		_surprendre(dt)
'''),
('''			if sens.vision and d<2.6 and frappe<=0. and is_instance_valid(cible):
''','''			if sens.vision and d<2.5 and frappe<=0. and is_instance_valid(cible) and _empoigner_vivant(cible): return
			if sens.vision and d<2.6 and frappe<=0. and is_instance_valid(cible):
'''),
('''					if j.global_position.distance_to(global_position)<3.3 and not partie.pres_du_feu(j.global_position,7.):
						victime=j
						var v_ := j.global_position-global_position
						rotation.y=atan2(v_.x,v_.z)
						_jaillir()
						return
''','''					# On marche sur lui. Rien ne jaillit : une main sort, c'est tout.
					if j.global_position.distance_to(global_position)<2.7 and not partie.pres_du_feu(j.global_position,7.) and partie.monde.neige(j.global_position.x,j.global_position.z)>.10:
						victime=j
						if partie.prises.saisir("neige",j): return
'''),
('	if etat in ["esquive","plonge","jaillit","enfoui"]:\n		_elancer(dt)\n','''	if etat=="prise" and partie.prises.genre()!="traine":
		if not partie.prises.sous(): global_position.y=lerpf(global_position.y,sol(global_position.x,global_position.z),1.-exp(-dt*14.))
		v=0.
		animer(dt)
		return
	if etat in ["esquive","plonge","jaillit","enfoui"]:
		_elancer(dt)
'''),
('func toucher(f: float) -> void:\n	if not visible or etat=="mort": return\n','''func toucher(f: float) -> void:
	if not visible or etat=="mort": return
	f*=float({1:1.15,2:.95,3:.78}.get(partie.joueurs.size(),.64)) # plus on est nombreux, plus il encaisse
	if etat=="prise": # un copain a tiré : il lâche
		vie-=f
		secoue=1.
		partie.cri("bete_cri",global_position)
		if f>8.: for id_ in partie.prises.cours.keys(): partie.prises.lacher(id_)
		if vie<=0.: passer("mort",6.); partie.wendigo_mort()
		return
'''),
('# ---------- L\'imprévu\n','''# ---------- S'adapter au lieu et au nombre
func milieu(o: Vector3) -> String: # ce que l'endroit permet
	if Vector2(o.x-95.,o.z-103.).length()<5.: return "glace"
	if not partie.lieux.libre(o.x,o.z,7.): return "maison"
	if partie.troncs(o,7.).size()>=5: return "bois"
	if partie.monde.neige(o.x,o.z)>.24: return "poudreuse"
	return "ouvert"

func _entoure(j: Joueur, r := 8.) -> int: # combien de copains tout près
	var n := 0
	for x: Joueur in partie.debout(): if x!=j and x.global_position.distance_to(j.global_position)<r: n+=1
	return n

func _empoigner_vivant(j: Joueur) -> bool:
	# Le geste dépend de la victime, de ceux qui l'entourent et de ce qu'il y a autour.
	if not j.vivant() or entree.piece!="" or partie.lieux.dedans(j.global_position)!="" or absf(j.global_position.y-global_position.y)>.9: return false
	if partie.pres_du_feu(j.global_position,7.) or partie.veille.caches.has(j.id) or not partie.vue(global_position+Vector3.UP*1.25,j.global_position+Vector3.UP): return false
	var h: RandomNumberGenerator = corps3d.hasard
	var amis := _entoure(j,14.)
	var seul := partie.joueurs.size()==1
	var manque: bool = partie.prises.manque.has(j.id)
	var choix := ""
	if j.vie<42.: choix="croque" if seul or amis==0 else "empoigne"
	elif amis>=2: choix="empoigne" if h.randf()<.75 else ""     # entouré : il jette et repart, pas le temps de finir
	elif amis==1: choix="arrache" if h.randf()<.42 and not manque else "empoigne"
	else: choix="arrache" if h.randf()<.38 and not manque else "empoigne" if h.randf()<.75 else ""
	if choix=="": return false
	frappe=3.4
	_lecon(1.4)
	return partie.prises.saisir(choix,j,_cote_du_jet(j))

func _cote_du_jet(j: Joueur) -> float:
	# Un arbre, une falaise, un copain : il jette là où ça fait le plus mal.
	var o := j.global_position
	var note := {1.:0.,-1.:0.}
	for s: float in [1.,-1.]:
		var d := -global_basis.x.normalized()*s
		for a in partie.troncs(o,6.):
			var v_ := Vector3(a.x-o.x,0.,a.y-o.z)
			if v_.length()>1. and v_.normalized().dot(d)>.9: note[s]+=2.2
		for x: Joueur in partie.debout():
			var v_ := x.global_position-o
			if x!=j and v_.length()<7. and v_.normalized().dot(d)>.85: note[s]+=3.
		var bas_ := partie.monde.sol(o.x,o.z)-partie.monde.sol(o.x+d.x*6.,o.z+d.z*6.)
		note[s]+=clampf(bas_*.5,-1.,3.)+corps3d.hasard.randf()*.8
	return 1. if note[1.]>note[-1.] else -1.

func _rafler(dt: float) -> void: # quelqu'un est à terre et personne ne veille sur lui : il l'emporte
	if not is_instance_valid(victime) or victime.terre<=0. or victime.mort or _entoure(victime,5.)>0 or t<=0.:
		passer("fuit",7.)
		return
	regard=victime.global_position
	var d := global_position.distance_to(victime.global_position)
	if d>1.5:
		vit=5.4 if d>7. else 2.4
		veut_leve=0. if d>4. else 1.
		aller(victime.global_position,dt,3.4)
	else:
		veut_leve=1.
		if leve>.7: partie.prises.saisir("traine",victime)

func _convoiter() -> bool:
	if partie.joueurs.size()<2: return false
	for j: Joueur in partie.joueurs.values():
		if j.terre>0. and not j.mort and not Grottes.dans(j.global_position) and partie.lieux.dedans(j.global_position)=="" and j.global_position.distance_to(global_position)<34. and _entoure(j,7.)==0:
			victime=j
			passer("rafle",16.)
			return true
	return false

func _diviser(c: Vector3) -> void:
	# Ils sont groupés : il appelle d'un côté avec une voix connue, et attend de l'autre que l'un d'eux y aille.
	var h: RandomNumberGenerator = corps3d.hasard
	var cote_ := 1. if h.randf()<.5 else -1.
	var ou := c+(c-global_position).normalized().rotated(Vector3.UP,1.3*cote_)*h.randf_range(20.,28.)
	ou.y=sol(ou.x,ou.z)+1.5
	partie.leurre(ou)
	approches=0
	if _choisir_tronc(c,global_position.distance_to(c),true): passer("cache",16.)
	else: passer("rode",22.)
	delai_enfoui=minf(delai_enfoui,8.)

func provoquer(j: Joueur) -> void: # une boule de neige en pleine tête
	if not j or etat in ["mort","prise","fenetre","dedans","grotte"]: return
	sens._prendre(j.global_position,"bruit",j.id)
	if etat in ["epie","cache","rode","cherche","guette","embuscade"] and hauteur<.01: passer("avertit",1.24)

# ---------- L'imprévu
'''),
('	for k in PLANS: total+=0. if k==plan else float(savoir[k])\n','''	var lieu_ := {bois={zigzag=1.7,revers=1.7,bond=.6},poudreuse={bond=2.2,zigzag=.8},maison={feinte=1.8,revers=1.5},ouvert={zigzag=1.5,bond=1.4,droit=.5},glace={droit=1.8,bond=.2,zigzag=.3}}
	var ici: Dictionary=lieu_[milieu(global_position)]
	var poids_ := {}
	for k in PLANS: poids_[k]=float(savoir[k])*float(ici.get(k,1.))
	for k in PLANS: total+=0. if k==plan else float(poids_[k])
'''),
('		x-=float(savoir[k])\n','		x-=float(poids_[k])\n'),
('''			elif etat=="guette" and sens.vision and t<=0.:
''','''			elif etat=="guette" and sens.vision and t<=0. and is_instance_valid(cible) and _entoure(cible)>=1 and corps3d.hasard.randf()<.62: _diviser(c)
			elif etat=="guette" and sens.vision and t<=0.:
'''),
('	if _flairer_le_fusil(dt): return\n','	if _flairer_le_fusil(dt): return\n	if etat in ["rode","cherche","guette","embuscade","avertit"] and hauteur<.01 and _convoiter(): return\n'),
('		if delai_enfoui<=0. and connu and d>9. and _s_enfouir(c): return\n','		if delai_enfoui-20.*partie.boules.gaiete<=0. and connu and d>9. and _s_enfouir(c): return\n'))
ed('scripts/partie.gd',('var prises := Prises.new()\n','var prises := Prises.new()\nvar separe := Separe.new()\nvar boules := Boules.new()\n'),
('	add_child(prises)\n','	add_child(prises)\n	separe.installer(self)\n	add_child(separe)\n	boules.installer(self)\n	add_child(boules)\n'),
('	ski.debut()\n	prises.vider()\n','	ski.debut()\n	prises.vider()\n	separe.vider()\n	separe.debut(hash(str(salon)))\n	boules.vider()\n'),
('	ski.vider()\n	prises.vider()\n','	ski.vider()\n	prises.vider()\n	separe.vider()\n	boules.vider()\n'),
('	prises.actualiser(dt)\n','	prises.actualiser(dt)\n	separe.actualiser(dt)\n	boules.actualiser(dt)\n'),
('	grottes.actions(j,aj)\n','	if not separe.actions(j,aj): grottes.actions(j,aj)\n'),
('	if prises.demander(k,a,j): return\n','	if prises.demander(k,a,j): return\n	if k == "creuser":\n		separe.creuser(int(a[0]) if a.size() else -1, j)\n		return\n	if k == "": return\n'),
('func cri(n: String, o: Vector3)','''func leurre(o: Vector3) -> void: # la voix d'un copain si on l'a déjà entendue, sinon un simple bruit
	if not interface.micro.leurrer(o): cri(["branche", "appel_bref"].pick_random(), o)
func cri(n: String, o: Vector3)'''))
ed('scripts/joueur.gd',('			KEY_R: armes.recharger()\n','			KEY_R: armes.recharger()\n			KEY_T: partie.boules.lancer(self)\n'))
ed('scripts/mouvement_exterieur.gd',('func inertie(h: Humain','func choc(d: Vector3) -> void: # il encaisse un petit coup\n	sursaut = 1.\n	elan_v += Vector2(-1.1 * absf(d.z), 1.3 * d.x)\nfunc inertie(h: Humain'))
t=open('../jeu/scripts/boules.gd',encoding='utf8').read().replace('x.alerter_de(o - (b.v as Vector3).normalized() * 6.)','x.signaler(o - (b.v as Vector3).normalized() * 6., true)'); open('../jeu/scripts/boules.gd','w',encoding='utf8',newline='\n').write(t)
# les trois signes à l'ocre, tracés au doigt
from PIL import Image,ImageDraw,ImageFilter
import numpy as np
r=np.random.default_rng(9); N=384
def trait(d,P,w=22):
    P=np.array(P,float); n=70; t=np.linspace(0,len(P)-1,n*(len(P)-1)); i=np.minimum(t.astype(int),len(P)-2); q=P[i]+(P[i+1]-P[i])*(t-i)[:,None]; q+=np.cumsum(r.normal(0,.5,q.shape),0)*.5
    for k,(x,y) in enumerate(q): e=w*(.75+.35*np.sin(k*.09+1)+.12*r.normal()); d.ellipse([x-e/2,y-e/2,x+e/2,y+e/2],fill=255)
def cercle(cx,cy,a,b,s=0,e=6.6): return [(cx+a*np.cos(s+u),cy+b*np.sin(s+u)) for u in np.linspace(0,e,26)]
for nom,L in {'ocre_oeil':[cercle(192,190,130,74),cercle(192,190,34,34),[(192,20),(192,92)],[(192,292),(192,360)]],'ocre_dents':[[(50,110),(110,290),(160,120),(210,300),(262,118),(330,285)],[(40,70),(340,62)]],'ocre_main':[[(192,330),(186,225)],[(186,225),(92,150)],[(186,225),(150,62)],[(188,222),(208,48)],[(190,225),(272,74)],[(192,236),(320,196)]]}.items():
    im=Image.new('L',(N,N)); d=ImageDraw.Draw(im); [trait(d,p,20 if nom!='ocre_main' else 30) for p in L]
    a=np.asarray(im.filter(ImageFilter.GaussianBlur(2)))/255.; g=np.asarray(Image.fromarray((r.random((96,96))*255).astype('u1')).resize((N,N),3))/255.; f=r.random((N,N)); a=a*np.clip(.35+1.1*g,0,1)*(.72+.28*f); c=np.full((N,N,4),255,'u1'); c[...,3]=(a*255).astype('u1'); Image.fromarray(c).save(f'../jeu/tex/{nom}.png')
