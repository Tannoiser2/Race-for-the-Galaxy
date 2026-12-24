extends SceneTree
## Fotografie dell'interfaccia. Uso: xvfb-run godot --path . -s tests/foto.gd -- LARGxALT cartella [espansione] [solo]
var main
var cart := "/tmp/foto"
var pref := ""
var esp := "bow"
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var p := a[0].split("x")
	var dim := Vector2i(int(p[0]), int(p[1]))
	cart = a[1]
	if a.size() > 2:
		esp = a[2]
	pref = "%dx%d" % [dim.x, dim.y]
	DirAccess.make_dir_recursive_absolute(cart)
	root.size = dim
	_giro.call_deferred()
func scatta(n: String) -> void:
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [cart, pref, n], .88)
func fino(k: String, rd: int, lim := 4000) -> bool:
	## fa giocare tutti alla IA fino alla decisione cercata del giocatore 0
	while lim > 0 and not main.m.S.fine:
		lim -= 1
		var S: Dictionary = main.m.S
		if S.g[0].pend != null and S.g[0].pend.k == k and S.round >= rd:
			main._cambiato()
			return true
		for i in S.g.size():
			if S.g[i].pend != null and (i != 0 or true):
				if i == 0 and S.g[0].pend.k == k and S.round >= rd:
					break
				var l: int = S.g[i].liv
				S.g[i].liv = 1
				main.m.rispondi(i, IA.scegli(main.m, i))
				S.g[i].liv = l
				break
	main._cambiato()
	return false
func _giro() -> void:
	seed(12)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await scatta("01_menu")
	main.scelte.esp = esp
	if OS.get_cmdline_user_args().has("draft"):
		main.scelte.nome = "Stefano"
		main.scelte.draft = 1
		main._prepara("ia")
		await scatta("d1_prepara")
		main._avvia_partita()
		main.set_process(false)
		main._cambiato()
		await scatta("d2_inizio")
		for z in 22:
			main.m.rispondi(0, [0])
		main._cambiato()
		main._tocca(1)
		await scatta("d3_draft")
		main.m.rispondi(0, [])
		main._cambiato()
		await scatta("d4_partenza")
		fino("azione", 3)
		await scatta("d5_azione")
		main._regole(13)
		await scatta("d6_regole")
		quit()
		return
	if OS.get_cmdline_user_args().has("solo"):
		main.scelte.nome = "Stefano"
		main._prepara("solo")
		await scatta("s1_prepara")
		main._comincia()
		main.set_process(false)
		await scatta("s2_partenza")
		fino("azione", 4)
		await scatta("s3_azione")
		fino("posa", 5)
		await scatta("s4_posa")
		main._regole(13)
		await scatta("s5_regole")
		main._chiudi_finestra()
		fino("niente", 99)
		await scatta("s6_fine")
		main._chiudi_e_resta()
		await scatta("s7_tavolo")
		main._replay()
		for i in 60:
			await process_frame
		await scatta("s8_replay")
		quit()
		return
	main._prepara("ia")
	await scatta("02_prepara")
	main.scelte.ia = int(OS.get_cmdline_user_args()[3]) if OS.get_cmdline_user_args().size() > 3 else 3
	main.scelte.conquiste = true
	main.scelte.invasione = true
	main.scelte.audio = false
	main._avvia_partita()
	main.set_process(false)
	await scatta("03_partenza")
	fino("azione", 1)
	await scatta("04_azione1")
	fino("esp_tieni", 2)
	await scatta("05_esplora")
	fino("posa", 4)
	main._tocca(0)
	await scatta("06_posa")
	fino("pagamento", 4)
	await scatta("07_pagamento")
	for z in 30:
		if fino("cons_giro", 4):
			break
		main._avvia_partita()
	await scatta("08_consumo")
	if not fino("azione", 6):
		main._avvia_partita()
		fino("azione", 6)
	main._tocca(2)
	await scatta("09_azione")
	main.tav._tex_zoom = UI.carta(main.v.g[0].tab[1][1])
	main.tav._zoom_idx = main.v.g[0].tab[1][1]
	main.tav._apri_zoom()
	await scatta("10_zoom")
	main._apri("obiettivi")
	await scatta("11_obiettivi")
	main._apri("diario")
	await scatta("12_diario")
	main._regole(4)
	await scatta("13_regole")
	main._regole(11)
	await scatta("14_regole")
	main._chiudi_finestra()
	main.modo = "tv"
	for g in main.m.S.g:
		g.uid = "x"
	main._cambiato()
	await scatta("15_tv")
	main.modo = "ia"
	main.m.S.g[0].uid = "io"
	fino("niente", 99)
	await scatta("16_fine")
	main._replay()
	for i in 90:
		await process_frame
	await scatta("17_replay")
	quit()
