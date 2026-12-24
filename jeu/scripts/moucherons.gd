extends Node3D
## L’essaim piqueur ne quitte jamais la source. Les autres colonnes ne piquent pas.
var p: Partie
var source: Vector3
var essaims: Array[MultiMeshInstance3D]=[]
var foyers: Array[Vector3]=[]
var cible:=0
var densite:=0.
var son:=0.
var morsure:=0.
var piqures:=0
var appels:=0
var cadence:=0.
var synchro:=0.
var centre:=Vector3.ZERO

func installer(partie: Partie, point: Vector3) -> void:
	p=partie
	source=point
	centre=point+Vector3.UP*1.1
	foyers.append(centre)
	for k in ["camp","scierie","col"]:
		var o: Vector3=p.lieux.L[k].porte+Vector3(3.,0,4.)
		o.y=p.monde.sol(o.x,o.z)+1.4
		foyers.append(o)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(.052,.031,.023)
	mat.roughness=.63
	var aile:=SphereMesh.new()
	aile.radial_segments=6
	aile.rings=3
	aile.material=mat
	for i in foyers.size():
		var n:=MultiMeshInstance3D.new()
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=aile
		mm.instance_count=96 if i==0 else 21
		n.multimesh=mm
		n.position=foyers[i]
		n.visibility_range_end=17.
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		essaims.append(n)

func vider() -> void:
	cible=0
	densite=0.
	morsure=4.2
	son=1.5
	appels=0
	piqures=0
	centre=source+Vector3.UP*1.1
	for n in essaims: n.hide()

func vulnerable(j: Joueur) -> bool:
	return j.vivant() and j.position.distance_squared_to(source)<22.1 and j.vitesse_sol()<.84 and not p.pres_du_feu(j.position,5.6)

func actualiser(dt: float) -> void:
	cadence+=dt
	if cadence<.043: return
	var pas:=cadence
	cadence=0.
	if p.hote():
		cible=0
		var distance:=INF
		for j: Joueur in p.joueurs.values():
			if vulnerable(j) and j.position.distance_squared_to(source)<distance:
				cible=j.id
				distance=j.position.distance_squared_to(source)
		densite=move_toward(densite,1. if cible else 0.,pas*(.52 if cible else 1.94))
		if cible and densite>.7:
			son-=pas
			morsure-=pas
			var victime: Joueur=p.joueurs[cible]
			if son<=0.:
				var pos:=victime.position+Vector3(.32,victime.hauteur-.11,.29)
				p.rpc_tous("_bourdon",[pos])
				son=randf_range(9.,19.)
			if morsure<=0.:
				p.blesser_joueur(victime,1.6)
				piqures+=1
				morsure=randf_range(8.,13.)
		else:
			morsure=maxf(3.6,morsure)
			son=maxf(.72,son)
		synchro-=pas
		if p.en_ligne() and synchro<=0.:
			synchro=.21
			p.rpc("_essaim",cible,densite)
	var t:=p.vivants.horloge
	var but:=foyers[0]
	if cible and p.joueurs.has(cible):
		var j: Joueur=p.joueurs[cible]
		but=j.position+Vector3.UP*(j.hauteur-.23)
	centre=centre.lerp(but,1.-exp(-pas*2.7))
	for i in essaims.size():
		var n:=essaims[i]
		n.visible=p.moi.position.distance_squared_to(foyers[i])<17.*17. and (not i or (p.ciel.elevation()>.53 and p.vivants.tempete<.37))
		if not n.visible: continue
		var mm:=n.multimesh
		for k in mm.instance_count:
			var a:=k*2.4+t*(1.9+.74*sin(k*2.8))
			var r: float=(.56+.21*sin(k*12.3+t*1.67)) if i==0 else .19
			var off:=Vector3.ZERO
			if i==0:
				if k<53: off=centre-foyers[0]
				else: off=Vector3(sin(k*56.1)*1.59,-.36,cos(k*3.4)*1.19)
			var q:=off+Vector3(sin(a)*r,.38*sin(1.62*a+k),cos(a)*r)+Vector3(.07*sin(8.*t+k),.056*cos(10.*t+k),.09*cos(7.*t+k))
			var taille:=.008+.004*sin(k)
			mm.set_instance_transform(k,Transform3D(Basis(Vector3.UP,a).scaled_local(Vector3(taille,.54*taille,1.43*taille)),q))
