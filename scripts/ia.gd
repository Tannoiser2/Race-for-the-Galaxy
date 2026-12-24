class_name IA
extends RefCounted
## Il giocatore artificiale: usa le stesse decisioni di un giocatore vero.
## Le scelte minute seguono criteri di valore; per l'azione del round prova ogni possibilità su copie della
## partita (carte coperte rimescolate, avversari previsti con gli stessi criteri) e tiene la migliore.

# pesi per round dei poteri, in punti vittoria
static var W := {
	"carta": .58, "mano_max": 9, "prod": .40, "cons_pv": .34, "cons_carta": .15, "esp_pesca": .07, "esp_tieni": .28, "svil_rid": .30, "col_rid": .24, "mil": .22, "mil_spec": .10,
	"comm": .10, "pesca": .26, "pesca_dopo": .28, "bonus_v": .28, "bene": .32, "wf": .50, "tk": .15, "pre": 1.15, "scarta": .16, "altro": .20, "tempo": .55, "avv": .35,
}

const PROVE := {1: 1, 2: 8, 3: 32}
const PRIORE := {2: 1.2, 3: 1.2}                    # quanto conta la stima veloce accanto alle simulazioni (non con due azioni insieme)
const CASO := {1: 2.0, 2: .3, 3: .3}        # quanto è distratta la scelta veloce dell'azione
const MANO := .7                            # nelle simulazioni le carte in mano contano un po' meno

static func scegli(m: Motore, i: int) -> Array:
	var d: Dictionary = m.S.g[i].pend
	var r: Array = simula(m, i) if pensa(m, i, d) else decidi(m, i, d)
	if not m.valida(i, r):
		r = ripiego(m, i, d)
	return r
static func ripiego(m: Motore, i: int, d: Dictionary) -> Array:
	for z in 60:
		var a := range(d.opz.size())
		a.shuffle()
		var r: Array = a.slice(0, d.min if z < 30 else randi_range(d.min, d.max))
		if m.valida(i, r):
			return r
	return range(d.min)

# ---------------------------------------------------------------- valori
static func rimasti(m: Motore) -> float:
	## round che ci si aspetta ancora di giocare dopo questo
	var mx := 0
	for g in m.S.g:
		mx = maxi(mx, g.tab.size())
	var per_carte := (12.0 - mx) / 1.25
	var spesi: float = float(m.S.pv0 - m.S.pv) / maxf(1.0, m.S.round)
	var per_pv := float(m.S.pv) / maxf(2.0, spesi * 1.6)
	return clampf(minf(per_carte, per_pv), 0.0, 9.0)
static func motore_carta(m: Motore, i: int, x: Dictionary) -> float:
	## come motore_carta1, ricordando i conti già fatti finché il tableau non cambia
	var g: Dictionary = m.S.g[i]
	var k: int = hash([g.tab, g.danni, g.oort])
	var q: Variant = m.memo.get(i)
	if q == null or q[0] != k:
		q = [k, {}]
		m.memo[i] = q
	var r: Variant = q[1].get(x.i)
	if r == null:
		r = motore_carta1(m, i, x)
		q[1][x.i] = r
	return r
static func motore_carta1(m: Motore, i: int, x: Dictionary) -> float:
	## quanto rende per round una carta, vista la mia situazione
	var v := 0.0
	var L := m.attive(i)
	var nprod := 0
	var ncons := 0.0
	var tipi := {}
	for u in L:
		var y := m.c(u)
		if y.prod or y.wf:
			nprod += 1 if y.prod else 0
			var t := m.tipo_mondo(i, u)
			tipi[t] = int(tipi.get(t, 0)) + 1
		for p in y.P[4]:
			if p.k.keys().any(func(w): return w.begins_with("CONSUME_")) and not p.k.has("CONSUME_PRESTIGE") and not p.k.has("DISCARD_HAND"):
				ncons += maxi(1, p.n) * (2 if p.k.has("CONSUME_TWO") else 1)
	if x.prod:
		v += W.prod * (1.0 if ncons > nprod else .72) + .05 * Motore.PREZZO.get(x.g, 3)
	for p in x.P[1]:
		if p.k.has("DRAW"):
			v += W.esp_pesca * p.v
		elif p.k.has("KEEP"):
			v += W.esp_tieni
		else:
			v += .08
	for p in x.P[2]:
		if p.k.has("REDUCE"):
			v += W.svil_rid * p.v
		elif p.k.has("DRAW") or p.k.has("DRAW_AFTER"):
			v += W.pesca_dopo * p.v
		else:
			v += W.altro
	for p in x.P[3]:
		var k: Dictionary = p.k
		if k.has("EXTRA_MILITARY"):
			if k.size() == 1:
				v += W.mil * p.v
			elif k.has("DISCARD") or k.has("CONSUME_RARE") or k.has("CONSUME_ALIEN") or k.has("CONSUME_PRESTIGE") or k.has("CONSUME_NOVELTY"):
				v += .08 * p.v
			elif k.has("PER_CHROMO"):
				v += W.mil * m.quanti(L + [], "c")
			elif k.has("PER_MILITARY"):
				v += W.mil * m.quanti(L, "m")
			elif k.has("XENO"):
				v += (W.mil * p.v) if m.S.cfg.invasione else .05 * p.v
			else:
				v += W.mil_spec * p.v
		elif k.has("REDUCE"):
			v += (W.col_rid if k.size() == 1 else W.mil_spec) * p.v
		elif k.has("DRAW_AFTER"):
			v += W.pesca_dopo * p.v
		elif k.has("PAY_MILITARY"):
			v += .28
		elif k.has("PLACE_TWO"):
			v += .45
		elif k.has("XENO_DEFENSE"):
			v += .2 * p.v if m.S.cfg.invasione else 0.0
		elif k.has("MILITARY_HAND"):
			v += .11 * p.v
		elif k.keys()[0].begins_with("TAKEOVER"):
			v += W.tk if m.S.cfg.conquiste else 0.0
		else:
			v += W.altro
	for p in x.P[4]:
		var k: Dictionary = p.k
		if k.keys()[0].begins_with("TRADE_") and not k.has("TRADE_ACTION"):
			v += W.comm * p.v
			continue
		var pv := 0.0
		if k.has("GET_VP") or k.has("VP"):
			pv += W.cons_pv * p.v
		if k.has("GET_PRESTIGE"):
			pv += W.cons_pv * p.v * 1.3
		if k.has("GET_CARD") or k.has("DRAW"):
			pv += W.cons_carta
		if k.has("GET_2_CARD"):
			pv += W.cons_carta * 2
		if k.has("GET_3_CARD"):
			pv += W.cons_carta * 3
		if k.has("DISCARD_HAND"):
			v += W.scarta * p.n
			continue
		if k.has("VP") or k.has("DRAW"):
			v += pv
			continue
		var adatti := nprod
		for t in Motore.TIPI:
			if k.has("CONSUME_" + t):
				adatti = int(tipi.get(t, 0))
				if x.g == t:
					adatti += 1
		if x.prod:
			adatti += 1
		var volte := mini(maxi(1, p.n), maxi(0, adatti))
		if k.has("CONSUME_TWO"):
			volte = 1 if adatti >= 2 else 0
		v += pv * volte * (1.0 if ncons <= nprod else .6) + .06
	for p in x.P[5]:
		var k: Dictionary = p.k
		var w: String = k.keys()[0]
		if w == "PRODUCE":
			continue
		if w.begins_with("WINDFALL") or k.has("DISCARD"):
			var ok := false
			for u in L:
				if m.c(u).wf and (k.has("WINDFALL_ANY") or k.has("WINDFALL_" + m.tipo_mondo(i, u))):
					ok = true
			v += W.bonus_v if ok else W.bonus_v * .45
		elif k.has("DRAW"):
			v += W.pesca * p.v * .8
		elif w.begins_with("DRAW_"):
			var q := 1.0
			match w:
				"DRAW_MILITARY", "DRAW_REBEL_MILITARY": q = m.quanti(L, "m")
				"DRAW_WORLD_GENE": q = int(tipi.get("GENE", 0)) + (1 if x.g == "GENE" else 0)
				"DRAW_WORLD_RARE": q = int(tipi.get("RARE", 0)) + (1 if x.g == "RARE" else 0)
				"DRAW_EACH_NOVELTY": q = int(tipi.get("NOVELTY", 0))
				"DRAW_EACH_RARE": q = int(tipi.get("RARE", 0))
				"DRAW_EACH_ALIEN": q = int(tipi.get("ALIEN", 0))
				"DRAW_DIFFERENT": q = tipi.size()
				"DRAW_CHROMO": q = 2.0 * m.quanti(L, "c")
				"DRAW_IMPERIUM": q = m.quanti(L, "i") + 1
			v += W.pesca * .75 * q
		else:
			v += W.altro
	return v
static func valore_posa(m: Motore, i: int, idx: int, rem: float) -> float:
	## punti che mi aspetto dal giocare questa carta adesso
	var x: Dictionary = Motore.C[idx]
	var v: float = x.pv
	# sviluppi da 6: quello che varrebbero subito, più un po' di futuro; e quanto aggiunge ai 6 che ho già
	if not x.v.is_empty():
		v += pv_variabili(m, i, x) + rem * .30
	for u in m.attive(i):
		var y := m.c(u)
		if not y.v.is_empty() and u != -1:
			var b := 0
			for w in y.v:
				if int(w[0]) > b and vale_idx(m, i, x, w):
					b = int(w[0])
			v += b
	if x.wf:
		v += W.wf + .10 * Motore.PREZZO.get(x.g, 3)
	if x.F.has("PRESTIGE") and m.livello() == 3:
		v += W.pre * 1.2
	v += motore_carta(m, i, x) * rem
	if m.S.cfg.obiettivi:
		v += obiettivo(m, i, x)
	return v
static func vale_idx(m: Motore, i: int, x: Dictionary, w: Array) -> bool:
	if x.g == "ANY":
		return w[1] in ["WORLD", "ALIEN_FLAG", "NONMILITARY_WORLD"]
	if x.g != "" and x.t == "m":
		if w[1] == x.g + "_PRODUCTION":
			return x.prod
		if w[1] == x.g + "_WINDFALL":
			return x.wf
		if w[1].ends_with("_PRODUCTION") or w[1].ends_with("_WINDFALL"):
			return false
	elif w[1].ends_with("_PRODUCTION") or w[1].ends_with("_WINDFALL"):
		return false
	return m.vale(i, 0, x, w) if x.t != "m" or x.g == "" else m.vale(i, 0, x, w)
static func pv_variabili(m: Motore, i: int, x: Dictionary) -> float:
	var L := m.attive(i)
	var n := 0.0
	for w in x.v:
		match w[1]:
			"THREE_VP": n += int(m.S.g[i].pv) / 3 + 1
			"TOTAL_MILITARY": n += m.militare(L) + 2
			"NEGATIVE_MILITARY": n += maxi(0, -m.militare(L)) + 1
			"PRESTIGE": n += m.S.g[i].pre + 1
			"KIND_GOOD":
				var t := {}
				for y in L:
					if m.c(y).g != "":
						t[m.tipo_mondo(i, y)] = true
				n += [0, 1, 3, 6, 10][mini(4, t.size())]
	for y in L:
		var b := 0
		for w in x.v:
			if int(w[0]) > b and m.vale(i, y, m.c(y), w):
				b = int(w[0])
		n += b
	var me := 0
	for w in x.v:
		if vale_idx(m, i, x, w):
			me = maxi(me, int(w[0]))
	return n + me
static func obiettivo(m: Motore, i: int, x: Dictionary) -> float:
	var v := 0.0
	for k in m.S.ob:
		var o: Dictionary = m.S.ob[k]
		if o.pr and not o.di.is_empty():
			continue
		match k:
			"status": v += 2.5 if x.t == "s" and x.c == 6 and not x.v.is_empty() else 0.0
			"scoperte": v += .7 if x.F.has("ALIEN") else 0.0
			"elevazione": v += .7 if x.F.has("UPLIFT") else 0.0
			"espansione": v += .3
			"diversita": v += .5 if x.g != "" and not m.attive(i).any(func(u): return m.tipo_mondo(i, u) == x.g) else 0.0
			"influenza": v += .5 if x.F.has("IMPERIUM") or (x.mil and x.t == "m") else 0.0
			"industria": v += .7 if x.g in ["NOVELTY", "RARE"] else 0.0
			"infrastrutture": v += .5 if x.t == "s" else 0.0
			"produzione": v += .6 if x.prod else 0.0
			"propaganda": v += .8 if x.mil and x.F.has("REBEL") else 0.0
			"ricerca": v += .5 if not x.P[1].is_empty() else 0.0
			"prosperita": v += .5 if not x.P[4].is_empty() else 0.0
			"militare":
				for p in x.P[3]:
					if p.k.has("EXTRA_MILITARY") and p.k.size() == 1:
						v += .4 * p.v
	return v
static func raggiungibile(m: Motore, i: int, idx: int) -> float:
	## probabilità di riuscire a giocare la carta (0-1) e quanto manca
	var g: Dictionary = m.S.g[i]
	var x: Dictionary = Motore.C[idx]
	var L := m.attive(i)
	if x.t == "s":
		for u in L:
			if m.S.t[u] == idx:
				return 0.0
		var co: int = x.c - m.somma(L, 2, "REDUCE")
		return clampf(1.0 - .09 * maxi(0, co - g.mano.size() + 1), .15, 1.0)
	if x.mil:
		var f := m.militare_contro(L, idx)
		if f >= x.c:
			return 1.25
		if not x.F.has("XENO") and not m.poteri(L, 3, "PAY_MILITARY").is_empty() and not x.alieno:
			return .8
		return clampf(.75 - .17 * (x.c - f), .04, .75)
	return clampf(1.0 - .08 * maxi(0, x.c - g.mano.size() + 1), .2, 1.0)
static func tieni(m: Motore, i: int, u: int, rem: float) -> float:
	## valore di tenere la carta in mano (non come moneta)
	var idx: int = m.S.t[u]
	var x: Dictionary = Motore.C[idx]
	var doppia := 0
	for h in m.S.g[i].mano:
		if h != u and m.S.t[h] == idx and h > u:
			doppia = 1
	var costo: float = (x.c * .42) if not (x.t == "m" and x.mil) else 0.0
	var v := valore_posa(m, i, idx, rem * .85) - costo
	if rem < .8 and raggiungibile(m, i, idx) < 1.0:
		return .1
	return maxf(.05, v) * raggiungibile(m, i, idx) * (.25 if doppia and x.t == "s" else 1.0)
static func peggiori(m: Motore, i: int, d: Dictionary, n: int) -> Array:
	var rem := rimasti(m)
	var r := []
	for k in d.opz.size():
		r.append([tieni(m, i, d.opz[k].id, rem), k])
	r.sort_custom(func(a, b): return a[0] < b[0])
	return r.slice(0, n).map(func(a): return a[1])

static func valuta(m: Motore, i: int) -> float:
	## quanto vale la posizione di un giocatore
	var g: Dictionary = m.S.g[i]
	var p := m.punti(i)
	if m.S.fine:
		return p.tot + .01 * p.pari
	var rem := rimasti(m)
	var v: float = p.tot + (W.pre - 1.0) * g.pre
	for u in m.attive(i):
		v += motore_carta(m, i, m.c(u)) * rem
	# la mano: carte buone da giocare e carte come moneta
	var vs := []
	for u in g.mano:
		vs.append(tieni(m, i, u, rem))
	vs.sort()
	vs.reverse()
	var att := minf(1.0, rem * .45) * MANO
	for k in vs.size():
		if k < 2:
			v += (minf(vs[k], 7.0) * .30 + W.carta * .55) * att
		elif k < W.mano_max:
			v += W.carta * att * (1.0 if k < 6 else .6)
	for x in m.merci(i):
		v += (W.bene + .17 * Motore.PREZZO[x[2]]) * minf(1.0, rem * .6)
	v -= .9 * g.danni.size()
	return v
static func vantaggio(m: Motore, i: int) -> float:
	var mio := valuta(m, i)
	var mx := -999.0
	var s := 0.0
	for j in m.S.g.size():
		if j != i:
			var x := valuta(m, j)
			mx = maxf(mx, x)
			s += x
	var alt: float = .6 * mx + .4 * s / maxi(1, m.S.g.size() - 1)
	if m.S.fine:
		return (mio - mx) * 1.2 + (4.0 if mio > mx else -4.0) + mio * .3
	return mio - W.avv * alt

# ---------------------------------------------------------------- decisioni
static func decidi(m: Motore, i: int, d: Dictionary) -> Array:
	var g: Dictionary = m.S.g[i]
	var rem := rimasti(m)
	match d.k:
		"azione": return azione_rapida(m, i, d, CASO.get(g.liv, .6))
		"extra_su": return [0]
		"partenza": return migliore(d, func(o): return valore_posa(m, i, m.S.t[o.id], 6.0) + randf() * .6 + affinita(m, i, m.S.t[o.id]))
		"avvio_scarto", "pagamento", "esp_mix", "limite", "scarta_n", "salva_avvio":
			return peggiori(m, i, d, d.min)
		"esp_tieni":
			var r := []
			for k in d.opz.size():
				r.append([tieni(m, i, d.opz[k].id, rem), k])
			r.sort_custom(func(a, b): return a[0] > b[0])
			return r.slice(0, d.min).map(func(a): return a[1])
		"draft": return [d.opz.map(func(o): return o.id).find(draft(m, i, m.S.dr.buste[i]))]
		"salva_carta", "vincita": return migliore(d, func(o): return tieni(m, i, o.id, rem))
		"posa": return posa(m, i, d, rem)
		"metodo": return migliore(d, func(o): return {"conquista": 2.0, "paga": 1.5 - .2 * float(o.id.get("costo", 0)), "invadi": .6 + (2.0 if o.id.get("via", {}).get("pre", false) else 0.0)}[o.id.m])
		"riduci":
			var mano: int = g.mano.size()
			return migliore(d, func(o):
				if o.id == null:
					return 0.0
				var costo := 0
				var x: Dictionary = Motore.C[m.S.t[d.u]]
				costo = m.costo_svil(i, x.i) if d.fase == 2 else m.costo_mondo(i, x.i, d.via)
				var ris: float = mini(o.id[2], costo) * W.carta * minf(1.3, .4 + rem * .3)
				var spesa: float = (m.c(o.id[0]).pv + motore_carta(m, i, m.c(o.id[0])) * rem + .35) if o.id[3] == "tab" else (.5 + .15 * Motore.PREZZO[o.id[3]])
				return ris - spesa)
		"rinforzo", "tk_rinforza", "tk_resisti", "difendi": return forze(m, i, d, rem)
		"dopo": return dopo(m, i, d, rem)
		"extra_mondo":
			return migliore(d, func(o):
				if o.id is Array:
					return valore_posa(m, i, m.S.t[o.id[1]], rem) - m.c(o.id[0]).pv - motore_carta(m, i, m.c(o.id[0])) * rem
				return valore_posa(m, i, m.S.t[o.id], rem))
		"tipo_oort":
			var cons := {}
			return migliore(d, func(o):
				var n := 0.0
				for u in g.tab:
					for p in m.c(u).P[4]:
						if p.k.has("CONSUME_" + o.id):
							n += 1.0
					for w in m.c(u).v:
						if w[1].begins_with(o.id):
							n += .8 * int(w[0])
				return n + .1 * Motore.PREZZO[o.id])
		"bene_extra": return peggiori(m, i, d, 1) if rem > .5 and not g.mano.is_empty() else []
		"esp_prestigio2": return peggiori(m, i, d, 1) if g.mano.size() >= 2 else []
		"vendi": return migliore(d, func(o): return m.prezzo(i, o.id) - (.5 if m.c(o.id[0]).wf else 0.0))
		"scarta_bene", "coppia", "coppia2": return migliore(d, func(o): return -costo_bene(m, i, o.id))
		"consuma": return consuma(m, i, d)
		"cons_giro": return giro(m, i, d, rem)
		"cons_mano":
			if d.min > 0:
				return peggiori(m, i, d, d.min)
			var r := []
			for k in peggiori(m, i, d, d.max):
				if tieni(m, i, d.opz[k].id, rem) * .5 + W.carta * minf(1.0, rem * .5) < 1.0:
					r.append(k)
			return r
		"punta": return migliore(d, func(o): return -absf(m.c(o.id).c - 3) - .3 * tieni(m, i, o.id, rem))
		"fortuna": return [1]
		"contributo":
			# si donano i beni che non si riuscirebbe a consumare, o tutti se la partita sta finendo
			var cap := 0
			for u in g.inizio:
				for p in m.c(u).P[4]:
					if p.k.keys().any(func(w): return w.begins_with("CONSUME_") and w != "CONSUME_PRESTIGE" and w != "CONSUME_TWO"):
						cap += maxi(1, p.n)
			var r := []
			for k in d.opz.size():
				var x: Array = d.opz[k].id
				if rem < 1.2 or (m.c(x[0]).prod and cap == 0):
					r.append(k)
			return r
		"prod_bonus": return migliore(d, func(o): return Motore.PREZZO[o.bene] + (1.5 if m.c(o.id).P[5].any(func(p): return p.k.has("DRAW_IF")) else 0.0))
		"prod_scarto": return peggiori(m, i, d, 1) if rem > .4 and g.mano.size() >= 2 else []
		"ripara":
			var k := 0
			for o in d.opz:
				if o.id[1] == "potere" or o.id[1] == "bene" or (g.mano.size() >= 3 and m.c(o.id[0]).pv + motore_carta(m, i, m.c(o.id[0])) * rem > 1.2):
					return [k]
				k += 1
			return []
		"danno": return migliore(d, func(o): return -(m.c(o.id).pv + motore_carta(m, i, m.c(o.id)) * rem))
		"cerca": return cerca(m, i, d)
		"cerca_tieni": return [0] if tieni(m, i, d.u, rem) > 2.2 else [1]
		"tk_ferma": return [0] if g.tab.has(d.get("u", -1)) or "di %s (" % g.nome in d.tit else [1]
	return ripiego(m, i, d)
static func migliore(d: Dictionary, f: Callable) -> Array:
	var b := -1e9
	var r := 0
	for k in d.opz.size():
		var v: float = f.call(d.opz[k])
		if v > b:
			b = v
			r = k
	return [r]
static func affinita(m: Motore, i: int, idx: int) -> float:
	## quanto il mondo iniziale va d'accordo con la mano
	var x: Dictionary = Motore.C[idx]
	var f := 0
	for p in x.P[3]:
		if p.k.has("EXTRA_MILITARY") and p.k.size() == 1:
			f += p.v
	var v := 0.0
	for u in m.S.g[i].mano:
		var y := m.c(u)
		if y.t == "m" and y.mil and y.c <= f:
			v += .8
	return v
static func costo_bene(m: Motore, i: int, x: Array) -> float:
	return Motore.PREZZO[x[2]] + (1.5 if m.c(x[0]).wf else 0.0)
static func posa(m: Motore, i: int, d: Dictionary, rem: float) -> Array:
	var g: Dictionary = m.S.g[i]
	var b := .15
	var r := []
	var valori := []
	for u in g.mano:
		valori.append(tieni(m, i, u, rem))
	valori.sort()
	for k in d.opz.size():
		var o: Dictionary = d.opz[k]
		var v := 0.0
		if o.id == -2:
			v = 1.6
		else:
			var idx: int = m.S.t[o.id]
			var x: Dictionary = Motore.C[idx]
			v = valore_posa(m, i, idx, rem)
			var co: int = o.costo
			if d.tit.begins_with("Colon"):
				var ms := m.metodi(i, o.id)
				co = 0
				if not ms.is_empty():
					if ms[0].m == "conquista":
						co = maxi(0, ms[0].def - m.forza(i, idx)) + (1 if ms[0].def > m.forza(i, idx) else 0)
					else:
						co = ms[0].get("costo", 1)
			var spesa := 0.0
			for q in mini(co, valori.size()):
				spesa += W.carta * minf(1.15, .35 + rem * .4) + .10 * minf(valori[q], 4.0)
			v -= spesa
			v += W.tempo * minf(1.0, rem * .3)
		if v > b:
			b = v
			r = [k]
	return r
static func forze(m: Motore, i: int, d: Dictionary, rem: float) -> Array:
	if d.k == "tk_rinforza" and m.attacco(d.b) >= m.difesa(d.b) + m.max_temporaneo(d.b.j, false):
		return []
	if d.k == "tk_rinforza" and d.min == 0 and randf() < .5:
		return []
	return migliore(d, func(o):
		match o.id[0]:
			"bene": return -.7 - (.12 * Motore.PREZZO.get(o.id[4], 3)) + .25 * o.v
			"mano", "bunker": return -.35 - tieni(m, i, o.id[4], rem) * .5 + .25 * o.v
			"tab": return -.4 - m.c(o.id[1]).pv - motore_carta(m, i, m.c(o.id[1])) * rem + .25 * o.v
			"pre": return -1.1 + .25 * o.v
		return 0.0)
static func dopo(m: Motore, i: int, d: Dictionary, rem: float) -> Array:
	var g: Dictionary = m.S.g[i]
	var b := .6
	var r := []
	for k in d.opz.size():
		var id: Array = d.opz[k].id
		var v := 0.0
		if id[0] == "tk":
			var x := m.c(id[1].u)
			var sic: bool = m.attacco(id[1]) >= m.difesa(id[1]) + m.max_temporaneo(id[1].j, false)
			v = (x.pv + 2.0) * (1.0 if sic else .45) - (1.0 if id[1].tipo == "TAKEOVER_PRESTIGE" else 0.0) - (m.c(id[1].y).pv if id[1].dis else 0.0)
		else:
			for u in g.mano:
				var x := m.c(u)
				if x.t != "m":
					continue
				var w := valore_posa(m, i, x.i, rem)
				match id[0]:
					"due":
						var ms := m.metodi(i, u)
						if ms.is_empty():
							continue
						w -= ms[0].get("costo", 0) * W.carta
					"militare":
						if not x.mil or m.metodi(i, u, true).is_empty():
							continue
						w -= 1.0 + m.c(id[1]).pv
					"avanzo":
						if not x.mil or x.c > m.avanzo(i, u):
							continue
					"zero":
						if not m.zero_ok(u):
							continue
						w -= m.c(id[1]).pv + motore_carta(m, i, m.c(id[1])) * rem + .5
					"cambio":
						w = -9.0
						for s in m.scambi(i):
							if s[1] == u:
								w = maxf(w, valore_posa(m, i, x.i, rem) + 1.0 - m.c(s[0]).pv - motore_carta(m, i, m.c(s[0])) * rem)
				v = maxf(v, w)
		if v > b:
			b = v
			r = [k]
	return r
static func consuma(m: Motore, i: int, d: Dictionary) -> Array:
	var p := m.potere_cons(d.u, d.pj)
	var a := []
	for k in d.opz.size():
		a.append([costo_bene(m, i, d.opz[k].id) * (-1.0 if p.k.has("TRADE_ACTION") else 1.0), k])
	a.sort_custom(func(x, y): return x[0] < y[0])
	var r := []
	var t := {}
	for x in a:
		var b: String = d.opz[x[1]].bene
		if d.get("vinc", "") == "diversi" and t.has(b):
			continue
		t[b] = true
		r.append(x[1])
		if r.size() == d.max:
			break
	return r
static func giro(m: Motore, i: int, d: Dictionary, rem: float) -> Array:
	var x2 := m.moltiplica(i)
	var b := 0.0 if d.min == 0 else -1e9
	var r := []
	for k in d.opz.size():
		var o: Dictionary = d.opz[k]
		var p := m.potere_cons(o.id[0], o.id[1])
		var q: Dictionary = p.k
		var car: float = W.carta * minf(1.0, rem * .5)
		var v := 0.0
		if q.has("DISCARD_HAND"):
			if m.S.g[i].mano.is_empty():
				continue
			v = (.4 if q.has("GET_VP") else (.5 if q.has("GET_PRESTIGE") and m.S.g[i].mano.size() > 2 else -.1)) - (.2 if rem > 2 and m.S.g[i].mano.size() < 4 else 0.0)
		elif q.has("CONSUME_PRESTIGE"):
			v = p.v * x2 - W.pre if q.has("GET_VP") else 3 * car - W.pre
		elif q.has("ANTE_CARD"):
			v = .2 if m.S.g[i].mano.size() > 2 and rem > 1 else -.5
		elif q.has("DRAW_LUCKY"):
			v = 9.0
		else:
			var rq := m.richiesta(i, o.id[0], p)
			var n := maxi(1, int(rq.get("n", 1)))
			var gua := 0.0
			if q.has("GET_VP"):
				gua += p.v * x2
			if q.has("GET_PRESTIGE"):
				gua += p.v * W.pre
			gua += car * (int(q.has("GET_CARD")) + 2 * int(q.has("GET_2_CARD")) + 3 * int(q.has("GET_3_CARD")))
			if q.has("TRADE_ACTION"):
				gua = 3.5 * car
			var per := gua / (2.0 if q.has("CONSUME_TWO") else (3.0 if q.has("CONSUME_3_DIFF") else 1.0))
			v = per
			for t in Motore.TIPI:
				if q.has("CONSUME_" + t):
					v += .25
			if q.has("CONSUME_ALL"):
				v = -5.0
			if q.has("CONSUME_THIS"):
				v += .3
		if v > b:
			b = v
			r = [k]
	return r
static func cerca(m: Motore, i: int, d: Dictionary) -> Array:
	var L := m.attive(i)
	var f := m.militare(L)
	var voglio := 7
	if f >= 1 and m.S.round <= 3:
		voglio = 0 if f < 3 else 1
	elif f >= 5:
		voglio = 6
	elif m.S.g[i].tab.size() < 5 and f == 0:
		voglio = 4 if randf() < .5 else 7
	for k in d.opz.size():
		if d.opz[k].id == voglio:
			return [k]
	return [0]

# ---------------------------------------------------------------- la scelta dell'azione
static func stima_azioni(m: Motore, i: int) -> Dictionary:
	## stima veloce, senza simulare: serve a prevedere gli avversari
	var g: Dictionary = m.S.g[i]
	var rem := rimasti(m)
	var L := m.attive(i)
	var v := {"I5": 1.0, "I1": 1.15, "II": 0.0, "III": 0.0, "IVs": 0.0, "IVx": 0.0, "V": 0.0}
	var mano: int = g.mano.size()
	if mano <= 2:
		v.I1 += .9
		v.I5 += .5
	elif mano >= 8:
		v.I1 -= .8
		v.I5 -= .5
	for u in g.mano:
		var x := m.c(u)
		var w := valore_posa(m, i, x.i, rem)
		if x.t == "s":
			var co := maxi(0, x.c - m.somma(L, 2, "REDUCE") - 1)
			if co <= mano - 1 and not L.any(func(y): return m.S.t[y] == x.i):
				v.II = maxf(v.II, w - co * W.carta + .45)
		else:
			var co: int = x.c
			if x.mil:
				if m.militare_contro(L, x.i) < x.c:
					continue
				co = 0
			else:
				for y in L:
					for p in m.c(y).P[3]:
						if p.k.has("REDUCE") and (p.k.size() == 1 or p.k.has(x.g)):
							co -= p.v
			co = maxi(0, co)
			if co <= mano - 1:
				v.III = maxf(v.III, w - co * W.carta + .5)
	var beni := m.merci(i)
	var cap := 0.0
	for u in L:
		for p in m.c(u).P[4]:
			if p.k.has("GET_VP") and not p.k.has("DISCARD_HAND") and not p.k.has("CONSUME_PRESTIGE"):
				cap += p.v * maxi(1, p.n)
	if not beni.is_empty():
		var mx := 0
		for x in beni:
			mx = maxi(mx, m.prezzo(i, x) if not g.inizio.is_empty() else Motore.PREZZO[x[2]])
		v.IVs = mx * W.carta * minf(1.2, .3 + rem * .3) * (1.2 if mano < 5 else .7)
		v.IVx = minf(cap, beni.size() * 1.6) * 1.05
	var vuoti := 0
	for u in L:
		if m.c(u).prod and not g.merci.has(str(u)):
			vuoti += 1
	v.V = vuoti * (.55 + (.35 if cap > 0 else 0.0)) + (.8 if L.any(func(u): return m.c(u).wf and not g.merci.has(str(u))) else 0.0)
	return v
static func azione_rapida(m: Motore, i: int, d: Dictionary, caso := .6) -> Array:
	var v := stima_azioni(m, i)
	var a := []
	for k in d.opz.size():
		var id: String = d.opz[k].id
		if id in ["P", "C"]:
			continue
		var x: float = v.get(id, 0.0)
		if id == "VR":
			x = v.V - .3 + 1.3 * mini(2, m.S.g[i].danni.size())
		a.append([x + randf() * caso, k, id])
	a.sort_custom(func(p, q): return p[0] > q[0])
	var r := []
	var gia := {}
	for x in a:
		if gia.has(x[2]):
			continue
		gia[x[2]] = true
		r.append(x[1])
		if r.size() == d.serve:
			break
	return r
static func draft(m: Motore, i: int, busta: Array) -> int:
	## quale carta tenere: quanto rende, quanto costa e come va d'accordo con quelle già prese
	var prese: Array = m.S.g[i].mz
	var mil := 0
	var sei := 0
	for u in prese:
		var y := m.c(u)
		mil += 1 if y.mil else 0
		sei += 1 if not y.v.is_empty() else 0
		for p in y.P[3]:
			if p.k.has("EXTRA_MILITARY") and p.v > 0:
				mil += 1
	var parte := clampf(float(mil) / maxf(4.0, prese.size()), 0.0, 1.0)
	var b := -1e9
	var r: int = busta[0]
	for u in busta:
		var x := m.c(u)
		var v: float = x.pv + motore_carta(m, i, x) * 4.0 + (W.wf if x.wf else 0.0) + (W.pre if x.F.has("PRESTIGE") else 0.0)
		v -= x.c * (.55 - .5 * parte if x.mil else .42)
		if not x.v.is_empty():
			v += 2.2 - .6 * sei
			for w in prese:
				for z in x.v:
					if vale_idx(m, i, m.c(w), z):
						v += .12
						break
		for w in prese:
			if not m.c(w).v.is_empty():
				for z in m.c(w).v:
					if vale_idx(m, i, x, z):
						v += .35
						break
		if prese.any(func(w): return m.S.t[w] == m.S.t[u]) and x.t == "s":
			v -= 1.0
		if v > b:
			b = v
			r = u
	return r
static func rimescola(m: Motore, i: int) -> void:
	## la IA non sa che carte hanno gli altri né l'ordine del mazzo
	if m.S.cfg.get("draft", 0):
		for j in m.S.g.size():
			var g: Dictionary = m.S.g[j]
			var q: int = g.mano.size()
			if j != i:
				g.mz.append_array(g.mano)
			m.mescola(g.mz)
			if j != i:
				g.mano = []
				for k in q:
					g.mano.append(g.mz.pop_back())
		return
	var tutte: Array = m.S.mazzo
	var q := []
	for j in m.S.g.size():
		if j != i:
			q.append([j, m.S.g[j].mano.size()])
			tutte.append_array(m.S.g[j].mano)
	m.mescola(tutte)
	for x in q:
		var n := []
		for k in x[1]:
			n.append(tutte.pop_back())
		m.S.g[x[0]].mano = n
	m.S.mazzo = tutte
static func prova(m: Motore, i: int, sc: Array, seme: int) -> float:
	var s := m.copia()
	s.muto = true
	seed(seme)
	rimescola(s, i)
	var rd: int = s.S.round
	# gli altri: se hanno già scelto non lo si sa, quindi si prevede; chi sceglie per ultimo invece vede
	var k0: String = s.S.g[i].pend.k
	for j in s.S.g.size():
		var h: Dictionary = s.S.g[j]
		if j == i or h.has("rob"):
			continue
		if k0 == "azione" and not h.az.is_empty() and not s.S.get("vedono", []).has(i):
			h.az = []
			h.extra = ""
			h.extra_su = ""
			h.pend = null
			h.coda = [["azione"]]
		elif k0 == "posa":
			h.posa = -1
			h.pend = null
			h.coda = [["svil_scegli" if s.S.fase == "II" else "col_scegli"]]
	for j in s.S.g.size():
		if j != i and s.S.g[j].pend != null and s.S.g[j].pend.k == "azione":
			s.rispondi(j, azione_rapida(s, j, s.S.g[j].pend))
	s.rispondi(i, sc)
	var limite := 1500
	var fino: int = rd + 1
	while not s.S.fine and s.S.round < fino and limite > 0:
		limite -= 1
		var fatto := false
		for j in s.S.g.size():
			if s.S.g[j].pend != null and s.S.round < fino:
				var d: Dictionary = s.S.g[j].pend
				var r: Array = azione_rapida(s, j, d) if d.k == "azione" else decidi(s, j, d)
				if not s.valida(j, r):
					r = ripiego(s, j, d)
				s.rispondi(j, r)
				fatto = true
		if not fatto:
			break
	return vantaggio(s, i)
static func candidati(m: Motore, i: int, d: Dictionary) -> Array:
	var ks := []
	var pr := -1
	for k in d.opz.size():
		if d.opz[k].id == "P":
			pr = k
		elif d.opz[k].id != "C":
			ks.append(k)
	var L := []
	if d.serve == 1:
		for k in ks:
			L.append([k])
	else:
		var v := stima_azioni(m, i)
		for a in ks.size():
			for b in range(a + 1, ks.size()):
				var ia: String = d.opz[ks[a]].id
				var ib: String = d.opz[ks[b]].id
				if L.any(func(x): return d.opz[x[0]].id == ia and d.opz[x[1]].id == ib):
					continue
				L.append([ks[a], ks[b]])
		# troppe coppie: si tengono le più promettenti
		L.sort_custom(func(x, y): return v.get(d.opz[x[0]].id, .5) + v.get(d.opz[x[1]].id, .5) > v.get(d.opz[y[0]].id, .5) + v.get(d.opz[y[1]].id, .5))
		L = L.slice(0, 14)
	if pr >= 0 and m.S.round >= 4:
		for x in L.duplicate():
			if x.size() == 1:
				L.append(x + [pr])
	return L
static func pensa(m: Motore, i: int, d: Dictionary) -> bool:
	## questa decisione merita le simulazioni? L'azione e la carta da giocare, dal livello 2
	return m.S.g[i].liv > 1 and d.k in ["azione", "posa"]
static func ricerca(m: Motore, i: int) -> Dictionary:
	## prepara il confronto: L scelte possibili, tot somma dei risultati, vivi quelle ancora in gara
	var d: Dictionary = m.S.g[i].pend
	var L := []
	if d.k == "posa":
		L.append([])
		for k in d.opz.size():
			L.append([k])
	else:
		L = candidati(m, i, d)
	var tot := []
	tot.resize(L.size())
	tot.fill(0.0)
	var pr: float = PRIORE.get(m.S.g[i].liv, 0.0) if not m.S.cfg.due else 0.0
	var stima := []
	var v := stima_azioni(m, i) if pr > 0 and d.k == "azione" else {}
	for x in L:
		var e := 0.0
		for k in x:
			e += pr * float(v.get(d.opz[k].id, 0.0)) if not v.is_empty() else 0.0
		stima.append(e)
	return {"stima": stima, "i": i, "nd": d.nd, "L": L, "tot": tot, "vivi": range(L.size()), "k": 0, "q": 0, "prove": 5 if m.S.cfg.due and m.S.g[i].liv == 2 and d.k == "azione" else PROVE[m.S.g[i].liv], "base": randi()}
static func passo(m: Motore, r: Dictionary) -> bool:
	## una simulazione; ritorna vero quando il confronto è finito
	if r.L.size() < 2:
		return true
	var z: int = r.vivi[r.k]
	r.tot[z] += prova(m, r.i, r.L[z], r.base + r.q * 977) + r.stima[z]
	r.k += 1
	if r.k < r.vivi.size():
		return false
	r.k = 0
	r.q += 1
	# le scelte peggiori escono presto: il tempo va a quelle che si giocano il posto
	var tengo: int = r.vivi.size()
	if r.q in [4, 8, 16]:
		tengo = maxi(2 if r.q == 16 else 3, ceili(tengo / 2.0))
	if tengo < r.vivi.size():
		r.vivi.sort_custom(func(a, b): return r.tot[a] > r.tot[b])
		r.vivi = r.vivi.slice(0, tengo)
	return r.q >= r.prove
static func esito(m: Motore, r: Dictionary) -> Array:
	var d: Dictionary = m.S.g[r.i].pend
	var b: int = r.vivi[0]
	for k in r.vivi:
		if r.tot[k] > r.tot[b]:
			b = k
	var x: Array = r.L[b].duplicate()
	# la Ricerca costa solo la carta: la si usa presto, quando la mano non ha una direzione
	if d.k == "azione" and m.livello() == 3 and x.size() == d.serve and m.S.round >= 2 and m.S.round <= 6 and randf() < .22:
		for k in d.opz.size():
			if d.opz[k].id == "C":
				x.append(k)
	return x
static func simula(m: Motore, i: int) -> Array:
	var r := ricerca(m, i)
	while not passo(m, r):
		pass
	randomize()
	return esito(m, r)
