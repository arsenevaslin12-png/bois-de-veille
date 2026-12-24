shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "commun.gdshaderinc"
uniform sampler2D tex:source_color,filter_linear_mipmap_anisotropic,repeat_enable,hint_default_white; uniform sampler2D nor:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grains:filter_linear_mipmap,repeat_enable; uniform sampler2D lichen:source_color,filter_linear_mipmap,repeat_enable;
uniform vec3 teinte:source_color=vec3(1.); uniform float neige=.8; uniform float rug=.9; uniform bool plante=false; uniform float mouille=0.; uniform float ech=1.; uniform bool roche=false;
global uniform float vent; varying vec3 wp; varying vec3 wn;
void vertex(){vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;if(plante){float h=max(0.,w.y-MODEL_MATRIX[3].y);vec3 d=vec3(sin(TIME*2.1+w.x*1.3),0.,cos(TIME*1.7+w.z*1.7))*vent*h*.05;VERTEX+=(inverse(MODEL_MATRIX)*vec4(d,0.)).xyz;}wp=w;wn=normalize(mat3(MODEL_MATRIX)*NORMAL);}
void fragment(){
	vec4 c=texture(tex,UV*ech);
	if(plante&&c.a<.45)discard;
	vec3 n=normalize(wn);
	if(plante&&!FRONT_FACING)n=-n;
	vec2 rel=texture(nor,UV*ech).xy*2.-1.;
	vec3 g=texture(grains,(wp.xz+wp.y*.37)*.27).rgb;
	vec3 col=c.rgb*teinte;
	float lum=dot(col,vec3(.32,.51,.17));
	if(roche){
		// Même vallée, même pierre : grise, tachée de lichen là où l'eau s'attarde.
		vec3 l=texture(lichen,wp.xz*.35+wp.y*.21).rgb;
		float tache=smoothstep(.52,.74,g.g+(n.y-.3)*.20);
		col=mix(vec3(lum)*vec3(1.02,1.,.97),col,.42);
		col=mix(col,l*(.45+1.3*lum),tache*.55);
	}
	// La neige s'arrête net, posée sur les replats et dans les creux de la pierre.
	float h=(plante?abs(n.y)*.8+.1:n.y)+(g.g-.5)*.42+(g.b-.5)*.22+(plante?0.:(.32-lum)*.30+rel.y*.10);
	float s=smoothstep(.60,.70,h)*step(.01,neige);
	s*=smoothstep(.02,.5,neige);
	if(!plante)col*=mix(1.,.66,smoothstep(.44,.60,h)*(1.-s)); // liseré mouillé
	ALBEDO=mix(col,vec3(.850,.868,.892)*(.92+.14*g.b),s);
	NORMAL_MAP=vec3(mix(rel*1.15,(g.gb-.5)*.55,s)*.5+.5,1.);
	ROUGHNESS=mix(rug,.76,s);SPECULAR=.35;
	if(plante)BACKLIGHT=vec3(.12,.11,.05)*(1.-s);
}
