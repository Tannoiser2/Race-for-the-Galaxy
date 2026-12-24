class_name Replay
extends Control
## Tutta la partita di seguito, senza pause: le carte arrivano nei tableau e le barre dei punti crescono insieme.
signal finito
var v := {}
var ev: Array = []
var k := 0
var t := 0.0
var passo := .5
var zone := []
var nodi := []
var punti := []
var barre := []
var numeri := []
var titolo: Label
var suona: Callable
var chiuso := false
func avvia(vista: Dictionary, s: Callable) -> void:
	v = vista
	suona = s
	ev = v.storia
	passo = clampf(38.0 / maxf(1, ev.size()), .28, .85)
	var W := get_viewport_rect().size.x
	var H := get_viewport_rect().size.y
	var f := TextureRect.new()
	f.texture = UI.img("sfondo.webp")
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	f.size = Vector2(W, H)
	add_child(f)
	titolo = UI.titolo("", 40)
	titolo.position = Vector2(24, 8)
	add_child(titolo)
	var b := UI.bottone("Chiudi", _fine, 180, 28)
	b.position = Vector2(W - 204, 8)
	b.size = Vector2(180, 54)
	add_child(b)
	var n: int = v.g.size()
	var col := 1 if n <= 3 else 2
	var rig := ceili(float(n) / col)
	var w := (W - 32 - 10 * (col - 1)) / col
	var h := (H - 84 - 10 * (rig - 1)) / rig
	for i in n:
		var c: Color = UI.COLORI[int(v.g[i].col)]
		var r := Rect2(16 + (i % col) * (w + 10), 72 + (i / col) * (h + 10), w, h)
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", UI.riquadro(Color(0.03, 0.05, 0.1, .74), Color(c, .7), 2, 12, 0))
		p.position = r.position
		p.size = r.size
		add_child(p)
		var l := UI.titolo(v.g[i].nome, 30, Color.WHITE)
		l.position = Vector2(14, 2)
		p.add_child(l)
		var ba := Panel.new()
		ba.add_theme_stylebox_override("panel", UI.riquadro(c, Color.WHITE, 1, 6, 0))
		ba.position = Vector2(250, 11)
		ba.size = Vector2(4, 24)
		p.add_child(ba)
		var nu := UI.testo("0", 32, UI.ORO, UI.font_numeri)
		nu.position = Vector2(262, 1)
		p.add_child(nu)
		barre.append(ba)
		numeri.append(nu)
		zone.append(Rect2(r.position + Vector2(10, 48), Vector2(w - 20, h - 58)))
		nodi.append([])
		punti.append(0.0)
	set_process(true)
func _process(d: float) -> void:
	if v.is_empty() or chiuso:
		return
	t += d
	while k < ev.size() and t >= k * passo:
		_evento(ev[k])
		k += 1
	# punti: si interpola fra i totali di fine round
	var mx := 1.0
	for g in v.g:
		for x in g.stat:
			mx = maxf(mx, x)
	for r in v.classifica:
		mx = maxf(mx, r.tot)
	var q := clampf(t / (ev.size() * passo + 1.2), 0, 1)
	for i in v.g.size():
		var st: Array = [0] + v.g[i].stat
		for r in v.classifica:
			if r.i == i:
				st[-1] = r.tot
		var pos: float = q * (st.size() - 1)
		var a := int(pos)
		var val: float = lerpf(st[a], st[mini(a + 1, st.size() - 1)], pos - a)
		punti[i] = val
		var larg: float = zone[i].size.x - 350
		barre[i].size.x = maxf(4, larg * val / mx)
		numeri[i].position.x = 262 + barre[i].size.x - 4
		numeri[i].text = str(int(round(val)))
	if t > ev.size() * passo + 4.0:
		_fine()
func _fine() -> void:
	if not chiuso:
		chiuso = true
		finito.emit()
func _evento(e: Array) -> void:
	var i: int = e[1]
	titolo.text = "Round %d" % e[0]
	if e[3] == "-":
		for n in nodi[i]:
			if n.get_meta("c") == e[2]:
				nodi[i].erase(n)
				var tw: Tween = n.create_tween().set_parallel()
				tw.tween_property(n, "modulate:a", 0.0, .5)
				tw.tween_property(n, "position:y", n.position.y + 60, .5)
				tw.chain().tween_callback(n.queue_free)
				break
	else:
		var c := UI.quadro(UI.carta(int(e[2])), Vector2(10, 14))
		c.stretch_mode = TextureRect.STRETCH_SCALE
		c.set_meta("c", e[2])
		add_child(c)
		var W := get_viewport_rect().size
		c.position = Vector2(W.x / 2 - 110, W.y / 2 - 155)
		c.size = Vector2(220, 310)
		c.modulate.a = 0.0
		nodi[i].append(c)
		suona.call("conquista" if e[3] == "p" else "carta")
	var z: Rect2 = zone[i]
	var g := Tavolo.griglia(maxi(7, nodi[i].size()), z.size.x, z.size.y)
	for j in nodi[i].size():
		var n: Control = nodi[i][j]
		var tw: Tween = n.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		var du := maxf(.45, passo * 1.3)
		tw.tween_property(n, "position", z.position + Vector2((j % int(g.col)) * (g.cw + 6), (j / int(g.col)) * (g.ch + 6)), du)
		tw.tween_property(n, "custom_minimum_size", Vector2.ZERO, 0.0)
		tw.tween_property(n, "size", Vector2(g.cw, g.ch), du)
		tw.tween_property(n, "modulate:a", 1.0, .25)
