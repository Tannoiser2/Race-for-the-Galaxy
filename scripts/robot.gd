class_name Robot
## Il robot avversario del solitario (The Gathering Storm, con i mondi iniziali di Rebel vs Imperium e Brink of War).
## Non sceglie: tira due dadi. La sua "mano" è un mazzetto coperto, il credito e l'economia sono due piste.
## In g.rob: cr credito, eco economia, eq faccia che vale il simbolo robot, sei segnalini sviluppo da giocare,
## posti segnalini giocati, val PV degli sviluppi da 6, num mondo iniziale, dadi facce tirate, caso posti dei dadi.

const NUMERI := {"old_earth": 0, "epsilon_eridani": 1, "alpha_centauri": 2, "new_sparta": 3, "earth_s_lost_colony": 4, "separatist_colony": 5, "ancient_race": 6, "damaged_alien_factory": 7,
	"doomed_world": 8, "rebel_cantina": 9, "galactic_developers": 10, "imperium_warlord": 11, "galactic_scavengers": 12, "uplift_mercenary_force": 13, "alien_research_team": 14, "rebel_freedom_fighters": 15}
# * = uguale al giocatore, R = la faccia del segnalino "robot ="
const DADO_A := ["x", "*", "R", "V", "s", "R"]
const DADO_B := ["II", "*", "I", "II", "*", "III"]
const UGUALE := {0: "s", 1: "*", 2: "III", 3: "III", 4: "V", 5: "I", 6: "s", 7: "V", 8: "III", 9: "III", 10: "II", 11: "III", 12: "V", 13: "III", 14: "s", 15: "III"}
const NOME := {"I": "Esplora", "II": "Sviluppa", "III": "Colonizza", "s": "Commercio", "x": "2 x PV", "V": "Produci", "*": "Come te", "R": "Robot"}
const POSTI := ["I1", "I5", "II", "II", "III", "III", "IVs", "IVx", "V"]
const PRIMO := {"I": 0, "II": 2, "III": 4, "s": 6, "x": 7, "V": 8}
# Esplorazione: carte con un dado, carte in più col secondo, carte in risposta
const ESPLORA := {5: [3, 4, 3], 11: [2, 3, 2], 13: [3, 4, 3], 14: [3, 4, 3], 15: [2, 3, 2]}
# Colonizzazione: carte e mondi per l'azione, carte e mondi per la risposta, se la risposta chiede credito
# mondi: p non militare, m militare, q qualsiasi, a alieno, b alieno militare o qualsiasi non militare
const COLONIZZA := {1: [3, "m", 2, "m", false], 2: [4, "p", 2, "p", false], 3: [5, "m", 4, "m", false], 5: [3, "m", 2, "m", false], 9: [4, "q", 3, "q", true],
	11: [5, "m", 2, "m", false], 13: [4, "m", 4, "m", true], 14: [9, "a", 0, "b", true], 15: [3, "m", 3, "m", false]}
const DIFFICOLTA := {1: [1, 6], 2: [2, 6], 3: [3, 9]}

static func prepara(m: Motore, i: int, liv: int) -> void:
	var g: Dictionary = m.S.g[i]
	var num: int = NUMERI.get(m.c(g.tab[0]).id, 4)
	var d: Array = DIFFICOLTA[clampi(liv, 1, 3)]
	g.rob = {"num": num, "cr": 0 if num == 6 else (2 if num in [2, 12] else 1), "eco": 1 if num in [1, 4] else 0, "eq": UGUALE[num], "sei": d[0], "posti": 0, "val": d[1], "dadi": [], "caso": [], "speciale": num in [0, 8]}
	m.pesca(i, 3 if num in [6, 12] else 4)
static func credito(g: Dictionary, n: int) -> void:
	g.rob.cr = clampi(g.rob.cr + n, 0, 4)
static func economia(g: Dictionary, n: int) -> void:
	g.rob.eco = clampi(g.rob.eco + n, 0, 5)

static func tira(m: Motore, i: int) -> void:
	var g: Dictionary = m.S.g[i]
	g.rob.dadi = [DADO_A[randi() % 6], DADO_B[randi() % 6]]
	m.scrivi("%s tira i dadi: %s" % [g.nome, " e ".join(g.rob.dadi.map(func(f): return NOME[f] + (" (%s)" % NOME[g.rob.eq] if f == "R" else "")))], i)

static func posti_giocatore(az: Array) -> Array:
	## le caselle della plancia segnate dal giocatore, da sinistra
	var r := []
	for a in az:
		var p: int = {"I1": 0, "I5": 0, "II": 2, "III": 4, "IVs": 6, "IVx": 7, "V": 8}[a]
		if r.has(p):
			p += 1
		r.append(p)
	r.sort()
	return r
static func piazza(facce: Array, mie: Array) -> Array:
	## dove vanno i due dadi, tenendo conto di quelli "uguale al giocatore"
	var r := []
	var uguali := 0
	for f in facce:
		if f == "*":
			uguali += 1
		else:
			var p: int = PRIMO[f]
			r.append(p + 1 if r.has(p) else p)
	if uguali == 2:
		return mie.duplicate()
	if uguali == 1:
		var coppia: bool = mie[1] == mie[0] + 1 and mie[0] in [0, 2, 4]
		var giro: Array = mie if coppia else [mie[1], mie[0]]
		r.append(giro[0] if not r.has(giro[0]) else giro[1])
	r.sort()
	return r
static func scegli(m: Motore, i: int) -> void:
	var g: Dictionary = m.S.g[i]
	if g.rob.dadi.is_empty():
		tira(m, i)
	var facce: Array = g.rob.dadi.map(func(f): return g.rob.eq if f == "R" else f)
	g.rob.caso = piazza(facce, posti_giocatore(m.S.g[1 - i].az))
	g.az = g.rob.caso.map(func(p): return POSTI[p])

# ---------------------------------------------------------------- le fasi
static func fase(m: Motore, i: int, f: String, k: int) -> void:
	var g: Dictionary = m.S.g[i]
	var az: Array = g.rob.caso
	var suoi: Array = m.S.g[1 - i].az.filter(func(a): return m.fase_di(a) == f)
	match f:
		"I":
			var t: Array = ESPLORA.get(g.rob.num, [1, 2, 1])
			var n: int = az.count(0) + az.count(1)
			var q: int = m.pesca(i, t[2] if n == 0 else (t[0] + (t[1] if n == 2 else 0))).size()
			if n > 0:
				credito(g, 1)
			m.scrivi("%s esplora: %s nel mazzetto%s" % [g.nome, m.ncarte(q), " e +1 credito" if n > 0 else ""], i)
		"II":
			if az.has(2 + k):
				sviluppa(m, i, true)
			elif suoi.size() > k:
				sviluppa(m, i, false)
		"III":
			if az.has(4 + k):
				colonizza(m, i, true)
			elif suoi.size() > k:
				colonizza(m, i, false)
		"IV": consuma(m, i, az.has(6), az.has(7))
		"V":
			var extra: bool = g.rob.num in [9, 12]
			if az.has(8):
				economia(g, 1)
				if extra:
					credito(g, 1)
				m.scrivi("%s produce: economia %d%s" % [g.nome, g.rob.eco, ", credito %d" % g.rob.cr if extra else ""], i)
				if g.rob.num == 7 and g.rob.eq == "V":
					g.rob.eq = "s"
			elif extra:
				credito(g, 1)
				m.scrivi("%s: credito %d" % [g.nome, g.rob.cr], i)

static func gira_fino(m: Motore, i: int, buona: Callable) -> int:
	## gira le carte del mazzetto una alla volta finché ne trova una adatta
	var g: Dictionary = m.S.g[i]
	while not g.mano.is_empty():
		var u: int = g.mano.pop_back()
		if buona.call(u):
			return u
		m.S.scarti.append(u)
	return -1
static func posa(m: Motore, i: int, u: int, verbo: String) -> void:
	var g: Dictionary = m.S.g[i]
	var x: Dictionary = m.c(u)
	g.tab.append(u)
	m.storia(i, u, "+")
	g.posati.append(u)
	m.S.eventi += 1
	m.scrivi("%s %s %s" % [g.nome, verbo, x.n], i, u)
	if x.F.has("PRESTIGE"):
		m.dai_prestigio(i, 1)
	if g.rob.num == 15 and x.F.has("REBEL") and (x.t == "s" or x.mil):
		m.dai_prestigio(i, 1)
static func vietata(m: Motore, i: int, u: int) -> bool:
	return m.S.g[i].rob.num == 15 and m.ha(u, "IMPERIUM")
static func sviluppa(m: Motore, i: int, azione: bool) -> void:
	var g: Dictionary = m.S.g[i]
	var r: Dictionary = g.rob
	var dieci: bool = r.num == 10
	var prezzo := 2 if azione or dieci else 3
	if r.sei > 0 and r.cr >= prezzo:
		r.sei -= 1
		r.posti += 1
		credito(g, -prezzo)
		m.S.eventi += 1
		m.scrivi("%s gioca uno sviluppo da 6 (%d PV)" % [g.nome, r.val], i)
		return
	if not azione and not dieci and r.cr == 0:
		m.scrivi("%s non ha credito per sviluppare" % g.nome, i)
		return
	if azione or dieci:
		m.pesca(i, (3 if dieci else (2 if r.num == 15 else 1)) if azione else 1)
	var u := gira_fino(m, i, func(w):
		var x: Dictionary = m.c(w)
		if x.t != "s" or vietata(m, i, w):
			return false
		return x.c != 6 or r.cr > 0 or (dieci and azione))
	if u < 0:
		m.scrivi("%s non trova sviluppi" % g.nome, i)
		return
	var sei: bool = m.c(u).c == 6
	if (azione and sei and not dieci) or (not azione and (sei or not dieci)):
		credito(g, -1)
	posa(m, i, u, "sviluppa")
static func adatto(m: Motore, u: int, q: String) -> bool:
	var x: Dictionary = m.c(u)
	if x.t != "m":
		return false
	var alieno: bool = x.g in ["ALIEN", "ANY"]
	match q:
		"p": return not x.mil
		"m": return x.mil
		"a": return alieno
		"b": return not x.mil or alieno
	return true
static func colonizza(m: Motore, i: int, azione: bool) -> void:
	var g: Dictionary = m.S.g[i]
	var r: Dictionary = g.rob
	if azione and r.num == 8 and r.speciale:
		condannato(m, i)
		return
	var t: Array = COLONIZZA.get(r.num, [3, "p", 2, "p", true])
	if not azione and t[4] and r.cr == 0:
		m.scrivi("%s non ha credito per colonizzare" % g.nome, i)
		return
	var n: int = t[0] if azione else t[2]
	if r.num == 13:
		n += m.quanti(g.tab, "c")
	m.pesca(i, n)
	var q: String = t[1] if azione else t[3]
	var u := gira_fino(m, i, func(w): return adatto(m, w, q) and not vietata(m, i, w))
	if u < 0:
		m.scrivi("%s non trova mondi" % g.nome, i)
		return
	# la Cantina Ribelle paga solo i mondi non militari
	if not azione and t[4] and not (r.num == 9 and m.c(u).mil):
		credito(g, -1)
	posa(m, i, u, "colonizza")
static func condannato(m: Motore, i: int) -> void:
	## la prima Colonizzazione del Mondo Condannato: trova una casa nuova nel mazzo
	var g: Dictionary = m.S.g[i]
	g.rob.speciale = false
	var limite: int = m.S.mazzo.size() + m.S.scarti.size()
	var viste := []
	var trovata := -1
	while limite > 0 and trovata < 0:
		limite -= 1
		var u: int = m.gira(i)
		if u < 0:
			break
		if adatto(m, u, "p") and m.c(u).pv >= 3:
			trovata = u
		else:
			viste.append(u)
	m.S.scarti.append_array(viste)
	m.togli_da_tableau(i, g.tab[0])
	if trovata >= 0:
		posa(m, i, trovata, "lascia il Mondo Condannato e colonizza")
	credito(g, 2)
	economia(g, 1)
static func consuma(m: Motore, i: int, vende: bool, doppio: bool) -> void:
	var g: Dictionary = m.S.g[i]
	var r: Dictionary = g.rob
	var n: int = r.eco * (2 if doppio else 1)
	var pre: int = g.pre
	m.dai_pv(i, n)
	if vende:
		credito(g, 3 if r.num == 14 else 2)
	if doppio:
		if r.num == 14:
			if g.tab.any(func(u): return m.c(u).t == "m" and m.c(u).g in ["ALIEN", "ANY"]):
				m.dai_prestigio(i, 1)
		else:
			economia(g, 1)
	var t := ["+%d PV" % n]
	if vende:
		t.append("credito %d" % r.cr)
	if doppio and r.num != 14:
		t.append("economia %d" % r.eco)
	if g.pre > pre:
		t.append("+1 prestigio")
	m.scrivi("%s consuma: %s" % [g.nome, ", ".join(t)], i)
	if vende:
		if r.num == 0 and r.speciale:
			r.speciale = false
			r.eq = "x"
		elif r.num == 7 and r.eq == "s":
			r.eq = "V"
static func punti(m: Motore, i: int) -> Dictionary:
	var g: Dictionary = m.S.g[i]
	var carte := 0
	var sei: int = g.rob.posti * g.rob.val
	for u in g.tab:
		var x: Dictionary = m.c(u)
		if x.t == "s" and x.c == 6:
			sei += g.rob.val
		else:
			carte += x.pv
	return {"i": i, "carte": carte, "sei": sei, "pv": g.pv, "pre": g.pre, "ob": 0, "guerra": 0, "tot": carte + sei + g.pv + g.pre, "pari": g.rob.cr + g.rob.eco}
