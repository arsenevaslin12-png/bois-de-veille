class_name Allegement
## Un tabouret ne se voit pas à cent mètres : chaque objet fixe cesse d'être dessiné
## selon sa taille, et les plus petits ne portent pas d'ombre. Passe une fois par partie.
const PAR_METRE := 46.
static func appliquer(racines: Array) -> void:
	for r in racines:
		if not r: continue
		# L'ombre d'un feu redessine toute la scène autour de lui : seulement quand on est près.
		for l in r.find_children("*", "OmniLight3D", true, false):
			if l.distance_fade_enabled: continue
			l.distance_fade_enabled = true
			l.distance_fade_shadow = 16.
			l.distance_fade_begin = maxf(48., l.omni_range * 5.)
			l.distance_fade_length = 14.
		for n in r.find_children("*", "GeometryInstance3D", true, false):
			var g: GeometryInstance3D = n
			if g is GPUParticles3D or g is MultiMeshInstance3D or g.has_meta("allege") or g.visibility_range_end > 0.: continue
			if g is MeshInstance3D and (not g.mesh or g.skin): continue
			g.set_meta("allege", true)
			var t := (g.global_transform.basis * g.get_aabb().size).length()
			if g is MeshInstance3D and g.mesh is ArrayMesh and g.mesh.get_faces().size() > 24000: g.lod_bias = .34
			if t <= 0. or t > 9.: continue
			g.visibility_range_end = clampf(t * PAR_METRE, 30., 230.)
			g.visibility_range_end_margin = 2.
			if t < .5: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
