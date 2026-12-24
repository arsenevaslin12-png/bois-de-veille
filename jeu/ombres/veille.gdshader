shader_type canvas_item;
render_mode unshaded;
// La caméra portée sur la poitrine : objectif bombé, couleurs de vidéo compressée, capteur qui
// peine dans le noir, givre et neige sur la vitre, image qui décroche au choc. Rien ne balance.
uniform sampler2D ecran:hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform sampler2D grains:filter_linear_mipmap,repeat_enable;
uniform float grain=.5;
uniform float teinte=.8;   // force de tout l'effet
uniform bool jumelles=false;
uniform float choc=0.;     // coup, tir, chute
uniform float expo=1.;     // retard de l'exposition automatique
uniform float flou=0.;     // mise au point qui cherche
uniform float froid=0.;    // givre sur les bords
uniform float gouttes=0.;  // neige collée à la vitre
uniform float buee=0.;
uniform float sang=0.;     // ce qui a giclé sur la vitre
uniform float graine=0.;
uniform sampler2D eclats:filter_linear_mipmap;
uniform sampler2D eclats2:filter_linear_mipmap;
uniform float parasites=0.;// la bête est près
uniform float gain=0.;     // bruit du capteur dans le noir
uniform vec2 cisaille=vec2(0.); // le capteur lit ligne par ligne : un coup de tête penche l'image
uniform float eclat=0.;    // coup de feu en plein objectif
float bruit(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void fragment(){
	vec2 uv=SCREEN_UV;
	float asp=SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
	float t=floor(TIME*24.);
	uv.x+=cisaille.x*(uv.y-.5)*teinte;
	uv.y=.5+(uv.y-.5)*(1.+cisaille.y*teinte);
	float casse=max(choc*choc,parasites*.55)*step(.01,teinte);
	if(casse>.02){
		// Le capteur lit ligne par ligne : au choc, l'image ondule puis se déchire.
		uv.x+=sin(uv.y*11.+TIME*61.)*.010*choc*choc;
		float bande=floor(uv.y*46.);
		float h=bruit(vec2(bande,t));
		uv.x+=(bruit(vec2(bande+7.,t))-.5)*.16*casse*step(1.-.30*casse,h);
		vec2 bloc=floor(uv*vec2(asp,1.)*34.);
		if(bruit(bloc+t*3.1)<.13*casse*casse) uv=(bloc+.5+.35*(vec2(bruit(bloc),bruit(bloc.yx))-.5))/34./vec2(asp,1.);
	}
	vec2 p=(uv-.5)*vec2(asp,1.);
	float r2=dot(p,p);
	float r=sqrt(r2);
	float coin=.25*(asp*asp+1.);
	float k=.46*teinte;
	vec2 q=p*(1.+k*r2)/(1.+k*coin);
	// Neige écrasée sur la vitre : des paquets flous, plus nombreux après une chute.
	float colle=0.;
	if(gouttes>.01){
		for(int c=0;c<2;c++){
			float e=c==0?4.6:9.7;
			vec2 g=p*e+float(c)*13.7;
			vec2 i=floor(g);
			vec2 o=vec2(bruit(i+3.),bruit(i.yx+9.))*.5+.25;
			float dedans=step(bruit(i+21.),gouttes*(c==0?.30:.26));
			float d=length(g-i-o)+.20*(texture(grains,p*.31+i*.31).b-.5)+.10*(texture(grains,p*.9).g-.5);
			colle=max(colle,dedans*(1.-smoothstep(.06,.20+.10*bruit(i),d)));
		}
	}
	vec2 v=q/vec2(asp,1.)+.5;
	float net=flou*3.2+colle*3.;
	float ca=teinte*.0075*r2+choc*.012;
	vec2 dc=q*ca/vec2(asp,1.);
	vec3 c=vec3(textureLod(ecran,v+dc,net).r,textureLod(ecran,v,net).g,textureLod(ecran,v-dc,net).b);
	if(teinte>.01){
		vec3 lum=vec3(.27,.62,.11);
		vec2 u=SCREEN_PIXEL_SIZE*1.35;
		// Netteté forcée des petites caméras, couleur étalée par la compression, halo des lampes.
		vec3 autour=.25*(textureLod(ecran,v+vec2(u.x,0.),net).rgb+textureLod(ecran,v-vec2(u.x,0.),net).rgb+textureLod(ecran,v+vec2(0.,u.y),net).rgb+textureLod(ecran,v-vec2(0.,u.y),net).rgb);
		vec3 large=textureLod(ecran,v,3.2).rgb;
		vec3 halo=textureLod(ecran,v,5.4).rgb;
		c+=clamp(c-autour,-.12,.12)*.50*teinte;
		float l=dot(c,lum);
		c=mix(c,vec3(l)+(large-dot(large,lum))*1.04,.62*teinte);
		c+=halo*halo*.26*teinte;
		c+=eclat*(vec3(1.,.82,.52)*.42+halo*1.1);
		c*=mix(1.,expo,teinte);
		l=dot(c,lum);
		// Vidéo : blancs brûlés, noirs relevés et verdâtres, teintes passées.
		vec3 film=mix(vec3(l),c,.74);
		film=film*vec3(1.02,1.045,.955)+vec3(.010,.024,.020)*(1.-l);
		film=mix(film,smoothstep(vec3(-.06),vec3(.93),film),.55);
		c=mix(c,film,teinte);
	}
	// Givre qui gagne depuis les bords.
	if(froid>.01){
		float f=r/sqrt(coin)+.34*(texture(grains,p*1.3).r-.5)+.26*(texture(grains,p*4.7).b-.5);
		f=smoothstep(1.02-.42*froid,1.20-.30*froid,f)*froid;
		c=mix(c,mix(textureLod(ecran,v,4.).rgb,vec3(.74,.80,.86),.42),f*.85);
	}
	if(buee>.01){
		float b=smoothstep(.02,-.62,-p.y-.10+.18*texture(grains,p*.6).r)*buee;
		c=mix(c,textureLod(ecran,v,4.6).rgb*.80+.13,b*.62);
	}
	c=mix(c,textureLod(ecran,v,5.).rgb*.45+vec3(.52,.53,.53)*clamp(expo*(1.-gain*.8),.12,1.),colle*.88);
	if(sang>.01){
		// Une éclaboussure en travers de la vitre, venue d'un côté : elle voile, elle grossit, puis elle coule et sèche.
		float couv=0.;float coeur=0.;
		for(int k=0;k<3;k++){
			float g3=graine+float(k)*17.3;float an=bruit(vec2(g3,2.))*6.283;
			vec2 ce=vec2(cos(an),sin(an))*vec2(.78,.42)*(.75+.5*bruit(vec2(g3,5.)));
			float ec=k==0?1.0:k==1?1.5:2.3;
			vec2 q3=(p-ce);q3.y-=max(0.,-q3.y)*0.;
			float ro=bruit(vec2(g3,9.))*6.283;vec2 u3=mat2(vec2(cos(ro),sin(ro)),vec2(-sin(ro),cos(ro)))*q3*ec;
			vec2 co=vec2(0.,-(1.-sang)*.10*bruit(floor(p.xx*60.)));
			vec2 w3=clamp(u3+.5+co*ec,0.,1.);vec4 e3=vec4(0.);for(int q9=0;q9<9;q9++){vec2 o9=vec2(cos(float(q9)*2.4),sin(float(q9)*2.4))*sqrt(float(q9))*.0085;e3+=(k==1?textureLod(eclats2,clamp(w3+o9,0.,1.),0.):textureLod(eclats,clamp(w3+o9,0.,1.),0.))/9.;}
			float a3=e3.a*step(max(abs(u3.x),abs(u3.y)),.49)*smoothstep(float(k)*.28,float(k)*.28+.25,sang);
			couv=max(couv,a3);coeur=max(coeur,a3*(1.-e3.r*1.4));
		}
		vec3 der=textureLod(ecran,v+vec2(.012,-.016)*couv,2.6).rgb;
		c=mix(c,mix(der*vec3(.55,.045,.035)+vec3(.030,.001,.001),vec3(.055,.003,.002),clamp(coeur*.75,0.,1.)),couv*smoothstep(0.,.35,sang)*.84);
	}
	float l2=dot(c,vec3(.27,.62,.11));
	vec2 g=floor(FRAGCOORD.xy*.72);
	float n=bruit(g+t*43.)-.5;
	float nc=bruit(floor(FRAGCOORD.xy*.31)+t*17.)-.5;
	float fort=grain*(.085+.20*gain*(1.-smoothstep(.0,.55,l2)));
	c+=n*fort+vec3(nc,-.4*nc,.7*-nc)*fort*.55*gain;
	c+=grain*teinte*.012*sin(FRAGCOORD.y*2.0944);
	c+=parasites*teinte*.10*(bruit(vec2(floor(uv.y*230.),t))-.5);
	c*=1.-teinte*(.58*smoothstep(.56,1.08,r)+.12*smoothstep(.1,.6,r));
	if(jumelles){
		float d=length(vec2(abs(p.x)-.24,p.y));
		c*=1.-smoothstep(.404,.444,d);
		if((abs(p.y)<.001 && abs(p.x)<.09)||(abs(p.x)<.0008&&abs(p.y)<.058)) c*=.39;
	}
	COLOR=vec4(c,1.);
}
