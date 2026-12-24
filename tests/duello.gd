extends SceneTree
## Partite fra IA di livelli diversi. Uso: -s tests/duello.gd -- partite espansione liv0 liv1 [liv2...] [obiettivi] [conquiste] [invasione] [due]
const M := preload("res://scripts/motore.gd")
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var q := int(a[0])
	var cfg := {"esp": a[1]}
	var liv := []
	for x in a.slice(2):
		if x.is_valid_int():
			liv.append(int(x))
		else:
			cfg[x] = true
	var vinte := {}
	var fino := Time.get_ticks_msec() + int(OS.get_environment("DURATA")) * 1000 if OS.get_environment("DURATA") != "" else 1 << 50
	var pt := {}
	var az := {}
	var rd := 0
	var t0 := Time.get_ticks_msec()
	var kk := {}
	for k in q:
		if Time.get_ticks_msec() > fino:
			q = k
			break
		seed(k * 31 + 5 + int(OS.get_environment("SEME")) * 100000)
		var gg := []
		var n := liv.size()
		for i in n:
			gg.append({"nome": "L%d_%d" % [liv[(i + k) % n], i], "ia": true, "liv": liv[(i + k) % n]})
		var m = M.new()
		m.nuova(cfg.duplicate(), gg)
		var passi := 0
		while not m.S.fine and passi < 4000:
			for i in n:
				if m.S.g[i].pend != null:
					passi += 1
					var d: Dictionary = m.S.g[i].pend
					kk[d.k] = int(kk.get(d.k, 0)) + 1
					var sc := IA.scegli(m, i)
					if d.k == "azione":
						for z in sc:
							az[d.opz[z].id] = int(az.get(d.opz[z].id, 0)) + 1
					m.rispondi(i, sc)
		rd += m.S.round
		if not m.S.fine:
			print("NON FINITA ", k)
			continue
		var mx: int = m.S.classifica[0].i
		vinte[m.S.g[mx].liv] = int(vinte.get(m.S.g[mx].liv, 0)) + 1
		for r in m.S.classifica:
			var l: int = m.S.g[r.i].liv
			pt[l] = pt.get(l, []) + [r.tot]
	for l in pt:
		var s := 0.0
		for x in pt[l]:
			s += x
		print("livello %d: media %.1f PV, vittorie %d" % [l, s / pt[l].size(), int(vinte.get(l, 0))])
	print("partite ", q, ", vittorie ", vinte)
	print("round medi %.1f, %.1f s a partita, azioni %s" % [float(rd) / q, (Time.get_ticks_msec() - t0) / 1000.0 / q, az])
	print(kk)
	quit()
