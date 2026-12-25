# Menú de pausa: panel que sube desde abajo con Continuar, sonido y abandonar.
# Solo decide qué se ve; parar el reloj y cerrar la partida es cosa de main.gd.
extends Control

signal left   # abandonar (bot) o salir de sala, ya confirmado

const ACTION := Color("6effe2")
const FRAME := Color("8154ba")
const DANGER := Color("ff6f9f")
const DARK := Color("10081f")

var sound: Node            # banco de sonido y progreso; los pone main.gd
var progress: RefCounted
var volume: HSlider
var music: Button
var _veil := ColorRect.new()
var _slide := Control.new()
var _panel := PanelContainer.new()
var _main := VBoxContainer.new()
var _confirm := VBoxContainer.new()
var _title: Label
var _note: Label
var _confirm_note: Label
var _leave: Button
var _continue: Button
var _stay: Button


func _ready() -> void:
	hide()
	_veil.color = Color(0.03, 0.01, 0.06, 0.72)
	_slide.mouse_filter = MOUSE_FILTER_IGNORE
	for layer in [_veil, _slide]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var style := _box(Color("1a0f30"), FRAME, 0)
	style.corner_radius_top_left = 44
	style.corner_radius_top_right = 44
	style.border_width_bottom = 0
	style.set_content_margin_all(36)
	style.content_margin_bottom = 48   # deja libre el gesto de inicio del teléfono
	style.shadow_color = Color("8a4dff59")
	style.shadow_size = 40
	_panel.add_theme_stylebox_override("panel", style)
	_slide.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_panel.grow_vertical = GROW_DIRECTION_BEGIN
	var stack := VBoxContainer.new()
	_panel.add_child(stack)
	for page in [_main, _confirm]:
		page.add_theme_constant_override("separation", 20)
		stack.add_child(page)

	_title = _label(_main, "PAUSA", 46, ACTION)
	_note = _label(_main, "La partida sigue mientras miras este menú.", 25, Color("d8d0ea"))
	_continue = _button(_main, "PauseContinue", "Continuar", ACTION, ACTION, DARK)
	_continue.pressed.connect(close)
	_sound_controls()
	_leave = _button(_main, "PauseLeave", "Abandonar partida", Color("2b1026"), DANGER, Color("ff9dbd"))
	_leave.pressed.connect(func(): _show_page(true))

	_label(_confirm, "¿Seguro que quieres salir?", 40, Color.WHITE)
	_confirm_note = _label(_confirm, "", 27, Color("d8d0ea"))
	# «Seguir jugando» queda donde estaba «Abandonar»: un doble toque no tira la partida.
	_button(_confirm, "LeaveConfirm", "Sí, salir", Color("2b1026"), DANGER, Color("ff9dbd")).pressed.connect(func(): left.emit())
	_stay = _button(_confirm, "LeaveCancel", "Seguir jugando", ACTION, ACTION, DARK)
	_stay.pressed.connect(close)


func open(in_room: bool) -> void:
	_title.text = "MENÚ" if in_room else "PAUSA"
	_note.visible = in_room
	_leave.text = "Salir de sala" if in_room else "Abandonar partida"
	_confirm_note.text = "La partida terminará sin resultado para los dos." if in_room else "Contará como derrota y no ganarás monedas."
	refresh()
	show()
	_show_page(false)
	if not is_inside_tree():
		return
	_slide.position.y = 640
	_veil.modulate.a = 0.0
	var rise := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	rise.tween_property(_slide, "position:y", 0.0, 0.2)
	rise.tween_property(_veil, "modulate:a", 1.0, 0.2)


func close() -> void:
	hide()


# Atrás: de la confirmación al menú, y del menú a la partida.
func back() -> void:
	if _confirm.visible:
		_show_page(false)
	else:
		close()


# Pone los controles como dice el guardado (al abrir y tras restaurar una copia).
func refresh() -> void:
	volume.set_value_no_signal(0.0 if progress.sound_muted else progress.volume)
	music.set_pressed_no_signal(progress.music_on)
	sound.set_muted(progress.sound_muted)
	sound.set_volume(progress.volume)
	sound.set_music(progress.music_on)
	music.queue_redraw()


func _show_page(confirming: bool) -> void:
	_main.visible = not confirming
	_confirm.visible = confirming
	(_stay if confirming else _continue).grab_focus()


func _sound_controls() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	_main.add_child(row)
	var caption := _label(row, "Efectos", 28, Color.WHITE)
	caption.custom_minimum_size.x = 130
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	volume = HSlider.new()
	volume.name = "SoundVolume"
	volume.max_value = 1.0
	volume.step = 0.05
	volume.custom_minimum_size.y = 76
	volume.size_flags_horizontal = SIZE_EXPAND_FILL
	volume.tooltip_text = "Volumen de efectos; a cero, en silencio"
	volume.accessibility_name = tr("Volumen de efectos")
	for part in [["slider", Color("4a3a63")], ["grabber_area", Color("c77dff")], ["grabber_area_highlight", Color("d9a6ff")]]:
		var track := _box(part[1], Color.TRANSPARENT, 7)
		track.set_border_width_all(0)
		track.content_margin_top = 7
		track.content_margin_bottom = 7
		volume.add_theme_stylebox_override(part[0], track)
	var knob := GradientTexture2D.new()
	knob.width = 46
	knob.height = 46
	knob.fill = GradientTexture2D.FILL_RADIAL
	knob.fill_from = Vector2(0.5, 0.5)
	knob.fill_to = Vector2(1.0, 0.5)
	knob.gradient = Gradient.new()
	knob.gradient.offsets = PackedFloat32Array([0.0, 0.9, 1.0])
	knob.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	for state in ["grabber", "grabber_highlight"]:
		volume.add_theme_icon_override(state, knob)
	row.add_child(volume)
	# A cero es silencio; el volumen anterior se conserva para la próxima vez.
	volume.value_changed.connect(func(value: float) -> void:
		progress.sound_muted = value <= 0.0
		if value > 0.0:
			progress.volume = value
			sound.set_volume(value)
		sound.set_muted(progress.sound_muted)
		progress.save())
	volume.drag_ended.connect(func(_changed: bool): sound.play_event("select"))   # para oír cómo queda

	music = _button(_main, "MusicToggle", "Música", Color.TRANSPARENT, Color.TRANSPARENT, Color.WHITE)
	music.toggle_mode = true
	music.alignment = HORIZONTAL_ALIGNMENT_LEFT
	music.custom_minimum_size.y = 76
	music.toggled.connect(func(on: bool) -> void:
		sound.set_music(on)
		progress.music_on = on
		progress.save())
	music.draw.connect(func():
		var on := music.button_pressed
		var pill := Rect2(music.size.x - 108, music.size.y / 2 - 29, 104, 58)
		music.draw_style_box(_box(ACTION if on else Color("37224f"), ACTION if on else FRAME, 29), pill)
		music.draw_circle(Vector2(pill.end.x - 29 if on else pill.position.x + 29, pill.get_center().y), 21, DARK if on else Color("b9a8d1"), true, -1, true))


func _label(parent: Control, caption: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label


func _button(parent: Control, id: String, caption: String, fill: Color, border: Color, ink: Color) -> Button:
	var button := Button.new()
	button.name = id
	button.text = caption
	button.custom_minimum_size.y = 90
	button.add_theme_font_size_override("font_size", 32 if fill.a > 0.0 else 28)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var style := _box(fill.lightened(0.12) if state == "hover" and fill.a > 0.0 else fill, border, 26)
		if state == "focus":
			style.draw_center = false
			style.border_color = Color.WHITE
			style.set_expand_margin_all(4)
		button.add_theme_stylebox_override(state, style)
		button.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", ink)
	parent.add_child(button)
	return button


static func _box(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	return style
