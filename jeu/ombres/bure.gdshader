shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Laine épaisse et vieille : trame visible, taches, boue séchée vers l'ourlet, givre pris sur les épaules.
uniform sampler2D laine:source_color,filter_linear_mipmap_anisotropic,repeat_enable; uniform sampler2D laine_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 teinte=vec3(.10,.085,.07); uniform float givre=.6; varying vec3 r;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){r=VERTEX;}
void fragment(){
 vec2 u=UV*7.;vec3 t=texture(laine,u).rgb;float l=dot(t,vec3(.33));float tache=b3(r*4.3)*.6+b3(r*13.)*.4;
 vec3 c=teinte*(.45+1.5*l)*mix(.62,1.25,tache);float boue=smoothstep(.95,.50,r.y+.16*(b3(r*9.)-.5));c=mix(c,vec3(.085,.062,.042)*(.6+.8*b3(r*31.)),boue*.62);
 vec3 h=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);float g=smoothstep(.40,.86,h.y+.30*(b3(r*17.)-.5))*smoothstep(.36,.62,b3(r*43.)*.5+tache*.5)*givre;float colle=smoothstep(.60,.22,r.y)*smoothstep(.40,.85,b3(r*15.)*.6+b3(r*47.)*.4)*givre*.6;
 c=mix(c,vec3(.62,.67,.74),max(g,colle*.8)*.85);ALBEDO=c;ROUGHNESS=mix(.95,.82,g);SPECULAR=.16;NORMAL_MAP=texture(laine_n,u).rgb;NORMAL_MAP_DEPTH=1.1;if(!FRONT_FACING){NORMAL=-NORMAL;ALBEDO*=.45;}
}
