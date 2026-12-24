"""Testi italiani dei poteri e dei PV delle carte, con le icone tra graffe."""
GN={'NOVELTY':'Novità','RARE':'Elementi rari','GENE':'Geni','ALIEN':'Tecnologia aliena'}
GI={'NOVELTY':'N','RARE':'R','GENE':'G','ALIEN':'A'}
def _c(n): return '1 carta' if n==1 else f'{n} carte'
def mondi(g): return f'{{p{GI[g]}}}{{w{GI[g]}}}'
def tipo(k):
    for g in GI:
        if 'CONSUME_'+g in k or g in k or 'WINDFALL_'+g in k or 'TRADE_'+g in k: return g
def testo(p,carta=None):
    """Ritorna (fase, testo, speciale). fase: 'I','II','III','$','IV','V'"""
    f,k,v,t=p; K=set(k); s=set(k)
    has=lambda *a: all(x in s for x in a)
    F={1:'I',2:'II',3:'III',4:'IV',5:'V'}[f]
    if f==1:
        if 'PER_REBEL_MILITARY' in s: return F,f'Pesca 1 carta in più per ogni {{mr}} (mondo militare Ribelle) nel tuo tableau',1
        if 'DRAW' in s: return F,f'Pesca {_c(v)} in più tra cui scegliere',0
        if 'KEEP' in s: return F,f'Tieni {_c(v)} in più',0
        if 'DISCARD_ANY' in s: return F,'Unisci le carte pescate alla tua mano prima di scartare',1
        if 'DISCARD_PRESTIGE' in s: return F,"All'inizio della fase puoi scartare 1 carta dalla mano per ottenere 1 {pre}",1
        if 'ORB_MOVEMENT' in s: return F,'+2 al movimento {orb} (solo gioco della Sfera)',1
    if f==2:
        if 'CONSUME_RARE' in s: return F,'Puoi scartare un {R} per pagare 2 in meno uno {s}',1
        if 'DISCARD_REDUCE' in s: return F,'Puoi scartare questa carta dal tableau per pagare 3 in meno uno {s}',1
        if 'DRAW' in s: return F,f'Pesca {_c(v)} all\'inizio della fase',0
        if 'DRAW_AFTER' in s: return F,f'Pesca {_c(v)} dopo aver giocato uno {{s}} (non questo)',1
        if 'EXPLORE' in s: return F,f"All'inizio della fase pesca {_c(v)}, poi scarta 1 carta dalla mano",1
        if 'PRESTIGE' in s: return F,'Ottieni 1 {pre} dopo aver giocato uno {s} (non questo)',1
        if 'PRESTIGE_REBEL' in s: return F,'Ottieni 1 {pre} dopo aver giocato uno {sr} (sviluppo Ribelle)',1
        if 'PRESTIGE_SIX' in s: return F,'Ottieni 1 {pre} dopo aver giocato uno {s6} (sviluppo da 6)',1
        if 'REDUCE' in s: return F,f'Paghi {v} in meno ogni {{s}} (non questo)',1
        if 'SAVE_COST' in s: return F,'Metti 1 carta del pagamento di uno {s} sotto {qui}',1
    if f==3:
        g=tipo(k)
        if 'AUTO_PRODUCE' in s: return F,'Metti un bene su ogni {pq} (mondo di produzione) quando lo colonizzi',1
        if 'XENO_DEFENSE' in s:
            if 'DISCARD_HAND' in s and carta!='anti_xeno_militia': return F,f"Puoi scartare 1 carta dalla mano per +{v} alla difesa contro un'invasione Xeno in questo round",1
            if 'DISCARD_HAND' in s: return F,f"Puoi scartare questa carta dal tableau per +{v} alla difesa contro un'invasione Xeno",1
            if 'CONSUME_ANY' in s: return F,f"Puoi scartare un bene per +{v} alla difesa contro un'invasione Xeno in questo round",1
            if g: return F,f"Puoi scartare un {{{GI[g]}}} per +{v} alla difesa contro un'invasione Xeno in questo round",1
            return F,f"+{v} alla difesa contro le invasioni Xeno",0
        if has('CONSUME_PRESTIGE','EXTRA_MILITARY'): return F,f'Puoi spendere 1 {{pre}} per +{v} Militare in questa fase',1
        if 'EXTRA_MILITARY' in s and any(x.startswith('CONSUME_') for x in s):
            return F,f'Puoi scartare un {{{GI[g]}}} per +{v} Militare '+('contro {mx} (mondi militari Xeno) ' if 'XENO' in s else '')+'in questa fase',1
        if has('CONSUME_GENE','REDUCE'): return F,f'Puoi scartare un {{G}} per pagare {v} in meno un {{m}}',1
        if 'CONQUER_SETTLE' in s:
            if v: return F,f'Puoi scartare questa carta dal tableau per trattare un {{m}} come {{mm}} con difesa ridotta di {v} (non si combina con {{to}} o {{pm}})',1
            return F,'Puoi scartare questa carta dal tableau per trattare un {m} come {mm} e ottenere 2 {pre} (si combina con {to}, non con {pm})',1
        if has('DISCARD','EXTRA_MILITARY'): return F,f'Puoi scartare questa carta dal tableau per +{v} Militare in questa fase',1
        if 'PLACE_MILITARY' in s: return F,'Dopo aver colonizzato un mondo, puoi scartare questa carta dal tableau per conquistare un altro {mm} (non si combina con {to} o {pm})',1
        if 'PLACE_ZERO' in s: return F,'Oltre alla normale azione, puoi scartare questa carta dal tableau per colonizzare un {m} a costo 0 (non {pA}{wA})',1
        if 'REDUCE_ZERO' in s: return F,'Puoi scartare questa carta dal tableau per colonizzare un {m} a costo 0 (non {pA}{wA})',1
        if has('DISCARD','TAKEOVER_IMPERIUM'): return F,'Puoi scartare questa carta dal tableau per tentare {ti} contro un {mm} di chi ha carte IMPERO, con +2 Militare per ogni {mr} nel tuo tableau',1
        if has('DISCARD','TAKEOVER_MILITARY'): return F,'Puoi scartare questa carta dal tableau per tentare {to} contro un {mm} di chi ha almeno +1 Militare',1
        if 'DRAW_AFTER' in s: return F,f'Pesca {_c(v)} dopo aver colonizzato {{m}}{{mm}}',1
        if 'EXPLORE_AFTER' in s: return F,f'Pesca {_c(v)} dopo aver colonizzato {{m}}{{mm}} (non questo), poi scarta 1 carta dalla mano',1
        if 'MILITARY_HAND' in s: return F,(f'Puoi scartare fino a {v} carte dalla mano per +1 Militare ciascuna in questa fase' if v>1 else 'Puoi scartare 1 carta dalla mano per +1 Militare in questa fase'),1
        if 'EXTRA_MILITARY' in s:
            sg=f'+{v}' if v>=0 else str(v)
            if 'AGAINST_REBEL' in s: return F,f'{sg} Militare (aggiuntivo) contro {{mr}} (mondi militari Ribelli)',1
            if 'PER_PEACEFUL' in s: return F,f'{sg} Militare contro {{mx}} (mondi militari Xeno) per ogni {{m}} nel tuo tableau',1
            if 'XENO' in s: return F,f'{sg} Militare contro {{mx}} (mondi militari Xeno)',0
            if 'IF_IMPERIUM' in s: return F,f'{sg} Militare se hai una carta IMPERO nel tuo tableau',1
            if 'PER_CHROMO' in s: return F,f'{sg} Militare per ogni mondo {{chr}} nel tuo tableau',1
            if 'PER_IMPERIUM' in s: return F,f'{sg} Militare per ogni carta IMPERO nel tuo tableau',1
            if 'PER_REBEL_MILITARY' in s: return F,f'{sg} Militare per ogni {{mr}} (mondo militare Ribelle) nel tuo tableau',1
            if 'PER_MILITARY' in s: return F,f'{sg} Militare per ogni {{mm}} (mondo militare) nel tuo tableau',1
            if g: return F,f'{sg} Militare contro {mondi(g)}',1
            return F,(f'{sg} al tuo Militare totale' if v<0 else f'{sg} Militare'),1 if v<0 else 0
        if 'FLIP_ZERO' in s: return F,'Come azione puoi girare la prima carta del mazzo: se è un {m} lo colonizzi a costo 0, altrimenti la tieni in mano (non si combina con {pm})',1
        if 'PAY_DISCOUNT' in s: return F,'Paghi 2 in meno quando usi un potere {pm}',1
        if 'PAY_MILITARY' in s:
            d=f'pagando {v} in meno (con gli sconti)' if v else 'a costo pieno (con gli sconti)'
            if 'AGAINST_REBEL' in s: return F,f'Puoi colonizzare un {{mr}} (mondo militare Ribelle) come {{m}} {d}',1
            if 'AGAINST_CHROMO' in s: return F,f'Puoi colonizzare un {{mm}} con {{chr}} come {{m}} {d}',1
            if 'ALIEN' in s: return F,f'Puoi colonizzare un {{pA}}{{wA}} militare come {{m}} {d}',1
            return F,f'Puoi colonizzare un {{mm}} come {{m}} {d}, ma non {{pA}}{{wA}}',1
        if 'PAY_PRESTIGE' in s: return F,'Ottieni 1 {pre} quando usi un potere {pm}',1
        if 'PLACE_LEFTOVER' in s: return F,'Dopo aver conquistato un {mm} puoi conquistarne un secondo con il solo Militare avanzato (non si combina con {pm})',1
        if 'PLACE_TWO' in s: return F,'Puoi colonizzare un secondo {m}{mm} (senza i poteri del primo e senza un secondo bonus di Colonizzazione)',1
        if 'PRESTIGE_REBEL' in s: return F,'Ottieni 1 {pre} dopo aver conquistato un {mr} (mondo militare Ribelle), non questo',1
        if 'PREVENT_TAKEOVER' in s: return F,'Puoi spendere 1 {pre} per annullare un tentativo di {to} contro qualsiasi giocatore',1
        if 'PRODUCE_PRESTIGE' in s: return F,'Ottieni 1 {pre} dopo aver colonizzato un {pq} (mondo di produzione)',1
        if 'REDUCE' in s:
            if g: return F,f'Paghi {v} in meno per {mondi(g)}',1
            return F,f'Paghi {v} in meno ogni {{m}}',0
        if 'SAVE_COST' in s: return F,'Metti 1 carta del pagamento di un {m} sotto {qui}',1
        if 'TAKEOVER_DEFENSE' in s: return F,'Contro {to}: +2 alla difesa per ogni {mr} e +1 per ogni altro {mm} nel tuo tableau',1
        if 'TAKEOVER_IMPERIUM' in s: return F,'Puoi tentare {ti} contro un {mm} di chi ha carte IMPERO, con +2 Militare per ogni {mr} nel tuo tableau',1
        if 'DESTROY' in s: return F,'Puoi tentare {to} contro un {mm} di chi ha almeno +1 Militare: se riesce, lo distruggi e ottieni 2 {pre}',1
        if 'TAKEOVER_PRESTIGE' in s: return F,'Puoi spendere 1 {pre} per tentare {tp} contro un {mm} di chiunque: se riesce, ottieni 2 {pre}',1
        if 'TAKEOVER_REBEL' in s: return F,'Puoi tentare {to} contro un {mr} (mondo militare Ribelle)',1
        if 'UPGRADE_WORLD' in s: return F,"Puoi sostituire gratis un {m} con uno dello stesso tipo che costa da 0 a 3 in più e ottenere 1 {pre} (oltre alla normale azione, senza altri poteri)",1
    if f==4:
        g=tipo(k)
        if 'NO_TRADE' in s: return '$','Non puoi vendere il bene di {qui} (questo mondo)',1
        if 'TRADE_BONUS_CHROMO' in s: return '$','Pesca 1 carta in più per ogni mondo {chr} nel tuo tableau quando vendi un {G}',1
        if 'TRADE_ACTION' in s:
            if 'TRADE_NO_BONUS' in s: return F,'Scarta 1 bene per pescare carte pari al suo prezzo di Commercio, senza i poteri {$}',1
            return F,'Scarta 1 bene per pescare carte pari al suo prezzo di Commercio, più i poteri {$}',1
        if 'TRADE_ANY' in s: return '$',f'Pesca {_c(v)} in più quando vendi un bene',0
        if 'TRADE_THIS' in s: return '$',f'Pesca {_c(v)} in più quando vendi il bene di {{qui}} (questo mondo)',1
        for x in s:
            if x.startswith('TRADE_'): return '$',f'Pesca {_c(v)} in più quando vendi un {{{GI[g]}}}',0
        if 'ANTE_CARD' in s: return F,'Puoi puntare una carta con costo o difesa da 1 a 6 e girarne altrettante dal mazzo: se una vale di più, tieni la puntata e una girata; altrimenti perdi la puntata',1
        if 'DRAW_LUCKY' in s: return F,'Scegli da 1 a 7 e gira una carta: se il costo o la difesa coincide, la tieni',1
        if s=={'DRAW'}: return F,f'Pesca {_c(v)}',0
        if s=={'VP'}: return F,f'Ottieni {{{v}}}',0
        pr=[]
        if 'GET_PRESTIGE' in s: pr.append(f'{v} {{pre}}' )
        if 'GET_VP' in s: pr.append(f'{{{v if "GET_PRESTIGE" not in s else 1}}}')
        for n,x in ((1,'GET_CARD'),(2,'GET_2_CARD'),(3,'GET_3_CARD')):
            if x in s: pr.append(_c(n))
        ot=' e '.join([', '.join(pr[:-1]),pr[-1]]) if len(pr)>1 else pr[0]
        if 'DISCARD_HAND' in s:
            if 'CONSUME_TWO' in s: return F,f'Puoi scartare 2 carte dalla mano per ottenere {ot}',1
            if s=={'DISCARD_HAND','GET_CARD'}: return F,'Puoi scartare 1 carta dalla mano per pescarne 1',1
            return F,(f'Puoi scartare fino a {t} carte dalla mano per {ot} ciascuna (PV mai raddoppiati)' if t>1 else f'Puoi scartare 1 carta dalla mano per {ot} (PV mai raddoppiato)'),1
        if 'CONSUME_PRESTIGE' in s: return F,f'Puoi spendere 1 {{pre}} per {"pescare" if "GET_3_CARD" in s else "ottenere"} {ot}',1
        if 'CONSUME_3_DIFF' in s: return F,f'Scarta 3 beni di tipo diverso per {ot}',1
        if 'CONSUME_N_DIFF' in s: return F,f'Scarta fino a 4 beni di tipo diverso per {ot} ciascuno',1
        if 'CONSUME_ALL' in s: return F,'Scarta tutti i beni rimasti per ottenere altrettanti PV meno 1',1
        if 'CONSUME_THIS' in s: return F,f'Scarta il bene di {{qui}} (questo mondo) per {ot}',1
        gg=[GI[x] for x in GI if 'CONSUME_'+x in s]
        if 'CONSUME_TWO' in s:
            if len(gg)==2: return F,f'Scarta un {{{gg[0]}}} e un {{{gg[1]}}} per {ot}',1
            if gg and 'CONSUME_ANY' in s: return F,f'Scarta un {{{gg[0]}}} e un altro bene per {ot}',1
            if gg: return F,f'Scarta 2 {{{gg[0]}}} per {ot}',0
            return F,f'Scarta 2 beni per {ot}',0
        b=f'{{{gg[0]}}}' if gg else ''
        if t>1: return F,f'Scarta fino a {t} {b or "beni"} per {ot} ciascuno',1
        return F,f'Scarta un {b or "bene"} per {ot}',0
    if f==5:
        g=tipo(k)
        if has('DISCARD','PRODUCE'): return F,'Puoi scartare 1 carta dalla mano per produrre su questo mondo',1
        if 'PRODUCE' in s: return F,'Produce un bene',0
        if any(x.startswith('WINDFALL_') for x in s):
            i='{wq}' if 'WINDFALL_ANY' in s else f'{{w{GI[g]}}}'
            if 'DISCARD' in s: return F,f'Puoi scartare 1 carta dalla mano per produrre un bene su un {i}',1
            if 'NOT_THIS' in s: return F,f'Produci un bene su un altro {i}',1
            return F,f'Produci un bene su un {i}',1
        if s=={'DRAW'}: return F,f'Pesca {_c(v)}',0
        T={'DRAW_IF':f'Pesca {_c(v)} se hai prodotto su {{qui}} (questo mondo)','DRAW_5_DEV':'Pesca 1 carta per ogni sviluppo di costo 5 o più nel tuo tableau',
         'DRAW_CHROMO':f'Pesca {_c(v)} per ogni mondo {{chr}} nel tuo tableau','DRAW_DIFFERENT':'Pesca 1 carta per ogni tipo di bene prodotto in questa fase',
         'DRAW_EACH_ALIEN':'Pesca 1 carta per ogni {A} che hai prodotto','DRAW_EACH_NOVELTY':'Pesca 1 carta per ogni {N} che hai prodotto','DRAW_EACH_RARE':'Pesca 1 carta per ogni {R} che hai prodotto',
         'DRAW_EVERY_TWO':'Pesca 1 carta ogni 2 beni che hai prodotto','DRAW_IMPERIUM':'Pesca 1 carta per ogni carta IMPERO nel tuo tableau','DRAW_MILITARY':'Pesca 1 carta per ogni {mm} (mondo militare) nel tuo tableau',
         'DRAW_MOST_NOVELTY':f'Pesca {_c(v)} se hai prodotto più {{N}} di chiunque altro','DRAW_MOST_RARE':f'Pesca {_c(v)} se hai prodotto più {{R}} di chiunque altro','DRAW_MOST_PRODUCED':f'Pesca {_c(v)} se hai prodotto più beni di chiunque altro',
         'DRAW_REBEL':'Pesca 1 carta per ogni mondo Ribelle nel tuo tableau','DRAW_REBEL_MILITARY':'Pesca 1 carta per ogni {mr} (mondo militare Ribelle) nel tuo tableau','DRAW_TWO_MILITARY':'Pesca 1 carta ogni 2 {mm} nel tuo tableau',
         'DRAW_WORLD_GENE':'Pesca 1 carta per ogni {pG}{wG} nel tuo tableau','DRAW_WORLD_RARE':'Pesca 1 carta per ogni {pR}{wR} nel tuo tableau','DRAW_XENO_MILITARY':'Pesca 1 carta per ogni {mx} (mondo militare Xeno) nel tuo tableau',
         'PRESTIGE_IF':'Se produce, ottieni 1 {pre}','PRESTIGE_MOST_CHROMO':'Ottieni 1 {pre} se hai più mondi {chr} di chiunque altro','REPAIR':'Ripara 1 mondo danneggiato (solo Invasione Xeno)',
         'SHIFT_RARE':"All'inizio della fase sposta qui tutti i {R} del tuo tableau: questo mondo può averne quanti ne vuoi",'TAKE_SAVED':'Prendi in mano tutte le carte sotto {qui}'}
        for x in s:
            if x in T: return F,T[x],0 if x=='PRESTIGE_IF' else 1
    raise Exception(str(p))
BAND={'START_SAVE':('',"Prima della prima azione metti 1 carta della mano sotto {qui}"),'STARTHAND_3':('',"Come mondo iniziale: parti con 3 carte, non 4"),
 'DISCARD_TO_12':('FINE ROUND','Limite di mano 12 carte invece di 10'),'TAKE_DISCARDS':('FINE ROUND','Dopo aver scartato, prendi in mano le carte scartate dagli altri per il limite di mano'),
 'GAME_END_14':('FINE PARTITA','Fai scattare la fine con 14 carte nel tableau, non 12'),'SELECT_LAST':('INIZIO ROUND',"Scegli l'azione dopo aver visto quelle degli altri"),
 'DISCARD_PRODUCE':('','Quando lo giochi puoi scartare 1 carta per metterci sopra un bene'),'NO_PRODUCE':('',''),'EXTRA_SURVEY':('','Seconda squadra di esplorazione (solo gioco della Sfera)')}
VT={'ALIEN_FLAG':'Carta ALIENA','ALIEN_SCIENCE':'Gettone Scienza aliena','ALIEN_TECHNOLOGY':'Gettone Tecnologia aliena','ALIEN_UPLIFT':'Gettone Elevazione aliena',
 'ALIEN_PRODUCTION':'Mondo di produzione Tecnologia aliena','ALIEN_WINDFALL':'Mondo con bonus Tecnologia aliena','ANTI_XENO_DEVEL':'Sviluppo ANTI-XENO','ANTI_XENO_FLAG':'Carta ANTI-XENO','ANTI_XENO_WORLD':'Mondo ANTI-XENO',
 'CHROMO_FLAG':'Mondo Elevato con cromosoma','DEVEL':'Sviluppo','DEVEL_CONSUME':'Sviluppo con un potere di Consumo','DEVEL_EXPLORE':'Sviluppo con un potere di Esplorazione','DEVEL_TRADE':'Sviluppo con un potere di Commercio',
 'GENE_PRODUCTION':'Mondo di produzione Geni','GENE_WINDFALL':'Mondo con bonus Geni','IMPERIUM_FLAG':'Carta IMPERO','MILITARY':'Mondo militare','NEGATIVE_MILITARY':'Militare totale negativo, contato come PV positivi',
 'NONMILITARY_TRADE':'Mondo non militare con un potere di Commercio','NONMILITARY_WORLD':'Mondo non militare','NOVELTY_PRODUCTION':'Mondo di produzione Novità','NOVELTY_WINDFALL':'Mondo con bonus Novità',
 'PRESTIGE':'Prestigio (aggiuntivo)','RARE_PRODUCTION':'Mondo di produzione Elementi rari','RARE_WINDFALL':'Mondo con bonus Elementi rari','REBEL_FLAG':'Carta RIBELLE','REBEL_MILITARY':'Mondo militare Ribelle',
 'SIX_DEVEL':'Sviluppo da 6','TERRAFORMING_FLAG':'Carta TERRAFORMAZIONE','THREE_VP':'Ogni 3 PV in gettoni, per difetto','TOTAL_MILITARY':'Militare totale (conta il negativo, non quello specializzato)',
 'UPLIFT_FLAG':'Carta ELEVAZIONE','WORLD':'Mondo','WORLD_CONSUME':'Mondo con un potere di Consumo','WORLD_EXPLORE':'Mondo con un potere di Esplorazione','WORLD_TRADE':'Mondo con un potere di Commercio','XENO_MILITARY':'Mondo militare Xeno'}
VI={'ALIEN_PRODUCTION':'pA','ALIEN_WINDFALL':'wA','GENE_PRODUCTION':'pG','GENE_WINDFALL':'wG','NOVELTY_PRODUCTION':'pN','NOVELTY_WINDFALL':'wN','RARE_PRODUCTION':'pR','RARE_WINDFALL':'wR',
 'DEVEL':'s','DEVEL_CONSUME':'s','DEVEL_EXPLORE':'s','DEVEL_TRADE':'s','ANTI_XENO_DEVEL':'s','SIX_DEVEL':'s6','MILITARY':'mm','NONMILITARY_WORLD':'m','NONMILITARY_TRADE':'m','WORLD':'mq','WORLD_CONSUME':'mq','WORLD_EXPLORE':'mq','WORLD_TRADE':'mq','ANTI_XENO_WORLD':'mq',
 'REBEL_MILITARY':'mr','XENO_MILITARY':'mx','PRESTIGE':'pre','CHROMO_FLAG':'chr'}
if __name__=='__main__':
    import json,os
    P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/dati/carte.json')
    C=json.load(open(P,encoding='utf-8'))
    for c in C:
        c['tx']=[[a,b,s] for a,b,s in (testo(p,c['id']) for p in c['p'])]
        if c['id']=='alien_oort_cloud_refinery': c['tx'].append(['OGNI FASE','Scegli il tipo di questo mondo; a fine partita vale una sola volta',1])
        for f in c['f']:
            if f in BAND and BAND[f][1]: c['tx'].append([BAND[f][0],BAND[f][1],1])
    json.dump(C,open(P,'w',encoding='utf-8'),ensure_ascii=False,separators=(',',':'))
    print('testi per',len(C),'carte')
