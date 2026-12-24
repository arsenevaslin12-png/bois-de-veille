shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx,depth_draw_opaque,shadows_disabled;
// Vrai poil : des couches fines traversées de milliers de mèches, couchées dans le sens du pelage.
uniform float couche=0.; uniform sampler2D couleur:source_color,filter_linear_mipmap; uniform float finesse=430.; uniform float couche_max=1.; uniform vec3 pointe=vec3(1.25,1.18,1.08); uniform float raide=0.; uniform vec3 teinte=vec3(1.); uniform float peinte=0.;
instance uniform vec4 plaie=vec4(0.);
varying vec3 r; varying float lg; varying vec3 vc;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){
 r=CUSTOM0.xyz;lg=CUSTOM0.w;vc=mix(vec3(1.),COLOR.rgb,peinte);float t=couche;float touffe=b3(r*24.);float l=lg*(.62+.62*touffe);vec3 bas=normalize((inverse(MODEL_MATRIX)*vec4(0.,-1.,0.,0.)).xyz);
 vec3 ecart=vec3(b3(r*31.)-.5,b3(r*31.+7.)-.5,b3(r*31.+13.)-.5);vec3 vent=vec3(sin(TIME*2.1+r.z*9.+r.y*6.),0.,cos(TIME*1.7+r.x*8.))*.05;
 VERTEX+=(NORMAL*(1.-.42*t*(1.-raide))+TANGENT*(.55+.75*t)*(1.-.6*raide)+bas*t*t*.42*(1.-raide)+ecart*t*.75+vent*t)*l*t;
}
void fragment(){
 if(lg<.0012)discard;if(plaie.w>0.&&length((r-plaie.xyz)*vec3(.55,1.,.85))/plaie.w+.55*(b3(r*13.)-.5)<.97)discard;
 vec3 q=(r+(b3(r*52.)-.5)*.010*couche)*finesse;vec3 i=floor(q),f=fract(q)-.5;float a=h31(i),m=b3(r*70.);
 float d=length(f-(vec3(h31(i+1.7),h31(i+4.1),h31(i+8.3))-.5)*.45);float haut=a*(.52+.62*m);
 if(haut<couche*.90||d>.60*(1.-.72*couche))discard;
 vec3 c=texture(couleur,UV).rgb*teinte*vc;float ton=h31(floor(q*.21)+2.);float lum=mix(.46,1.10,smoothstep(0.,.75,couche));c*=lum*(.80+.42*ton);c=mix(c,c*pointe,couche*couche);
 vec3 dessus=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);float n=smoothstep(.55,.9,dessus.y)*smoothstep(.45,1.,couche)*smoothstep(.52,.74,b3(r*17.)*.6+m*.4);
 if(plaie.w>0.)c=mix(c,vec3(.16,.012,.010),.75*(1.-smoothstep(1.,1.9,length(r-plaie.xyz)/plaie.w+.5*(b3(r*15.)-.5))));
 ALBEDO=mix(c,vec3(.68,.73,.80),n*.62);ROUGHNESS=.66;SPECULAR=.24;AO=.28+.72*couche;AO_LIGHT_AFFECT=.65;
 if(!FRONT_FACING)NORMAL=-NORMAL;NORMAL=normalize(NORMAL+.35*(vec3(h31(i+3.),h31(i+5.),h31(i+6.))-.5));
}
