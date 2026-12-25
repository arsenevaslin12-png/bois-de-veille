class_name Hud
extends Control
## Le besoin pressant et le cap. Maintenir I pour le reste.
var I: Interface; var t := 0.; var va := 0.
func arc(c: Vector2, r: float, k: float, col: Color, e := 3.5) -> void: draw_arc(c, r, 0, TAU, 40, Color(0, 0, 0, .35), e + 2., true); draw_arc(c, r, -PI / 2, -PI / 2 + TAU * clampf(k, 0., 1.), 40, col, e, true)
func ecrire(p: Vector2, s: String, taille: int, c := Color.WHITE, al := HORIZONTAL_ALIGNMENT_LEFT, l := -1.) -> void: draw_string_outline(I.police, p, s, al, l, taille, 5, Color(0, 0, 0, .45 * c.a)); draw_string(I.police, p, s, al, l, taille, c)
func objectif() -> Array: # [texte, position]
	var P := I.partie; var j := P.moi; var L := P.lieux.L
	if P.histoire.mene(): return P.histoire.objectif()
	if P.cable > 0.: return ["Tiens jusqu'à l'arrivée : %d s" % ceili(P.cable), L.gare.dedans]
	if j.porte != "": return ["Monte %s au téléphérique" % P.pieces[j.porte].nom, L.gare.treuil]
	var choix: Array = P.recit.objectif()
	if not choix.is_empty(): return choix
	if P.reste() == 0: return ["Démarre le téléphérique", L.gare.treuil]
	if P.reste()==2 and P.recit.fil!="cable":
		var tache:=P.veille.objectif()
		if not tache.is_empty(): return tache
	for k in P.pieces: var p: Dictionary = P.pieces[k]; if not p.pose and p.porteur == 0: return ["Trouve %s" % p.nom, p.noeud.global_position]
	return ["Rejoins le téléphérique", L.gare.dedans]
func _draw() -> void:
	var P := I.partie; var j := P.moi
	if not j or not P.en_jeu: return
	var S := size; var b := S.y - 58.
	if I.rouge > 0. or j.vie < 35.: var a := maxf(I.rouge * .5, (35. - j.vie) / 35. * (.22 + .08 * sin(t * 5.))); for i in 10: draw_rect(Rect2(Vector2.ONE * i * 9, S - Vector2.ONE * i * 18), Color(.45, .02, .01, a * (1. - i / 10.) * .35), false, 10.)
	if j.froid: for i in 8: draw_rect(Rect2(Vector2.ONE * i * 8, S - Vector2.ONE * i * 16), Color(.75, .88, 1., (28. - j.chaleur) / 28. * (1. - i / 8.) * .16), false, 9.)
	I.micro.dessiner(self)
	P.reperes.dessiner(self, I.police, S)
	if P.histoire.choix.size():
		for i in P.histoire.choix.size():
			var q := Vector2(S.x * .5 - 150., S.y * .60 + i * 46.)
			draw_circle(q + Vector2(0, -8), 15., Color(0, 0, 0, .5))
			ecrire(q + Vector2(-20, 0), str(i + 1), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 40)
			ecrire(q + Vector2(30, 0), P.histoire.choix[i], 26)
	if P.histoire.scene in ["van", "epilogue"]: return
	if I.page != "jeu" or j.mort: return
	var x := 52.
	if I.teinte > .05: incrustation(S, P)
	var symptome: String=P.quotidien.symptome(j)
	if symptome!="": ecrire(Vector2(44,b-32),symptome,20,Color("ffe1b9"))
	if j.souffle < .98: draw_rect(Rect2(44, b + 30, 144, 3), Color(0, 0, 0, .4)); draw_rect(Rect2(44, b + 30, 144 * j.souffle, 3), Color(1, 1, 1, .7))
	if j.viande + j.cuite > 0: ecrire(Vector2(x - 8, b + 8), "%d crue   %d cuite" % [j.viande, j.cuite] if j.viande else "%d cuite" % j.cuite, 20, Color(1, 1, 1, .8))
	if j.armes.cour == "arc": ecrire(Vector2(S.x - 260, b + 12), str(j.fleches), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 210)
	if j.armes.cour == "fusil": ecrire(Vector2(S.x - 260, b + 12), "%d" % j.cartouches, 40, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 160); ecrire(Vector2(S.x - 92, b + 12), "/ %d" % j.reserve, 22, Color(1, 1, 1, .65))
	if j.armes.visee < .5 and not P.ski.dehors: draw_circle(S * .5, 2.2, Color(1, 1, 1, .75 if j.armes.cour != "lampe" else .35))
	# objectif
	var o := objectif(); var m: Vector3 = o[1] + Vector3.UP * 1.2; var d := j.global_position.distance_to(o[1]); ecrire(Vector2(44, 62), o[0], 26); va = d
	if o.size() > 2 and o[2] != "": ecrire(Vector2(44, 94), o[2], 20, Color(1., 1., 1., .75))
	elif P.t_jeu<15. and P.jour==0: ecrire(Vector2(44,94),"Maintiens E pour agir, Échap pour les touches",20,Color(1.,1.,1.,.72))
	if P.veille.carte and Input.is_key_pressed(KEY_M):
		relever(S,P,j,o[1])
		return
	if d > 7.:
		var c := get_viewport().get_camera_3d(); var p := c.unproject_position(m); var der := c.is_position_behind(m); if der: p = S - p; p.y = S.y * .82
		p = p.clamp(Vector2(60, 120), S - Vector2(60, 130)); draw_circle(p, 5.5, Color(0, 0, 0, .4)); draw_circle(p, 4., Color(.95, .30, .20)); ecrire(p + Vector2(-60, -12), "%d m" % int(d), 16, Color(1, 1, 1, .8), HORIZONTAL_ALIGNMENT_CENTER, 120)
	# heure : le soleil ou la lune se déplace sur un trait
	var h := P.ciel.heure; var w := 180.; var cx := S.x * .5 - w * .5; draw_line(Vector2(cx, 44), Vector2(cx + w, 44), Color(1, 1, 1, .3), 2.); var nu := P.ciel.nuit() > .5; var k := (h - 7.) / 11. if h >= 7. and h <= 18. else fposmod(h - 18., 24.) / 13.; draw_circle(Vector2(cx + w * k, 44), 6., Color(.62, .74, 1.) if nu else Color(1., .82, .40))
	if j.rondins>0:
		var choix := "V  Abri / feu     " if j.rondins>=2 else ""
		var charge := "%d rondin%s     %sG  Poser" % [j.rondins,"s" if j.rondins>1 else "",choix]
		ecrire(Vector2(S.x*.5-260,S.y*.82),charge,20,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER,520)
		if j.action.is_empty(): ecrire(Vector2(S.x*.5-260,S.y*.75),"Emplacement occupé ou trop raide",20,Color(1.,.8,.65),HORIZONTAL_ALIGNMENT_CENTER,520)
	if not j.action.is_empty(): var q := Vector2(S.x * .5, S.y * .66); arc(q, 21., j.progres, Color.WHITE, 4.); draw_circle(q, 16., Color(0, 0, 0, .5)); ecrire(q + Vector2(-20, 8), "E", 23, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 40); ecrire(q + Vector2(-200, 52), j.action.tx, 23, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 400)
	if j.action.has("autre"):
		ecrire(Vector2(S.x*.5-250,S.y*.66+78),"Tab    "+str(j.action.autre),17,Color(1.,.92,.8,.86),HORIZONTAL_ALIGNMENT_CENTER,500)
	_equipe(P, j, S)

func _equipe(partie: Partie, moi: Joueur, ecran: Vector2) -> void:
	var vue := get_viewport().get_camera_3d()
	if not vue: return
	var bord := maxf(absf(moi.global_position.x), absf(moi.global_position.z))
	if bord > 185. and not Grottes.dans(moi.global_position):
		var texte := "Fin du balisage   ·   Reviens vers la vallée"
		ecrire(Vector2(0, ecran.y * .18), texte, 19, Color(1.,.79,.5,smoothstep(185.,194.,bord)), HORIZONTAL_ALIGNMENT_CENTER, ecran.x)
	elif partie.joueurs.size() > 1 and partie.t_jeu < 18.:
		ecrire(Vector2(0, ecran.y * .18), "Clic molette   ·   Signaler à l’équipe", 18, Color(.83,.9,1.), HORIZONTAL_ALIGNMENT_CENTER, ecran.x)
	var occupes: Array[Vector2] = []
	for v: Joueur in partie.joueurs.values():
		if v.mort: continue
		var secours := v.terre > 0.
		var repere := v.signal_fin > partie.t_jeu and not secours
		if not repere and v == moi and not secours: continue
		var cible := v.point_equipe + Vector3.UP * .45 if repere else v.global_position + Vector3.UP * (1. if secours else 2.05)
		var d := cible.distance_to(moi.global_position)
		var couleur := v.couleur.lerp(Color.WHITE, .58)
		var derriere := vue.is_position_behind(cible)
		if not repere and not secours:
			if d < 30. and not derriere:
				ecrire(vue.unproject_position(cible) - Vector2(90, 0), v.nom, 16, couleur, HORIZONTAL_ALIGNMENT_CENTER, 180)
			continue
		var q := vue.to_local(cible)
		var centre := ecran * .5
		var p := centre + Vector2(0, ecran.y * .26)
		if v != moi or not secours:
			if q.z < -.05: p = vue.unproject_position(cible)
			else: p = centre + Vector2(q.x, maxf(.2, q.z)).normalized() * ecran.length()
		var pos := p.clamp(Vector2(125,155), ecran - Vector2(125,145))
		for autre in occupes:
			if absf(pos.x-autre.x)<200. and absf(pos.y-autre.y)<42.:
				pos.y += -46. if pos.y > centre.y else 46.
		occupes.append(pos)
		var texte := "%s   ·   %d m" % [v.nom, roundi(d)]
		if secours:
			couleur = Color(1.,.48,.29)
			var delai := ceili(maxf(0., v.secours_fin - partie.t_jeu))
			texte = "À terre   ·   %d s" % delai if v == moi else "%s   ·   %d s" % [texte, delai]
		else:
			couleur.a = minf(1., v.signal_fin - partie.t_jeu)
		draw_circle(pos, 10., Color(.03,.04,.05,.79*couleur.a))
		if secours:
			draw_line(pos-Vector2(5,0),pos+Vector2(5,0),couleur,3.)
			draw_line(pos-Vector2(0,5),pos+Vector2(0,5),couleur,3.)
		else: draw_arc(pos, 6., 0, TAU, 16, couleur, 2., true)
		if p.distance_to(pos)>24.:
			var axe := (p-pos).normalized()
			draw_line(pos+axe*12.,pos+axe*20.,couleur,3.,true)
		ecrire(pos-Vector2(120,14), texte, 17, couleur, HORIZONTAL_ALIGNMENT_CENTER,240)
## L'incrustation de la caméra : l'enregistrement, la date, l'heure et la batterie.
func incrustation(S: Vector2, P: Partie) -> void:
	var h: float = P.ciel.heure
	var c := Color(.93, .96, .93, .82 * minf(1., I.teinte * 1.6))
	var o := Vector2(S.x - 330., 62.)
	if fmod(t, 1.6) < 1.1: draw_circle(o + Vector2(-16., -7.), 5.5, Color(.88, .12, .09, c.a))
	ecrire(o, "REC   %02d/12   %02d:%02d" % [21 + P.jour, int(h), int(fmod(h, 1.) * 60.)], 21, c)
	var b := o + Vector2(236., -16.)
	draw_rect(Rect2(b, Vector2(34., 16.)), c, false, 2.)
	draw_rect(Rect2(b + Vector2(35., 5.), Vector2(3., 6.)), c)
	draw_rect(Rect2(b + Vector2(3., 3.), Vector2(28. * clampf(1. - t / 5400., .12, 1.), 10.)), c)
func relever(ecran:Vector2,p:Partie,j:Joueur,but:Vector3)->void:
	var cote:=minf(ecran.x*.77,ecran.y*.79)
	var centre:=ecran*.5
	var fond:=Rect2(centre-Vector2.ONE*cote*.5,Vector2.ONE*cote)
	var terre:=Color("422f22")
	draw_rect(fond.grow(10.),Color("352619"))
	draw_texture_rect(p.veille.sites.tour.carte,fond,false)
	# Les croix imprimées sont aux mêmes coordonnées que les sites du jeu.
	for k in ["tour","poste","station","chapelle","relais","galerie","scierie","gare","meules","abandon","col","cabane"]:
		var o:Vector3=p.lieux.L[k].p
		var q:=centre+Vector2(o.x,o.z)*(cote/421.)
		var nom:String={"abandon":"Maison du haut","meules":"Refuge","gare":"Téléphérique","tour":"Guet","cabane":"Chasseur"}.get(k,k.capitalize())
		var police:=clampi(roundi(cote*.024),12,20)
		draw_string(I.police,q+Vector2(-78.,-8.),nom,HORIZONTAL_ALIGNMENT_CENTER,156.,police,terre)
	var cible:=centre+Vector2(but.x,but.z)*(cote/421.)
	draw_arc(cible,10.,0.,TAU,36,Color("982719"),2.8,true)
	var ici:=centre+Vector2(j.position.x,j.position.z)*(cote/421.)
	var cap:=Vector2(-sin(j.rotation.y),-cos(j.rotation.y))
	draw_circle(ici,6.,Color("193c4e"))
	draw_line(ici,ici+cap*19.,Color("193c4e"),3.,true)
func icone(o: Vector2, k: int, c: Color) -> void:
	if k == 0: draw_rect(Rect2(o - Vector2(2, 8), Vector2(4, 16)), c); draw_rect(Rect2(o - Vector2(8, 2), Vector2(16, 4)), c)
	elif k == 1: draw_colored_polygon(PackedVector2Array([o + Vector2(0, -10), o + Vector2(5, -3), o + Vector2(7, 4), o + Vector2(3, 9), o + Vector2(-3, 9), o + Vector2(-7, 4), o + Vector2(-3, 0)]), c)
	else: draw_circle(o + Vector2(2, -2), 6., c); draw_line(o + Vector2(-1, 1), o + Vector2(-8, 8), c, 3.5, true); draw_circle(o + Vector2(-8, 8), 2.6, c)
