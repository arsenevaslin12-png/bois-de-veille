from ed import ed
ed('ombres/eau.gdshader',
('	float ecume=smoothstep(1.02-force*.72,1.20-force*.60,tissu+.48)*smoothstep(.05,.35,force);\n','''	// Dans la pente raide l'eau tombe en filets : on garde des veines sombres entre les nappes blanches.
	float filets=mix(texture(dentelle,u1*vec2(1.9,.15)).b,texture(dentelle,u2*vec2(1.9,.15)).b,w)*.6+mix(texture(dentelle,u1*vec2(4.6,.34)+.5).b,texture(dentelle,u2*vec2(4.6,.34)+.5).b,w)*.4;
	tissu=mix(tissu,filets,smoothstep(.45,.95,COLOR.r));
	force=min(force,.92);
	float ecume=smoothstep(1.02-force*.62,1.26-force*.50,tissu+.42)*smoothstep(.05,.35,force);
'''),
('	float neigeuse=smoothstep(seuil+.05,seuil+.26,x+(cr.b-.5)*.3);\n','	float neigeuse=smoothstep(seuil+.03,seuil+.40,x+(cr.b-.5)*.16);\n'),
('vec3(.80,.87,.91),ecume)','vec3(.80,.87,.91)*(.62+.55*tissu),ecume)'))
ed('ombres/vasque.gdshader',('smoothstep(.54,.74,voile+.30*(cr.b-.5)+','smoothstep(.50,.84,voile+.16*(cr.b-.5)+'))
