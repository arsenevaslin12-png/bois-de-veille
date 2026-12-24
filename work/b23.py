from ed import ed
ed('scripts/encolure.gd',('post._incliner(sk, oreilles[i], Basis(Vector3.UP, or_a[i]))','post._incliner(sk, oreilles[i], Basis(Vector3.UP, or_a[i]) * Basis(Vector3.RIGHT, -1.15 * f[0] if b.espece == "lievre" else 0.))'))
ed('ombres/vasque.gdshader',('	ALPHA=smoothstep(.0,.02,prof);','	ALPHA=smoothstep(.0,.02,prof)*(1.-smoothstep(.95,1.,length(UV*2.-1.)));'))
ed('scripts/glisse_corps.gd',('M.sol(q.x, q.z) + M.neige(q.x, q.z) * .90\n		q.y += leve','M.sol(q.x, q.z) + M.neige(q.x, q.z) * .97 + .012\n		q.y += leve'),('var ne := M.neige(o.x, o.z) * .90\n','var ne := M.neige(o.x, o.z) * .97 + .012\n'))
