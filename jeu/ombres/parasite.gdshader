shader_type canvas_item;
render_mode unshaded;
// Signal perdu : la bande se vide.
uniform float force=0.; float h(vec2 p){vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
void fragment(){float t=floor(TIME*30.);vec2 q=floor(FRAGCOORD.xy/vec2(3.,2.));float n=h(q+t*17.3);float l=h(vec2(floor(UV.y*90.),t));float b=smoothstep(.90,1.,sin(UV.y*5.+TIME*7.)*.5+.5);vec3 c=vec3(n*n*(.35+.5*l)+b*.16)*vec3(.92,1.,1.05);COLOR=vec4(c,force);}
