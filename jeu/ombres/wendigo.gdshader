shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// couche 0 : la peau ; au-dessus : le pelage, en coquilles
uniform float couche=0.; uniform float nb=9.; varying vec3 r; varying float lon;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){r=CUSTOM0.xyz;lon=UV.x;if(couche>0.){float t=couche/nb;float l=lon*.085*(.55+.9*b3(r*7.));vec3 bas=(inverse(MODEL_MATRIX)*vec4(0.,-1.,0.,0.)).xyz;VERTEX+=normalize(NORMAL+normalize(bas)*t*t*.95)*l*t;}}
void fragment(){vec3 c=COLOR.rgb;float n=b3(r*38.),g=b3(r*9.);
 if(couche>0.&&lon<.10)discard;
 if(couche>0.){float t=couche/nb;vec3 q=r*vec3(150.,150.,60.);vec3 a=abs(NORMAL);vec3 i=floor(q);float h=h31(i);vec3 f=fract(q)-.5;float d=length(f);float touffe=b3(r*60.)*.55+.45;d=length(f.xy);if(h*touffe<t*.62||d>.60*(1.-t*.7))discard;vec3 p=mix(vec3(.010,.008,.007),vec3(.074,.058,.047),t)*(.55+.9*h31(i+9.))*(.7+.6*g);ALBEDO=p;ROUGHNESS=.85;SPECULAR=.12;AO=.25+.75*t;AO_LIGHT_AFFECT=.7;}
 else{
    ALBEDO=c*(.45+.8*g)*(.6+.6*n);
    if(lon>.1)ALBEDO*=.34;
    ROUGHNESS=mix(.62,.9,n);SPECULAR=.32;
    // Dans le repère du crâne au repos. Deux sutures irrégulières et
    // microfissures brunes sur l'os, sans glissement pendant le hochement.
    if(r.z>.78 && r.y>.99 && lon<.12){
        float suture=abs(r.x+.037+.037*(r.z-1.)+.019*(n-.5)+.007*(b3(r*98.)-.5));
        float branche=abs(r.y-1.24+.56*abs(r.x+.04)+.024*(n-.5));
        float fissure=(1.-smoothstep(.0008,.0038,min(suture,branche)))*smoothstep(.045,.175,c.r);
        float grain=b3(r*193.);
        ALBEDO*=mix(.91,1.23,grain)*(1.-.86*fissure);
        ROUGHNESS=.74+.21*grain;
        SPECULAR=.21;
        float orbite=length((r-vec3(-.034,1.126,1.201))*vec3(1.,1.4,1.));
        float oeil=1.-smoothstep(.004,.012,orbite);
        EMISSION=vec3(.88,.52,.24)*max(oeil,step(UV.y,.5))*1.76;
        ROUGHNESS=mix(ROUGHNESS,.09,oeil);
    }
 }
 // Givre localisé sur les pointes des soies de la nuque et du garrot.
 if(r.y>1.04 && r.z<.96 && couche>4.){
    float glace=smoothstep(.57,.85,n)*smoothstep(1.04,1.37,r.y)*smoothstep(4.,9.,couche);
    ALBEDO=mix(ALBEDO,vec3(.45,.51,.55),glace*.78);
    ROUGHNESS=mix(ROUGHNESS,.38,glace);
 }
}
