shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Vieil os : ivoire terni, veines brunes, crasse dans les creux, fines fentes de gel.
uniform vec3 teinte=vec3(.60,.52,.40); uniform float sang=0.; varying vec3 r;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){r=VERTEX;}
void fragment(){
 float a=b3(r*21.),b=b3(r*67.),c=b3(r*vec3(160.,60.,160.));float fente=1.-smoothstep(.0,.030,abs(b3(r*vec3(38.,14.,38.)+3.*a)-.5));fente*=smoothstep(.45,.65,b3(r*11.+5.));
 vec3 k=teinte*(.62+.45*a+.22*c);k=mix(k,k*vec3(.55,.42,.30),smoothstep(.45,.75,b3(r*9.+2.))*.75);k=mix(k,vec3(.035,.026,.020),fente*.8);k=mix(k,vec3(.13,.012,.009),sang*smoothstep(.35,.7,a*.6+b*.4));
 ALBEDO=k;ROUGHNESS=mix(.48,.78,b);SPECULAR=.38;vec3 g=vec3(b3(r*70.+vec3(.5,0.,0.))-b,b3(r*70.+vec3(0.,.5,0.))-b,b3(r*70.+vec3(0.,0.,.5))-b);if(!FRONT_FACING){NORMAL=-NORMAL;ALBEDO*=.35;}NORMAL=normalize(NORMAL-.35*g-.5*fente*g);
}
