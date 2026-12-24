shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "commun.gdshaderinc"
// Un torrent de montagne : on voit les galets à travers, le fond bleuit avec la profondeur,
// l'écume se déchire dans les rapides et la glace avance depuis les berges lentes.
uniform sampler2D fond : hint_depth_texture,filter_nearest;
uniform sampler2D ecran : hint_screen_texture,filter_linear_mipmap;
uniform sampler2D vague : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D dentelle : filter_linear_mipmap_anisotropic,repeat_enable; // hauteur en bleu
uniform sampler2D cristaux : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D galets : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
// Ce qui entre dans l'eau : xyz, puis l'âge de l'impact. Le courant emporte la marque.
uniform vec4 remous[12]; uniform float remous_f[12];
varying vec3 monde;
varying vec3 pente_normale;
void vertex(){
	vec2 courant=COLOR.gb*2.-1.;
	float h=COLOR.r;
	float milieu=1.-UV.x*UV.x;
	float k=sin(UV.y*3.1-TIME*4.2+UV.x*2.)*cos(6.3*UV.x+TIME*.7);
	VERTEX.y+=milieu*(.010*k+.030*h*sin(7.*UV.x+UV.y*2.7-TIME*5.1));
	VERTEX.xz+=courant*h*.10*cos(UV.x*5.2+UV.y*1.6)*milieu;
	monde=VERTEX;
	pente_normale=NORMAL;
}
float loin(vec2 uv,mat4 inv){ // profondeur vue, en mètres
	vec4 p=inv*vec4(uv*2.-1.,textureLod(fond,uv,0.).r,1.);
	return -p.z/p.w;
}
void fragment(){
	vec2 courant=normalize(COLOR.gb*2.-1.);
	vec3 haut=normalize(pente_normale);
	vec3 travers=vec3(-courant.y,0.,courant.x);
	vec3 aval=normalize(cross(travers,haut));
	float rapide=smoothstep(.18,.80,COLOR.r);
	float dc=-VERTEX.z;
	float detail=1.-smoothstep(10.,45.,dc);
	// Le courant : deux phases qui se relaient, donc aucune image étirée.
	vec2 q=vec2(UV.x*1.7,UV.y);
	float vit=mix(.55,2.1,rapide)*(1.-.40*UV.x*UV.x);
	float ph=TIME*.55+.35*bruit(q*.6);
	float f1=fract(ph),f2=fract(ph+.5),w=abs(f1*2.-1.);
	vec2 u1=q-vec2(0.,vit*(f1-.5)*1.8);
	vec2 u2=q-vec2(0.,vit*(f2-.5)*1.8)+vec2(.37,.61);
	vec2 e1=vec2(.42,.26),e2=vec2(1.05,.70);
	vec2 a=mix(texture(vague,u1*e1).xy,texture(vague,u2*e1).xy,w)*2.-1.;
	vec2 b=mix(texture(vague,u1*e2+.3).xy,texture(vague,u2*e2+.3).xy,w)*2.-1.;
	vec2 vagues=(a*.75+b*.55*detail)*mix(.34,1.05,rapide);
	vec2 onde=vec2(0.);float bouillon=0.;
	for(int i=0;i<12;i++){
		float fo=remous_f[i];if(fo<=0.)continue;
		float age=remous[i].w;vec2 de=monde.xz-remous[i].xz-courant*age*mix(.35,1.5,rapide);float d=length(de);
		if(d>2.6||abs(monde.y-remous[i].y)>1.2)continue;
		float front=age*1.35;float an=exp(-pow((d-front)*4.5,2.))+.55*exp(-pow((d-front*.62)*6.,2.));
		onde+=de/max(d,.02)*an*sin((d-front)*26.)*fo*exp(-age*1.5)*1.9;
		bouillon+=fo*exp(-age*1.15)*(1.-smoothstep(.10+.32*age,.34+.75*age,d+.20*(bruit(monde.xz*9.+TIME)-.5)));
		bouillon+=.55*fo*exp(-age*2.2)*an;
	}
	vagues+=vec2(dot(onde,travers.xz),dot(onde,aval.xz));
	vec3 n=normalize(haut+travers*vagues.x+aval*vagues.y);
	vec3 nv=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	// Réfraction : le lit ondule, sans jamais attraper ce qui est devant l'eau.
	float prof=max(0.,loin(SCREEN_UV,INV_PROJECTION_MATRIX)-dc);
	vec2 suv=SCREEN_UV+nv.xy*.045*clamp(prof*2.2,0.,1.)/(1.+dc*.12);
	float pr=loin(suv,INV_PROJECTION_MATRIX)-dc;
	if(pr<.0){suv=SCREEN_UV;pr=prof;}
	vec3 vu=textureLod(ecran,suv,0.).rgb;
	// Sous l'eau il n'y a pas de neige : un lit de galets, éclairé comme l'endroit que l'on voit.
	vec3 rayon=(INV_VIEW_MATRIX*vec4(normalize(VERTEX),0.)).xyz;
	vec2 fo_=monde.xz+rayon.xz*pr*1.1+n.xz*.10*pr;
	vec3 pierre=texture(galets,fo_*.62).rgb*mix(.75,1.15,bruit(fo_*1.7));
	float clair=dot(vu,vec3(.27,.62,.11));
	float caustique=pow(1.-abs(texture(vague,fo_*.55+TIME*.05).x+texture(vague,fo_*.61-TIME*.043).y-1.),14.);
	vec3 lit=mix(vu*.8,pierre*(.03+clair*.42)*(1.+.8*caustique*exp(-pr*2.)),smoothstep(.02,.10,pr));
	vec3 absorbe=exp(-pr*vec3(4.2,2.1,2.0));
	// Écume : elle naît dans les chutes, contre les pierres et se défait en dentelle.
	float d1=mix(texture(dentelle,u1*vec2(.85,.42)).b,texture(dentelle,u2*vec2(.85,.42)).b,w);
	float d2=mix(texture(dentelle,u1*vec2(2.3,1.3)).b,texture(dentelle,u2*vec2(2.3,1.3)).b,w);
	float tissu=d1*.62+d2*.38;
	float contact=1.-smoothstep(.0,.11,prof);
	float force=rapide*.80+COLOR.a*.75+contact*.38;
	// Dans la pente raide l'eau tombe en filets : on garde des veines sombres entre les nappes blanches.
	float filets=mix(texture(dentelle,u1*vec2(1.9,.15)).b,texture(dentelle,u2*vec2(1.9,.15)).b,w)*.6+mix(texture(dentelle,u1*vec2(4.6,.34)+.5).b,texture(dentelle,u2*vec2(4.6,.34)+.5).b,w)*.4;
	tissu=mix(tissu,filets,smoothstep(.45,.95,COLOR.r));
	force=min(force+bouillon*1.1,.98);
	float raide=smoothstep(.45,.95,COLOR.r);
	float ecume=smoothstep(1.02-force*.62+.38*raide,1.26-force*.50+.26*raide,tissu+.42)*smoothstep(.05,.35,force);
	// Des filets d'écume filent dans le courant : c'est eux qui montrent sa vitesse.
	ecume=max(ecume,.62*smoothstep(.60,.86,filets+.10*rapide)*smoothstep(.04,.45,rapide)*(1.-.5*UV.x*UV.x));
	ecume=max(ecume,clamp(bouillon,0.,1.)*smoothstep(.30,.62,tissu+.22*bouillon));
	// Glace de rive : une lèvre épaisse, bleue au bord, couverte de neige vers la berge.
	vec4 cr=texture(cristaux,monde.xz*.43);
	float dent=(texture(dentelle,monde.xz*.31).b-.5)*.20+(texture(dentelle,monde.xz*.13).b-.5)*.46;
	float x=abs(UV.x)+dent;
	float seuil=mix(.60,1.12,rapide);
	float glace=smoothstep(seuil,seuil+.018,x);
	float levre=smoothstep(seuil-.075,seuil,x)*(1.-glace); // ombre sous la lèvre
	float neigeuse=smoothstep(seuil+.03,seuil+.40,x+(cr.b-.5)*.16);
	float fil=1.-smoothstep(.0,.03,abs(x-seuil-.012));
	vec3 bleu=mix(vec3(.17,.36,.43),vec3(.52,.69,.77),cr.b);
	vec3 g=mix(bleu,vec3(.86,.89,.93),neigeuse);
	g+=fil*.18;
	vec3 profond=vec3(.006,.026,.028);
	float fres=pow(1.-clamp(dot(nv,VIEW),0.,1.),5.);
	// Les berges et les arbres se reflètent : on suit le rayon dans l'image déjà rendue.
	vec3 rf=reflect(-VIEW,normalize(mix(nv,normalize((VIEW_MATRIX*vec4(haut,0.)).xyz),.35)));vec3 miroir=vec3(0.);float pris=0.;float pas=.22;vec3 ou=VERTEX;
	if(glace<.99){
		for(int i=0;i<15;i++){
			ou+=rf*pas;pas*=1.34;vec4 cl=PROJECTION_MATRIX*vec4(ou,1.);if(cl.w<=0.)break;vec2 su=cl.xy/cl.w*.5+.5;
			if(su.x<0.||su.x>1.||su.y<0.||su.y>1.)break;
			float ec=-ou.z-loin(su,INV_PROJECTION_MATRIX);
			if(ec>0.&&ec<pas*2.2+.4){vec2 bord=smoothstep(vec2(0.),vec2(.09),su)*smoothstep(vec2(0.),vec2(.09),1.-su);pris=bord.x*bord.y;miroir=textureLod(ecran,su,1.2).rgb;break;}
		}
	}
	float refl=.02+.98*fres;
	ALBEDO=mix(mix(profond*(1.-absorbe)*1.6,vec3(.80,.87,.91)*(.62+.55*tissu),ecume),g,glace);
	EMISSION=miroir*pris*refl*(1.-ecume)*(1.-glace)+lit*absorbe*(1.-ecume)*(1.-glace)*(1.-.75*fres)*(1.-.55*levre);
	vec3 plat=normalize(haut+vec3(cr.r-.5,0.,cr.g-.5)*.55*mix(.35,1.,neigeuse));
	NORMAL=normalize(mix(nv,(VIEW_MATRIX*vec4(plat,0.)).xyz,max(glace,0.)));
	ROUGHNESS=mix(mix(.055,.62,ecume),mix(.24,.88,neigeuse),glace);
	SPECULAR=mix(.50*(1.-.92*pris),.40,glace);
	AO=1.-.45*levre;
	ALPHA=max(smoothstep(.0,.022,prof),glace*smoothstep(.0,.004,prof))*(1.-raide*smoothstep(.80,.97,abs(UV.x)+.35*(filets-.5)));
}
