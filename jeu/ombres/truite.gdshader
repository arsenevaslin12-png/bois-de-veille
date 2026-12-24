shader_type spatial;
render_mode cull_disabled;
uniform sampler2D robe:source_color,filter_linear_mipmap_anisotropic;
uniform sampler2D ecailles:hint_normal,filter_linear_mipmap;
instance uniform float battement=0.;
void vertex(){
	// Le museau reste stable. L’onde se propage du milieu du dos à la caudale.
	float t=clamp((.77-VERTEX.z)/1.72,0.,1.);
	float phase=battement-5.3*t;
	VERTEX.x+=.215*t*t*sin(phase);
	VERTEX.z+=.028*t*t*cos(phase*2.);
	NORMAL.z+=NORMAL.x*(.25*t*sin(phase)-.66*t*t*cos(phase));
	NORMAL=normalize(NORMAL);
}
void fragment(){
	ALBEDO=texture(robe,UV).rgb*vec3(1.09,1.08,1.03);
	NORMAL_MAP=texture(ecailles,UV).rgb;
	NORMAL_MAP_DEPTH=.65;
	ROUGHNESS=.34;
	SPECULAR=.64;
}
