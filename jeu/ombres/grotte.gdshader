shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Roche souterraine. Couleur de sommet : glace, humidité, saleté de tanière, creux.
uniform sampler2D roche:source_color,filter_linear_mipmap_anisotropic,repeat_enable; uniform sampler2D roche_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fond:source_color,filter_linear_mipmap_anisotropic,repeat_enable; uniform sampler2D fond_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float dehors=0.; varying vec3 w; varying vec3 nw;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-vec3(600.,60.,0.)*(1.-dehors);nw=normalize(mat3(MODEL_MATRIX)*NORMAL);}
vec4 tri(sampler2D t,vec3 p,vec3 b){return texture(t,p.zy)*b.x+texture(t,p.xz)*b.y+texture(t,p.xy)*b.z;}
vec3 trin(sampler2D t,vec3 p,vec3 b,vec3 n){vec3 x=texture(t,p.zy).xyz*2.-1.,y=texture(t,p.xz).xyz*2.-1.,z=texture(t,p.xy).xyz*2.-1.;return normalize(vec3(0.,x.y,x.x)*b.x+vec3(y.x,0.,y.y)*b.y+vec3(z.x,z.y,0.)*b.z+n*1.15);}
void fragment(){
 vec3 n=normalize(nw);vec3 b=pow(abs(n),vec3(5.));b/=b.x+b.y+b.z;float g1=b3(w*.7),g2=b3(w*3.1),g3=b3(w*13.);
 float sol=smoothstep(.55,.85,n.y+.25*(g2-.5));
 vec3 a=mix(tri(roche,w*.42,b).rgb,tri(roche,w.yzx*1.31+.37,b.yzx).rgb,.36),c=tri(fond,w*.62,b).rgb;vec3 na=normalize(trin(roche_n,w*.42,b,n)*.62+trin(roche_n,w*1.31,b,n)*.38),nc=trin(fond_n,w*.62,b,n);
 vec3 teinte=mix(vec3(.56,.56,.57),vec3(.72,.66,.58),g1);vec3 alb=mix(a*teinte,c*vec3(.60,.55,.50),sol);vec3 nn=normalize(mix(na,nc,sol));
 float strate=smoothstep(.46,.54,b3(vec3(w.x*.4,w.y*5.5+g1*3.,w.z*.4)));alb*=mix(.78,1.12,strate);
 float hum=COLOR.g;float coule=smoothstep(.52,.72,b3(vec3(w.x*2.6,w.y*.35,w.z*2.6)))*hum;float flaque=smoothstep(.50,.66,b3(vec3(w.x*.9,0.,w.z*.9)))*sol*hum;
 float rug=mix(.90,.52,hum*.6)-.30*coule;alb*=1.-.38*max(coule,hum*.45);rug=mix(rug,.05,flaque);nn=normalize(mix(nn,n,flaque*.9));alb*=1.-.45*flaque;
 float calc=smoothstep(.60,.75,g2*.5+g3*.5)*(1.-sol)*hum;alb=mix(alb,vec3(.46,.41,.33),calc*.55); // calcite
 float sale=COLOR.b*(1.-dehors);alb=mix(alb,alb*vec3(.52,.36,.28)+vec3(.012,.004,.003),sale*.75);float tache=smoothstep(.56,.66,b3(w*1.7+7.)*.62+g3*.24+b3(w*5.7)*.14)*sale;alb=mix(alb,vec3(.045,.006,.005),tache*.85);rug=mix(rug,.34,tache*sol);
 float gl=smoothstep(.30,.65,COLOR.r+.35*(g2-.5));
 if(gl>.01){ // la glace : on voit à travers la surface, des fractures à trois profondeurs, des bulles, puis la roche sombre
  vec3 vue=normalize((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD);vec3 ic=mix(vec3(.030,.085,.105),vec3(.085,.19,.22),g1);float voile=0.;
  for(int k=0;k<3;k++){float p=.06+.17*float(k);vec3 q=w+vue*p;vec3 wq=q+(vec3(b3(q*5.),b3(q*5.+11.),b3(q*5.+23.))-.5)*.42;float f=abs(b3(wq*vec3(1.5,.62,1.5)+float(k)*7.)-.5);float fine=abs(b3(wq*vec3(4.1,1.7,4.1)+float(k)*3.)-.5);float fr=1.-smoothstep(0.,.010,f);fr+=.45*(1.-smoothstep(0.,.012,fine))*smoothstep(.5,.7,b3(q*.8+3.));voile+=fr*exp(-p*4.5)*.5;voile+=.30*smoothstep(.71,.80,b3(q*21.))*smoothstep(.55,.75,b3(q*1.6+9.))*exp(-p*5.);}
  ic+=vec3(.30,.44,.48)*voile;float givre=smoothstep(.62,.95,n.y+.25*(g3-.5))+.55*smoothstep(.60,.80,b3(w*2.1)*.7+g3*.3);givre=clamp(givre,0.,1.);ic=mix(ic,vec3(.50,.57,.62),givre*.75);
  vec3 onde=normalize(n+.30*vec3(b3(w*2.2)-.5,b3(w*2.2+9.)-.5,b3(w*2.2+17.)-.5)+.10*vec3(b3(w*9.)-.5,b3(w*9.+9.)-.5,b3(w*9.+17.)-.5));
  alb=mix(alb,ic,gl);rug=mix(rug,mix(.06,.72,givre),gl);nn=normalize(mix(nn,onde,gl));BACKLIGHT=vec3(.03,.07,.09)*gl;}
 if(dehors>.5){float ne=smoothstep(.42,.66,n.y+.30*(g2-.5)+.12*(g3-.5));alb=mix(alb,vec3(.80,.85,.92),ne);rug=mix(rug,.78,ne);nn=normalize(mix(nn,n,ne*.7));}
 alb*=mix(.35,1.,smoothstep(.02,.45,COLOR.a));ALBEDO=alb;ROUGHNESS=clamp(rug,.04,1.);SPECULAR=.45;NORMAL=normalize((VIEW_MATRIX*vec4(nn,0.)).xyz);AO=mix(.18,1.,COLOR.a);AO_LIGHT_AFFECT=.42;
}
