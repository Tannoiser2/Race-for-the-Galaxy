class_name Vista
## Quello che si vede della partita, uguale per tavolo, ospiti online e telefoni.
## La parte segreta (mano e decisione) sta in "mani", divisa per dispositivo.

static func fai(m: Motore) -> Dictionary:
	var S := m.S
	var v := {"n": S.eventi, "cfg": S.cfg, "round": S.round, "fase": S.fase, "fasi": S.fasi, "riv": S.rivelate, "pv": maxi(0, S.pv), "mazzo": S.mazzo.size(), "scarti": S.scarti.size(),
		"ob": S.ob, "capo": S.capo, "log": S.log.slice(-26), "fine": S.fine, "primo": S.primo, "g": [], "mani": {}}
	if S.cfg.invasione and not S.inv.is_empty():
		v.inv = {"respinta": S.inv.respinta, "sconfitte": S.inv.sconfitte, "vista": S.inv.vista, "totale": S.inv.get("totale", 0), "resto": S.inv.mazzo.size()}
	if S.fine:
		v.classifica = S.classifica
		v.perche = S.perche
		v.storia = S.storia
	var vedono: Array = S.get("vedono", [])
	for i in S.g.size():
		var g: Dictionary = S.g[i]
		var L := m.attive(i)
		var beni := {}
		for x in m.merci(i):
			var k := str(x[0])
			if not beni.has(k):
				beni[k] = []
			beni[k].append(x[2])
		var p := m.punti(i)
		v.g.append({"nome": g.nome, "uid": g.uid, "ia": g.ia, "col": g.col, "num": g.get("num", 0), "tab": g.tab.map(func(u): return [u, S.t[u]]), "beni": beni, "pv": g.pv, "pre": g.pre, "mano": g.mano.size(),
			"az": g.az if S.rivelate else [], "scelto": not g.az.is_empty(), "extra": g.extra if S.rivelate else "", "danni": g.danni, "premi": g.premi, "contrib": g.contrib, "mil": m.militare(L), "milx": m.militare_xeno(i) if S.cfg.invasione else 0,
			"tot": p.tot, "attende": g.pend != null, "sotto": g.sotto.size(), "nuove": g.posati, "stat": g.stat, "spec": g.speciale})
		if g.has("mz"):
			v.g[-1].mz = g.mz.size()
			v.g[-1].auto = g.auto
		if g.has("rob") and g.rob.has("cr"):
			v.g[-1].rob = g.rob
		if g.ia:
			continue
		var d: Variant = g.pend
		if d != null:
			d = {"k": d.k, "tit": d.tit, "min": d.min, "max": d.max, "nd": d.nd, "mano": d.get("mano", false), "passa": d.get("passa", ""), "vinc": d.get("vinc", ""), "serve": d.get("serve", 0), "nuove": d.get("nuove", []),
				"opz": d.opz.map(func(o): return _voce(m, o))}
		var x := {"i": i, "mano": g.mano.map(func(u): return [u, S.t[u]]), "pend": d, "punti": p, "sotto": g.sotto.map(func(u): return [u, S.t[u]])}
		if S.fase == "draft":
			# durante il draft al posto della mano si vedono le carte già scelte, in ordine, e i mondi iniziali
			var L2: Array = g.mz.duplicate()
			L2.sort_custom(func(a, b):
				var p2 := m.c(a)
				var q2 := m.c(b)
				return [p2.t, p2.mil, p2.c, p2.n] < [q2.t, q2.mil, q2.c, q2.n] if p2.t == q2.t and p2.mil == q2.mil else (p2.t < q2.t or (p2.t == q2.t and not p2.mil)))
			x.mano = (g.partenze + L2).map(func(u): return [u, S.t[u]])
		if vedono.has(i):
			# chi sceglie per ultimo vede le azioni degli altri
			x.spia = S.g.map(func(h): return h.az)
		v.mani[g.uid if g.uid != "" else "io"] = x
	return v
static func _voce(m: Motore, o: Dictionary) -> Dictionary:
	var r := {"t": o.get("t", "")}
	if o.has("c") and o.c >= 0:
		r.u = o.c
		r.c = m.S.t[o.c]
	if o.has("bene"):
		r.b = o.bene
	if o.has("az"):
		r.a = o.az
		r.id = o.id
	if o.has("costo"):
		r.costo = o.costo
	if o.id is Array and o.id.size() == 3 and o.id[2] is String:
		r.b = o.id[2]
	return r
