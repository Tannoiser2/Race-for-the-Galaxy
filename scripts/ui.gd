class_name UI
## Stile dell'interfaccia: metallo e neon azzurro su cielo stellato, come carte e scatola del gioco.

static var font_titoli: Font
static var font_testo: Font
static var font_grassetto: Font
static var font_numeri: Font
static var cache := {}

const NEON := Color(0.55, 0.78, 1.0)
const GHIACCIO := Color(0.90, 0.95, 1.0)
const NOTTE := Color(0.03, 0.045, 0.09)
const PANNELLO := Color(0.045, 0.065, 0.12, 0.90)
const METALLO := Color(0.49, 0.55, 0.60)
const GRIGIO := Color(0.62, 0.70, 0.80)
const ORO := Color(1.0, 0.80, 0.35)
const ROSSO := Color(0.93, 0.22, 0.22)
const VERDE := Color(0.45, 0.88, 0.45)
const PRESTIGIO := Color(0.86, 0.30, 0.68)
const COLORI := [Color(0.20, 0.55, 0.92), Color(0.93, 0.52, 0.18), Color(0.86, 0.80, 0.18), Color(0.18, 0.78, 0.85), Color(0.30, 0.78, 0.42), Color(0.88, 0.28, 0.30)]
const NOMI_COLORI := ["Blu", "Arancio", "Giallo", "Turchese", "Verde", "Rosso"]
const BENI := {"NOVELTY": "N", "RARE": "R", "GENE": "G", "ALIEN": "A"}

static func prepara() -> void:
	if font_titoli == null:
		font_titoli = load("res://assets/font/SairaCondensed_700Bold.ttf")
		font_testo = load("res://assets/font/SourceSans3_600SemiBold.ttf")
		font_grassetto = load("res://assets/font/SourceSans3_700Bold.ttf")
		font_numeri = load("res://assets/font/BarlowCondensed_700Bold.ttf")
static func tema() -> Theme:
	prepara()
	var t := Theme.new()
	t.default_font = font_testo
	t.default_font_size = 24
	return t
static func img(p: String) -> Texture2D:
	var q := "res://assets/img/" + p
	if not cache.has(q):
		cache[q] = load(q) if ResourceLoader.exists(q) else null
	return cache[q]
static func carta(idx: int) -> Texture2D:
	return img("carte/%s.webp" % Motore.C[idx].id) if idx >= 0 else img("dorso.webp")
static func icona_t(n: String) -> Texture2D:
	return img("icone/%s.png" % n)
static func riquadro(col: Color, bordo := Color(0, 0, 0, 0), spess := 0, raggio := 10, margine := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.border_color = bordo
	s.set_border_width_all(spess)
	s.set_corner_radius_all(raggio)
	s.set_content_margin_all(margine)
	return s
static func neon(col: Color, raggio := 12, margine := 14) -> StyleBoxFlat:
	var s := riquadro(PANNELLO, Color(col, .85), 2, raggio, margine)
	s.shadow_color = Color(col, .28)
	s.shadow_size = 9
	return s
static func testo(t: String, px := 24, col := GHIACCIO, f: Font = null) -> Label:
	prepara()
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f if f != null else font_testo)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
static func titolo(t: String, px := 40, col := NEON) -> Label:
	prepara()
	return testo(t, px, col, font_titoli)
## Testo che va a capo: ha sempre una larghezza minima, così non si schiaccia in colonna
static func paragrafo(t: String, larghezza: float, px := 22, col := GHIACCIO) -> Label:
	var l := testo(t, px, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size.x = larghezza
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
static func bottone(t: String, azione: Callable, larg := 220.0, px := 26, col := NEON) -> Button:
	prepara()
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(larg, px * 2.1)
	b.add_theme_font_override("font", font_titoli)
	b.add_theme_font_size_override("font_size", px)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, NOTTE)
	b.add_theme_color_override("font_disabled_color", Color(0.3, 0.36, 0.44))
	b.add_theme_stylebox_override("normal", riquadro(col, col.lightened(.4), 2, 8, 10))
	b.add_theme_stylebox_override("hover", riquadro(col.lightened(.25), Color.WHITE, 2, 8, 10))
	b.add_theme_stylebox_override("pressed", riquadro(col.darkened(.2), Color.WHITE, 2, 8, 10))
	b.add_theme_stylebox_override("disabled", riquadro(Color(0.12, 0.16, 0.23), Color(0.2, 0.26, 0.34), 2, 8, 10))
	var f := riquadro(Color(1, 1, 1, 0), ORO, 4, 10, 10)
	f.set_expand_margin_all(4)
	b.add_theme_stylebox_override("focus", f)
	if azione.is_valid():
		b.pressed.connect(azione)
	return b
static func bottone_scuro(t: String, azione: Callable, larg := 160.0, px := 22, acceso := false) -> Button:
	var b := bottone(t, azione, larg, px)
	var c := NEON if acceso else GHIACCIO
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, NOTTE if acceso else c)
	b.add_theme_stylebox_override("normal", riquadro(NEON if acceso else Color(0.08, 0.12, 0.21, .95), Color(NEON, .9 if acceso else .5), 2, 8, 8))
	b.add_theme_stylebox_override("hover", riquadro(NEON.lightened(.2) if acceso else Color(0.13, 0.2, 0.34), NEON, 2, 8, 8))
	b.add_theme_stylebox_override("pressed", riquadro(Color(0.2, 0.3, 0.48), NEON, 2, 8, 8))
	return b
static func pannello(bordo := NEON, margine := 16) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", neon(bordo, 12, margine))
	return p
static func quadro(t: Texture2D, d: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = d
	r.size = d
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
static func svuota(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
static func ricco(t: String, larg: float, px := 22, col := GHIACCIO) -> RichTextLabel:
	## testo dei poteri con le icone fra graffe
	prepara()
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size.x = larg
	r.size.x = larg
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", font_testo)
	r.add_theme_font_override("bold_font", font_grassetto)
	r.add_theme_font_size_override("normal_font_size", px)
	r.add_theme_font_size_override("bold_font_size", px)
	r.add_theme_color_override("default_color", col)
	r.text = icone_bb(t, px)
	return r
static func icone_bb(t: String, px: int) -> String:
	var o := ""
	var i := 0
	while i < t.length():
		if t[i] == "{":
			var j := t.find("}", i)
			var k := t.substr(i + 1, j - i - 1)
			if k in ["1", "2", "3"]:
				o += "[b]%s PV[/b]" % k
			elif k == "$":
				o += "[b]$[/b]"
			else:
				o += "[img height=%d]res://assets/img/icone/%s.png[/img]" % [int(px * 1.05), k]
			i = j + 1
		else:
			o += t[i]
			i += 1
	return o
