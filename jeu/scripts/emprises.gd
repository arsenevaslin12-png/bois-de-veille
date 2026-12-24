extends RefCounted
## Plan de masse. Les hauteurs des piloti et des seuils proviennent du même sol
## que la collision, l'IA et le shader. Les courbes de niveau originales restent sur disque.
# x, z, azimut façade, rayon de la trouée, demi-largeur, demi-profondeur
const PLAN := {
	tour=[-130.,-22.,0.,10.,2.9,2.9],
	poste=[-134.,145.,0.,8.3,4.2,3.1],
	station=[57.,143.,-PI/2.,10.4,5.2,3.65],
	chapelle=[-77.,45.,PI,7.,3.05,4.45],
	galerie=[-28.,8.,1.33,7.1,1.63,5.2],
	cabane=[-113.,-5.,-1.6,6.3,2.68,2.25],
	latrines=[-132.,68.,1.23,3.3,1.05,1.12],
	hangar=[43.,83.,1.98,5.8,3.2,2.1],
	relais=[-148.,-25.,1.32,5.8,2.4,2.],
	repaire=[-67.,-13.,0.,6.5,0.,0.]
}
static func installer(m) -> void:
	for nom in PLAN:
		var s:Array=PLAN[nom]
		m.c.sites[nom]=[s[0],s[1]]
		m.c.rayons[nom]=s[3]
		if nom=="tour": continue
		var h:float=m.sol(s[0],s[1])
		var rayon:float=s[3]
		# La neige est tassée sur les seuils et dans le passage de la pelle.
		# Le shader et le joueur lisent tous deux cette même couche du sol.
		if nom!="repaire":
			for j in range(-10,11):
				for t in range(-5,21):
					var d:=Vector2(j*.25,s[5]+t*.25).rotated(-s[2])
					var px:=roundi(840+4*(s[0]+d.x))
					var pz:=roundi(840+4*(s[1]+d.y))
					var indice:=4*(1681*pz+px)
					var usure:float=(1.-smoothstep(.76,1.52,absf(j*.25)))*(1.-smoothstep(1.48,4.6,t*.25))
					m.couvert_sol[indice]=int(lerpf(m.couvert_sol[indice],12.,usure))
		var r:=ceili((rayon+4.)*2.)
		for z in range(-r,r+1):
			for x in range(-r,r+1):
				var v:=Vector2(x,z)*.5
				var d:=v.length()
				if d>=rayon+3.: continue
				var i:=int(420+s[0]*2+x)+841*int(420+s[1]*2+z)
				var k:=1.-smoothstep(rayon*.85,rayon+3.,d)
				k*=smoothstep(3.2,5.5,absf(m.V[i*4]))*smoothstep(.85,2.0,m.V[i*4+1])
				m.H[i]=lerpf(m.H[i],h,k)
		if nom=="station": acces_station(m,h)
		for z in range(-r,r+1):
			for x in range(-r,r+1):
				var i:=int(420+s[0]*2+x)+841*int(420+s[1]*2+z)
				m.gradient[2*i]=.5*(m.H[i+1]-m.H[i-1])
				m.gradient[2*i+1]=.5*(m.H[i+841]-m.H[i-841])
	# Ne pas réindexer les troncs. Les faons, les oiseaux et les coupes partagent leurs identifiants.
	for i in int(m.c.narbres):
		var x:float=m.A[6*i]
		var z:float=m.A[6*i+2]
		# La cime de la coupe forestière descend progressivement devant les
		# jumelles. Les fûts et les branches suivent la même échelle.
		var versant:=Vector2(x+130.,z+22.)
		var az:=versant.normalized().dot(Vector2(.82,-.57))
		var intensite:=smoothstep(-.38,.22,az)*(1.-smoothstep(29.,66.,versant.length()))
		m.A[6*i+3]*=1.-intensite*(.51+.16*sin(.7*x+1.6*z))
		for s in PLAN.values():
			if absf(x-s[0])>s[3]+3.5: continue
			var d:=Vector2(x-s[0],z-s[1]).length()
			if d<s[3]: m.absents[i]=true
			elif d<s[3]+3.5: m.A[6*i+1]=m.sol(x,z)-.06

# La station est en amont d'un virage. L'aire de manœuvre se raccorde à
# l'accotement haut de la route. Les deux ornières suivent ce même profil.
static func acces_station(m,h:float)->void:
	for j in range(0,77):
		var z:=136.+j*.25
		var entree:=smoothstep(145.,154.,z)
		var axe:=47.44-4.86*entree+.06*sin(.84*z)
		var bord:=smoothstep(136.4,140.8,z)*(1.-smoothstep(152.,155.,z))
		for i in range(0,51):
			var x:=42.+i*.25
			var d:=absf(x-axe)
			var f:float=bord*(1.-smoothstep(1.48,2.5,d))
			var pneu:=1.-smoothstep(.075,.235,absf(d-.77))
			var a:=4*(840+roundi(4*x)+1681*(840+roundi(4*z)))
			var couvert:float=m.couvert_sol[a]
			m.couvert_sol[a]=int(lerpf(couvert,minf(couvert,36.-34.*pneu+2.*sin(j*.8)),f))
			if i%2==0 and j%2==0:
				var k:=420+roundi(x*2)+841*(420+roundi(z*2))
				var poids:=bord*(1.-smoothstep(1.68,3.8,d))*smoothstep(2.6,4.4,absf(m.V[4*k]))
				var sol:=lerpf(h,120.56,entree)
				m.H[k]=lerpf(m.H[k],sol,poids)
