shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled,skip_vertex_transform;
// Une vraie simulation de feu, en 64 images. La couleur suit la chaleur : braise, orange, jaune pâle.
uniform sampler2D planche:filter_linear,repeat_disable;
uniform sampler2D profondeur:hint_depth_texture,filter_linear;
uniform float decalage=0.;
uniform float force=1.;
uniform float vitesse=26.;
varying float vie;
void vertex(){
	// Face au regard, mais toujours debout.
	vec3 o=MODEL_MATRIX[3].xyz;
	vec3 v=CAMERA_POSITION_WORLD-o;
	v.y=0.;
	v=normalize(v+vec3(1e-4,0.,0.));
	vec3 d=vec3(v.z,0.,-v.x);
	float k=length(MODEL_MATRIX[1].xyz);
	float x=VERTEX.x;
	float h=UV.y<.5?1.:0.;
	x+=.05*h*sin(TIME*1.7+decalage*9.);
	vec3 w=o+(d*x+vec3(0.,VERTEX.y,0.)+v*.06)*k;
	VERTEX=(VIEW_MATRIX*vec4(w,1.)).xyz;
}
float lire(vec2 u,float i){
	i=mod(i,64.);
	vec2 c=vec2(mod(i,8.),floor(i/8.));
	return texture(planche,(c+clamp(u,.008,.992))/8.).r;
}
void fragment(){
	float t=TIME*vitesse+decalage*64.;
	float i=floor(t);
	vec2 u=UV;
	if(decalage>.5)u.x=1.-u.x;
	float a=mix(lire(u,i),lire(u,i+1.),t-i);
	a*=a;
	float z=texture(profondeur,SCREEN_UV).r;
	vec4 p=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float doux=clamp((VERTEX.z-p.z/p.w)*9.,0.,1.);
	vec3 c=mix(vec3(.85,.085,.008),vec3(1.,.31,.045),smoothstep(.03,.32,a));
	c=mix(c,vec3(1.,.66,.26),smoothstep(.28,.78,a));
	ALBEDO=c*a*doux*force*1.55;
}
