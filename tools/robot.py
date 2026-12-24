#!/usr/bin/env python3
"""Icone del solitario: facce dei dadi, credito, economia, sviluppi del robot. Uso: robot.py tessere.json"""
import json,sys,os
from PIL import Image,ImageDraw,ImageFilter
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');O=R+'/assets/img/robot/'
L=list(json.load(open(sys.argv[1])))
def dado(f):
    im=Image.open(f).convert('RGB');s=im.width//3
    return [im.crop((c*s+30,s*r+30,(c+1)*s-30,s*(r+1)-30)) for r in (1,2) for c in range(3)]
def tondo(im,n=160,r=30):
    im=im.resize((n,n),Image.LANCZOS).convert('RGBA');m=Image.new('L',(n*4,n*4));ImageDraw.Draw(m).rounded_rectangle((0,0,n*4-1,n*4-1),r*4,fill=255);im.putalpha(m.resize((n,n),Image.LANCZOS));return im
a,b=dado(L[12]),dado(L[19])
for n,im in {'x':a[0],'u':a[1],'R':a[2],'V':a[3],'s':a[4],'II':b[0],'I':b[2],'III':b[5]}.items(): tondo(im).save(O+f'd_{n}.webp',quality=90)
t=Image.open(L[9]).convert('RGB').crop((3,3,165,121)).resize((324,236),Image.LANCZOS).convert('RGBA')
m=Image.new('L',(1296,944));ImageDraw.Draw(m).rounded_rectangle((8,8,1287,935),170,fill=255);t.putalpha(m.resize((324,236),Image.LANCZOS));t.save(O+'credito.webp',quality=90)
e=Image.open(L[24]).convert('RGB').resize((178,160),Image.LANCZOS).convert('RGBA');m=Image.new('L',(712,640));ImageDraw.Draw(m).polygon([(178,12),(534,12),(700,320),(534,628),(178,628),(12,320)],fill=255)
d=ImageDraw.Draw(e);d.polygon([(45,4),(133,4),(174,80),(133,156),(45,156),(4,80)],outline=(150,200,255),width=6);e.putalpha(m.resize((178,160),Image.LANCZOS));e.save(O+'economia.webp',quality=90)
for v,i in ((6,7),(9,8)):
    t=Image.open(L[i]).convert('RGB');g=t.crop((0,0,90,323)).resize((500,704)).filter(ImageFilter.GaussianBlur(14)).convert('RGB')
    t=t.resize((476,308),Image.LANCZOS);g.paste(t,(12,198));ImageDraw.Draw(g).rounded_rectangle((6,6,493,697),26,outline=(140,190,240),width=8)
    m=Image.new('L',g.size);ImageDraw.Draw(m).rounded_rectangle((2,2,497,701),30,fill=255);g.putalpha(m);g.save(O+f'sei{v}.webp',quality=88)
