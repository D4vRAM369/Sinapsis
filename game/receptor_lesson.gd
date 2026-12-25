# Reto sin reloj: se repite la misma posición y después se defiende desde el otro lado.
extends Control

signal closed

const Cards = preload("res://cards.gd")
const Receptor = preload("res://receptor.gd")
const TARGET := "dopamina"
const ACCENT := Color("00f5d4")
const INK := Color("ede6ff")
const MOVEMENT_TIME := 1.15
enum Phase { CHOOSE, MOVING, RESULT }

var phase := Phase.CHOOSE
var defending := false
var selected := -1
var elapsed := 0.0
var pulse := 0.0

var options: Array[Button] = []
var heading: Label
var prompt: Label
var feedback: Label
var action: Button
var science: Button


func _ready() -> void:
	size = Vector2(720, 1280)
	mouse_filter = Control.MOUSE_FILTER_STOP
	heading = _label(Rect2(36, 28, 430, 80), 42)
	var leave := _button(Rect2(490, 35, 194, 66), "Salir del reto")
	leave.pressed.connect(func(): closed.emit())
	prompt = _label(Rect2(38, 658, 644, 110), 30)
	for i in 2:
		var b := _button(Rect2(36 + 328 * i, 792, 320, 86), "")
		b.expand_icon = true
		b.pressed.connect(_choose.bind(i))
		options.append(b)
	feedback = _label(Rect2(38, 904, 644, 140), 27)
	action = _button(Rect2(36, 1064, 648, 84), "")
	action.pressed.connect(_act)
	science = _button(Rect2(36, 1167, 648, 74), "¿Y en el cerebro?")
	science.pressed.connect(_show_science)
	_reset_position()


func _button(bounds: Rect2, caption: String) -> Button:
	var button := Button.new()
	button.position = bounds.position
	button.size = bounds.size
	button.text = caption
	button.add_theme_font_size_override("font_size", 25)
	add_child(button)
	return button


func _label(bounds: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.position = bounds.position
	label.size = bounds.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	add_child(label)
	return label


func _card(slot: int) -> Dictionary:
	return Cards.LIST[1 - slot if defending else slot]


func _compatible(slot: int) -> bool:
	return slot >= 0 and _card(slot).family == TARGET


func _reset_position() -> void:
	phase = Phase.CHOOSE
	elapsed = 0.0
	selected = -1
	heading.text = "Defiende el receptor" if defending else "Activa el receptor"
	prompt.text = "Dos unidades se acercan. Solo puedes frenar una. ¿Cuál amenaza tu receptor?" if defending else "La compuerta está abierta. Tienes elixir para cualquiera de las dos cartas. ¿Cuál desplegarías?"
	for i in 2:
		var card := _card(i)
		options[i].icon = card.sprite
		options[i].text = "%s\n%s" % [card.name, Receptor.FAMILY_LABELS[card.family]]
		options[i].disabled = false
		for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
			options[i].add_theme_color_override(state, Receptor.FAMILY_COLORS[card.family])
	action.text = "Interceptar" if defending else "Desplegar"
	action.disabled = true
	science.hide()
	feedback.text = "Elige la unidad que vas a detener." if defending else "Compara el color y las siglas de cada carta con los del receptor."
	options[0].grab_focus()
	queue_redraw()


func _choose(slot: int) -> void:
	if phase != Phase.CHOOSE:
		return
	selected = slot
	options[slot].grab_focus()
	var card := _card(slot)
	feedback.text = "%s · %s\nPuedes cambiar tu elección." % [card.name, Receptor.FAMILY_LABELS[card.family]]
	action.disabled = false
	queue_redraw()


func _act() -> void:
	match phase:
		Phase.CHOOSE:
			if selected < 0:
				return
			phase = Phase.MOVING
			feedback.text = ""
			for b in options:
				b.disabled = true
			action.disabled = true
		Phase.RESULT:
			if _compatible(selected) and defending:
				closed.emit()
			else:
				if _compatible(selected):
					defending = true
				_reset_position()


func _process(delta: float) -> void:
	pulse = fmod(pulse + delta * 4.0, TAU)
	if phase == Phase.MOVING:
		elapsed = minf(elapsed + delta, MOVEMENT_TIME)
		if elapsed >= MOVEMENT_TIME:
			_finish_move()
	queue_redraw()


func _finish_move() -> void:
	phase = Phase.RESULT
	var success := _compatible(selected)
	if defending:
		feedback.text = "Interceptaste a Miss Dopamina. Serotonina llegó, pero el receptor DA sigue libre." if success else "Frenaste a Serotonina. Miss Dopamina pasó y activó tu receptor DA."
	else:
		feedback.text = "Miss Dopamina llegó con el símbolo DA y activó el receptor." if success else "Serotonina llegó. Su símbolo es 5-HT y el receptor DA sigue libre."
	action.text = "Volver a intentarlo"
	if success:
		action.text = "Terminar el reto" if defending else "Ahora defiéndelo"
		science.visible = defending
	action.disabled = false
	action.grab_focus()


func _show_science() -> void:
	feedback.text = "En el cerebro, un neurotransmisor puede actuar en varios tipos de receptores. El efecto depende del receptor y de la célula que recibe la señal."
	science.hide()
	action.grab_focus()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("120525"))
	draw_rect(Rect2(36, 142, 648, 490), Color("211331"))
	var target := Vector2(360, 513 if defending else 267)
	var gate_y := 360.0 if defending else 421.0
	var font := ThemeDB.fallback_font
	var color: Color = Receptor.FAMILY_COLORS[TARGET]
	draw_string(font, Vector2(54, 184), "TU RECEPTOR" if defending else "RECEPTOR RIVAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, INK)
	for ends in [Vector2(36, 251), Vector2(469, 684)]:
		draw_line(Vector2(ends.x, gate_y), Vector2(ends.y, gate_y), ACCENT.darkened(0.45), 6)
	draw_string(font, Vector2(38, gate_y + 8), "Compuerta abierta", HORIZONTAL_ALIGNMENT_CENTER, 644, 20, ACCENT)
	var bound := phase == Phase.RESULT and _compatible(selected) != defending
	var texture: Texture2D = Receptor.TEX_ON[TARGET] if bound else Receptor.TEX_OFF[TARGET]
	draw_texture_rect(texture, Rect2(target - Vector2(45, 45), Vector2(90, 90)), false)
	if phase == Phase.CHOOSE and _compatible(selected):
		draw_arc(target, 56.0 + 4.0 * sin(pulse), 0.0, TAU, 48, color, 3.0, true)
	Receptor.draw_family_badge(self, TARGET, Rect2(target + Vector2(-31, 51), Vector2(62, 25)))
	var progress := elapsed / MOVEMENT_TIME
	for i in 2:
		if not defending and i != selected:
			continue
		var start := Vector2(205 + i * 309, 235 if defending else 558)
		var dest := target + Vector2(-85 if i == 0 else 85, -9 if defending else 10)
		if defending and i == selected:
			dest = start.lerp(dest, 0.19)
		var pos := start.lerp(dest, progress)
		draw_texture_rect(_card(i).sprite, Rect2(pos - Vector2(36, 36), Vector2(72, 72)), false)
		Receptor.draw_family_badge(self, _card(i).family, Rect2(pos + Vector2(-25, 32), Vector2(50, 25)))
		if defending and i == selected and phase != Phase.CHOOSE:
			draw_arc(pos, 39, 0, TAU, 40, ACCENT, 4, true)
