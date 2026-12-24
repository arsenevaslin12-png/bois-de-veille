shader_type sky;
render_mode use_quarter_res_pass;
uniform vec3 soleil=vec3(0.,1.,0.); uniform vec3 lune=vec3(0.,-1.,0.); uniform float couvert=.45; uniform float nuit=0.;
float h(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float h2(vec2 p){// Le même coin doit donner la même valeur dans ses quatre cellules, même avec fusion des opérations flottantes.
	uvec2 q=uvec2(ivec2(p));
	uint h=q.x*1597334677u+q.y*3812015801u;
	h=(h^(h>>16u))*2246822519u;
	h=(h^(h>>13u))*3266489917u;
	return float(h^(h>>16u))*(1./4294967296.);
}
float b(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float fb(vec2 p){float s=0.,a=.5;for(int k=0;k<6;k++){s+=a*b(p);p=p*2.03+11.7;a*=.5;}return s;}
void sky(){
 vec3 d=EYEDIR;float y=max(d.y,0.),el=soleil.y,mu=dot(d,soleil);float jour=smoothstep(-.12,.22,el),cr=smoothstep(-.22,.02,el)*(1.-smoothstep(.05,.38,el));
 vec3 ze=mix(vec3(.010,.017,.038),vec3(.085,.21,.50),jour),ho=mix(vec3(.030,.044,.074),vec3(.56,.69,.83),jour);ho=mix(ho,mix(vec3(.55,.30,.32),vec3(1.05,.46,.17),pow(max(mu,0.),2.)*.8+.2),cr*.85);ze=mix(ze,vec3(.10,.12,.28),cr*.6);
 vec3 c=mix(ho,ze,pow(y,.42));c+=vec3(1.,.62,.34)*pow(max(mu,0.),8.)*(.16*jour+.42*cr);c+=vec3(1.,.9,.72)*pow(max(mu,0.),350.)*.8*jour;
 if(!AT_CUBEMAP_PASS){float di=smoothstep(.99965,.9998,mu)*step(0.,d.y);c+=vec3(1.,.93,.8)*di*22.*smoothstep(-.03,.03,el);}
 float nt=1.-jour;if(nt>.02){vec3 q=floor(d*260.);float e=step(.9978,h(q))*smoothstep(.02,.25,d.y);c+=vec3(.75,.85,1.)*e*(.25+.75*h(q+7.))*nt*(1.-couvert*.6);float ml=dot(d,lune);float dl=smoothstep(.99935,.9995,ml);c+=vec3(.82,.88,1.)*(dl*(.75+.35*b(d.xy*90.))*1.6+pow(max(ml,0.),220.)*.10+pow(max(ml,0.),12.)*.02)*nt;}
 if(d.y>.0){vec2 p=d.xz/(d.y+.14)*1.15+vec2(TIME*.0045,TIME*.002);float n=fb(p*1.35+fb(p*.8)*.7),k=smoothstep(1.-couvert*.95,1.32-couvert*.72,n+.30)*smoothstep(0.,.16,d.y);float l=clamp(.55+(n-fb(p*1.35+soleil.xz*.16))*3.4,0.,1.);vec3 cl=mix(vec3(.42,.47,.55),vec3(1.02,1.,.97),l)*jour;cl=mix(cl,mix(vec3(.34,.24,.32),vec3(1.15,.52,.28),l),cr*.8)+vec3(.012,.016,.026)*(1.+l*1.6)*nt;c=mix(c,cl,k*.88);}
 if(d.y<0.)c=mix(ho,ho*.55,clamp(-d.y*4.,0.,1.));COLOR=c;
}
