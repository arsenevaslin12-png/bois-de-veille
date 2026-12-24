shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "commun.gdshaderinc"

// Le scan apporte les fissures. La roche du sol conserve le même grain au pied et au dos.
uniform sampler2D scan : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roche : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cristal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grains : filter_linear_mipmap, repeat_enable;
uniform sampler2D lichen : source_color, filter_linear_mipmap, repeat_enable;
uniform bool fermeture = true;
uniform float gain = 1.0;
varying vec3 monde;
varying vec3 normale;
void vertex() {
    monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    normale = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
    vec3 n = normalize(normale);
    if (!FRONT_FACING) n = -n;
    vec3 p = monde * vec3(.34, .41, .34);
    vec3 poids = n*n;
    poids *= poids;
    poids /= max(dot(poids, vec3(1.)), .001);
    vec3 matiere = texture(roche, p.zy).rgb * poids.x
                 + texture(roche, p.xz).rgb * poids.y
                 + texture(roche, p.xy).rgb * poids.z;
    vec3 photo = texture(scan, UV).rgb * gain;
    float face = fermeture ? COLOR.r : 1.;
    float gris = dot(matiere, vec3(.3, .58, .12));
    vec3 base = mix(matiere * .69, photo * clamp(.57 + 3.55 * gris, .59, 1.53), face);
    float lum = dot(base, vec3(.3, .58, .12));
    base = mix(vec3(lum)*vec3(.96,.99,1.), base, .27);
    vec2 uvn = monde.xz + monde.y * vec2(.31, -.61);
    vec3 g = texture(grains, uvn * .11).rgb;
    float zone = g.r;
    float ecaille = texture(grains, uvn * .31).b - .5;
    vec3 croute = texture(lichen, uvn * .33).rgb;
    base = mix(base, croute * (.40 + 1.5*lum), smoothstep(.55, .80, g.g + (n.y-.2)*.18) * .55);
    vec2 facettes = texture(relief, UV).rg * 2. - 1.;
    float rebord = (zone-.5)*.24 + ecaille*.19 + (.14-gris)*.55 + facettes.y*.12*face;
    float neige = smoothstep(.470, .580, n.y + rebord);
    base *= mix(1., .68, smoothstep(.34, .48, n.y + rebord) * (1.-neige));
    vec2 glace = texture(cristal, monde.xz * .94).rg * 2. - 1.;
    vec2 detail = mix(facettes*face*.87 + vec2(gris-.14)*.45, glace*.20, neige);
    NORMAL_MAP = vec3(.5 + .5*detail, 1.);
    vec3 poudre = vec3(.80,.835,.885) * (.90 + .12*zone + .065*ecaille);
    ALBEDO = mix(base * (.89+.20*zone), poudre, neige);
    ROUGHNESS = mix(.91, .73, neige);
    SPECULAR = .31;
    AO = mix(.72, 1., smoothstep(-.85,.35,n.y));
    AO_LIGHT_AFFECT = .23;
}
