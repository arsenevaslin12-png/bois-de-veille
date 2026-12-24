from ed import ed
ed('scripts/partie.gd',('	neige.resolution = 1024\n','	neige.resolution = 2048\n	neige.kick_burst = 14\n	neige.kick_clump_size = .03\n'),
('func pas_bete(o: Vector3, r: float, larg: float, lon: float, v: float) -> void:\n','''## Une vraie empreinte : coussinet et doigts, deux onglons, ou talon et semelle. Le bord se soulève un peu.
func empreinte(o: Vector3, r: float, genre: String, fond: float) -> void:
	var av := Vector3(sin(r), 0, cos(r))
	var co := Vector3(cos(r), 0, -sin(r))
	var y := monde.sol(o.x, o.z)
	var poser_ := func(x: float, z: float, l: float, h: float, p: float, a := 0.) -> void:
		var q := o + co * x + av * z
		neige.add_footprint(Vector3(q.x, y, q.z), r + a, l, h, p, .30, .16, .30)
	match genre:
		"wendigo":
			poser_.call(0., -.02, .066, .085, fond)
			for i in 4:
				var a := (i - 1.5) * .30
				poser_.call(sin(a) * .135, .10 + cos(a) * .055, .021, .058, fond * .92, a)
				poser_.call(sin(a) * .185, .185 + cos(a) * .055, .010, .030, fond * .55, a)
		"cerf", "sanglier":
			var k := 1. if genre == "cerf" else .75
			for s in [-1., 1.]: poser_.call(.026 * s * k, 0., .021 * k, .052 * k, fond, .10 * s)
			if fond > .16: for s in [-1., 1.]: poser_.call(.032 * s * k, -.085 * k, .012, .016, fond * .7)
		"loup", "renard":
			var k := 1. if genre == "loup" else .60
			poser_.call(0., -.022 * k, .032 * k, .027 * k, fond)
			for i in 4: poser_.call((i - 1.5) * .027 * k, (.042 if i in [1, 2] else .020) * k, .013 * k, .020 * k, fond * .9)
		"botte", "botte_g":
			var s := -1. if genre == "botte_g" else 1.
			poser_.call(0., -.088, .040, .048, fond)
			poser_.call(.008 * s, .062, .052, .098, fond * .94, .05 * s)
func pas_bete(o: Vector3, r: float, larg: float, lon: float, v: float, genre := "") -> void:
'''),
('	neige.add_footprint(Vector3(o.x, monde.sol(o.x, o.z), o.z), r, larg, lon, .26)\n','	if genre != "": empreinte(o, r, genre, clampf(e * .85, .06, .28))\n	else: neige.add_footprint(Vector3(o.x, monde.sol(o.x, o.z), o.z), r, larg, lon, .26)\n'))
ed('scripts/wendigo_corps.gd',('w.partie.pas_bete(m, w.rotation.y, .085, .15, w.v)','w.partie.pas_bete(m, w.rotation.y, .085, .15, w.v, "wendigo")'))
ed('scripts/bete.gd',('.027+S.rayon*.093,v)','.027+S.rayon*.093,v,espece if espece!="lievre" else "")'))
ed('scripts/secte.gd',('p.pas_bete(o.position,o.rotation.y,.105,.27,a.v)','p.pas_bete(o.position,o.rotation.y,.105,.27,a.v)'))
ed('scripts/joueur.gd',
('d := clampf(1. - (f.y - .03 - g) / e, 0., 1.) * .3; if d > .01: partie.neige.add_footprint(Vector3(f.x, g, f.z), rotation.y, .062, .155, d)\n','''d := clampf(1. - (f.y - .03 - g) / e, 0., 1.) * .3
		# Le pied qui avance ne fait que rayer la poudreuse ; le pied posé imprime talon et semelle.
		var va: float = Vector2(f.x - pied_avant[k].x, f.z - pied_avant[k].z).length() / maxf(get_physics_process_delta_time(), .004)
		pied_avant[k] = f
		if d < .01: continue
		if va < .9: partie.empreinte(Vector3(f.x, g, f.z), rotation.y + PI, "botte" if k == 1 else "botte_g", d)
		elif d > .10: partie.neige.add_footprint(Vector3(f.x, g, f.z), rotation.y, .040, .070, (d - .09) * .8)
'''),
('int(4 + s * 2.4))','int(6 + s * 3.2))'),
('func empreintes(dedans: bool','var pied_avant := [Vector3.ZERO, Vector3.ZERO]\nfunc empreintes(dedans: bool'))
ed('scripts/lieux.gd',('lerpf(.38, 1., nuit)','lerpf(.13, 1., nuit)'))
ed('scripts/monde.gd',('fin.subdivide_width = 255; fin.subdivide_depth = 255','fin.subdivide_width = 383; fin.subdivide_depth = 383'))
ed('ombres/sol.gdshader',
('/.122*detail;\n	}\n','''/.122*detail;
		// Bord net des empreintes, lu au plus près.
		float tout_pres=1.-smoothstep(4.,11.,dc);
		if(tout_pres>0.&&t.r+t.g>.002){
			vec2 s=vec2(.021,0.);
			vec4 a1=trace(p-s),a2=trace(p+s),b1=trace(p-s.yx),b2=trace(p+s.yx);
			float k=clamp(lit.r*.5/snow_depth,0.,1.);
			gn=mix(gn,vec2((a1.g-a2.g)*1.-(a1.r-a2.r)*k,(b1.g-b2.g)-(b1.r-b2.r)*k)/.042+gn*.35,.75*tout_pres);
		}
	}
'''),
('	ROUGHNESS=mix(mix(rug,.74+.10*cr.b,poudre),.16,brille);\n	SPECULAR=mix(mix(.28,.42,poudre),1.,brille);','	ROUGHNESS=mix(mix(rug,.90+.06*cr.b,poudre),.16,brille); // la neige diffuse, elle ne reflète pas\n	SPECULAR=mix(mix(.28,.24,poudre),1.,brille);'))
