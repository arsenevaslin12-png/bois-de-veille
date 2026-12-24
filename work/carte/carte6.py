"""Carte 6 de Bois de Veille. Python 3, NumPy et OpenCV, depuis le dossier de mission.

La base est la grille IGN déjà traitée reçue avec le jeu (1 m). Le demi-mètre
supplémentaire est synthétisé, ce n'est pas une nouvelle acquisition LiDAR.
Exécution : python -B work/carte/carte6.py [--essai]
"""
import json
import subprocess
import sys
from pathlib import Path

import cv2
import numpy as np

I = Path(__file__).resolve().parent
RACINE = I.parents[1]
J = RACINE / "jeu/carte"
PAS, DEMI = .5, 210.
N = 841
ECH = 1.46
cv2.setNumThreads(3)


def donnees(nom):
    # Le commit local de réception évite toute dépendance à un autre projet.
    return subprocess.check_output(["git", "show", f"ff2f84b:jeu/carte/{nom}"], cwd=RACINE)


def lire(nom, forme):
    return np.frombuffer(donnees(nom + ".bin"), "<f4").copy().reshape(forme)


def lisse(x, a, b):
    q = np.clip((x-a)/(b-a), 0., 1.)
    return q*q*(3.-2.*q)


def entre(x, y, f):
    return x+(y-x)*f


def gauss(g, m):
    return cv2.GaussianBlur(g, (0, 0), m/PAS, borderType=cv2.BORDER_REPLICATE)


def filtre(h, s):
    k = np.arange(-int(s*4), int(s*4)+1)
    w = np.exp(-.5*(k/s)**2)
    return np.convolve(np.pad(h, len(k)//2, mode="edge"), w/w.sum(), "valid")


def bruit(l, graine, x=None, z=None):
    a = np.random.default_rng(graine)
    n = int(640./l)+10
    q = a.standard_normal((n, n)).astype("f4")
    if x is None:
        x, z = X, Z
    return cv2.remap(q, ((x+320.)/l).astype("f4"), ((z+320.)/l).astype("f4"),
                     cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT_101)


def echantillon(m, p):
    """Interpolation du jeu, y compris au dernier sommet."""
    uv = np.clip((p.astype("f8")+DEMI)*((m.shape[0]-1)/(DEMI*2)), 0, m.shape[0]-1.00001)
    i, j = np.floor(uv).astype(int).T
    u, v = uv.T-np.array([i, j])
    return entre(entre(m[j, i], m[j, i+1], u), entre(m[j+1, i], m[j+1, i+1], u), v)


def dist(p):
    return np.r_[0., np.linalg.norm(np.diff(p, axis=0), axis=1).cumsum()]


def parcours(p, pas=1.22, lissage=1.25):
    """Arrondit les lacets sans couper les ponts ni les extrémités."""
    s = dist(p)
    t = np.linspace(0., s[-1], int(s[-1]/pas)+1)
    pts = np.stack([np.interp(t, s, q) for q in p.T], axis=1)
    for k in range(2):
        pts[1:-1, k] = filtre(pts[:, k], lissage/pas)[1:-1]
    return np.round(pts, 3)


def fenetre(x, z, r):
    def axe(t):
        return slice(max(0, int((t+DEMI-r)/PAS)), min(N, int((t+DEMI+r)/PAS)+2))
    return axe(z), axe(x)


def profil(p, valeurs, rayon):
    """Distance exacte au segment et interpolation continue du profil en long."""
    d = np.full((N, N), rayon+1., "f4")
    resultats = [np.zeros_like(d) for _ in valeurs]
    for i, (a, b) in enumerate(zip(p[:-1], p[1:])):
        dx, dz = b-a
        ll = dx*dx+dz*dz
        if ll < 1.e-7:
            continue
        r = fenetre(*((a+b)*.5), rayon+np.sqrt(ll)*.5)
        u = X[r]-a[0]
        v = Z[r]-a[1]
        k = np.clip((u*dx+v*dz)/ll, 0., 1.)
        w = np.hypot(u-dx*k, v-dz*k)
        m = w < np.abs(d[r])
        d[r][m] = w[m]
        for res, t in zip(resultats, valeurs):
            res[r][m] = entre(t[i], t[i+1], k[m])
    return [d, *resultats]


C = json.loads(donnees("carte.json"))
g0 = lire("sol", (421, 421))
arbres = lire("arbres", (-1, 6))
loin = lire("loin", (*C["anneaux"], 4))
Z, X = np.mgrid[-210:210.5:.5, -210:210.5:.5].astype("f4")
base = cv2.remap(g0, X+210., Z+210., cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
fond = gauss(base, 2.4)
alt = fond*ECH + (base-fond)*.78
sites = C["sites"]
niveau = {k:float(echantillon(g0, np.array([s]))[0])*ECH for k, s in sites.items()}
# Sol parfaitement de niveau sous les fondations et les escaliers uniquement.
rayons = dict(gare=7.6, meules=10.4, scierie=8.6, col=8.6, abandon=8.6, feux=4.5, camp=6.9)
riviere = np.array(C["ruisseau"])
routes = [np.array(q[1]) for q in C["routes"]]

# Les passages reçus mordaient sur la gare et la scierie. Les contourner,
# arrondir les raccords du relevé et remonter sur la route forestière.
r = routes[0]
routes[0] = np.vstack((r[:162], [[-7, 164], [-1, 164.5], [6.8, 164.7], [14, 165.75]],
                       r[193:284], [[52, 94.3], [57, 91.8], [63.6, 90.1],
                                   [67.5, 86.8], [68.2, 81.6], [67.3, 76.3]], r[312:]))

# Les anciens sentiers se chevauchaient au fond du torrent, un garde-corps
# coupait l'un d'eux. Ils se rejoignent désormais en rive droite. Chaque
# passerelle possède 6 m d'approche dans son propre axe de part et d'autre.
def axe_pont(i, sens, hauteur):
    p = riviere[i, :2]
    tan = riviere[i+2, :2] - riviere[i-2, :2]
    n = sens*np.array([-tan[1], tan[0]]) / np.linalg.norm(tan)
    ponts.append([*p, np.arctan2(*n), hauteur*ECH])
    return [p-6.8*n, p+6.8*n]


ponts = []
a, b = axe_pont(31, -1, 79.1)
routes[1] = np.vstack([routes[1][:63], a, b, routes[1][76:]])
a, b = axe_pont(206, -1, 50.96)
u, v = axe_pont(171, 1, 56.9)
jonction = np.array([[-7.6, 20.7], a, b, [-17.2, 3.2], [-12., -3.2], [-6.4, -7.5]])
routes[3] = np.vstack([routes[3][:85], [-12., 34.], [-10.2, 28.5], jonction, routes[3][135:]])
routes[6] = np.vstack([routes[6][:17], [-38.8, 41.5], u, v, [-14.8, 39.5],
                       [-11., 32.5], [-10.2, 28.5], jonction, routes[3][-40:]])
routes = [parcours(p, 1.35 if i==0 else 1.23) for i, p in enumerate(routes)]
C["ponts"] = np.round(ponts, 5).tolist()
C["routes"] = [[r[0], p.tolist()] for r, p in zip(C["routes"], routes)]
C["pas"] = PAS
C["n"] = N


def profil_long(p, principal):
    # Courbe de niveau sous les équipements fixes, dégagements modestes
    # pour préserver la forme naturelle entre les lacets. Les rampes sont
    # bornées dans les deux sens, y compris sur les abords de chaque pont.
    s = dist(p)
    h = filtre(echantillon(fond*ECH, p), 5 if principal else 3.4)
    ancrages = {}
    for k, c in sites.items():
        w = np.linalg.norm(p-c, axis=1)
        for i in np.flatnonzero(w<rayons[k]+(4.5 if principal else .65)):
            ancrages[i] = niveau[k]
    # Le carrefour en rive droite est un même replat dans les deux profils.
    for i in np.flatnonzero(np.linalg.norm(p-[-11.3,36.8], axis=1)<3.15):
        ancrages[i] = 56.9*ECH
    for x, z, ang, y in ponts:
        for i in np.flatnonzero(np.linalg.norm(p-[x, z], axis=1)<5.35):
            ancrages[i] = y
    if 0 not in ancrages:
        ancrages[0] = h[0]
    if len(h)-1 not in ancrages:
        ancrages[len(h)-1] = h[-1]
    k = sorted(ancrages)
    for i, j in zip(k[:-1], k[1:]):
        a, b = ancrages[i], ancrages[j]
        h[i], h[j] = a, b
        if j==i+1:
            continue
        limite = max(.32 if principal else .51, abs(b-a)/(s[j]-s[i])+.018)
        t = s[i:j+1]
        depart, fin = (t-t[0])*limite, (t[-1]-t)*limite
        h[i:j+1] = np.clip(h[i:j+1], np.maximum(a-depart, b-fin), np.minimum(a+depart, b+fin))
        for _ in range(2):
            for m in range(i+1, j):
                borne = limite*(s[m]-s[m-1])
                h[m] = np.clip(h[m], h[m-1]-borne, h[m-1]+borne)
            for m in range(j-1, i, -1):
                borne = limite*(s[m+1]-s[m])
                h[m] = np.clip(h[m], h[m+1]-borne, h[m+1]+borne)
    return filtre(h, .85)


# Le ruissellement reste strictement descendant. Les barres résistantes
# concentrent une partie de la chute sur un seuil, avec un bief en amont.
s = dist(riviere[:, :2])
eau = riviere[:, 2]*ECH - (1.55 + 1.4*lisse(s, 36., 100.) + .42*np.sin(s/22.))
eau = filtre(eau, 2.5)
for i, profondeur in [(58, 1.35), (86, 1.80), (118, 1.52), (155, 2.10), (243, 1.45),
                       (291, 1.95), (336, 1.28), (374, 1.71), (437, 1.56), (473, 1.05)]:
    # Répartir le dénivelé d'une dizaine de mètres autour d'une rupture.
    t = s-s[i]
    eau -= profondeur*(lisse(t, -.68, .68)-lisse(t, -7.8, 8.2))
eau = np.minimum.accumulate(eau+s*.024)-s*.024
riviere[:, 2] = eau
riviere[:, 3] = np.clip(riviere[:, 3]+.1*np.sin(s/3.)+.11, .8, 1.77)
C["ruisseau"] = np.round(riviere, 4).tolist()
df, flot, largeur, longueur = profil(riviere[:, :2], [eau, riviere[:, 3], s], 25.)
berge = df-largeur
# Une distance sans signe évite que le filtrage des bords distants ne crée
# une chaussée parasite entre deux texels de signes opposés.
dr, hr = profil(routes[0], [profil_long(routes[0], True)], 18.)
ds = np.full_like(dr, 19.)
hs = np.zeros_like(ds)
somme = np.zeros_like(ds)
for p in routes[1:]:
    d, h = profil(p, [profil_long(p, False)], 15.)
    w = np.exp(-.5*(d/1.3)**2)
    hs += w*h
    somme += w
    ds = np.minimum(ds, d)
hs /= np.maximum(somme, 1.e-35)

# Flancs de schiste et éperons irréguliers. Le centre de chaque lentille
# désigne son front raide ; l'arrière s'abaisse sur une plus longue distance.
# Le cisaillement des coordonnées fait affleurer des marches discontinues.
wx = X + 2.45*bruit(15., 200) + .75*bruit(5., 201) + .19*bruit(1.7, 202)
wz = Z + 2.45*bruit(16., 203) + .75*bruit(5., 204) + .19*bruit(1.7, 205)
a = bruit(38., 206, wx, wz)
b = bruit(15., 207, wx, wz)
c = bruit(6., 208, wx, wz)
plaques = 2.2*a + 1.15*b + .43*c
accidents = np.zeros_like(plaques)


def strate(x, z, direction, demi_longueur, profondeur, hauteur, falaise):
    r = fenetre(x, z, max(demi_longueur, profondeur)*1.5+8.)
    dx, dz = wx[r]-x, wz[r]-z
    sin, cos = np.sin(direction), np.cos(direction)
    u = (dx*cos + dz*sin) / demi_longueur
    v = dz*cos - dx*sin - profondeur*(.29*u*u+.035*c[r])
    lateral = 1.-lisse(np.abs(u), .28, 1.1)
    pente = lisse(v, -.45*falaise, .55*falaise)
    dos = 1.-lisse(v, profondeur*.06, profondeur)
    # Une lèvre plus basse et des secteurs déjà érodés sous la cassure.
    epaulement = .19*lisse(v, -profondeur*.42, -falaise*.5)*(1.-pente)
    accidents[r] += (pente*dos+epaulement)*lateral*hauteur*(1.+.085*c[r])


for strate_fixe in [
    (-51, 52, 2.92, 23, 16, 5.85, 2.9),     # le rempart au-dessus du bivouac
    (-57, 78, 1.41, 22, 12, 4.65, 2.6),
    (-17, 74, -.88, 30, 21, 6.32, 3.2),      # contrefort sur la rive opposée
    (-105, 50, 2.32, 37, 18, 5.1, 2.9),
    (-146, 81, .78, 32, 22, 7.3, 3.3),
    (-131, 43, 1.67, 25, 16, 4.9, 2.7),
    (-108, 6, -1.54, 25, 18, 5.7, 3.3),
    (-80, 14, 2.86, 29, 22, 6.4, 3.3),
    (-76, 48, .29, 30, 18, -4.7, 5.1),
    (-54, -3, 2.16, 33, 18, 4.9, 2.8),
    (-14, -20, 2.39, 38, 17, 6.7, 3.25),
    (-7, -59, -1.2, 34, 20, -5.2, 3.8),
    (32, -40, -.83, 34, 24, 6.9, 3.4),
    (3, 39, 2.49, 23, 18, 5.8, 3.3),
    (34, 68, -.3, 23, 14, 5.9, 2.9),
    (44, 99, 1.29, 22, 13, 4.2, 2.6),
    (77, 85, -.46, 22, 15, 5.5, 2.7),
    (60, 127, -1.11, 33, 16, 6.9, 4.1),
    (23, 155, 2.82, 26, 17, 5.2, 3.4),
    (-30, 144, 2.72, 31, 16, 6.5, 3.1),
    (-58, 135, -.91, 28, 15, 7.35, 3.45),
    (-110, 117, 1.03, 30, 14, 4.6, 3.1),
    (112, 6, 2.46, 33, 18, 7.3, 3.5),
    (93, 42, .84, 27, 16, -4.8, 3.),
    (143, -20, -1.3, 33, 18, 7.8, 3.55),
]:
    strate(*strate_fixe)
rng = np.random.default_rng(576)
for _ in range(92):
    x, z = rng.uniform(-202, 202, 2)
    if -154<x<145 and -75<z<160:
        continue
    strate(x, z, rng.uniform(-np.pi, np.pi), rng.uniform(14, 39), rng.uniform(10, 23),
           rng.uniform(3.2, 7.4)*rng.choice([-1, 1], p=[.27, .73]), rng.uniform(2.4, 4.5))

# Le réseau de fractures secondaires est oblique à la pente d'ensemble.
# Forme en V érodée en bas, interfluves arrondis en haut, sur de longs axes.
ravin = np.abs(bruit(24., 58, wx*.98+wz*.72, wz*.68-wx*.29))
ravin = (1.-lisse(ravin, .018, .41))*lisse(a-.32*b, -.76, .64)
ondulations = .195*bruit(3.25, 62) + .079*bruit(1.7, 63) + .028*bruit(.86, 64)
phases = 7.8*np.tanh((plaques+accidents-3.85*ravin)/7.8)
g = alt + phases + ondulations

# Talus et banquettes. Au bord de la piste, la largeur varie avec la coupe
# à effectuer. Le centre reste roulant ; les pentes naturelles se prolongent
# sur les accotements. Le petit relief n'est pas effacé des dégagements.
def terrasse(h, d, profil, l, marge, limite, bombe):
    haut = lisse(d, l, l + np.clip(marge + .36*np.abs(profil-h) + .42*c, 1.5, limite))
    assise = profil + bombe*(1.-np.minimum(d/l, 1.)**2)
    return entre(assise + ondulations*.12, h, haut)


g = terrasse(g, ds, hs, 1.33, 3.25, 7.6, .035)
g = terrasse(g, np.abs(dr), hr, 3.55, 4.2, 9.0, .055)
d_site = np.full_like(g, 50.)
for k, site in sites.items():
    d = np.hypot(X-site[0], Z-site[1])
    d_site = np.minimum(d_site, d-rayons[k])
    f = lisse(d, rayons[k], rayons[k] + 4.4 + np.clip(.47*c+.36*np.abs(g-niveau[k]), -.6, 4.4))
    # Les chemins et la route gardent leur profil continu jusqu'à l'escalier.
    f = np.maximum(f, (1.-lisse(np.minimum(ds, np.abs(dr)-2.15), 1.2, 2.7))*lisse(d, rayons[k], rayons[k]+1.6))
    g = entre(niveau[k] + ondulations*(.12 if k=="camp" else .035), g, f)
for x, z, ang, y in ponts:
    u = (X-x)*np.sin(ang)+(Z-z)*np.cos(ang)
    v = (X-x)*np.cos(ang)-(Z-z)*np.sin(ang)
    w = (1.-lisse(np.abs(u), 4.5, 6.15))*(1.-lisse(np.abs(v), 1.25, 3.25))
    g = entre(g, y, w)

# Ravine, sillon mouillé, corniche humide et coteaux. Les banquettes
# du ruisseau s'interrompent sous les trois ouvrages, sans remonter l'eau.
abri = lisse(ds, 1.3, 3.5)*lisse(d_site, 0., 2.2)
lit = flot-.41 + .066*bruit(1.35, 94) + .14*np.minimum(df/np.maximum(largeur, .1), 1.)**3
pied = flot + .57 + .38*c + .08*bruit(1.3, 85)
pied = np.maximum(flot+.31, pied)
g = np.maximum(g, (flot+.66) - 70.*lisse(berge, 1.4, 7.8))
levre = lisse(berge, -.24, .69)
rive = lisse(berge, .33, .71 + abri*np.clip(2.9 + .55*b + .4*c, 1.15, 5.55))
g = entre(lit, entre(pied, g, rive), levre)
# La fin de la carte se prolonge exactement dans la première couronne IGN.
# Éviter les ressauts au raccord d'un terrain fin vers des sommets espacés de 4 m.
rho = np.maximum(np.abs(X), np.abs(Z))
def raccorder(t):
    return entre(t, gauss(t, 2.6), lisse(rho, 204.4, 210.)*.75*lisse(berge, 0., 4.))
g = raccorder(g)

# Pas de sapins dans le vide au-dessus des ruptures, ni de pousses sur le
# tracé corrigé. Les tiges isolées laissent apparaître les éboulis et les coupes.
n = C["narbres"]
a = arbres[:n]
p = a[:, [0, 2]]
dz, dx = np.gradient(g, PAS)
raide = np.hypot(dz, dx)
pente = echantillon(raide, p)
grands = np.asarray(C["hauteurs"])[a[:, 5].astype(int)]*a[:, 3]
distance = np.minimum(echantillon(np.abs(dr), p)-4.5-.04*grands, echantillon(ds, p)-1.75)
q = (distance>0) & (echantillon(berge, p)>1.05) & (pente<1.38)
q &= rng.random(len(p)) > .70*lisse(pente, .74, 1.35)
a, p, grands = a[q], p[q], grands[q]
j, i = np.rint((p[:, ::-1]+DEMI)/PAS).astype(int).T
nb = np.zeros_like(g)
np.add.at(nb, (j, i), np.minimum(3., grands*.16))
couvert = np.clip(gauss(nb, 2.6)*(7.5/PAS**2), 0., 1.)
# À l'échelle d'un pas, montée à la base de l'épicéa, lissée vers l'aval.
motte = np.zeros_like(g)
np.add.at(motte, (j, i), np.minimum(1., grands*.06))
g += np.minimum(.3, gauss(motte, .67)*2.65)*lisse(ds, 1.45, 2.8)*lisse(np.abs(dr), 3.5, 5.)
# Ramener les deux derniers mètres de la grille fine sur la ligne brisée
# du panorama IGN, plus grossier (104 segments par côté). Le dernier sommet
# du bord et le premier anneau utilisent alors le même profil. Les positions
# des arbres et les altitudes à l'intérieur de la zone jouable sont conservées.
anneau_bord = echantillon(g, loin[1][:, [0, 2]])
# Garder l'exutoire sous l'eau même quand il est entre deux sommets du pourtour.
sortie = np.linalg.norm(loin[1][:, [0, 2]]-riviere[-1, :2], axis=1)<4.
anneau_bord[sortie] = np.minimum(anneau_bord[sortie], eau[-1]-.49)
nb_cote = len(anneau_bord)//4
anneau_bord = np.r_[anneau_bord, anneau_bord[0]]
for i, face in enumerate((g, g.T[::-1, :], g[::-1, ::-1], g.T[:, ::-1])):
    # Parcours horaire : nord, est, sud, ouest.
    profil_bord = anneau_bord[i*nb_cote:(i+1)*nb_cote+1]
    abscisse = np.linspace(0., nb_cote, N)
    objectif = np.interp(abscisse, np.arange(nb_cote+1), profil_bord)
    delta = objectif-face[0]
    for j in range(4):
        face[j] += delta*(1.-lisse(j, 0., 4.))
a[:, 1] = echantillon(g, p)
C["narbres"] = len(a)
C["ntotal"] = len(a) + len(arbres)-n

# Raccord des sommets lointains : même correction pour les arbres et le
# terrain, y compris au-delà de 210 m. La déformation cesse avant l'horizon.
def anneau(p, h):
    r = np.max(np.abs(p), axis=1)
    bord = p*(DEMI/np.maximum(r, 1.e-6))[:, None]
    e = 1.+(ECH-1.)*(1.-lisse(r, 256., 1150.))
    correction = (echantillon(g, bord)-echantillon(g0, bord)*ECH)*(1.-lisse(r, 210., 256.))
    return h*e+correction


suite = arbres[n:]
suite[:, 1] = anneau(suite[:, [0, 2]], suite[:, 1])
arbres = np.vstack([a, suite])
for k, couronne in enumerate(loin):
    pt = couronne[:, [0, 2]]
    couronne[:, 1] = anneau(pt, couronne[:, 1])
    if k <= 1:
        couronne[:, 1] = echantillon(g, pt)-3.4 if k==0 else anneau_bord[:-1]-.015


# Sur les deux terrasses déjà stabilisées, raccorder les sentiers aux ouvertures
# réelles des bâtiments. La maison conserve son orientation d'origine.
R = np.concatenate(routes)-np.array(sites["meules"])
distances = np.linalg.norm(R,axis=1)
dans = (distances>6.) & (distances<17.)
xx,zz = (R[dans]/distances[dans,None]).sum(0)
cap = float(np.arctan2(xx,zz))
C["angle_meules"] = cap
repere = np.array([[np.cos(cap),-np.sin(cap)],[np.sin(cap),np.cos(cap)]])
contour = np.array([[-7.6,-4.1],[-6.85,-1.7],[-6.73,3.8],[-5.7,6.1],[-3.4,7.97],[.0,8.35]])@repere+sites["meules"]
routes[1] = np.vstack([routes[1][:-7],parcours(np.vstack([routes[1][-7],contour]),1.16,.83)])
entre_tentes = np.array([[-44.15,64.12],[-44.38,61.47],[-43.75,58.45],[-42.55,57.43],[-40.68,57.12]])
routes[6] = np.vstack([parcours(np.vstack([entre_tentes,routes[6][5]]),1.17,.77),routes[6][6:]])
C["routes"] = [[r[0], p.tolist()] for r,p in zip(C["routes"],routes)]
ds = np.minimum.reduce([profil(p,[],15.)[0] for p in routes[1:]])

def mesures(h, pas):
    pente = np.hypot(*np.gradient(h, pas))
    degres = np.degrees(np.arctan(pente))
    return dict(denivele_m=round(float(np.ptp(h)), 3),
                pente_moyenne_deg=round(float(degres.mean()), 3),
                pente_moyenne_pourcent=round(float(pente.mean()*100), 3),
                surface_plus_de_45_deg_pct=round(float((pente>1.).mean()*100), 3),
                percentile_90_deg=round(float(np.percentile(degres, 90)), 3))


mes = {"initial":mesures(g0, 1.), "final":mesures(g, PAS), "final_a_1m":mesures(g[::2, ::2], 1.)}
print(json.dumps(mes, indent=2))
print("arbres:", n, "->", C["narbres"], "; ponts:", C["ponts"])
print("torrent:", round(s[-1], 2), "m ; chute:", round(np.ptp(eau), 2), "m ; seuils:", np.flatnonzero(-np.diff(eau)>.7))
mes["axes"] = []
for i, p in enumerate(routes):
    ss = dist(p)
    t = np.linspace(0, ss[-1], int(ss[-1]*5))
    q = np.array([np.interp(t, ss, u) for u in p.T]).T
    h = echantillon(g, q)
    # Profil du tablier et des rampes en bois sur les trois franchissements.
    for x, z, ang, y in ponts:
        u = np.abs((q[:, 0]-x)*np.sin(ang)+(q[:, 1]-z)*np.cos(ang))
        v = np.abs((q[:, 0]-x)*np.cos(ang)-(q[:, 1]-z)*np.sin(ang))
        masque = (u<4.96)&(v<.78)
        h[masque] = np.maximum(h[masque], y+.37-.22*np.maximum(0., u[masque]-2.94))
    gradient = np.abs(np.diff(h)/np.diff(t))
    j = np.argmax(gradient)
    print("voie", i, len(p), "pts", round(ss[-1], 1), "m, pentes P95/P99/max en %", np.round(np.percentile(gradient,[95,99,100])*100, 1), "à", q[j].round(1))
    mes["axes"].append(dict(voie=i, longueur_m=round(float(ss[-1]), 2),
                             pente_max_deg=round(float(np.degrees(np.arctan(gradient[j]))), 2)))
    assert np.max(gradient)<1., f"Passage à reprendre sur la voie {i}, vers {q[j]}"
print("sites", {k:round(v, 2) for k,v in niveau.items()})
print("Écart maximal du fond au niveau du torrent (m) :", round(float(np.max(echantillon(g, riviere[:, :2])-eau)), 3))

assert (np.diff(eau)<0.).all()
assert np.max(echantillon(g, riviere[:, :2])-eau)<-.18, "Le torrent sort de son lit"
assert np.allclose(a[:, 1], echantillon(g, a[:, [0, 2]]), atol=.001)
# Les liaisons doivent rester possibles à pied même hors trajectoire balisée.
_, zones = cv2.connectedComponents((np.hypot(*np.gradient(g, PAS))<1.).astype("u1"), connectivity=4)
liaisons = set(zones[round((z+DEMI)/PAS), round((x+DEMI)/PAS)] for x, z in sites.values())
assert len(liaisons)==1 and 0 not in liaisons, "Un site est isolé par une rupture de pente"
mes["torrent"] = dict(longueur_m=round(float(s[-1]), 2), chute_m=round(float(np.ptp(eau)), 2),
                      seuils=int(np.sum(np.diff((np.diff(eau)<-.7).astype(int))>0)))
# Diagnostic local en relief ombré (aucune image du jeu n'est retouchée).
gz, gx = np.gradient(g, PAS)
ombrage = np.clip((.65+.74*gx+.57*gz)/np.sqrt(1.+gx*gx+gz*gz), .0, 1.)
image = (45.+150.*ombrage+np.minimum(g/3., 55.))[:, :, None]*np.array([.92,.98,1.])
image=np.ascontiguousarray(np.clip(image,0,255).astype("u1"))
image[berge<0] = [245,164,101]
image[np.abs(dr)<3.15] = [83,149,201]
image[ds<.8] = [108,207,235]
for x, z, ang, _ in ponts:
    cv2.circle(image, tuple(np.rint((np.array([x,z])+210.)*2.).astype(int)), 6, (24,30,199), 2)
for k, (x, z) in sites.items():
    cv2.putText(image, k, (int(2*x+420)-10, int(2*z+420)), cv2.FONT_HERSHEY_SIMPLEX, .43, (0,0,0), 1)
cv2.imwrite(str(I/"relief6.png"), np.clip(image, 0., 255.).astype("u1"))
(I/"mesures.json").write_text(json.dumps(mes, indent=2)+"\n", encoding="utf-8")
if "--essai" not in sys.argv:
    for nom, tableau in dict(sol=g, pente=np.stack([gx, gz], -1), voie=np.stack([np.abs(dr), ds, berge, couvert], -1),
                              arbres=arbres, loin=loin).items():
        assert np.isfinite(tableau).all(), nom
        tableau.astype("<f4").tofile(J/(nom+".bin"))
    (J/"carte.json").write_text(json.dumps(C, ensure_ascii=False), encoding="utf-8")
