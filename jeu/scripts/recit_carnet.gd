extends RefCounted
## Le tirage du registre et les décisions du meneur ne dépendent pas de la cadence des images.
## Aucun nom de joueur, emplacement de sauvegarde ou contenu vocal dans la mémoire des parties.
const ACTEURS := ["Jo","Sol","Dom","Camille","Alix","Charlie","Lou","Claude","Noa","Mika","Sacha","Dany"]
const LIEUX := {poste="au poste",chapelle="à la chapelle",station="à la station",cabane="à la cabane",galerie="dans la mine",tour="à la tour",col="au col",hangar="au hangar",scierie="à la scierie",abandon="à la maison haute",camp="au bivouac",meules="au refuge",relais="au relais",gare="à la gare",repaire="dans la clairière"}
const HISTOIRES := [
	# Objet, raison de la procession, sort de la personne portée disparue, mensonge.
	{bete="le garde de l’hiver précédent",secte="ramener le garde",disparu="le garde",mensonge="départ en car",
		preuve=["{x} a laissé ses bottes {l}.\nLe car n’est pas passé le {d}.","Billet de {x}, le {d}.\n{y} vient de le signer.","Deux coups, puis un long.\n{x} frappait comme ça, avant."],
		geste="frapper trois coups",reponse="Les trois coups s’éloignent.",scene="seuil",echo="coups",clement=true},
	{bete="une vieille biche prise au câble",secte="effacer les traces du braconnage",disparu="le poseur de collets",mensonge="mort du dernier animal",
		preuve=["{d}. Collet de {x}, {l}.\nIl manque toute la boucle.","{y} a vendu la peau, paraît-il.\nQui a vu le cuir ?","Le fil de cuivre autour du cou.\nC’est la biche de tête."],
		geste="couper le collet",reponse="Le câble reste dans la mousse.",scene="harde",echo="fil",clement=false},
	{bete="la voix échappée du relais",secte="nourrir une voix pour retrouver les égarés",disparu="la voix du standard",mensonge="silence de la fréquence",
		preuve=["{d}. Dernier appel de {x}.\nOn captait même {l}.","{y} dit que le poste est muet.\nJ’ai retiré ses piles. Il parlait.","{x} bute sur mon prénom.\nCette fois ça vient du bois."],
		geste="éteindre le poste",reponse="La fréquence est libre.",scene="appel",echo="frequence",clement=true},
	{bete="le chien de l’équipe de secours",secte="retenir le chien loin des routes",disparu="le maître-chien",mensonge="retour du maître",
		preuve=["{d}. {x} cherche son chien.\nJ’ai trouvé la laisse {l}.","{y} jure avoir ramené {x}.\nLe lit est encore fait.","La médaille du chien pend\nentre les bois de la bête."],
		geste="rendre le collier",reponse="La médaille tinte une dernière fois.",scene="empreintes",echo="laisse",clement=true},
	{bete="le veilleur enseveli dans la galerie",secte="tenir le puits fermé",disparu="le dernier artificier",mensonge="galerie évacuée",
		preuve=["{x} a repris sa lampe {l}.\nL’explosion date du {d}.","Tout le monde dehors, écrit {y}.\nAlors, la lampe 7 ?","Sept, gravé sur sa corne.\nIl tape encore contre les étais."],
		geste="rendre la lampe",reponse="La galerie cesse de cogner.",scene="eboulis",echo="lampe",clement=false},
	{bete="deux silhouettes qui n’ont qu’une piste",secte="séparer les deux éclaireurs",disparu="la seconde cordée",mensonge="une seule personne au départ",
		preuve=["{d}. {x} prend deux piolets.\nDeux bols sales {l}.","Une seule place, note {y}.\nJ’ai payé pour deux.","Elle tourne une tête, puis l’autre.\nUne seule ligne de pas."],
		geste="dénouer la corde",reponse="Deux pistes quittent la combe.",scene="lanterne",echo="cordee",clement=false}
]
const GARDES := ["pièges","ligne","harde","sentier","secours","réserve","braises","colis"]
const SCENES := {calme=["clairiere","harde","bois","corneille","pic"],detail=["empreintes","appel","lanterne","eboulis","seuil","poils"],rencontre=["veilleur","offrande","passage","chant"],danger=["poursuite","marque","rabattage","loups"],repit=["trouee","bivouac","retrait","veille"]}
const SUITES := {aide="cle",vol="panier",chasse="meute",abandon="verrou"}
var rng := RandomNumberGenerator.new()
var d := {}
var memoire := {}

func _melange(source:Array)->Array:
	var reste:=source.duplicate()
	var resultat:=[]
	while not reste.is_empty():
		resultat.append(reste.pop_at(rng.randi_range(0,reste.size()-1)))
	return resultat

func _choisir(liste:Array,eviter:Array)->Variant:
	for k in _melange(liste):
		if k not in eviter: return k
	return liste[rng.randi_range(0,liste.size()-1)]

func retenir(cle:String,valeur:Variant,n:int)->void:
	var liste:Array=memoire.get(cle,[])
	liste.erase(valeur)
	liste.push_front(valeur)
	memoire[cle]=liste.slice(0,n)

func creer(graine:int,deja_vu:Dictionary)->void:
	memoire=deja_vu.duplicate(true)
	rng.seed=graine
	var verite:int=_choisir(range(HISTOIRES.size()),memoire.get("verites",[]))
	var personne:String=_choisir(ACTEURS,memoire.get("gens",[]))
	var temoin:String=_choisir(ACTEURS,[personne])
	var lieux:=_melange(["poste","station","chapelle","tour","galerie","cabane"])
	var pieces:=_melange(["scierie","col","abandon"])
	if pieces[0]==memoire.get("piece",""): pieces.push_back(pieces.pop_front())
	if lieux[0]==memoire.get("indice",""): lieux.push_back(lieux.pop_front())
	var cache:String=_choisir(["cabane","poste","relais","hangar"],memoire.get("caches",[]))
	var taches:=_melange(GARDES)
	if taches[0] in memoire.get("gardes",[]): taches.push_front(_choisir(GARDES,memoire.gardes))
	# Conserver un exemplaire de chaque tâche et ne la remettre en jeu qu'après les huit.
	var ordre:=[]
	for k in taches:
		if k not in ordre: ordre.append(k)
	d={graine=graine,verite=verite,personne=personne,temoin=temoin,date="%d décembre"%rng.randi_range(1,21),
		lieu=lieux[3],indices=lieux.slice(0,3),pieces=pieces.slice(0,2),cache=cache,ordre=ordre,
		jour=-1,garde="",etape=0,terrain="",precedente="",tour=0,tension=.08,choix={},fait={},episodes=[],fin="",delai=52.,hors=0.,
		suites={},episode_final=false,ocres=false,variantes=lieux.slice(4),decision="",trace=false}
	retenir("verites",verite,4)
	retenir("gens",personne,5)
	retenir("caches",cache,2)
	memoire.piece=pieces[0]
	memoire.indice=lieux[0]
	matin(0)

func matin(jour:int)->void:
	if d.jour==jour: return
	if jour>0 and jour%GARDES.size()==0:
		var derniere:String=d.garde
		d.ordre=_melange(GARDES)
		if d.ordre[0]==derniere: d.ordre.push_back(d.ordre.pop_front())
	d.jour=jour
	d.garde=d.ordre[posmod(jour,GARDES.size())]
	d.etape=0
	d.terrain=_choisir(["col","scierie","abandon","cabane","camp","hangar"],[d.terrain])
	retenir("gardes",d.garde,3)

func billet(i:int)->String:
	var texte:String=HISTOIRES[d.verite].preuve[i]
	# Si le dernier feuillet a changé de main, le témoignage aussi.
	if i==2 and d.decision!="":
		match d.decision:
			"aide":
				texte=["Merci pour ma main. C’est {x}.\nDeux coups, puis un long.","On cache le collet de la biche.\nSon câble lui serre le cou.","On nourrit la voix de {x}.\nElle guide les perdus.","On tient le chien loin des cars.\nJ’ai reconnu sa médaille.","J’ai scellé le puits moi-même.\nSa lampe 7 pend à sa corne.","J’ai assuré les deux, ce jour-là.\nIls n’ont plus qu’une piste."][d.verite]
			"vol":
				texte=["On a laissé {x} à la porte.\nDeux coups, puis un long.","Le câble est dans ton panier.\nIl manque le bout pris au cou.","On a coupé l’antenne hier.\n{x} appelle encore.","Les loups ont pris la viande.\nCe qui reste porte le collier de {x}.","Ton panier venait du puits 7.\nLa lampe est encore chaude.","Une ration pour chacun.\nDeux bouches, une seule piste."][d.verite]
			"chasse":
				texte=["{x} a compté tes coups de feu.\nDeux coups brefs, un long.","Même fil autour de ton cerf.\n{y} n’a jamais eu sa peau.","{x} a compté tes tirs à la radio.\nPuis sifflé deux fois. Sans piles.","Le chien suit tes carcasses.\nLa médaille est dans ses bois.","Chaque détonation le réveille.\nL’homme du puits 7 répond.","Deux ombres sur ta dernière prise.\nUne seule paire de traces."][d.verite]
			"abandon": texte="Dehors, il a vu la bête.\n"+texte.split("\n")[-1]
	return texte.format({x=d.personne,y=d.temoin,d=d.date,l=LIEUX[d.lieu]})

func choisir(action:String)->void:
	if d.choix.has(action) or not SUITES.has(action): return
	d.choix[action]=true
	if not d.fait.has("indice2"):
		d.decision=action
		d.indices[2]=d.variantes[0 if action in ["aide","chasse"] else 1]
	d.delai=minf(d.delai,18.)

func decider(isole:float,nuit:bool,menace:bool,abri:bool)->Dictionary:
	# Le poids des choix persiste. Un incident physique interrompt la montée de tension.
	var c:Dictionary=d.choix
	var dette:=.22*int(c.has("vol"))+.16*int(c.has("chasse"))+.25*int(c.has("abandon"))-.22*int(c.has("aide"))
	var cible:=clampf(.23+isole*.24+.21*int(nuit)+dette-.18*int(abri),.06,1.)
	var precedent:String=d.precedente
	var etape:="calme"
	if d.tour==0: etape="calme"
	elif menace or precedent=="danger" or d.tension>.88: etape="repit"
	elif precedent=="repit": etape="calme" if cible<.53 else "detail"
	elif precedent=="calme":
		etape="rencontre" if d.verite in [1,3,5] and d.tour==1 else "detail"
	elif precedent=="detail":
		etape="danger" if cible>.67 and d.tension>.43 else "rencontre"
	elif precedent=="rencontre": etape="danger" if d.tension>.42 or cible>.52 else "repit"
	var variante:=""
	# Une dette entraîne une seule scène spécifique. La preuve finale est entendue ou vue
	# à la première accalmie nocturne après la lecture, même si les indices arrivent dans le désordre.
	var recul:bool=menace or precedent=="danger"
	if not recul and d.tour>0:
		for action in SUITES:
			if not c.has(action) or d.suites.has(action): continue
			d.suites[action]=true
			variante=SUITES[action]
			etape="rencontre" if action=="aide" else "danger"
			break
	if variante=="" and nuit and not recul and not d.episode_final and d.fait.has("indice0") and d.fait.has("indice1") and d.fait.has("indice2"):
		d.episode_final=true
		variante=HISTOIRES[d.verite].echo
		etape="detail"
	if variante=="" and etape=="detail" and not d.trace:
		d.trace=true
		variante=HISTOIRES[d.verite].scene
	if variante=="":
		var r:Array=SCENES[etape].duplicate()
		if d.ocres: r.erase("marque")
		if c.has("vol"): r.erase("offrande"); r.erase("passage")
		if not nuit: r.erase("chant"); r.erase("lanterne")
		if c.has("chasse"): r.erase("rabattage")
		# Éviter les motifs de la partie en cours. Si toute la famille a été vue,
		# choisir le plus ancien plutôt que tirer une seconde fois la même scène.
		var deja:Array=d.episodes.map(func(e): return e.effet)
		var libres:=r.filter(func(v): return v not in deja)
		if libres.is_empty():
			r.sort_custom(func(a,b): return deja.rfind(a)<deja.rfind(b))
			variante=r[0]
		else: variante=_choisir(libres,memoire.get("vus",[]))
	if variante in ["marque","panier"]: d.ocres=true
	if variante in ["cle","passage"]: d.ocres=false
	d.tension=clampf(lerpf(d.tension,cible,.38)+float({calme=-.05,detail=.12,rencontre=.14,danger=.34,repit=-.42}[etape]),.02,1.)
	d.precedente=etape
	d.tour+=1
	d.delai=rng.randf_range(42.,86.)+(28. if etape=="repit" else 0.)+(52. if d.episode_final and variante==HISTOIRES[d.verite].echo else 0.)
	var scene:={phase=etape,effet=variante,jour=d.jour,tension=snappedf(d.tension,.01)}
	d.episodes.append(scene)
	if d.episodes.size()>32: d.episodes.pop_front()
	retenir("vus",variante,7)
	return scene
