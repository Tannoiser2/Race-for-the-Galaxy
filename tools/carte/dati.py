#!/usr/bin/env python3
"""Costruisce assets/dati/carte.json dai dati pubblici delle carte (cards.txt), dai nomi italiani e dall'ordine delle immagini.
Uso: dati.py cards.txt unici.json uscita.json mappa_immagini.json"""
import json,re,sys,os
Q=os.path.dirname(os.path.abspath(__file__))
def leggi_cards(p):
    C=[];c=None
    for r in open(p,encoding='utf-8'):
        r=r.rstrip('\n')
        if r.startswith('#') or not r: continue
        k,v=r[0],r[2:]
        if k=='N': c=dict(en=v,e={},good='',f=[],p=[],v=[]);C.append(c)
        elif k=='T': a=v.split(':');c['t']='m' if a[0]=='1' else 's';c['c']=int(a[1]);c['pv']=int(a[2])
        elif k=='E':
            for x in v.split('@'):
                a,b=x.split(':');c['e'][a]=int(b)
        elif k=='G':c['good']=v
        elif k=='F':c['f']=[x.strip() for x in v.split('|')]
        elif k=='P':
            a=v.split(':');c['p'].append([int(a[0]),[x.strip() for x in a[1].split('|')],int(a[2]),int(a[3])])
        elif k=='V':
            a=v.split(':',2);c['v'].append([int(a[0]),a[1],a[2] if a[2]!='N/A' else ''])
    return C
def main():
    C=leggi_cards(sys.argv[1]); u=json.load(open(sys.argv[2]))
    nomi=dict(r.rstrip('\n').split('|') for r in open(Q+'/nomi_it.txt',encoding='utf-8'))
    PROMO={ # letti dalle carte
     'Gateway Station':(2,1,'NOVELTY',['PROMO','START','START_BLUE','WINDFALL'],[[4,['CONSUME_ANY','CONSUME_TWO','GET_VP','GET_3_CARD'],1,1]]),
     'Abandoned Mine Squatters':(2,0,'RARE',['PROMO','START','START_RED','MILITARY'],[[3,['EXTRA_MILITARY'],1,0],[5,['PRODUCE'],0,0]]),
     'Terraforming Colonists':(2,1,'',['PROMO','START','START_BLUE','TERRAFORMING'],[[3,['DRAW_AFTER'],1,0],[5,['DISCARD','WINDFALL_ANY'],1,0]]),
     'Galactic Trade Emissaries':(2,1,'',['PROMO','START','START_RED'],[[3,['PAY_MILITARY'],1,0],[4,['DRAW'],1,0]]),
     'Industrial Robots':(2,1,'',['PROMO','START','START_BLUE'],[[2,['DRAW_AFTER'],1,0],[5,['DRAW'],1,0]]),
     'Star Nomad Raiders':(2,1,'',['PROMO','START','START_RED','MILITARY'],[[3,['EXTRA_MILITARY'],1,0],[4,['TRADE_ANY'],2,0]])}
    visti={}
    for i,c in enumerate(C):
        n=c['en'];visti[n]=visti.get(n,0)+1
        c['key']=n+('#2' if visti[n]==2 else '')
        if n in PROMO:
            c['c'],c['pv'],c['good'],c['f'],c['p']=PROMO[n]
        c['it']=nomi[n]
        for w,f in (('Alien','ALIEN'),('Rebel','REBEL'),('Imperium','IMPERIUM'),('Uplift','UPLIFT'),('Terraforming','TERRAFORMING'),('Anti-Xeno','ANTI_XENO')):
            if re.search(r'\b'+w+r'\b',n) and f not in c['f']: print('aggiungo',f,'a',n); c['f'].append(f)
        c['id']=re.sub(r'[^a-z0-9]+','_',c['key'].lower()).strip('_')
    # immagini
    sez=None;ordi={}
    for r in open(Q+'/ordine.txt',encoding='utf-8'):
        r=r.strip()
        if not r or r[0]=='#':continue
        if r[0]=='[':sez=r[1:-1];ordi[sez]=[];continue
        ordi[sez]+=r.split(';')
    mappa={}
    perk={c['key']:c for c in C}
    for s,L in ordi.items():
        fs=[f for f,v in u.items() if v[0]==s]
        if len(fs)!=len(L): print('ATTENZIONE',s,len(fs),len(L))
        for f,k in zip(fs,L):
            if k not in perk: print('ignota',k);continue
            i=perk[k]['id']
            if i in mappa and s!='The Brink of War - Developments': continue
            mappa[i]=f
    for c in C:
        if c['id'] not in mappa: print('senza immagine',c['key'])
    json.dump(mappa,open(sys.argv[4],'w'),indent=0)
    out=[dict(id=c['id'],en=c['en'],n=c['it'],t=c['t'],c=c['c'],pv=c['pv'],g=c['good'],f=c['f'],p=c['p'],v=[[a,b,(re.sub(r'[^a-z0-9]+','_',x.lower()).strip('_') if x else '')] for a,b,x in c['v']],e=c['e']) for c in C]
    os.makedirs(os.path.dirname(sys.argv[3]),exist_ok=True)
    json.dump(out,open(sys.argv[3],'w',encoding='utf-8'),ensure_ascii=False,separators=(',',':'))
    print(len(out),'carte,',len(mappa),'immagini')
main()
