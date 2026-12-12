# Receptor de una familia dentro de una neurona. Un personaje rival de la misma familia que llega
# hasta él se une (desaparece) y lo activa. Tres receptores activados = la neurona dispara (D-013).
extends Node2D

const FAMILY_COLORS := {
	"dopamina": Color("fee440"), "serotonina": Color("3dffb0"), "gaba": Color("00bbf9"),
	"glutamato": Color("ff7b00"), "opioide": Color("ff6f91"), "cannabinoide": Color("17c3b2"),
}
const FAMILY_LABELS := {
	"dopamina": "DA", "serotonina": "5-HT", "gaba": "GABA",
	"glutamato": "Glu", "opioide": "Opi", "cannabinoide": "CB",
}

const A := "res://assets/defensas/rec_"
const TEX_OFF := {
	"dopamina": preload(A + "off_dopamina.png"), "serotonina": preload(A + "off_serotonina.png"),
	"gaba": preload(A + "off_gaba.png"), "glutamato": preload(A + "off_glutamato.png"),
	"opioide": preload(A + "off_opioide.png"), "cannabinoide": preload(A + "off_cannabinoide.png"),
}
const TEX_ON := {
	"dopamina": preload(A + "on_dopamina.png"), "serotonina": preload(A + "on_serotonina.png"),
	"gaba": preload(A + "on_gaba.png"), "glutamato": preload(A + "on_glutamato.png"),
	"opioide": preload(A + "on_opioide.png"), "cannabinoide": preload(A + "on_cannabinoide.png"),
}

var is_receptor := true
var team := 0
var family := "dopamina"
var radius := 20.0
var hp := 1.0                # para que los filtros de "vivo" lo traten igual que al resto
var bound := false
var bound_color := Color.WHITE
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


# Arte de concept/escenario/ (D-015): apagado o activado; activado late.
func _draw() -> void:
	var col: Color = FAMILY_COLORS[family]
	var tex: Texture2D = TEX_ON[family] if bound else TEX_OFF[family]
	var pulse := (0.5 + 0.5 * sin(_t * 6.0)) if bound else 0.0
	var size: Vector2 = tex.get_size() * (radius * 2.6 / TEX_OFF[family].get_width()) * (1.0 + 0.06 * pulse)
	draw_set_transform(Vector2(0, size.y * 0.42), 0, Vector2(1, 0.35))   # sombra
	draw_circle(Vector2.ZERO, size.x * 0.42, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO)
	if bound:
		draw_circle(Vector2(0, -size.y * 0.1), size.x * (0.65 + 0.1 * pulse), col * Color(1, 1, 1, 0.18))
	draw_texture_rect(tex, Rect2(-size / 2, size), false, Color.WHITE if bound else Color(0.85, 0.85, 0.9))
	var label_y: float = size.y * 0.5 + 12 if team == 0 else -size.y * 0.5 - 2
	draw_string(ThemeDB.fallback_font, Vector2(-radius * 1.5, label_y), FAMILY_LABELS[family],
		HORIZONTAL_ALIGNMENT_CENTER, radius * 3, 12, Color.WHITE if bound else col)
