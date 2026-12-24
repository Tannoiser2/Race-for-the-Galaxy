#!/usr/bin/env python3
"""Riscrive in italiano titoli e riquadri delle carte, tenendo illustrazione, cornice e icone originali.
Uso: traduci.py mappa_immagini.json cartella_uscita [id ...]"""
import json,sys,os,cv2,numpy as np
from PIL import Image,ImageDraw
Q=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,Q)
from disegna import *
from testi import VT,VI
W,H=1000,1408                     # tela di lavoro; in uscita la metà
FX0,FY0,FX1,FY1=54,58,946,1354    # dove finisce la cornice
FW,FH=FX1-FX0,FY1-FY0
def telaio(im):
    h,w=im.shape[:2]; s=700/h; a=cv2.resize(im,None,fx=s,fy=s,interpolation=cv2.INTER_AREA).astype(int); hh,ww=a.shape[:2]
    mn=a.min(2);mx=a.max(2);met=(mn>85)&(mx-mn<45)
    r=met[:,int(ww*.3):int(ww*.9)].mean(1);top=int(np.argmax(r>.8))
    c=met[top+1:top+10].mean(0)>.6;xs=np.where(c)[0];x0,x1=xs[0],xs[-1]
    lat=met[int(hh*.25):int(hh*.92),:int(ww*.2)].mean(0)>.45;lx=np.where(lat)[0]   # le linguette delle fasi
    if len(lx) and abs(lx[0]-x0)>ww*.03: x0=lx[0]
    y=int(round(top+(x1-x0)/.6885))
    b=met[:,int(ww*.15):int(ww*.7)].mean(1);ys=[k for k in range(max(0,y-9),min(hh,y+10)) if b[k]>.6]
    if ys: y=ys[-1]
    if not .672<(x1-x0)/(y-top)<.705:
        # alone o sfondo chiaro: il lato sinistro si ricava dall'altezza
        ys=[k for k in range(int(hh*.88),hh) if b[k]>.6];y=ys[-1] if ys else y;x0=x1-(y-top)*.6885
    return x0/s,top/s,(x1+1)/s,(y+1)/s
def raddrizza(f):
    im=cv2.imread(f);x0,y0,x1,y1=telaio(im)
    M=np.array([[FW/(x1-x0),0,FX0-x0*FW/(x1-x0)],[0,FH/(y1-y0),FY0-y0*FH/(y1-y0)]],float)
    return cv2.warpAffine(im,M,(W,H),flags=cv2.INTER_AREA if FW<(x1-x0) else cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
def pulisci_titolo(a):
    """toglie il titolo dalla fascia metallica; ritorna la x dove finisce lo spazio libero"""
    y0,y1=FY0+int(FH*.012),FY0+int(FH*.183);xa,xb=FX0+int(FW*.335),FX1-4
    z=a[y0:y1,xa:xb].astype(int);mn,mx=z.min(2),z.max(2)
    base=(mx<92)|(mx-mn>50);bianco=mn>222
    verde=(z[...,1]>z[...,2]+25)&(z[...,1]>z[...,0]+15)
    tutto=cv2.morphologyEx((base|bianco).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((5,5),np.uint8));tutto[:int(FH*.006)]=0
    n,lab,st,cen=cv2.connectedComponentsWithStats(tutto,8);via=np.zeros(base.shape,np.uint8);tieni=via.copy();h0=y1-y0
    B=None
    for i in range(1,n):                       # l'icona di produzione a destra: ha parti bianche
        x,y,w,h,ar=st[i]
        if x>1 and x+w/2>(xb-xa)*.58 and (bianco&(lab==i)).sum()>50:
            B=(x,y,x+w,y+h) if B is None else (min(B[0],x),min(B[1],y),max(B[2],x+w),max(B[3],y+h))
    for i in range(1,n):
        x,y,w,h,ar=st[i];q=lab==i
        if ar<10: continue
        cx,cy=cen[i]
        if x<=1 and w<FW*.05 and abs(cy-(FH*.095-FH*.012))<FH*.04 and w<FW*.03: tieni|=q.astype(np.uint8);continue
        if x<=1 and y+h>=h0-2 and w<FW*.09: tieni|=q.astype(np.uint8);continue
        if B and x>=B[0]-6 and cy>B[1]-4 and cy<B[3]+4: tieni|=q.astype(np.uint8);continue
        if (verde&q).sum()>.25*ar and x<FW*.07 and y+h>h0*.80:      # il cromosoma accanto ai PV
            k=q.copy();lim=int(min(w+x,FW*.064));k[:,lim:]=False;k[:int(h0*.55)]=False
            tieni|=k.astype(np.uint8);via|=(q&~k).astype(np.uint8);continue
        via|=q.astype(np.uint8)
    tieni=cv2.dilate(tieni,np.ones((5,5),np.uint8));via=cv2.dilate(via,np.ones((13,13),np.uint8));via[tieni>0]=0
    p=a[y0:y1,xa:xb].astype(np.float32);nota=(via==0)&(cv2.dilate(tieni,np.ones((7,7),np.uint8))==0)
    for r in range(p.shape[0]):
        xs=np.where(via[r]>0)[0];ok=np.where(nota[r])[0]
        if len(xs)==0 or len(ok)<4: continue
        for c in range(3): p[r,xs,c]=np.interp(xs,ok,p[r,ok,c])
    m=(via>0).astype(np.float32);pes=cv2.GaussianBlur(nota.astype(np.float32)+m,(41,1),0)+1e-3
    g=cv2.GaussianBlur(p*((nota|(via>0))[...,None]),(41,1),0)/pes[...,None]
    p[via>0]=g[via>0]
    a[y0:y1,xa:xb]=np.clip(p,0,255).astype(np.uint8)
    return xa+B[0] if B else xb
def fascia_liscia(a,modello,destra,sx):
    """per le carte dove restano tracce del titolo inglese: rifà la fascia riga per riga da una carta pulita"""
    y0,y1=FY0+int(FH*.012),FY0+int(FH*.183);xa=FX0+int(FW*sx);xb=int(destra)-6
    col=np.median(modello[y0:y1,FX0+int(FW*.5):FX1-20],axis=1,keepdims=True)
    k=np.median(a[y0:y1,xa:xb].astype(float))/max(1,np.median(col));m=np.repeat(np.clip(col*k,0,255),xb-xa,axis=1)
    p=np.ones(xb-xa);p[:6]=np.linspace(0,1,6);p=p[None,:,None]
    a[y0:y1,xa:xb]=(a[y0:y1,xa:xb]*(1-p)+m*p).astype(np.uint8)
FASCIA={'galactic_home_front':.352,'rebel_sneak_attack':.352,'rebel_council':.352,'imperium_supply_convoy':.326}
def titolo(im,t,flags,destra):
    d=ImageDraw.Draw(im);x0=FX0+FW*.352;x1=min(destra-8,FX1-14);y0,y1=FY0+FH*.03,FY0+FH*.168
    P=t.upper().split(' ');best=None
    from itertools import combinations
    for n in range(1,min(3,len(P))+1):
        for cut in combinations(range(1,len(P)),n-1):
            L=[' '.join(P[a:b]) for a,b in zip((0,)+cut,cut+(len(P),))]
            w=max(font(SEM,100).getlength(r) for r in L)
            s=min((x1-x0)/w*100,(y1-y0)/(n*.93),FH*.062)
            if best is None or s>best[0]+.5: best=(s,L)
    s,L=best;f=font(SEM,s);cy=(y0+y1)/2;ih=s*.93
    ok={'ALIEN':'ALIEN','RIBELL':'REBEL','IMPER':'IMPERIUM','ELEVA':'UPLIFT','TERRAFORM':'TERRAFORMING','ANTI-XENO':'ANTI_XENO','XENO':'XENO'}
    for i,r in enumerate(L):
        w=f.getlength(r);x=(x0+x1)/2-w/2;y=cy+(i-(len(L)-1)/2)*ih
        for p in r.split(' '):
            c=None
            for k,cc in PAROLE:
                if k in p and ok[k] in flags: c=cc;break
            if c: d.text((x,y),p,font=f,fill=c,anchor='lm',stroke_width=max(2,int(s*.055)),stroke_fill=NERO)
            else: d.text((x,y),p,font=f,fill=(18,17,22),anchor='lm')
            x+=f.getlength(p+' ')
def scatole(a):
    """trova i riquadri grigi: tinta piatta dominante vicina a SCAT"""
    z=a.astype(int);ref=np.array(SCAT[::-1])
    zona=np.zeros(z.shape[:2],bool);zona[FY0+int(FH*.2):FY1-6,FX0+int(FW*.36):FX1-24]=True
    c0=(np.abs(z-ref).max(2)<34)&zona
    if c0.sum()<4000: return []
    q=(z[c0]//4);cod=q[:,0]*4096+q[:,1]*64+q[:,2];v,n=np.unique(cod,return_counts=True)
    R=[]
    for k in np.argsort(-n)[:14]:
        if n[k]<900: break
        t=np.array([v[k]//4096,(v[k]//64)%64,v[k]%64])*4+2
        m=((np.abs(z-t).max(2)<9)&zona).astype(np.uint8)
        m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((5,5),np.uint8))
        m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((39,39),np.uint8))
        m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((45,45),np.uint8))
        nn,lab,st,_=cv2.connectedComponentsWithStats(m,8)
        for i in range(1,nn):
            x,y,w,h,ar=st[i]
            if w>FW*.25 and h>FH*.045 and ar>.66*w*h:
                r=(x-13,y-13,x+w+13,y+h+13)
                if not any(r[0]<b[2] and b[0]<r[2] and r[1]<b[3] and b[1]<r[3] for b in R): R.append(r)
    return sorted(R,key=lambda r:r[1])
def numero_iniziale(a):
    """quadrato rosso o blu col numero del mondo iniziale"""
    z=a[int(H*.88):,int(W*.8):].astype(int);b,g,r=z[...,0],z[...,1],z[...,2]
    m=(((r>190)&(g<60)&(b<70))|((b>150)&(r<60)&(g>60)&(g<130))).astype(np.uint8)
    m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((25,25),np.uint8));n,l,st,_=cv2.connectedComponentsWithStats(m,8)
    if n<2: return None
    i=1+int(np.argmax(st[1:,4]));x,y,w,h,ar=st[i]
    if ar<4000: return None
    return x+int(W*.8)-3,y+int(H*.88)-3,x+w+int(W*.8)+3,y+h+int(H*.88)+3
def compatta(tx):
    """unisce i poteri 'paga meno / Militare contro lo stesso tipo' come sulle carte"""
    out=[];i=0
    while i<len(tx):
        a=tx[i]
        if i+1<len(tx):
            import re
            m1=re.fullmatch(r'Paghi (\d) in meno per (\{p.\}\{w.\})',a[1]);m2=re.fullmatch(r'\+(\d) Militare contro (\{p.\}\{w.\})',tx[i+1][1])
            if m1 and m2 and m1[2]==m2[2]:
                out.append([a[0],f'Paghi {m1[1]} in meno o hai +{m2[1]} Militare per {m1[2]}',1]);i+=2;continue
        out.append(a);i+=1
    return out
def scatola_poteri(im,r,tx,alto):
    """alto: y sopra cui il riquadro non può crescere"""
    d=ImageDraw.Draw(im);u=FW/100;x0,y0,x1,y1=r;pad=u*2.3
    def lay(s):
        L=[righe((e,t),s,x1-x0-2*pad) for e,t,_ in tx];return L,sum(len(l) for l in L)*s*1.14+2*pad+s*.1
    s=FH*.0315
    while s>FH*.0245 and lay(s)[1]>y1-y0: s-=.5
    L,alt=lay(s)
    if alt>y1-y0:
        while y1-alt<alto and s>FH*.018: s-=.5;L,alt=lay(s)
        y0=min(y0,y1-alt)
    riquadro(d,x0,y0,x1,y1,u);y=y0+(y1-y0-(alt-2*pad))/2-s*.05
    for l in L: y=scrivi(d,x0+pad,y,l,s,1.14)
    return (x0,y0,x1,y1)
def gruppi_pv(v,C):
    """unisce le righe con lo stesso valore e lo stesso significato"""
    out=[];nomi={c['id']:c['n'] for c in C};tipo={c['id']:c for c in C}
    T={'PRODUCTION':'Mondo di produzione','WINDFALL':'Mondo con bonus'}
    usati=set()
    for i,(n,k,x) in enumerate(v):
        if i in usati: continue
        if k=='NAME':
            c=tipo[x];g={'NOVELTY':'N','RARE':'R','GENE':'G','ALIEN':'A'}.get(c['g']);ic='s' if c['t']=='s' else ((('w' if 'WINDFALL' in c['f'] else 'p')+g) if g else 'm')
            out.append([n,[ic],nomi[x].upper() if x!='terraformed_world' else nomi[x],1]);continue
        if k=='KIND_GOOD': out.append(['1, 3, 6, 10',['mq'],'per 1, 2, 3 o 4 tipi di mondo diversi',0]);continue
        if k in('TOTAL_MILITARY','NEGATIVE_MILITARY'): out.append(['+?' if k[0]=='T' else '-?',[],VT[k],0]);continue
        if k=='THREE_VP': out.append([1,['1','1','1'],VT[k],0]);continue
        for suf in ('PRODUCTION','WINDFALL'):
            if k.endswith('_'+suf):
                stessi=[j for j,(a,b,_) in enumerate(v) if a==n and b.endswith('_'+suf)]
                if len(stessi)>=3:
                    usati|=set(stessi);out.append([n,[VI[v[j][1]] for j in stessi],T[suf],0]);break
                g=k[:-len(suf)-1];alt=g+('_WINDFALL' if suf=='PRODUCTION' else '_PRODUCTION')
                cop=[j for j,(a,b,_) in enumerate(v) if a==n and b==alt]
                if cop: usati|={i,cop[0]};nm={'GENE':'Geni','RARE':'Elementi rari','NOVELTY':'Novità','ALIEN':'Tecnologia aliena'}[g];out.append([n,[VI[k],VI[alt]],'Mondo '+nm,0]);break
                out.append([n,[VI[k]],VT[k],0]);break
        else:
            t=VT[k];mn=min(a for a,b,_ in v)
            if len(v)>1 and n==mn and k in('DEVEL','MILITARY','WORLD','NONMILITARY_WORLD','WORLD_TRADE','DEVEL_TRADE') and not any(b==k and a>n for a,b,_ in v) and any(b!='NAME' and a>=n and b!=k for a,b,_ in v): t='Altro '+t[0].lower()+t[1:]
            out.append([n,[VI[k]] if k in VI else [],t,0])
    return out
def scatola_pv(im,r,v,C):
    d=ImageDraw.Draw(im);u=FW/100;x0,y0,x1,y1=r;G=gruppi_pv(v,C);pad=u*2.2;hx=u*4.1
    altri=any(g[2].startswith('Carta') or g[2]=='Sviluppo' for g in G)
    s=FH*.029
    def layout(s):
        R=[];alt=0
        for n,ics,t,nome in G:
            wn=(font(NUM,s*1.15).getlength(n)+s*.3) if isinstance(n,str) and ',' in n else hx*2
            wi=sum(s*1.12*1.02+u*.4 for _ in ics)
            due=len(ics)>=3
            xt=wn+u*1.4+(0 if due else wi+(u if ics else 0))
            L=righe(('',t),s*(.88 if nome else 1),x1-x0-2*pad-xt)
            h=max(hx*2*.95,len(L)*s*(.88 if nome else 1)*1.06)
            if due: h=max(hx*1.9,s*1.15+len(righe(('',t),s,x1-x0-2*pad-wn-u*1.4))*s*1.06)
            R.append((n,ics,t,nome,wn,wi,xt,L,h,due));alt+=h+u*.8
        return R,alt+2*pad*.8
    while s>FH*.0185:
        R,alt=layout(s)
        if alt<=y1-y0: break
        s-=.5
    if alt>y1-y0:
        R,alt=layout(s);y1=max(y1,y0+alt)
    riquadro(d,x0,y0,x1,y1,u);y=y0+pad*.8+(y1-y0-alt)/2+u*.4
    for n,ics,t,nome,wn,wi,xt,L,h,due in R:
        cy=y+h/2;x=x0+pad
        if isinstance(n,str) and ',' in n: d.text((x,cy),n,font=font(NUM,s*1.15),fill=NERO,anchor='lm')
        else:
            esagono(d,x+hx,cy,hx,lw=u*.35);d.text((x+hx,cy),str(n),font=font(NUM,hx*1.35),fill=NERO,anchor='mm')
        x+=wn+u*1.4;ih=s*1.12
        if due:
            for i in ics: x+=icona(d,i,x,y+u*.3,ih)+u*.6
            L=righe(('',t),s,x1-x0-2*pad-wn-u*1.4);scrivi(d,x0+pad+wn+u*1.4,y+s*1.3,L,s,1.06)
        else:
            for i in ics: x+=icona(d,i,x,cy-ih/2,ih)+u*.4
            ss=s*(.88 if nome else 1);scrivi(d,x0+pad+xt,cy-len(L)*ss*1.06/2-ss*.1,L,ss,1.06)
        y+=h+u*.8
    return (x0,y0,x1,y1)
# simboli che sporgono a sinistra dei riquadri originali (si tolgono): y iniziale e finale
SPORGE={'interstellar_casus_belli':(1105,1245),'imperium_planet_buster':(1115,1260),'imperium_cloaking_technology':(1135,1285),'imperium_seat':(1180,1332),'rebel_alliance':(1130,1285),'rebel_sneak_attack':(1070,1230),'pan_galactic_security_council':(885,1012),'rebel_pact':(1130,1262)}
MANUALI={'merchant_guild':[(413,315,912,560)]}
SENZA={'sentient_robots','rebel_cadre','mercenary_guild','xeno_warrior_colony'}
SINISTRA={'galactic_imperium','imperium_lords','new_galactic_order'}
def carta(c,f,C):
    a=raddrizza(f);destra=pulisci_titolo(a);num=numero_iniziale(a) if 'START' in c['f'] else None
    if c['id'] in FASCIA:
        b=raddrizza(M['space_marines']);pulisci_titolo(b);fascia_liscia(a,b,destra,FASCIA[c['id']])
    R=[] if c['id'] in SENZA else MANUALI.get(c['id']) or scatole(a);orig=a.copy()
    if c['id'] in SINISTRA: R[0]=(398,)+tuple(R[0][1:])
    if c['id'] in SPORGE:
        ya,yb=SPORGE[c['id']];x0=int(R[-1][0]);m=np.zeros(a.shape[:2],np.uint8);m[ya:yb,x0-68:x0+14]=255
        a=cv2.inpaint(a,m,7,cv2.INPAINT_TELEA)
    im=Image.fromarray(a[:,:,::-1]);titolo(im,c['n'],c['f'],destra)
    tx=compatta(c['tx']);sp=[t for t in tx if t[2]] or tx
    rp=[r for r in R];alto=FY0+FH*.36
    if c['v'] and rp and (rp[0][1]+rp[0][3])/2<H*.58: alto=scatola_pv(im,rp.pop(0),c['v'],C)[3]+FH*.01
    if rp and sp: scatola_poteri(im,rp[-1],sp,alto)
    if num:
        x0,y0,x1,y1=num;im.paste(Image.fromarray(orig[y0:y1,x0:x1,::-1].copy()),(x0,y0))
    return im,len(R)
if __name__=='__main__':
    C=json.load(open(Q+'/../../assets/dati/carte.json',encoding='utf-8'));M=json.load(open(sys.argv[1]));os.makedirs(sys.argv[2],exist_ok=True)
    solo=set(sys.argv[3:])
    for c in C:
        if solo and c['id'] not in solo: continue
        im,n=carta(c,M[c['id']],C)
        im.resize((W//2,H//2),Image.LANCZOS).save(f"{sys.argv[2]}/{c['id']}.webp",quality=82,method=5)
        att=(1 if c['v'] else 0)
        sp=any(t[2] for t in c['tx']);print(c['id'],n,'' if n>=att+(1 if sp else 0) else ('MANCA RIQUADRO' if n<att else 'senza'))
