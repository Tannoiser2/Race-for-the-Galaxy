extends Control
## Menu, partita, giocatori IA, rete e finestre.

const VOCI_ESP := [["base", "Gioco base", "2-4 giocatori", "alpha_centauri"], ["gs", "The Gathering Storm", "2-5 giocatori", "separatist_colony"], ["rvi", "Rebel vs Imperium", "2-6 giocatori, con Gathering Storm", "imperium_warlord"], ["bow", "The Brink of War", "2-6 giocatori, con le due precedenti", "uplift_mercenary_force"], ["aa", "Alien Artifacts", "2-5 giocatori, col gioco base", "alien_artifact_hunters"], ["xi", "Xeno Invasion", "2-5 giocatori, col gioco base", "alien_first_contact_team"]]
const MAX_G := {"base": 4, "gs": 5, "rvi": 6, "bow": 6, "aa": 5, "xi": 5}
const NOMI_IA := ["Selene", "Orione", "Vega", "Altair", "Lyra", "Rigel", "Cassiopea", "Deneb"]

var rete: Rete
var tav: Tavolo
var strato: Control            # menu e finestre
var suoni := {}
var modo := ""                 # ia, tv, online, ospite
var m: Motore
var io := -1
var v := {}
var mia := {}
var sel := []
var inviata := -1
var scelte := {"esp": "base", "obiettivi": true, "conquiste": false, "invasione": false, "promo": false, "due": false, "ia": 2, "liv": 2, "nome": "Comandante", "audio": true, "diff": 2, "draft": 0}
var solo := false              # solitario contro il robot
var posti := []                # lobby: {uid, nome}
var url_stanza := ""
var errore := ""
var schermata := "menu"
var finestra := ""
var _ia := {}                  # ragionamento in corso
var _pausa := 0.0
var _pubblica := 0.0
var _salva := 0.0
var _remoto := 0.0
var _num := -1
var salvata := ""
var codice_partita := ""
var _fase_vista := ""

func _ready() -> void:
	randomize()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UI.tema()
	Motore.carica()
	var s := TextureRect.new()
	s.texture = UI.img("sfondo.webp")
	s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	s.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(s)
	tav = Tavolo.new()
	add_child(tav)
	tav.scelta.connect(_tocca)
	tav.conferma.connect(_conferma)
	tav.passa.connect(func(): _invia([]))
	tav.vai.connect(_apri)
	strato = Control.new()
	strato.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	strato.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(strato)
	rete = Rete.new()
	add_child(rete)
	rete.evento.connect(_evento)
	for n in ["carta", "fase", "tocca", "punti", "fine", "conquista"]:
		var a := AudioStreamPlayer.new()
		a.stream = load("res://assets/suoni/%s.wav" % n)
		a.volume_db = -8
		add_child(a)
		suoni[n] = a
	var j: Variant = JSON.parse_string(rete.carica("racegalaxy_scelte")) if rete.carica("racegalaxy_scelte") != "" else null
	if j is Dictionary:
		scelte.merge(Motore.intero(j), true)
	salvata = rete.carica("racegalaxy_partita")
	resized.connect(func(): if schermata != "gioco" or finestra != "": _ridisegna_menu())
	var q := rete.parametri()
	if q.has("s"):
		modo = "ospite"
		_entra(str(q.s))
	else:
		_menu()

func suona(n: String) -> void:
	if scelte.audio and suoni.has(n):
		suoni[n].play()

# ---------------------------------------------------------------- menu
func _ridisegna_menu() -> void:
	match schermata:
		"menu": _menu()
		"prepara": _prepara(modo)
		"stanza": _stanza()
	if schermata == "gioco" and finestra != "":
		_apri(finestra)
func _pagina() -> Control:
	UI.svuota(strato)
	tav.visible = false
	var c := Control.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	strato.add_child(c)
	return c
func _metti(p: Control, n: Control, r: Rect2) -> Control:
	n.position = r.position
	n.size = r.size
	p.add_child(n)
	return n
func _dim() -> Vector2:
	return get_viewport_rect().size
func _menu() -> void:
	schermata = "menu"
	finestra = ""
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	var cop := UI.quadro(UI.img("copertina.webp"), Vector2(H * .84 * .697, H * .84))
	var x := W * .07
	var f := Panel.new()
	f.add_theme_stylebox_override("panel", UI.neon(UI.NEON, 6))
	_metti(c, f, Rect2(x - 5, H * .08 - 5, H * .84 * .697 + 10, H * .84 + 10))
	cop.position = Vector2(x, H * .08)
	c.add_child(cop)
	var x2 := x + H * .84 * .697 + W * .05
	var w := W - x2 - W * .07
	var y := H * .10
	var t := UI.titolo("Costruisci la civiltà più prospera della galassia", int(minf(46, w / 19)))
	_metti(c, t, Rect2(x2, y, w, 60))
	y += 78
	var B := []
	if salvata != "":
		B.append(["Riprendi la partita", "Continua da dove eri rimasto", _riprendi_locale])
	B.append(["Gioca contro la IA", "Tu e da 1 a 5 avversari artificiali", func(): _prepara("ia")])
	B.append(["Solitario contro il robot", "L'avversario a dadi di The Gathering Storm", func(): _prepara("solo")])
	B.append(["Tavolo sulla TV", "Lo schermo fa da tavolo, si gioca dai telefoni con il QR code", func(): _prepara("tv")])
	B.append(["Partita online", "Apri una stanza e invita gli amici", func(): _prepara("online")])
	B.append(["Entra in una stanza", "Con il codice di 4 lettere", _chiedi_stanza])
	B.append(["Riprendi con il codice", "Da un altro dispositivo, con il codice di 6 lettere", _chiedi_codice])
	B.append(["Come si gioca", "Regole e consigli, fase per fase", func(): _regole(0)])
	var h := minf(98.0, (H * .92 - y - 40) / B.size())
	var primo: Button = null
	for b in B:
		var n := UI.bottone_scuro("", b[2], w, 30)
		_metti(c, n, Rect2(x2, y, w, h - 10))
		if primo == null:
			primo = n
		var l := UI.titolo(b[0], int(h * .34), UI.GHIACCIO)
		_metti(n, l, Rect2(22, h * .06, w - 40, h * .42))
		_metti(n, UI.testo(b[1], int(h * .225), UI.GRIGIO), Rect2(22, h * .47, w - 40, h * .32))
		y += h
	if errore != "":
		_metti(c, UI.testo(errore, 24, UI.ROSSO.lightened(.3)), Rect2(x2, y, w, 34))
		errore = ""
	primo.grab_focus()

func _prepara(q: String) -> void:
	modo = q
	if q == "solo":
		_prepara_solo()
		return
	schermata = "prepara"
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	var mx := W * .05
	var w := W - mx * 2
	_metti(c, UI.titolo({"ia": "Gioca contro la IA", "tv": "Tavolo sulla TV", "online": "Partita online"}[q], 50), Rect2(mx, 28, w, 64))
	# espansioni: la carta fa da pulsante
	_metti(c, UI.testo("Scegli il gioco", 26, UI.GRIGIO), Rect2(mx, 98, w, 34))
	var tw := (w - 5 * 16) / 6
	var ih := tw * .80
	var th := ih + 104
	for k in 6:
		var e: Array = VOCI_ESP[k]
		var att: bool = scelte.esp == e[0]
		var b := UI.bottone_scuro("", func():
			scelte.esp = e[0]
			suona("tocca")
			_prepara(modo), tw, 24)
		b.add_theme_stylebox_override("normal", UI.riquadro(Color(0.14, 0.22, 0.38) if att else Color(0.05, 0.08, 0.15, .95), UI.ORO if att else Color(UI.NEON, .4), 4 if att else 2, 10, 6))
		_metti(c, b, Rect2(mx + k * (tw + 16), 138, tw, th))
		var at := AtlasTexture.new()
		at.atlas = UI.img("carte/%s.webp" % e[3])
		at.region = Rect2(72, 124, 384, 330)
		var im := UI.quadro(at, Vector2(tw - 12, ih - 8))
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		im.position = Vector2(6, 6)
		b.add_child(im)
		var l := UI.titolo(e[1], int(minf(28, tw / 9.5)), UI.ORO if att else UI.GHIACCIO)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_metti(b, l, Rect2(4, ih + 2, tw - 8, 36))
		var p := UI.paragrafo(e[2], tw - 20, 19, UI.GRIGIO)
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_metti(b, p, Rect2(10, ih + 40, tw - 20, 54))
	var y := 138 + th + 26
	# opzioni della partita
	var o := [["obiettivi", "Obiettivi", "6 tessere da 3 e 5 PV", scelte.esp in ["gs", "rvi", "bow"]], ["conquiste", "Conquiste", "Attacca i mondi degli altri", scelte.esp in ["rvi", "bow"]], ["invasione", "Gioco dell'Invasione", "Gli Xeno attaccano dal terzo round", scelte.esp == "xi"],
		["due", "Due giocatori esperti", "In due: due azioni a testa", q != "ia" or scelte.ia == 1], ["promo", "Mondi iniziali promo", "Sei mondi in più tra cui partire", true]]
	var dm: int = Motore.MAX_DRAFT.get(scelte.esp, 0)
	o.append(["draft", "Draft", ["Ognuno si fa il suo mazzo", "Tutte le carte, una alla volta", "Circa 40 carte a testa"][scelte.draft] if dm and (q != "ia" or scelte.ia < dm) else ("Al massimo in %d" % dm if dm else "Da Gathering Storm in poi"), dm > 0 and (q != "ia" or scelte.ia < dm)])
	var x := mx
	var ow := (w - (o.size() - 1) * 16) / o.size()
	for k in o.size():
		var on: bool = int(scelte[o[k][0]]) > 0 and o[k][3]
		var b := UI.bottone_scuro("", func():
			scelte[o[k][0]] = (scelte.draft + 1) % 3 if o[k][0] == "draft" else not scelte[o[k][0]]
			suona("tocca")
			_prepara(modo), ow, 24, false)
		b.disabled = not o[k][3]
		b.add_theme_stylebox_override("normal", UI.riquadro(Color(0.14, 0.22, 0.38) if on else Color(0.05, 0.08, 0.15, .95), UI.ORO if on else Color(UI.NEON, .4), 3 if on else 2, 10, 6))
		b.add_theme_stylebox_override("disabled", UI.riquadro(Color(0.04, 0.05, 0.08, .8), Color(UI.NEON, .12), 2, 10, 6))
		_metti(c, b, Rect2(x, y, ow, 112))
		var col := UI.GHIACCIO if o[k][3] else Color(UI.GRIGIO, .35)
		_metti(b, UI.titolo(o[k][1], int(minf(28, ow / 11)), UI.ORO if on else col), Rect2(16, 6, ow - 80, 40))
		var st := UI.titolo((["No", "Intero", "Breve"][scelte.draft] if o[k][0] == "draft" else ("Sì" if on else "No")) if o[k][3] else "", 26, UI.ORO if on else UI.GRIGIO)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_metti(b, st, Rect2(ow - 70, 6, 54, 40))
		_metti(b, UI.paragrafo(o[k][2], ow - 26, 20, Color(UI.GRIGIO, 1.0 if o[k][3] else .35)), Rect2(14, 46, ow - 26, 58))
		x += ow + 16
	y += 134
	# avversari e nome
	if q == "ia":
		scelte.ia = clampi(scelte.ia, 1, MAX_G[scelte.esp] - 1)
		_metti(c, UI.testo("Avversari", 26, UI.GRIGIO), Rect2(mx, y, 200, 34))
		for k in range(1, MAX_G[scelte.esp]):
			_metti(c, UI.bottone_scuro(str(k), func():
				scelte.ia = k
				_prepara(modo), 74, 30, scelte.ia == k), Rect2(mx + (k - 1) * 84, y + 40, 74, 62))
	var lx := mx + (w * .34 if q == "ia" else 0.0)
	_metti(c, UI.testo("Difficoltà della IA", 26, UI.GRIGIO), Rect2(lx, y, 340, 34))
	var D := ["Facile", "Normale", "Difficile"]
	for k in 3:
		_metti(c, UI.bottone_scuro(D[k], func():
			scelte.liv = k + 1
			_prepara(modo), 150, 26, scelte.liv == k + 1), Rect2(lx + k * 160, y + 40, 150, 62))
	if q != "tv":
		var nx := mx + w * .66
		_metti(c, UI.testo("Il tuo nome", 26, UI.GRIGIO), Rect2(nx, y, 300, 34))
		var e := LineEdit.new()
		e.text = scelte.nome
		e.max_length = 14
		e.placeholder_text = "Il tuo nome"
		e.add_theme_font_size_override("font_size", 28)
		e.add_theme_stylebox_override("normal", UI.riquadro(Color(0.02, 0.03, 0.07), Color(UI.NEON, .6), 2, 8, 12))
		e.text_changed.connect(func(t): scelte.nome = t)
		_metti(c, e, Rect2(nx, y + 40, w * .34, 62))
	var by := H - 104
	_metti(c, UI.bottone_scuro("Indietro", _menu, 200, 30), Rect2(mx, by, 200, 72))
	var g := UI.bottone("Inizia" if q == "ia" else "Apri la stanza", func(): _comincia(), 380, 34, UI.ORO)
	_metti(c, g, Rect2(W - mx - 380, by, 380, 72))
	g.grab_focus()

func esp_solo() -> String:
	return scelte.esp if scelte.esp in ["base", "gs", "rvi", "bow"] else "gs"
func _prepara_solo() -> void:
	schermata = "prepara"
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	var mx := W * .05
	var w := W - mx * 2
	_metti(c, UI.titolo("Solitario contro il robot", 50), Rect2(mx, 28, w, 64))
	_metti(c, UI.testo("Scegli il gioco", 26, UI.GRIGIO), Rect2(mx, 98, w, 34))
	var tw := (w - 5 * 16) / 6
	var ih := tw * .80
	var th := ih + 104
	var desc := {"base": "Il robot parte da 5 mondi diversi", "gs": "9 mondi iniziali", "rvi": "12 mondi, con Gathering Storm", "bow": "16 mondi e il prestigio, con le due precedenti"}
	for k in 4:
		var e: Array = VOCI_ESP[k]
		var att: bool = esp_solo() == e[0]
		var b := UI.bottone_scuro("", func():
			scelte.esp = e[0]
			suona("tocca")
			_prepara("solo"), tw, 24)
		b.add_theme_stylebox_override("normal", UI.riquadro(Color(0.14, 0.22, 0.38) if att else Color(0.05, 0.08, 0.15, .95), UI.ORO if att else Color(UI.NEON, .4), 4 if att else 2, 10, 6))
		_metti(c, b, Rect2(mx + k * (tw + 16), 138, tw, th))
		var at := AtlasTexture.new()
		at.atlas = UI.img("carte/%s.webp" % e[3])
		at.region = Rect2(72, 124, 384, 330)
		var im := UI.quadro(at, Vector2(tw - 12, ih - 8))
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		im.position = Vector2(6, 6)
		b.add_child(im)
		var l := UI.titolo(e[1], int(minf(28, tw / 9.5)), UI.ORO if att else UI.GHIACCIO)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_metti(b, l, Rect2(4, ih + 2, tw - 8, 36))
		var p := UI.paragrafo(desc[e[0]], tw - 20, 19, UI.GRIGIO)
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_metti(b, p, Rect2(10, ih + 40, tw - 20, 54))
	# che cos'è il robot, con le facce dei suoi dadi
	var px := mx + 4 * (tw + 16) + 14
	var pw := W - mx - px
	var fw := minf(62.0, (pw - 7 * 6) / 8)
	var facce := ["I", "II", "III", "s", "x", "V", "u", "R"]
	for k in 8:
		var q := UI.quadro(UI.img("robot/d_%s.webp" % facce[k]), Vector2(fw, fw))
		q.position = Vector2(px + k * (fw + 6), 140)
		c.add_child(q)
	_metti(c, UI.paragrafo("Tu scegli due azioni a round, il robot tira due dadi. Non ha beni né poteri: pesca un mazzetto coperto, gira le carte e gioca le prime adatte, pagando con il credito. L'economia gli dà gettoni PV.\n\nIl suo mondo iniziale, tirato a sorte, cambia il suo carattere.", pw, 24), Rect2(px, 140 + fw + 18, pw, th - fw - 18))
	var y := 138 + th + 34
	_metti(c, UI.testo("Difficoltà", 26, UI.GRIGIO), Rect2(mx, y, 340, 34))
	var D := [["Facile", "Uno sviluppo da 6 PV"], ["Media", "Due sviluppi da 6 PV"], ["Difficile", "Tre sviluppi da 9 PV"]]
	var dw := minf(270.0, (w * .64 - 40) / 3)
	for k in 3:
		var att: bool = scelte.diff == k + 1
		var b := UI.bottone_scuro("", func():
			scelte.diff = k + 1
			suona("tocca")
			_prepara("solo"), dw, 24)
		b.add_theme_stylebox_override("normal", UI.riquadro(Color(0.14, 0.22, 0.38) if att else Color(0.05, 0.08, 0.15, .95), UI.ORO if att else Color(UI.NEON, .4), 3 if att else 2, 10, 6))
		_metti(c, b, Rect2(mx + k * (dw + 16), y + 42, dw, 96))
		_metti(b, UI.titolo(D[k][0], 30, UI.ORO if att else UI.GHIACCIO), Rect2(16, 6, dw - 24, 42))
		_metti(b, UI.testo(D[k][1], 20, UI.GRIGIO), Rect2(16, 52, dw - 24, 32))
	var nx := mx + w * .66
	_metti(c, UI.testo("Il tuo nome", 26, UI.GRIGIO), Rect2(nx, y, 300, 34))
	var e := LineEdit.new()
	e.text = scelte.nome
	e.max_length = 14
	e.placeholder_text = "Il tuo nome"
	e.add_theme_font_size_override("font_size", 28)
	e.add_theme_stylebox_override("normal", UI.riquadro(Color(0.02, 0.03, 0.07), Color(UI.NEON, .6), 2, 8, 12))
	e.text_changed.connect(func(t): scelte.nome = t)
	_metti(c, e, Rect2(nx, y + 42, w * .34, 62))
	var by := H - 104
	_metti(c, UI.bottone_scuro("Indietro", _menu, 200, 30), Rect2(mx, by, 200, 72))
	var g := UI.bottone("Inizia", func(): _comincia(), 380, 34, UI.ORO)
	_metti(c, g, Rect2(W - mx - 380, by, 380, 72))
	g.grab_focus()
func _salva_scelte() -> void:
	rete.salva("racegalaxy_scelte", JSON.stringify(scelte))
func _comincia() -> void:
	_salva_scelte()
	if scelte.nome.strip_edges() == "":
		scelte.nome = "Comandante"
	posti = []
	solo = modo == "solo"
	if solo:
		modo = "ia"
	if modo == "ia":
		_avvia_partita()
		return
	if not rete.web:
		errore = "Stanze e telefoni funzionano nella versione web"
		_menu()
		return
	errore = ""
	url_stanza = ""
	rete.avvia("")
	_stanza()

func _stanza() -> void:
	schermata = "stanza"
	var c := _pagina()
	var W := _dim().x
	var H := _dim().y
	if modo == "ospite":
		var p := UI.pannello()
		_metti(c, p, Rect2(W / 2 - 450, H / 2 - 130, 900, 260))
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		p.add_child(vb)
		for x in [UI.titolo("Stanza %s" % rete.codice if rete.codice != "" else "Mi collego...", 56), UI.testo(errore if errore != "" else "Aspetta che chi ospita faccia partire la partita", 28)]:
			x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vb.add_child(x)
		_metti(c, UI.bottone_scuro("Esci", func():
			rete.chiudi()
			_menu(), 180, 28), Rect2(30, H - 90, 180, 62))
		return
	var esp: String = VOCI_ESP.filter(func(e): return e[0] == scelte.esp)[0][1]
	_metti(c, UI.quadro(UI.img("logo.webp"), Vector2(520, 208)), Rect2(W * .06, 26, 520, 208))
	var mx := W * .06
	var lato := minf(H - 420, W * .30)
	var q := QR.new()
	q.dati = rete.qr(url_stanza) if url_stanza != "" else ""
	_metti(c, q, Rect2(mx, 254, lato, lato))
	_metti(c, UI.titolo(rete.codice if rete.codice != "" else "....", 92, UI.ORO), Rect2(mx, 254 + lato + 8, lato, 104))
	_metti(c, UI.testo("Inquadra il codice con il telefono, oppure entra dal sito con le 4 lettere", 22, UI.GRIGIO), Rect2(mx, 254 + lato + 112, W * .5, 30))
	var x := mx + lato + W * .06
	var w := W - x - W * .06
	_metti(c, UI.titolo(esp, 46), Rect2(x, 60, w, 60))
	var opz := []
	for k in [["obiettivi", "obiettivi", ["gs", "rvi", "bow"]], ["conquiste", "conquiste", ["rvi", "bow"]], ["invasione", "gioco dell'Invasione", ["xi"]], ["due", "due giocatori esperti", ["base", "gs", "rvi", "bow", "aa", "xi"]], ["promo", "mondi promo", ["base", "gs", "rvi", "bow", "aa", "xi"]]]:
		if scelte[k[0]] and scelte.esp in k[2]:
			opz.append(k[1])
	var dm: int = Motore.MAX_DRAFT.get(scelte.esp, 0)
	if scelte.draft and dm:
		opz.append(("draft" if scelte.draft == 1 else "draft breve") if _giocatori_stanza().size() <= dm else "niente draft: si fa al massimo in %d" % dm)
	_metti(c, UI.testo("Con " + ", ".join(opz) if not opz.is_empty() else "Regole normali", 24, UI.GRIGIO), Rect2(x, 122, w, 34))
	var L := _giocatori_stanza()
	var mxg: int = MAX_G[scelte.esp]
	var rh := minf(84.0, (H - 420) / mxg)
	for k in mxg:
		var p := Panel.new()
		var pieno := k < L.size()
		p.add_theme_stylebox_override("panel", UI.riquadro(Color(UI.COLORI[k], .25) if pieno else Color(0.04, 0.06, 0.1, .7), Color(UI.COLORI[k], .9 if pieno else .25), 2, 10, 0))
		_metti(c, p, Rect2(x, 178 + k * rh, w, rh - 10))
		_metti(p, UI.titolo(L[k].nome if pieno else "Posto libero", int(rh * .42), UI.GHIACCIO if pieno else Color(UI.GRIGIO, .4)), Rect2(20, 0, w - 200, rh - 12))
		if pieno and L[k].get("ia", false):
			var b := UI.bottone_scuro("Togli", func():
				posti.erase(L[k])
				_stanza(), 120, 22)
			_metti(p, b, Rect2(w - 134, 8, 120, rh - 28))
	var y := 178 + mxg * rh + 14
	var ba := UI.bottone_scuro("Aggiungi un giocatore IA", func():
		if _giocatori_stanza().size() < mxg:
			posti.append({"uid": "", "nome": _nome_ia(), "ia": true})
			_stanza(), 380, 28)
	ba.disabled = L.size() >= mxg
	_metti(c, ba, Rect2(x, y, 380, 66))
	var g := UI.bottone("Inizia la partita", _avvia_partita, 380, 34, UI.ORO)
	g.disabled = L.size() < 2
	_metti(c, g, Rect2(W - W * .06 - 380, H - 104, 380, 72))
	_metti(c, UI.bottone_scuro("Chiudi la stanza", func():
		rete.chiudi()
		_menu(), 260, 28), Rect2(mx, H - 96, 260, 64))
	if errore != "":
		_metti(c, UI.testo(errore, 24, UI.ROSSO.lightened(.3)), Rect2(x, H - 150, w, 34))
	(g if not g.disabled else ba).grab_focus()
func _nome_ia() -> String:
	var usati := posti.map(func(p): return p.nome)
	var N := NOMI_IA.filter(func(n): return not usati.has(n))
	return N[randi() % N.size()]
func _giocatori_stanza() -> Array:
	var L := []
	if modo == "online":
		L.append({"uid": "io", "nome": scelte.nome})
	return L + posti

func _avvia_partita() -> void:
	var gg := []
	if modo == "ia":
		gg.append({"uid": "io", "nome": scelte.nome, "col": 0})
		if solo:
			m = Motore.new()
			m.nuova({"esp": esp_solo(), "robot": true, "diff": scelte.diff}, gg + [{"nome": "Robot", "ia": true, "col": 5}])
			_nuovo_codice()
			_entra_gioco()
			return
		var N := NOMI_IA.duplicate()
		N.shuffle()
		for k in scelte.ia:
			gg.append({"nome": N[k], "ia": true, "liv": scelte.liv, "col": k + 1})
	else:
		for p in _giocatori_stanza():
			gg.append({"uid": p.uid, "nome": p.nome, "ia": p.get("ia", false), "liv": scelte.liv, "col": gg.size()})
	m = Motore.new()
	m.nuova({"esp": scelte.esp, "obiettivi": scelte.obiettivi, "conquiste": scelte.conquiste, "invasione": scelte.invasione, "promo": scelte.promo, "due": scelte.due, "draft": scelte.draft}, gg)
	_nuovo_codice()
	_entra_gioco()
func _nuovo_codice() -> void:
	codice_partita = ""
	for k in 6:
		codice_partita += "ABCDEFGHJKLMNPQRSTUVWXYZ"[randi() % 24]
	tav.visti = {}
func _entra_gioco() -> void:
	schermata = "gioco"
	finestra = ""
	UI.svuota(strato)
	tav.visible = true
	_ia = {}
	_num = -1
	inviata = -1
	_cambiato()

# ---------------------------------------------------------------- partita
func _cambiato() -> void:
	## la partita è andata avanti: ridisegna, pubblica e salva
	v = Vista.fai(m)
	_pubblica = .12
	_salva = .6
	_aggiorna()
func _aggiorna() -> void:
	mia = v.mani.get("io" if modo in ["ia", "online"] else (rete.uid if modo == "ospite" else "-"), {})
	io = int(mia.get("i", -1))
	var nd: int = int(mia.pend.nd) if mia.get("pend") != null else -1
	if nd != _num:
		sel = []
		_num = nd
	var ev := "%s%s" % [v.round, v.fase]
	if ev != _fase_vista:
		_fase_vista = ev
		suona("fine" if v.fine else "fase")
	for g in v.g:
		for x in g.tab:
			if not tav.visti.has(int(x[0])) and not tav.visti.is_empty():
				suona("carta")
	tav.mostra(v, io, mia, sel, nd >= 0 and nd == inviata)
	if v.fine and finestra == "":
		_apri("fine")
func _ridisegna() -> void:
	tav.mostra(v, io, mia, sel, int(mia.pend.nd) == inviata if mia.get("pend") != null else false)
func _tocca(k: int) -> void:
	var d: Variant = mia.get("pend")
	if d == null:
		return
	suona("tocca")
	if sel.has(k):
		if d.max == 1 and d.min <= 1:
			_conferma()
			return
		sel.erase(k)
	else:
		if d.max == 1:
			sel = []
		elif d.k == "azione":
			# al massimo le azioni richieste e una sola fra Prestigio e Ricerca
			var extra: bool = d.opz[k].id in ["P", "C"]
			var simili := sel.filter(func(z): return (d.opz[z].id in ["P", "C"]) == extra)
			if simili.size() >= (1 if extra else int(d.serve)):
				sel.erase(simili[0])
		elif d.vinc == "diversi":
			for z in sel.duplicate():
				if d.opz[z].b == d.opz[k].b:
					sel.erase(z)
		elif sel.size() >= d.max:
			sel.pop_front()
		sel.append(k)
	_ridisegna()
func _conferma() -> void:
	var d: Variant = mia.get("pend")
	if d != null and sel.size() >= d.min and sel.size() <= d.max:
		_invia(sel.duplicate())
func _invia(sc: Array) -> void:
	var d: Variant = mia.get("pend")
	if d == null:
		return
	if modo == "ospite":
		inviata = int(d.nd)
		rete.azione("a", {"nd": d.nd, "sc": sc})
		_ridisegna()
	elif m.rispondi(io, sc):
		_pausa = .25
		_cambiato()

func _process(dt: float) -> void:
	if m == null or schermata != "gioco" or modo == "ospite":
		return
	if _pubblica > 0:
		_pubblica -= dt
		if _pubblica <= 0 and modo in ["tv", "online"]:
			rete.stato(v)
	if _salva > 0:
		_salva -= dt
		if _salva <= 0:
			_scrivi_salvataggio()
	if _remoto > 0:
		_remoto -= dt
		if _remoto <= 0 and rete.web:
			rete.salva_campionato(codice_partita, salvata)
	if m.S.fine:
		return
	_pausa -= dt
	_lavora_ia()
func _lavora_ia() -> void:
	if not _ia.is_empty():
		var i: int = _ia.i
		if m.S.g[i].pend == null or m.S.g[i].pend.nd != _ia.nd or not m.S.g[i].ia:
			_ia = {}
			return
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 12:
			_ia.tot[_ia.k] += IA.prova(m, i, _ia.L[_ia.k], _ia.base + _ia.q * 977)
			randomize()
			_ia.k += 1
			if _ia.k == _ia.L.size():
				_ia.k = 0
				_ia.q += 1
				if _ia.q >= _ia.prove:
					var r := IA.esito(m, i, m.S.g[i].pend, _ia.L, _ia.tot, _ia.prove)
					_ia = {}
					if not m.rispondi(i, r):
						m.rispondi(i, IA.ripiego(m, i, m.S.g[i].pend))
					_cambiato()
					return
		return
	for i in m.ordine():
		var g: Dictionary = m.S.g[i]
		if not g.ia or g.pend == null:
			continue
		if g.pend.k == "azione" and g.liv > 1:
			var L := IA.candidati(m, i, g.pend)
			var tot := []
			tot.resize(L.size())
			tot.fill(0.0)
			_ia = {"i": i, "nd": g.pend.nd, "L": L, "tot": tot, "k": 0, "q": 0, "prove": IA.PROVE[g.liv], "base": randi()}
			return
		if _pausa > 0:
			return
		if not m.rispondi(i, IA.scegli(m, i)):
			m.rispondi(i, IA.ripiego(m, i, g.pend))
		_pausa = .32 if modo != "ia" or m.S.fase != "" else .12
		_cambiato()
		return

func _scrivi_salvataggio() -> void:
	if m.S.fine:
		salvata = ""
		rete.salva("racegalaxy_partita", "")
		return
	salvata = JSON.stringify({"S": m.S, "modo": modo, "codice": codice_partita, "stanza": rete.codice})
	rete.salva("racegalaxy_partita", salvata)
	if _remoto <= 0:
		_remoto = 4.0
func _riprendi_locale() -> void:
	_riprendi(salvata)
func _riprendi(j: String) -> void:
	var d: Variant = JSON.parse_string(j)
	if not d is Dictionary or not d.has("S"):
		errore = "Non trovo questa partita"
		salvata = ""
		_menu()
		return
	m = Motore.new()
	m.S = Motore.intero(d.S)
	modo = d.modo
	codice_partita = d.codice
	tav.visti = {}
	if modo in ["tv", "online"]:
		if rete.web:
			rete.avvia(d.get("stanza", ""))
	_entra_gioco()

# ---------------------------------------------------------------- rete
func _chiedi_stanza() -> void:
	_domanda("Entra in una stanza", "Codice di 4 lettere", 4, func(t):
		modo = "ospite"
		if scelte.nome == "Comandante":
			_domanda("Come ti chiami?", "Il tuo nome", 14, func(nome):
				scelte.nome = nome
				_salva_scelte()
				_entra(t))
		else:
			_entra(t))
func _chiedi_codice() -> void:
	_domanda("Riprendi una partita", "Codice di 6 lettere", 6, func(t):
		rete.chiedi_campionato(t.to_upper())
		errore = "Cerco la partita..."
		_menu())
func _domanda(t: String, ph: String, n: int, f: Callable) -> void:
	var c := _pagina()
	schermata = "domanda"
	var W := _dim().x
	var H := _dim().y
	var p := UI.pannello()
	_metti(c, p, Rect2(W / 2 - 380, H / 2 - 210, 760, 420))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 22)
	p.add_child(vb)
	vb.add_child(UI.titolo(t, 48))
	var e := LineEdit.new()
	e.placeholder_text = ph
	e.max_length = n
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_font_size_override("font_size", 52)
	e.add_theme_stylebox_override("normal", UI.riquadro(Color(0.02, 0.03, 0.07), Color(UI.NEON, .6), 2, 8, 12))
	e.text_changed.connect(func(x):
		var q := e.caret_column
		if n < 10:
			e.text = x.to_upper()
		e.caret_column = q)
	vb.add_child(e)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	vb.add_child(hb)
	hb.add_child(UI.bottone_scuro("Indietro", _menu, 220, 30))
	var ok := func():
		if e.text.length() == n or (n > 10 and e.text.strip_edges() != ""):
			f.call(e.text.strip_edges())
	var b := UI.bottone("Vai", ok, 300, 32, UI.ORO)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	hb.add_child(b)
	e.text_submitted.connect(func(_x): ok.call())
	e.grab_focus()
func _entra(cod: String) -> void:
	if not rete.web:
		errore = "Le stanze funzionano nella versione web"
		_menu()
		return
	errore = ""
	rete.entra(cod, scelte.nome)
	_stanza()
func _evento(e: Dictionary) -> void:
	match e.get("e", ""):
		"stanza":
			url_stanza = rete.url
			if schermata == "stanza":
				_stanza()
			elif schermata == "gioco":
				rete.stato(v)
		"dentro":
			if schermata == "stanza":
				_stanza()
		"entra":
			var u: String = e.uid
			if m != null and schermata == "gioco":
				rete.stato(v)
				return
			for p in posti:
				if p.uid == u:
					p.nome = str(e.nome).substr(0, 14)
					_stanza()
					return
			if schermata == "stanza" and _giocatori_stanza().size() < MAX_G[scelte.esp]:
				posti.append({"uid": u, "nome": str(e.nome).substr(0, 14)})
				suona("punti")
				_stanza()
		"esce":
			if schermata == "stanza":
				posti = posti.filter(func(p): return p.uid != e.uid)
				_stanza()
		"azione":
			var p: Variant = JSON.parse_string(str(e.get("p", "")))
			if m == null or not p is Dictionary or schermata != "gioco":
				return
			p = Motore.intero(p)
			if e.k == "a":
				for i in m.S.g.size():
					var g: Dictionary = m.S.g[i]
					if g.uid == e.uid and g.uid != "" and g.pend != null and g.pend.nd == p.nd and p.sc is Array:
						if m.rispondi(i, p.sc):
							_cambiato()
						return
			elif e.k == "posto":
				# un telefono nuovo prende il posto di un giocatore IA
				if m.S.g.any(func(g): return g.uid == e.uid) or not p.i is int or p.i < 0 or p.i >= m.S.g.size():
					return
				var g: Dictionary = m.S.g[p.i]
				if g.ia:
					g.ia = false
					g.uid = e.uid
					g.nome = str(p.get("nome", g.nome)).substr(0, 14)
					_ia = {}
					_cambiato()
		"stato":
			if modo != "ospite":
				return
			var j: Variant = JSON.parse_string(str(e.j))
			if j is Dictionary and j.has("g"):
				v = Motore.intero(j)
				if schermata != "gioco":
					schermata = "gioco"
					finestra = ""
					tav.visti = {}
					UI.svuota(strato)
					tav.visible = true
				if finestra == "fine" and not v.fine:
					_chiudi_finestra()
				_aggiorna()
		"campionato":
			if e.get("dati", "") != "":
				_riprendi(e.dati)
			else:
				errore = "Nessuna partita con il codice %s" % e.get("codice", "")
				_menu()
		"errore":
			errore = "Rete: %s" % e.get("msg", "")
			if schermata == "stanza":
				_stanza()

# ---------------------------------------------------------------- finestre durante la partita
func _chiudi_finestra() -> void:
	finestra = ""
	UI.svuota(strato)
func _velo(larg: float, alt: float, tit: String) -> Control:
	UI.svuota(strato)
	tav.chiudi_zoom()
	var W := _dim().x
	var H := _dim().y
	var b := ColorRect.new()
	b.color = Color(0, 0.01, 0.04, .72)
	_metti(strato, b, Rect2(0, 0, W, H))
	b.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and finestra != "fine": _chiudi_finestra())
	var p := Panel.new()
	var s := UI.neon(UI.NEON)
	s.bg_color.a = .985
	p.add_theme_stylebox_override("panel", s)
	larg = minf(larg, W - 40)
	alt = minf(alt, H - 40)
	_metti(strato, p, Rect2((W - larg) / 2, (H - alt) / 2, larg, alt))
	_metti(p, UI.titolo(tit, 46), Rect2(32, 16, larg - 240, 60))
	return p
func _apri(q: String) -> void:
	if q == finestra and q in ["menu", "diario", "obiettivi"] and strato.get_child_count() > 0:
		_chiudi_finestra()
		return
	finestra = q
	match q:
		"menu": _f_menu()
		"regole": _regole(0)
		"diario": _f_diario()
		"obiettivi": _f_obiettivi()
		"fine": _f_fine()
func _f_menu() -> void:
	var L := []
	L.append(["Continua", _chiudi_finestra])
	L.append(["Audio: %s" % ("sì" if scelte.audio else "no"), func():
		scelte.audio = not scelte.audio
		_salva_scelte()
		_f_menu()])
	L.append(["Schermo intero", rete.schermo_intero])
	if modo in ["tv", "online"]:
		L.append(["Giocatori e codice QR", _f_giocatori])
	L.append(["Esci dalla partita", func():
		if modo != "ospite":
			_scrivi_salvataggio()
		rete.chiudi()
		m = null
		_menu()])
	var p := _velo(620, 190 + L.size() * 84, "Menu")
	for k in L.size():
		_metti(p, UI.bottone_scuro(L[k][0], L[k][1], 556, 30), Rect2(32, 92 + k * 84, p.size.x - 64, 70))
	if modo != "ospite":
		_metti(p, UI.testo("Codice per riprendere altrove: %s" % codice_partita, 24, UI.ORO), Rect2(32, p.size.y - 62, p.size.x - 64, 40))
func _f_giocatori() -> void:
	var n: int = m.S.g.size()
	var p := _velo(1100, maxf(480, 130 + n * 84), "Stanza %s" % rete.codice)
	var q := QR.new()
	q.dati = rete.qr(url_stanza) if url_stanza != "" else ""
	_metti(p, q, Rect2(p.size.x - 372, 92, 340, 340))
	for k in n:
		var g: Dictionary = m.S.g[k]
		var r := Panel.new()
		r.add_theme_stylebox_override("panel", UI.riquadro(Color(UI.COLORI[g.col], .25), UI.COLORI[g.col], 2, 10, 0))
		_metti(p, r, Rect2(32, 92 + k * 84, p.size.x - 440, 72))
		_metti(r, UI.titolo(g.nome + (" (IA)" if g.ia else ""), 30, UI.GHIACCIO), Rect2(16, 0, 320, 70))
		if not g.ia and g.uid != "io":
			_metti(r, UI.bottone_scuro("Affida alla IA", func():
				g.ia = true
				g.uid = ""
				_cambiato()
				_f_giocatori(), 210, 24), Rect2(r.size.x - 226, 9, 210, 54))
	_metti(p, UI.bottone("Chiudi", _chiudi_finestra, 180, 28), Rect2(p.size.x - 212, 18, 180, 58))
func _f_diario() -> void:
	var H := _dim().y
	var p := _velo(1000, H - 80, "Diario")
	var y := 84.0
	var righe := int((p.size.y - 110) / 34)
	for e in v.log.slice(-righe):
		var c: Color = UI.GHIACCIO if e.i < 0 else UI.COLORI[int(v.g[int(e.i)].col)].lightened(.35)
		var l := UI.testo(e.t, 23, c if not e.t.begins_with("Round") else UI.ORO)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_metti(p, l, Rect2(32 if e.i < 0 else 54, y, p.size.x - 90, 32))
		y += 34
	_metti(p, UI.bottone("Chiudi", _chiudi_finestra, 180, 28), Rect2(p.size.x - 212, 18, 180, 58))
func _f_obiettivi() -> void:
	var p := _velo(1560, 640, "Obiettivi")
	var ks: Array = v.ob.keys()
	var w := (p.size.x - 64 - 20 * (ks.size() - 1)) / maxf(1, ks.size())
	for k in ks.size():
		var o: Dictionary = v.ob[ks[k]]
		var n: Array = Motore.OB_PRIMO[ks[k]] if o.pr else Motore.OB_PIU[ks[k]]
		var x := 32 + k * (w + 20)
		_metti(p, UI.quadro(UI.img("obiettivi/%s.webp" % ks[k]), Vector2(w, 250)), Rect2(x, 90, w, 250))
		var l := UI.paragrafo(n[1], w, 25, UI.NEON)
		_metti(p, l, Rect2(x, 350, w, 64))
		_metti(p, UI.paragrafo(n[2], w, 20), Rect2(x, 418, w, 110))
		var chi: Array = o.di if o.pr else ([o.di] if o.di >= 0 else [])
		_metti(p, UI.paragrafo("Preso da " + ", ".join(chi.map(func(i): return v.g[int(i)].nome)) if not chi.is_empty() else "Libero", w, 21, UI.ORO if not chi.is_empty() else UI.GRIGIO), Rect2(x, 540, w, 70))
	_metti(p, UI.bottone("Chiudi", _chiudi_finestra, 180, 28), Rect2(p.size.x - 212, 18, 180, 58))
func _f_fine() -> void:
	var C: Array = v.classifica
	var p := _velo(1500, 300 + C.size() * 92, "%s vince!" % v.g[int(C[0].i)].nome)
	var pe := UI.testo("Fine della partita: %s" % v.perche, 25, UI.GRIGIO)
	_metti(p, pe, Rect2(32, 74, p.size.x - 64, 34))
	var col := [["Carte", "carte"], ["Da 6", "sei"], ["Gettoni", "pv"]]
	if v.cfg.esp == "bow":
		col.append(["Prestigio", "pre"])
	if v.cfg.obiettivi:
		col.append(["Obiettivi", "ob"])
	if v.cfg.invasione:
		col.append(["Guerra", "guerra"])
	col.append(["Totale", "tot"])
	var x0 := 420.0
	var cw := (p.size.x - x0 - 32) / col.size()
	for k in col.size():
		var l := UI.titolo(col[k][0], 26, UI.GRIGIO)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_metti(p, l, Rect2(x0 + k * cw, 116, cw, 38))
	for r in C.size():
		var g: Dictionary = v.g[int(C[r].i)]
		var q := Panel.new()
		q.add_theme_stylebox_override("panel", UI.riquadro(Color(UI.COLORI[int(g.col)], .30 if r == 0 else .15), Color(UI.COLORI[int(g.col)], .9), 3 if r == 0 else 1, 10, 0))
		_metti(p, q, Rect2(24, 160 + r * 92, p.size.x - 48, 80))
		_metti(q, UI.titolo("%d. %s" % [r + 1, g.nome], 34, UI.GHIACCIO), Rect2(18, 0, 380, 78))
		for k in col.size():
			var l := UI.testo(str(int(C[r][col[k][1]])), 44 if col[k][1] == "tot" else 34, UI.ORO if col[k][1] == "tot" else UI.GHIACCIO, UI.font_numeri)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_metti(q, l, Rect2(x0 - 24 + k * cw, 0, cw, 78))
	var y := p.size.y - 96
	_metti(p, UI.bottone_scuro("Guarda il tavolo", _chiudi_e_resta, 260, 28), Rect2(32, y, 260, 68))
	_metti(p, UI.bottone_scuro("Replay", _replay, 220, 28), Rect2(308, y, 220, 68))
	_metti(p, UI.bottone_scuro("Menu", func():
		rete.chiudi()
		m = null
		_menu(), 200, 28), Rect2(544, y, 200, 68))
	if modo != "ospite":
		var b := UI.bottone("Rivincita", _rivincita, 300, 32, UI.ORO)
		_metti(p, b, Rect2(p.size.x - 332, y, 300, 68))
		b.grab_focus()
func _chiudi_e_resta() -> void:
	UI.svuota(strato)
	finestra = "tavolo"
	_metti(strato, UI.bottone("Punteggi", func():
		finestra = ""
		_apri("fine"), 200, 28, UI.ORO), Rect2(_dim().x / 2 - 100, _dim().y - 74, 200, 58))
func _rivincita() -> void:
	var gg := []
	for g in m.S.g:
		gg.append({"uid": g.uid, "nome": g.nome, "ia": g.ia, "liv": g.liv, "col": g.col})
	var cfg: Dictionary = {}
	for k in ["esp", "obiettivi", "conquiste", "invasione", "promo", "due", "robot", "diff", "draft"]:
		cfg[k] = m.S.cfg.get(k, false)
	m = Motore.new()
	m.nuova(cfg, gg)
	tav.visti = {}
	_entra_gioco()
func _regole(k: int) -> void:
	var gioco := schermata == "gioco"
	if not gioco:
		schermata = "regole"
		tav.visible = false
	var P: Array = Regole.PAGINE
	k = posmod(k, P.size())
	var W := _dim().x
	var H := _dim().y
	var p := _velo(W - 100, H - 70, P[k][0])
	var carte: Array = P[k][2]
	var ph := p.size.y - 200
	var larg := p.size.x - 64
	if not carte.is_empty():
		var area := larg * .52
		var g := Tavolo.griglia(carte.size(), area, ph, 14)
		for z in carte.size():
			var nome: String = carte[z]
			var t := UI.img("azioni/0_%s.webp" % nome.substr(1)) if nome[0] == "#" else UI.img("carte/%s.webp" % nome)
			_metti(p, UI.quadro(t, Vector2(g.cw, g.ch)), Rect2(p.size.x - 32 - area + (z % int(g.col)) * (g.cw + 14), 92 + (z / int(g.col)) * (g.ch + 14), g.cw, g.ch))
		larg = larg * .45
	var px := 29
	var r := UI.ricco(P[k][1], larg, px)
	_metti(p, r, Rect2(32, 98, larg, ph))
	var by := p.size.y - 86
	_metti(p, UI.bottone_scuro("Precedente", func(): _regole(k - 1), 220, 28), Rect2(32, by, 220, 64))
	var n := UI.testo("%d di %d" % [k + 1, P.size()], 26, UI.GRIGIO)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_metti(p, n, Rect2(p.size.x / 2 - 100, by + 12, 200, 40))
	var b := UI.bottone("Successiva", func(): _regole(k + 1), 220, 28)
	_metti(p, b, Rect2(p.size.x - 252, by, 220, 64))
	_metti(p, UI.bottone_scuro("Chiudi", _chiudi_finestra if gioco else _menu, 180, 28), Rect2(p.size.x - 212, 18, 180, 58))
	b.grab_focus()
	await get_tree().process_frame
	while is_instance_valid(r) and r.get_content_height() > ph and px > 18:
		px -= 2
		r.add_theme_font_size_override("normal_font_size", px)
		r.add_theme_font_size_override("bold_font_size", px)

# ---------------------------------------------------------------- replay continuo
func _replay() -> void:
	finestra = "replay"
	UI.svuota(strato)
	var R := Replay.new()
	R.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	strato.add_child(R)
	R.finito.connect(func():
		finestra = ""
		_apri("fine"))
	R.avvia(v, func(n): suona(n))
