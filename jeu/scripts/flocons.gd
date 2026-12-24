extends GPUParticles3D
## Flocons en coordonnées monde. Seul l'émetteur suit la caméra.
var partie: Partie
var precedent := Vector3.INF
var masque := false

func _ready() -> void:
	partie = get_parent()
	amount = 2300
	lifetime = 10.4
	fixed_fps = 30
	local_coords = false
	preprocess = 9.
	visibility_aabb = AABB(Vector3(-23,-24,-23),Vector3(46,27,46))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flocon := QuadMesh.new()
	flocon.size = Vector2(.029,.033)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = Outils.rond()
	mat.proximity_fade_enabled = true
	mat.proximity_fade_distance = .11
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = .68
	mat.distance_fade_max_distance = 1.53
	flocon.material = mat
	draw_pass_1 = flocon
	var pr := ParticleProcessMaterial.new()
	pr.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pr.emission_box_extents = Vector3(12.5,1.3,12.5)
	pr.direction = Vector3(.21,-1.,-.08).normalized()
	pr.spread = 11.
	pr.initial_velocity_min = .86
	pr.initial_velocity_max = 1.53
	pr.gravity = Vector3(.013,-.018,.011)
	pr.scale_min = .42
	pr.scale_max = 1.14
	pr.turbulence_enabled = true
	pr.turbulence_noise_scale = 1.7
	pr.turbulence_noise_strength = .43
	pr.turbulence_influence_min = .025
	pr.turbulence_influence_max = .093
	var rampe := GradientTexture1D.new()
	var couleur := Gradient.new()
	couleur.offsets = PackedFloat32Array([0.,.16,.68,1.])
	couleur.colors = PackedColorArray([Color(1,1,1,0),Color(1,1,1,.91),Color(.89,.94,1,.82),Color(.78,.87,1,0)])
	rampe.gradient = couleur
	pr.color_ramp = rampe
	process_material = pr
	emitting = false

func _process(_delta: float) -> void:
	var vue := get_viewport().get_camera_3d()
	if not vue or not partie.interface.prete: return
	var centre := vue.global_position
	var interieur := partie.lieux.dedans(centre-Vector3.UP*1.35)!=""
	if interieur:
		visible = false
		emitting = false
		masque = true
		return
	visible = true
	amount_ratio = .46+.54*partie.vivants.tempete
	var flux := partie.vivants.vent*(.32+.94*partie.vivants.tempete)
	position = centre+Vector3.UP*5.92-flux*4.2
	(process_material as ParticleProcessMaterial).direction = (flux+Vector3.DOWN).normalized()
	(process_material as ParticleProcessMaterial).gravity = flux*.046+Vector3.DOWN*.026
	if masque or precedent.distance_squared_to(centre)>100.:
		masque = false
		restart()
		emitting = true
	precedent = centre
	var luminosite := lerpf(1.,.28,partie.ciel.nuit())
	(process_material as ParticleProcessMaterial).color = Color(luminosite,luminosite,luminosite,.83)
