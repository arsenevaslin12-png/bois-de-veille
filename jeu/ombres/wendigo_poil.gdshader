shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx,depth_draw_opaque;
// Pelage en coquilles : mèches collées, couchées par la gravité et le vent, qui se balancent.
uniform float couche=0.; uniform sampler2D couleur:source_color,filter_linear_mipmap; varying vec3 r; varying vec3 dens; varying vec3 rn;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){
 r=CUSTOM0.xyz;dens=COLOR.rgb;float l=dens.g*1.4*.058*(.6+.8*b3(r*6.));
 vec3 bas=(inverse(MODEL_MATRIX)*vec4(0.,-1.,0.,0.)).xyz;float t=couche;
 vec3 vent=vec3(sin(TIME*1.7+r.y*5.+r.z*3.),0.,cos(TIME*1.3+r.x*6.))*.10;
 VERTEX+=normalize(NORMAL*(1.05-t*.35)+normalize(bas)*t*.95+vent*t)*l*t;
}
void fragment(){
 if(dens.r<.05)discard;
 float meche=b3(r*vec3(46.,34.,46.));vec3 q=(r+(b3(r*19.)-.5)*.02*couche)*vec3(235.,80.,235.);vec3 i=floor(q);vec3 f=fract(q)-.5;
 float h=h31(i)*(.35+.9*meche);float d=length(f.xz);
 if(h<couche*.86||d>.62*(1.-couche*.78)||h31(i+3.)>dens.r*1.35)discard;
 vec3 racine=texture(couleur,UV).rgb*.22;float ton=h31(floor(q/vec3(5.,3.,5.)));
 vec3 pointe=mix(vec3(.050,.041,.035),vec3(.112,.091,.072),ton*ton)*(.6+.7*meche);
 ALBEDO=mix(racine+vec3(.008,.006,.005),pointe,couche*couche*.9+.1);ALBEDO=mix(ALBEDO,vec3(.09,.008,.006),smoothstep(.35,.75,dens.b)*.7);
 vec3 haut=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);float n=smoothstep(.45,.85,haut.y)*smoothstep(.55,1.,couche)*smoothstep(.45,.7,b3(r*30.));
 ALBEDO=mix(ALBEDO,vec3(.66,.71,.78),n*.55);
 ROUGHNESS=.72;SPECULAR=.22;AO=.18+.82*couche;AO_LIGHT_AFFECT=.75;
}
