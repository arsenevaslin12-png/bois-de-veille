shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Chaque pièce de bois du chalet montre une seule vraie planche photographiée, choisie au hasard :
// plus jamais des planches dessinées dans la planche. chalet.py range les pièces sur 13 rangs d'UV.
#include "commun.gdshaderinc"
uniform sampler2D tex:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D nor:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D arm:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grains:filter_linear_mipmap,repeat_enable;
uniform float joints[10];          // bords des planches dans la photo
uniform int nb=9;
uniform float tuile=1.5;           // largeur photographiée, en mètres
uniform float ech=.55;             // UV par mètre dans le modèle
uniform float coupe=0.;            // longueur des lames ; 0 = d'un seul tenant
uniform vec3 teinte:source_color=vec3(1.);
uniform float gris=.0;
uniform float ecart=.10;           // différence de ton d'une lame à l'autre
uniform float cire=0.;             // sol ciré par les pas
uniform float relief=1.;
uniform float suie=0.;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float rang=floor(UV.y*13.);
	float t=clamp((fract(UV.y*13.)-.08)/.84,0.,1.);   // en travers de la lame
	float s=UV.x/ech;                                  // le long, en mètres
	float bout=0.,morceau=0.,clou=0.;
	if(coupe>0.){
		float q=s/coupe+h21(vec2(rang*7.+3.,11.));
		morceau=floor(q);
		float x=(q-morceau)*coupe;
		float b=min(x,coupe-x);
		bout=1.-smoothstep(.0005,.0024,b);
		vec2 c=vec2(b-.022,(abs(t-.5)-.29)*.17);
		clou=1.-smoothstep(.0021,.0034,length(c));
	}
	float r=h21(vec2(rang*13.+5.,morceau*3.+floor(s*.0)+29.));
	float r2=h21(vec2(rang*5.+71.,morceau*11.+7.));
	int k=int(r*float(nb))%nb;
	float a=joints[k],z=joints[k+1];
	float m=(z-a)*.075;
	bool envers=r2>.5;
	float v=mix(a+m,z-m,envers?1.-t:t);
	vec2 u=vec2(s/tuile+r2*7.31,v);
	vec2 dx=vec2(dFdx(UV.x)/ech/tuile,dFdx(UV.y)*13./.84*(z-a));
	vec2 dy=vec2(dFdy(UV.x)/ech/tuile,dFdy(UV.y)*13./.84*(z-a));
	vec3 c=textureGrad(tex,u,dx,dy).rgb;
	vec3 n=textureGrad(nor,u,dx,dy).xyz*2.-1.;
	vec3 p=textureGrad(arm,u,dx,dy).rgb;
	if(envers)n.y=-n.y;
	float g=texture(grains,wp.xz*.11+wp.y*.17).r;
	float g2=texture(grains,wp.xz*.63+wp.y*.41).b;
	float l=dot(c,vec3(.32,.51,.17));
	c=mix(c,vec3(l)*vec3(1.05,1.,.93),gris);
	c*=teinte*(1.+ecart*2.*(r-.5)+ecart*(g-.5))*mix(vec3(1.),vec3(1.05,.98,.90),r2*ecart*4.);
	// Bords : crasse dans les joints, arête un peu usée.
	float bord=min(t,1.-t);
	float joint=1.-smoothstep(.0,.035,bord);
	c*=1.-.42*joint;
	c*=1.-.62*bout;
	c=mix(c,vec3(.035,.030,.028),clou*.9);
	// Passage : la cire part, le bois s'éclaircit et la boue sèche reste au creux des veines.
	float use=cire*smoothstep(.42,.66,g+.25*(g2-.5));
	c=mix(c,vec3(l)*vec3(1.06,.97,.84)*teinte,use*.42);
	c*=1.-cire*.10*smoothstep(.45,.85,g2)*(1.-use);
	c*=1.-suie*smoothstep(.40,.72,g);
	ALBEDO=c;
	NORMAL_MAP=vec3(n.xy*relief*.5+.5,1.);
	NORMAL_MAP_DEPTH=1.;
	ROUGHNESS=clamp(mix(p.g,mix(.40,.66,use)+.22*(p.g-.5)+.10*(g2-.5),cire>0.?.8:0.),.25,1.);
	SPECULAR=.38;
	AO=p.r*(1.-.6*joint)*(1.-.7*bout);
	AO_LIGHT_AFFECT=.35;
}
