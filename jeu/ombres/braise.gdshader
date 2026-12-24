shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_back,shadows_disabled;
// Le lit de braises respire lentement entre les bûches.
uniform sampler2D grains:filter_linear_mipmap,repeat_enable;
uniform float force=1.;
void fragment(){
	vec2 p=UV-.5;
	float r=length(p)*2.;
	vec3 g=texture(grains,UV*.23).rgb;
	float souffle=.62+.38*sin(TIME*.9+g.r*11.);
	float b=smoothstep(.46,.70,g.g*.6+g.b*.5+(.36-r*.42));
	ALBEDO=mix(vec3(.9,.09,.01),vec3(1.,.42,.09),b*souffle)*b*souffle*(1.-smoothstep(.55,1.,r))*force*3.2;
}
