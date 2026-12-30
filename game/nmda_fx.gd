# Una marca visual por objetivo de la arena o del tutorial. No resuelve impactos ni modifica la arena.
extends Node2D

const ORANGE := Color("ff982d")
const GOLD := Color("ffe85c")
const VIOLET := Color("bc65ff")
const WINDOW := 2.0
const FLASH := 0.85

var third := Vector2.ZERO  # desplazamiento local hasta la tercera unidad, si existe
var age := 0.0
var linked := false
var first := ""


func reset() -> void:
	first = ""
	linked = false
	age = 0.0
	queue_redraw()


func hit(card: String) -> void:
	if linked or card not in ["Glutamato", "D-Serina", "Glicina"]:
		return
	if first != "":
		linked = (first == "Glutamato") != (card == "Glutamato")
	first = card
	age = 0.0
	queue_redraw()


func advance(delta: float) -> void:
	if first.is_empty():
		return
	age += delta
	if (linked and age >= FLASH) or (not linked and age > WINDOW):
		reset()
	else:
		queue_redraw()


func has_jump() -> bool:
	return linked and third != Vector2.ZERO


func _draw() -> void:
	paint(self, first, age, linked, third)


static func paint(on: CanvasItem, first: String, age: float, linked: bool, third: Vector2) -> void:
	if first.is_empty():
		return
	var center := Vector2(0, -100)
	var fade := 1.0 - smoothstep(0.42, FLASH, age) if linked else 1.0 - smoothstep(1.7, WINDOW, age)
	var join := smoothstep(0.0, 0.13, age) if linked else 0.0
	var radius := 23.0 + 5.0 * sin(join * PI)
	on.draw_circle(center, radius + 3, Color(Color("190e36"), fade * 0.85))
	for side in [-1, 1]:
		var color := ORANGE if side == -1 else GOLD
		var active: bool = linked or (first == "Glutamato") == (side == -1)
		var points := PackedVector2Array()
		for i in 4:
			var offset := Vector2(side * (1.0 - join) * 3, 0)
			points.append(center + offset + Vector2.UP.rotated(side * i * PI / 3) * radius)
		on.draw_polyline(points, Color(color, fade * (1.0 if active else 0.2)), 5, true)
	if not linked or age < 0.1:
		return
	var t := (age - 0.1) / (FLASH - 0.1)
	_burst(on, center, t, fade)
	if third == Vector2.ZERO:
		return
	var path := PackedVector2Array([center])
	var normal := center.direction_to(third).orthogonal()
	for i in range(1, 10):
		var bend := sin(i * 4.1 + t * 9.0) * 12.0
		path.append(center.lerp(third, i / 10.0) + normal * bend)
	path.append(third)
	var visible_path := path.slice(0, 2 + int(9 * smoothstep(0.0, 0.18, t)))
	for width in [24, 13, 7, 3]:
		var color := Color.WHITE if width == 3 else VIOLET
		on.draw_polyline(visible_path, Color(color, fade * minf(1.0, 4.0 / width)), width, true)
	if t >= 0.18:
		_burst(on, third, (t - 0.18) / 0.82, fade)


static func _burst(on: CanvasItem, at: Vector2, t: float, fade: float) -> void:
	var r := 8.0 + 39.0 * sqrt(t)
	on.draw_circle(at, r, Color(VIOLET, 0.22 * fade))
	on.draw_arc(at, r, 0, TAU, 40, Color(VIOLET, fade * (1 - t)), 3, true)
	on.draw_circle(at, 9.0 * (1.0 - t), Color(Color.WHITE, fade))
	for i in 8:
		var ray := Vector2.RIGHT.rotated(i * TAU / 8 + 0.25)
		on.draw_line(at + ray * r * 0.7, at + ray * (r + 6), Color(Color.WHITE, fade), 2, true)
