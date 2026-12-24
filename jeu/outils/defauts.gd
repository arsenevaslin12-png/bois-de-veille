extends RefCounted
## La neige et le pied des arbres, au soleil, à l'ombre et le soir.
func tester(E: Node) -> void:
	var P: Partie = E.P
	P.interface.visible = false
	P.interface.grain = 0.
	P.interface.teinte = 0.
	P.moi.armes.visible = false
	var m := P.monde
	var n := 0
	for i in int(m.c.narbres):
		if m.absents.has(i) or int(m.A[i * 6 + 5]) != 0: continue
		var o := Vector3(m.A[i * 6], m.A[i * 6 + 1], m.A[i * 6 + 2])
		if maxf(absf(o.x), absf(o.z)) > 150. or m.neige(o.x + 1., o.z + 1.) < .1 or m.pente(o.x, o.z) > .3 or not P.lieux.libre(o.x, o.z, 6.) or i % 7 != 3: continue
		var a := o + Vector3([2.6, -3.4, 1.6, -2.][n], 0, [2.2, 4., -3., -5.][n])
		E.heure([11., 10., 14., 17.4][n])
		await E.placer(a, atan2(a.x - o.x, a.z - o.z), [-.30, -.22, -.55, -.12][n])
		await E.attendre(.9)
		await E.photo("def-arbre%d" % n)
		n += 1
		if n == 4: return
