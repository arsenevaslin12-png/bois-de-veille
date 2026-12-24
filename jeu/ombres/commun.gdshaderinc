global uniform vec3 centre_joueur;
float h21(vec2 p){// Le même coin doit donner la même valeur dans ses quatre cellules, même avec fusion des opérations flottantes.
	uvec2 q=uvec2(ivec2(p));
	uint h=q.x*1597334677u+q.y*3812015801u;
	h=(h^(h>>16u))*2246822519u;
	h=(h^(h>>13u))*3266489917u;
	return float(h^(h>>16u))*(1./4294967296.);
}
float bruit(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y);}
vec2 g22(vec2 p){float a=6.2831853*h21(p);return vec2(cos(a),sin(a));}
float pn(vec2 p){vec2 i=floor(p),f=p-i,u=f*f*f*(f*(f*6.-15.)+10.);return mix(mix(dot(g22(i),f),dot(g22(i+vec2(1,0)),f-vec2(1,0)),u.x),mix(dot(g22(i+vec2(0,1)),f-vec2(0,1)),dot(g22(i+vec2(1,1)),f-vec2(1,1)),u.x),u.y);}
float fbm(vec2 p){float s=0.,a=.5;for(int k=0;k<4;k++){s+=a*bruit(p);p=p*2.07+17.3;a*=.5;}return s;}
float trame(vec2 f){return fract(52.9829189*fract(dot(f,vec2(.06711056,.00583715))));}
