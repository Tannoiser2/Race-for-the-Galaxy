class_name Motore
extends RefCounted
## Le regole di Race for the Galaxy: gioco base e cinque espansioni.
## Lo stato S è un dizionario che si salva in JSON. Ogni giocatore ha una coda di passi e al massimo una
## decisione aperta (pend): scegliere da min a max voci di un elenco. Così si gioca in contemporanea e
## la stessa decisione va bene per il tavolo, per i telefoni e per la IA.

const PREZZO := {"NOVELTY": 2, "RARE": 3, "GENE": 4, "ALIEN": 5}
const TIPI := ["NOVELTY", "RARE", "GENE", "ALIEN"]
const NOME_TIPO := {"NOVELTY": "Novità", "RARE": "Elementi rari", "GENE": "Geni", "ALIEN": "Tecnologia aliena"}
const AZIONI := ["I5", "I1", "II", "III", "IVs", "IVx", "V"]
const NOME_AZIONE := {"I5": "Esplora +5", "I1": "Esplora +1, +1", "II": "Sviluppa", "III": "Colonizza", "IVs": "Consuma: Commercio", "IVx": "Consuma: 2 x PV", "V": "Produci", "VR": "Produci: Ripara", "P": "Prestigio", "C": "Ricerca"}
const NOME_FASE := {"I": "Esplorazione", "II": "Sviluppo", "III": "Colonizzazione", "IV": "Consumo", "V": "Produzione"}
const ESPANSIONI := {"base": 0, "gs": 1, "rvi": 2, "bow": 3, "aa": 4, "xi": 5}
const OB_PRIMO := {
	"status": [1, "Status galattico", "Primo a giocare uno sviluppo da 6 con PV variabili"],
	"diversita": [1, "Diversità dei sistemi", "Primo ad avere un mondo di ognuno dei quattro tipi di bene"],
	"scoperte": [1, "Scoperte dei Signori", "Primo con almeno tre carte ALIENE"],
	"surplus": [1, "Avanzo di bilancio", "Primo a scartare almeno una carta per il limite di mano"],
	"tenore": [1, "Tenore di vita galattico", "Primo con almeno 5 PV in gettoni"],
	"innovazione": [1, "Guida dell'innovazione", "Primo con un potere in ogni fase, Commercio compreso"],
	"ricchezze": [2, "Ricchezze galattiche", "Primo con almeno quattro beni a fine fase"],
	"elevazione": [2, "Conoscenza dell'Elevazione", "Primo con almeno tre carte ELEVAZIONE"],
	"espansione": [2, "Guida dell'espansione", "Primo con almeno otto carte nel tableau"],
	"prestanza": [3, "Prestanza galattica", "Primo con almeno 2 prestigio e 3 PV in gettoni"],
	"influenza": [3, "Influenza militare", "Primo con tre carte IMPERO o quattro mondi militari"],
	"paceguerra": [3, "Guida di pace o di guerra", "Primo con Militare negativo e due mondi, o con un potere di conquista e due mondi militari"],
}
const OB_PIU := {
	"industria": [1, "Industria più grande", "Almeno 3, e più di tutti: mondi Novità ed Elementi rari", 3],
	"infrastrutture": [1, "Infrastruttura più grande", "Almeno 4, e più di tutti: sviluppi", 4],
	"militare": [1, "Militare più grande", "Almeno 6, e più di tutti: Militare totale", 6],
	"produzione": [1, "Guida della produzione", "Almeno 4, e più di tutti: mondi di produzione", 4],
	"propaganda": [2, "Vantaggio della propaganda", "Almeno 3, e più di tutti: mondi militari Ribelli", 3],
	"ricerca": [2, "Guida della ricerca", "Almeno 3, e più di tutti: carte con poteri di Esplorazione", 3],
	"prestigio": [3, "Prestigio galattico", "Almeno 3, e più di tutti: prestigio", 3],
	"prosperita": [3, "Guida della prosperità", "Almeno 3, e più di tutti: carte con poteri di Consumo", 3],
}
const CATEGORIE := ["Sviluppo con +1 o +2 Militare", "Mondo militare con bonus, difesa 1 o 2", "Mondo con bonus, costo 1 o 2", "Mondo con cromosoma", "Mondo con Tecnologia aliena", "Carta che consuma due o più beni", "Mondo militare con difesa 5 o più", "Sviluppo da 6", "Carta con poteri di conquista"]
const ONDE := {1: [3, 3, 1, 1, 2, 2, 2, 4, 4, 5, 6], 2: [7, 7, 8, 8, 9, 9, 10, 11, 12, 13, 14], 3: [18, 18, 18, 18, 15, 16, 17, 20, 21, 22, 19, 19, 19, 23, 23, 24, 24]}
const FORZA_INV := {1: 0, 2: 1, 3: -1, 4: 2, 5: 3, 6: 4, 7: 0, 8: 1, 9: 2, 10: 3, 11: 4, 12: 5, 13: 6, 14: 7, 15: 103, 16: 104, 17: 105, 18: 3, 19: 4, 20: 5, 21: 6, 22: 7, 23: 8, 24: 9}
const RESPINTA := {2: 22, 3: 28, 4: 33, 5: 39}
const MAX_DRAFT := {"gs": 3, "rvi": 5, "bow": 6}      # giocatori ammessi dal regolamento
const BUSTA := {2: 5, 3: 5, 4: 7, 5: 9, 6: 9}          # carte per busta in The Brink of War; prima sempre 5
const DRAFT_BREVE := 40
const PREMI := {2: [1, 2], 3: [1, 1, 2], 4: [1, 1, 1, 2], 5: [1, 1, 1, 2, 2]}

static var C: Array = []          # dati delle carte
static var IX: Dictionary = {}    # id -> indice
static var NUMERO: Dictionary = {}  # indice del mondo iniziale -> numero stampato

var S: Dictionary = {}
var muto := false                 # nelle simulazioni della IA non scrive il diario

static func carica() -> void:
	if not C.is_empty():
		return
	C = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dati/carte.json"))
	var prog := {}
	for i in C.size():
		var c: Dictionary = C[i]
		IX[c.id] = i
		c.c = int(c.c)
		c.pv = int(c.pv)
		c.i = i
		var F := {}
		for f in c.f:
			F[f] = true
		c.F = F
		c.mil = F.has("MILITARY")
		c.wf = F.has("WINDFALL")
		c.prod = c.g != "" and not c.wf and c.t == "m" and not F.has("NO_PRODUCE")
		c.alieno = c.g == "ALIEN"
		var P := {1: [], 2: [], 3: [], 4: [], 5: []}
		for k in c.p.size():
			var p: Array = c.p[k]
			var d := {}
			for x in p[1]:
				d[x] = true
			P[int(p[0])].append({"k": d, "v": int(p[2]), "n": int(p[3]), "j": k})
		c.P = P
		c.esp = 9
		for l in ["0", "1", "2", "3", "4", "5"]:
			if c.e.has(l):
				c.esp = int(l)
				break
		if F.has("START") and not F.has("PROMO"):
			var e: int = c.esp
			var base: int = {0: 0, 1: 5, 2: 9, 3: 12, 4: 5, 5: 5}[e]
			NUMERO[i] = base + int(prog.get(e, 0))
			prog[e] = int(prog.get(e, 0)) + 1
		elif F.has("PROMO"):
			NUMERO[i] = -6 + int(prog.get("p", 0))
			prog["p"] = int(prog.get("p", 0)) + 1

static func intero(x: Variant) -> Variant:
	## dopo il passaggio in JSON i numeri tornano interi
	if x is float:
		return int(x)
	if x is Array:
		for i in x.size():
			x[i] = intero(x[i])
		return x
	if x is Dictionary:
		for k in x:
			x[k] = intero(x[k])
		return x
	return x

var memo := {}                    # conti già fatti dalla IA per il tableau attuale di ogni giocatore
func copia() -> Motore:
	## per le simulazioni: senza diario e senza replay
	var m := Motore.new()
	var l: Array = S.log
	var st: Array = S.storia
	S.log = []
	S.storia = []
	m.S = S.duplicate(true)
	S.log = l
	S.storia = st
	m.memo = memo.duplicate()
	return m

# ---------------------------------------------------------------- lettura
func c(uid: int) -> Dictionary:
	return C[S.t[uid]]
func nome(uid: int) -> String:
	return C[S.t[uid]].n
func livello() -> int:
	return ESPANSIONI[S.cfg.esp]
func ha(uid: int, f: String) -> bool:
	return C[S.t[uid]].F.has(f)
func attive(i: int) -> Array:
	var g: Dictionary = S.g[i]
	if g.danni.is_empty():
		return g.tab
	return g.tab.filter(func(u): return not g.danni.has(u))
func conta(i: int, f: Callable) -> int:
	var n := 0
	for u in attive(i):
		if f.call(C[S.t[u]]):
			n += 1
	return n
func tipo_mondo(i: int, uid: int) -> String:
	var g: String = C[S.t[uid]].g
	return S.g[i].oort if g == "ANY" else g
func merci(i: int) -> Array:
	## [mondo, carta sotto cui sta, tipo]
	var r := []
	var g: Dictionary = S.g[i]
	for k in g.merci:
		for x in g.merci[k]:
			r.append([int(k), x, tipo_mondo(i, int(k))])
	return r
func n_merci(i: int) -> int:
	var n := 0
	for k in S.g[i].merci:
		n += S.g[i].merci[k].size()
	return n
func poteri(lista: Array, fase: int, chiave: String) -> Array:
	## [uid, potere] dei poteri di quella fase che contengono la chiave
	var r := []
	for u in lista:
		for p in C[S.t[u]].P[fase]:
			if p.k.has(chiave):
				r.append([u, p])
	return r
func somma(lista: Array, fase: int, chiave: String) -> int:
	var n := 0
	for u in lista:
		for p in C[S.t[u]].P[fase]:
			if p.k.has(chiave) and p.k.size() == 1:
				n += p.v
	return n
func usato(i: int, u: int, p: Dictionary) -> int:
	return int(S.g[i].usati.get("%d:%d" % [u, p.j], 0))
func usa(i: int, u: int, p: Dictionary) -> void:
	S.g[i].usati["%d:%d" % [u, p.j]] = usato(i, u, p) + 1
func ordine() -> Array:
	## dal mondo iniziale col numero più basso, in senso orario
	var r := []
	for k in S.g.size():
		r.append((int(S.primo) + k) % S.g.size())
	return r

# ---------------------------------------------------------------- scrittura
func scrivi(t: String, i := -1, u := -1) -> void:
	if muto:
		return
	S.nl = int(S.nl) + 1
	S.log.append({"n": S.nl, "i": i, "t": t, "c": (S.t[u] if u >= 0 else -1)})
	if u >= 0 and i >= 0:
		S.ult = {"i": i, "u": u}
	if S.log.size() > 80:
		S.log = S.log.slice(-80)
func mz(i: int) -> Array:
	## il mazzo da cui pesca un giocatore: col draft ognuno ha il suo
	return S.g[i].mz if S.cfg.get("draft", 0) else S.mazzo
func sg(i: int) -> Array:
	return S.g[i].sg if S.cfg.get("draft", 0) else S.scarti
func gira(i: int) -> int:
	## una carta dal mazzo, rimescolando gli scarti quando serve; -1 se non ce ne sono
	var m := mz(i)
	if m.is_empty():
		var x := sg(i)
		if x.is_empty():
			return -1
		m.append_array(x)
		x.clear()
		mescola(m)
		scrivi("%s ha finito il mazzo: rimescola i suoi scarti" % S.g[i].nome if S.cfg.get("draft", 0) else "Il mazzo è finito: si rimescolano gli scarti")
	return m.pop_back()
func mescola(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := randi() % (i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
func pesca(i: int, n: int) -> Array:
	var r := []
	for k in n:
		var u := gira(i)
		if u < 0:
			break
		S.g[i].mano.append(u)
		r.append(u)
	S.g[i].pescate = int(S.g[i].get("pescate", 0)) + r.size()
	return r
func scarta(i: int, us: Array) -> void:
	for u in us:
		S.g[i].mano.erase(u)
		sg(i).append(u)
func dai_pv(i: int, n: int) -> void:
	if n <= 0:
		return
	S.g[i].pv += n
	S.pv -= n
func dai_prestigio(i: int, n: int) -> void:
	if livello() != 3 or n == 0:
		return
	S.g[i].pre += n
	if S.capo.i == i and n > 0:
		S.capo.sopra += n
	if n < 0:
		if S.capo.i == i:
			S.capo.sopra = max(0, S.capo.sopra + n)
		aggiorna_capo()
func aggiorna_capo() -> void:
	if livello() != 3:
		return
	var mx := 0
	for g in S.g:
		mx = max(mx, g.pre)
	var chi := []
	for i in S.g.size():
		if mx > 0 and S.g[i].pre == mx:
			chi.append(i)
	if chi.size() == 1:
		if S.capo.i != chi[0]:
			S.capo = {"i": chi[0], "sopra": int(S.g[chi[0]].pre_fase), "pari": []}
			scrivi("%s è il nuovo capo del prestigio" % S.g[chi[0]].nome, chi[0])
	else:
		S.capo = {"i": -1, "sopra": 0, "pari": chi}
func metti_bene(i: int, mondo: int) -> bool:
	var u := gira(i)
	if u < 0:
		return false
	var k := str(mondo)
	if not S.g[i].merci.has(k):
		S.g[i].merci[k] = []
	S.g[i].merci[k].append(u)
	return true
func togli_bene(i: int, m: Array) -> void:
	var k := str(m[0])
	S.g[i].merci[k].erase(m[1])
	if S.g[i].merci[k].is_empty():
		S.g[i].merci.erase(k)
	sg(i).append(m[1])
func storia(i: int, u: int, q: String) -> void:
	## per il replay finale: q = "+" carta giocata, "-" tolta, "p" presa a un avversario
	if not muto:
		S.storia.append([S.round, i, S.t[u], q, S.g[i].pv + S.g[i].pre])
func togli_da_tableau(i: int, u: int, scarto := true) -> void:
	var g: Dictionary = S.g[i]
	storia(i, u, "-")
	g.tab.erase(u)
	g.danni.erase(u)
	var k := str(u)
	if g.merci.has(k):
		sg(i).append_array(g.merci[k])
		g.merci.erase(k)
	if ha(u, "START_SAVE"):
		sg(i).append_array(g.sotto)
		g.sotto = []
	if scarto:
		sg(i).append(u)

# ---------------------------------------------------------------- preparazione
func nuova(cfg: Dictionary, giocatori: Array) -> void:
	## cfg: esp, obiettivi, conquiste, invasione, due, promo. giocatori: {nome, uid, ia, liv}
	carica()
	S = {"cfg": cfg, "t": [], "mazzo": [], "scarti": [], "pv": 0, "round": 0, "fase": "", "agenda": [], "g": [], "log": [], "nl": 0,
		"primo": 0, "capo": {"i": -1, "sopra": 0, "pari": []}, "ob": {}, "tk": [], "inv": {}, "fine": false, "eventi": 0, "storia": [], "fasi": [], "rivelate": false}
	var n := giocatori.size()
	# le decisioni partono da un numero diverso a ogni partita: le risposte vecchie rimaste nella stanza non valgono più
	var base_nd := (randi() % 900000) * 1000
	var lv: int = ESPANSIONI[cfg.esp]
	cfg.obiettivi = cfg.get("obiettivi", false) and lv in [1, 2, 3]
	cfg.conquiste = cfg.get("conquiste", false) and lv in [2, 3]
	cfg.invasione = cfg.get("invasione", false) and lv == 5
	cfg.robot = cfg.get("robot", false) and n == 2 and lv <= 3
	if cfg.robot:
		# solitario: regole da due esperti, senza obiettivi né conquiste
		cfg.due = true
		cfg.obiettivi = false
		cfg.conquiste = false
		cfg.promo = false
	cfg.due = cfg.get("due", false) and n == 2
	cfg.draft = int(cfg.get("draft", 0)) if not cfg.robot and n <= MAX_DRAFT.get(cfg.esp, 0) else 0
	# le espansioni 1-3 si sommano, Alien Artifacts e Xeno Invasion si usano col solo gioco base
	var catena := [0]
	if lv <= 3:
		catena = range(0, lv + 1)
	else:
		catena = [0, lv]
	var partenze := []
	for c in C:
		var q := 0
		if c.F.has("PROMO"):
			if cfg.get("promo", false):
				partenze.append(c.i)
			continue
		for l in catena:
			q += int(c.e.get(str(l), 0))
		if c.F.has("START"):
			if q > 0:
				partenze.append(c.i)
			continue
		for k in q:
			S.t.append(c.i)
			S.mazzo.append(S.t.size() - 1)
	for d in giocatori:
		S.g.append({"nome": d.nome, "uid": d.get("uid", ""), "ia": d.get("ia", false), "liv": d.get("liv", 2), "col": d.get("col", S.g.size()), "mano": [], "tab": [], "merci": {}, "pv": 0, "pre": 0, "pre_fase": 0,
			"sotto": [], "az": [], "extra": "", "extra_su": "", "speciale": false, "inizio": [], "usati": {}, "coda": [], "pend": null, "nd": base_nd, "danni": [], "premi": 0, "contrib": 0, "oort": "NOVELTY",
			"ob": [], "g3": 0, "prod": [], "posati": [], "mt": 0, "mtx": 0, "sc": 0, "bonus": 0, "colonizzato": 0, "pescate": 0, "stat": []})
	if cfg.draft:
		for g in S.g:
			g.mz = []
			g.sg = []
			g.auto = g.ia
	if cfg.robot:
		S.g[1].ia = true
		S.g[1].rob = {}
	S.pv = 12 * n + (5 if lv == 3 else 0)
	S.pv0 = S.pv
	mescola(partenze)
	var doppia: bool = lv >= 2 or cfg.draft > 0
	var rosse := partenze.filter(func(i): return C[i].F.has("START_RED"))
	var blu := partenze.filter(func(i): return C[i].F.has("START_BLUE"))
	var resto := []
	var offerte := []
	for k in n:
		if doppia:
			offerte.append([rosse.pop_back(), blu.pop_back()])
		else:
			offerte.append([partenze.pop_back()])
	resto = (rosse + blu) if doppia else partenze
	for i in resto:
		S.t.append(i)
		S.mazzo.append(S.t.size() - 1)
	mescola(S.mazzo)
	if cfg.obiettivi:
		var a := []
		var b := []
		for k in OB_PRIMO:
			if OB_PRIMO[k][0] <= lv and (k != "paceguerra" or cfg.conquiste):
				a.append(k)
		for k in OB_PIU:
			if OB_PIU[k][0] <= lv:
				b.append(k)
		mescola(a)
		mescola(b)
		for k in a.slice(0, 4):
			S.ob[k] = {"pr": true, "di": []}
		for k in b.slice(0, 2):
			S.ob[k] = {"pr": false, "di": -1, "val": 0}
	if cfg.invasione:
		var w := {}
		for o in [1, 2, 3]:
			w[o] = ONDE[o].duplicate()
			mescola(w[o])
		var q: int = 2 if cfg.due else 2 * n
		S.inv = {"mazzo": w[3] + w[2].slice(0, q) + w[1].slice(0, q), "scarti": [], "respinta": RESPINTA[clampi(n, 2, 5)], "sconfitte": 0, "pile": {}, "vista": [], "fine": ""}
	for i in n:
		var us := []
		for x in offerte[i]:
			S.t.append(x)
			us.append(S.t.size() - 1)
		S.g[i].partenze = us
		if S.g[i].has("rob"):
			# il robot non sceglie: gli tocca un mondo a caso
			mescola(us)
			if cfg.get("mondo_robot", "") != "":
				S.t[us[0]] = IX[cfg.mondo_robot]
			if us.size() > 1:
				S.g[i].scartata = us[1]
				S.g[i].partenze = [us[0]]
			continue
		if not cfg.draft:
			pesca(i, 6)
			S.g[i].coda.append(["avvio"])
	S.agenda = [["draft_giro"]] if cfg.draft else [["avvio_fine"]]
	if cfg.draft:
		S.fase = "draft"
		var x := draft_carte(0)
		var q: int = S.mazzo.size()
		S.dr = {"giro": 0, "giri": 0, "buste": [], "k": 0}
		var prese := 0
		while x > 0:
			S.dr.giri += 1
			q -= x * n
			prese += x
			x = draft_carte(prese, q)
	avanza()

# ---------------------------------------------------------------- draft
func draft_carte(prese: int, resto := -1) -> int:
	## quante carte ha ogni busta del prossimo giro; 0 = il draft è finito
	var n: int = S.g.size()
	if resto < 0:
		resto = S.mazzo.size()
	if S.cfg.draft == 2 and prese >= DRAFT_BREVE:
		return 0
	var k: int = BUSTA[n] if livello() == 3 else 5
	if resto >= k * n:
		return k
	# in The Brink of War l'ultimo giro usa anche il resto
	return resto / n if livello() == 3 else 0
func a_draft_giro() -> void:
	var k := draft_carte(S.g[0].mz.size())
	if k == 0:
		draft_fine()
		return
	S.dr.giro += 1
	S.dr.buste = []
	for i in S.g.size():
		var b := []
		for z in k:
			b.append(S.mazzo.pop_back())
		S.dr.buste.append(b)
	draft_chiedi()
func draft_verso() -> int:
	return 1 if int(S.dr.giro) % 2 == 1 else -1
func draft_chiedi() -> void:
	for g in S.g:
		g.coda.append(["draft"])
	S.agenda.push_front(["draft_passa"])
func p_draft(i: int) -> void:
	var g: Dictionary = S.g[i]
	var b: Array = S.dr.buste[i]
	if b.size() == 1 or g.auto:
		g.presa = b[0] if b.size() == 1 else IA.draft(self, i, b)
		return
	var n: int = S.g.size()
	var a: String = S.g[(i + draft_verso() + n) % n].nome
	chiedi(i, "draft", "Draft, giro %d di %d: scegli una carta, le altre passano a %s" % [S.dr.giro, S.dr.giri, a], b.map(func(u): return {"id": u, "c": u}), 0, 1, {"passa": "Completa la IA"})
func r_draft(i: int, _d: Dictionary, sc: Array) -> void:
	if sc.is_empty():
		S.g[i].auto = true
		S.g[i].presa = IA.draft(self, i, S.dr.buste[i])
	else:
		S.g[i].presa = sc[0].id
func a_draft_passa() -> void:
	var n: int = S.g.size()
	var nuove := []
	nuove.resize(n)
	for i in n:
		var g: Dictionary = S.g[i]
		S.dr.buste[i].erase(g.presa)
		g.mz.append(g.presa)
		g.erase("presa")
		nuove[(i + draft_verso() + n) % n] = S.dr.buste[i]
	S.dr.buste = nuove
	if nuove[0].is_empty():
		S.agenda.push_front(["draft_giro"])
	else:
		draft_chiedi()
func draft_fine() -> void:
	S.fuori = S.mazzo.size()          # le carte avanzate escono dal gioco
	S.mazzo = []
	S.erase("dr")
	S.fase = ""
	for i in S.g.size():
		mescola(S.g[i].mz)
		scrivi("%s ha un mazzo di %d carte" % [S.g[i].nome, S.g[i].mz.size()], i)
		pesca(i, 6)
		S.g[i].coda.append(["avvio"])
	S.agenda.append(["avvio_fine"])

func p_avvio(i: int) -> void:
	var g: Dictionary = S.g[i]
	if g.partenze.size() > 1:
		var o := []
		for u in g.partenze:
			o.append({"id": u, "c": u, "t": nome(u)})
		chiedi(i, "partenza", "Scegli il tuo mondo iniziale", o, 1, 1)
	else:
		r_partenza(i, {}, [{"id": g.partenze[0]}])
func r_partenza(i: int, _d: Dictionary, sc: Array) -> void:
	var g: Dictionary = S.g[i]
	var u: int = sc[0].id
	for x in g.partenze:
		if x != u:
			S.g[i]["scartata"] = x
	g.partenze = [u]
	var q := 3 if ha(u, "STARTHAND_3") else 2
	chiedi_mano(i, "avvio_scarto", "Scarta %d carte dalla mano iniziale" % q, q, q)
func r_avvio_scarto(i: int, _d: Dictionary, sc: Array) -> void:
	var g: Dictionary = S.g[i]
	scarta(i, ids(sc))
	if ha(g.partenze[0], "START_SAVE"):
		chiedi_mano(i, "salva_avvio", "Metti 1 carta sotto %s" % nome(g.partenze[0]), 1, 1)
func r_salva_avvio(i: int, _d: Dictionary, sc: Array) -> void:
	S.g[i].mano.erase(sc[0].id)
	S.g[i].sotto.append(sc[0].id)
func a_avvio_fine() -> void:
	var mn := 999
	for i in S.g.size():
		var g: Dictionary = S.g[i]
		var u: int = g.partenze[0]
		g.tab.append(u)
		storia(i, u, "+")
		if g.has("scartata"):
			if S.cfg.get("draft", 0):
				sg(i).append(g.scartata)
			else:
				S.mazzo.append(g.scartata)
			g.erase("scartata")
		g.num = NUMERO.get(S.t[u], 50)
		g.erase("partenze")
		if ha(u, "WINDFALL") and not g.has("rob"):
			metti_bene(i, u)
		if g.num < mn:
			mn = g.num
			S.primo = i
		scrivi("%s parte da %s" % [g.nome, nome(u)], i, u)
	mescola(S.mazzo)
	for i in S.g.size():
		if S.g[i].has("rob"):
			Robot.prepara(self, i, int(S.cfg.get("diff", 2)))
	S.agenda.append(["inizio_round"])

# ---------------------------------------------------------------- macchina delle decisioni
func ids(sc: Array) -> Array:
	return sc.map(func(o): return o.id)
func chiedi(i: int, k: String, tit: String, opz: Array, mn: int, mx: int, ctx := {}) -> void:
	mx = mini(mx, opz.size())
	mn = mini(mn, mx)
	var d := {"k": k, "tit": tit, "opz": opz, "min": mn, "max": mx}
	d.merge(ctx)
	if opz.is_empty() or (mn == mx and mn == opz.size() and not ctx.get("mostra", false)):
		call("r_" + k, i, d, opz)
		return
	S.g[i].nd = int(S.g[i].nd) + 1
	d.nd = S.g[i].nd
	S.g[i].pend = d
func chiedi_mano(i: int, k: String, tit: String, mn: int, mx: int, ctx := {}) -> void:
	var o := []
	for u in S.g[i].mano:
		if u != ctx.get("tranne", -1):
			o.append({"id": u, "c": u})
	ctx["mano"] = true
	chiedi(i, k, tit, o, mn, mx, ctx)
func valida(i: int, sc: Array) -> bool:
	var d: Variant = S.g[i].pend
	if d == null or sc.size() < d.min or sc.size() > d.max:
		return false
	var visti := {}
	for x in sc:
		if visti.has(x) or x < 0 or x >= d.opz.size():
			return false
		visti[x] = true
	match d.get("vinc", ""):
		"azioni":
			var a := 0
			for x in sc:
				if not d.opz[x].id in ["P", "C"]:
					a += 1
			return a == d.serve and sc.size() - a <= 1
		"diversi":
			var t := {}
			for x in sc:
				t[d.opz[x].id[2]] = true
			return t.size() == sc.size()
	return true
func rispondi(i: int, sc: Array) -> bool:
	if not valida(i, sc):
		return false
	var d: Dictionary = S.g[i].pend
	S.g[i].pend = null
	call("r_" + d.k, i, d, sc.map(func(x): return d.opz[x]))
	avanza()
	return true
func avanza() -> void:
	while true:
		var attesa := false
		for i in ordine():
			var g: Dictionary = S.g[i]
			while g.pend == null and not g.coda.is_empty():
				var p: Array = g.coda.pop_front()
				callv("p_" + p[0], [i] + p.slice(1))
			if g.pend != null:
				attesa = true
		if attesa or S.agenda.is_empty():
			return
		var a: Array = S.agenda.pop_front()
		callv("a_" + a[0], a.slice(1))
func davanti(i: int, passi: Array) -> void:
	S.g[i].coda = passi + S.g[i].coda
func a_tutti(passi: Array) -> void:
	for g in S.g:
		if not g.has("rob"):
			g.coda.append_array(passi.duplicate(true))

# ---------------------------------------------------------------- round
func a_inizio_round() -> void:
	S.round += 1
	S.fase = ""
	S.fasi = []
	S.rivelate = false
	if S.cfg.invasione:
		S.inv.vista = []
	scrivi("Round %d" % S.round)
	if livello() == 3 and S.round > 1:
		if S.capo.i >= 0:
			var i: int = S.capo.i
			dai_pv(i, 1)
			if S.capo.sopra > 0:
				pesca(i, 1)
				if S.g[i].has("rob"):
					Robot.credito(S.g[i], 1)
				S.capo.sopra = 0
				scrivi("Il capo del prestigio %s riceve 1 PV e pesca 1 carta" % S.g[i].nome, i)
			else:
				scrivi("Il capo del prestigio %s riceve 1 PV" % S.g[i].nome, i)
		else:
			for i in S.capo.pari:
				dai_pv(i, 1)
				scrivi("%s è in testa a pari prestigio e riceve 1 PV" % S.g[i].nome, i)
		controlla_obiettivi("")
	for g in S.g:
		g.az = []
		g.extra = ""
		g.extra_su = ""
		g.posati = []
	var ultimi := []
	if S.cfg.get("robot", false):
		S.g[1].rob.dadi = []
	for i in ordine():
		var ultimo: bool = attive(i).any(func(u): return ha(u, "SELECT_LAST"))
		if S.cfg.get("robot", false):
			if S.g[i].has("rob"):
				S.g[i].rob.caso = []
				S.agenda.append(["rob_dadi", i])
				continue
			if ultimo:
				# chi sceglie per ultimo vede prima i dadi del robot
				Robot.tira(self, 1)
				ultimo = false
		if ultimo and S.g.size() > 1:
			ultimi.append(i)
		else:
			S.g[i].coda.append(["azione"])
	if not ultimi.is_empty():
		S.agenda.append(["azione_ultimi", ultimi])
	S.agenda.append(["rivela"])
func a_azione_ultimi(chi: Array) -> void:
	S.vedono = chi
	for i in chi:
		S.g[i].coda.append(["azione"])
func a_rob_dadi(i: int) -> void:
	Robot.scegli(self, i)
func a_rob_fase(f: String, k: int) -> void:
	for i in S.g.size():
		if S.g[i].has("rob"):
			Robot.fase(self, i, f, k)
func p_azione(i: int) -> void:
	var g: Dictionary = S.g[i]
	var o := []
	var L := AZIONI.duplicate()
	if S.cfg.due:
		L = ["I5", "I1", "II", "II", "III", "III", "IVs", "IVx", "V"]
	if S.cfg.invasione:
		L.append("VR")
	for a in L:
		o.append({"id": a, "az": a, "t": NOME_AZIONE[a]})
	var serve := 2 if S.cfg.due else 1
	var extra := 0
	if livello() == 3 and not g.speciale:
		extra = 1
		if g.pre > 0:
			o.append({"id": "P", "az": "P", "t": "Bonus Prestigio (costa 1 prestigio)"})
		o.append({"id": "C", "az": "P", "t": "Ricerca"})
	chiedi(i, "azione", "Scegli %s" % ("due azioni" if serve == 2 else "la tua azione"), o, serve, serve + extra, {"vinc": "azioni", "serve": serve})
func r_azione(i: int, _d: Dictionary, sc: Array) -> void:
	var g: Dictionary = S.g[i]
	for o in sc:
		if o.id in ["P", "C"]:
			g.extra = o.id
		else:
			g.az.append(o.id)
	if g.extra == "P":
		var o := []
		for a in g.az:
			if not o.any(func(x): return x.id == a) and a != "VR":
				o.append({"id": a, "az": a, "t": NOME_AZIONE[a]})
		if o.is_empty():
			g.extra = ""
		else:
			chiedi(i, "extra_su", "Su quale azione usi il bonus Prestigio?", o, 1, 1)
func r_extra_su(i: int, _d: Dictionary, sc: Array) -> void:
	S.g[i].extra_su = sc[0].id
func fase_di(a: String) -> String:
	return {"I5": "I", "I1": "I", "II": "II", "III": "III", "IVs": "IV", "IVx": "IV", "V": "V", "VR": "V"}[a]
func a_rivela() -> void:
	S.rivelate = true
	S.erase("vedono")
	var quante := {"I": 0, "II": 0, "III": 0, "IV": 0, "V": 0}
	for i in S.g.size():
		var g: Dictionary = S.g[i]
		var mie := {}
		for a in g.az:
			var f := fase_di(a)
			mie[f] = int(mie.get(f, 0)) + 1
		for f in mie:
			quante[f] = maxi(quante[f], mie[f] if f in ["II", "III"] else 1)
		var t := " e ".join(g.az.map(func(a): return NOME_AZIONE[a]))
		if g.extra == "P":
			t += " con bonus Prestigio"
			g.speciale = true
			dai_prestigio(i, -1)
		elif g.extra == "C":
			t += " con Ricerca"
		scrivi("%s: %s" % [g.nome, t], i)
	if S.cfg.invasione and S.round == 1:
		quante.III = 1
	for i in ordine():
		if S.g[i].extra == "C":
			S.agenda.append(["cerca", i])
	for f in ["I", "II", "III", "IV", "V"]:
		for k in quante[f]:
			S.fasi.append(f)
			S.agenda.append(["fase", f, k])
	S.agenda.append(["fine_round"])
func a_cerca(i: int) -> void:
	var o := []
	for k in 9:
		if k < 8 or S.cfg.conquiste:
			o.append({"id": k, "t": CATEGORIE[k]})
	chiedi(i, "cerca", "Ricerca: che carta cerchi?", o, 1, 1)
func combacia(k: int, x: Dictionary) -> bool:
	match k:
		0:
			if x.t != "s":
				return false
			for p in x.P[3]:
				if p.k.has("EXTRA_MILITARY") and p.k.size() == 1 and p.v in [1, 2]:
					return true
			return false
		1: return x.t == "m" and x.mil and x.wf and x.c in [1, 2]
		2: return x.t == "m" and not x.mil and x.wf and x.c in [1, 2]
		3: return x.F.has("CHROMO")
		4: return x.t == "m" and x.g in ["ALIEN", "ANY"]
		5:
			for p in x.P[4]:
				for w in p.k:
					if w in ["CONSUME_TWO", "CONSUME_3_DIFF", "CONSUME_N_DIFF", "CONSUME_ALL"] and not p.k.has("DISCARD_HAND"):
						return true
				if p.n > 1 and not p.k.has("DISCARD_HAND"):
					return true
			return false
		6: return x.t == "m" and x.mil and x.c >= 5
		7: return x.t == "s" and x.c == 6
		8:
			for p in x.P[3]:
				for w in p.k:
					if w.begins_with("TAKEOVER") or w == "PREVENT_TAKEOVER":
						return true
	return false
func r_cerca(i: int, _d: Dictionary, sc: Array) -> void:
	scrivi("%s cerca: %s" % [S.g[i].nome, CATEGORIE[sc[0].id]], i)
	cerca_ancora(i, sc[0].id, [], 0)
func cerca_ancora(i: int, k: int, viste: Array, trovate: int) -> void:
	var limite: int = mz(i).size() + sg(i).size()
	while limite > 0:
		limite -= 1
		var u := gira(i)
		if u < 0:
			break
		if combacia(k, c(u)):
			if trovate == 1:
				cerca_fine(i, u, viste)
			else:
				chiedi(i, "cerca_tieni", "Trovata: %s" % nome(u), [{"id": 1, "c": u, "t": "Tieni %s" % nome(u)}, {"id": 0, "t": "Continua: la prossima la devi tenere"}], 1, 1, {"cat": k, "u": u, "viste": viste})
			return
		viste.append(u)
	sg(i).append_array(viste)
	S.g[i].extra = ""
	scrivi("La ricerca di %s non trova nulla" % S.g[i].nome, i)
func r_cerca_tieni(i: int, d: Dictionary, sc: Array) -> void:
	if sc[0].id == 1:
		cerca_fine(i, d.u, d.viste)
	else:
		d.viste.append(d.u)
		cerca_ancora(i, d.cat, d.viste, 1)
func cerca_fine(i: int, u: int, viste: Array) -> void:
	sg(i).append_array(viste)
	S.g[i].mano.append(u)
	S.g[i].speciale = true
	scrivi("%s prende %s" % [S.g[i].nome, nome(u)], i, u)

func a_fase(f: String, k: int) -> void:
	S.fase = f
	for i in S.g.size():
		var g: Dictionary = S.g[i]
		g.inizio = attive(i).duplicate() if not g.has("rob") else []
		g.usati = {}
		g.pre_fase = 0
		g.prod = []
		g.prodotti = []
		g.mt = 0
		g.mtx = 0
		g.sc = 0
		g.bonus = 0
		g.preb = 0
		g.colonizzato = 0
		g.posato = -1
		g.capre = g.pre
		var mie: int = g.az.filter(func(a): return fase_di(a) == f).size()
		if mie > k:
			g.bonus = 1
			if g.extra == "P" and k == 0 and fase_di(g.extra_su) == f:
				g.preb = 1
	scrivi("Fase %s: %s" % [f, NOME_FASE[f]])
	match f:
		"I": a_tutti([["esp_prestigio"], ["esp_pesca"]])
		"II":
			a_tutti([["svil_inizio"], ["svil_scegli"]])
			S.agenda.push_front(["svil_rivela"])
			S.agenda.insert(1, ["rob_fase", f, k])
			S.agenda.insert(2, ["fine_fase"])
			return
		"III":
			a_tutti([["col_inizio"], ["col_scegli"]])
			S.agenda.push_front(["col_rivela"])
			S.agenda.insert(1, ["tk_avvia"])
			S.agenda.insert(2, ["rob_fase", f, k])
			S.agenda.insert(3, ["fine_fase"])
			return
		"IV": a_tutti([["cons_oort"], ["cons_vendi"], ["cons_auto"], ["cons_giro"]])
		"V":
			a_tutti([["cons_oort"], ["prod_contributo"], ["prod_auto"], ["prod_bonus"], ["prod_ripara"], ["prod_scarti"], ["prod_pesca"]])
			S.agenda.push_front(["prod_fine"])
			S.agenda.insert(1, ["rob_fase", f, k])
			S.agenda.insert(2, ["fine_fase"])
			return
	S.agenda.push_front(["fine_fase"])
	S.agenda.push_front(["rob_fase", f, k])
func a_fine_fase() -> void:
	for g in S.g:
		g.pre_fase = maxi(0, g.pre - int(g.get("capre", g.pre)))
	aggiorna_capo()
	controlla_obiettivi(S.fase)

# ---------------------------------------------------------------- I: Esplorazione
func p_esp_prestigio(i: int) -> void:
	for x in poteri(S.g[i].inizio, 1, "DISCARD_PRESTIGE"):
		davanti(i, [["esp_prestigio2", x[0]]])
func p_esp_prestigio2(i: int, u: int) -> void:
	chiedi_mano(i, "esp_prestigio2", "%s: puoi scartare 1 carta per 1 prestigio" % nome(u), 0, 1)
func r_esp_prestigio2(i: int, _d: Dictionary, sc: Array) -> void:
	if not sc.is_empty():
		scarta(i, ids(sc))
		dai_prestigio(i, 1)
func p_esp_pesca(i: int) -> void:
	var g: Dictionary = S.g[i]
	var n := 2 + somma(g.inizio, 1, "DRAW")
	for x in poteri(g.inizio, 1, "PER_REBEL_MILITARY"):
		n += conta(i, func(c): return c.mil and c.F.has("REBEL") and c.t == "m")
	var k := 1 + somma(g.inizio, 1, "KEEP")
	var mix: bool = livello() == 5 or not poteri(g.inizio, 1, "DISCARD_ANY").is_empty()
	if g.az.has("I5"):
		n += 5
	if g.az.has("I1"):
		n += 1
		k += 1
	if g.preb:
		n += 6
		k += 1
		mix = true
	if mix:
		var r := pesca(i, n)
		chiedi_mano(i, "esp_mix", "Esplorazione: hai pescato %d carte, scartane %d dalla mano" % [r.size(), r.size() - k], r.size() - k, r.size() - k, {"nuove": r})
	else:
		var o := []
		for q in n:
			var u := gira(i)
			if u >= 0:
				o.append({"id": u, "c": u})
		g.viste = o.size()
		chiedi(i, "esp_tieni", "Esplorazione: tieni %d %s su %d" % [k, "carta" if k == 1 else "carte", o.size()], o, k, k, {"nuove": o.map(func(x): return x.id)})
func r_esp_mix(i: int, d: Dictionary, sc: Array) -> void:
	scarta(i, ids(sc))
	scrivi("%s esplora: pesca %d carte e ne scarta %d" % [S.g[i].nome, d.nuove.size(), sc.size()], i)
func r_esp_tieni(i: int, d: Dictionary, sc: Array) -> void:
	var t := ids(sc)
	for u in d.nuove:
		if t.has(u):
			S.g[i].mano.append(u)
		else:
			sg(i).append(u)
	scrivi("%s esplora: guarda %d carte e ne tiene %d" % [S.g[i].nome, d.nuove.size(), t.size()], i)

# ---------------------------------------------------------------- II: Sviluppo
func p_svil_inizio(i: int) -> void:
	pesca(i, somma(S.g[i].inizio, 2, "DRAW"))
	pesca_poi_scarta(i, poteri(S.g[i].inizio, 2, "EXPLORE"))
func pesca_poi_scarta(i: int, L: Array) -> void:
	if L.is_empty():
		return
	for x in L:
		pesca(i, x[1].v)
	davanti(i, [["scarta_n", L.size(), "Hai pescato: scarta %s dalla mano" % ("1 carta" if L.size() == 1 else "%d carte" % L.size())]])
func p_scarta_n(i: int, n: int, t: String) -> void:
	chiedi_mano(i, "scarta_n", t, n, n)
func r_scarta_n(i: int, _d: Dictionary, sc: Array) -> void:
	scarta(i, ids(sc))
func costo_svil(i: int, idx: int) -> int:
	var g: Dictionary = S.g[i]
	return maxi(0, C[idx].c - somma(g.inizio, 2, "REDUCE") - (3 if g.preb else g.bonus) - g.sc)
func riduttori(i: int, fase: int, idx: int) -> Array:
	## poteri facoltativi ancora usabili per pagare meno: [uid, potere, sconto, testo, tipo]
	var g: Dictionary = S.g[i]
	var r := []
	for u in g.inizio:
		if not g.tab.has(u):
			continue
		for p in C[S.t[u]].P[fase]:
			if usato(i, u, p) > 0:
				continue
			if fase == 2 and p.k.has("DISCARD_REDUCE"):
				r.append([u, p, p.v, "Scarta %s: paghi %d in meno" % [nome(u), p.v], "tab"])
			elif fase == 2 and p.k.has("CONSUME_RARE") and merci(i).any(func(m): return m[2] == "RARE"):
				r.append([u, p, p.v, "%s: scarta un bene Elementi rari, paghi %d in meno" % [nome(u), p.v], "RARE"])
			elif fase == 3 and p.k.has("REDUCE_ZERO") and not C[idx].alieno and C[idx].g != "ANY":
				r.append([u, p, 99, "Scarta %s: costo 0" % nome(u), "tab"])
			elif fase == 3 and p.k.has("REDUCE") and p.k.has("CONSUME_GENE") and merci(i).any(func(m): return m[2] == "GENE"):
				r.append([u, p, p.v, "%s: scarta un bene Geni, paghi %d in meno" % [nome(u), p.v], "GENE"])
	return r
func max_sconto(i: int, fase: int, idx: int) -> int:
	var n := 0
	var beni := {}
	for m in merci(i):
		beni[m[2]] = int(beni.get(m[2], 0)) + 1
	for r in riduttori(i, fase, idx):
		if r[4] == "tab":
			n += r[2]
		elif int(beni.get(r[4], 0)) > 0:
			beni[r[4]] -= 1
			n += r[2]
	return n
func svil_possibili(i: int) -> Array:
	var g: Dictionary = S.g[i]
	var miei := {}
	for u in g.tab:
		miei[S.t[u]] = true
	return g.mano.filter(func(u):
		var x: Dictionary = c(u)
		return x.t == "s" and not miei.has(x.i) and costo_svil(i, x.i) - max_sconto(i, 2, x.i) <= g.mano.size() - 1)
func p_svil_scegli(i: int) -> void:
	var o := []
	for u in svil_possibili(i):
		o.append({"id": u, "c": u, "costo": costo_svil(i, S.t[u])})
	S.g[i].posa = -1
	if o.is_empty():
		return
	chiedi(i, "posa", "Sviluppo: scegli una carta da giocare, o passa", o, 0, 1, {"mano": true, "passa": "Non sviluppo"})
func r_posa(i: int, _d: Dictionary, sc: Array) -> void:
	S.g[i].posa = sc[0].id if not sc.is_empty() else -1
func a_svil_rivela() -> void:
	for i in ordine():
		var u: int = S.g[i].get("posa", -1)
		if u >= 0:
			S.g[i].coda.append(["paga", u, 2, {}])
func p_paga(i: int, u: int, fase: int, via: Dictionary) -> void:
	## via: per i mondi, come lo si paga (potere "paga per i militari")
	var g: Dictionary = S.g[i]
	var idx: int = S.t[u]
	var costo: int = costo_svil(i, idx) if fase == 2 else costo_mondo(i, idx, via)
	var mano: int = g.mano.size() - (1 if g.mano.has(u) else 0)
	if costo > 0:
		var rr := riduttori(i, fase, idx)
		if not rr.is_empty():
			var o := []
			for r in rr:
				if costo - r[2] - 0 <= mano or costo > mano:
					o.append({"id": [r[0], r[1].j, r[2], r[4]], "t": r[3], "c": r[0]})
			if costo <= mano:
				o.append({"id": null, "t": "Paga %d %s" % [costo, "carta" if costo == 1 else "carte"]})
			chiedi(i, "riduci", "%s costa %d: usi un potere per pagare meno?" % [nome(u), costo], o, 1, 1, {"u": u, "fase": fase, "via": via, "mostra": true})
			return
	paga_ora(i, u, fase, via, costo)
func r_riduci(i: int, d: Dictionary, sc: Array) -> void:
	var x: Variant = sc[0].id
	var fase: int = d.fase
	if x == null:
		var idx: int = S.t[d.u]
		paga_ora(i, d.u, fase, d.via, costo_svil(i, idx) if fase == 2 else costo_mondo(i, idx, d.via))
		return
	for p in c(x[0]).P[fase]:
		if p.j == x[1]:
			usa(i, x[0], p)
	S.g[i].sc += x[2]
	if x[3] == "tab":
		togli_da_tableau(i, x[0])
		scrivi("%s scarta %s" % [S.g[i].nome, nome(x[0])], i, x[0])
	else:
		scarta_bene_tipo(i, x[3])
	davanti(i, [["paga", d.u, fase, d.via]])
func scarta_bene_tipo(i: int, tipo: String) -> void:
	var L := merci(i).filter(func(m): return tipo == "ANY" or m[2] == tipo)
	chiedi(i, "scarta_bene", "Quale bene scarti?", opz_merci(L), 1, 1)
func r_scarta_bene(i: int, _d: Dictionary, sc: Array) -> void:
	if not sc.is_empty():
		togli_bene(i, sc[0].id)
static func ncarte(n: int) -> String:
	return "1 carta" if n == 1 else "%d carte" % n
func opz_merci(L: Array) -> Array:
	return L.map(func(m): return {"id": m, "c": m[0], "bene": m[2], "t": "%s su %s" % [NOME_TIPO[m[2]], nome(m[0])]})
func paga_ora(i: int, u: int, fase: int, via: Dictionary, costo: int) -> void:
	if costo <= 0:
		pagato(i, u, fase, via, [])
		return
	chiedi_mano(i, "pagamento", "Paga %s: scarta %s" % [nome(u), "1 carta" if costo == 1 else "%d carte" % costo], costo, costo, {"tranne": u, "u": u, "fase": fase, "via": via})
func r_pagamento(i: int, d: Dictionary, sc: Array) -> void:
	pagato(i, d.u, d.fase, d.via, ids(sc))
func pagato(i: int, u: int, fase: int, via: Dictionary, us: Array) -> void:
	var g: Dictionary = S.g[i]
	scarta(i, us)
	if not us.is_empty() and not poteri(g.inizio, fase, "SAVE_COST").is_empty():
		davanti(i, [["salva_carta", us]])
	if fase == 2:
		posa_sviluppo(i, u, us.size())
	else:
		posa_mondo(i, u, {"pagato": us.size(), "via": via})
func p_salva_carta(i: int, us: Array) -> void:
	chiedi(i, "salva_carta", "Quale carta del pagamento metti da parte?", us.map(func(u): return {"id": u, "c": u}), 1, 1)
func r_salva_carta(i: int, _d: Dictionary, sc: Array) -> void:
	sg(i).erase(sc[0].id)
	S.g[i].sotto.append(sc[0].id)
func posa_sviluppo(i: int, u: int, spesa: int) -> void:
	var g: Dictionary = S.g[i]
	var x := c(u)
	g.mano.erase(u)
	g.tab.append(u)
	storia(i, u, "+")
	g.posati.append(u)
	S.eventi += 1
	scrivi("%s sviluppa %s (paga %d)" % [g.nome, x.n, spesa], i, u)
	if x.F.has("PRESTIGE"):
		dai_prestigio(i, 1)
	for y in g.inizio:
		for p in c(y).P[2]:
			if p.k.has("DRAW_AFTER"):
				pesca(i, p.v)
			elif p.k.has("PRESTIGE") or (p.k.has("PRESTIGE_REBEL") and x.F.has("REBEL")) or (p.k.has("PRESTIGE_SIX") and x.c == 6):
				dai_prestigio(i, 1)

# ---------------------------------------------------------------- III: Colonizzazione
func militare(lista: Array) -> int:
	## Militare totale: conta il negativo, non quello specializzato né il temporaneo
	var n := 0
	var per := {}
	for u in lista:
		for p in C[S.t[u]].P[3]:
			if not p.k.has("EXTRA_MILITARY"):
				continue
			var k: Dictionary = p.k
			if k.size() == 1:
				n += p.v
			elif k.has("XENO") or k.has("DISCARD"):
				continue
			elif k.has("PER_MILITARY"):
				n += p.v * quanti(lista, "m")
			elif k.has("PER_CHROMO"):
				n += p.v * quanti(lista, "c")
			elif k.has("PER_IMPERIUM"):
				n += p.v * quanti(lista, "i")
			elif k.has("PER_REBEL_MILITARY"):
				n += p.v * quanti(lista, "r")
			elif k.has("IF_IMPERIUM") and quanti(lista, "i") > 0:
				n += p.v
	return n
func quanti(lista: Array, q: String) -> int:
	var n := 0
	for u in lista:
		var x: Dictionary = C[S.t[u]]
		match q:
			"m": n += 1 if x.t == "m" and x.mil else 0
			"c": n += 1 if x.F.has("CHROMO") else 0
			"i": n += 1 if x.F.has("IMPERIUM") else 0
			"r": n += 1 if x.t == "m" and x.mil and x.F.has("REBEL") else 0
			"p": n += 1 if x.t == "m" and not x.mil else 0
	return n
func militare_contro(lista: Array, idx: int) -> int:
	var n := militare(lista)
	var x: Dictionary = C[idx]
	for u in lista:
		for p in C[S.t[u]].P[3]:
			var k: Dictionary = p.k
			if not k.has("EXTRA_MILITARY") or k.size() == 1 or k.has("DISCARD") or k.has("CONSUME_ALIEN") or k.has("CONSUME_RARE"):
				continue
			if k.has("AGAINST_REBEL"):
				n += p.v if x.F.has("REBEL") else 0
			elif k.has("XENO"):
				if x.F.has("XENO"):
					n += p.v * (quanti(lista, "p") if k.has("PER_PEACEFUL") else 1)
			elif x.g != "" and k.has(x.g) and k.size() == 2:
				n += p.v
	return n
func militare_xeno(i: int) -> int:
	var L := attive(i)
	var n := militare(L)
	for x in poteri(L, 3, "XENO"):
		if x[1].k.has("EXTRA_MILITARY") and not x[1].k.has("CONSUME_ALIEN"):
			n += x[1].v * (quanti(L, "p") if x[1].k.has("PER_PEACEFUL") else 1)
	return n
func fonti(i: int, xeno: bool, tranne := -1, difesa := false) -> Array:
	## Militare temporaneo ancora disponibile: {id, t, c, v}
	var g: Dictionary = S.g[i]
	var o := []
	var L: Array = g.inizio if not difesa else attive(i)
	var beni := merci(i)
	for u in L:
		if not g.tab.has(u):
			continue
		for p in C[S.t[u]].P[3]:
			var k: Dictionary = p.k
			var q := usato(i, u, p)
			if k.has("DISCARD") and k.has("EXTRA_MILITARY") and q == 0:
				o.append({"id": ["tab", u, p.j, p.v], "c": u, "t": "Scarta %s: +%d Militare" % [nome(u), p.v], "v": p.v})
			elif k.has("MILITARY_HAND") and q < p.v:
				for h in g.mano:
					if h != tranne:
						o.append({"id": ["mano", u, p.j, 1, h], "c": h, "t": "Scarta dalla mano: +1 Militare", "v": 1})
			elif k.has("CONSUME_PRESTIGE") and k.has("EXTRA_MILITARY") and g.pre > 0 and q == 0:
				o.append({"id": ["pre", u, p.j, p.v], "c": u, "t": "%s: spendi 1 prestigio per +%d Militare" % [nome(u), p.v], "v": p.v})
			elif q == 0 and k.has("EXTRA_MILITARY") and (not k.has("XENO") or xeno):
				for t in TIPI:
					if k.has("CONSUME_" + t) and beni.any(func(m): return m[2] == t):
						o.append({"id": ["bene", u, p.j, p.v, t], "c": u, "t": "%s: scarta un bene %s per +%d Militare" % [nome(u), NOME_TIPO[t], p.v], "v": p.v})
			elif difesa and q == 0 and k.has("XENO_DEFENSE") and k.size() > 1:
				if k.has("DISCARD_HAND"):
					if C[S.t[u]].id == "anti_xeno_militia":
						o.append({"id": ["tab", u, p.j, p.v], "c": u, "t": "Scarta %s: +%d difesa" % [nome(u), p.v], "v": p.v})
					else:
						for h in g.mano:
							o.append({"id": ["mano", u, p.j, p.v, h], "c": h, "t": "Scarta dalla mano: +%d difesa" % p.v, "v": p.v})
				elif k.has("CONSUME_ANY") and not beni.is_empty():
					o.append({"id": ["bene", u, p.j, p.v, "ANY"], "c": u, "t": "%s: scarta un bene per +%d difesa" % [nome(u), p.v], "v": p.v})
				else:
					for t in TIPI:
						if k.has("CONSUME_" + t) and beni.any(func(m): return m[2] == t):
							o.append({"id": ["bene", u, p.j, p.v, t], "c": u, "t": "%s: scarta un bene %s per +%d difesa" % [nome(u), NOME_TIPO[t], p.v], "v": p.v})
	if difesa and not g.usati.has("bunker"):
		for h in g.mano:
			o.append({"id": ["bunker", -1, 0, 2, h], "c": h, "t": "Bunker: scarta dalla mano, +2 difesa", "v": 2})
	return o
func max_temporaneo(i: int, xeno: bool, tranne := -1, difesa := false) -> int:
	## quanto si può ancora aggiungere, senza contare due volte carte e beni
	var g: Dictionary = S.g[i]
	var n := 0
	var mano: int = g.mano.size() - (1 if g.mano.has(tranne) else 0)
	var beni := {}
	for m in merci(i):
		beni[m[2]] = int(beni.get(m[2], 0)) + 1
	var pre: int = g.pre
	var visti := {}
	for o in fonti(i, xeno, tranne, difesa):
		var key := "%s:%s" % [o.id[1], o.id[2]]
		if visti.has(key):
			continue
		visti[key] = true
		match o.id[0]:
			"tab": n += o.v
			"pre":
				if pre > 0:
					pre -= 1
					n += o.v
			"mano", "bunker":
				var volte := 1
				if o.id[0] == "mano" and o.id[3] == 1:
					for p in c(o.id[1]).P[3]:
						if p.j == o.id[2] and p.k.has("MILITARY_HAND"):
							volte = p.v - usato(i, o.id[1], p)
				volte = mini(volte, mano)
				mano -= volte
				n += volte * o.v
			"bene":
				var t: String = o.id[4]
				if t == "ANY":
					for y in beni:
						if beni[y] > 0:
							beni[y] -= 1
							n += o.v
							break
				elif int(beni.get(t, 0)) > 0:
					beni[t] -= 1
					n += o.v
	return n
func usa_fonte(i: int, id: Array) -> int:
	var g: Dictionary = S.g[i]
	if id[0] == "bunker":
		g.usati["bunker"] = 1
		scarta(i, [id[4]])
		return id[3]
	for p in c(id[1]).P[3]:
		if p.j == id[2]:
			usa(i, id[1], p)
	match id[0]:
		"tab":
			togli_da_tableau(i, id[1])
			scrivi("%s scarta %s per +%d" % [g.nome, nome(id[1]), id[3]], i, id[1])
		"mano": scarta(i, [id[4]])
		"pre": dai_prestigio(i, -1)
		"bene": scarta_bene_tipo(i, id[4])
	return id[3]
func costo_mondo(i: int, idx: int, via: Dictionary) -> int:
	var g: Dictionary = S.g[i]
	var x: Dictionary = C[idx]
	var n: int = x.c - int(via.get("v", 0)) - g.sc - (3 if g.preb else 0)
	for u in g.inizio:
		for p in C[S.t[u]].P[3]:
			if p.k.has("REDUCE") and not p.k.has("CONSUME_GENE"):
				if p.k.size() == 1 or (x.g != "" and p.k.has(x.g)) :
					n -= p.v
			elif p.k.has("PAY_DISCOUNT") and via.has("pm"):
				n -= p.v
	return maxi(0, n)
func paga_militari(i: int, idx: int) -> Dictionary:
	## il miglior potere per pagare un mondo militare invece di conquistarlo
	var x: Dictionary = C[idx]
	if x.F.has("XENO"):
		return {}
	var b := {}
	for y in poteri(S.g[i].inizio, 3, "PAY_MILITARY"):
		var k: Dictionary = y[1].k
		if k.has("ALIEN") != x.alieno:
			continue
		if k.has("AGAINST_REBEL") and not x.F.has("REBEL"):
			continue
		if k.has("AGAINST_CHROMO") and not x.F.has("CHROMO"):
			continue
		if b.is_empty() or y[1].v > b.v:
			b = {"pm": true, "v": y[1].v, "u": y[0]}
	return b
func forza(i: int, idx: int) -> int:
	var g: Dictionary = S.g[i]
	return militare_contro(g.inizio, idx) + g.mt + (g.mtx if C[idx].F.has("XENO") else 0)
func metodi(i: int, u: int, solo_conquista := false) -> Array:
	## modi per colonizzare un mondo della mano: conquista, pagamento, invasione di un mondo non militare
	var g: Dictionary = S.g[i]
	var idx: int = S.t[u]
	var x: Dictionary = C[idx]
	var r := []
	if x.t != "m":
		return r
	var mano: int = g.mano.size() - (1 if g.mano.has(u) else 0)
	if x.mil:
		if forza(i, idx) + max_temporaneo(i, x.F.has("XENO"), u) >= x.c:
			r.append({"m": "conquista", "def": x.c, "t": "Conquista (difesa %d)" % x.c})
		if not solo_conquista:
			var v := paga_militari(i, idx)
			if not v.is_empty():
				var co := costo_mondo(i, idx, v)
				if co - max_sconto(i, 3, idx) <= mano:
					r.append({"m": "paga", "via": v, "costo": co, "t": "Paga con %s (costo %d)" % [nome(v.u), co]})
	else:
		if not solo_conquista:
			var co := costo_mondo(i, idx, {})
			if co - max_sconto(i, 3, idx) <= mano:
				r.append({"m": "paga", "via": {}, "costo": co, "t": "Paga (costo %d)" % co})
			for y in poteri(g.inizio, 3, "CONQUER_SETTLE"):
				if g.tab.has(y[0]) and usato(i, y[0], y[1]) == 0:
					var d: int = maxi(0, x.c - y[1].v)
					if forza(i, idx) + max_temporaneo(i, false, u) >= d:
						r.append({"m": "invadi", "def": d, "via": {"u": y[0], "j": y[1].j, "pre": y[1].k.has("PRESTIGE")}, "t": "Scarta %s e conquistalo (difesa %d)" % [nome(y[0]), d]})
						break
	return r
func p_col_inizio(i: int) -> void:
	if S.g[i].preb:
		S.g[i].mt += 2
func p_col_scegli(i: int) -> void:
	var g: Dictionary = S.g[i]
	var o := []
	for u in g.mano:
		var m := metodi(i, u)
		if not m.is_empty():
			var co := 99
			for x in m:
				co = mini(co, int(x.get("costo", 0)))
			o.append({"id": u, "c": u, "costo": co})
	g.posa = -1
	if not poteri(g.inizio, 3, "FLIP_ZERO").is_empty():
		o.append({"id": -2, "t": "Cercatori di Cunicoli: gira la prima carta del mazzo"})
	if o.is_empty():
		return
	chiedi(i, "posa", "Colonizzazione: scegli un mondo, o passa", o, 0, 1, {"mano": true, "passa": "Non colonizzo"})
func a_col_rivela() -> void:
	for i in ordine():
		var u: int = S.g[i].get("posa", -1)
		if u >= 0:
			S.g[i].coda.append(["col_metodo", u, "normale"])
		elif u == -2:
			S.g[i].coda.append(["col_gira"])
		S.g[i].coda.append(["col_dopo"])
func p_col_gira(i: int) -> void:
	var u := gira(i)
	if u < 0:
		return
	S.g[i].mano.append(u)
	var x := c(u)
	scrivi("%s gira %s" % [S.g[i].nome, x.n], i, u)
	if x.t == "m" and not x.mil:
		posa_mondo(i, u, {"pagato": 0, "via": {}})
func p_col_metodo(i: int, u: int, modo: String) -> void:
	var ms := metodi(i, u, modo in ["militare", "avanzo"])
	if ms.is_empty():
		return
	var g: Dictionary = S.g[i]
	if ms.size() > 1:
		var senza_prestigio := poteri(g.inizio, 3, "PAY_PRESTIGE").is_empty()
		if ms[0].m == "conquista" and senza_prestigio and forza(i, S.t[u]) >= ms[0].def:
			ms = [ms[0]]
		elif ms[0].m == "paga" and ms.size() == 2 and ms[1].m == "invadi" and ms[0].costo == 0 and not ms[1].via.pre:
			ms = [ms[0]]
	var o := []
	for m in ms:
		o.append({"id": m, "t": m.t})
	chiedi(i, "metodo", "Come colonizzi %s?" % nome(u), o, 1, 1, {"u": u})
func r_metodo(i: int, d: Dictionary, sc: Array) -> void:
	var m: Dictionary = sc[0].id
	match m.m:
		"paga": davanti(i, [["paga", d.u, 3, m.via]])
		"conquista": davanti(i, [["conquista", d.u, m.def, {}]])
		"invadi": davanti(i, [["conquista", d.u, m.def, m.via]])
func p_conquista(i: int, u: int, def: int, via: Dictionary) -> void:
	var idx: int = S.t[u]
	var f := forza(i, idx)
	if f >= def:
		var g: Dictionary = S.g[i]
		if via.has("u"):
			for p in c(via.u).P[3]:
				if p.j == via.j:
					usa(i, via.u, p)
			togli_da_tableau(i, via.u)
			scrivi("%s scarta %s" % [g.nome, nome(via.u)], i, via.u)
			if via.pre:
				dai_prestigio(i, 2)
		g.avanzo = f - def
		posa_mondo(i, u, {"conquistato": true, "def": def})
		return
	var o := fonti(i, c(u).F.has("XENO"), u)
	if o.is_empty():
		return
	chiedi(i, "rinforzo", "%s ha difesa %d, hai Militare %d: aggiungi forza" % [nome(u), def, f], o, 1, 1, {"u": u, "def": def, "via": via, "mostra": true})
func r_rinforzo(i: int, d: Dictionary, sc: Array) -> void:
	davanti(i, [["conquista", d.u, d.def, d.via]])
	aggiungi_temporaneo(i, sc[0].id)
func aggiungi_temporaneo(i: int, id: Array) -> void:
	var g: Dictionary = S.g[i]
	var sx := false
	for p in (c(id[1]).P[3] if id[1] >= 0 else []):
		if p.j == id[2] and p.k.has("XENO"):
			sx = true
	var v := usa_fonte(i, id)
	if sx:
		g.mtx += v
	else:
		g.mt += v
func posa_mondo(i: int, u: int, come: Dictionary) -> void:
	var g: Dictionary = S.g[i]
	var x := c(u)
	g.mano.erase(u)
	g.tab.append(u)
	storia(i, u, "+")
	g.posati.append(u)
	g.posato = u
	S.eventi += 1
	if come.get("conquistato", false):
		scrivi("%s conquista %s (difesa %d)" % [g.nome, x.n, come.def], i, u)
		g.conquistato = true
	else:
		scrivi("%s colonizza %s (paga %d)" % [g.nome, x.n, come.pagato], i, u)
		g.conquistato = false
	if x.F.has("PRESTIGE"):
		dai_prestigio(i, 1)
	g.sc = 0
	g.preb = 0
	if come.has("via") and come.via.has("pm") and not poteri(g.inizio, 3, "PAY_PRESTIGE").is_empty():
		dai_prestigio(i, 1)
	dopo_mondo(i, u, true)
func dopo_mondo(i: int, u: int, nuovo: bool) -> void:
	var g: Dictionary = S.g[i]
	var x := c(u)
	var passi := []
	if nuovo:
		if x.wf:
			metti_bene(i, u)
		if x.g == "ANY":
			passi.append(["tipo_oort"])
		if x.F.has("DISCARD_PRODUCE"):
			passi.append(["bene_extra", u])
	if g.bonus > 0 and g.colonizzato == 0:
		pesca(i, 1)
	g.colonizzato += 1
	var poi := []
	for y in g.inizio:
		for p in c(y).P[3]:
			if p.k.has("DRAW_AFTER"):
				pesca(i, p.v)
			elif p.k.has("EXPLORE_AFTER"):
				poi.append([y, p])
			elif p.k.has("PRESTIGE_REBEL") and x.mil and x.F.has("REBEL"):
				dai_prestigio(i, 1)
			elif nuovo and p.k.has("PRODUCE_PRESTIGE") and x.prod:
				dai_prestigio(i, 1)
			elif nuovo and p.k.has("AUTO_PRODUCE") and x.prod and not g.merci.has(str(u)):
				metti_bene(i, u)
	davanti(i, passi)
	pesca_poi_scarta(i, poi)
func p_tipo_oort(i: int) -> void:
	chiedi(i, "tipo_oort", "Di che tipo è la Raffineria Aliena?", TIPI.map(func(t): return {"id": t, "t": NOME_TIPO[t], "bene": t}), 1, 1)
func r_tipo_oort(i: int, _d: Dictionary, sc: Array) -> void:
	S.g[i].oort = sc[0].id
func p_bene_extra(i: int, u: int) -> void:
	chiedi_mano(i, "bene_extra", "%s: puoi scartare 1 carta per metterci sopra un bene" % nome(u), 0, 1, {"u": u})
func r_bene_extra(i: int, d: Dictionary, sc: Array) -> void:
	if not sc.is_empty():
		scarta(i, ids(sc))
		metti_bene(i, d.u)
func p_col_dopo(i: int) -> void:
	## le azioni in più della fase: secondo mondo, conquiste dagli avversari, sostituzioni
	var g: Dictionary = S.g[i]
	var o := []
	var posto: bool = g.posato >= 0
	var logistica := false
	for y in g.inizio:
		if not g.tab.has(y):
			continue
		for p in c(y).P[3]:
			if usato(i, y, p) > 0:
				continue
			if p.k.has("PLACE_TWO"):
				logistica = true
				if posto and g.mano.any(func(u): return not metodi(i, u).is_empty()):
					o.append({"id": ["due", y, p.j], "c": y, "t": "%s: colonizza un secondo mondo" % nome(y)})
			elif p.k.has("PLACE_LEFTOVER") and posto and g.get("conquistato", false) and g.mano.any(func(u): return c(u).mil and c(u).c <= avanzo(i, u)):
				o.append({"id": ["avanzo", y, p.j], "c": y, "t": "%s: conquista un secondo mondo con l'avanzo di Militare" % nome(y)})
			elif p.k.has("PLACE_MILITARY") and posto and g.mano.any(func(u): return c(u).mil and not metodi(i, u, true).is_empty()):
				o.append({"id": ["militare", y, p.j], "c": y, "t": "Scarta %s: conquista un altro mondo militare" % nome(y)})
			elif p.k.has("PLACE_ZERO") and g.mano.any(func(u): return zero_ok(u)):
				o.append({"id": ["zero", y, p.j], "c": y, "t": "Scarta %s: colonizza un mondo a costo 0" % nome(y)})
			elif p.k.has("UPGRADE_WORLD") and not scambi(i).is_empty():
				o.append({"id": ["cambio", y, p.j], "c": y, "t": "%s: sostituisci un mondo" % nome(y)})
	if S.cfg.conquiste and (not posto or logistica) and not g.get("tk_fatto", false):
		for b in bersagli(i):
			o.append({"id": ["tk", b], "c": b.u, "t": b.t})
	if o.is_empty():
		g.tk_fatto = false
		return
	chiedi(i, "dopo", "Vuoi fare altro in questa fase?", o, 0, 1, {"passa": "Basta così", "mostra": true})
func zero_ok(u: int) -> bool:
	var x := c(u)
	return x.t == "m" and not x.mil and not x.alieno and x.g != "ANY"
func avanzo(i: int, u: int) -> int:
	## forza disponibile per il secondo mondo: il Militare meno la difesa del primo
	var g: Dictionary = S.g[i]
	return forza(i, S.t[u]) - c(g.posato).c
func scambi(i: int) -> Array:
	var g: Dictionary = S.g[i]
	var r := []
	for a in g.inizio:
		var x := c(a)
		if not g.tab.has(a) or x.t != "m" or x.mil:
			continue
		for b in g.mano:
			var y := c(b)
			if y.t == "m" and not y.mil and y.c >= x.c and y.c <= x.c + 3 and (y.g == tipo_mondo(i, a) or (y.g == "" and x.g == "") or y.g == "ANY" and x.g != ""):
				r.append([a, b])
	return r
func r_dopo(i: int, _d: Dictionary, sc: Array) -> void:
	var g: Dictionary = S.g[i]
	if sc.is_empty():
		g.tk_fatto = false
		return
	var id: Array = sc[0].id
	davanti(i, [["col_dopo"]])
	if id[0] == "tk":
		g.tk_fatto = true
		davanti(i, [["tk_rinforza", id[1]]])
		return
	for p in c(id[1]).P[3]:
		if p.j == id[2]:
			usa(i, id[1], p)
	var o := []
	match id[0]:
		"due":
			for u in g.mano:
				if not metodi(i, u).is_empty():
					o.append({"id": u, "c": u})
		"militare":
			for u in g.mano:
				if c(u).mil and not metodi(i, u, true).is_empty():
					o.append({"id": u, "c": u})
		"avanzo":
			for u in g.mano:
				if c(u).mil and c(u).c <= avanzo(i, u):
					o.append({"id": u, "c": u})
		"zero":
			for u in g.mano:
				if zero_ok(u):
					o.append({"id": u, "c": u})
		"cambio":
			for s in scambi(i):
				o.append({"id": s, "c": s[1], "t": "%s al posto di %s" % [nome(s[1]), nome(s[0])]})
	chiedi(i, "extra_mondo", "Scegli il mondo", o, 1, 1, {"modo": id[0], "y": id[1], "mostra": true})
func r_extra_mondo(i: int, d: Dictionary, sc: Array) -> void:
	var g: Dictionary = S.g[i]
	if sc.is_empty():
		return
	match d.modo:
		"due": davanti(i, [["col_metodo", sc[0].id, "normale"]])
		"militare":
			togli_da_tableau(i, d.y)
			scrivi("%s scarta %s" % [g.nome, nome(d.y)], i, d.y)
			davanti(i, [["col_metodo", sc[0].id, "militare"]])
		"avanzo":
			posa_mondo(i, sc[0].id, {"conquistato": true, "def": c(sc[0].id).c})
		"zero":
			togli_da_tableau(i, d.y)
			scrivi("%s scarta %s" % [g.nome, nome(d.y)], i, d.y)
			posa_mondo(i, sc[0].id, {"pagato": 0, "via": {}})
		"cambio":
			var a: int = sc[0].id[0]
			var b: int = sc[0].id[1]
			togli_da_tableau(i, a)
			g.mano.erase(b)
			g.tab.append(b)
			storia(i, b, "+")
			g.posati.append(b)
			scrivi("%s sostituisce %s con %s" % [g.nome, nome(a), nome(b)], i, b)
			dai_prestigio(i, 1)
			if c(b).F.has("PRESTIGE"):
				dai_prestigio(i, 1)
			if c(b).wf:
				metti_bene(i, b)
			if c(b).g == "ANY":
				davanti(i, [["tipo_oort"]])

# conquista di mondi degli avversari
func bersagli(i: int) -> Array:
	var g: Dictionary = S.g[i]
	var r := []
	var flotta := []
	for y in poteri(g.inizio, 3, "CONQUER_SETTLE"):
		if y[1].k.has("PRESTIGE") and g.tab.has(y[0]) and usato(i, y[0], y[1]) == 0:
			flotta = y
	for y in g.inizio:
		if not g.tab.has(y):
			continue
		for p in c(y).P[3]:
			var k: Dictionary = p.k
			var tipo := ""
			for t in ["TAKEOVER_REBEL", "TAKEOVER_IMPERIUM", "TAKEOVER_MILITARY", "TAKEOVER_PRESTIGE"]:
				if k.has(t):
					tipo = t
			if tipo == "" or usato(i, y, p) > 0 or (tipo == "TAKEOVER_PRESTIGE" and g.pre < 1):
				continue
			for j in S.g.size():
				if j == i:
					continue
				var L: Array = S.g[j].inizio
				if tipo == "TAKEOVER_IMPERIUM" and quanti(L, "i") == 0:
					continue
				if tipo == "TAKEOVER_MILITARY" and militare(L) < 1:
					continue
				for u in L:
					var x := c(u)
					if x.t != "m" or not S.g[j].tab.has(u):
						continue
					if tipo == "TAKEOVER_REBEL" and not (x.mil and x.F.has("REBEL")):
						continue
					if not x.mil and flotta.is_empty():
						continue
					var b := {"i": i, "j": j, "u": u, "y": y, "pj": p.j, "tipo": tipo, "dis": k.has("DISCARD"), "distr": k.has("DESTROY"), "v": p.v}
					if not x.mil:
						b.fl = flotta[0]
						b.fj = flotta[1].j
					if attacco(b) + max_temporaneo(i, x.F.has("XENO")) >= difesa(b):
						b.t = "%s: prendi %s a %s (attacco %d, difesa %d)" % [nome(y), x.n, S.g[j].nome, attacco(b), difesa(b)]
						r.append(b)
	return r
func attacco(b: Dictionary) -> int:
	var n := forza(b.i, S.t[b.u])
	if b.tipo == "TAKEOVER_IMPERIUM":
		n += 2 * quanti(S.g[b.i].inizio, "r")
	return n
func difesa(b: Dictionary) -> int:
	var L: Array = S.g[b.j].inizio
	var n: int = militare_contro(L, S.t[b.u]) + S.g[b.j].mt + c(b.u).c
	for y in poteri(L, 3, "TAKEOVER_DEFENSE"):
		n += quanti(L, "m") + quanti(L, "r")
	return n
func p_tk_rinforza(i: int, b: Dictionary) -> void:
	var o := fonti(i, c(b.u).F.has("XENO"))
	var a := attacco(b)
	var d := difesa(b)
	if o.is_empty():
		dichiara(b)
		return
	chiedi(i, "tk_rinforza", "Attacco %d contro difesa %d: aggiungi forza?" % [a, d], o, 1 if a < d else 0, 1, {"b": b, "passa": "Attacca così", "mostra": true})
func r_tk_rinforza(i: int, d: Dictionary, sc: Array) -> void:
	if sc.is_empty():
		dichiara(d.b)
		return
	davanti(i, [["tk_rinforza", d.b]])
	aggiungi_temporaneo(i, sc[0].id)
func dichiara(b: Dictionary) -> void:
	for p in c(b.y).P[3]:
		if p.j == b.pj:
			usa(b.i, b.y, p)
	if b.dis:
		togli_da_tableau(b.i, b.y)
	if b.tipo == "TAKEOVER_PRESTIGE":
		dai_prestigio(b.i, -1)
	if b.has("fl"):
		togli_da_tableau(b.i, b.fl)
	S.tk.append(b)
	scrivi("%s tenta di prendere %s a %s" % [S.g[b.i].nome, nome(b.u), S.g[b.j].nome], b.i, b.u)
func a_tk_avvia() -> void:
	if S.tk.is_empty():
		return
	var L: Array = S.tk
	S.tk = []
	var ord := ordine()
	L.sort_custom(func(a, b): return ord.find(a.i) < ord.find(b.i))
	for k in range(L.size() - 1, -1, -1):
		S.agenda.push_front(["tk_fine", L[k]])
		S.agenda.push_front(["tk_difesa", L[k]])
		S.agenda.push_front(["tk_ferma", L[k]])
func a_tk_ferma(b: Dictionary) -> void:
	S.fermato = false
	if not S.g[b.j].tab.has(b.u):
		return
	for i in ordine():
		if i != b.i and S.g[i].pre > 0:
			for y in poteri(S.g[i].inizio, 3, "PREVENT_TAKEOVER"):
				if usato(i, y[0], y[1]) == 0:
					S.g[i].coda.append(["tk_ferma", b, y[0], y[1].j])
func p_tk_ferma(i: int, b: Dictionary, y: int, j: int) -> void:
	chiedi(i, "tk_ferma", "%s attacca %s di %s (attacco %d, difesa %d)" % [S.g[b.i].nome, nome(b.u), S.g[b.j].nome, attacco(b), difesa(b)], [{"id": 1, "c": y, "t": "Spendi 1 prestigio e annulla l'attacco"}, {"id": 0, "t": "Lascia fare"}], 1, 1, {"y": y, "pj": j})
func r_tk_ferma(i: int, d: Dictionary, sc: Array) -> void:
	if sc[0].id == 1 and not S.fermato:
		S.fermato = true
		dai_prestigio(i, -1)
		for p in c(d.y).P[3]:
			if p.j == d.pj:
				usa(i, d.y, p)
		scrivi("%s annulla l'attacco" % S.g[i].nome, i)
func a_tk_difesa(b: Dictionary) -> void:
	if not S.fermato and S.g[b.j].tab.has(b.u) and attacco(b) >= difesa(b) and attacco(b) < difesa(b) + max_temporaneo(b.j, c(b.u).F.has("XENO")):
		S.g[b.j].coda.append(["tk_resisti", b])
func p_tk_resisti(i: int, b: Dictionary) -> void:
	if attacco(b) < difesa(b):
		return
	chiedi(i, "tk_resisti", "%s vuole %s: attacco %d, difesa %d. Aggiungi forza?" % [S.g[b.i].nome, nome(b.u), attacco(b), difesa(b)], fonti(i, c(b.u).F.has("XENO")), 0, 1, {"b": b, "passa": "Non resisto", "mostra": true})
func r_tk_resisti(i: int, d: Dictionary, sc: Array) -> void:
	if sc.is_empty():
		return
	davanti(i, [["tk_resisti", d.b]])
	aggiungi_temporaneo(i, sc[0].id)
func a_tk_fine(b: Dictionary) -> void:
	var a: Dictionary = S.g[b.i]
	var d: Dictionary = S.g[b.j]
	if S.fermato or not d.tab.has(b.u) or attacco(b) < difesa(b):
		scrivi("L'attacco di %s a %s fallisce" % [a.nome, nome(b.u)], b.i, b.u)
		return
	S.eventi += 1
	if b.distr:
		togli_da_tableau(b.j, b.u)
		dai_prestigio(b.i, 2)
		scrivi("%s distrugge %s" % [a.nome, nome(b.u)], b.i, b.u)
		return
	var k := str(b.u)
	var beni: Array = d.merci.get(k, [])
	d.merci.erase(k)
	d.tab.erase(b.u)
	storia(b.j, b.u, "-")
	a.tab.append(b.u)
	storia(b.i, b.u, "p")
	a.posati.append(b.u)
	if not beni.is_empty():
		a.merci[k] = beni
	if ha(b.u, "START_SAVE"):
		a.sotto.append_array(d.sotto)
		d.sotto = []
	if b.tipo == "TAKEOVER_PRESTIGE":
		dai_prestigio(b.i, 2)
	if b.has("fl"):
		dai_prestigio(b.i, 2)
	scrivi("%s prende %s a %s" % [a.nome, nome(b.u), d.nome], b.i, b.u)
	dopo_mondo(b.i, b.u, false)

# ---------------------------------------------------------------- IV: Consumo
func p_cons_oort(i: int) -> void:
	if attive(i).any(func(u): return c(u).g == "ANY"):
		p_tipo_oort(i)
func prezzo(i: int, m: Array) -> int:
	var g: Dictionary = S.g[i]
	var n: int = PREZZO[m[2]]
	for u in g.inizio:
		for p in C[S.t[u]].P[4]:
			var k: Dictionary = p.k
			if k.has("TRADE_ANY") or k.has("TRADE_" + m[2]) and not k.has("TRADE_BONUS_CHROMO"):
				n += p.v
			elif k.has("TRADE_THIS") and u == m[0]:
				n += p.v
			elif k.has("TRADE_BONUS_CHROMO") and m[2] == "GENE":
				n += quanti(g.inizio, "c")
	return n
func p_cons_vendi(i: int) -> void:
	var g: Dictionary = S.g[i]
	if not g.az.has("IVs"):
		return
	var L := merci(i).filter(func(m): return not c(m[0]).P[4].any(func(p): return p.k.has("NO_TRADE")))
	if L.is_empty():
		return
	var o := opz_merci(L)
	for k in o.size():
		o[k].t += ": " + ncarte(prezzo(i, L[k]) + (3 if g.preb and g.extra_su == "IVs" else 0))
	chiedi(i, "vendi", "Commercio: quale bene vendi?", o, 1, 1)
func r_vendi(i: int, _d: Dictionary, sc: Array) -> void:
	var g: Dictionary = S.g[i]
	var m: Array = sc[0].id
	var n := prezzo(i, m) + (3 if g.preb and g.extra_su == "IVs" else 0)
	togli_bene(i, m)
	pesca(i, n)
	scrivi("%s vende %s di %s e pesca %s" % [g.nome, NOME_TIPO[m[2]], nome(m[0]), ncarte(n)], i, m[0])
func moltiplica(i: int) -> int:
	var g: Dictionary = S.g[i]
	if g.az.has("IVx"):
		return 3 if g.preb and g.extra_su == "IVx" else 2
	if g.preb and g.extra_su == "IVs":
		return 2
	return 1
func p_cons_auto(i: int) -> void:
	var g: Dictionary = S.g[i]
	g.pvf = g.pv
	g.pescate = 0
	for u in g.inizio:
		for p in C[S.t[u]].P[4]:
			if p.k.size() == 1 and p.k.has("DRAW"):
				pesca(i, p.v)
			elif p.k.size() == 1 and p.k.has("VP"):
				dai_pv(i, p.v * moltiplica(i))
func richiesta(i: int, u: int, p: Dictionary) -> Dictionary:
	## se il potere di consumo è usabile adesso: {quanti, L (beni adatti), ob (obbligatorio)}
	var g: Dictionary = S.g[i]
	var k: Dictionary = p.k
	if k.has("DISCARD_HAND"):
		var q := 2 if k.has("CONSUME_TWO") else 1
		return {"ob": false} if g.mano.size() >= q else {}
	if k.has("CONSUME_PRESTIGE"):
		return {"ob": false} if g.pre > 0 else {}
	if k.has("ANTE_CARD"):
		return {"ob": false} if g.mano.any(func(h): return c(h).c >= 1 and c(h).c <= 6) else {}
	if k.has("DRAW_LUCKY"):
		return {"ob": true}
	var M := merci(i)
	if M.is_empty():
		return {}
	if k.has("TRADE_ACTION"):
		return {"ob": true, "n": 1, "L": M}
	if k.has("CONSUME_THIS"):
		M = M.filter(func(m): return m[0] == u)
		return {"ob": true, "n": 1, "L": M} if not M.is_empty() else {}
	var t := {}
	for m in M:
		t[m[2]] = int(t.get(m[2], 0)) + 1
	if k.has("CONSUME_3_DIFF"):
		return {"ob": true, "n": 3, "L": M, "div": true} if t.size() >= 3 else {}
	if k.has("CONSUME_N_DIFF"):
		return {"ob": true, "n": t.size(), "L": M, "div": true}
	if k.has("CONSUME_ALL"):
		return {"ob": true, "n": M.size(), "L": M}
	var voglio := []
	for x in TIPI:
		if k.has("CONSUME_" + x):
			voglio.append(x)
	if k.has("CONSUME_TWO"):
		if voglio.size() == 2:
			return {"ob": true, "n": 2, "coppia": voglio, "L": M} if t.has(voglio[0]) and t.has(voglio[1]) else {}
		if voglio.size() == 1 and k.has("CONSUME_ANY"):
			return {"ob": true, "n": 2, "coppia": [voglio[0], "ANY"], "L": M} if t.has(voglio[0]) and M.size() >= 2 else {}
		if voglio.size() == 1:
			M = M.filter(func(m): return m[2] == voglio[0])
		return {"ob": true, "n": 2, "L": M} if M.size() >= 2 else {}
	if voglio.size() == 1:
		M = M.filter(func(m): return m[2] == voglio[0])
	return {"ob": true, "n": mini(maxi(1, p.n), M.size()), "L": M} if not M.is_empty() else {}
const BONUS_PRE := {"k": {"DISCARD_HAND": true, "GET_VP": true}, "v": 1, "n": 2, "j": 99}
func potere_cons(u: int, j: int) -> Dictionary:
	if u < 0:
		return BONUS_PRE
	for p in c(u).P[4]:
		if p.j == j:
			return p
	return {}
func p_cons_giro(i: int) -> void:
	var g: Dictionary = S.g[i]
	var o := []
	var obb := 0
	for u in g.inizio:
		for p in C[S.t[u]].P[4]:
			var chiave := "%d:%d" % [u, p.j]
			if g.usati.has(chiave) or not (p.k.has("DISCARD_HAND") or p.k.has("CONSUME_PRESTIGE") or p.k.has("ANTE_CARD") or p.k.has("DRAW_LUCKY") or p.k.has("TRADE_ACTION") or p.k.keys().any(func(w): return w.begins_with("CONSUME_"))):
				continue
			var q := richiesta(i, u, p)
			if q.is_empty():
				continue
			o.append({"id": [u, p.j], "c": u, "ob": q.ob, "t": "%s: %s" % [nome(u), testo_potere(u, p.j)]})
			obb += 1 if q.ob else 0
	if g.preb and g.extra_su == "IVs" and not g.usati.has("-1:99") and not g.mano.is_empty():
		o.append({"id": [-1, 99], "t": "Bonus Prestigio: scarta fino a 2 carte per 1 PV ciascuna"})
	if o.is_empty():
		cons_fine(i)
		return
	if o.size() == 1 and obb == 1:
		r_cons_giro(i, {}, o)
		return
	var ctx := {"mostra": true}
	if obb == 0:
		ctx.passa = "Ho finito"
	chiedi(i, "cons_giro", "Consumo: quale potere usi?" if obb > 0 else "Consumo: vuoi usare altri poteri?", o, 1 if obb > 0 else 0, 1, ctx)
func cons_fine(i: int) -> void:
	var g: Dictionary = S.g[i]
	if g.pv > g.pvf or g.pescate > 0:
		scrivi("%s consuma: +%d PV, %s" % [g.nome, g.pv - g.pvf, ncarte(g.pescate)], i)
func testo_potere(u: int, j: int) -> String:
	return String(c(u).tx[j][1])
func r_cons_giro(i: int, _d: Dictionary, sc: Array) -> void:
	if sc.is_empty():
		cons_fine(i)
		return
	var g: Dictionary = S.g[i]
	var u: int = sc[0].id[0]
	var j: int = sc[0].id[1]
	var p := potere_cons(u, j)
	g.usati["%d:%d" % [u, j]] = 1
	davanti(i, [["cons_giro"]])
	var k: Dictionary = p.k
	var ctx := {"u": u, "pj": j}
	if k.has("DISCARD_HAND"):
		if k.has("CONSUME_TWO"):
			chiedi_mano(i, "cons_mano", "Scarta 2 carte per 1 prestigio", 2, 2, ctx)
		else:
			chiedi_mano(i, "cons_mano", "Scarta fino a %d %s" % [p.n, "carta" if p.n == 1 else "carte"], 0, p.n, ctx)
	elif k.has("CONSUME_PRESTIGE"):
		dai_prestigio(i, -1)
		incassa(i, p, 1)
	elif k.has("ANTE_CARD"):
		var o := []
		for h in g.mano:
			if c(h).c >= 1 and c(h).c <= 6:
				o.append({"id": h, "c": h})
		chiedi(i, "punta", "Quale carta punti?", o, 1, 1, {"mano": true, "mostra": true})
	elif k.has("DRAW_LUCKY"):
		chiedi(i, "fortuna", "Scegli un numero: se la carta girata ha quel costo o difesa, la tieni", range(1, 8).map(func(x): return {"id": x, "t": str(x)}), 1, 1)
	else:
		var q := richiesta(i, u, p)
		if q.is_empty():
			return
		if q.has("coppia"):
			var A: Array = q.L.filter(func(m): return m[2] == q.coppia[0])
			chiedi(i, "coppia", "Quale bene %s consumi?" % NOME_TIPO[q.coppia[0]], opz_merci(A), 1, 1, {"u": u, "pj": j, "due": q.coppia[1]})
			return
		if q.get("div", false):
			ctx.vinc = "diversi"
		if k.has("TRADE_ACTION"):
			var o := opz_merci(q.L)
			for z in o.size():
				o[z].t += ": " + ncarte(PREZZO[q.L[z][2]] if k.has("TRADE_NO_BONUS") else prezzo(i, q.L[z]))
			chiedi(i, "consuma", "Quale bene scarti per pescare carte?", o, 1, 1, ctx)
			return
		chiedi(i, "consuma", "Quali beni consumi?" if q.n > 1 else "Quale bene consumi?", opz_merci(q.L), q.n, q.n, ctx)
func r_coppia(i: int, d: Dictionary, sc: Array) -> void:
	togli_bene(i, sc[0].id)
	var L := merci(i).filter(func(m): return d.due == "ANY" or m[2] == d.due)
	chiedi(i, "coppia2", "Quale altro bene consumi?", opz_merci(L), 1, 1, {"u": d.u, "pj": d.pj})
func r_coppia2(i: int, d: Dictionary, sc: Array) -> void:
	togli_bene(i, sc[0].id)
	incassa(i, potere_cons(d.u, d.pj), 1)
func r_consuma(i: int, d: Dictionary, sc: Array) -> void:
	var p := potere_cons(d.u, d.pj)
	var k: Dictionary = p.k
	if k.has("TRADE_ACTION"):
		var m: Array = sc[0].id
		var n: int = PREZZO[m[2]] if k.has("TRADE_NO_BONUS") else prezzo(i, m)
		togli_bene(i, m)
		pesca(i, n)
		return
	for o in sc:
		togli_bene(i, o.id)
	if k.has("CONSUME_ALL"):
		dai_pv(i, (sc.size() - 1) * moltiplica(i))
	elif k.has("CONSUME_TWO") or k.has("CONSUME_3_DIFF"):
		incassa(i, p, 1)
	else:
		incassa(i, p, sc.size())
func incassa(i: int, p: Dictionary, volte: int, doppio := true) -> void:
	var k: Dictionary = p.k
	if k.has("GET_VP"):
		var v: int = 1 if k.has("GET_PRESTIGE") else p.v
		dai_pv(i, v * volte * (moltiplica(i) if doppio else 1))
	if k.has("GET_PRESTIGE"):
		dai_prestigio(i, p.v * volte)
	if k.has("GET_CARD"):
		pesca(i, volte)
	if k.has("GET_2_CARD"):
		pesca(i, 2 * volte)
	if k.has("GET_3_CARD"):
		pesca(i, 3 * volte)
func r_cons_mano(i: int, d: Dictionary, sc: Array) -> void:
	if sc.is_empty():
		return
	var p := potere_cons(d.u, d.pj)
	scarta(i, ids(sc))
	incassa(i, p, 1 if p.k.has("CONSUME_TWO") else sc.size(), false)
func r_fortuna(i: int, _d: Dictionary, sc: Array) -> void:
	var u := gira(i)
	if u < 0:
		return
	var v: int = c(u).c
	if v == sc[0].id:
		S.g[i].mano.append(u)
		scrivi("%s punta sul %d, gira %s e la tiene" % [S.g[i].nome, sc[0].id, nome(u)], i, u)
	else:
		sg(i).append(u)
		scrivi("%s punta sul %d, ma esce %s (%d)" % [S.g[i].nome, sc[0].id, nome(u), v], i, u)
func r_punta(i: int, _d: Dictionary, sc: Array) -> void:
	var h: int = sc[0].id
	var n: int = c(h).c
	var L := []
	for k in n:
		var u := gira(i)
		if u >= 0:
			L.append(u)
	if L.any(func(u): return c(u).c > n):
		scrivi("%s punta %s e vince" % [S.g[i].nome, nome(h)], i, h)
		chiedi(i, "vincita", "Hai vinto: quale carta girata tieni?", L.map(func(u): return {"id": u, "c": u}), 1, 1, {"L": L})
	else:
		scrivi("%s punta %s e la perde" % [S.g[i].nome, nome(h)], i, h)
		scarta(i, [h])
		sg(i).append_array(L)
func r_vincita(i: int, d: Dictionary, sc: Array) -> void:
	for u in d.L:
		if u == sc[0].id:
			S.g[i].mano.append(u)
		else:
			sg(i).append(u)

# ---------------------------------------------------------------- V: Produzione
func p_prod_contributo(i: int) -> void:
	if S.cfg.invasione and n_merci(i) > 0:
		chiedi(i, "contributo", "Sforzo bellico: ogni bene donato vale 1 PV e abbassa di 1 il valore di respinta degli Xeno", opz_merci(merci(i)), 0, 99, {"passa": "Tengo i beni"})
func r_contributo(i: int, _d: Dictionary, sc: Array) -> void:
	for o in sc:
		togli_bene(i, o.id)
		dai_pv(i, 1)
		S.g[i].contrib += 1
		S.inv.respinta = maxi(0, S.inv.respinta - 1)
	if not sc.is_empty():
		scrivi("%s dona %d beni allo sforzo bellico" % [S.g[i].nome, sc.size()], i)
func produci(i: int, u: int) -> bool:
	if S.g[i].merci.has(str(u)) and not ha(u, "NO_PRODUCE"):
		return false
	if S.g[i].prodotti.has(u) or not metti_bene(i, u):
		return false
	S.g[i].prodotti.append(u)
	S.g[i].prod.append(tipo_mondo(i, u))
	for p in c(u).P[5]:
		if p.k.has("DRAW_IF"):
			pesca(i, p.v)
		elif p.k.has("PRESTIGE_IF"):
			dai_prestigio(i, 1)
	return true
func p_prod_auto(i: int) -> void:
	var g: Dictionary = S.g[i]
	for x in poteri(g.inizio, 5, "SHIFT_RARE"):
		var beni := []
		for m in merci(i):
			if m[2] == "RARE" and m[0] != x[0]:
				beni.append(m[1])
				g.merci[str(m[0])].erase(m[1])
				if g.merci[str(m[0])].is_empty():
					g.merci.erase(str(m[0]))
		if not beni.is_empty():
			var k := str(x[0])
			g.merci[k] = g.merci.get(k, []) + beni
	for x in poteri(g.inizio, 5, "PRODUCE"):
		if x[1].k.size() == 1:
			produci(i, x[0])
	# le pescate che non dipendono da quanto si produce arrivano subito: servono a pagare le altre
	var n := 0
	for u in g.inizio:
		for p in C[S.t[u]].P[5]:
			if p.k.has("TAKE_SAVED"):
				g.mano.append_array(g.sotto)
				g.sotto = []
				continue
			if p.k.size() > 1:
				continue
			match p.k.keys()[0]:
				"DRAW": n += p.v
				"DRAW_5_DEV": n += conta(i, func(c): return c.t == "s" and c.c >= 5)
				"DRAW_CHROMO": n += p.v * quanti(g.inizio, "c")
				"DRAW_IMPERIUM": n += quanti(g.inizio, "i")
				"DRAW_MILITARY": n += quanti(g.inizio, "m")
				"DRAW_REBEL": n += conta(i, func(c): return c.t == "m" and c.F.has("REBEL"))
				"DRAW_REBEL_MILITARY": n += quanti(g.inizio, "r")
				"DRAW_TWO_MILITARY": n += quanti(g.inizio, "m") / 2
				"DRAW_XENO_MILITARY": n += conta(i, func(c): return c.F.has("XENO"))
				"DRAW_WORLD_GENE": n += g.inizio.filter(func(w): return tipo_mondo(i, w) == "GENE").size()
				"DRAW_WORLD_RARE": n += g.inizio.filter(func(w): return tipo_mondo(i, w) == "RARE").size()
	if g.preb:
		n += 3
	pesca(i, n)
	g.pescate_v = n
	g.wf = []
	for u in g.inizio:
		for p in C[S.t[u]].P[5]:
			for w in p.k:
				if w.begins_with("WINDFALL_") and not p.k.has("DISCARD"):
					g.wf.append([w.substr(9), u if p.k.has("NOT_THIS") else -1])
	g.wf.sort_custom(func(a, b): return a[0] != "ANY" and b[0] == "ANY")
	if g.az.has("V") and g.bonus:
		g.wf.append(["ANY", -1])
		if g.preb:
			g.wf.append(["ANY", -1])
	g.ripara = (2 if g.az.has("VR") else 0) + poteri(g.inizio, 5, "REPAIR").size()
func mondi_bonus(i: int, tipo: String, non: int) -> Array:
	var g: Dictionary = S.g[i]
	return attive(i).filter(func(u): return c(u).wf and u != non and not g.merci.has(str(u)) and not g.prodotti.has(u) and (tipo == "ANY" or tipo_mondo(i, u) == tipo))
func p_prod_bonus(i: int) -> void:
	var g: Dictionary = S.g[i]
	while not g.wf.is_empty():
		var w: Array = g.wf.pop_front()
		var L := mondi_bonus(i, w[0], w[1])
		if L.is_empty():
			continue
		davanti(i, [["prod_bonus"]])
		chiedi(i, "prod_bonus", "Produci un bene su un mondo con bonus", L.map(func(u): return {"id": u, "c": u, "bene": tipo_mondo(i, u), "t": "%s su %s" % [NOME_TIPO[tipo_mondo(i, u)], nome(u)]}), 1, 1)
		return
func r_prod_bonus(i: int, _d: Dictionary, sc: Array) -> void:
	produci(i, sc[0].id)
func p_prod_ripara(i: int) -> void:
	var g: Dictionary = S.g[i]
	if not S.cfg.invasione or g.danni.is_empty():
		return
	var o := []
	for u in g.danni:
		if g.ripara > 0:
			o.append({"id": [u, "potere"], "c": u, "t": "Ripara %s gratis" % nome(u)})
			continue
		if g.mano.size() >= 2:
			o.append({"id": [u, "mano"], "c": u, "t": "Ripara %s scartando 2 carte" % nome(u)})
		if n_merci(i) > 0:
			o.append({"id": [u, "bene"], "c": u, "t": "Ripara %s scartando un bene" % nome(u)})
	if not o.is_empty():
		chiedi(i, "ripara", "Vuoi riparare un mondo danneggiato?", o, 0, 1, {"passa": "No", "mostra": true})
func r_ripara(i: int, _d: Dictionary, sc: Array) -> void:
	if sc.is_empty():
		return
	var g: Dictionary = S.g[i]
	var u: int = sc[0].id[0]
	davanti(i, [["prod_ripara"]])
	g.danni.erase(u)
	scrivi("%s ripara %s" % [g.nome, nome(u)], i, u)
	if ha(u, "WINDFALL") == false and c(u).prod:
		g.inizio.append(u)
		produci(i, u) if c(u).P[5].any(func(p): return p.k.has("PRODUCE") and p.k.size() == 1) else null
	match sc[0].id[1]:
		"potere": g.ripara -= 1
		"mano": davanti(i, [["scarta_n", 2, "Riparazione: scarta 2 carte"]])
		"bene": scarta_bene_tipo(i, "ANY")
func p_prod_scarti(i: int) -> void:
	## i poteri che costano una carta: produrre su questo mondo o su un mondo con bonus
	var g: Dictionary = S.g[i]
	if g.mano.is_empty():
		return
	for u in g.inizio:
		for p in c(u).P[5]:
			if not p.k.has("DISCARD") or usato(i, u, p) > 0:
				continue
			usa(i, u, p)
			if p.k.has("PRODUCE"):
				if not g.merci.has(str(u)) and not g.prodotti.has(u) and g.tab.has(u):
					davanti(i, [["prod_scarti"]])
					chiedi_mano(i, "prod_scarto", "%s: puoi scartare 1 carta per produrre" % nome(u), 0, 1, {"L": [u]})
					return
			else:
				var t: String = p.k.keys().filter(func(w): return w.begins_with("WINDFALL_"))[0].substr(9)
				var L := mondi_bonus(i, t, -1)
				if not L.is_empty():
					davanti(i, [["prod_scarti"]])
					chiedi_mano(i, "prod_scarto", "%s: puoi scartare 1 carta per produrre su un mondo con bonus" % nome(u), 0, 1, {"L": L})
					return
func r_prod_scarto(i: int, d: Dictionary, sc: Array) -> void:
	if sc.is_empty():
		return
	scarta(i, ids(sc))
	if d.L.size() == 1:
		produci(i, d.L[0])
	else:
		chiedi(i, "prod_bonus", "Su quale mondo produci?", d.L.map(func(u): return {"id": u, "c": u, "bene": tipo_mondo(i, u), "t": "%s su %s" % [NOME_TIPO[tipo_mondo(i, u)], nome(u)]}), 1, 1)
func p_prod_pesca(i: int) -> void:
	var g: Dictionary = S.g[i]
	var n := 0
	var t := {}
	for x in g.prod:
		t[x] = int(t.get(x, 0)) + 1
	for u in g.inizio:
		for p in C[S.t[u]].P[5]:
			if p.k.has("DRAW_DIFFERENT"):
				n += t.size()
			elif p.k.has("DRAW_EACH_ALIEN"):
				n += int(t.get("ALIEN", 0))
			elif p.k.has("DRAW_EACH_NOVELTY"):
				n += int(t.get("NOVELTY", 0))
			elif p.k.has("DRAW_EACH_RARE"):
				n += int(t.get("RARE", 0))
			elif p.k.has("DRAW_EVERY_TWO"):
				n += g.prod.size() / 2
	pesca(i, n)
	if not g.prod.is_empty() or n + g.pescate_v > 0:
		scrivi("%s produce %s%s" % [g.nome, "1 bene" if g.prod.size() == 1 else "%d beni" % g.prod.size(), " e pesca " + ncarte(n + g.pescate_v) if n + g.pescate_v > 0 else ""], i)
func a_prod_fine() -> void:
	for i in S.g.size():
		var g: Dictionary = S.g[i]
		for u in g.inizio:
			for p in C[S.t[u]].P[5]:
				var t := ""
				if p.k.has("DRAW_MOST_RARE"):
					t = "RARE"
				elif p.k.has("DRAW_MOST_NOVELTY"):
					t = "NOVELTY"
				elif p.k.has("DRAW_MOST_PRODUCED"):
					t = "*"
				elif p.k.has("PRESTIGE_MOST_CHROMO"):
					var mio := quanti(g.inizio, "c")
					var ok := mio > 0
					for j in S.g.size():
						if j != i and quanti(S.g[j].inizio, "c") >= mio:
							ok = false
					if ok:
						dai_prestigio(i, 1)
					continue
				if t == "":
					continue
				var q := func(h): return h.prod.filter(func(z): return t == "*" or z == t).size()
				var m: int = q.call(g)
				var primo := m > 0
				for j in S.g.size():
					if j != i and q.call(S.g[j]) >= m:
						primo = false
				if primo:
					pesca(i, p.v)

# ---------------------------------------------------------------- obiettivi
func valore_piu(i: int, k: String) -> int:
	match k:
		"industria": return attive(i).filter(func(u): return c(u).t == "m" and tipo_mondo(i, u) in ["NOVELTY", "RARE"]).size()
		"infrastrutture": return conta(i, func(c): return c.t == "s")
		"militare": return militare(attive(i))
		"produzione": return conta(i, func(c): return c.prod)
		"propaganda": return quanti(attive(i), "r")
		"ricerca": return conta(i, func(c): return not c.P[1].is_empty())
		"prestigio": return S.g[i].pre
		"prosperita": return conta(i, func(c): return c.P[4].any(func(p): return not p.k.keys()[0].begins_with("TRADE_") and not p.k.has("NO_TRADE") or p.k.has("TRADE_ACTION")))
	return 0
func soddisfa(i: int, k: String) -> bool:
	var g: Dictionary = S.g[i]
	var L := attive(i)
	match k:
		"status": return conta(i, func(c): return c.t == "s" and c.c == 6 and not c.v.is_empty()) > 0
		"diversita":
			var t := {}
			for u in L:
				if c(u).t == "m" and c(u).g != "":
					t[tipo_mondo(i, u)] = true
			return t.size() >= 4
		"scoperte": return conta(i, func(c): return c.F.has("ALIEN")) >= 3
		"surplus": return g.get("scartato_fine", 0) > 0
		"tenore": return g.pv >= 5
		"innovazione":
			for f in [1, 2, 3, 5]:
				if not L.any(func(u): return not c(u).P[f].is_empty()):
					return false
			var tr := func(p): return p.k.keys()[0].begins_with("TRADE_") and not p.k.has("TRADE_ACTION") or p.k.has("NO_TRADE")
			return L.any(func(u): return c(u).P[4].any(tr)) and L.any(func(u): return c(u).P[4].any(func(p): return not tr.call(p)))
		"ricchezze": return n_merci(i) >= 4
		"elevazione": return conta(i, func(c): return c.F.has("UPLIFT")) >= 3
		"espansione": return g.tab.size() >= 8
		"prestanza": return g.pre >= 2 and g.pv >= 3
		"influenza": return quanti(L, "i") >= 3 or quanti(L, "m") >= 4
		"paceguerra":
			if militare(L) < 0 and conta(i, func(c): return c.t == "m") >= 2:
				return true
			return quanti(L, "m") >= 2 and L.any(func(u): return c(u).P[3].any(func(p): return p.k.keys().any(func(w): return w.begins_with("TAKEOVER_") and w != "TAKEOVER_DEFENSE")))
	return false
func controlla_obiettivi(fase: String) -> void:
	for k in S.ob:
		var o: Dictionary = S.ob[k]
		if o.pr:
			if not o.di.is_empty() or (k == "surplus") != (fase == "fine"):
				continue
			for i in S.g.size():
				if soddisfa(i, k):
					o.di.append(i)
					scrivi("%s raggiunge l'obiettivo %s (3 PV)" % [S.g[i].nome, OB_PRIMO[k][1]], i)
		elif fase != "fine":
			var v := []
			var mx := 0
			for i in S.g.size():
				v.append(valore_piu(i, k))
				mx = maxi(mx, v[i])
			var mn: int = OB_PIU[k][3]
			if o.di >= 0 and v[o.di] < mn:
				o.di = -1
			if mx < mn:
				o.di = -1
				continue
			var chi := []
			for i in S.g.size():
				if v[i] == mx:
					chi.append(i)
			if o.di >= 0 and v[o.di] == mx:
				continue
			var prima: int = o.di
			o.di = chi[0] if chi.size() == 1 else -1
			if o.di >= 0 and o.di != prima:
				scrivi("%s prende l'obiettivo %s (5 PV)" % [S.g[o.di].nome, OB_PIU[k][1]], o.di)

# ---------------------------------------------------------------- fine del round e invasione
func a_fine_round() -> void:
	S.fase = "fine"
	for i in S.g.size():
		S.g[i].scartato_fine = 0
		if not S.g[i].has("rob"):
			S.g[i].coda.append(["limite"])
	S.agenda.append(["fine_round2"])
func limite(i: int) -> int:
	return 12 if attive(i).any(func(u): return ha(u, "DISCARD_TO_12")) else 10
func p_limite(i: int) -> void:
	var q: int = S.g[i].mano.size() - limite(i)
	if q > 0:
		chiedi_mano(i, "limite", "Limite di mano %d: scarta %s" % [limite(i), "1 carta" if q == 1 else "%d carte" % q], q, q)
func r_limite(i: int, _d: Dictionary, sc: Array) -> void:
	S.g[i].scartato_fine = sc.size()
	S.g[i].scarti_fine = ids(sc)
	scarta(i, ids(sc))
func a_fine_round2() -> void:
	for i in S.g.size():
		if not S.g[i].has("rob") and attive(i).any(func(u): return ha(u, "TAKE_DISCARDS")):
			for j in S.g.size():
				if j != i:
					if S.cfg.get("draft", 0):
						# col draft non si prendono le carte altrui: se ne pescano altrettante dal proprio mazzo
						pesca(i, S.g[j].get("scarti_fine", []).size())
						continue
					for u in S.g[j].get("scarti_fine", []):
						if S.scarti.has(u):
							S.scarti.erase(u)
							S.g[i].mano.append(u)
	for g in S.g:
		g.erase("scarti_fine")
	controlla_obiettivi("fine")
	if S.cfg.invasione and S.round >= 3:
		S.agenda.push_front(["invasione"])
	S.agenda.append(["controllo_fine"])
func a_invasione() -> void:
	var I: Dictionary = S.inv
	# dischi degli ammiragli
	var att := {}
	for k in I.pile:
		for i in I.pile[k]:
			att[i] = int(k)
	var seq := []
	if att.is_empty():
		seq = ordine()
	else:
		var ks: Array = I.pile.keys()
		ks.sort_custom(func(a, b): return int(a) > int(b))
		for k in ks:
			seq.append_array(I.pile[k])
	var nuovi := {}
	var tot := 0
	for i in S.g.size():
		nuovi[i] = militare_xeno(i)
		tot += nuovi[i]
	var pile := {}
	for k in I.pile:
		pile[k] = I.pile[k].filter(func(i): return nuovi[i] == int(k))
	var spostati := {}
	for i in seq:
		if att.has(i) and att[i] == nuovi[i]:
			continue
		var k := str(nuovi[i])
		if not spostati.has(k):
			spostati[k] = []
		if att.is_empty():
			spostati[k].push_front(i)
		else:
			spostati[k].append(i)
	for k in spostati:
		pile[k] = spostati[k] + pile.get(k, [])
	for k in pile.keys():
		if pile[k].is_empty():
			pile.erase(k)
	I.pile = pile
	I.totale = tot
	if tot >= I.respinta:
		I.fine = "respinti"
		scrivi("Gli Xeno sono respinti! Militare totale %d contro %d" % [tot, I.respinta])
		return
	var ord := []
	var ks2: Array = pile.keys()
	ks2.sort_custom(func(a, b): return int(a) > int(b))
	for k in ks2:
		ord.append_array(pile[k])
	for k in pile:
		pile[k].push_front(pile[k].pop_back())
	var carte := []
	for q in S.g.size():
		if I.mazzo.is_empty():
			I.mazzo = I.scarti
			I.scarti = []
			mescola(I.mazzo)
		carte.append(I.mazzo.pop_back())
	carte.sort_custom(func(a, b): return FORZA_INV[a] > FORZA_INV[b])
	I.vista = []
	for q in ord.size():
		I.vista.append({"i": ord[q], "carta": carte[q], "pos": q, "esito": ""})
		if carte[q] >= 15:
			I.scarti.append(carte[q])
	for g in S.g:
		g.usati = {}
		g.mt = 0
		g.mtx = 0
	for v in I.vista:
		S.g[v.i].coda.append(["difendi", v.carta])
	S.agenda.push_front(["invasione_fine"])
func forza_invasione(i: int, carta: int) -> int:
	var f: int = FORZA_INV[carta]
	return f if f < 100 else militare(attive(i)) + f - 100
func difesa_xeno(i: int) -> int:
	var n: int = militare_xeno(i) + S.g[i].mt + S.g[i].mtx
	for x in poteri(attive(i), 3, "XENO_DEFENSE"):
		if x[1].k.size() == 1:
			n += x[1].v
	return n
func p_difendi(i: int, carta: int) -> void:
	var f := forza_invasione(i, carta)
	var d := difesa_xeno(i)
	if d > f or d + max_temporaneo(i, true, -1, true) <= f:
		return
	chiedi(i, "difendi", "Invasione Xeno di forza %d, la tua difesa è %d: devi superarla" % [f, d], fonti(i, true, -1, true), 0, 1, {"carta": carta, "passa": "Non mi difendo", "mostra": true})
func r_difendi(i: int, d: Dictionary, sc: Array) -> void:
	if sc.is_empty():
		return
	davanti(i, [["difendi", d.carta]])
	aggiungi_temporaneo(i, sc[0].id)
func a_invasione_fine() -> void:
	var I: Dictionary = S.inv
	var salvi := 0
	for v in I.vista:
		var g: Dictionary = S.g[v.i]
		if difesa_xeno(v.i) > forza_invasione(v.i, v.carta):
			var n: int = PREMI[clampi(S.g.size(), 2, 5)][mini(v.pos, 4)]
			g.premi += n
			v.esito = "difeso"
			salvi += 1
			scrivi("%s respinge l'invasione (+%d PV)" % [g.nome, n], v.i)
		else:
			v.esito = "danno"
			var o := []
			for u in attive(v.i):
				if c(u).t == "m":
					o.append({"id": u, "c": u})
			if not o.is_empty():
				g.coda.append(["danno"])
			scrivi("%s non respinge l'invasione" % g.nome, v.i)
		g.mt = 0
		g.mtx = 0
	if salvi == 0:
		I.sconfitte += 1
		scrivi("Tutti gli imperi hanno ceduto: sconfitta %d di 2" % I.sconfitte)
		if I.sconfitte >= 2:
			I.fine = "sconfitta"
func p_danno(i: int) -> void:
	var o := []
	for u in attive(i):
		if c(u).t == "m":
			o.append({"id": u, "c": u, "t": nome(u)})
	chiedi(i, "danno", "Gli Xeno danneggiano un tuo mondo: quale?", o, 1, 1)
func r_danno(i: int, _d: Dictionary, sc: Array) -> void:
	if sc.is_empty():
		return
	var u: int = sc[0].id
	S.g[i].danni.append(u)
	var k := str(u)
	if S.g[i].merci.has(k):
		sg(i).append_array(S.g[i].merci[k])
		S.g[i].merci.erase(k)
	scrivi("%s è danneggiato" % nome(u), i, u)
func a_controllo_fine() -> void:
	var perche := ""
	for i in S.g.size():
		var g: Dictionary = S.g[i]
		var q := 14 if not g.has("rob") and attive(i).any(func(u): return ha(u, "GAME_END_14")) else 12
		var nc: int = g.tab.size() + (int(g.rob.posti) if g.has("rob") else 0)
		if nc >= q:
			perche = "%s ha %d carte nel tableau" % [g.nome, nc]
		if livello() == 3 and g.pre >= 15:
			perche = "%s ha %d prestigio" % [g.nome, g.pre]
		g.stat.append(punti(i).tot)
	if S.pv <= 0:
		perche = "i gettoni PV sono finiti"
	if S.cfg.invasione and S.inv.fine != "":
		perche = "gli Xeno sono respinti" if S.inv.fine == "respinti" else "gli Xeno hanno sconfitto l'impero"
	if perche == "" and S.round < 60:
		S.agenda.append(["inizio_round"])
		return
	S.fine = true
	S.fase = "finita"
	S.perche = perche
	S.classifica = classifica()
	scrivi("Fine della partita: %s" % perche)
	for r in S.classifica:
		scrivi("%s: %d PV" % [S.g[r.i].nome, r.tot], r.i)

# ---------------------------------------------------------------- punteggio
func punti_sei(i: int, u: int) -> int:
	## PV variabili di una carta (sviluppi da 6 e pochi mondi)
	var x := c(u)
	if x.v.is_empty():
		return 0
	var g: Dictionary = S.g[i]
	var L := attive(i)
	var n := 0
	for w in x.v:
		match w[1]:
			"THREE_VP": n += int(g.pv) / 3
			"TOTAL_MILITARY": n += militare(L)
			"NEGATIVE_MILITARY": n += maxi(0, -militare(L))
			"PRESTIGE": n += g.pre
			"KIND_GOOD":
				var t := {}
				for y in L:
					if c(y).t == "m" and c(y).g != "":
						t[tipo_mondo(i, y)] = true
				n += [0, 1, 3, 6, 10][t.size()]
	for y in L:
		var z: Dictionary = C[S.t[y]]
		var b := 0
		for w in x.v:
			if int(w[0]) > b and vale(i, y, z, w):
				b = int(w[0])
		n += b
	return n
func vale(i: int, y: int, z: Dictionary, w: Array) -> bool:
	var mondo: bool = z.t == "m"
	match w[1]:
		"NAME": return z.id == w[2]
		"DEVEL": return not mondo
		"SIX_DEVEL": return not mondo and z.c == 6
		"DEVEL_TRADE", "WORLD_TRADE", "NONMILITARY_TRADE":
			if mondo != (w[1] != "DEVEL_TRADE") or (w[1] == "NONMILITARY_TRADE" and z.mil):
				return false
			return z.P[4].any(func(p): return (p.k.keys()[0].begins_with("TRADE_") and not p.k.has("TRADE_ACTION")) or p.k.has("NO_TRADE"))
		"DEVEL_CONSUME", "WORLD_CONSUME":
			if mondo != (w[1] == "WORLD_CONSUME"):
				return false
			return z.P[4].any(func(p): return not (p.k.keys()[0].begins_with("TRADE_") and not p.k.has("TRADE_ACTION")) and not p.k.has("NO_TRADE"))
		"DEVEL_EXPLORE": return not mondo and not z.P[1].is_empty()
		"WORLD_EXPLORE": return mondo and not z.P[1].is_empty()
		"MILITARY": return mondo and z.mil
		"NONMILITARY_WORLD": return mondo and not z.mil
		"WORLD": return mondo
		"REBEL_MILITARY": return mondo and z.mil and z.F.has("REBEL")
		"XENO_MILITARY": return z.F.has("XENO")
		"ALIEN_FLAG": return z.F.has("ALIEN")
		"UPLIFT_FLAG": return z.F.has("UPLIFT")
		"CHROMO_FLAG": return z.F.has("CHROMO")
		"IMPERIUM_FLAG": return z.F.has("IMPERIUM")
		"REBEL_FLAG": return z.F.has("REBEL")
		"TERRAFORMING_FLAG": return z.F.has("TERRAFORMING")
		"ANTI_XENO_FLAG": return z.F.has("ANTI_XENO")
		"ANTI_XENO_WORLD": return mondo and z.F.has("ANTI_XENO")
		"ANTI_XENO_DEVEL": return not mondo and z.F.has("ANTI_XENO")
	if mondo and z.g != "":
		var t := tipo_mondo(i, y)
		if w[1] == t + "_PRODUCTION":
			return z.prod
		if w[1] == t + "_WINDFALL":
			return z.wf
	return false
func punti(i: int) -> Dictionary:
	var g: Dictionary = S.g[i]
	if g.has("rob") and g.rob.has("cr"):
		return Robot.punti(self, i)
	if attive(i).any(func(u): return c(u).g == "ANY"):
		var ora: String = g.oort
		var best := {}
		for t in TIPI:
			g.oort = t
			var p := punti1(i)
			if best.is_empty() or p.tot > best.tot:
				best = p
		g.oort = ora
		return best
	return punti1(i)
func punti1(i: int) -> Dictionary:
	var g: Dictionary = S.g[i]
	var carte := 0
	var sei := 0
	for u in attive(i):
		carte += c(u).pv
		sei += punti_sei(i, u)
	var ob: int = 0
	for k in S.ob:
		var o: Dictionary = S.ob[k]
		if o.pr:
			ob += 3 if o.di.has(i) else 0
		elif o.di == i:
			ob += 5
		else:
			var v := valore_piu(i, k)
			var mx := 0
			for j in S.g.size():
				mx = maxi(mx, valore_piu(j, k))
			if v >= OB_PIU[k][3] and v == mx:
				ob += 3
	var guerra: int = g.premi
	if S.cfg.invasione and S.fine and S.inv.fine != "sconfitta":
		var a := -99
		var b := 0
		for j in S.g.size():
			a = maxi(a, militare_xeno(j))
			b = maxi(b, S.g[j].contrib)
		if militare_xeno(i) == a:
			guerra += 5
		if b > 0 and g.contrib == b:
			guerra += 5
	return {"i": i, "carte": carte, "sei": sei, "pv": g.pv, "pre": g.pre, "ob": ob, "guerra": guerra, "tot": carte + sei + g.pv + g.pre + ob + guerra, "pari": g.mano.size() + n_merci(i)}
func classifica() -> Array:
	var r := []
	for i in S.g.size():
		r.append(punti(i))
	r.sort_custom(func(a, b): return a.tot > b.tot or (a.tot == b.tot and a.pari > b.pari))
	return r
