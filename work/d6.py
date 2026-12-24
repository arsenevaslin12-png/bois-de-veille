from ed import ed
ed('scripts/bete.gd',('	for m in Outils.mailles(modele):\n		for i in m.mesh.get_surface_count():\n','	preload("res://scripts/pelage.gd").poser(Outils.mailles(modele)[0], sk, modele, "biche" if biche else espece)\n	for m in Outils.mailles(modele):\n		if m.name == "Pelage": continue\n		for i in m.mesh.get_surface_count():\n'))
ed('scripts/encolure.gd',('		if not m.skin: continue\n','		if not m.skin or m.name == "Pelage": continue\n') if False else ('			if not m.skin: continue\n','			if not m.skin or m.name == "Pelage": continue\n'),
('var pointe := Vector3.ZERO\n','var pointe := Vector3.ZERO\nvar atlas := -1            # là où le crâne pivote vraiment\n'),
('	machoire = sk.find_bone(','	if grand: atlas = sk.find_bone("neck2")\n	machoire = sk.find_bone('),
('	post._incliner(sk, tete, Basis(Vector3.BACK, roulis + .5 * coup * signf(roulis_but + .01)) * Basis(Vector3.UP, lacet * .25) * Basis(Vector3.RIGHT, -.5 * coup))\n','	_pencher(sk, Basis(Vector3.BACK, roulis + .5 * coup * signf(roulis_but + .01)) * Basis(Vector3.UP, lacet * .25) * Basis(Vector3.RIGHT, -.5 * coup))\n'),
('		post._incliner(sk, tete, Basis(Vector3.RIGHT, clampf(','		_pencher(sk, Basis(Vector3.RIGHT, clampf('),
('func appliquer(dt: float) -> void:\n','''func _pencher(sk: Skeleton3D, r: Basis) -> void: # le crâne tourne autour de l'atlas, le cou garde sa longueur
	if atlas < 0:
		post._incliner(sk, tete, r)
		return
	var g := sk.get_bone_global_pose(tete)
	var o := sk.get_bone_global_pose(atlas).origin
	var h_ := Transform3D(r * g.basis, o + r * (g.origin - o))
	var l := sk.get_bone_global_pose(sk.get_bone_parent(tete)).affine_inverse() * h_
	sk.set_bone_pose_rotation(tete, l.basis.get_rotation_quaternion())
	sk.set_bone_pose_position(tete, l.origin)

func appliquer(dt: float) -> void:
	if atlas >= 0: post.get_skeleton().set_bone_pose_position(tete, post.get_skeleton().get_bone_rest(tete).origin)
'''))
t=open('../jeu/outils/gros_plans.gd',encoding='utf8').read()
t=t.replace('			b.etat = "broute" if phase != "marche" else "va"\n','			b.etat = "va" if phase == "marche" else "guette" if phase == "debout" else "broute" if b.espece == "cerf" else "boit"\n')
open('../jeu/outils/gros_plans.gd','w',encoding='utf8',newline='\n').write(t)
