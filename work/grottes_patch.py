P='jeu/scripts/'
def rep(f,*q):
    t=open(P+f,encoding='utf8',newline='').read(); nl='\r\n' if '\r\n' in t else '\n'; t=t.replace('\r\n','\n')
    for a,b in q: assert t.count(a)==1,(f,a[:90],t.count(a)); t=t.replace(a,b)
    open(P+f,'w',encoding='utf8',newline='').write(t.replace('\n',nl))
rep('monde.gd',("func sol(x: float, z: float) -> float:\n","func sol(x: float, z: float) -> float:\n	if x > 500. and Grottes.moi: return Grottes.moi.sol(x, z)\n"),
("func neige(x: float, z: float) -> float:\n","func neige(x: float, z: float) -> float:\n	if x > 500.: return 0.\n"),
("	if maxf(absf(x), absf(z)) > 205.: return true\n","	if x > 500. and Grottes.moi: return Grottes.moi.bloque(x, z, marge)\n	if maxf(absf(x), absf(z)) > 205.: return true\n"),
("# hauteur de l'eau si on est dedans, sinon -1e9\n","# hauteur de l'eau si on est dedans, sinon -1e9\n	if x > 500. and Grottes.moi: return Grottes.moi.eau(x, z)\n"),
("	preload(\"res://scripts/emprises.gd\").installer(self)\n","	preload(\"res://scripts/emprises.gd\").installer(self)\n	Grottes.creuser(self)\n"),
("	dernier = p; var t := [[], []]; for l in 2:","	dernier = p; if p.x > 500.: return\n	var t := [[], []]; for l in 2:"))
rep('lieux.gd',("func dedans(p: Vector3) -> String:\n","func dedans(p: Vector3) -> String:\n	if p.x > 500.: return \"galerie\"\n"))
rep('joueur.gd',("	global_position.x = clampf(global_position.x, -205, 205); global_position.z = clampf(global_position.z, -205, 205); var s","	if not Grottes.dans(global_position): global_position.x = clampf(global_position.x, -205, 205); global_position.z = clampf(global_position.z, -205, 205)\n	var s"))
rep('ambiance.gd',("	var x := clampf(o.x + cos(a) * d, -204., 204.)\n","	if o.x > 500.: return o + Vector3(cos(a) * d, minf(h, 1.5), sin(a) * d)\n	var x := clampf(o.x + cos(a) * d, -204., 204.)\n"))
rep('partie.gd',("	add_child(wendigo)\n","	add_child(wendigo)\n	grottes = Grottes.new()\n	grottes.name = \"Grottes\"\n	add_child(grottes)\n	grottes.installer(self)\n"),
("	hiver.actualiser(dt)\n","	hiver.actualiser(dt)\n	grottes.actualiser(dt)\n"),
("	secte.actions(aj)\n","	secte.actions(aj)\n	grottes.actions(j,aj)\n"),
("	if quotidien.demander(k,a,j): return\n","	if k == \"grotte\":\n		grottes.demander(j, a)\n		return\n	if quotidien.demander(k,a,j): return\n"),
("func wendigo_mort() -> void:","@rpc(\"authority\", \"call_local\", \"reliable\")\nfunc _grotte(id: int, n: int, entre: int) -> void: grottes.passer(id, n, entre)\nfunc wendigo_mort() -> void:"),
("	o.x = clampf(o.x, -205, 205)\n	o.z = clampf(o.z, -205, 205)\n","	if not Grottes.dans(o):\n		o.x = clampf(o.x, -205, 205)\n		o.z = clampf(o.z, -205, 205)\n"),
("func _process(dt: float) -> void:\n	if not interface or not interface.prete: return\n","var grottes: Grottes\nfunc _process(dt: float) -> void:\n	if not interface or not interface.prete: return\n"))
rep('wendigo.gd',("	if etat in [\"film\",\"mort\"] or not partie.hote(): return\n","	if etat in [\"film\",\"mort\",\"grotte\"] or not partie.hote(): return\n"),
("	if etat==\"saute\": animer(dt); return\n","	if etat==\"grotte\": return\n	if etat==\"saute\": animer(dt); return\n"),
("	elif f > 16. or sens.hasard.randf() < .3: but","	elif etat==\"grotte\": partie.grottes.chasse.blesse()\n	elif f > 16. or sens.hasard.randf() < .3: but"))
rep('partie.gd',("if d < 0","if d < 0")) if False else None
print('ok')
