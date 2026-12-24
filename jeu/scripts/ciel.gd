class_name Ciel
extends Node3D
## Une journée complète. heure : 0 à 24. Le jour dure plus longtemps que la nuit.
@export var heure := 9.0
var vitesse := 24.0 / (22.0 * 60.0)   # 22 minutes réelles par journée
var env := Environment.new()
var soleil := DirectionalLight3D.new()
var lune := DirectionalLight3D.new()
var m := ShaderMaterial.new()
var couvert := .42
func _ready() -> void:
	m.shader = load("res://ombres/ciel.gdshader"); var s := Sky.new(); s.sky_material = m; s.process_mode = Sky.PROCESS_MODE_REALTIME; s.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY; env.sky = s; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_white = 6.
	env.ssao_enabled = true; env.ssao_radius = 1.1; env.ssao_intensity = 1.8; env.ssil_enabled = false; env.glow_enabled = true; env.glow_intensity = .35; env.glow_bloom = .04; env.glow_hdr_threshold = 1.3
	env.volumetric_fog_enabled = true; env.volumetric_fog_length = 90.; env.volumetric_fog_detail_spread = 1.6; env.volumetric_fog_anisotropy = .55; env.volumetric_fog_ambient_inject = .25; env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_aerial_perspective = .75; env.fog_sky_affect = .0
	# Une image d'hiver : couleurs retenues, ombres moins bleues.
	env.adjustment_enabled = true; env.adjustment_saturation = .93; env.adjustment_contrast = 1.10; env.adjustment_brightness = 1.02
	var w := WorldEnvironment.new(); w.environment = env; add_child(w)
	for l in [soleil, lune]: l.shadow_enabled = true; l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; l.directional_shadow_max_distance = 80.; l.directional_shadow_split_1 = .1; l.directional_shadow_split_2 = .26; l.directional_shadow_split_3 = .55; l.shadow_blur = 1.52; l.shadow_normal_bias = .92; l.shadow_bias = .04; l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(l)
	soleil.light_angular_distance = .0; soleil.light_volumetric_fog_energy = 2.4; lune.light_color = Color(.62, .74, 1.); lune.light_volumetric_fog_energy = .8; maj()
func nuit() -> float: return 1. - smoothstep(-.10, .12, elevation())
func elevation() -> float: return sin((heure - 7.0) / 11.0 * PI) if heure >= 7. and heure <= 18. else -sin(fposmod(heure - 18., 24.) / 13. * PI)
func maj() -> void:
	var a := (heure - 7.) / 11. * PI if heure >= 7. and heure <= 18. else PI + fposmod(heure - 18., 24.) / 13. * PI; var d := Vector3(cos(a) * .92, sin(a) * .72, .46 + .1 * sin(a)).normalized(); var l := Vector3(-cos(a) * .7, -sin(a) * .85, -.42).normalized(); var e := d.y; var j := smoothstep(-.06, .20, e); var cr := smoothstep(-.12, .02, e) * (1. - smoothstep(.06, .34, e))
	soleil.look_at_from_position(d * 10., Vector3.ZERO); lune.look_at_from_position(l * 10., Vector3.ZERO); soleil.light_energy = 2.5 * smoothstep(-.02, .22, e) * (1. - couvert * .35); soleil.light_color = Color(1., .56, .30).lerp(Color(1., .955, .88), smoothstep(.02, .40, e)); soleil.visible = e > -.03; lune.light_energy = .62 * (1. - smoothstep(-.12, .02, e)) * smoothstep(.0, .2, l.y); lune.visible = lune.light_energy > .005 and not soleil.visible
	m.set_shader_parameter("soleil", d); m.set_shader_parameter("lune", l); m.set_shader_parameter("couvert", couvert); env.ambient_light_energy = lerpf(5.2, 1.05, j); env.ambient_light_color = Color(.56, .68, .88); env.ambient_light_sky_contribution = lerpf(1., .62, j)
	var h := Color(.030, .046, .080).lerp(Color(.58, .69, .82), j).lerp(Color(.62, .40, .34), cr * .5); env.fog_light_color = h; env.fog_density = lerpf(.0034, .00055, j) + cr * .0012; env.volumetric_fog_density = lerpf(.013, .0050, j) + cr * .012; env.volumetric_fog_albedo = Color(.82, .87, .94); env.volumetric_fog_emission = h * lerpf(.35, .05, j); env.tonemap_exposure = lerpf(1.70, 1.0, j); env.adjustment_saturation = lerpf(.70, .93, j)
	var rafales := smoothstep(.5,.95,couvert)
	env.fog_density += rafales*.0024
	env.volumetric_fog_density += rafales*.005
func _process(dt: float) -> void: heure = fposmod(heure + dt * vitesse * (1.35 if nuit() > .5 else 1.), 24.); maj()
