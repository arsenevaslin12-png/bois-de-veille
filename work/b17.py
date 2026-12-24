from ed import ed
ed('ombres/eau.gdshader',
('	float ecume=smoothstep(1.02-force*.62,1.26-force*.50,tissu+.42)*','	float raide=smoothstep(.45,.95,COLOR.r);\n	float ecume=smoothstep(1.02-force*.62+.38*raide,1.26-force*.50+.26*raide,tissu+.42)*'),
('	ALPHA=max(smoothstep(.0,.022,prof),glace*smoothstep(.0,.004,prof));','	ALPHA=max(smoothstep(.0,.022,prof),glace*smoothstep(.0,.004,prof))*(1.-raide*smoothstep(.80,.97,abs(UV.x)+.35*(filets-.5)));'))
