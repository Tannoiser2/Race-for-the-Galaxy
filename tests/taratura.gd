extends SceneTree
## Taratura dei pesi della IA: prova piccole variazioni in partite contro la versione attuale.
## Uso: -s tests/taratura.gd -- secondi espansione [opzioni]
const M := preload("res://scripts/motore.gd")
func gioca(w0: Dictionary, w1: Dictionary, cfg: Dictionary, n: int, seme: int, posto: int) -> float:
	## risultato di chi usa w1 (uno solo) contro gli altri con w0: vittoria e distacco
	seed(seme)
	var gg := []
	for i in n:
		gg.append({"nome": str(i), "ia": true, "liv": 1})
	var m = M.new()
	m.muto = true
	m.nuova(cfg.duplicate(), gg)
	var passi := 0
	while not m.S.fine and passi < 3000:
		for i in n:
			if m.S.g[i].pend != null:
				passi += 1
				IA.W = w1 if i == posto else w0
				m.rispondi(i, IA.scegli(m, i))
	if not m.S.fine:
		return 0.0
	var mio := 0.0
	var mx := -99.0
	for r in m.S.classifica:
		if r.i == posto:
			mio = r.tot
		else:
			mx = maxf(mx, r.tot)
	return clampf((mio - mx) / 12.0, -1, 1) + (1.0 if mio > mx else 0.0)
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var fine := Time.get_ticks_msec() + int(a[0]) * 1000
	var cfg := {"esp": a[1]}
	for x in a.slice(2):
		cfg[x] = true
	var w: Dictionary = IA.W.duplicate()
	var s := randi()
	var giri := 0
	var ok := 0
	while Time.get_ticks_msec() < fine:
		var w1 := w.duplicate()
		var ks := w.keys()
		ks.shuffle()
		for k in ks.slice(0, 3):
			w1[k] = w[k] * exp(randfn(0, .35))
		var d := 0.0
		var d2 := 0.0
		var q := 0
		var tot := [40, 100, 220]
		var passa := true
		for t in tot:
			while q < t:
				var n := 2 + q % 3
				s += 1
				# stesso seme con pesi vecchi e nuovi nello stesso posto: si confronta la differenza
				var x := gioca(w, w1, cfg, n, s, q % n) - gioca(w, w, cfg, n, s, q % n)
				d += x
				d2 += x * x
				q += 1
			var es := sqrt(d2) / q
			if d / q < es * (.3 if t < 200 else 1.6):
				passa = false
				break
		giri += 1
		if passa:
			ok += 1
			w = w1
			print(giri, " +%.3f " % (d / q), JSON.stringify(w))
	print("FINE giri ", giri, " accettati ", ok)
	print(JSON.stringify(w))
	quit()
