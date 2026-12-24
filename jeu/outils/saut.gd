extends RefCounted
## Les tremplins sculptés dans la pente : on s'élance, on mesure le vol, on photographie.
func lancer(e) -> void:
	var P: Partie = e.P
	var j := P.moi
	e.heure(13.5)
	P.interface.visible = false
	var T: Array = JSON.parse_string(FileAccess.get_file_as_string("res://carte/tremplins.json"))
	var bons := 0
	var chutes := 0
	var mieux := 0.
	for k in mini(int(P.arg.get("n", "14")), T.size()):
		var s: Array = T[k]
		var d := Vector3(sin(s[2]), 0, cos(s[2]))
		var o := Vector3(s[0], 0, s[1]) - d * 6.2
		o.y = P.monde.sol(o.x, o.z) + .05
		j.global_position = o
		j.vie = 100.
		P.monde.suivre(o)
		for q in P.ski.paires.size(): if P.ski.paires[q].qui == j.id: P.ski._paire(q, 0, o, 0.)
		P.ski.corps.erase(j.id)
		P.ski._paire(0, j.id, o, 0.)
		j.rotation.y = atan2(-d.x, -d.z)
		P.ski.cap = j.rotation.y
		j.velocity = d * 11.
		var haut := 0.
		var vol := 0.
		var max_vol := 0.
		var n := 0
		var tombe := false
		for i in 200:
			await e.get_tree().physics_frame
			if i < 3: j.velocity = d * 11. + Vector3(0, j.velocity.y, 0)
			var h := j.global_position.y - P.monde.sol(j.global_position.x, j.global_position.z)
			haut = maxf(haut, h)
			vol = vol + 1. / 60. if h > .35 else 0.
			max_vol = maxf(max_vol, vol)
			if P.ski.tombe(j.id): tombe = true
			if P.arg.has("photos") and k < 2 and i in [18, 34, 48, 62, 76, 92]:
				await e.photo("saut-%d-%d" % [k, n])
				n += 1
		print("SAUT ", k, " vol ", snappedf(max_vol, .01), " s, hauteur ", snappedf(haut, .01), " m", " CHUTE" if tombe else "")
		if max_vol > .4: bons += 1
		if tombe: chutes += 1
		mieux = maxf(mieux, max_vol)
	print("SAUT BILAN ", bons, " vrais sauts, ", chutes, " chutes, plus long ", snappedf(mieux, .01), " s")
	e.verification(bons >= 5, "les tremplins font décoller")
