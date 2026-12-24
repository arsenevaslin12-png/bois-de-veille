shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_back,diffuse_burley;
// Une peau de glace sur les morts : givre partout, neige sur ce qui regarde le ciel.
instance uniform float force=1.; varying vec3 r;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){r=VERTEX;VERTEX+=NORMAL*.0025;}
void fragment(){vec3 h=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);float a=b3(r*38.),b=b3(r*130.),c=b3(r*9.);
 float neige=smoothstep(.22,1.02,h.y+.42*(a-.5)+.30*(c-.5));float g=.08+.40*smoothstep(.25,.95,a*.55+b3(r.zxy*71.+3.)*.45);
 ALBEDO=mix(vec3(.58,.61,.64),vec3(.80,.84,.90),neige);ALPHA=clamp(max(g,neige*.97)*force,0.,1.);ROUGHNESS=mix(.42,.85,neige);SPECULAR=.45;NORMAL=normalize(NORMAL+.35*(vec3(b,b3(r*130.+7.),b3(r*130.+13.))-.5));}
