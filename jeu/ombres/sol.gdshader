shader_type spatial;
render_mode world_vertex_coords,cull_back,diffuse_burley,specular_schlick_ggx;
#include "commun.gdshaderinc"
global uniform sampler2D snow_deform_tex;
global uniform vec2 snow_deform_origin;
global uniform float snow_deform_size;
global uniform float snow_depth;
uniform sampler2D hauteur:filter_linear,repeat_disable;
uniform sampler2D pentes:filter_linear,repeat_disable;
uniform sampler2D voie:filter_linear,repeat_disable;
uniform sampler2D litiere:filter_linear,repeat_disable;
uniform sampler2D t_aiguilles:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D n_aiguilles:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D t_mousse:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D n_mousse:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D t_gravier:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D n_gravier:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D t_roche:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D n_roche:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D t_eboulis:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D n_eboulis:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
// Neige photographiée : normale en rouge et vert, hauteur en bleu.
uniform sampler2D congere:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D croute:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grains:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D etincelles:filter_nearest_mipmap,repeat_enable;
// Neiges numérisées en forêt : bosses molles, paquets tombés des branches, bord qui fond, aiguilles.
uniform sampler2D poudreuse:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paquets:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bord:filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool pres=false;
uniform float grille=841.;
varying vec3 w;
vec2 carte(vec2 p){return (p/420.)*((grille-1.)/grille)+.5;}
vec2 sol_uv(vec2 p){return (p*4.+840.5)/1681.;}
vec4 trace(vec2 p){
	vec2 u=(p-snow_deform_origin)/snow_deform_size;
	vec2 b=min(u,1.-u);
	float k=clamp(min(b.x,b.y)*12.,0.,1.);
	return k>0.?textureLod(snow_deform_tex,u,0.)*k:vec4(0.);
}
// Les congères suivent le vent, étirées en travers. Lues dans la photo, pas calculées.
vec2 vent_uv(vec2 p){
	vec2 q=vec2(dot(p,vec2(.73,.68))*.31,dot(p,vec2(-.68,.73))*.21);
	return q+.62*(textureLod(grains,p*.0093,1.).rg-.5)+.16*(textureLod(grains,p*.037+.3,1.).gr-.5);
}
float rides(vec2 p){
	float force=smoothstep(.30,.75,textureLod(grains,p*.013+.7,1.).r);
	return .092*force*(textureLod(congere,vent_uv(p),1.).b-.5)+.030*(textureLod(croute,p*.41,1.).b-.5)+.075*(textureLod(paquets,p*.29+.3,1.).b-.5);
}
float epaisseur(vec2 p,vec4 t){
	float e=textureLod(litiere,sol_uv(p),0.).r*.50;
	float k=clamp(e/snow_depth,0.,1.);
	return max(e-t.r*k*1.05,0.)+t.g*k+rides(p)*smoothstep(.015,.16,e);
}
void vertex(){
	vec2 p=VERTEX.xz;
	vec2 uv=carte(p);
	float b=textureLod(hauteur,uv,0.).r;
	if(pres){
		vec2 h=vec2(.37/grille,0.);
		float voisins=textureLod(hauteur,uv+h,0.).r+textureLod(hauteur,uv-h,0.).r+
			textureLod(hauteur,uv+h.yx,0.).r+textureLod(hauteur,uv-h.yx,0.).r;
		b=mix(b,voisins*.25,.55);
	}
	vec2 d=abs(p-centre_joueur.xz);
	float dist=max(d.x,d.y);
	vec4 tv=vec4(0.);
	if(pres){ // la maille suit le creux moyen, le dessin fin vient de l'éclairage
		vec2 m=vec2(.055,0.);
		tv=trace(p)*.28+(trace(p+m)+trace(p-m)+trace(p+m.yx)+trace(p-m.yx))*.18;
	}
	float e=pres?epaisseur(p,tv):textureLod(litiere,sol_uv(p),0.).r*.50;
	// La jupe du maillage fin reste sous le sol. Les deux grilles coïncident à 50 cm.
	if(pres){
		vec2 r=abs(MODEL_MATRIX[3].xz-p);
		float limite=smoothstep(14.1,15.95,max(r.x,r.y));
		VERTEX.y=b+e+.008-limite*.34;
	}else{
		VERTEX.y=b+e-.75*(1.-smoothstep(12.,13.8,dist));
	}
	w=VERTEX;
	NORMAL=vec3(0.,1.,0.);TANGENT=vec3(1.,0.,0.);BINORMAL=vec3(0.,0.,1.);
}
void fragment(){
	vec2 p=w.xz;
	vec4 v=textureLod(voie,carte(p),0.);
	vec4 lit=textureLod(litiere,sol_uv(p),0.);
	float dc=distance(w,CAMERA_POSITION_WORLD);
	float detail=1.-smoothstep(9.,24.,dc);
	vec2 pente=textureLod(pentes,carte(p),0.).rg;
	vec3 ng=normalize(vec3(-pente.x,1.,-pente.y));
	// Sur les fortes pentes tout se projette de face : plus rien ne s'étire.
	vec2 ur=vec2(p.x+w.y*.11,w.y-p.y*.14);
	vec2 us=vec2(p.y-w.y*.09,w.y+p.x*.18);
	float axe=smoothstep(-.16,.16,abs(ng.x)-abs(ng.z));
	float raide=smoothstep(.34,.72,length(pente));
	vec3 g1=mix(texture(grains,p*.043).rgb,mix(texture(grains,ur*.043).rgb,texture(grains,us*.043).rgb,axe),raide);
	vec3 g2=mix(texture(grains,p*.21).rgb,mix(texture(grains,ur*.21).rgb,texture(grains,us*.21).rgb,axe),raide);
	float veine=g1.r-.5;
	float grain=g1.b-.5;
	float givre=g2.b-.5;
	vec4 t=detail>0.?trace(p):vec4(0.);
	float ne=max(0.,lit.r*.5-t.r*min(1.,lit.r*.5/snow_depth))+t.g;
	ne+=.026*smoothstep(.05,1.56,v.b)*(1.-clamp(t.r*4.,0.,1.));
	float marque=clamp(t.b+t.r*2.1,0.,1.);
	vec2 gn=vec2(0.);
	if(detail>0.){
		vec2 a=vec2(.061,0.);
		gn=vec2(epaisseur(p-a,trace(p-a))-epaisseur(p+a,trace(p+a)),
			epaisseur(p-a.yx,trace(p-a.yx))-epaisseur(p+a.yx,trace(p+a.yx)))/.122*detail;
		// Bord net des empreintes, lu au plus près.
		float tout_pres=1.-smoothstep(4.,11.,dc);
		if(tout_pres>0.&&t.r+t.g>.002){
			vec2 s=vec2(.021,0.);
			vec4 a1=trace(p-s),a2=trace(p+s),b1=trace(p-s.yx),b2=trace(p+s.yx);
			float k=clamp(lit.r*.5/snow_depth,0.,1.);
			gn=mix(gn,vec2((a1.g-a2.g)*1.-(a1.r-a2.r)*k,(b1.g-b2.g)-(b1.r-b2.r)*k)/.042*.62+gn*.35,.75*tout_pres);
		}
	}
	float roche=smoothstep(.20,.78,lit.a+grain*.52+veine*.55+givre*.34);
	float rive=1.-smoothstep(.05,1.56,v.b+veine*.6);
	float route=1.-smoothstep(2.42,3.54,abs(v.r)+veine*.58);
	float sentier=1.-smoothstep(.22,1.03,v.g+grain*.28+veine*.31);
	float gravier=max(max(rive,route),sentier*.55);
	// Le sol nu n'est lu que là où il peut apparaître.
	float nu=1.-smoothstep(.10,.17,ne);
	vec2 dpx=dFdx(p),dpy=dFdy(p),dmx=dFdx(ur),dmy=dFdy(ur),dnx=dFdx(us),dny=dFdy(us);
	vec3 fond=vec3(.2);
	vec2 nm=vec2(0.);
	float creux=.5;
	float rug=.94;
	if(nu>0.||roche>.02){
		float mousse=smoothstep(.32,.82,lit.b+veine*.52+grain*.32);
		if(roche<.98){
			vec3 ai=textureGrad(t_aiguilles,p*.497,dpx*.497,dpy*.497).rgb*vec3(.74,.70,.65);
			vec3 mo=textureGrad(t_mousse,p*.386,dpx*.386,dpy*.386).rgb*vec3(.57,.60,.48);
			vec3 gv=textureGrad(t_gravier,p*.44,dpx*.44,dpy*.44).rgb*vec3(.61,.58,.54);
			fond=mix(mix(ai,mo,mousse),gv,gravier);
			nm=mix(mix(textureGrad(n_aiguilles,p*.497,dpx*.497,dpy*.497).xy,textureGrad(n_mousse,p*.386,dpx*.386,dpy*.386).xy,mousse),
				textureGrad(n_gravier,p*.44,dpx*.44,dpy*.44).xy,gravier)*2.-1.;
			// Pied des talus : pierraille au lieu d'une terre lisse.
			float eb=smoothstep(.34,.62,length(pente)+veine*.5+givre*.25)*(1.-gravier)*(1.-mousse*.6);
			if(eb>0.){
				fond=mix(fond,textureGrad(t_eboulis,p*.41,dpx*.41,dpy*.41).rgb*vec3(.50,.49,.49),eb);
				nm=mix(nm,textureGrad(n_eboulis,p*.41,dpx*.41,dpy*.41).xy*2.-1.,eb);
			}
		}
		if(roche>.02){
			vec3 pierre=vec3(0.);
			vec2 nr=vec2(0.);
			float large=0.;
			if(axe<1.){
				pierre+=(1.-axe)*textureGrad(t_roche,ur*.235,dmx*.235,dmy*.235).rgb;
				nr+=(1.-axe)*(textureGrad(n_roche,ur*.235,dmx*.235,dmy*.235).xy*2.-1.);
				large+=(1.-axe)*textureGrad(t_roche,ur*.052+.37,dmx*.052,dmy*.052).g;
			}
			if(axe>0.){
				pierre+=axe*textureGrad(t_roche,us*.235,dnx*.235,dny*.235).rgb;
				nr+=axe*(textureGrad(n_roche,us*.235,dnx*.235,dny*.235).xy*2.-1.);
				large+=axe*textureGrad(t_roche,us*.052+.37,dnx*.052,dny*.052).g;
			}
			// Une seconde échelle casse la répétition des grandes parois.
			pierre=mix(vec3(dot(pierre,vec3(.32,.51,.17))),pierre,.24)*vec3(.92,.955,1.02)*(.42+3.4*large*large);
			fond=mix(fond,pierre,roche);
			nm=mix(nm,nr*1.75,roche);
		}
		creux=clamp(dot(fond,vec3(1.1,1.5,.7)),0.,1.);
		fond*=mix(1.,.51,rive);
		rug=mix(.94,.59,rive);
	}
	vec4 bo=texture(bord,p*.52);
	float cr0=texture(croute,p*1.13+.2).b;
	// La neige comble d'abord les creux : la limite suit les cailloux, pas un dégradé.
	float tient=ne+.050*(.42-creux)+.030*givre+.022*grain+.026*veine-.030*route-.012*sentier;
	float menu=texture(bord,p*1.87+.41).r-.5;
	tient+=(.085*(bo.r-.50)+.050*menu)*(1.-smoothstep(.07,.26,ne))*(1.-roche); // le bord fond en paquets
	tient+=.070*roche*smoothstep(.55,.72,ng.y)*(1.-rive); // la roche peu pentue garde de la poudreuse
	float poudre=smoothstep(-.004,.040+.05*(1.-detail),tient);
	// Là où la neige manque, il reste un voile de givre et de grains : jamais une tache noire.
	float voile=smoothstep(-.075,.015,tient+.030*menu)*(.40+.38*cr0)*(1.-rive)*(1.-.88*roche);
	fond=mix(fond,vec3(.60,.635,.68),voile);
	rug=mix(rug,.86,voile);
	float pose=smoothstep(.63,.80,ng.y+.26*givre+.24*grain+.26*veine+.24*(.45-creux)); // filets de neige sur les replats de roche
	poudre=mix(poudre,poudre*pose,roche);
	poudre*=smoothstep(.02,.45,v.b+veine*.35); // rien ne tient dans le lit du torrent
	vec2 q=vent_uv(p);
	vec4 co=texture(congere,q);
	vec4 cr=texture(croute,p*.41);
	vec2 fl=(co.rg*2.-1.)*.46*smoothstep(.30,.75,texture(grains,p*.013+.7).r)+(cr.rg*2.-1.)*.55;
	fl+=(texture(croute,p*1.73).rg*2.-1.)*.42*detail;
	vec4 po=texture(poudreuse,p*.71);
	vec4 pa=texture(paquets,p*.29+.3);
	fl=fl*.72+(po.rg*2.-1.)*1.05*(.35+.65*detail)+(pa.rg*2.-1.)*1.15;
	float haut=co.b*.22+cr.b*.18+po.b*.24+pa.b*.36;
	vec3 blanc=mix(vec3(.880,.896,.918),vec3(.650,.735,.835),marque);
	blanc*=.76+.36*haut+.05*veine+.05*givre;
	// Sous les arbres, la neige est sale : aiguilles, écorce, miettes.
	float couvert=1.-smoothstep(.55,.98,lit.g+.20*veine);
	float aig=texture(bord,p*.93+.17).g*smoothstep(.10,.55,couvert+.30*grain)*(1.-smoothstep(9.,17.,dc));
	float miettes=bo.b*(.35+.65*couvert);
	blanc=mix(blanc,vec3(.115,.078,.048),clamp(aig*.85+miettes*.30,0.,.92));
	blanc*=1.-.13*couvert*smoothstep(.35,.75,g2.r);
	blanc*=mix(vec3(1.),vec3(.71,.665,.61),max(route,sentier)*.82);
	// Liseré mouillé au bord de la neige.
	fond*=mix(1.,.72,smoothstep(-.03,.012,tient)*(1.-poudre));
	vec2 nt=mix(nm*.86,fl*.62,poudre);
	vec3 n=normalize(ng+vec3(gn.x*ng.y+nt.x,0.,gn.y*ng.y-nt.y));
	float brille=0.;
	if(dc<17.&&poudre>.6){
		// Cristaux : un grain sur cent, tourné au hasard, qui n'accroche le soleil que sous un angle.
		vec2 k=floor(p*150.);
		float h=textureLod(etincelles,(k+.5)/1024.,0.).r;
		float h2=textureLod(etincelles,(k.yx+37.5)/1024.,0.).r;
		brille=step(.9962,h)*(1.-smoothstep(8.,17.,dc))*(1.-marque);
		n=normalize(n+brille*vec3(h2-.5,.0,fract(h*913.)-.5)*.8);
	}
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	ALBEDO=mix(fond,blanc,poudre)*mix(.60,1.,lit.g);
	ROUGHNESS=mix(mix(rug,.90+.06*cr.b,poudre),.16,brille); // la neige diffuse, elle ne reflète pas
	SPECULAR=mix(mix(.28,.24,poudre),1.,brille);
	AO=lit.g*(1.-.48*marque*clamp(t.r*5.,0.,1.))*mix(mix(.55,1.,creux),.52+.62*haut,poudre);
	AO_LIGHT_AFFECT=.27;
}
