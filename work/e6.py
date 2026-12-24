import numpy as np; from PIL import Image
N=512; r=np.random.default_rng(3); fx=np.fft.fftfreq(N)*N; F=np.hypot(*np.meshgrid(fx,fx))
def bande(c,l,g): w=np.fft.fft2(np.random.default_rng(g).standard_normal((N,N)))*np.exp(-(np.log(F+1e-6)-np.log(c))**2/(2*l*l)); h=np.fft.ifft2(w).real; return h/h.std()
h=1.0*bande(5,.30,1)+.55*(-np.abs(bande(9,.35,2)))+.34*(-np.abs(bande(18,.35,3)))+.13*bande(36,.35,4)+.05*bande(70,.3,5)
gx=(np.roll(h,-1,1)-np.roll(h,1,1))/2; gy=(np.roll(h,-1,0)-np.roll(h,1,0))/2; k=.62/np.percentile(np.hypot(gx,gy),95); n=np.stack([-gx*k,-gy*k,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); Image.fromarray(((n*.5+.5)*255).astype('u1')).save('../jeu/tex/onde_n.png')
p='../jeu/ombres/eau.gdshader'; s=open(p,encoding='utf8').read()
def q(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:70]); s=s.replace(a,b)
i=s.index("	// La peau de l'eau"); j=s.index("*detail;",i)+8; s=s[:i]+s[j:].lstrip('\n')
q("*mix(1.05,2.3,rapide);","*mix(.34,1.05,rapide);")
q("	vec2 e1=vec2(.62,.34),e2=vec2(1.55,.92);","	vec2 e1=vec2(.42,.26),e2=vec2(1.05,.70);")
q("	float fres=pow(1.-clamp(dot(nv,VIEW),0.,1.),5.);","""	float fres=pow(1.-clamp(dot(nv,VIEW),0.,1.),5.);
	// Les berges et les arbres se reflètent : on suit le rayon dans l'image déjà rendue.
	vec3 rf=reflect(-VIEW,normalize(mix(nv,normalize((VIEW_MATRIX*vec4(haut,0.)).xyz),.35)));vec3 miroir=vec3(0.);float pris=0.;float pas=.22;vec3 ou=VERTEX;
	if(glace<.99){
		for(int i=0;i<15;i++){
			ou+=rf*pas;pas*=1.34;vec4 cl=PROJECTION_MATRIX*vec4(ou,1.);if(cl.w<=0.)break;vec2 su=cl.xy/cl.w*.5+.5;
			if(su.x<0.||su.x>1.||su.y<0.||su.y>1.)break;
			float ec=-ou.z-loin(su,INV_PROJECTION_MATRIX);
			if(ec>0.&&ec<pas*2.2+.4){vec2 bord=smoothstep(vec2(0.),vec2(.09),su)*smoothstep(vec2(0.),vec2(.09),1.-su);pris=bord.x*bord.y;miroir=textureLod(ecran,su,1.2).rgb;break;}
		}
	}
	float refl=.02+.98*fres;""")
q("	EMISSION=lit*absorbe*","	EMISSION=miroir*pris*refl*(1.-ecume)*(1.-glace)+lit*absorbe*")
q("	SPECULAR=mix(.52,.40,glace);","	SPECULAR=mix(.50*(1.-.92*pris),.40,glace);")
open(p,'w',encoding='utf8',newline='\n').write(s)
t=open('../jeu/scripts/monde.gd',encoding='utf8',newline='').read(); assert t.count('"vague",tx("neige_n")')==1; t=t.replace('"vague",tx("neige_n")','"vague",load("res://tex/onde_n.png")'); open('../jeu/scripts/monde.gd','w',encoding='utf8',newline='').write(t)
g=open('../jeu/outils/gros_plans.gd',encoding='utf8').read()
g=g.replace("w.global_position = o - c * (5.5 if passe == 0 else 2.6)","w.global_position = o + c * (6. if passe == 0 else 2.0)").replace("		w.rotation.y = atan2(c.x, c.z)\n		var ou := o + d * 4.6 + c * .4","		w.rotation.y = atan2(-c.x, -c.z)\n		var ou := o + d * 5.2 - c * .6")
open('../jeu/outils/gros_plans.gd','w',encoding='utf8',newline='\n').write(g)
