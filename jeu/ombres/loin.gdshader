shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_burley;
#include "commun.gdshaderinc"
varying vec3 w; varying vec3 n;
void vertex(){w=VERTEX;n=NORMAL;}
void fragment(){float b=fbm(w.xz*.012),f=bruit(w.xz*.14);float pe=smoothstep(.80,.60,normalize(n).y+(b-.5)*.25);vec3 c=mix(vec3(.84,.88,.95)*(.9+.14*b),vec3(.22,.21,.22)*(.6+.8*f),pe*smoothstep(250.,900.,w.y));float fo=smoothstep(.12,.45,COLOR.r+(f-.5)*.35);c=mix(c,vec3(.050,.072,.052)*(.6+.9*f),fo*.92);ALBEDO=c;ROUGHNESS=.95;SPECULAR=.1;NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n+vec3(f-.5,0.,b-.5)*.25),0.)).xyz);}
