import glob,re; from PIL import Image,ImageDraw
P="rafale harde flaire piste course epie grimpe saut glace cathedrale boyau".split(); D='work/film/sauvage/'
for b in (0,6):
    q=P[b:b+6]; o=Image.new('RGB',(1920,180*len(q)))
    for j,p in enumerate(q):
        L=sorted(glob.glob(D+p+'-*.jpg'),key=lambda f:int(re.findall(r'-(\d+)\.jpg',f)[0])); L=[L[int(i*(len(L)-1)/5)] for i in range(6)] if len(L)>6 else L
        for i,f in enumerate(L): o.paste(Image.open(f).resize((320,180)),(320*i,180*j))
        ImageDraw.Draw(o).text((5,180*j+3),p,fill=(255,80,60))
    o.save(f'work/vues/sv{b//6}.jpg',quality=88)
