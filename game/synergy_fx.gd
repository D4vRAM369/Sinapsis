# Iconos compartidos por el tutorial y los impactos que transmite el anfitrión.
extends RefCounted

const DURATION := 0.65


static func draw(on: CanvasItem, kind: String, center: Vector2, progress: float) -> void:
	var t := clampf(progress, 0.0, 1.0)
	var alpha := 1.0 - smoothstep(0.55, 1.0, t)
	var p := center + Vector2.UP * t * 22
	var clock := kind == "wake_clock"
	var tint := Color(Color("ffda72") if clock else Color("58f2cd"), alpha)
	on.draw_circle(p, 26, Color(Color("190e36"), alpha * 0.92))
	on.draw_arc(p, 23, 0, TAU, 40, tint, 4, true)
	if clock:
		var hand := Vector2.UP.rotated(TAU * smoothstep(0.0, 0.72, t))
		on.draw_line(p, p + hand * 17, tint, 4, true)
		on.draw_line(p, p + Vector2(10, -5), tint, 4, true)
		for i in 8:
			var ray := Vector2.RIGHT.rotated(i * TAU / 8)
			on.draw_line(p + ray * 29, p + ray * (30 + 9 * sin(t * PI)), tint, 3, true)
	else:
		for side in [-1, 1]:
			var x: float = side * (6 + 9 * (1 - smoothstep(0, 0.45, t)))
			on.draw_line(p + Vector2(x, -12), p + Vector2(x, 12), tint, 6, true)
		on.draw_arc(p, 28 + t * 14, 0, TAU, 40, Color(tint, alpha * (1 - t)), 3, true)
