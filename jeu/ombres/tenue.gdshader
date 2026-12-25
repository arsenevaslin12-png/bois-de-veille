shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Nylon matelassé, toile de pantalon, cuir et sangles. Le repère de repos est dans les UV : la trame suit le tissu.
uniform vec3 teinte=vec3(.30,.09,.03); uniform vec3 teinte2=vec3(.03,.032,.036); uniform int genre=0; uniform float neige=.55; uniform float usure=.5;
uniform sampler2D trame:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 r;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){r=vec3(UV.x,1.-UV.y,UV2.x);}
void fragment(){
 float creux=COLOR.r,cout=COLOR.g;float px=length(fwidth(r));vec3 c=teinte;float rug=.52;float h=0.;float metal=0.;
 float n1=b3(r*34.),n2=b3(r*95.),n3=b3(r*vec3(210.,210.,60.));float grille=smoothstep(.86,1.,abs(sin(r.x*620.+r.y*620.)))+smoothstep(.86,1.,abs(sin(r.z*620.)));float fin=1.-smoothstep(.0004,.0022,px);
 if(genre==0){float ep=smoothstep(1.332,1.336,r.z+.05*abs(r.x));c=mix(teinte,teinte2,ep*.92);float cz=(1.-smoothstep(.0,.34,cout));c*=mix(1.,.62,cz);h+=.0011*(n3-.5)*(cz+.25)+.0009*(n1-.5);h+=.00006*grille*fin;
  float zip=(1.-smoothstep(.003,.005,abs(r.x-.006)))*step(r.y,-.02)*step(r.z,1.50);c=mix(c,vec3(.02)+.10*step(.5,fract(r.z*260.)),zip);rug=mix(.46,.60,n1);metal=zip*.5;}
 else if(genre==1){c=mix(teinte,teinte*.62,(1.-smoothstep(.35,.75,cout)));h+=.0010*(n1-.5)+.0005*(n2-.5)+.00005*grille*fin;rug=.80;c*=.88+.24*n1;}
 else if(genre==2){float sem=(1.-smoothstep(.4,.6,cout));c=mix(teinte*(.75+.6*n1),vec3(.018),sem);h+=.0006*(n2-.5);rug=mix(.62,.88,sem);}
 else{float cam=step(cout,.12),sangle=step(.12,cout)*step(cout,.52),tapis=step(.52,cout)*step(cout,.86);c=mix(c,vec3(.022,.023,.025),sangle);c=mix(c,teinte2,tapis);c=mix(c,vec3(.012),cam);h+=mix(.0009*(n1-.5)+.00008*grille*fin,.0003*abs(sin(r.z*900.+r.x*400.))*fin,sangle);rug=mix(.74,.30,cam);
  float led=cam*(1.-smoothstep(.0018,.0035,length(vec2(r.x-.017,r.z-1.304))));EMISSION=vec3(1.2,.03,.02)*led*step(r.y,-.19);}
 c*=mix(1.08,.50,smoothstep(.30,.95,creux));c=mix(c,c*vec3(.72,.68,.62)+vec3(.012,.010,.008),usure*smoothstep(.52,.80,b3(r*11.)*.6+n1*.4));
 vec3 N=NORMAL;vec3 vx=dFdx(VERTEX),vy=dFdy(VERTEX);float hx=dFdx(h),hy=dFdy(h);vec3 R1=cross(vy,N),R2=cross(N,vx);float dt=dot(vx,R1);float amp=1.-smoothstep(.003,.010,px);vec3 M=normalize(abs(dt)*N-sign(dt)*(hx*R1+hy*R2)*amp+N*1e-9);
 vec3 mo=normalize((INV_VIEW_MATRIX*vec4(M,0.)).xyz);float haut=smoothstep(.35,.85,mo.y+.35*(n1-.5));float colle=(1.-smoothstep(.06,.40,r.z))*smoothstep(.50,.80,n1*.55+n2*.45)*.8;
 float g=max(haut*smoothstep(.36,.62,n1*.5+n2*.5),colle*step(float(genre),2.5))*neige;c=mix(c,vec3(.72,.77,.84),clamp(g,0.,1.)*.88);
 // Galon cousu sur le haut des manches et liserés du sac, sans émission nocturne.
 if(genre==0 || genre==3){
  float bord=max(.001, fwidth(r.z));
  float zone=genre==0?smoothstep(.15,.19,abs(r.x)):1.;
  float ligne=abs(abs(r.z-(genre==0?1.26:1.13))-.023);
  float fil=zone*(1.-smoothstep(.006,.006+bord,ligne))*(1.-smoothstep(.01,.06,bord));
  c=mix(c,vec3(.69,.61,.41)*(.8+.2*n2),fil*.8);
  rug=mix(rug,.36,fil);
 }
 ALBEDO=c;ROUGHNESS=mix(rug,.86,g);METALLIC=metal;SPECULAR=.32;NORMAL=M;
}
