p='../jeu/ombres/eau.gdshader'; s=open(p,encoding='utf8').read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:70]); s=s.replace(a,b)
r("pierre*(.10+clair*1.05)*(1.+1.1*caustique*exp(-pr*2.))","pierre*(.03+clair*.42)*(1.+.8*caustique*exp(-pr*2.))")
r("*mix(.72,1.75,rapide);","*mix(1.05,2.3,rapide);\n	// La peau de l'eau : de longues rides en travers du courant, brisées par les galets.\n	float ride=sin(UV.y*15.-TIME*5.5*vit+2.6*sin(UV.x*3.+UV.y*.9)+3.*a.x)+.6*sin(UV.y*27.-TIME*9.*vit+4.*b.y);\n	vagues+=vec2(.10*b.x,.20*ride)*mix(.35,1.,rapide)*detail;")
r("vec3 absorbe=exp(-pr*vec3(3.1,1.25,1.15));","vec3 absorbe=exp(-pr*vec3(4.2,2.1,2.0));")
open(p,'w',encoding='utf8',newline='\n').write(s)
t=open('../jeu/outils/gros_plans.gd',encoding='utf8').read()
t=t.replace("	var a: Array = l[272]\n	var b: Array = l[278]\n","""	var gue := 272
	var note := 1e9
	for i in range(10, l.size() - 10):
		var q := Vector2(l[i][0], l[i][1])
		var dd := (Vector2(l[i + 3][0], l[i + 3][1]) - q).normalized().orthogonal()
		var x := absf(l[i + 2][2] - l[i - 2][2]) * 3.
		for k in [-6., -4., -2.5, 2.5, 4., 6.]: x += absf(P.monde.sol(q.x + dd.x * k, q.y + dd.y * k) - l[i][2]) + (3. if P.troncs(Vector3(q.x + dd.x * k, 0, q.y + dd.y * k), 1.).size() else 0.)
		if x < note: note = x; gue = i
	print("GUE ", gue, " ", note)
	var a: Array = l[gue]
	var b: Array = l[gue + 6]
""")
open('../jeu/outils/gros_plans.gd','w',encoding='utf8',newline='\n').write(t)
