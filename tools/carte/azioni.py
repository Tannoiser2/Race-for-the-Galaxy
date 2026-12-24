#!/usr/bin/env python3
"""Carte azione dei sei colori, carte Prestigio/Ricerca e Ripara, dorsi, invasioni, obiettivi e segnalini.
Uso: azioni.py mazzi.json tessere.json cartella_uscita"""
import json,sys,os
from traduci import *
O=sys.argv[3]
def ferma(a,y0,y1,x0,x1):
    """cancella una zona della fascia interpolando fra i due lati"""
    Y0,Y1=int(FY0+FH*y0),int(FY0+FH*y1);X0,X1=int(FX0+FW*x0),int(FX0+FW*x1)
    l=a[Y0:Y1,X0-8:X0].astype(np.float32).mean(1);r=a[Y0:Y1,X1:X1+8].astype(np.float32).mean(1)
    l=cv2.blur(l,(1,3));r=cv2.blur(r,(1,3));t=np.linspace(0,1,X1-X0)[None,:,None]
    a[Y0:Y1,X0:X1]=np.clip(l[:,None]*(1-t)+r[:,None]*t,0,255)
def piatta(a):
    """rettangolo interno del riquadro di testo in alto a destra e la sua tinta"""
    X0,X1=int(FX0+FW*.43),int(FX0+FW*.94);Y0,Y1=int(FY0+FH*.225),int(FY0+FH*.30)
    q=(a[Y0:Y1,X0:X1].reshape(-1,3)//5).astype(int);c=q[:,0]*10000+q[:,1]*100+q[:,2];v,n=np.unique(c,return_counts=True);k=v[np.argmax(n)]
    t=np.array([k//10000,(k//100)%100,k%100])*5+2
    m=(np.abs(a.astype(int)-t).max(2)<14).astype(np.uint8);m[:int(FY0+FH*.19)]=0;m[:,:int(FX0+FW*.36)]=0
    m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((31,31),np.uint8));m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((45,45),np.uint8))
    n,l,st,_=cv2.connectedComponentsWithStats(m,8);i=1+int(np.argmax(st[1:,4]));x,y,w,h,_=st[i];return x,y,x+w,y+h,tuple(int(z) for z in t[::-1])
T={'V':('PRODUCI','', [('V','Bonus Produzione: produci un bene su {wq}, uno dei tuoi mondi con bonus senza bene',0)]),
 'IVx':('CONSUMA','2 x PV',[('IV','Bonus Consumo: ricevi il doppio dei gettoni PV che avresti ricevuto in questa fase',0)]),
 'IVs':('CONSUMA','COMMERCIO',[('$','Bonus Commercio: prima vendi 1 bene per pescare carte a questi prezzi, poi usa i poteri di Consumo',0)]),
 'III':('COLONIZZA','',[('III','Bonus Colonizzazione: pesca 1 carta dopo aver colonizzato un mondo {m}{mm} in questa fase',0)]),
 'II':('SVILUPPA','',[('II','Bonus Sviluppo: paghi 1 in meno per giocare uno sviluppo {s}',0)]),
 'I1':('ESPLORA','+1, +1',[('I','Bonus Esplorazione: pesca 1 carta in più e tieni 1 carta in più',0)]),
 'I5':('ESPLORA','+5',[('I','Bonus Esplorazione: pesca 5 carte in più (ne tieni sempre una)',0)]),
 'VR':('PRODUCI','RIPARA',[('V','Bonus Produzione: ripara fino a 2 mondi danneggiati',0)])}
def azione(f,k):
    a=raddrizza(f);xd=.742 if k in('I1','I5') else (.80 if k=='III' else .842)
    ferma(a,.02,.168,.245,xd);t,sub,tx=T[k];x0,y0,x1,y1,tinta=piatta(a)
    if k=='VR': x0,y0,x1,y1=int(FX0+FW*.425),int(FY0+FH*.222),int(FX0+FW*.942),int(FY0+FH*.368)
    x0=max(x0,int(FX0+FW*(.425 if k[0]!='I' or k in('IVs','IVx') else .415)));x1=min(x1,int(FX0+FW*.943));y0=max(y0,int(FY0+FH*.218))
    im=Image.fromarray(a[:,:,::-1].copy());d=ImageDraw.Draw(im)
    cx=FX0+FW*(.245+xd)/2;w=FW*(xd-.245)-16
    s=min(w/font(SEM,100).getlength(t)*100,FH*.066)
    cy=FY0+FH*(.095 if not sub else .072);d.text((cx,cy),t,font=font(SEM,s),fill=(18,17,22),anchor='mm')
    if sub:
        s2=min(w/font(SEM,100).getlength(sub)*100,FH*.05);d.text((cx,FY0+FH*.13),sub,font=font(SEM,s2),fill=(215,35,40),anchor='mm',stroke_width=3,stroke_fill=NERO)
    p=9
    if k=='IVs':
        d.rectangle((x0+4,y0+4,x1-4,FY0+FH*.447),fill=tinta)
        for y,n1,n2 in ((.585,'Novità','Elementi rari'),(.745,'Geni','Tecnologia aliena')):
            d.rectangle((x0+4,FY0+FH*(y-.031),x1-4,FY0+FH*(y+.0295)),fill=tinta)
            for x,n in ((.29,n1),(.735,n2)): d.text((x0+(x1-x0)*x,FY0+FH*y),n,font=font(REG,FH*(.026 if len(n)<14 else .0225)),fill=NERO,anchor='mm')
        y1=int(FY0+FH*.447)
    else: d.rectangle((x0+4,y0+4,x1-4,y1-4),fill=tinta)
    s=FH*.036
    while s>10:
        L=[righe((e,t),s,x1-x0-2*p) for e,t,_ in tx];alt=sum(len(l) for l in L)*s*1.13
        if alt<y1-y0-14: break
        s-=.5
    y=y0+(y1-y0-alt)/2-s*.06
    for l in L: y=scrivi(d,x0+p,y,l,s,1.13)
    return im
def prestigio(f):
    a=raddrizza(f);ferma(a,.02,.168,.245,.765);im=Image.fromarray(a[:,:,::-1].copy());d=ImageDraw.Draw(im);cx=FX0+FW*.505
    d.text((cx,FY0+FH*.062),'PRESTIGIO',font=font(SEM,FH*.052),fill=(18,17,22),anchor='mm');d.text((cx,FY0+FH*.128),'RICERCA',font=font(SEM,FH*.052),fill=(18,17,22),anchor='mm')
    d.line((cx-FW*.22,FY0+FH*.095,cx+FW*.22,FY0+FH*.095),fill=(18,17,22),width=4);return im
def salva(im,n,w=None,q=84):
    if w: im=im.resize((w,round(im.height*w/im.width)),Image.LANCZOS)
    os.makedirs(os.path.dirname(f'{O}/{n}'),exist_ok=True);im.save(f'{O}/{n}.webp',quality=q,method=5)
M=json.load(open(sys.argv[1]));az=[m for m in M if m['nome']==''];pre=[m for m in M if m['nome']=='Search|Prestige'][0];rip=[m for m in M if m['nome']=='Produce: Repair'][0]
def tono(f):
    """tinta media della targhetta in alto a sinistra, per riconoscere il colore"""
    a=raddrizza(f);z=a[int(FY0+FH*.03):int(FY0+FH*.05),int(FX0+FW*.05):int(FX0+FW*.2)].reshape(-1,3).mean(0);return z[::-1]
if __name__=='__main__':
    toni=[]
    for i,m in enumerate(az):
        fs=[c[2] for c in m['carte']];t=tono(fs[0]);toni.append(t);print(i,t.round())
        a4=raddrizza(fs[1]);z=a4[int(FY0+FH*.6):int(FY0+FH*.7),int(FX0+FW*.66):int(FX0+FW*.93)].astype(int)
        giallo=((z[...,2]>200)&(z[...,1]>190)&(z[...,0]<70)).sum()>1500
        ordine=['V','IVs' if giallo else 'IVx','IVx' if giallo else 'IVs','III',None,'II',None,'I1','I5']
        ang=lambda f:(lambda z:(z.min(2)>235).mean())(cv2.imread(f)[int(-cv2.imread(f).shape[0]*.11):,int(-cv2.imread(f).shape[1]*.17):])
        for q in(3,5):
            if ang(fs[q])>ang(fs[q+1]): fs[q],fs[q+1]=fs[q+1],fs[q]
        for f,k in zip(fs,ordine):
            if k: salva(azione(f,k),f'azioni/{i}_{k}',400)
        b=Image.open(m['carte'][0][5]).convert('RGB');salva(b,f'azioni/{i}_dorso',400)
    for nome,mz in (('P',pre),('VR',rip)):
        for c in mz['carte']:
            t=tono(c[2]);i=int(np.argmin([np.abs(t/np.linalg.norm(t)-x/np.linalg.norm(x)).sum() for x in toni]));print(nome,i,t.round())
            salva(prestigio(c[2]) if nome=='P' else azione(c[2],'VR'),f'azioni/{i}_{nome}',400)

    # dorsi delle carte di gioco e invasioni
    M2={m['nome']:m for m in M}
    salva(Image.open(M2['Base game']['carte'][0][5]).convert('RGB'),'dorso',400)
    w=[m for m in M if m['nome'].startswith('Xeno invasion')];fg=cv2.imread(w[0]['carte'][0][2]);bk=cv2.imread(w[0]['carte'][0][5])
    print('fogli',fg.shape,bk.shape)
    def cella(g,n):
        h,l=g.shape[0]/3,g.shape[1]/9;c=g[int(n//9*h):int((n//9+1)*h),int(n%9*l):int((n%9+1)*l)]
        m=(c.max(2)>28).astype(np.uint8);m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((9,9),np.uint8));ys=np.where(m.mean(1)>.4)[0];xs=np.where(m.mean(0)>.4)[0]
        return Image.fromarray(c[ys[0]:ys[-1]+1,xs[0]:xs[-1]+1,::-1].copy()).resize((300,440),Image.LANCZOS)
    for n in range(1,25): salva(cella(fg,n),f'invasione/{n:02d}')
    for n,o in ((1,1),(7,2),(15,3)): salva(cella(bk,n),f'invasione/onda{o}')
    # obiettivi e segnalini
    V=json.load(open(sys.argv[2]));da={}
    for f,(n,t,_) in V.items(): da.setdefault(n.strip(),[]).append(f)
    OB={'Galactic Status':'status','System Diversity':'diversita','Overlord Discoveries':'scoperte','Budget Surplus':'surplus','Galactic Standard of Living':'tenore','Innovation Leader':'innovazione','Largest Industry':'industria','Greatest Infrastructure':'infrastrutture','Greatest Military':'militare','Production Leader':'produzione','Propaganda Edge':'propaganda','Research Leader':'ricerca','Galactic Riches':'ricchezze','Uplift Knowledge':'elevazione','Expansion Leader':'espansione','Military Influence':'influenza','Peace/War Leader (ONLY GAME WITH TAKEOVERS ON)':'paceguerra','Galactic Standing':'prestanza','Galactic Prestige':'prestigio','Prosperity Lead':'prosperita'}
    for k,v in OB.items(): salva(Image.open(da[k][0]).convert('RGB'),'obiettivi/'+v,260)
    SE={'10 VP':'pv10','5 VP':'pv5','1 VP':'pv1','Prestige Leader tile':'capo','Galactic Prestige (GP)':'prestigio','Greatest Admiral':'ammiraglio','Greatest Contributor':'contributore','Damaged world chips':'danno','Defense award (1 VP)':'difesa','Bunker':'bunker','Empire defeat tile':'sconfitta0','3 VP Goal Chip':'pv3'}
    for k,v in SE.items(): salva(Image.open(da[k][0]).convert('RGBA'),'segnalini/'+v,220)
    salva(Image.open(da['Prestige Leader tile'][1]).convert('RGBA'),'segnalini/capo_pari',220);salva(Image.open(da['Empire defeat tile'][1]).convert('RGBA'),'segnalini/sconfitta1',220)
