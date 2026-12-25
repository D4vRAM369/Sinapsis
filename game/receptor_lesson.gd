# Reto sin reloj: se repite la misma posición y después se defiende desde el otro lado.
extends "res://neon_page.gd"

signal closed

const Cards = preload("res://cards.gd")
const Receptor = preload("res://receptor.gd")
const TARGET := "dopamina"
const MOVEMENT_TIME := 1.15
const FIELD := Vector2(656, 460)
enum Phase { CHOOSE, MOVING, RESULT }

var phase := Phase.CHOOSE
var defending := false
var selected := -1
var elapsed := 0.0
var pulse := 0.0

var options: Array[Button] = []
var field: Control        # el campo dibujado: receptor, compuerta y unidades
var _cards: HBoxContainer
var prompt: Label
var feedback: Label
var action: Button
var science: Button


func _ready() -> void:
	var layout := build_page("‹ Salir", "PRACTICAR")
	back.pressed.connect(func(): closed.emit())
	field = Control.new()
	field.custom_minimum_size = FIELD
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.draw.connect(_draw_field)
	layout.add_child(field)
	prompt = _label("", 29)
	layout.add_child(prompt)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 16)
	layout.add_child(_cards)
	feedback = _label("", 25, SOFT)
	layout.add_child(feedback)
	_spacer(layout)
	science = _pill("¿Y en el cerebro?", 26)
	science.custom_minimum_size.y = 76
	science.pressed.connect(_show_science)
	layout.add_child(science)
	action = _pill("", 34, true)
	action.custom_minimum_size.y = 96
	action.pressed.connect(_act)
	layout.add_child(action)
	_reset_position()


func _card(slot: int) -> Dictionary:
	return Cards.LIST[1 - slot if defending else slot]


func _compatible(slot: int) -> bool:
	return slot >= 0 and _card(slot).family == TARGET


func _reset_position() -> void:
	phase = Phase.CHOOSE
	elapsed = 0.0
	selected = -1
	heading.text = "DEFENDER" if defending else "PRACTICAR"
	prompt.text = "Dos unidades se acercan. Solo puedes frenar una. ¿Cuál amenaza tu receptor?" if defending else "La compuerta está abierta. ¿Qué carta desplegarías?"
	for old in options:
		_cards.remove_child(old)
		old.queue_free()
	options.clear()
	for i in 2:
		var card := _card(i)
		var button := _card_button(card, 224, "%s\n%s" % [tr(card.name), Receptor.FAMILY_LABELS[card.family]], Receptor.FAMILY_COLORS[card.family])
		button.pressed.connect(_choose.bind(i))
		_cards.add_child(button)
		options.append(button)
	action.text = "Interceptar" if defending else "Desplegar"
	action.disabled = true
	science.hide()
	feedback.text = "Elige la unidad que vas a detener." if defending else "Compara el color y las siglas de la carta con los del receptor."
	options[0].grab_focus()
	field.queue_redraw()


func _choose(slot: int) -> void:
	if phase != Phase.CHOOSE:
		return
	selected = slot
	for i in 2:
		_pick_frame(options[i], i == slot)
	options[slot].grab_focus()
	var card := _card(slot)
	feedback.text = "%s · %s\n" % [tr(card.name), Receptor.FAMILY_LABELS[card.family]] + tr("Puedes cambiar tu elección.")
	action.disabled = false
	field.queue_redraw()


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
	field.queue_redraw()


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


# Mitad rival en rosa oscuro y mitad propia en azul, como el campo de la partida.
func _draw_field() -> void:
	var gate_y := 200.0 if defending else 264.0
	var target := Vector2(FIELD.x / 2, 342 if defending else 122)
	var font := ThemeDB.fallback_font
	for half in [[Color("2c0a35"), 0.0, gate_y], [Color("0b1430"), gate_y, FIELD.y]]:
		var style := StyleBoxFlat.new()
		style.bg_color = half[0]
		var top: bool = half[1] == 0.0
		style.corner_radius_top_left = 24 if top else 0
		style.corner_radius_top_right = 24 if top else 0
		style.corner_radius_bottom_left = 0 if top else 24
		style.corner_radius_bottom_right = 0 if top else 24
		field.draw_style_box(style, Rect2(0, half[1], FIELD.x, half[2] - half[1]))
	var frame := _surface(Color.TRANSPARENT, 24)
	field.draw_style_box(frame, Rect2(Vector2.ZERO, FIELD))
	field.draw_string(font, Vector2(20, gate_y + 36 if defending else 36.0), tr("TU RECEPTOR") if defending else tr("RECEPTOR RIVAL"), HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("8fd3ff") if defending else Color("ff88b4"))
	field.draw_dashed_line(Vector2(4, gate_y), Vector2(FIELD.x - 4, gate_y), ACCENT, 5, 18)
	field.draw_string(font, Vector2(0, gate_y - 12 if defending else gate_y + 32), tr("Compuerta abierta"), HORIZONTAL_ALIGNMENT_CENTER, FIELD.x, 22, ACCENT)
	var color: Color = Receptor.FAMILY_COLORS[TARGET]
	for ring in 4:   # brillo del receptor
		field.draw_circle(target, 60.0 + 12.0 * ring, Color(color, 0.05))
	var bound := phase == Phase.RESULT and _compatible(selected) != defending
	var texture: Texture2D = Receptor.TEX_ON[TARGET] if bound else Receptor.TEX_OFF[TARGET]
	field.draw_texture_rect(texture, Rect2(target - Vector2(56, 56), Vector2(112, 112)), false)
	if phase == Phase.CHOOSE and _compatible(selected):
		field.draw_arc(target, 66.0 + 4.0 * sin(pulse), 0.0, TAU, 48, color, 3.0, true)
	Receptor.draw_family_badge(field, TARGET, Rect2(target + Vector2(-31, 62), Vector2(62, 25)))
	var progress := elapsed / MOVEMENT_TIME
	for i in 2:
		if not defending and i != selected:
			continue
		var start := Vector2(170 + i * 316, 70 if defending else 372)
		var dest := target + Vector2(-100 if i == 0 else 100, -9 if defending else 10)
		if defending and i == selected:
			dest = start.lerp(dest, 0.19)
		var pos := start.lerp(dest, progress)
		field.draw_texture_rect(_card(i).sprite, Rect2(pos - Vector2(46, 46), Vector2(92, 92)), false)
		Receptor.draw_family_badge(field, _card(i).family, Rect2(pos + Vector2(-25, 42), Vector2(50, 25)))
		if defending and i == selected and phase != Phase.CHOOSE:
			field.draw_arc(pos, 50, 0, TAU, 40, ACCENT, 4, true)
