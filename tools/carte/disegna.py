"""Icone, riquadri e testo misto a icone per le carte."""
import os,math
from PIL import Image,ImageDraw,ImageFont
FD=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/font/')
_f={}
def font(n,s):
    s=max(4,int(round(s)))
    if (n,s) not in _f: _f[(n,s)]=ImageFont.truetype(FD+n+'.ttf',s)
    return _f[(n,s)]
REG,SEM,BOL,NUM='SourceSans3_400Regular','SourceSans3_600SemiBold','SourceSans3_700Bold','BarlowCondensed_700Bold'
COL={'N':(110,205,245),'R':(205,150,95),'G':(110,190,30),'A':(255,240,0)}
NERO=(25,24,30);ROSSO=(225,30,40);PREST=(175,10,125)
SCAT=(125,140,150)
def esagono(d,cx,cy,r,fill=(255,255,255),lw=2):
    p=[(cx+r*math.cos(math.radians(a)),cy+r*.92*math.sin(math.radians(a))) for a in range(0,360,60)]
    d.polygon(p,fill=fill,outline=NERO,width=max(1,int(lw)))
def stella(d,cx,cy,r,fuori,dentro):
    for k,(rr,c) in enumerate(((r,(255,255,255)),(r*.86,fuori),(r*.58,dentro))):
        d.polygon([(cx+(rr if i%2==0 else rr*.52)*math.cos(math.pi*i/8-math.pi/2),cy+(rr if i%2==0 else rr*.52)*math.sin(math.pi*i/8-math.pi/2)) for i in range(16)],fill=c)
LARG={'$':.62,'pm':1.75,'orb':.7}
def icona(d,n,x,y,h):
    """disegna l'icona n in un quadrato alto h con angolo in x,y; ritorna la larghezza"""
    w=h*LARG.get(n,1.0);cx,cy=x+w/2,y+h/2;r=h*.46;lw=max(2,h*.09)
    if n in COL:
        w=h*.72;d.rounded_rectangle((x+h*.06,y+h*.03,x+w-h*.04,y+h*.97),radius=h*.14,fill=COL[n],outline=NERO,width=int(max(2,h*.06)));return w
    if n in('1','2','3'):
        esagono(d,cx,cy,r*1.05,lw=lw*.7);d.text((cx,cy),n,font=font(NUM,h*.72),fill=NERO,anchor='mm');return w
    def cer(cx,f,b,l=lw,rr=r): d.ellipse((cx-rr,cy-rr,cx+rr,cy+rr),fill=f,outline=b,width=int(max(2,l)))
    if n=='m': cer(cx,(255,255,255),NERO)
    elif n=='mm': cer(cx,(255,255,255),ROSSO)
    elif n=='mr': cer(cx,(248,170,165),ROSSO)
    elif n=='mx': cer(cx,(205,215,240),ROSSO);d.text((cx,cy),'X',font=font(NUM,h*.6),fill=(40,80,180),anchor='mm')
    elif n=='mq':
        cer(cx,(255,255,255),NERO);d.arc((cx-r,cy-r,cx+r,cy+r),-90,90,fill=ROSSO,width=int(max(2,lw)))
    elif n[0]=='p' and n[1:] in COL: cer(cx,COL[n[1]],NERO)
    elif n[0]=='w' and n[1:] in COL:
        cer(cx,COL[n[1]],NERO,lw*.7);rr=r*.55;d.ellipse((cx-rr,cy-rr,cx+rr,cy+rr),fill=(255,255,255),outline=NERO,width=int(max(1,lw*.6)))
    elif n in('pq','wq'):
        for i,k in enumerate('RAGN'): d.pieslice((cx-r,cy-r,cx+r,cy+r),-90+90*i,90*i,fill=COL[k])
        d.ellipse((cx-r,cy-r,cx+r,cy+r),outline=NERO,width=int(max(2,lw*.7)))
        if n=='wq': rr=r*.55;d.ellipse((cx-rr,cy-rr,cx+rr,cy+rr),fill=(255,255,255),outline=NERO,width=int(max(1,lw*.6)))
    elif n in('s','s6','sr'):
        q=h*.5;d.polygon([(cx,cy-q),(cx+q*.82,cy),(cx,cy+q),(cx-q*.82,cy)],fill=(253,226,180) if n!='sr' else (248,170,165),outline=NERO if n!='sr' else ROSSO,width=int(max(2,lw*.7)))
        if n=='s6': d.text((cx,cy),'6',font=font(NUM,h*.56),fill=NERO,anchor='mm')
    elif n=='pre':
        d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=PREST)
        d.polygon([(cx+(r*.72 if i%2==0 else r*.3)*math.cos(math.pi*i/5-math.pi/2),cy+(r*.72 if i%2==0 else r*.3)*math.sin(math.pi*i/5-math.pi/2)) for i in range(10)],fill=(225,80,185))
    elif n=='chr':
        g=(60,215,85);l=int(max(4,h*.27))
        for a,b in (((x+h*.28,y+h*.06),(x+h*.68,y+h*.94)),((x+h*.76,y+h*.06),(x+h*.3,y+h*.94))):
            d.line((a,b),fill=(10,70,30),width=l+int(max(3,h*.13)))
        for a,b in (((x+h*.28,y+h*.09),(x+h*.68,y+h*.91)),((x+h*.76,y+h*.09),(x+h*.3,y+h*.91))): d.line((a,b),fill=g,width=l)
    elif n=='qui': cer(cx,(70,72,78),NERO,lw*.6)
    elif n=='to': stella(d,cx,cy,h*.52,ROSSO,(255,255,255))
    elif n=='ti': stella(d,cx,cy,h*.52,(150,60,190),(225,170,245))
    elif n=='tp': stella(d,cx,cy,h*.52,NERO,(255,255,255))
    elif n=='pm':
        c1,c2=x+h*.42,x+h*1.32;rr=r*.86
        for c,b in ((c1,ROSSO),(c2,NERO)): d.ellipse((c-rr,cy-rr,c+rr,cy+rr),fill=(255,255,255),outline=b,width=int(lw))
        d.polygon([(x+h*.6,cy-h*.12),(x+h*.86,cy-h*.12),(x+h*.86,cy-h*.28),(x+h*1.14,cy),(x+h*.86,cy+h*.28),(x+h*.86,cy+h*.12),(x+h*.6,cy+h*.12)],fill=ROSSO)
    elif n=='$': d.text((cx,cy),'$',font=font(BOL,h*.95),fill=NERO,anchor='mm')
    elif n=='orb':
        d.ellipse((cx-h*.13,y,cx+h*.13,y+h*.26),fill=(235,200,60));d.line((cx,y+h*.25,cx,y+h*.65),fill=(235,200,60),width=int(h*.22));d.line((cx,y+h*.6,cx-h*.2,y+h),fill=(235,200,60),width=int(h*.14));d.line((cx,y+h*.6,cx+h*.2,y+h),fill=(235,200,60),width=int(h*.14))
    else: raise Exception('icona '+n)
    return w
PAROLE=(('ALIEN',(255,235,0)),('RIBELL',(240,45,45)),('IMPER',(190,80,215)),('ELEVA',(95,215,110)),('TERRAFORM',(250,165,70)),('ANTI-XENO',(150,170,225)),('XENO',(110,140,230)))
def colore_parola(w):
    if w.upper()!=w: return None
    for k,c in PAROLE:
        if k in w: return c
def spezza(t):
    """'Scarta un {R} per {1}.' -> parole; ogni parola è una lista di pezzi (testo o icona) che non si separano"""
    out=[]
    for w in t.split(' '):
        pz=[];b=''
        i=0
        while i<len(w):
            if w[i]=='{':
                j=w.index('}',i)
                if b: pz.append(('t',b));b=''
                pz.append(('i',w[i+1:j]));i=j+1
            else: b+=w[i];i+=1
        if b: pz.append(('t',b))
        out.append(pz)
    return out
def larg_pezzo(p,s,f):
    if p[0]=='t': return font(f,s).getlength(p[1])
    h=s*1.02
    if p[1] in COL: return h*.72+s*.05
    return h*LARG.get(p[1],1.0)+s*.05
def righe(par,s,w,rient=0):
    """par: (etichetta, testo). Ritorna righe [(x,[pezzi con font])]"""
    et,t=par;L=[];x=0;cur=[];sp=font(REG,s).getlength(' ')*.92
    if et:
        q=[('t',et+':')];cur.append((0,q,BOL));x=font(BOL,s).getlength(et+':')+sp
    for pz in spezza(t):
        f=BOL if len(pz)==1 and pz[0][0]=='t' and colore_parola(pz[0][1].strip('.,()')) else REG
        lw=sum(larg_pezzo(p,s,f) for p in pz)
        if x+lw>w and cur: L.append(cur);cur=[];x=rient
        cur.append((x,pz,f));x+=lw+sp
    if cur: L.append(cur)
    return L
def scrivi(d,x0,y,L,s,ih=1.16):
    for r in L:
        for x,pz,f in r:
            cx=x0+x
            for p in pz:
                if p[0]=='t':
                    c=colore_parola(p[1].strip('.,()')) if f==BOL else None
                    if c: d.text((cx,y),p[1],font=font(f,s),fill=c,stroke_width=max(1,int(s*.08)),stroke_fill=NERO)
                    else: d.text((cx,y),p[1],font=font(f,s),fill=NERO)
                else: icona(d,p[1],cx,y+s*.17,s*1.02)
                cx+=larg_pezzo(p,s,f)
        y+=s*ih
    return y
def riquadro(d,x0,y0,x1,y1,u):
    """scatola metallica come l'originale; u = unità (larghezza della cornice / 100)"""
    d.rounded_rectangle((x0,y0,x1,y1),radius=u*1.6,fill=(98,110,119),outline=(40,45,52),width=int(max(1,u*.25)))
    d.line((x0+u*1.2,y0+u*.6,x1-u*.6,y0+u*.6),fill=(190,203,211),width=int(max(2,u*.7)))
    d.line((x0+u*.6,y0+u*1.2,x0+u*.6,y1-u*1.2),fill=(165,178,187),width=int(max(2,u*.6)))
    b=u*1.35;d.rectangle((x0+b,y0+b,x1-b,y1-b),fill=SCAT,outline=(52,60,68),width=int(max(1,u*.25)))
