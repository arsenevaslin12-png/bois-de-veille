shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx,depth_prepass_alpha;
#include "commun.gdshaderinc"
global uniform float vent;
global uniform vec2 courant_air;
global uniform vec4 rafale; // direction, position du front, force
uniform sampler2D tex:source_color,filter_linear_mipmap_anisotropic; uniform sampler2D nor:hint_normal,filter_linear_mipmap;
uniform vec3 teinte:source_color=vec3(1.); uniform float seuil=.38; uniform float neige=.8; uniform float trans=.5; uniform bool feuille=true;
uniform vec2 debut=vec2(-2.,-1.); uniform vec2 fin=vec2(900.,901.); uniform float souple=1.; uniform bool ombre=false;
uniform sampler2D hauteur:filter_linear,repeat_disable; uniform sampler2D litiere:filter_linear,repeat_disable; uniform sampler2D bord:filter_linear_mipmap,repeat_enable; uniform float grille=841.;
varying vec3 wp; varying vec3 wn; varying float vis; varying vec2 bal;
void vertex(){
 vec3 o=MODEL_MATRIX[3].xyz;float d=distance(o.xz,CAMERA_POSITION_WORLD.xz);vis=smoothstep(debut.x,debut.y,d)*(1.-smoothstep(fin.x,fin.y,d));if(ombre)vis=1.;bal=vec2(step(d,(debut.x+debut.y)*.5),h21(o.xz));
 vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 if(vis<=0.)VERTEX=vec3(0.);
 else{float fr=dot(o.xz,rafale.xy)-rafale.z;float ra=rafale.w*smoothstep(7.,-3.,fr)*exp(min(0.,fr)/19.);float r=vent*(.5+.5*sin(TIME*.31+o.x*.02+o.z*.013))+ra*1.7;float h=max(0.,w.y-o.y);float ph=dot(o.xz,vec2(.31,.17));vec3 dv=vec3(sin(TIME*.9+ph),0.,cos(TIME*.73+ph))*r*h*h*.00045*souple;dv.xz+=rafale.xy*ra*(.62+.38*cos(fr*.42+h21(o.xz)*2.))*h*h*.0031*souple;dv.y-=ra*h*h*.00035*souple;// Les fûts courbés se redressent avec la hauteur. Même courbe aux trois niveaux de détail.
	vec2 pousse=vec2(h21(o.xz)-.5,h21(o.zx+17.)-.5);
	dv.xz+=pousse*(.45*smoothstep(.04,3.8,h)+.053*h+.27*sin(h*.68)*smoothstep(0.,2.,h));
	if(!feuille){
		// Des racines qui partent en côtes inégales, au lieu d'une cloche.
		vec2 e=w.xz-o.xz;
		float a=atan(e.y,e.x);
		float n0=3.+floor(h21(o.xz+3.)*3.);
		float cote=pow(.5+.5*cos(a*n0+h21(o.zx)*6.283+.7*sin(a*2.+ph)),2.4);
		float bas=1.-smoothstep(-.1,.62,w.y-o.y);
		float loin=length(e);
		float taille=length(MODEL_MATRIX[0].xyz);
		dv.xz+=e/max(loin,.01)*taille*(.015+.15*cote)*bas*bas*smoothstep(.02,.12,loin);
		dv.y-=.16*bas*smoothstep(.34,.80,loin/taille)+.60*(1.-smoothstep(-.05,.12,w.y-o.y)); // le pied descend sous la neige, même en pente
	}
	if(feuille && d<62.){
		// Un front de vent progresse à travers le couvert et plie surtout les extrémités.
		float souplesse=smoothstep(.22,2.4,length(w.xz-o.xz))*(1.-smoothstep(40.,62.,d));
		float onde=sin(dot(w.xz,courant_air*.21)-TIME*1.46+.33*sin(TIME*.71));
		float flexion=(.062*onde+.022*sin(ph+2.35*TIME+h*.64))*souplesse*vent*souple;
		dv.xz+=courant_air*(flexion+.064*souplesse*vent*souple)+rafale.xy*ra*souplesse*(.20+.07*sin(TIME*7.+w.x*2.+w.y*3.));
		dv.y-=.53*abs(flexion);
	}
	if(feuille)dv+=vec3(sin(TIME*2.6+w.x*1.7+w.y),sin(TIME*3.1+w.z*2.3)*.8,cos(TIME*2.3+w.z*1.9))*r*.022*COLOR.g*souple;VERTEX+=(inverse(MODEL_MATRIX)*vec4(dv,0.)).xyz;}
 wp=w;wn=normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment(){
 if(feuille){
		// Passage à travers les rameaux les plus proches sans masquer la marche.
		float r=distance(wp,CAMERA_POSITION_WORLD);
		if(r<1.38+.68*trame(FRAGCOORD.yx))discard;
	}
 if(ombre){if(feuille&&texture(tex,UV).a<.42)discard;}else{
 float tr=fract(trame(FRAGCOORD.xy+vec2(bal.y*31.))+floor(TIME*60.)*.6180339);if(vis<1.&&(bal.x>.5?tr>vis:1.-tr>vis))discard;
 vec4 c=texture(tex,UV);if(feuille){float mip=textureQueryLod(tex,UV).x;float a=c.a*(1.+max(0.,mip)*.048);if(a<seuil)discard;}
 vec3 col=c.rgb*teinte;col=mix(vec3(dot(col,vec3(.30,.55,.15))),col,feuille?.60:.46)*(feuille?vec3(.86,.92,.92):vec3(1.42,1.37,1.34));float ao=COLOR.r;
 vec3 n=normalize(wn);float tas=bruit(wp.xz*3.1+wp.y)*.5+bruit(wp.xz*9.)*.25;float pq=bruit(wp.xz*.9+wp.y*.7);float s=smoothstep(.46,.70,n.y+tas-.31+(pq-.5)*.55)*min(1.,neige*1.18);if(feuille){
	// Les branches chargées : la neige tient sur le dessus, surtout au bout et vers la cime.
	s=smoothstep(.30,.62,n.y*.8+tas*.55-.02+(pq-.5)*.75)*min(1.,neige*1.3);
	s*=smoothstep(.02,.42,COLOR.g+tas*.45)*smoothstep(.02,.16,dot(c.rgb,vec3(.4,.5,.1)));
 }
 if(!FRONT_FACING&&feuille)s*=.30;
 if(!feuille&&distance(wp,CAMERA_POSITION_WORLD)<55.){
	// La neige remonte sur l'écorce et la mouille juste au-dessus.
	float bas=textureLod(hauteur,(wp.xz/420.)*((grille-1.)/grille)+.5,0.).r+textureLod(litiere,(wp.xz*4.+840.5)/1681.,0.).r*.5;
	float ici=wp.y-bas;
	float dent=texture(bord,wp.xz*.9+wp.y*.4).r;
	float epais=smoothstep(.02,.10,textureLod(litiere,(wp.xz*4.+840.5)/1681.,0.).r*.5);
	col*=mix(.62,1.,smoothstep(.02,.42,ici));
	s=max(s,(1.-smoothstep(.02,.05+.15*dent*dent,ici))*epais);
	// Neige soufflée, collée dans les creux de l'écorce du côté du vent.
	float cote=dot(n.xz,vec2(.73,.68));
	s=max(s,smoothstep(.60,.82,cote*.42+pq*.34+1.5*(dot(c.rgb,vec3(.33))-.10)+.42*(bruit(wp.xz*13.+wp.y*vec2(7.,-9.))-.3)+tas*.20)*epais*.85*neige);
 }
 col=mix(col*(feuille?mix(.55,1.05,ao):1.),vec3(.850,.868,.892),s);ALBEDO=col*(feuille?.80+.4*h21(floor(wp.xz*.35)):1.);NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
 NORMAL_MAP=texture(nor,UV).xyz;NORMAL_MAP_DEPTH=feuille?.8:1.2;ROUGHNESS=mix(.82,.7,s);SPECULAR=.25;AO=ao;AO_LIGHT_AFFECT=.45;if(feuille)BACKLIGHT=vec3(.16,.22,.07)*trans*(1.-s);}
}
