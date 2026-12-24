shader_type spatial;
// La manche de la doudoune, vue par celui qui la porte.
uniform vec3 teinte=vec3(.2,.05,.03); varying vec3 o;
float h(vec2 p){vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
float b(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
uniform float pas=5.; uniform bool long_v=true;
void vertex(){vec2 u=long_v?UV:UV.yx;float s=abs(sin(3.14159*(u.y*pas+.05*sin(u.x*19.))));VERTEX+=NORMAL*.009*(pow(s,.5)-.35);}
void fragment(){vec2 u=long_v?UV:UV.yx;float s=abs(sin(3.14159*(u.y*pas+.05*sin(u.x*19.))));float cr=smoothstep(.34,.0,s);float n=b(u*vec2(60.,160.)),n2=b(u*vec2(240.,40.));
 float hh=.010*pow(s,.5)+.0016*(n2-.5)*(cr+.3)+.0010*(n-.5);vec3 N=NORMAL;vec3 vx=dFdx(VERTEX),vy=dFdy(VERTEX);float hx=dFdx(hh),hy=dFdy(hh);vec3 R1=cross(vy,N),R2=cross(N,vx);float dt=dot(vx,R1);NORMAL=normalize(abs(dt)*N-sign(dt)*(hx*R1+hy*R2)*.6+N*1e-10);
 ALBEDO=teinte*mix(1.05,.45,cr)*(.85+.3*n);ROUGHNESS=mix(.45,.62,n2);SPECULAR=.35;}
