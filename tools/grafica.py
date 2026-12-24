#!/usr/bin/env python3
"""Sfondo stellato, icone, copertina e suoni. Uso: grafica.py copertina.jpg dorso_originale"""
import sys,os,numpy as np,cv2,wave
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');sys.path.insert(0,R+'/tools/carte')
from PIL import Image,ImageDraw,ImageFilter
from disegna import *
rng=np.random.default_rng(4)
# sfondo
W,H=1920,1440;b=np.zeros((H,W,3),np.float32);b[:]=(10,14,30)
def neb(sc,s):
    n=np.zeros((H,W),np.float32)
    for o in range(5):
        k=int(sc*2**o);g=rng.random((max(2,k*3//4),k)).astype(np.float32);n+=cv2.resize(g,(W,H),interpolation=cv2.INTER_CUBIC)/2**o
    n=(n-n.min())/(n.max()-n.min());return np.clip((n-s)/(1-s),0,1)
b+=neb(4,.5)[...,None]*np.array([20,45,95])+neb(5,.6)[...,None]*np.array([35,20,75])+neb(6,.66)[...,None]*np.array([0,60,70])
for n,r,l in((2600,0,110),(500,1,190),(60,2,255)):
    for x,y,v in zip(rng.integers(0,W,n),rng.integers(0,H,n),rng.random(n)): cv2.circle(b,(int(x),int(y)),r,tuple(float(c) for c in np.array([.8,.9,1])*l*v+b[y,x]),-1,cv2.LINE_AA)
Image.fromarray(np.clip(b,0,255).astype(np.uint8)).save(R+'/assets/img/sfondo.webp',quality=86)
# icone
os.makedirs(R+'/assets/img/icone',exist_ok=True)
def ico(n,h=96):
    im=Image.new('RGBA',(h*2,h*2),(0,0,0,0));d=ImageDraw.Draw(im);w=icona(d,n,0,0,h*2-4);im=im.crop((0,0,int(w)+4,h*2));im.resize((im.width//2,im.height//2),Image.LANCZOS).save(f'{R}/assets/img/icone/{n}.png')
for n in 'N R G A m mm mr mx pq wq s s6 sr pre chr qui to ti tp pm orb pN pR pG pA wN wR wG wA mq'.split(): ico(n)
def lib(n,f,w=96,h=96):
    im=Image.new('RGBA',(w*4,h*4),(0,0,0,0));f(ImageDraw.Draw(im),4);im.resize((w,h),Image.LANCZOS).save(f'{R}/assets/img/icone/{n}.png')
lib('pv',lambda d,k:esagono(d,48*k,48*k,45*k,lw=3*k))
lib('mil',lambda d,k:d.ellipse((4*k,4*k,92*k,92*k),fill=(255,255,255),outline=ROSSO,width=8*k))
def mano(d,k):
    for a,x in((0,14),(0,26),(0,38)): d.rounded_rectangle((x*k,(20-x//6)*k,(x+42)*k,(80-x//6)*k),radius=6*k,fill=(255,255,255),outline=NERO,width=4*k)
lib('mano',mano)
def mazzo(d,k):
    for x in(0,5,10): d.rounded_rectangle(((18+x)*k,(12+x)*k,(68+x)*k,(76+x)*k),radius=6*k,fill=(24,32,58),outline=(150,185,235),width=3*k)
lib('mazzo',mazzo)
def occhio(d,k):
    p=[(4+88*t/40,48-26*np.sin(np.pi*t/40)) for t in range(41)]+[(92-88*t/40,48+26*np.sin(np.pi*t/40)) for t in range(41)]
    d.polygon([(x*k,y*k) for x,y in p],fill=(120,124,130),outline=NERO,width=3*k);d.ellipse((30*k,30*k,66*k,66*k),fill=(255,255,255),outline=NERO,width=3*k)
lib('f_I',occhio)
def freccia(d,k): d.polygon([(x*k,y*k) for x,y in((8,34),(46,34),(46,14),(90,48),(46,82),(46,62),(8,62))],fill=(150,152,158),outline=(255,255,255),width=4*k)
lib('f_IV',freccia)
def bene4(d,k):
    c=[COL['N'],COL['R'],COL['G'],COL['A']]
    for i,(x,y) in enumerate(((24,8),(48,8),(24,48),(48,48))): d.rectangle((x*k,y*k,(x+24)*k,(y+40)*k),fill=c[i])
    d.rounded_rectangle((22*k,6*k,74*k,90*k),radius=8*k,outline=NERO,width=5*k)
lib('f_V',bene4)
import shutil
shutil.copy(R+'/assets/img/icone/s.png',R+'/assets/img/icone/f_II.png');shutil.copy(R+'/assets/img/icone/mq.png' if os.path.exists(R+'/assets/img/icone/mq.png') else R+'/assets/img/icone/m.png',R+'/assets/img/icone/f_III.png');ico('mq');shutil.copy(R+'/assets/img/icone/mq.png',R+'/assets/img/icone/f_III.png')
# copertina e logo
c=Image.open(sys.argv[1]).convert('RGB');print('copertina',c.size)
c.resize((560,round(560*c.height/c.width)),Image.LANCZOS).save(R+'/ludoteca/copertina.webp',quality=88)
c.save(R+'/assets/img/copertina.webp',quality=86)
l=np.asarray(c)[int(c.height*.055):int(c.height*.305),int(c.width*.05):int(c.width*.95)].astype(np.float32);lum=l.max(2)
al=np.clip((lum-26)/70,0,1);hh,ww=al.shape;al[int(hh*.80):,int(ww*.945):]=0;al[int(hh*.955):,int(ww*.80):]=0;rgb=np.clip(l/np.maximum(al,.05)[...,None],0,255);Image.fromarray(np.dstack([rgb,al*255]).astype(np.uint8)).save(R+'/assets/img/logo.webp',quality=90)
# suoni morbidi, fatti qui
os.makedirs(R+'/assets/suoni',exist_ok=True);sr=22050
def salva(n,x):
    x=np.clip(x,-1,1);w=wave.open(f'{R}/assets/suoni/{n}.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(sr);w.writeframes((x*32000).astype('<i2').tobytes());w.close()
def t(d): return np.arange(int(sr*d))/sr
x=t(.16);r=rng.normal(0,1,len(x));r=np.convolve(r,np.ones(9)/9,'same');salva('carta',r*np.exp(-x*30)*np.minimum(1,x*200)*.35)
def nota(f,d,a=6): y=t(d);return (np.sin(2*np.pi*f*y)+.35*np.sin(4*np.pi*f*y)*np.exp(-y*8))*np.exp(-y*a)*np.minimum(1,y*120)
def somma(L,d):
    o=np.zeros(int(sr*d));
    for at,f,a in L:
        n=nota(f,d-at,a);k=int(at*sr);o[k:k+len(n)]+=n[:len(o)-k]
    return o
salva('fase',somma([(0,330,5),(.09,494,5)],.6)*.16);salva('tocca',somma([(0,660,18)],.15)*.14);salva('punti',somma([(0,523,7),(.07,659,7),(.14,784,6)],.6)*.13)
salva('fine',somma([(0,262,2.5),(.14,330,2.5),(.28,392,2.4),(.42,523,1.8)],2)*.16);x=t(.7);salva('conquista',(np.sin(2*np.pi*(150-90*x)*x)*np.exp(-x*6)+.15*np.convolve(rng.normal(0,1,len(x)),np.ones(25)/25,'same')*np.exp(-x*7))*.45)
