shader_type spatial;
// Pierre numérisée posée sous terre : même teinte et même humidité que les parois.
uniform sampler2D roche:source_color,filter_linear_mipmap_anisotropic; uniform sampler2D roche_n:hint_normal,filter_linear_mipmap_anisotropic;
varying vec3 w; varying float haut;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-vec3(600.,60.,0.);haut=normalize(mat3(MODEL_MATRIX)*NORMAL).y;}
void fragment(){vec3 a=texture(roche,UV).rgb;float l=dot(a,vec3(.3,.5,.2));float g=b3(w*.7),m=b3(w*3.1);vec3 c=mix(vec3(l),a,.30)*mix(vec3(.60,.58,.56),vec3(.78,.68,.56),g);float hum=smoothstep(.45,.75,b3(w*1.3+4.));c*=1.-.40*hum;c=mix(c,c*vec3(.72,.62,.50)+.01,smoothstep(.5,.95,haut)*.6);ALBEDO=c*(.85+.3*m);ROUGHNESS=mix(.88,.38,hum);SPECULAR=.45;NORMAL_MAP=texture(roche_n,UV).rgb;NORMAL_MAP_DEPTH=1.15;}
