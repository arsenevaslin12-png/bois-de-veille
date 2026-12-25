extends Node
## Un refuge par mode de jeu. Aucun nom, réglage micro ou enregistrement.
const INVENTAIRE := ["vie","faim","chaleur","souffle","viande","cuite","cartouches","reserve","fleches","a_fusil","plan"]
var p: Partie
var attente := {}
var dernier_matin := 0
var delai := 0.

func installer(partie: Partie) -> void:
	p = partie

func chemin(ligne: bool) -> String:
	var test := "controle_" if p.arg.has("essai") or p.arg.has("reseau") else ""
	return "user://%sveille_5_%s.sav" % [test, "hote" if ligne else "solo"]

func disponible(ligne: bool) -> bool:
	return FileAccess.file_exists(chemin(ligne)) or FileAccess.file_exists(chemin(ligne)+".bak")

func _lire(nom: String) -> Dictionary:
	if not FileAccess.file_exists(nom): return {}
	var f := FileAccess.open(nom, FileAccess.READ)
	if not f or f.get_length()<12 or f.get_length()>8388608: return {}
	if f.get_32()!=0x42564435: return {}
	var d = f.get_var(false)
	if not d is Dictionary or d.get("version")!=5: return {}
	for k in ["places","pieces","portes","veille","recit","quotidien","jour","heure","temps","secte","boites","cable","fusil","incidents"]:
		if not d.has(k): return {}
	return d

func reprendre(ligne: bool) -> void:
	if not p.hote() or ligne!=p.en_ligne() or p.en_jeu: return
	var n := chemin(ligne)
	attente = _lire(n)
	if attente.is_empty(): attente = _lire(n+".bak")
	if attente.is_empty():
		p.interface.sous.text = "La sauvegarde est illisible."
		return
	if ligne: p.lancer()
	else: p.seul()

func debut() -> void:
	dernier_matin = p.jour
	delai = .5
	if attente.is_empty() or not p.hote(): return
	var d := attente
	attente = {}
	p.recit.charger(d.recit)
	p.quotidien.restaurer(d.quotidien)
	# Transmettre les informations de partie sans dupliquer les états privés du meneur.
	var etat := d.duplicate()
	etat.erase("recit")
	etat.erase("quotidien")
	if p.en_ligne(): _reprise.rpc(etat)
	_reprise(etat)

func actualiser(dt: float) -> void:
	if p.fini: return
	if not p.hote():
		delai -= dt
		if delai<=0.:
			delai = 1.
			var j := p.moi
			_sac.rpc_id(1,[j.faim,j.chaleur,j.cuite,j.reserve,j.cartouches,j.fleches,j.viande])
		return
	if p.jour>dernier_matin:
		dernier_matin = p.jour
		if not (p.arg.has("essai") or p.arg.has("reseau") or p.arg.has("film")):
			if not ecrire(): p.interface.dire("Sauvegarde impossible.")

@rpc("any_peer","unreliable_ordered")
func _sac(v: Array) -> void:
	if not p.hote() or v.size()!=7: return
	var j: Joueur = p.joueurs.get(multiplayer.get_remote_sender_id())
	if not j: return
	for n in v:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n): return
	j.faim=clampf(v[0],0.,100.)
	j.chaleur=clampf(v[1],0.,100.)
	j.cuite=clampi(v[2],0,999)
	j.reserve=clampi(v[3],0,999)
	j.cartouches=clampi(v[4],0,12)
	j.fleches=clampi(v[5],0,999)
	j.viande=clampi(v[6],0,999)

func instantane() -> Dictionary:
	var d := {version=5, jour=p.jour, heure=p.ciel.heure, temps=p.t_jeu, places=[], pieces={}, portes={},
		veille=p.veille.fait.duplicate(), incidents=p.veille.incidents, boites=[], fusil=p.fusil_libre, bete=p.wendigo.vie,
		cable=p.cable, recit=p.recit.sauver(), histoire=p.histoire.sauver(), quotidien=p.quotidien.sauver(),
		secte=[p.secte.lieu,p.secte.marque,p.secte.deplace,p.secte.a_aide,p.secte.prochain]}
	for j: Joueur in p.joueurs.values():
		var s := {pos=j.global_position, cap=j.rotation.y, regard=j.pitch}
		for k in INVENTAIRE: s[k]=j.get(k)
		if not j.vivant():
			s.pos=p.lieux.L.meules.porte
			s.vie=35.
		d.places.append(s)
	for k in p.pieces:
		var q: Dictionary=p.pieces[k]
		var rang:=p.joueurs.keys().find(q.porteur)
		d.pieces[k]=[q.lieu,q.noeud.global_position,q.pose,rang]
	for b in p.boites: d.boites.append(b.plein)
	for k in p.veille.sites: d.portes[k]=p.veille.sites[k].ouvert
	return d

func ecrire() -> bool:
	if not p.hote() or not p.en_jeu or p.fini or p.debout().is_empty(): return false
	var n := chemin(p.en_ligne())
	var f := FileAccess.open(n+".tmp",FileAccess.WRITE)
	if not f: return false
	f.store_32(0x42564435)
	f.store_var(instantane(),false)
	f.flush()
	var ok := f.get_error()==OK
	f.close()
	if not ok or _lire(n+".tmp").is_empty(): return false
	var dossier := DirAccess.open("user://")
	if dossier.file_exists(n):
		if dossier.file_exists(n+".bak") and dossier.remove(n+".bak")!=OK: return false
		if dossier.rename(n,n+".bak")!=OK: return false
	return dossier.rename(n+".tmp",n)==OK

@rpc("authority","reliable")
func _reprise(d: Dictionary) -> void:
	if d.has("histoire"): p.histoire.charger(d.histoire)
	p.jour=d.jour
	dernier_matin=p.jour
	p.ciel.heure=d.heure
	p.t_jeu=d.temps
	p.etait_nuit=p.ciel.nuit()>.5
	p.cable=d.cable
	var liste:=p.joueurs.values()
	for i in mini(d.places.size(),liste.size()):
		var j: Joueur=liste[i]
		var s: Dictionary=d.places[i]
		j.global_position=s.pos
		j.cible_p=s.pos
		j.rotation.y=s.cap
		j.cible_r=s.cap
		j.pitch=s.regard
		j.velocity=Vector3.ZERO
		for k in INVENTAIRE: j.set(k,s[k])
		j.porte=""
	for k in d.pieces:
		var a: Array=d.pieces[k]
		var q: Dictionary=p.pieces[k]
		q.lieu=a[0]
		q.noeud.global_position=a[1]
		q.pose=a[2]
		q.porteur=0
		if a[3]>=0 and a[3]<liste.size():
			q.porteur=liste[a[3]].id
			liste[a[3]].porte=k
		elif a[3]>=0:
			q.noeud.global_position=p.lieux.vers(q.lieu,Vector3(.45,.82,-2.95))
		q.noeud.visible=not q.pose and q.porteur==0
	if not d.fusil:
		if not liste.any(func(j): return j.a_fusil): liste[0].a_fusil=true
		p._fusil()
	p.wendigo.vie=d.get("bete",260.)
	if p.wendigo.vie<=0.:
		p.wendigo.etat="mort"
		p.wendigo.visible=false
		p.wendigo.corps.collision_layer=0
	for i in mini(d.boites.size(),p.boites.size()):
		if not d.boites[i]: p._boite(i)
	p.veille.fait=d.veille.duplicate()
	p.veille.carte=p.veille.fait.has("carte")
	p.veille.incidents=d.incidents
	if p.veille.fait.has("tiroir"): p.veille.sites.poste.tiroir.position=p.veille.depart_tiroir+Vector3.BACK*.32
	for k in d.portes:
		if not p.veille.sites.has(k): continue
		var b: Dictionary=p.veille.sites[k]
		b.ouvert=d.portes[k]
		if b.has("porte"): b.porte.rotation.y=1.575 if b.ouvert else 0.
	p.veille._energie()
	p.secte._domicile(d.secte[0])
	p.secte._appliquer(d.secte[1],d.secte[2])
	p.secte.a_aide=d.secte[3]
	p.secte.prochain=d.secte[4]
	p.monde.suivre(p.moi.global_position)
	p.interface.dire("Relève du jour %d  ·  N pour changer de cap" % (p.jour+1))
