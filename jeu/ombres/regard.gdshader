shader_type canvas_item;
render_mode unshaded;
// Ce que voit la bête : presque plus de couleur, le chaud qui brûle, les bords qui filent quand elle court.
uniform sampler2D ecran:hint_screen_texture,filter_linear_mipmap,repeat_disable; uniform float vitesse=0.; uniform float pouls=0.; uniform float ferme=0.; uniform float gain=1.;
float h(vec2 p){vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
void fragment(){vec2 uv=SCREEN_UV;float asp=SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;vec2 p=(uv-.5)*vec2(asp,1.);float r=length(p);
 uv=.5+(uv-.5)*(1.-.05*pouls*(1.-r));vec3 c=vec3(0.);float s=(.010+.075*vitesse)*r*r*1.8;for(int i=0;i<9;i++){float k=(float(i)+h(FRAGCOORD.xy)*.9)/9.;vec2 q=uv+(uv-.5)*-s*k;c+=vec3(textureLod(ecran,q+(uv-.5)*.006*r,.6).r,textureLod(ecran,q,.6).g,textureLod(ecran,q-(uv-.5)*.006*r,.6).b);}c/=9.;c=c*gain/(1.+.35*c*(gain-1.));
 float chaud=smoothstep(.16,.55,c.r-max(c.g,c.b));float l=dot(c,vec3(.30,.55,.15));vec3 f=vec3(l*.80,l*.90,l*.98);f=mix(f,f*f*1.7,.45);f=mix(f,vec3(1.25,.42,.12)*(.35+1.5*c.r),chaud);
 f*=1.-.92*smoothstep(.34,.92,r*(1.+.10*pouls));float paup=smoothstep(.0,.10,abs(p.y)-(.52*(1.-ferme)));f*=1.-paup;f+=(h(FRAGCOORD.xy+TIME*60.)-.5)*.035;COLOR=vec4(f,1.);}
