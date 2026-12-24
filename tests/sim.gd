extends SceneTree
## Partite automatiche con scelte a caso: controlla che le regole non si blocchino e che nessuna carta si perda.
## Uso: godot --headless --path . -s tests/sim.gd -- [partite per tipo]
const M := preload("res://scripts/motore.gd")
func _init() -> void:
	var q := 20
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		q = int(a[0])
	var tipi := [["base", {}], ["base", {"due": true, "promo": true}], ["gs", {"obiettivi": true}], ["rvi", {"obiettivi": true, "conquiste": true}], ["bow", {"obiettivi": true, "conquiste": true}], ["bow", {"due": true, "conquiste": true}], ["aa", {}], ["xi", {}], ["xi", {"invasione": true}], ["xi", {"invasione": true, "due": true}]]
	tipi += [["gs", {"draft": 1, "obiettivi": true}], ["rvi", {"draft": 1, "conquiste": true}], ["bow", {"draft": 1, "conquiste": true, "obiettivi": true}], ["bow", {"draft": 2, "due": true}]]
	for w in Robot.NUMERI:
		var e: String = ["base", "gs", "rvi", "bow"][0 if Robot.NUMERI[w] < 5 else (1 if Robot.NUMERI[w] < 9 else (2 if Robot.NUMERI[w] < 12 else 3))]
		tipi.append([e, {"robot": true, "due": true, "mondo_robot": w, "diff": 1 + Robot.NUMERI[w] % 3}])
	for n in range(2, 7):
		var m = M.new()
		var gg := []
		for i in n:
			gg.append({"nome": "G%d" % i, "ia": true})
		m.nuova({"esp": "bow", "draft": 1}, gg)
		print("draft Brink of War in ", n, ": carte a testa ", m.S.g[0].mz.size() + m.S.g[0].mano.size(), ", fuori ", m.S.fuori)
	var err := 0
	for t in tipi:
		var tr := 0
		var pt := 0
		var cop := {}
		for k in q:
			seed(k * 7 + 1)
			var n: int = 2 if t[1].get("due", false) else 2 + k % (3 if t[0] in ["base"] else (5 if t[0] in ["rvi", "bow"] else 4))
			if t[1].has("draft") and t[0] == "gs":
				n = 2 + k % 2
			elif t[1].has("draft") and t[0] == "rvi":
				n = 2 + k % 4
			var cfg: Dictionary = {"esp": t[0]}
			cfg.merge(t[1])
			var gg := []
			for i in n:
				gg.append({"nome": "G%d" % i})
			var m = M.new()
			m.nuova(cfg.duplicate(), gg)
			var tot := carte(m)
			var passi := 0
			while not m.S.fine and passi < 6000:
				var fatto := false
				for i in n:
					var d = m.S.g[i].pend
					if d == null:
						continue
					cop[d.k] = int(cop.get(d.k, 0)) + 1
					var sc := caso(d)
					if not m.rispondi(i, sc):
						# vincoli: si riprova
						for z in 200:
							if m.rispondi(i, caso(d)):
								fatto = true
								break
						if not fatto:
							print("BLOCCO ", t, " ", d.k, " ", d.min, "/", d.max, " ", d.opz.size())
							err += 1
							passi = 99999
							break
					fatto = true
					passi += 1
				if not fatto:
					print("FERMO ", t, " seme ", k, " round ", m.S.round, " fase ", m.S.fase)
					err += 1
					break
			if carte(m) != tot:
				print("CARTE ", t, " ", k, ": ", tot, " -> ", carte(m))
				err += 1
			# il salvataggio in JSON torna uguale
			if k == 0:
				var j := JSON.stringify(m.S)
				var m2 = M.new()
				m2.S = M.intero(JSON.parse_string(j))
				if JSON.stringify(m2.S) != j:
					print("JSON diverso ", t)
					err += 1
			tr += m.S.round
			pt += (m.punti(1).tot if cfg.get("robot", false) else m.S.classifica[0].tot) if m.S.has("classifica") else 0
		print("%s %s: round medi %.1f, vincitore %.1f PV, decisioni %s" % [t[0], t[1], float(tr) / q, float(pt) / q, cop.size()])
		if a.size() > 1:
			print(cop)
	print("ERRORI ", err)
	quit(1 if err else 0)
func caso(d: Dictionary) -> Array:
	var n := randi_range(d.min, d.max)
	if d.min == 0 and d.max >= 1 and randf() < .7:
		n = maxi(n, 1)
	var a := range(d.opz.size())
	a.shuffle()
	return a.slice(0, n)
func carte(m) -> int:
	var n: int = m.S.mazzo.size() + m.S.scarti.size() + int(m.S.get("fuori", 0))
	if m.S.has("dr"):
		for b in m.S.dr.buste:
			n += b.size()
	for g in m.S.g:
		if g.has("mz"):
			n += g.mz.size() + g.sg.size()
	for g in m.S.g:
		n += g.mano.size() + g.tab.size() + g.sotto.size() + (1 if g.has("scartata") else 0) + (g.partenze.size() if g.has("partenze") and not g.tab.size() else 0)
		if g.has("partenze") and g.has("scartata"):
			pass
		for k in g.merci:
			n += g.merci[k].size()
		if g.pend != null:
			if g.pend.k in ["esp_tieni"]:
				n += g.pend.nuove.size()
			elif g.pend.k == "cerca_tieni":
				n += g.pend.viste.size() + 1
			elif g.pend.k == "vincita":
				n += g.pend.L.size()
	return n
