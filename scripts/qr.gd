class_name QR
extends Control
## Disegna il codice QR ricevuto come fila di 0 e 1.
var dati := ""
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
	var n := int(round(sqrt(dati.length())))
	if n < 2:
		return
	var b := size.x / (n + 8)
	for y in n:
		var x := 0
		while x < n:
			if dati[y * n + x] == "1":
				var x1 := x
				while x1 < n and dati[y * n + x1] == "1":
					x1 += 1
				draw_rect(Rect2((x + 4) * b, (y + 4) * b, (x1 - x) * b + .4, b + .4), Color.BLACK)
				x = x1
			else:
				x += 1
