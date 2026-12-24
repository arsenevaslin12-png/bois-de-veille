shader_type spatial;
render_mode cull_disabled;
#include "commun.gdshaderinc"
// La source chaude et l'étang gelé. La glace noire laisse voir le fond, les fissures plongent dessous.
uniform bool gele=false;
uniform vec2 trou=vec2(0.);
uniform sampler2D relief:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D dentelle:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cristaux:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fond:hint_depth_texture,filter_nearest;
uniform sampler2D ecran:hint_screen_texture,filter_linear_mipmap;
varying vec3 monde;
void vertex(){monde=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float loin(vec2 uv,mat4 inv){vec4 p=inv*vec4(uv*2.-1.,textureLod(fond,uv,0.).r,1.);return -p.z/p.w;}
float fente(vec2 p,float l){ // réseau de fissures : bords de cellules
	vec2 i=floor(p),f=fract(p);float d1=9.,d2=9.;
	for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 c=vec2(float(x),float(y));vec2 r=c+vec2(h21(i+c),h21(i+c+37.))*.86-f;float d=dot(r,r);if(d<d1){d2=d1;d1=d;}else if(d<d2)d2=d;}
	return 1.-smoothstep(0.,l,sqrt(d2)-sqrt(d1));
}
void fragment(){
	vec2 p=monde.xz;
	float dc=-VERTEX.z;
	vec4 cr=texture(cristaux,p*.47);
	float voile=texture(dentelle,p*.13+.2).b;
	float d=distance(p,trou)+.10*(cr.b-.5);
	float g=gele?smoothstep(.36,.39,d):0.;
	vec2 a=texture(relief,p*.39+vec2(.02,.036)*TIME).xy+texture(relief,p*.68-vec2(.026,.013)*TIME).xy-1.;
	vec2 on=a*(gele?.14:.24)*(1.-g)+(cr.rg-.5)*.05*g;
	float prof=max(0.,loin(SCREEN_UV,INV_PROJECTION_MATRIX)-dc);
	vec3 n=normalize(vec3(on.x,1.,on.y));
	vec3 nv=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	vec2 suv=SCREEN_UV+(nv.xy-normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz).xy)*.10*clamp(prof*2.,0.,1.);
	float pr=loin(suv,INV_PROJECTION_MATRIX)-dc;
	if(pr<0.){suv=SCREEN_UV;pr=prof;}
	vec3 lit=textureLod(ecran,suv,g*1.5).rgb;
	vec3 absorbe=exp(-pr*mix(gele?vec3(3.,1.2,1.):vec3(1.9,.55,.62),vec3(3.6,1.5,1.15),g));
	// Trois profondeurs de fissures : la vue rasante les décale, la glace a une épaisseur.
	vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
	vec2 glisse=v.xz/max(.25,v.y);
	float tord=.23*(texture(cristaux,p*.21).r-.5);
	float f0=fente(p*.52+tord,.016)*.9;
	float f1=fente((p-glisse*.05)*.52+tord,.045)*.45;
	float f2=fente((p-glisse*.12)*1.13+4.+tord,.05)*.22;
	float bulles=smoothstep(.80,.86,texture(dentelle,(p-glisse*.07)*1.9).b)*.35;
	float neige=gele?smoothstep(.50,.84,voile+.16*(cr.b-.5)+.22*smoothstep(.70,1.,length(UV*2.-1.))):0.;
	vec3 glace=vec3(.030,.082,.100)+vec3(.55,.70,.76)*clamp(f0+f1+f2+bulles,0.,1.);
	glace=mix(glace,vec3(.84,.88,.93)*(.82+.30*cr.b),neige);
	float bord=gele?(1.-smoothstep(.39,.50,d))*g:0.;
	glace=mix(glace,vec3(.58,.75,.82),bord*.8);
	vec3 eau=gele?vec3(.006,.030,.036):vec3(.030,.115,.105);
	float opaque=max(neige,clamp(f0+f1+bord,0.,1.)*.7)*g;
	float fres=pow(1.-clamp(dot(nv,VIEW),0.,1.),5.);
	ALBEDO=mix(eau*(1.-absorbe)*1.5,glace,g);
	EMISSION=lit*absorbe*(1.-opaque)*(1.-.7*fres)*mix(1.,.72,g);
	vec3 rugueux=normalize(vec3(on.x+(cr.r-.5)*.9*neige,1.,on.y+(cr.g-.5)*.9*neige));
	NORMAL=normalize((VIEW_MATRIX*vec4(rugueux,0.)).xyz);
	ROUGHNESS=mix(.05,mix(.11+.16*cr.b,.90,neige),g);
	SPECULAR=mix(.52,mix(.50,.25,neige),g);
	ALPHA=smoothstep(.0,.02,prof)*(1.-smoothstep(.95,1.,length(UV*2.-1.)));
}
