from ed import ed
ed('ombres/sol.gdshader',
('	float e=pres?epaisseur(p,trace(p)):','''	vec4 tv=vec4(0.);
	if(pres){ // la maille suit le creux moyen, le dessin fin vient de l'éclairage
		vec2 m=vec2(.055,0.);
		tv=trace(p)*.28+(trace(p+m)+trace(p-m)+trace(p+m.yx)+trace(p-m.yx))*.18;
	}
	float e=pres?epaisseur(p,tv):'''),
('/.042+gn*.35,.75*tout_pres);','/.042*.62+gn*.35,.75*tout_pres);'))
ed('scripts/partie.gd',('empreinte(o, r, genre, clampf(e * .85, .06, .28))','empreinte(o, r, genre, clampf(e * .7, .05, .20 if genre == "wendigo" else .13))'))
ed('scripts/joueur.gd',('"botte" if k == 1 else "botte_g", d)','"botte" if k == 1 else "botte_g", minf(d, .19))'))
ed('outils/contact.gd',('S[1] - d * 4.5, atan2(-d.x, -d.z)','S[1] + d * 1.5, atan2(d.x, d.z) + PI + PI * .5'),('await vue.call(j.global_position - d * 2.2,','await vue.call(j.global_position - (-j.global_basis.z) * 1.6,'))
