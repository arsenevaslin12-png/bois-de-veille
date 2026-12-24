shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Peau, os et chairs du Wendigo : textures cuites depuis la version film, sang mouillé, givre et neige accrochée.
uniform sampler2D couleur:source_color,filter_linear_mipmap_anisotropic; uniform sampler2D rugosite:filter_linear_mipmap_anisotropic; uniform sampler2D relief:hint_normal,filter_linear_mipmap_anisotropic; uniform sampler2D creux:filter_linear_mipmap;
uniform float tete=0.; uniform float neige=.35; varying vec3 r;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float b3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){r=CUSTOM0.xyz;}
void fragment(){
 vec3 c=texture(couleur,UV).rgb;float a=texture(creux,UV).r;float rug=texture(rugosite,UV).r;
 float sang=smoothstep(.04,.16,c.r-c.g*1.8-c.b*.4);
 vec3 haut=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 float n=smoothstep(.52,.80,haut.y+.35*(b3(r*24.)-.5)+.25*(b3(r*90.)-.5))*neige*(1.-sang);
 ALBEDO=mix(c*mix(1.,a,.55),vec3(.72,.77,.84),n);
 ROUGHNESS=mix(mix(clamp(rug,.12,1.),.20,sang*.75),.8,n);SPECULAR=mix(.38,.55,sang);
 NORMAL_MAP=texture(relief,UV).rgb;NORMAL_MAP_DEPTH=1.15;
 AO=a;AO_LIGHT_AFFECT=.55;
 BACKLIGHT=vec3(.16,.03,.02)*sang*(1.-n);
}
