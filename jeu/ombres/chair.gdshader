shader_type spatial;
// Une plaie : muscle sombre et humide, l'os clair au centre, des lambeaux autour.
varying vec3 o;
float h(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){o=NORMAL;VERTEX*=1.+.34*(b(NORMAL*4.)-.5)+.20*(b(NORMAL*11.)-.5);}
void fragment(){float n=b(o*5.),m=b(o*17.);float os=smoothstep(.93,.96,abs(o.y)+.05*(m-.5));float g=b(o*31.);vec3 c=mix(vec3(.038,.002,.002),vec3(.17,.010,.008),n*.6+m*.4);c=mix(c,vec3(.30,.17,.10),smoothstep(.68,.80,m)*.35);ALBEDO=mix(c,vec3(.40,.31,.22),os*.7);ROUGHNESS=mix(.24,.55,g);SPECULAR=.45;}
