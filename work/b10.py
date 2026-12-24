from ed import ed
import re
f='../jeu/scripts/posture.gd'; t=open(f,encoding='utf8',newline='').read(); crlf='\r\n' in t; t=t.replace('\r\n','\n')
i=t.index('	if poids<.001: return\n	if indices.is_empty()'); j=t.index('func _flechir(sk')
t=t[:i]+'	encolure.appliquer(get_process_delta_time())\n\n'+t[j:]
t=t.replace('var poids := 0.\n','var poids := 0.\nvar vise := 0. # 1 : il veut baisser la tête\nvar encolure := preload("res://scripts/encolure.gd").new()\n',1)
t=t.replace('	foulee.preparer(bete,pattes)\n','	foulee.preparer(bete,pattes)\n	encolure.preparer(self)\n',1)
a='Basis(Vector3.UP,(regard+.074*sin(temps*2.7))*.25*attention)'; assert t.count(a)==1; t=t.replace(a,'Basis(Vector3.UP,regard*.25*attention)')
t=t.replace('	var temps:=bete.partie.t_jeu+bete.phase\n','')
open(f,'w',encoding='utf8',newline='').write(t.replace('\n','\r\n') if crlf else t)
ed('scripts/bete.gd',('			posture.poids=move_toward(posture.poids,1. if baisse else 0.,dt*(1.15 if baisse else 2.85))\n','			posture.vise=1. if baisse else 0.\n'))
