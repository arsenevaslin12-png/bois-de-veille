extends RefCounted
## Cent registres avec la mémoire du précédent. Le graphe rejoint les seuils et une capsule
## libre doit accéder aux objets par les vraies propositions d'action du jeu.
const Banc=preload("res://outils/fins.gd")
const Carnet=preload("res://scripts/recit_carnet.gd")
var banc:=Banc.new()
var acces:={}
var essais:={}
var causes:={}
var verites:={}
var gardes:={}
var passages:={}
var routeurs:=[]
var journal:=PackedStringArray()
var rondes:={}
const EFFETS:={
	clairiere="La clairière reste silencieuse.",harde="Un cerf brame sur le versant.",bois="Quelques coups de hache.",
	empreintes="Des traces font le tour du refuge.",appel="Un sifflet derrière moi.",lanterne="Une lampe entre les sapins.",
	eboulis="Ça craque sur le talus.",seuil="Une porte s’est ouverte.",veilleur="Les guetteurs se passent le mot.",
	offrande="Le panier a changé de place.",passage="Les porteurs ont laissé la voie libre.",marque="De l’ocre au seuil.",
	poursuite="Un cri derrière moi.",rabattage="La harde se disperse.",trouee="Le sous-bois reste calme.",
	bivouac="Un répit au bivouac.",retrait="La piste s’éloigne.",veille="Plus rien dans le faisceau.",
	pic="Quatre petits coups secs dans le bois.",corneille="Une corneille au-dessus de moi.",chant="Les porteurs chantent.",
	poils="Des poils sur la piste.",loups="Un loup répond.",cle="Une clé du poste dans la bande roulée. La porte est propre.",
	panier="Le panier est vide. Un loup hurle près de ma porte marquée.",meute="De la viande dans mon dos. J’entends la meute.",
	verrou="Le perron est marqué. La bête est sortie du répit.",coups="Toc, toc. Le troisième coup résonne longtemps.",
	frequence="Un sifflement dans les arbres, puis le même à deux secondes d’écart.",
	lampe="Une lumière, puis sept coups sur le bois.",cordee="La piste se sépare brusquement en deux.",
	fil="Des sabots et un peu de sang au seuil.",laisse="Un hurlement. Au bout de la piste, la médaille du chien."}

func _compter(table:Dictionary,cle:String)->void:
	table[cle]=int(table.get(cle,0))+1

func _route(site:String)->bool:
	if acces.has(site): return acces[site]
	var p:=banc.p
	var nav=p.monde.detour
	var o:Vector3=p.lieux.L.meules.porte
	var q:Vector3=p.lieux.L[site].get("porte",p.lieux.L[site].p)
	var a:Vector2i=nav.libre(Vector2(o.x,o.z))
	var b:Vector2i=nav.libre(Vector2(q.x,q.z))
	var ok:bool=a.x<999 and b.x<999 and not nav.graphe.get_id_path(a,b).is_empty()
	acces[site]=ok
	return ok

func _objet(o:Vector3,site:String,k:String,id:String)->bool:
	var cle:="%s/%s/%s/%s"%[site,k,id,o.snapped(Vector3.ONE*.01)]
	if not essais.has(cle): essais[cle]=banc.trouver(o,site,k,id,false)
	return essais[cle]

func _valider(r)->String:
	var d:Dictionary=r.d
	if d.pieces[0]==d.pieces[1] or d.indices.size()!=3: return "tirage incohérent"
	for site in d.indices+d.pieces+[d.cache,d.terrain,"repaire","relais","tour","galerie","station","gare","poste","chapelle","camp","col"]:
		if not _route(site): return "seuil "+site
	for nom in ["fusible","courroie"]:
		var piece:Dictionary=banc.p.pieces[nom]
		if not _objet(piece.noeud.global_position,piece.lieu,"prendre",nom): return "pièce "+nom+" "+piece.lieu
	r.fil="mine"
	var a:Dictionary=r.etape("mine",banc.p.moi)
	if not _objet(a.o,a.site,"recit","outils"): return "malle "+d.cache
	r.fil="enquete"
	for i in 3:
		a=r.etape("enquete",banc.p.moi)
		if a.id!="indice%d"%i or not _objet(a.o,a.site,"recit",a.id): return "billet "+a.site
		d.fait[a.id]=true
	for i in 3: d.fait.erase("indice%d"%i)
	return ""

func _partie(i:int,r)->Array:
	var c=r.carnet
	var d:Dictionary=c.d
	var profil:Array=[d.verite,d.cache]+d.indices+d.pieces
	_compter(verites,str(d.verite))
	if i<3:
		journal.append("\n## Partie %d\n"%(i+1))
	var precedente:=""
	var horaires:Array=[[3,5,4],[5,4,3],[4,3,5]][posmod(d.verite+i,3)]
	for jour in 8:
		c.matin(jour)
		if not _route(d.terrain): _compter(causes,"seuil "+d.terrain)
		if d.garde==precedente: _compter(causes,"deux gardes identiques")
		precedente=d.garde
		_compter(gardes,d.garde)
		var intitule:=""
		if i<3 and jour<3:
			r.decor.maj(d)
			intitule=r.etape("garde",banc.p.moi).but
		if not rondes.has(d.garde):
			r.decor.maj(d)
			var reussite:=banc.suivre("garde")
			if reussite and d.etape==1: reussite=banc.suivre("garde")
			reussite=reussite and d.etape==2
			rondes[d.garde]=reussite
			if not reussite: _compter(causes,"ronde "+d.garde)
		if jour>=3: continue
		r.decor.maj(d)
		profil.append(d.garde)
		var derniere:String=d.indices[2]
		if jour==1:
			var choix:String=["aide","vol","chasse","abandon",""][i%5]
			if choix!="": c.choisir(choix)
			r.decor.maj(d)
			if choix!="" and derniere==d.indices[2]: _compter(causes,"feuillet inchangé")
			if i<3:
				journal.append("\n**Jour %d**\n"%(jour+1))
				journal.append("- "+["J’ai laissé des pansements pour le porteur.","J’ai pris la viande du panier.","Troisième carcasse dépecée."][i])
		if jour==2: profil[4]=d.indices[2]
		if not banc.suivre("enquete") or not d.fait.has("indice%d"%jour):
			_compter(causes,"lecture "+d.indices[jour])
		if i<3:
			if jour!=1: journal.append("\n**Jour %d**\n"%(jour+1))
			journal.append("- "+intitule+".")
			var lieu:String=Carnet.LIEUX[d.indices[jour]]
			journal.append("- "+lieu.left(1).to_upper()+lieu.substr(1)+", un papier. « "+c.billet(jour).replace("\n"," ")+" »")
		for num in horaires[jour]:
			var avant:String=d.precedente
			var termine:bool=d.episode_final
			var nuit:bool=num>=horaires[jour]-2
			var evenement:Dictionary=c.decider(1. if i%4!=3 else .22,nuit,false,num==0 and i%2==0)
			if evenement.phase=="danger" and avant=="danger": _compter(causes,"deux dangers de suite")
			_compter(passages,evenement.phase)
			profil.append(evenement.effet)
			if i<3 and not termine:
				journal.append("- "+("Nuit" if nuit else "Jour")+". "+EFFETS[evenement.effet])
	if not d.episode_final: _compter(causes,"vérité sans écho")
	if i%5!=4 and d.suites.is_empty(): _compter(causes,"choix sans suite")
	return profil

func tester(e)->void:
	banc.p=e.P
	var p:=banc.p
	e.heure(10.)
	p.moi.invul=1e7
	var memoire:={}
	var comparaison:=0.
	var consecutifs:=0.
	var maximum:=0.
	var proches:=0
	var impossibles:=0
	journal.append("# Trois rondes en vallée\n")
	journal.append("Extraits de trois simulations. Les trajets sont raccourcis et les décisions du joueur sont imposées. Les actions proposées et la lecture des papiers passent par le jeu. Les dernières lignes décrivent ce que le meneur déclenche en réponse.\n")
	for i in 100:
		var r=p.recit
		r.vider()
		r.carnet.creer(732021+i*211,memoire)
		r._installer(true)
		await e.img(1)
		var erreur:=_valider(r)
		var avant:int=causes.values().reduce(func(a,b): return a+b,0)
		if erreur!="":
			_compter(causes,erreur)
		if r.d.verite in memoire.get("verites",[]): _compter(causes,"vérité déjà vue")
		var profil:=_partie(i,r)
		if causes.values().reduce(func(a,b): return a+b,0)>avant: impossibles+=1
		for ancien in routeurs:
			var meme:=0
			for k in profil.size(): meme+=int(profil[k]==ancien[k])
			var ratio:=float(meme)/profil.size()
			comparaison+=ratio
			maximum=maxf(maximum,ratio)
			if ancien==routeurs.back(): consecutifs+=ratio
			if ratio==1.: proches+=1
		routeurs.append(profil)
		memoire=r.carnet.memoire.duplicate(true)
	var path:String=p.arg.sortie+"/histoires-journal.md"
	var f:=FileAccess.open(path,FileAccess.WRITE)
	e.verification(f!=null,"Journal des trois parties")
	if f: f.store_string("\n".join(journal)+"\n"); f.close()
	print("HISTOIRES 100 tirages, ",impossibles," inaccessibles. Causes : ",causes)
	print("HISTOIRES ",acces.size()," seuils (A*), ",essais.size()," placements et gestes, vérités ",verites,", rondes ",gardes,", scènes ",passages)
	print("HISTOIRES gestes des huit rondes : ",rondes)
	print("HISTOIRES ressemblance sur 22 éléments de même rang (vérité, malle, trois indices, deux pièces, trois gardes, douze scènes). Les noms et les dates sont exclus.")
	print("HISTOIRES 4950 paires %.2f %% ; consécutives %.2f %% ; maximale %.2f %% ; doublons %d"%[comparaison*100./4950.,consecutifs*100./99.,maximum*100.,proches])
	e.verification(causes.is_empty() and proches==0 and verites.size()==6 and gardes.size()==8 and rondes.size()==8 and passages.size()==5,"Cent parties sans blocage de placement ni double danger")
