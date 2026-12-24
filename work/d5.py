from ed import ed
import re
f='../jeu/scripts/grottes.gd'; t=open(f,encoding='utf8',newline='').read().replace('\r\n','\n')
a=t.index("	# éboulis au pied des parois\n"); b=t.index("func _lueur(")
t=t[:a]+'''	# pierres numérisées, tombées des plafonds ou prises dans les parois
	var pierres := FileAccess.get_file_as_bytes("res://carte/grotte_roches.bin").to_float32_array()
	for i in pierres.size() / 8:
		var k := i * 8
		var o := Outils.modele(PIERRES[int(pierres[k + 7])])
		add_child(o)
		o.position = ORIGINE + Vector3(pierres[k], pierres[k + 1], pierres[k + 2])
		o.rotation = Vector3(pierres[k + 5], pierres[k + 4], pierres[k + 6])
		for m in Outils.mailles(o):
			var l := m.get_aabb().get_longest_axis_size() * m.scale.x
			o.scale = Vector3.ONE * pierres[k + 3] * 1.7 / maxf(.05, l)
			m.visibility_range_end = 24. + 30. * pierres[k + 3]
			m.material_override = _pierre(m)

const PIERRES := ["namaqualand_boulder_04", "namaqualand_boulder_02", "namaqualand_boulder_05", "namaqualand_boulder_06", "rock_07", "rock_09"]
var _pierres := {}
func _pierre(m: MeshInstance3D) -> ShaderMaterial: # le relief du relevé, la couleur de la grotte
	var b := m.mesh.surface_get_material(0) as BaseMaterial3D
	if not _pierres.has(b):
		var s := ShaderMaterial.new()
		s.shader = load("res://ombres/pierre_grotte.gdshader")
		s.set_shader_parameter("roche", b.albedo_texture)
		s.set_shader_parameter("roche_n", b.normal_texture)
		_pierres[b] = s
	return _pierres[b]

'''+t[b:]
open(f,'w',encoding='utf8',newline='').write(t)
open('../jeu/ombres/pierre_grotte.gdshader','w',encoding='utf8',newline='\n').write('''shader_type spatial;
// Pierre numérisée posée sous terre : même teinte et même humidité que les parois.
uniform sampler2D roche:source_color,filter_linear_mipmap_anisotropic; uniform sampler2D roche_n:hint_normal,filter_linear_mipmap_anisotropic;
varying vec3 w; varying float haut;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;haut=normalize(mat3(MODEL_MATRIX)*NORMAL).y;}
void fragment(){vec3 a=texture(roche,UV).rgb;float l=dot(a,vec3(.3,.5,.2));float g=b3(w*.7),m=b3(w*3.1);vec3 c=mix(vec3(l),a,.30)*mix(vec3(.60,.58,.56),vec3(.78,.68,.56),g);float hum=smoothstep(.45,.75,b3(w*1.3+4.));c*=1.-.40*hum;c=mix(c,c*vec3(.72,.62,.50)+.01,smoothstep(.5,.95,haut)*.6);ALBEDO=c*(.85+.3*m);ROUGHNESS=mix(.88,.38,hum);SPECULAR=.45;NORMAL_MAP=texture(roche_n,UV).rgb;NORMAL_MAP_DEPTH=1.15;}
''')
# la roche des parois : teintes plus tranchées, joints sombres, coulures, et une glace qui a de la profondeur
g='../jeu/ombres/grotte.gdshader'; s=open(g,encoding='utf8').read()
s=s.replace("vec3 a=tri(roche,w*.42,b).rgb,c=tri(fond,w*.62,b).rgb;vec3 na=trin(roche_n,w*.42,b,n),nc=trin(fond_n,w*.62,b,n);","vec3 a=mix(tri(roche,w*.42,b).rgb,tri(roche,w.yzx*1.31+.37,b.yzx).rgb,.36),c=tri(fond,w*.62,b).rgb;vec3 na=normalize(trin(roche_n,w*.42,b,n)*.62+trin(roche_n,w*1.31,b,n)*.38),nc=trin(fond_n,w*.62,b,n);")
i=s.index(" float gl=smoothstep(.30,.65"); j=s.index(" if(dehors>.5)")
s=s[:i]+''' float gl=smoothstep(.30,.65,COLOR.r+.35*(g2-.5));
 if(gl>.01){ // la glace : on voit à travers la surface, des fractures à trois profondeurs, des bulles, puis la roche sombre
  vec3 vue=normalize((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD);vec3 ic=mix(vec3(.030,.085,.105),vec3(.085,.19,.22),g1);float voile=0.;
  for(int k=0;k<3;k++){float p=.06+.17*float(k);vec3 q=w+vue*p;vec3 wq=q+(vec3(b3(q*5.),b3(q*5.+11.),b3(q*5.+23.))-.5)*.42;float f=abs(b3(wq*vec3(1.5,.62,1.5)+float(k)*7.)-.5);float fine=abs(b3(wq*vec3(4.1,1.7,4.1)+float(k)*3.)-.5);float fr=1.-smoothstep(0.,.010,f);fr+=.45*(1.-smoothstep(0.,.012,fine))*smoothstep(.5,.7,b3(q*.8+3.));voile+=fr*exp(-p*4.5)*.5;voile+=.30*smoothstep(.71,.80,b3(q*21.))*smoothstep(.55,.75,b3(q*1.6+9.))*exp(-p*5.);}
  ic+=vec3(.30,.44,.48)*voile;float givre=smoothstep(.62,.95,n.y+.25*(g3-.5))+.55*smoothstep(.60,.80,b3(w*2.1)*.7+g3*.3);givre=clamp(givre,0.,1.);ic=mix(ic,vec3(.50,.57,.62),givre*.75);
  vec3 onde=normalize(n+.30*vec3(b3(w*2.2)-.5,b3(w*2.2+9.)-.5,b3(w*2.2+17.)-.5)+.10*vec3(b3(w*9.)-.5,b3(w*9.+9.)-.5,b3(w*9.+17.)-.5));
  alb=mix(alb,ic,gl);rug=mix(rug,mix(.06,.72,givre),gl);nn=normalize(mix(nn,onde,gl));BACKLIGHT=vec3(.03,.07,.09)*gl;}
'''+s[j:]
s=s.replace("ALBEDO=alb;ROUGHNESS=","alb*=mix(.35,1.,smoothstep(.02,.45,COLOR.a));ALBEDO=alb;ROUGHNESS=")
open(g,'w',encoding='utf8',newline='\n').write(s)
p='../jeu/outils/gros_plans.gd'; t=open(p,encoding='utf8').read(); a=t.index("	var noms: Array = g.points.keys()"); b=t.index("func secte()")
t=t[:a]+'''	l.light_energy = 3.2
	l.position = Vector3(.2, -.25, -.1)
	var n := 0
	for k in g.plan.chemins:
		var c: Array = g.plan.chemins[k].points
		for u in [.25, .62]:
			var i := int(u * (c.size() - 1))
			var a := g.local_(c[i][0], c[i][1])
			var b := g.local_(c[mini(i + 3, c.size() - 1)][0], c[mini(i + 3, c.size() - 1)][1])
			if a.distance_to(b) < .5: b = a + Vector3(1, 0, 0)
			cam.global_position = a + Vector3.UP * minf(1.55, g.plafond(a.x, a.z) * .62)
			cam.look_at(b + Vector3.UP * minf(1.3, g.plafond(b.x, b.z) * .5) + (b - a).normalized())
			cam.fov = 78.
			P.moi.global_position = a
			await e.img(6)
			await e.photo("gp-tunnel-%02d-%s" % [n, k])
			n += 1
	for k in g.plan.salles:
		var s: Array = g.plan.salles[k]
		var a := g.local_(s[0] - s[3] * .55, s[1] - s[4] * .4)
		cam.global_position = a + Vector3.UP * 1.6
		cam.look_at(g.local_(s[0] + s[3] * .3, s[1] + s[4] * .2) + Vector3.UP * 1.4)
		P.moi.global_position = a
		await e.img(6)
		await e.photo("gp-tunnel-%02d-%s" % [n, k])
		n += 1
	l.queue_free()
	cam.environment = null
'''+t[b:]
open(p,'w',encoding='utf8',newline='\n').write(t)
