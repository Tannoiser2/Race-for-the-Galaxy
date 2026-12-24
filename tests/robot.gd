extends SceneTree
## Il robot del solitario: esempi del regolamento, poi la IA contro il robot.
## Uso: godot --headless --path . -s tests/robot.gd -- [partite] [livello IA] [espansione]
var err := 0
func uguale(che: String, a: Variant, b: Variant) -> void:
	if str(a) != str(b):
		err += 1
		print("SBAGLIATO ", che, ": ", a, " invece di ", b)
func nuovo(w: String, e := "gs") -> Motore:
	var m := Motore.new()
	m.nuova({"esp": e, "robot": true, "mondo_robot": w, "diff": 2}, [{"nome": "Io"}, {"nome": "Robot"}])
	while m.S.round == 0:
		m.rispondi(0, IA.ripiego(m, 0, m.S.g[0].pend))
	return m
func mazzetto(m: Motore, idd: Array) -> void:
	## carte note nel mazzetto, l'ultima dell'elenco si gira per prima
	m.S.g[1].mano = []
	for x in idd:
		m.S.t.append(Motore.IX[x])
		m.S.g[1].mano.append(m.S.t.size() - 1)
func sopra(m: Motore, x: String) -> void:
	m.S.t.append(Motore.IX[x])
	m.S.mazzo.append(m.S.t.size() - 1)
func _init() -> void:
	# dadi: 2 x PV e Produci contro Sviluppa e "come te"
	var p := func(a, b): return Robot.piazza(a, Robot.posti_giocatore(b))
	uguale("esempio 1", p.call(["II", "*"], ["IVx", "V"]), [2, 8])
	uguale("esempio 2", p.call(["V", "*"], ["I5", "I1"]), [0, 8])
	uguale("due sviluppi e uno uguale", p.call(["*", "II"], ["II", "II"]), [2, 3])
	uguale("a destra gia occupato", p.call(["V", "*"], ["II", "V"]), [2, 8])
	uguale("due uguali", p.call(["*", "*"], ["III", "I5"]), [0, 4])
	uguale("due colonizza", p.call(["III", "III"], ["V", "I5"]), [4, 5])
	uguale("coppia, un uguale", p.call(["s", "*"], ["III", "III"]), [4, 6])
	# sviluppo: credito 1, 2 carte, trova uno sviluppo non da 6 senza pagare
	var m := nuovo("earth_s_lost_colony")
	var r: Dictionary = m.S.g[1].rob
	uguale("inizio", [r.cr, r.eco, r.eq, r.sei, m.S.g[1].mano.size(), m.S.pv0], [1, 1, "V", 2, 4, 24])
	mazzetto(m, ["public_works", "spice_world"])
	sopra(m, "gem_world")
	Robot.sviluppa(m, 1, true)
	uguale("azione Sviluppa", [r.cr, m.S.g[1].mano.size(), m.nome(m.S.g[1].tab[-1])], [1, 0, "Lavori Pubblici"])
	# due sviluppi: prima il segnalino, poi in risposta gira le carte
	r.cr = 4
	mazzetto(m, ["spice_world", "gem_world", "expedition_force", "gem_world", "gem_world"])
	Robot.sviluppa(m, 1, true)
	uguale("segnalino", [r.cr, r.sei, r.posti, m.S.g[1].mano.size()], [2, 1, 1, 5])
	Robot.sviluppa(m, 1, false)
	uguale("risposta Sviluppa", [r.cr, r.sei, m.S.g[1].mano.size()], [1, 1, 2])
	# colonizzare in risposta costa 1 credito, senza credito non fa nulla
	r.cr = 0
	Robot.colonizza(m, 1, false)
	uguale("risposta senza credito", [r.cr, m.S.g[1].mano.size()], [0, 2])
	r.cr = 2
	Robot.colonizza(m, 1, true)
	uguale("azione Colonizza gratis", r.cr, 2)
	# consumo
	r.cr = 3
	r.eco = 1
	var pv: int = m.S.g[1].pv
	Robot.consuma(m, 1, true, false)
	uguale("Commercio", [r.cr, r.eco, m.S.g[1].pv - pv], [4, 1, 1])
	r.eco = 3
	r.cr = 0
	pv = m.S.g[1].pv
	Robot.consuma(m, 1, true, true)
	uguale("tutti e due i Consuma", [r.cr, r.eco, m.S.g[1].pv - pv], [2, 4, 6])
	pv = m.S.g[1].pv
	Robot.consuma(m, 1, false, false)
	uguale("risposta Consuma", [r.eco, m.S.g[1].pv - pv], [4, 4])
	# mondi particolari
	m = nuovo("doomed_world")
	r = m.S.g[1].rob
	Robot.colonizza(m, 1, true)
	uguale("Mondo Condannato", [m.S.g[1].tab.size(), r.cr, r.eco, m.c(m.S.g[1].tab[0]).pv >= 3], [1, 3, 1, true])
	m = nuovo("old_earth")
	Robot.consuma(m, 1, true, false)
	uguale("Vecchia Terra", m.S.g[1].rob.eq, "x")
	m = nuovo("ancient_race")
	uguale("Razza Antica", [m.S.g[1].rob.cr, m.S.g[1].mano.size()], [0, 3])
	m = nuovo("galactic_scavengers", "bow")
	uguale("Recuperanti", [m.S.g[1].rob.cr, m.S.g[1].mano.size(), m.S.pv0], [2, 3, 29])
	m = nuovo("rebel_freedom_fighters", "bow")
	mazzetto(m, ["rebel_base", "imperium_seat"])
	var pre: int = m.S.g[1].pre
	m.S.mazzo.append_array([])
	for z in 3:
		sopra(m, "public_works")
	Robot.colonizza(m, 1, false)
	uguale("Combattenti Ribelli", [m.nome(m.S.g[1].tab[-1]), m.S.g[1].pre - pre], ["Base Ribelle", 1])
	print("PROVE DI REGOLA, sbagliate: ", err)
	var a := OS.get_cmdline_user_args()
	var q := int(a[0]) if a.size() > 0 else 0
	for diff in [1, 2, 3]:
		var v := 0
		var io := 0.0
		var lui := 0.0
		var rd := 0
		for k in q:
			seed(k + 100 * diff)
			m = Motore.new()
			m.nuova({"esp": a[2] if a.size() > 2 else "gs", "robot": true, "diff": diff}, [{"nome": "IA", "liv": int(a[1])}, {"nome": "Robot"}])
			while not m.S.fine:
				m.rispondi(0, IA.scegli(m, 0))
			io += m.punti(0).tot
			lui += m.punti(1).tot
			rd += m.S.round
			v += 1 if m.S.classifica[0].i == 0 else 0
		if q > 0:
			print("difficolta %d: IA %.1f, robot %.1f, vince la IA %d su %d, round %.1f" % [diff, io / q, lui / q, v, q, float(rd) / q])
	quit(1 if err else 0)
