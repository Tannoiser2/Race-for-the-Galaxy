class_name Tavolo
extends Control
## Disegna la partita a partire dalla vista (scripts/vista.gd). io = -1: tavolo per la TV, senza mani.

signal scelta(k: int)
signal conferma
signal passa
signal vai(cosa: String)

const RAP := 0.7102          # larghezza / altezza di una carta
var v: Dictionary = {}
var io := -1
var me: Dictionary = {}
var sel: Array = []
var attesa_invio := false
var visti := {}
var zoom: Control
var _t := 0.0
var _zoom_idx := -2
var _zoom_tx := ""
var _pul: Array = []         # nodi che pulsano
var mano_grande := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	zoom = Control.new()
	zoom.z_index = 50
	zoom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(zoom)
	resized.connect(func(): if not v.is_empty(): disegna())

func _process(d: float) -> void:
	if _zoom_idx > -2:
		_t -= d
		if _t <= 0.0 and zoom.get_child_count() == 0:
			_apri_zoom()
	var a := .65 + .35 * sin(Time.get_ticks_msec() / 260.0)
	for n in _pul:
		if is_instance_valid(n):
			n.modulate.a = a

func mostra(nuova: Dictionary, chi: int, mia: Dictionary, s: Array, inviata: bool) -> void:
	v = nuova
	io = chi
	me = mia
	sel = s
	attesa_invio = inviata
	disegna()

# ---------------------------------------------------------------- pezzi
func pulisci() -> void:
	_pul = []
	for c in get_children():
		if c != zoom:
			remove_child(c)
			c.queue_free()
	chiudi_zoom()
func metti(n: Control, r: Rect2, padre: Control = null) -> Control:
	if n is Button:
		n.custom_minimum_size = Vector2.ZERO
		for k in ["normal", "hover", "pressed", "disabled"]:
			var b: StyleBox = n.get_theme_stylebox(k)
			b.content_margin_top = 0
			b.content_margin_bottom = 0
	n.position = r.position
	n.size = r.size
	(padre if padre else self).add_child(n)
	return n
func etichetta(t: String, r: Rect2, px: int, col := UI.GHIACCIO, f: Font = null, al := HORIZONTAL_ALIGNMENT_LEFT, padre: Control = null) -> Label:
	var l := UI.testo(t, px, col, f)
	l.horizontal_alignment = al
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	metti(l, r, padre)
	return l
func fondo(r: Rect2, stile: StyleBox, padre: Control = null) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", stile)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	metti(p, r, padre)
	return p
static func griglia(n: int, w: float, h: float, gap := 6.0) -> Dictionary:
	## la disposizione che rende più grandi n carte in un rettangolo
	var best := {"cw": 0.0, "ch": 0.0, "col": 1, "rig": 1}
	n = maxi(1, n)
	for r in range(1, 5):
		var c := ceili(float(n) / r)
		var cw := minf((w - gap * (c - 1)) / c, (h - gap * (r - 1)) / r * RAP)
		if cw > best.cw:
			best = {"cw": cw, "ch": cw / RAP, "col": c, "rig": r}
	return best
func nodo_carta(tex: Texture2D, r: Rect2, idx := -1, opz := {}) -> Control:
	## opz: tocca (Callable), scelta, spenta, beni, danno, nuova, chiaro, tx
	var n := Control.new()
	n.position = r.position
	n.size = r.size
	n.pivot_offset = r.size / 2
	n.mouse_filter = Control.MOUSE_FILTER_STOP
	if opz.get("scelta", false):
		n.position.y -= r.size.y * float(opz.get("alza", .0))
	add_child(n)
	if opz.get("chiaro", false) or opz.get("scelta", false):
		var s := UI.riquadro(Color(0, 0, 0, 0), UI.ORO if opz.get("scelta", false) else Color(UI.NEON, .8), 4 if opz.get("scelta", false) else 2, 9)
		s.shadow_color = Color(s.border_color, .55)
		s.shadow_size = 12 if opz.get("scelta", false) else 6
		var p := fondo(Rect2(-4, -4, r.size.x + 8, r.size.y + 8), s, n)
		if not opz.get("scelta", false):
			_pul.append(p)
	var t := UI.quadro(tex, r.size)
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.size = r.size
	n.add_child(t)
	if opz.get("spenta", false):
		t.modulate = Color(.42, .46, .55)
	if opz.get("danno", false):
		t.modulate = Color(.6, .32, .25)
		n.add_child(UI.quadro(UI.img("segnalini/danno.webp"), Vector2(r.size.x * .55, r.size.x * .55)))
		n.get_child(-1).position = r.size / 2 - Vector2(r.size.x, r.size.x) * .275
	var beni: Array = opz.get("beni", [])
	if not beni.is_empty():
		var bw := r.size.x * .30
		var b := UI.quadro(UI.icona_t(UI.BENI[beni[0]]), Vector2(bw, bw * 1.33))
		b.position = Vector2(r.size.x - bw * 1.08, r.size.y - bw * 1.45)
		var om := fondo(Rect2(b.position - Vector2(3, 3), Vector2(bw * .78 + 6, bw * 1.33 + 6)), UI.riquadro(Color(0, 0, 0, .55), Color.WHITE, 2, 8), n)
		om.position.x += bw * .10
		n.add_child(b)
		if beni.size() > 1:
			etichetta(str(beni.size()), Rect2(b.position, Vector2(bw, bw * 1.3)), int(bw * .8), UI.NOTTE, UI.font_numeri, HORIZONTAL_ALIGNMENT_CENTER, n)
	if opz.get("nuova", false):
		n.scale = Vector2(1.35, 1.35)
		n.modulate.a = 0.0
		n.z_index = 5
		var tw := n.create_tween().set_parallel()
		tw.tween_property(n, "scale", Vector2.ONE, .45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "modulate:a", 1.0, .3)
		tw.chain().tween_property(n, "z_index", 0, 0.0)
	_aggancia(n, idx, opz.get("tocca", Callable()), opz.get("tx", ""), tex)
	return n
var _giu := -1
var _tex_zoom: Texture2D
func _aggancia(n: Control, idx: int, tocca: Callable, tx: String, tex: Texture2D) -> void:
	n.mouse_entered.connect(func():
		_zoom_idx = idx
		_zoom_tx = tx
		_tex_zoom = tex
		_t = .55)
	n.mouse_exited.connect(chiudi_zoom)
	n.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_giu = Time.get_ticks_msec()
				_zoom_idx = idx
				_zoom_tx = tx
				_tex_zoom = tex
				_t = .38
			else:
				var breve: bool = Time.get_ticks_msec() - _giu < 380
				chiudi_zoom()
				if breve and _giu > 0 and Rect2(Vector2.ZERO, n.size).has_point(e.position):
					if tocca.is_valid():
						tocca.call()
					elif idx >= 0:
						# un tocco su una carta senza azioni la ingrandisce
						_zoom_idx = idx
						_zoom_tx = tx
						_tex_zoom = tex
						_apri_zoom()
				_giu = -1
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			_zoom_idx = idx
			_zoom_tx = tx
			_tex_zoom = tex
			_apri_zoom())
func chiudi_zoom() -> void:
	_zoom_idx = -2
	UI.svuota(zoom)
func _apri_zoom() -> void:
	if _tex_zoom == null:
		return
	UI.svuota(zoom)
	move_child(zoom, -1)
	var m := get_local_mouse_position()
	var h := minf(704.0, size.y * .64)
	var w := h * RAP
	var L := 430.0
	var righe := testo_carta(_zoom_idx) if _zoom_idx >= 0 else _zoom_tx
	var tot := w + (L + 12 if righe != "" else 0.0)
	var x := size.x - tot - 24 if m.x < size.x / 2 else 24.0
	var y := clampf(m.y - h / 2, 12, size.y - h - 12)
	var f := fondo(Rect2(x - 12, y - 12, tot + 24, h + 24), UI.neon(UI.NEON), zoom)
	f.get_theme_stylebox("panel").bg_color = Color(0.03, 0.05, 0.1, .97)
	var q := UI.quadro(_tex_zoom, Vector2(w, h))
	q.position = Vector2(x, y)
	zoom.add_child(q)
	if righe != "":
		var r := UI.ricco(righe, L - 10, 23)
		r.position = Vector2(x + w + 16, y + 4)
		zoom.add_child(r)
		await get_tree().process_frame
		if is_instance_valid(r) and r.size.y > h:
			r.add_theme_font_size_override("normal_font_size", 18)
			r.add_theme_font_size_override("bold_font_size", 18)
static func testo_carta(idx: int) -> String:
	## tutti i poteri a parole, anche quelli che sulla carta sono solo icone
	var c: Dictionary = Motore.C[idx]
	var t := "[b]%s[/b]\n" % c.n
	if c.t == "s":
		t += "Sviluppo, costo %d" % c.c
	elif c.mil:
		t += "Mondo militare, difesa %d" % c.c
	else:
		t += "Mondo, costo %d" % c.c
	if not c.v.is_empty():
		t += ", PV variabili"
	else:
		t += ", %d PV" % c.pv
	if c.g != "":
		t += "\n%s: %s" % ["Mondo con bonus" if c.wf else "Mondo di produzione", "tipo a scelta" if c.g == "ANY" else Motore.NOME_TIPO[c.g]]
	if c.F.has("PRESTIGE"):
		t += "\nDà 1 {pre} quando lo giochi"
	for x in c.tx:
		t += "\n[color=#8cc7ff][b]%s[/b][/color] %s" % [x[0], x[1]] if x[0] != "" else "\n%s" % x[1]
	return t
func gettone(ic: String, val: String, x: float, y: float, h: float, col := UI.GHIACCIO, padre: Control = null) -> float:
	## icona e numero in fila; ritorna la x successiva
	var t := UI.quadro(UI.icona_t(ic), Vector2(h, h))
	t.position = Vector2(x, y)
	(padre if padre else self).add_child(t)
	var w := UI.font_numeri.get_string_size(val, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * .92)).x + 6
	etichetta(val, Rect2(x + h + 3, y, w + 6, h), int(h * .92), col, UI.font_numeri, HORIZONTAL_ALIGNMENT_LEFT, padre)
	return x + h + w + 16
func icona_robot(n: String, x: float, y: float, h: float, larg := 1.0) -> float:
	var t := UI.quadro(UI.img("robot/%s.webp" % n), Vector2(h * larg, h))
	t.position = Vector2(x, y)
	add_child(t)
	return x + h * larg
func pista_robot(b: Dictionary, mazzetto: int, x: float, y: float, h: float) -> float:
	## mazzetto, credito, economia, sviluppi da 6 ancora da giocare, dadi e faccia che vale il simbolo robot
	x = gettone("mano", str(mazzetto), x, y, h)
	for k in [["credito", b.cr, 1.37], ["economia", b.eco, 1.11]]:
		x = icona_robot(k[0], x, y, h, k[2]) + 5
		etichetta(str(int(k[1])), Rect2(x, y, h, h), int(h * .92), UI.GHIACCIO, UI.font_numeri)
		x += h * .62 + 14
	x = gettone("s6", str(int(b.sei)), x, y, h)
	x = icona_robot("d_R", x, y, h) + 5
	etichetta("=", Rect2(x, y, h * .6, h), int(h * .9), UI.GHIACCIO, UI.font_numeri)
	x = icona_robot("d_" + ("u" if b.eq == "*" else str(b.eq)), x + h * .55, y, h) + 22
	if not b.dadi.is_empty():
		etichetta("Dadi", Rect2(x, y, h * 1.9, h), int(h * .7), UI.GRIGIO)
		x += h * 1.6
		for f in b.dadi:
			x = icona_robot("d_" + ("u" if f == "*" else str(f)), x, y, h) + 6
	return x + 10
func gettone_pv(val: String, x: float, y: float, h: float) -> float:
	var t := UI.quadro(UI.icona_t("pv"), Vector2(h * 1.15, h * 1.15))
	t.position = Vector2(x, y - h * .07)
	add_child(t)
	etichetta(val, Rect2(x, y, h * 1.15, h), int(h * .68), UI.NOTTE, UI.font_numeri, HORIZONTAL_ALIGNMENT_CENTER)
	return x + h * 1.15 + 10

# ---------------------------------------------------------------- la partita
func disegna() -> void:
	pulisci()
	if v.is_empty():
		return
	var W := size.x
	var H := size.y
	var kb := clampf(H / 1080.0, .9, 1.25)
	var bh := 62.0 * kb
	barra(Rect2(0, 0, W, bh), kb)
	var y := bh + 8
	if io < 0:
		var tic := 54.0 * kb
		tavolo_tv(Rect2(10, y, W - 20, H - y - tic - 12))
		ultime(Rect2(10, H - tic - 6, W - 20, tic), 3)
	else:
		giocatore(Rect2(10, y, W - 20, H - y - 10), kb)
	for i in v.g.size():
		for x in v.g[i].tab:
			visti[int(x[0])] = true
	move_child(zoom, -1)

func barra(r: Rect2, kb: float) -> void:
	var s := UI.riquadro(Color(0.03, 0.05, 0.1, .92), Color(UI.NEON, .5), 0, 0, 0)
	s.border_width_bottom = 2
	fondo(r, s)
	var h := r.size.y
	var x := 14.0
	etichetta(("Draft" if v.fase == "draft" else "Round %d" % v.round), Rect2(x, 0, 150 * kb, h), int(32 * kb), UI.NEON, UI.font_titoli)
	x += 152 * kb
	# le fasi del round
	var F := ["I", "II", "III", "IV", "V"]
	for f in F:
		var fw := 82.0 * kb
		var att: bool = v.fase == f
		var c_e: bool = v.fasi.has(f)
		var st := UI.riquadro(UI.NEON if att else (Color(0.13, 0.22, 0.38) if c_e else Color(0.06, 0.08, 0.14)), Color(UI.NEON, 1.0 if c_e else .18), 2, 8, 0)
		fondo(Rect2(x, 7, fw, h - 14), st)
		var q := UI.quadro(UI.icona_t("f_" + f), Vector2(h * .5, h * .5))
		q.position = Vector2(x + fw - h * .5 - 7, h * .25)
		q.modulate.a = 1.0 if c_e or not v.riv else .25
		add_child(q)
		etichetta(f, Rect2(x + 4, 7, fw - h * .5 - 8, h - 14), int(27 * kb), UI.NOTTE if att else (UI.GHIACCIO if c_e or not v.riv else Color(UI.GRIGIO, .4)), UI.font_numeri, HORIZONTAL_ALIGNMENT_CENTER)
		x += fw + 5
	x += 10
	x = gettone_pv(str(int(v.pv)), x, h * .2, h * .6)
	if not v.cfg.get("draft", 0):
		x = gettone("mazzo", str(int(v.mazzo)), x, h * .2, h * .6)
	# obiettivi
	for k in v.ob:
		var o: Dictionary = v.ob[k]
		var t := UI.img("obiettivi/%s.webp" % k)
		var oh := h - 8
		var ow := oh * t.get_width() / t.get_height()
		var preso: bool = not o.di.is_empty() if o.pr else o.di >= 0
		var nome: Array = Motore.OB_PRIMO[k] if o.pr else Motore.OB_PIU[k]
		var tx := "[b]%s[/b] (%d PV)\n%s" % [nome[1], 3 if o.pr else 5, nome[2]]
		if preso:
			tx += "\n\nPreso da: " + (", ".join(o.di.map(func(i): return v.g[int(i)].nome)) if o.pr else v.g[int(o.di)].nome)
		nodo_carta(t, Rect2(x, 4, ow, oh), -1, {"tx": tx, "spenta": preso and o.pr, "tocca": func(): vai.emit("obiettivi")})
		if preso:
			var chi: Array = o.di if o.pr else [o.di]
			for z in chi.size():
				fondo(Rect2(x + 3 + z * 13, oh - 11, 16, 13), UI.riquadro(UI.COLORI[int(v.g[int(chi[z])].col)], Color.WHITE, 2, 4, 0))
		x += ow + 5
	if v.has("inv"):
		var t := "Respinta %d  -  Militare %d  -  Sconfitte %d/2" % [v.inv.respinta, v.inv.totale, v.inv.sconfitte]
		etichetta(t, Rect2(x + 6, 0, 480 * kb, h), int(24 * kb), UI.ORO, UI.font_titoli)
	var bx := r.size.x - 10
	for b in [["Menu", "menu"], ["Regole", "regole"], ["Diario", "diario"]]:
		var n := UI.bottone_scuro(b[0], func(): vai.emit(b[1]), 104 * kb, int(23 * kb))
		bx -= 104 * kb + 8
		metti(n, Rect2(bx, 7, 104 * kb, h - 14))

func riquadro_giocatore(r: Rect2, i: int, grande := false) -> void:
	## intestazione, azione scelta e tableau di un giocatore
	var g: Dictionary = v.g[i]
	var col: Color = UI.COLORI[int(g.col)]
	var st := UI.riquadro(Color(0.03, 0.05, 0.1, .74), Color(col, .95 if g.attende else .55), 2, 12, 0)
	if g.attende and not v.fine:
		st.shadow_color = Color(col, .4)
		st.shadow_size = 7
	fondo(r, st)
	var hh := clampf(r.size.y * .16, 30.0, 44.0)
	var ti := UI.riquadro(Color(col, .30), Color(0, 0, 0, 0), 0, 0, 0)
	ti.corner_radius_top_left = 11
	ti.corner_radius_top_right = 11
	fondo(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, hh)), ti)
	var x := r.position.x + 12
	var y := r.position.y + 2
	var stretto := r.size.x < 640
	var nw := clampf(r.size.x * .2, 110, 240)
	etichetta(g.nome, Rect2(x, y, nw, hh), int(hh * .68), Color.WHITE, UI.font_titoli)
	x += nw + 6
	var ih := hh * .72
	var iy := y + hh * .14
	x = gettone_pv(str(int(g.pv)), x, iy, ih)
	if v.cfg.esp == "bow":
		x = gettone("pre", str(int(g.pre)), x, iy, ih, Color(1, .7, .92))
		if v.capo.i == i or v.capo.pari.has(i):
			var cp := UI.quadro(UI.img("segnalini/%s.webp" % ("capo" if v.capo.i == i else "capo_pari")), Vector2(ih, ih * 1.2))
			cp.position = Vector2(x - 8, iy - ih * .1)
			add_child(cp)
			x += ih
	if g.has("rob"):
		x = pista_robot(g.rob, int(g.mano), x, iy, ih)
	else:
		x = gettone("mano", str(int(g.mano)), x, iy, ih)
		if g.has("mz"):
			x = gettone("mazzo", str(int(g.mz)), x, iy, ih)
		x = gettone("mil", ("+" if g.mil > 0 else "") + str(int(g.mil)), x, iy, ih, Color(1, .72, .72))
	if v.has("inv") and not stretto and not g.has("rob"):
		x = gettone("mx", str(int(g.milx)), x, iy, ih, Color(.75, .82, 1))
		if g.premi + g.contrib > 0:
			etichetta("Difesa %d PV" % g.premi, Rect2(x, y, 130, hh), int(hh * .5), UI.ORO)
	# totale e stato a destra
	var dx := r.end.x - 12
	etichetta("%d PV" % g.tot, Rect2(dx - 110, y, 110, hh), int(hh * .74), UI.ORO, UI.font_numeri, HORIZONTAL_ALIGNMENT_RIGHT)
	dx -= 118
	var stato := ""
	if v.fase == "" and not v.riv:
		stato = "sceglie" if g.attende else "pronto"
	elif g.attende:
		stato = "sceglie" if io != i else "tocca a te"
	if g.has("rob"):
		stato = ""
	if stato != "" and dx - x > 90:
		var l := etichetta(stato, Rect2(dx - 130, y, 130, hh), int(hh * .5), UI.ORO if g.attende else UI.VERDE, UI.font_testo, HORIZONTAL_ALIGNMENT_RIGHT)
		if g.attende:
			_pul.append(l)
	# azioni scelte
	var cx := r.position.x + 8
	var cy := r.position.y + hh + 7
	var ch := r.end.y - cy - 7
	var cw := r.size.x - 16
	var lat: Array = []
	if v.riv:
		for a in g.az:
			lat.append(["azioni/%d_%s.webp" % [int(g.col), a], Motore.NOME_AZIONE[a]])
		if g.extra != "":
			lat.append(["azioni/%d_P.webp" % int(g.col), Motore.NOME_AZIONE[g.extra]])
	elif g.scelto and not v.fine:
		lat.append(["azioni/%d_dorso.webp" % int(g.col), "Azione scelta"])
	elif not v.fine:
		lat.append(["", ""])
	if v.has("inv"):
		for z in v.inv.vista:
			if z.i == i:
				lat.append(["invasione/%02d.webp" % int(z.carta), "Invasione Xeno: " + {"": "in corso", "difeso": "respinta", "danno": "mondo danneggiato"}[z.esito]])
	var aw := minf(ch * RAP, cw * (.13 if grande else .17))
	for z in lat.size():
		var pas := 1.0 if lat.size() < 2 else minf(1.0, .62)
		var rr := Rect2(cx + z * aw * pas, cy + (ch - aw / RAP) / 2, aw, aw / RAP)
		if lat[z][0] == "":
			fondo(rr, UI.riquadro(Color(0, 0, 0, .2), Color(col, .3), 2, 8, 0))
		else:
			nodo_carta(UI.img(lat[z][0]), rr, -1, {"tx": "[b]%s[/b]" % lat[z][1]})
	if not lat.is_empty():
		var occ := aw * (1.0 + (lat.size() - 1) * .62) + 12
		cx += occ
		cw -= occ
	var n: int = g.tab.size()
	var segn: int = g.rob.posti if g.has("rob") else 0
	var gr := griglia(maxi(n + segn, 6 if grande else 7), cw, ch)
	var x0 := cx + 0.0
	var th: float = gr.rig * gr.ch + (gr.rig - 1) * 6
	for k in n:
		var u: int = g.tab[k][0]
		var rr := Rect2(x0 + (k % int(gr.col)) * (gr.cw + 6), cy + (ch - th) / 2 + floorf(k / float(gr.col)) * (gr.ch + 6), gr.cw, gr.ch)
		nodo_carta(UI.carta(int(g.tab[k][1])), rr, int(g.tab[k][1]), {"beni": g.beni.get(str(u), []), "danno": g.danni.has(u) or g.danni.has(float(u)), "nuova": not visti.has(u) and not visti.is_empty()})
	for k in range(n, n + segn):
		var rr := Rect2(x0 + (k % int(gr.col)) * (gr.cw + 6), cy + (ch - th) / 2 + floorf(k / float(gr.col)) * (gr.ch + 6), gr.cw, gr.ch)
		nodo_carta(UI.img("robot/sei%d.webp" % int(g.rob.val)), rr, -1, {"tx": "[b]Sviluppo da 6 del robot[/b]\nVale %d PV e conta come una carta." % int(g.rob.val)})
	if g.sotto > 0:
		etichetta("%d sotto" % g.sotto, Rect2(r.end.x - 110, r.end.y - 28, 100, 24), 18, UI.GRIGIO, null, HORIZONTAL_ALIGNMENT_RIGHT)

func tavolo_tv(r: Rect2) -> void:
	var n: int = v.g.size()
	var col := 1 if n <= 3 else 2
	var rig := ceili(float(n) / col)
	var gap := 8.0
	var w := (r.size.x - gap * (col - 1)) / col
	var h := (r.size.y - gap * (rig - 1)) / rig
	for i in n:
		var ww := w
		if n == 5 and i == 4:
			ww = r.size.x
		riquadro_giocatore(Rect2(r.position + Vector2((i % col) * (w + gap), (i / col) * (h + gap)), Vector2(ww, h)), i, n <= 3)

func ultime(r: Rect2, q: int) -> void:
	fondo(r, UI.riquadro(Color(0.03, 0.05, 0.1, .85), Color(UI.NEON, .35), 1, 8, 0))
	var L: Array = v.log.slice(-q)
	var w := (r.size.x - 20) / q
	for k in L.size():
		var e: Dictionary = L[k]
		var c: Color = UI.GHIACCIO if e.i < 0 else UI.COLORI[int(v.g[int(e.i)].col)].lightened(.35)
		var l := etichetta(e.t, Rect2(r.position + Vector2(10 + k * w, 0), Vector2(w - 12, r.size.y)), int(r.size.y * .42), Color(c, 1.0 if k == L.size() - 1 else .6))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.max_lines_visible = 2
		l.add_theme_constant_override("line_spacing", -6)

func giocatore(r: Rect2, kb: float) -> void:
	var p: Variant = me.get("pend")
	var d: Dictionary = p if p != null and not attesa_invio else {}
	var vassoio: bool = not d.is_empty() and not d.mano
	var n: int = v.g.size() - 1
	var H := r.size.y
	var W := r.size.x
	var gap := 7.0
	var hb := 50.0 * kb
	var hm := H * (.235 if vassoio else .285)
	var hv := H * .235 if vassoio else 0.0
	var ha := H * (.205 if vassoio else .285)
	if n >= 4 and W / 3 > 500:
		ha = H * (.27 if vassoio else .34)
	if d.get("k", "") == "azione":
		hv = H * .25
	var ht := H - hb - hm - hv - ha - gap * (4 if vassoio else 3)
	var y := r.position.y
	# avversari
	var alt := []
	for q in range(1, v.g.size()):
		alt.append((io + q) % v.g.size())
	if n > 0:
		var col := n if n <= 3 else ceili(n / 2.0)
		var rig := ceili(float(n) / col)
		var w := (W - gap * (col - 1)) / col
		var h := (ha - gap * (rig - 1)) / rig
		for k in n:
			riquadro_giocatore(Rect2(r.position.x + (k % col) * (w + gap), y + (k / col) * (h + gap), w, h), alt[k])
	y += ha + gap
	riquadro_giocatore(Rect2(r.position.x, y, W, ht), io, true)
	y += ht + gap
	if vassoio:
		disegna_vassoio(Rect2(r.position.x, y, W, hv), d)
		y += hv + gap
	riga_decisione(Rect2(r.position.x, y, W, hb), d, kb)
	y += hb + gap
	disegna_mano(Rect2(r.position.x, y, W, hm), d)

func riga_decisione(r: Rect2, d: Dictionary, kb: float) -> void:
	var att := not d.is_empty()
	var st := UI.riquadro(Color(0.10, 0.17, 0.32, .96) if att else Color(0.03, 0.05, 0.1, .8), UI.NEON if att else Color(UI.NEON, .3), 2, 10, 0)
	fondo(r, st)
	var bx := r.end.x - 6
	var bh := r.size.y - 10
	if att:
		var unica: bool = d.max == 1 and d.min <= 1
		var ok: bool = sel.size() >= d.min and sel.size() <= d.max and not (sel.is_empty() and d.passa != "")
		if d.min > 0 or not sel.is_empty() or d.passa == "":
			var b := UI.bottone("Conferma", func(): conferma.emit(), 190 * kb, int(26 * kb), UI.ORO)
			b.disabled = not ok
			bx -= 190 * kb
			metti(b, Rect2(bx, r.position.y + 5, 190 * kb, bh))
			bx -= 8
		if d.min == 0:
			var t: String = d.passa if d.passa != "" else "Nessuna"
			var w := maxf(150 * kb, UI.font_titoli.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(25 * kb)).x + 36)
			bx -= w
			metti(UI.bottone_scuro(t, func(): passa.emit(), w, int(25 * kb)), Rect2(bx, r.position.y + 5, w, bh))
			bx -= 8
		if d.max > 1 and d.k != "azione":
			var t := "%d di %s" % [sel.size(), str(int(d.min)) if d.min == d.max else "massimo %d" % d.max]
			bx -= 160
			etichetta(t, Rect2(bx, r.position.y, 152, r.size.y), int(25 * kb), UI.ORO, UI.font_numeri, HORIZONTAL_ALIGNMENT_RIGHT)
		etichetta(d.tit, Rect2(r.position.x + 16, r.position.y, bx - r.position.x - 24, r.size.y), int(27 * kb), Color.WHITE, UI.font_grassetto)
	else:
		var t := ""
		if attesa_invio:
			t = "Scelta inviata"
		elif v.fine:
			t = "Partita finita"
		else:
			var chi := []
			for g in v.g:
				if g.attende:
					chi.append(g.nome)
			t = "In attesa di %s" % ", ".join(chi) if not chi.is_empty() else ""
		etichetta(t, Rect2(r.position.x + 16, r.position.y, r.size.x * .3, r.size.y), int(25 * kb), UI.GRIGIO)
		if not v.log.is_empty():
			etichetta(v.log[-1].t, Rect2(r.position.x + r.size.x * .32, r.position.y, r.size.x * .66, r.size.y), int(23 * kb), Color(UI.GHIACCIO, .75), null, HORIZONTAL_ALIGNMENT_RIGHT)

func disegna_mano(r: Rect2, d: Dictionary) -> void:
	var L: Array = me.get("mano", [])
	if L.is_empty():
		etichetta("Qui vedrai le carte che scegli" if v.fase == "draft" else "Mano vuota", r, 26, Color(UI.GRIGIO, .5), null, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var h := r.size.y - 8
	var w := h * RAP
	var passo := minf(w + 8, (r.size.x - w) / maxf(1, L.size() - 1))
	var x0 := r.position.x + (r.size.x - w - passo * (L.size() - 1)) / 2
	var att: bool = not d.is_empty() and d.mano
	for k in L.size():
		var u: int = L[k][0]
		var q := -1
		if att:
			for z in d.opz.size():
				if int(d.opz[z].get("u", -1)) == u:
					q = z
		var s: bool = q >= 0 and sel.has(q)
		var o := {"spenta": att and q < 0, "scelta": s, "alza": .07, "chiaro": att and q >= 0 and not s and (d.nuove.has(u) or d.nuove.has(float(u)))}
		if q >= 0:
			o.tocca = func(): scelta.emit(q)
		var n := nodo_carta(UI.carta(int(L[k][1])), Rect2(x0 + k * passo, r.position.y + 6, w, h - 4), int(L[k][1]), o)
		if q >= 0 and d.opz[q].has("costo"):
			var co: int = d.opz[q].costo
			var e := etichetta("Paghi %d" % co if co > 0 else "Gratis", Rect2(w * .12, h * .86, w * .76, h * .11), int(h * .078), UI.NOTTE, UI.font_titoli, HORIZONTAL_ALIGNMENT_CENTER, n)
			e.add_theme_stylebox_override("normal", UI.riquadro(UI.ORO, Color.WHITE, 1, 6, 0))

func disegna_vassoio(r: Rect2, d: Dictionary) -> void:
	fondo(r, UI.neon(UI.ORO, 12, 0))
	var O: Array = d.opz
	var h := r.size.y - 20
	var solo_carte := O.all(func(o): return (o.has("c") and o.t in ["", Motore.C[int(o.c)].n]) or o.has("a"))
	if solo_carte:
		var w := h * RAP
		var passo := minf(w + 12, (r.size.x - 30 - w) / maxf(1, O.size() - 1))
		var x0 := r.position.x + (r.size.x - w - passo * (O.size() - 1)) / 2
		for k in O.size():
			var o: Dictionary = O[k]
			var s := sel.has(k)
			var rr := Rect2(x0 + k * passo, r.position.y + 10, w, h)
			if o.has("a"):
				var col: int = v.g[io].col
				var n := nodo_carta(UI.img("azioni/%d_%s.webp" % [col, o.a]), rr, -1, {"scelta": s, "alza": .03, "tx": aiuto_azione(o.id), "tocca": func(): scelta.emit(k)})
				if o.id in ["P", "C"]:
					var e := etichetta(Motore.NOME_AZIONE[o.id], Rect2(w * .06, h * .84, w * .88, h * .13), int(h * .085), UI.NOTTE, UI.font_titoli, HORIZONTAL_ALIGNMENT_CENTER, n)
					e.add_theme_stylebox_override("normal", UI.riquadro(UI.ORO if o.id == "C" else UI.PRESTIGIO.lightened(.35), Color.WHITE, 1, 6, 0))
			else:
				nodo_carta(UI.carta(int(o.c)), rr, int(o.c), {"scelta": s, "alza": .03, "tocca": func(): scelta.emit(k)})
		return
	# voci con testo
	var n := O.size()
	var col := 1
	var best := 0.0
	for c in range(1, 9):
		var righe := ceili(float(n) / c)
		var a := minf((r.size.x - 20.0) / c, 620.0)
		var b := minf(h / righe, 96.0)
		var q := minf(a / 400.0, 1.0) * minf(b / 72.0, 1.0)
		if q > best + .01:
			best = q
			col = c
	var righe2 := ceili(float(n) / col)
	var vw := minf((r.size.x - 20.0 - 8 * (col - 1)) / col, 700.0)
	var vh := minf((h - 6 * (righe2 - 1)) / righe2, 104.0)
	var tx0 := r.position.x + (r.size.x - vw * col - 8 * (col - 1)) / 2
	var ty0 := r.position.y + 10 + (h - vh * righe2 - 6 * (righe2 - 1)) / 2
	for k in n:
		var o: Dictionary = O[k]
		var rr := Rect2(tx0 + (k % col) * (vw + 8), ty0 + (k / col) * (vh + 6), vw, vh)
		voce(rr, o, k)
func voce(rr: Rect2, o: Dictionary, k: int) -> void:
	var s := sel.has(k)
	var b := Panel.new()
	b.add_theme_stylebox_override("panel", UI.riquadro(Color(0.22, 0.30, 0.46) if s else Color(0.08, 0.12, 0.22), UI.ORO if s else Color(UI.NEON, .6), 3 if s else 2, 8, 0))
	metti(b, rr)
	var x := 8.0
	var h := rr.size.y
	if o.has("c"):
		var t := UI.quadro(UI.carta(int(o.c)), Vector2((h - 8) * RAP, h - 8))
		t.position = Vector2(6, 4)
		b.add_child(t)
		x = (h - 8) * RAP + 14
	if o.has("b"):
		var t := UI.quadro(UI.icona_t(UI.BENI[o.b]), Vector2(h * .42, h * .6))
		t.position = Vector2(x, h * .2)
		b.add_child(t)
		x += h * .42 + 6
	var tx: String = o.t if o.t != "" else (Motore.C[int(o.c)].n if o.has("c") else "")
	var w := rr.size.x - x - 8
	var px := 24
	while px > 15 and UI.font_testo.get_multiline_string_size(tx.replace("{", "").replace("}", ""), HORIZONTAL_ALIGNMENT_LEFT, w, px).y > h - 6:
		px -= 1
	var l := UI.ricco(tx, w, px)
	b.add_child(l)
	l.position = Vector2(x, 4)
	l.size = Vector2(w, h - 8)
	l.fit_content = false
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.gui_input.connect(func(e): if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed: scelta.emit(k))
	if o.has("c"):
		b.mouse_entered.connect(func():
			_zoom_idx = int(o.c)
			_tex_zoom = UI.carta(int(o.c))
			_t = .7)
		b.mouse_exited.connect(chiudi_zoom)
static func aiuto_azione(a: String) -> String:
	return {"I5": "[b]Esplora +5[/b]\nTutti pescano 2 carte e ne tengono 1. Tu ne guardi 5 in più.", "I1": "[b]Esplora +1, +1[/b]\nTutti pescano 2 carte e ne tengono 1. Tu ne peschi 1 in più e ne tieni 1 in più.",
		"II": "[b]Sviluppa[/b]\nTutti possono giocare uno sviluppo {s} pagandone il costo in carte. Tu paghi 1 in meno.", "III": "[b]Colonizza[/b]\nTutti possono colonizzare un mondo {m} o conquistarne uno militare {mm}. Tu poi peschi 1 carta.",
		"IVs": "[b]Consuma: Commercio[/b]\nPrima vendi un bene per carte: {N} 2, {R} 3, {G} 4, {A} 5. Poi tutti usano i poteri di Consumo.", "IVx": "[b]Consuma: 2 x PV[/b]\nTutti usano i poteri di Consumo. Tu ricevi il doppio dei gettoni PV.",
		"V": "[b]Produci[/b]\nTutti i mondi di produzione senza bene ne ricevono uno. Tu ne metti uno anche su un mondo con bonus {wq}.", "VR": "[b]Produci: Ripara[/b]\nTutti producono. Tu ripari fino a 2 mondi danneggiati.",
		"P": "[b]Bonus Prestigio[/b]\nUna volta a partita, costa 1 {pre}. Rafforza l'azione scelta: Esplora +6 e tieni 1 in più; Sviluppa paghi 3 in meno; Colonizza paghi 3 in meno e +2 Militare; Commercio +3 carte, PV doppi e 2 carte per 1 PV l'una; 2 x PV diventa 3 x; Produci pesca 3 carte e un secondo mondo con bonus.",
		"C": "[b]Ricerca[/b]\nUna volta a partita, gratis: scegli una categoria e cerca nel mazzo una carta che le corrisponda."}.get(a, "")
