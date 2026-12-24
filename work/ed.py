def ed(f,*q):
    t=open('../jeu/'+f,encoding='utf8',newline='').read(); crlf='\r\n' in t; t=t.replace('\r\n','\n')
    for a,b in q: assert t.count(a)==1,(f,t.count(a),a[:90]); t=t.replace(a,b)
    open('../jeu/'+f,'w',encoding='utf8',newline='').write(t.replace('\n','\r\n') if crlf else t)
