extends RefCounted
## Simulation déterministe, isolée du rendu et des autres cerveaux. Les corps,
## les reliefs, les requêtes de vue et les coups sont ceux de la partie ouverte.
var p: Partie
var w: Wendigo
var j: Joueur
var erreurs := 0
var controles := 0
var origine := Vector3.ZERO
var axe := Vector3.BACK
var dt := .2

func verifier(ok: bool, texte: String) -> void:
	controles+=1
	print("IA_WENDIGO ", "OK " if ok else "ECHEC ",texte)
	if not ok:
		erreurs+=1
		push_error(texte)

func poser(o: Vector3) -> Vector3:
	return Vector3(o.x,p.monde.sol(o.x,o.z)+.04,o.z)

func lieu_de_test() -> bool:
	for k in ["scierie","camp","meules","col","abandon"]:
		for n in 40:
			var dir := Vector3.BACK.rotated(Vector3.UP,n*TAU/40.)
			var a := poser(p.lieux.L[k].p+dir*15.)
			var b := poser(a+dir*13.)
			if p.monde.interdit(a.x,a.z,.62) or not p.troncs(a,.85).is_empty(): continue
			if not p.monde.passage(a,b,.52) or not p.vue(a+Vector3.UP*1.35,b+Vector3.UP*1.35): continue
			if not p.vue(a+Vector3.UP*1.35,poser(a+dir*4.)+Vector3.UP*.32): continue
			if p.lieux.dedans(b)!="" or p.pres_du_feu(b,8.): continue
			origine=a
			axe=dir
			return true
	return false

func orienter(dir: Vector3) -> void:
	w.rotation.y=atan2(dir.x,dir.z)
	w.cadence=0.

func pas_simule(duree: float, mouvement := true) -> void:
	p.vivants.horloge+=duree
	p.t_jeu+=duree
	w.penser(duree)
	if mouvement and w.visible: w.bouger(duree)

func capteurs() -> void:
	w.griffes_seules=true
	var s=w.sens
	w.nuit_decidee=p.jour
	w.ancre=origine+axe*12.
	w.tactique="file"
	w.global_position=origine
	j.global_position=poser(origine+axe*13.)
	j.lampe_on=false
	j.accroupi=false
	p.vivants.traces.clear()
	p.vivants.vent=axe
	p.vivants.tempete=0.
	p.bruits.clear()
	s.oublier()
	orienter(-axe)
	s.examiner(p,origine,-axe,.25)
	verifier(s.dernier_sens=="" and s.dernier_id==0,"joueur silencieux derrière, hors cône et sous le vent")
	p.vivants.vent=-axe
	s.examiner(p,origine,-axe,.25)
	verifier(s.dernier_sens=="odeur" and s.dernier_id==0 and s.dernier_lieu.distance_to(j.global_position)>.2,"vent inversé, estimation olfactive imprécise")
	p.vivants.vent=axe
	s.examiner(p,origine,axe,.25)
	verifier(s.vision and s.dernier_id==j.id and s.dernier_lieu.distance_to(j.global_position)<.01,"vue directe et reconnaissance du joueur isolé")
	var observe: Vector3=s.dernier_lieu
	p.veille.caches[j.id]=j.global_position
	j.global_position=poser(origine-axe*16.)
	s.age=4.
	s.examiner(p,origine,axe,.25)
	verifier(not s.vision and s.dernier_lieu==observe,"la cible cachée bouge, le dernier point perçu reste immobile")
	s.age=18.1
	s.examiner(p,origine,axe,.25)
	verifier(s.dernier_id==0 and not s.dernier_lieu.is_finite(),"piste perdue et cible oubliée")
	var trace:=poser(origine+axe*4.)
	p.vivants.traces.append({pos=trace,id=j.id,t=p.vivants.horloge})
	s.examiner(p,origine,axe,.25)
	verifier(s.dernier_sens=="trace" and s.dernier_lieu==trace and s.dernier_id==0,"une empreinte mène au pied imprimé et pas au joueur")
	s.age=19.
	s.examiner(p,origine,axe,.25)
	verifier(not s.dernier_lieu.is_finite(),"une trace déjà lue ne remonte pas le temps")
	p.bruit(trace,130.)
	s.examiner(p,origine,axe,.25)
	verifier(s.coups==1 and s.retenue>0. and s.dernier_sens=="bruit" and s.dernier_lieu!=trace,"le fusil s'entend sans révéler le tireur")
	p.bruits.clear()
	p.vivants.traces.clear()
	p.veille.caches.clear()
	s.retenue=0.
	s.oublier()
	var o := poser(origine+axe*12.)
	j.global_position=o
	var foyer := {pos=o,feu=180.}
	p.lieux.foyers.append(foyer)
	w.visible=true
	for i in 2:
		w.passer("charge",4.)
		orienter(axe)
		pas_simule(.1,false)
	verifier(s.repousses==2 and w.etat=="tourne","deux approches repoussées par les flammes")
	w.t=.01
	pas_simule(.2,false)
	verifier(w.etat=="tourne","attente au-delà du délai tant que le foyer brûle")
	foyer.feu=0.
	orienter(axe)
	pas_simule(.2,false)
	verifier(w.etat=="guette","réévaluation après extinction du feu")
	p.lieux.foyers.pop_back()
	j.global_position=poser(origine+axe*2.)
	j.invul=0.
	w.frappe=0.
	w.passer("guette",.05)
	orienter(axe)
	pas_simule(.1,false)
	verifier(w.etat=="avertit" and w.t>=1.2,"signal de charge donné à l'avance")
	for i in 22:
		pas_simule(.1,false)
		if w.etat=="frappe": break
	verifier(w.etat=="frappe" and w.coup==0.,"frappe armée après avertissement")
	var vie := j.vie
	j.global_position=poser(origine-axe*2.)
	for i in 8: pas_simule(.1,false)
	verifier(j.vie==vie,"esquive latérale ou passage derrière la bête pendant l'armé")
	j.global_position=poser(origine+axe*2.)
	w.passer("charge",4.)
	w.frappe=0.
	orienter(axe)
	for i in 9: pas_simule(.1,false)
	verifier(j.vie==vie-38.,"une seule atteinte au contact face à la frappe")
	j.vie=vie
	j.invul=1000000.
	w.passer("absent",1.)
	verifier(not w._cache(j.global_position+axe*2.),"ni apparition ni disparition près du joueur")
	w.nuit_decidee=-1
	w.tactique=""
	# Même faux bruit, deux cachettes à des centaines de mètres l'une de
	# l'autre. Le cap, la décision et la mémoire doivent être identiques.
	var decisions: Array=[]
	for lieu in ["scierie","meules"]:
		s.oublier()
		s.hasard.seed=21
		w.global_position=origine
		w.nuit_decidee=p.jour
		w.visible=true
		w.passer("rode",30.)
		orienter(axe)
		j.global_position=p.lieux.L[lieu].dedans
		p.veille.caches[j.id]=j.global_position
		p.bruit(trace,28.)
		pas_simule(.2,false)
		decisions.append([w.etat,w.regard,w.sens.dernier_lieu,w.rotation.y])
		p.bruits.clear()
	verifier(decisions[0]==decisions[1],"deux cachettes distantes et le même indice donnent la même poursuite")
	p.veille.caches.clear()
	j.global_position=p.lieux.L.meules.dedans
	var dehors:=p.lieux.vers("meules",Vector3(10.,.02,-2.2))
	s.oublier()
	s.examiner(p,dehors,(j.global_position-dehors).normalized(),.3)
	verifier(not s.vision,"le mur du chalet coupe la vue")
	var arrivee:=p.lieux.vers("meules",Vector3(-1.,.04,-1.7))
	s.examiner(p,arrivee,(j.global_position-arrivee).normalized(),.3)
	verifier(s.vision and s.protege and s.abris.has("meules"),"un refuge reconnu est mémorisé et protège son occupant")
	w.ancre=p.lieux.L.meules.porte
	w._perche()
	if w.perchoir.is_finite():
		w.global_position=w.perchoir
		w.leve=0.
		w.v=0.
		w.tactique="arbre"
		w.passer("grimpe",20.)
		w.sens.oublier()
		p.veille.caches[j.id]=j.global_position
		var avant:=p.pistes.signes.size()
		for i in 50: pas_simule(.1)
		verifier(w.hauteur>3. and p.pistes.signes.size()>=avant+3,"montée sur un vrai tronc et trois griffures")
		w.passer("fuit",9.)
		for i in 18: pas_simule(.1)
		verifier(w.hauteur<.01,"retour au sol avant la fuite")
	else:
		verifier(false,"arbre accessible près du chalet")
	p.veille.caches.clear()
	w.nuit_decidee=-1
	w.tactique=""
	w.passer("absent",0.)

func vingt_nuits(e: Node) -> void:
	var stats: Dictionary={}
	var precedent: String=""
	var repetitions:=0
	var f := FileAccess.open(str(p.arg.sortie)+"/ia_wendigo.csv",FileAccess.WRITE)
	if not f:
		verifier(false,"création du journal")
		return
	f.store_csv_line(PackedStringArray(["nuit","tactique","secteur_x","secteur_z","lieux","refuges","solitaires","tirs","feux","secondes_visibles","contacts_vue","etats"]))
	var captures := 0
	var perches := 0
	var sauts := 0
	var indiscrets := 0
	var secteurs := {}
	var index := 0
	var cibles_cachees:=0
	# Nouvelle mémoire, pour ne pas profiter des scénarios de contrôle.
	w.sens=preload("res://scripts/sens_wendigo.gd").new()
	w.sens.hasard.seed=8112026
	w.temps_ia=0
	w.nb_pensees=0
	w.frappe=0.
	w.hauteur=0.
	w.prochaine_griffe=0.
	w.dernier_levier=0.
	p.monde.detour.attente=0.
	for nuit in 20:
		p.jour=nuit
		p.ciel.heure=19.
		w.calme=0.
		w.t=0.
		w.passer("absent",0.)
		w.sens.oublier()
		p.vivants.traces.clear()
		p.veille.caches.clear()
		p.bruits.clear()
		var base: Vector3=p.lieux.L.meules.porte
		if nuit%4==2: base=p.lieux.L.scierie.porte
		var rayon := Vector3.BACK.rotated(Vector3.UP,nuit*.81)
		j.global_position=poser(base+rayon*17.)
		j.lampe_on=nuit%3==0
		var duree:=0.
		var vues:=0
		var etats: Dictionary={}
		var ancienne_vue:=false
		# 13 h de jeu de nuit, au rythme de la vraie horloge nocturne.
		var secondes := 13.*(22.*60.)/(24.*1.35)
		for k in ceili(secondes/dt):
			var phase:=k*dt/secondes
			p.ciel.heure=fposmod(18.65+phase*12.98,24.)
			if k%23==0 and not p.veille.caches.has(j.id):
				j.global_position=poser(base+rayon*(13.+sin(k*.025)*9.)+rayon.cross(Vector3.UP)*cos(k*.015)*8.)
				p.vivants.traces.append({pos=j.global_position,id=j.id,t=p.vivants.horloge})
			if k%480==80 and not p.veille.caches.has(j.id): p.bruit(j.global_position,130. if nuit%5==1 else 28.)
			if k%480==83: p.bruits.clear()
			if k%460==300:
				p.veille.caches[j.id]=j.global_position
				cibles_cachees+=1
			if k%460==355: p.veille.caches.clear()
			var avant:=w.global_position
			var actif:=w.visible
			pas_simule(dt)
			if w.visible and actif and avant.distance_to(w.global_position)>4.: sauts+=1
			if w.hauteur>2.8: perches+=1
			if w.visible:
				duree+=dt
				if w.sens.vision and not ancienne_vue: vues+=1
			ancienne_vue=w.sens.vision
			if p.veille.caches.has(j.id) and k%460>302 and w.sens.vision: indiscrets+=1
			etats[w.etat]=true
			if k%320==0: await e.img(1)
		var entree: Dictionary=w.journal.back()
		var choix: String=entree.tactique
		if precedent==choix: repetitions+=1
		precedent=choix
		stats[choix]=stats.get(choix,0)+1
		if choix=="absence" and duree>0.: captures+=1
		secteurs[entree.secteur]=true
		f.store_csv_line(PackedStringArray([str(nuit+1),choix,str(entree.secteur.x),str(entree.secteur.y),
			str(entree.lieux),str(entree.refuges),str(entree.solitaires),str(entree.tirs),str(entree.feux),
			str(snappedf(duree,.1)),str(vues)," ".join(etats.keys())]))
		index+=1
		f.flush()
	f.close()
	print("IA_WENDIGO Répartition ",stats,", secteurs ",secteurs.size(),", passages en cachette ",cibles_cachees,", pas perchés ",perches)
	verifier(index==20 and w.journal.size()==20 and repetitions==0,"vingt décisions, aucune répétition immédiate")
	verifier(stats.size()>=5 and stats.has("absence") and captures==0,"tactiques variées et nuit sans apparition")
	verifier(indiscrets==0,"aucune information visuelle soutenue sur un joueur caché")
	verifier(sauts==0,"aucun saut de position de plus de 4 m entre deux pas visibles de 200 ms")
	print("IA_WENDIGO Coût décision, capteurs et guidage seuls, %.2f µs en moyenne sur %d pas, rendu et IK exclus" % [float(w.temps_ia)/maxi(1,w.nb_pensees),w.nb_pensees])

func tester(e: Node) -> void:
	p=e.P
	w=p.wendigo
	j=p.moi
	p.set_process(false)
	j.set_physics_process(false)
	e.heure(22.)
	await e.img(2)
	verifier(lieu_de_test(),"couloir de test ouvert sur le relief")
	capteurs()
	await vingt_nuits(e)
	print("IA_WENDIGO BILAN ",controles-erreurs,"/",controles," contrôles, erreurs=",erreurs)
	e.verification(erreurs==0,"ia_wendigo")
