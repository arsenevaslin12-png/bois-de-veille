extends Node3D
## L'hôte arbitre chaque étape. N ne choisit que le fil à suivre sur sa propre carte.
const Carnet=preload("res://scripts/recit_carnet.gd")
const Decor=preload("res://scripts/recit_decor.gd")
const MEMOIRE:="user://frequentes-v1.dat"
const FILS:={garde="Ronde du jour",enquete="Signaler la procession",cable="Téléphérique",mine="Sortie par la mine",moteur="Motoneige",radio="Appeler les secours",pacte="Aider la procession",paix="Apaiser la bête",chasse="Arrêter la bête",degel="Attendre le dégel"}
const ISSUES:={mine="Le puits rejoint le versant sud.",moteur="Les phares débouchent sur la route du lac.",radio="Les secours ont vu la fumée.",pacte="Les porteurs vous ouvrent la passe.",degel="Le chasse-neige a franchi le col.",chasse="Ce soir, personne ne monte la garde."}
var p:Partie
var carnet:=Carnet.new()
var d:Dictionary:
	get: return carnet.d
var decor:Decor
var fil:="garde"
var _intervalle:=0.
var _sauver_vus:=false

func installer(partie:Partie)->void:
	p=partie
	name="Recit"
	_sauver_vus=not (p.arg.has("essai") or p.arg.has("film") or p.arg.has("reseau") or p.arg.has("vues"))

func _memoire()->Dictionary:
	if not _sauver_vus or not FileAccess.file_exists(MEMOIRE): return {}
	var f:=FileAccess.open(MEMOIRE,FileAccess.READ)
	if f and f.get_length()<16384:
		var precedent:Variant=f.get_var(false)
		if precedent is Dictionary: return precedent
	return {}

func _retenir()->void:
	if not _sauver_vus: return
	var f:=FileAccess.open(MEMOIRE,FileAccess.WRITE)
	if f: f.store_var(carnet.memoire,false)

func vider()->void:
	if decor:
		decor.liberer()
		decor.queue_free()
		decor=null
	carnet=Carnet.new()
	fil="garde"
	_intervalle=0.

func debut()->void:
	if not p.hote(): return
	carnet.creer(int(p.arg.get("graine",randi())),_memoire())
	_installer(true)
	_retenir()
	_envoyer(true)

func sauver()->Dictionary:
	return {etat=d.duplicate(true),hasard=carnet.rng.state,fil=fil,lu=carnet.memoire.duplicate(true)}

func charger(etat:Dictionary)->void:
	if not p.hote() or not etat.has("etat"): return
	carnet.d=etat.etat.duplicate(true)
	# Les toutes premières relèves de cette mission précèdent les réactions aux choix.
	if not d.has("suites"):
		var libres:Array=Decor.PAPIERS.keys().filter(func(lieu): return lieu not in d.indices and lieu!=d.lieu)
		d.merge({suites={},episode_final=false,ocres=false,variantes=libres,decision="",trace=false})
	carnet.rng.state=etat.hasard
	carnet.memoire=etat.lu.duplicate(true)
	fil=etat.get("fil","garde")
	_installer(false)
	_retenir()
	_envoyer(true,false)

func _installer(placer:bool)->void:
	if decor:
		decor.liberer()
		decor.queue_free()
	decor=Decor.new()
	add_child(decor)
	decor.installer(p,carnet)
	if placer:
		for i in 2:
			var piece:Dictionary=p.pieces[["fusible","courroie"][i]]
			piece.lieu=d.pieces[i]
			piece.noeud.global_position=p.lieux.vers(piece.lieu,Vector3(.45,.82,-2.95))
	if p.hote():
		p.secte.offre_aide=(Carnet.HISTOIRES[d.verite].clement or d.choix.has("aide")) and not d.choix.has("vol")
		p.secte.prochain="col" if d.verite in [1,3,5] else "meules"
		p.veille.incidents=0
		p.veille.ouverte=false

func _envoyer(nouveau:=false,placer:=true)->void:
	decor.maj(d)
	if p.en_ligne():
		var paquet:=d.duplicate(true)
		paquet.erase("episodes")
		_recevoir.rpc(paquet,nouveau,placer)

@rpc("authority","reliable")
func _recevoir(paquet:Dictionary,nouveau:bool,placer:bool)->void:
	if not p.en_jeu: return
	var matin:bool=not d.is_empty() and d.jour!=paquet.jour
	carnet.d=paquet
	if nouveau or not decor: _installer(placer)
	else: decor.maj(d)
	if matin: fil="garde"
	if d.etape==2 and fil=="garde": fil="enquete"

func suivant()->void:
	if d.is_empty() or p.fini: return
	var liste:=FILS.keys()
	fil=liste[(liste.find(fil)+1)%liste.size()]
	if fil=="garde" and d.etape==2: fil="enquete"
	p.interface.dire(FILS[fil]+"    ·    N pour changer",2.4)

func objectif()->Array:
	if d.is_empty() or not decor: return []
	var a:=etape(fil,p.moi)
	if a.is_empty(): return []
	var o:Vector3=a.o
	if a.site=="tour" and p.moi.global_position.y<p.veille.sites.tour.centre.y-2.:
		o=p.lieux.L.tour.porte
	elif a.site!="" and p.veille.sites.has(a.site) and p.lieux.dedans(p.moi.global_position)!=a.site:
		var entree:Vector3=p.lieux.L[a.site].porte
		if entree.distance_to(p.moi.global_position)>6.: o=entree
	return [a.but,o]

func _point(id:String,nom:String,action:String,but:String,site:="",duree:=1.4)->Dictionary:
	return {id=id,o=decor.points[nom],tx=action,but=but,site=site,duree=duree}

func _veille_de(id:String,site:String,but:String)->Dictionary:
	return {id="",o=p.veille.sites[site].points[id],tx="",but=but,site=site,duree=0.}

func _rechange()->Dictionary:
	return _point("outils","cache","Ouvrir la malle de secours","Malle de dépannage "+Carnet.LIEUX[d.cache],d.cache)

func _piste()->Dictionary:
	for i in 3:
		var id:="indice%d"%i
		if not d.fait.has(id):
			var lieu:String=d.indices[i]
			return _point(id,id,"Lire le feuillet","Feuillet "+Carnet.LIEUX[lieu],lieu,.42)
	return {}

func _geste()->String:
	var texte:String=Carnet.HISTOIRES[d.verite].geste
	return texte.left(1).to_upper()+texte.substr(1)

func _emettre()->Dictionary:
	if not d.fait.has("outils"): return _rechange()
	if not p.veille._alimente(): return _veille_de("generateur","poste","Relance le groupe au poste")
	if not d.fait.has("radio"): return _point("radio","radio","Ressouder le contact","Répare l’émetteur de la tour","tour",2.8)
	return {}

func _garde(j:Joueur)->Dictionary:
	var ou:String=Carnet.LIEUX[d.terrain]
	var suite:bool=d.etape==1
	if d.etape==2: return {}
	match d.garde:
		"pièges":
			return _point("ronde","terrain","Détendre le collet","Relève le piège "+ou)
		"ligne":
			return _point("ronde","ligne","Raccorder la ligne","Répare la ligne au relais","relais",2.5)
		"harde":
			var distance:=INF
			var cible:Vector3=p.lieux.L.col.porte
			var nombre:=0
			for b in p.betes:
				if b.espece!="cerf" or b.mort: continue
				var portee:=j.global_position.distance_squared_to(b.global_position)
				if portee<distance:
					distance=portee
					cible=b.global_position
				nombre+=1
			if nombre==0: return _point("ronde","temoignage","Consigner les pertes","Signale la harde disparue","poste")
			return {id="ronde",o=cible,tx="Relever les cerfs en vue",but="Compte la harde à vue",site="",duree=.85,portee=72.}
		"sentier":
			return _point("ronde","terrain","Scier les branches","Dégage le sentier "+ou,"",2.7)
		"secours":
			return _point("ronde","terrain","Donner la couverture","Cherche le marcheur "+ou,"",2.1)
		"réserve":
			if not suite: return _point("depart_ronde","comptoir","Prendre les vivres","Vivres au comptoir de la station","station")
			return _point("ronde","reserve","Ranger les vivres","Ravitaille le relais","relais")
		"braises":
			return _point("ronde","terrain","Étouffer sous la neige","Départ de feu "+ou,"",2.5)
		"colis":
			if not suite: return _point("depart_ronde","recueil","Prendre le courrier","Courrier sur la table du poste","poste")
			return _point("ronde","terrain","Glisser le courrier","Livre le colis "+ou)
	return {}

func etape(chemin:String,j:Joueur)->Dictionary:
	if not decor: return {}
	var f:Dictionary=d.fait
	match chemin:
		"garde": return _garde(j)
		"enquete","paix":
			var piece:=_piste()
			if not piece.is_empty(): return piece
			if chemin=="enquete":
				var emetteur:=_emettre()
				if not emetteur.is_empty(): return emetteur
				return _point("enquete","radio","Transmettre les trois preuves","Dénonce le mensonge à la tour","tour",3.)
			if p.wendigo.etat=="mort": return _point("chasse","temoignage","Clore le dossier","Retourne au poste","poste",2.)
			if not f.has("souvenir"):
				return _point("souvenir","voeu","Prendre le dépôt","Objet trouvé à la chapelle","chapelle")
			return _point("paix","offrande",_geste(),"Rejoins le foyer des porteurs","",3.1)
		"mine":
			if not f.has("outils"): return _rechange()
			if not f.has("deblayer"): return _point("deblayer","puits","Dégager la trappe","Dégage le fond de la mine","galerie",3.4)
			return _point("mine","puits","Descendre dans la galerie","Descends par le puits","galerie",2.6)
		"moteur":
			if not f.has("essence"): return _point("essence","essence","Remplir le bidon","Pompe gauche de la station")
			if not f.has("outils"): return _rechange()
			if not f.has("reparer"): return _point("reparer","moteur","Changer la bougie","Répare la motoneige à la station","",3.1)
			return _point("moteur","depart","Faire le plein et partir","Démarre la motoneige","",2.6)
		"radio":
			if not f.has("appel"):
				var emetteur:=_emettre()
				if not emetteur.is_empty(): return emetteur
				return _point("appel","radio","Transmettre la position","Appelle les secours à la tour","tour",2.)
			if not f.has("signal"): return _point("signal","signal","Allumer le feu de détresse","Fais un feu devant la gare","",2.6)
			if not f.has("retour"): return _point("retour","brasier","Faire fumer le deuxième feu","Second feu au bivouac","",2.1)
			return _point("radio_fin","signal","Guider les secours","Rejoins les secours à la gare","",2.)
		"pacte":
			if not f.has("soin"): return _point("soin","comptoir","Prendre les pansements","Trousse à la station","station")
			if not d.choix.has("aide"): return _point("aide","aide","Laisser les pansements","Aide le blessé dans la clairière","",2.4)
			if d.choix.has("vol") and not f.has("rendu"): return _point("rendu","offrande","Rendre l’offrande","Répare ton vol au foyer")
			return _point("pacte","voeu","Suivre les porteurs","Rejoins-les à la chapelle","chapelle",2.3)
		"chasse":
			if p.wendigo.etat=="mort": return _point("chasse","temoignage","Clore le dossier","Consigne la mort au poste","poste",2.)
			if p.fusil_libre: return {id="",o=p.lieux.vers("meules",Vector3(-4.,1.,-4.55)),but="Fusil au refuge",site="meules"}
			return {id="",o=p.lieux.L.camp.porte,but="Chasse la bête de nuit",site=""}
		"degel":
			if d.jour<4: return {id="",o=p.lieux.L.meules.porte,site="meules",but="Tiens encore %d nuit%s"%[4-d.jour,"s" if d.jour<3 else ""]}
			return _point("degel","decouverte","Passer le col à pied","Route dégagée au col","",2.8)
	return {}

func _visible(j:Joueur,cible:Vector3)->bool:
	var yeux:=j.global_position+Vector3.UP*1.52
	var direction:=yeux.direction_to(cible+Vector3.UP*.94)
	var regard:=j.global_basis*Basis(Vector3.RIGHT,j.pitch)*Vector3.FORWARD
	return yeux.distance_squared_to(cible)<72.*72. and regard.dot(direction)>.72 and p.vue(yeux,cible+Vector3.UP*.94)

func _valide(j:Joueur,a:Dictionary)->bool:
	if a.is_empty() or a.id=="": return false
	if a.has("portee"): return _visible(j,a.o)
	if a.site!="" and p.lieux.dedans(j.global_position)!=a.site: return false
	var ecart:Vector3=a.o-j.global_position
	return absf(ecart.y)<2.4 and Vector2(ecart.x,ecart.z).length()<2.12

func _vol()->Dictionary:
	return {id="vol",o=p.secte.depot.global_position,tx="Voler l’offrande",site="",duree=1.6}

func actions(j:Joueur,aj:Callable)->void:
	if not decor or d.is_empty() or p.fini: return
	var a:=etape(fil,j)
	if _valide(j,a):
		aj.call(a.o if not a.has("portee") else j.global_position,1.87,a.tx,"recit",[fil,a.id],a.duree)
	# Les papiers et le vol se découvrent aussi sans suivre le fil correspondant.
	for i in 3:
		var k:="indice%d"%i
		if k==a.get("id","") or j.global_position.distance_squared_to(decor.points[k])>4.5: continue
		if p.lieux.dedans(j.global_position)==d.indices[i]:
			aj.call(decor.points[k],1.46,"Relire le feuillet" if d.fait.has(k) else "Lire le feuillet","recit",["papier",k],.42)
	if not d.choix.has("vol") and not d.fait.has("rendu") and p.secte.depot.visible:
		var vol:=_vol()
		aj.call(vol.o,1.47,vol.tx,"recit",["vol","vol"],vol.duree)

func demander(req:Array,j:Joueur)->void:
	if not p.hote() or not decor or p.fini or not j.vivant() or req.size()!=2 or not req[0] is String or not req[1] is String: return
	var id:String=req[1]
	var a:Dictionary
	if req[0]=="vol" and not d.choix.has("vol") and not d.fait.has("rendu"): a=_vol()
	elif req[0]=="papier" and id in ["indice0","indice1","indice2"]: a=_point(id,id,"","",d.indices[int(id.right(1))])
	elif FILS.has(req[0]): a=etape(req[0],j)
	if not _valide(j,a) or a.id!=id: return
	var message:=""
	var effet:=""
	var issue:=""
	match id:
		"indice0","indice1","indice2":
			var i:=int(id.right(1))
			if j.local: _lire(i)
			else: _lire.rpc_id(j.id,i)
		"outils": message="Fer, bougie et petit pied-de-biche."
		"vol":
			carnet.choisir("vol")
			p.secte.offre_aide=false
			p.secte._alerter(0,j.global_position)
			p.donner(j,{viande=1})
		"rendu":
			if j.viande<=0:
				p.veille._message(j,"Rapporte de la viande crue.")
				return
			p.donner(j,{appat=1})
			d.choix.erase("vol")
			p.secte.offre_aide=true
			message="Le panier est plein."
		"soin": message="Une bande propre."
		"aide":
			carnet.choisir("aide")
			p.secte.offre_aide=true
			p.secte._deposer(false,false)
			message="« J’ai déplacé le papier. Regarde "+Carnet.LIEUX[d.indices[2]]+". »" if not d.fait.has("indice2") else "« À la chapelle, avant le départ. »"
		"essence": message="De quoi descendre."
		"reparer": effet="pompe"
		"deblayer": effet="bois"
		"radio":
			p.veille._diffuser("tour","radio",j.id)
			message="Émission rétablie."
		"appel": message="« Deux feux. On attend vos deux feux. »"
		"signal","retour":
			effet="feu"
			if id=="retour": p.lieux.L.camp.foyer.feu=450.
		"souvenir": message=_geste()+"."
		"depart_ronde":
			d.etape=1
			message="Paquet ficelé."
		"ronde":
			if d.garde=="harde" and a.has("portee"):
				var vus:=0
				for b in p.betes:
					if b.espece=="cerf" and not b.mort and _visible(j,b.global_position): vus+=1
				if vus<1: return
				message="%d en vue. Relevé transmis."%vus
			elif d.garde=="ligne":
				p.veille._diffuser("relais","relais",j.id)
				message="Ligne rétablie."
			elif d.garde=="secours": message="« Je vois le sentier, merci. »"
			else: message="Ronde terminée. N pour changer de cap."
			d.etape=2
			d.choix.rondes=int(d.choix.get("rondes",0))+1
			if fil=="garde": fil="enquete"
			p.donner(j,{fleches=2})
		"enquete":
			issue="enquete"
		"paix":
			issue="paix"
			if p.wendigo.etat!="mort":
				p.wendigo.calme=86400.
				if p.wendigo.visible: p.wendigo.passer("fuit",14.)
			p.secte._deposer(false,false)
		"radio_fin": issue="radio"
		"mine","degel","pacte","chasse","moteur": issue=id
	if id not in ["depart_ronde","ronde","vol"]: d.fait[id]=true
	if id.begins_with("indice") and d.fait.has("indice0") and d.fait.has("indice1") and d.fait.has("indice2"):
		d.delai=minf(d.delai,7.)
	if issue=="moteur" and ResourceLoader.exists("res://sons/motoneige_demarrage.mp3"): effet="motoneige_demarrage"
	if effet!="": p.rpc_tous("_son",[effet,a.o,-4.])
	if message!="": p.veille._message(j,message)
	d.fin=issue
	_envoyer()
	if issue!="":
		var texte:String=ISSUES.get(issue,"")
		if issue=="paix": texte=Carnet.HISTOIRES[d.verite].reponse
		if issue=="enquete": texte="Le rapport de %s est démenti. Une équipe cherche %s."%[d.temoin,d.personne]
		p.rpc_tous("_fin",[true,texte])

@rpc("authority","reliable")
func _lire(i:int)->void:
	p.secte._papier.ouvrir(carnet.billet(i))

@rpc("authority","call_local","reliable")
func _traces(genre:String,ou:Vector3,angle:float)->void:
	# La branche de droite n'apparaît qu'à mi-chemin de la trace unique.
	if not p.en_jeu: return
	for i in 12:
		var offset:=Vector3(.09*(-1. if i%2 else 1.),0.,-i*.42)
		if genre=="cordee" and i>5:
			offset.x+=.24*(i-5)
			var autre:=Vector3(-offset.x,0.,offset.z)
			p.pistes.indice("loup",ou+autre.rotated(Vector3.UP,angle),angle+.46)
		p.pistes.indice("cerf" if genre=="fil" else "loup",ou+offset.rotated(Vector3.UP,angle),angle)
	if genre=="fil": p.pistes.indice("sang",ou,angle)
	if genre=="poils": p.pistes.indice("poils",ou,angle)

func _serie(origine:Vector3,nom:String,pauses:Array)->void:
	var depart:=decor
	for attente in pauses:
		if attente>0.: await get_tree().create_timer(attente).timeout
		if not is_instance_valid(depart) or depart!=decor or not p.en_jeu or p.fini: return
		p.rpc_tous("_son",[nom,origine,-5.])

func _scene(effet:String,j:Joueur)->void:
	var ou:=j.global_position+j.global_basis.z*8.
	ou=decor.sol(ou)+Vector3.UP
	match effet:
		"cle":
			p.secte._deposer(false,true)
			p.secte.offre_aide=true
			if not p.veille.fait.has("cles"): p.veille._diffuser("poste","cles",j.id)
			p.veille._message(j,"Une clé dans la bande roulée. Le tiroir du poste.")
		"panier":
			p.secte._deposer(true,true)
			p.secte._alerter(0,p.secte.cible)
			p.wendigo.calme=0.
			p.cri("loup",p.secte.cible)
		"meute":
			p.vivants.ajouter(ou)
			p.cri("loup",ou)
		"verrou":
			p.secte._deposer(true,false)
			p.secte.prochain="col"
			p.wendigo.calme=0.
		"coups":
			_serie(ou,"bois",[0.,.32,1.12])
			_troisieme_coup(ou)
		"frequence":
			_serie(ou,"talkie",[0.,2.2])
			if p.veille.fait.has("radio"): p.veille._message(j,"La diode du poste est éteinte.")
		"lampe":
			p.veille.vu=false
			p.veille.incidents=1
			_serie(ou,"bois",[0.,.47,.47,.47,.47,.47,.47])
		"cordee","fil","laisse","poils":
			var pas:=j.global_position-j.global_basis.z*2.35
			var site:=p.lieux.dedans(j.global_position)
			if site!="" and p.lieux.L.has(site): pas=p.lieux.L[site].porte
			if p.en_ligne(): _traces.rpc(effet,pas,j.rotation.y+PI)
			else: _traces(effet,pas,j.rotation.y+PI)
			if effet=="laisse":
				_serie(ou,"loup",[0.])
				p.veille._message(j,"Une médaille au bout de la piste. "+d.personne+".")
		"corneille": p.cri("corneille",ou+Vector3.UP*5.)
		"pic": _serie(ou,"bois",[0.,.13,.14,.12])
		"loups": p.cri("loup",ou)
		"chant":
			if p.secte.phase!=0 and p.secte.chants<3:
				p.secte._entonner()
				if p.en_ligne(): p.secte._entonner.rpc()
		"veille":
			p.veille.incidents=0
			p.wendigo.calme=maxf(p.wendigo.calme,73.)
		"empreintes":
			p.veille._pas()
			if p.en_ligne(): p.veille._pas.rpc()
		"seuil":
			for k in ["cabane","station","poste"]:
				var site:Dictionary=p.veille.sites[k]
				if not site.ouvert and not p.voit_joueur(site.points.porte) and p.debout().all(func(q): return q.global_position.distance_to(site.points.porte)>8.):
					p.veille._diffuser(k,"porte",0)
					break
		"lanterne":
			p.veille.vu=false
			p.veille.incidents=1
		"veilleur":
			p.secte.offre_aide=not d.choix.has("vol")
			p.secte._alerter(0,p.secte.cible)
		"offrande": p.secte._deposer(p.secte.marque,true)
		"passage":
			p.secte._deposer(false,true)
			p.secte.offre_aide=true
		"marque": p.secte._deposer(true,true)
		"poursuite":
			p.wendigo.calme=0.
			p.bruit(ou,80.)
			p.cri("wapiti",ou)
		"rabattage","harde":
			var proche:Bete
			for b in p.betes:
				if b.espece=="cerf" and not b.mort and (not proche or b.global_position.distance_squared_to(ou)<proche.global_position.distance_squared_to(ou)): proche=b
			if proche:
				p.cri("brame",proche.global_position)
				if effet=="rabattage": proche.signaler(proche.global_position+ou.direction_to(proche.global_position)*7.,true)
		"retrait","trouee","bivouac":
			p.wendigo.calme=maxf(p.wendigo.calme,65.)
			p.veille.incidents=0
			if p.veille.phare.visible: p.veille._annoncer(Vector3.ZERO)
			if effet=="retrait" and p.wendigo.visible and p.wendigo.etat not in ["frappe","charge","mort"]: p.wendigo.passer("fuit",12.)
			if effet=="bivouac" and d.choix.has("aide"): p.lieux.L.camp.foyer.feu=maxf(120.,p.lieux.L.camp.foyer.feu)
		"eboulis": p.rpc_tous("_son",["eboulement",ou,1.])
		"appel": p.rpc_tous("_son",["branche",ou,-3.])
		"bois": p.rpc_tous("_son",["voix_hache",ou,-8.])

func _troisieme_coup(ou:Vector3)->void:
	var depart:=decor
	await get_tree().create_timer(1.44).timeout
	if is_instance_valid(depart) and depart==decor and p.en_jeu and not p.fini:
		if p.en_ligne(): _resonance.rpc(ou)
		else: _resonance(ou)

@rpc("authority","call_local","reliable")
func _resonance(ou:Vector3)->void:
	Sons.jouer("branche",ou,-5.,.8,28.)

func actualiser(dt:float)->void:
	if not decor or d.is_empty() or p.fini: return
	decor.actualiser(dt)
	if not p.hote(): return
	if p.jour!=d.jour:
		carnet.matin(p.jour)
		fil="garde"
		_envoyer()
		_retenir()
	_intervalle+=dt
	if _intervalle<1.: return
	var pas:=_intervalle
	_intervalle=0.
	var debout:=p.debout()
	if debout.is_empty(): return
	var seul:Joueur=debout[0]
	var distance:=-1.
	var interieur:=false
	var dehors:=false
	for j in debout:
		var voisin:=90.
		for autre in debout:
			if autre!=j: voisin=minf(voisin,j.global_position.distance_to(autre.global_position))
		if voisin>distance:
			distance=voisin
			seul=j
		if p.lieux.dedans(j.global_position)=="": dehors=true
		else: interieur=true
	var nuit:=p.ciel.nuit()>.53
	d.hors=d.hors+pas if nuit and interieur and dehors and distance>23. else 0.
	if d.hors>38. and not d.choix.has("abandon"):
		carnet.choisir("abandon")
		p.secte.prochain="col"
		p.wendigo.calme=minf(p.wendigo.calme,6.)
		_envoyer()
	if not d.choix.has("chasse"):
		var prises:=0
		for b in p.betes:
			if b.mort and b.vide and b.espece!="loup": prises+=1
		if prises>=3:
			carnet.choisir("chasse")
			p.wendigo.calme=minf(p.wendigo.calme,9.)
			_envoyer()
	d.delai-=pas
	if d.delai>0.: return
	var menace:bool=p.silence or p.wendigo.etat in ["charge","frappe","avertit"]
	var abri:=p.lieux.dedans(seul.global_position)!=""
	d.ocres=p.secte.marque
	var scene:=carnet.decider(clampf(distance/65.,0.,1.),nuit,menace,abri)
	_scene(scene.effet,seul)
	_retenir()
