"""Planche photographique sans retouche des silhouettes, 24 instants de profil et une vue de face."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import sys
D=Path('work/tests/profils6')
OUT=Path('outputs/Planches-Animations')
OUT.mkdir(exist_ok=True)
noms=dict(cerf='Cerf élaphe',biche='Biche',loup='Loup gris',lievre='Lièvre',sanglier='Sanglier',renard='Renard roux',ecureuil='Écureuil',chouette='Effraie',mesange='Mésange',pic='Pic',rapace='Buse',corneille='Grand corbeau',souris='Souris')
def police(taille,gras=False):
    return ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib' if gras else 'segoeui')+'.ttf',taille)
def ajouter(page,source,x,y,w,h):
    with Image.open(source) as im:
        page.paste(im.resize((w,h),Image.Resampling.LANCZOS),(x,y))
def cycle(nom,allure):
    photos=sorted(D.glob(nom+'-'+allure+'-??.jpg'))
    if len(photos)!=24: raise ValueError(f"{nom} {allure}, {len(photos)} poses")
    W,H=2512,1590
    im=Image.new('RGB',(W,H),'#f2f0e9')
    draw=ImageDraw.Draw(im)
    draw.text((42,33),'BOIS DE VEILLE     /     ÉTUDE DU MOUVEMENT',font=police(24,True),fill='#456858')
    draw.text((38,76),noms[nom],font=police(77,True),fill='#1d302d')
    draw.text((43,192),dict(pas='Pas',trot='Trot',galop='Galop',vol='Vol ondulant' if nom=='pic' else 'Battement') [allure] if nom!='lievre' else 'Bond  ·  '+dict(pas='lent',trot='intermédiaire',galop='rapide')[allure],font=police(43),fill='#273e3a')
    draw.text((43,297),'24 poses de profil    /    un cycle complet    /    caméra fixe',font=police(29),fill='#456858')
    draw.text((43,355),'Godot 4.8     •     Mission 06',font=police(23),fill='#64746c')
    ajouter(im,D/(nom+'-face.jpg'),1784,32,688,387)
    for i,photo in enumerate(photos):
        x,y=40+(i%6)*408,457+(i//6)*279
        ajouter(im,photo,x,y,392,220)
        draw.text((x+1,y+224),f'{i+1:02d}',font=police(23,True),fill='#35544c')
        draw.line((x+53,y+242,x+392,y+242),fill='#bac7c0',width=2)
    im.save(OUT/(nom+'-'+allure+'.jpg'),quality=94,subsampling=0)
def apercu(nom):
    if nom=='humain':
        images=sorted(D.glob(nom+'-*.jpg'))
    else:
        images=[D/(nom+'-face.jpg')]
        for g in ('pas','trot','galop','vol'):
            images.extend(sorted(D.glob(nom+'-'+g+'-??.jpg'))[::6])
    im=Image.new('RGB',(4*320,180*((len(images)+3)//4)),'#edeadd')
    for i,f in enumerate(images): ajouter(im,f,(i%4)*320,(i//4)*180,320,180)
    im.save(D/('contact-'+nom+'.jpg'),quality=90)
for nom in sys.argv[1:]:
    for allure in ['pas','trot','galop','vol']:
        if (D/(nom+'-'+allure+'-00.jpg')).exists():cycle(nom,allure)
    apercu(nom)
