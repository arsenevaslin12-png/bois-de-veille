shader_type spatial;
render_mode cull_back,depth_draw_opaque,shadows_disabled;
// Le flanc ouvert : bords de peau retroussés, chair luisante, noir au fond. Même maille que le pelage.
uniform vec3 centre=vec3(0.,1.,0.); uniform float rayon=.3; varying vec3 r;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){r=CUSTOM0.xyz;VERTEX+=NORMAL*.004;}
void fragment(){
 float d=length((r-centre)*vec3(.55,1.,.85))/rayon+.55*(b3(r*13.)-.5)+.25*(b3(r*37.)-.5);if(d>1.)discard;
 vec3 vue=normalize((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD);float n=b3(r*vec3(22.,60.,22.)),m=b3(r*90.);
 vec3 c=mix(vec3(.030,.003,.003),vec3(.15,.012,.010),n*.75+m*.25);float gras=smoothstep(.90,.97,d);c=mix(c,vec3(.24,.13,.09),gras*(.25+.5*m));float fond=1.-smoothstep(.10,.62,d);c*=1.-.93*fond;
 vec3 h=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);float givre=smoothstep(.5,.95,h.y)*smoothstep(.58,.80,b3(r*31.)*.6+m*.4);c=mix(c,vec3(.50,.52,.57),givre*.5*(1.-fond));ALBEDO=c;ROUGHNESS=mix(.20,.55,m)+.25*givre;SPECULAR=.45;NORMAL=normalize(NORMAL+.5*(vec3(b3(r*40.),b3(r*40.+9.),b3(r*40.+17.))-.5));AO=1.-.8*fond;AO_LIGHT_AFFECT=.9;
}
