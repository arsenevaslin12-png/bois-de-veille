extends RefCounted
## Sérialisation dans l'emplacement de contrôle, retour à l'accueil puis vraie reprise.
func tester(e: Node) -> void:
	var p: Partie=e.P
	var q=p.quotidien
	var s=p.sauvegarde
	e.heure(10.)
	p.moi.invul=1e6
	p.moi.position=p.lieux.L.poste.dedans+Vector3.UP*.075
	p.moi.faim=38.
	p.moi.reserve=13
	p.moi.cuite=4
	p.veille._faire("poste","porte",p.moi.id)
	p.veille._faire("tour","carte",p.moi.id)
	p._piece("courroie",1,false,Vector3.ZERO)
	p._boite(0)
	q.etat(p.moi).bois=23
	q.etat(p.moi).humide=37.
	q.etat(p.moi).corde=8
	p.wendigo.vie=-1.
	p.wendigo.etat="mort"
	p.jour=2
	p.recit.carnet.matin(2)
	p.recit.fil="mine"
	p.recit.d.choix.aide=true
	var verite:int=p.recit.d.verite
	var lieux:Array=p.recit.d.indices.duplicate()
	var origine:=p.moi.position
	var stock: Dictionary=p.lieux.foyers[0]
	stock.feu=0.
	e.verification(s.ecrire(),"Sauvegarde solo")
	e.verification(s.disponible(false),"L'emplacement solo existe")
	var disque:Dictionary=s._lire(s.chemin(false))
	e.verification(not disque.is_empty() and not str(disque).contains(p.mon_nom),"Données sans nom de joueur")
	e.verification(not disque.has("voix") and not disque.has("micro"),"Aucun flux audio")
	p.quitter()
	await e.img(6)
	e.verification(not p.en_jeu and p.interface.page=="titre","Retour à l’accueil")
	s.reprendre(false)
	await e.img(4)
	e.verification(p.en_jeu and p.moi.global_position.distance_to(origine)<.55,"Retour au poste")
	e.verification(p.jour==2 and is_equal_approx(p.ciel.heure,10.),"Jour et heure")
	e.verification(p.moi.reserve==13 and p.moi.cuite==4 and absf(p.moi.faim-38.)<1.,"Santé et cartouches")
	e.verification(p.moi.porte=="courroie" and not p.boites[0].plein,"Courroie portée et boîte déjà fouillée")
	e.verification(p.veille.sites.poste.ouvert and p.veille.carte,"Porte et carte")
	e.verification(p.lieux.foyers[0].feu==0. and q.etat(p.moi).bois==23 and q.etat(p.moi).corde==8,"Feu éteint et ressources")
	e.verification(p.recit.d.verite==verite and p.recit.d.indices==lieux and p.recit.d.choix.has("aide") and p.recit.fil=="mine","Même histoire, choix, indices et itinéraire")
	e.verification(s.ecrire() and not s._lire(s.chemin(false)+".bak").is_empty(),"Copie de secours lisible")
	e.verification(p.wendigo.etat=="mort" and not p.wendigo.visible,"Dossier de chasse encore disponible")
	print("REPRISE SOLO OK")
