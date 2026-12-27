# Pantalla de final de partida (R1 · Personaje): victoria, derrota, empate, abandono y salas.
# Solo decide qué se ve y anima la entrada; las reglas, las monedas y las salidas viven en main.gd.
extends Control

signal play_again_requested
signal rematch_requested
signal practice_requested
signal home_requested

const Receptor = preload("res://receptor.gd")

const WIN_COLOR := Color("6effe2")
const LOSE_COLOR := Color("ff88b4")
const DRAW_COLOR := Color("dcd3f2")
const FRAME := Color("8154ba")
const GOLD := Color("ffd570")
const DARK := Color("10081f")
const SOFT := Color("cfc6e2")
const SPARK_COLORS := [Color("6effe2"), Color("c77dff"), Color("ffd570"), Color("ff88b4")]
const ANIM_DURATION := 1.15
const HERO_SIDE := 376.0

var play_again_button: Button
var rematch_button: Button
var practice_button: Button
var home_button: Button

var _bg := Control.new()
var _content := VBoxContainer.new()
var _title := Label.new()
var _hero := Control.new()
var _sprite := TextureRect.new()
var _receptors_row := HBoxContainer.new()
var _rec_icons: Array[TextureRect] = []
var _coins_pill := PanelContainer.new()
var _coins_label := Label.new()
var _coins_total_label := Label.new()
var _goal := Label.new()             # carta nueva o victorias que faltan
var _fact_card := PanelContainer.new()
var _fact_title := Label.new()
var _fact_body := Label.new()
var _actions := VBoxContainer.new()
var _pair_row := HBoxContainer.new()

var _mode := "win"
var _abandoned := false
var _sparks := false
var _has_hero := false
var _has_fact := false
var _lit_target := 0
var _lit_shown := 0
var _reward := 0
var _total_coins := 0
var _shown_coins := 0
var _anim_t := ANIM_DURATION
var _locked := false
var _rec_families: Array[String] = []
var _rec_target_on: Array[bool] = []
var _glow_tex: GradientTexture2D
var _bg_tex_win: GradientTexture2D
var _bg_tex_lose: GradientTexture2D
var _bg_tex_draw: GradientTexture2D


func _ready() -> void:
	hide()
	mouse_filter = MOUSE_FILTER_STOP
	_bg_tex_win = _radial(Color("7a2fd0b0"), Color("0b0618ee"), 0.62, 0.30)
	_bg_tex_lose = _radial(Color("5a1440b0"), Color("0b0618ee"), 0.62, 0.30)
	_bg_tex_draw = _radial(Color("3a2368a0"), Color("0b0618ee"), 0.62, 0.30)
	_glow_tex = _radial(Color("8a4dff99"), Color("8a4dff00"), 0.72, 0.50)

	_bg.mouse_filter = MOUSE_FILTER_STOP
	_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_bg.draw.connect(_draw_bg)
	_bg.gui_input.connect(_on_input)
	add_child(_bg)

	var margin := MarginContainer.new()
	margin.mouse_filter = MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.mouse_filter = MOUSE_FILTER_IGNORE
	layout.add_theme_constant_override("separation", 18)
	margin.add_child(layout)

	_content.mouse_filter = MOUSE_FILTER_IGNORE
	_content.size_flags_vertical = SIZE_EXPAND_FILL
	_content.alignment = BoxContainer.ALIGNMENT_CENTER
	_content.add_theme_constant_override("separation", 22)
	layout.add_child(_content)

	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 86)
	_title.add_theme_constant_override("outline_size", 6)
	_content.add_child(_title)

	_hero.mouse_filter = MOUSE_FILTER_IGNORE
	_hero.custom_minimum_size = Vector2.ONE * HERO_SIDE
	_hero.size_flags_horizontal = SIZE_SHRINK_CENTER
	_hero.draw.connect(_draw_hero)
	_content.add_child(_hero)
	_sprite.mouse_filter = MOUSE_FILTER_IGNORE
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 28)
	_hero.add_child(_sprite)

	_receptors_row.mouse_filter = MOUSE_FILTER_IGNORE
	_receptors_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_receptors_row.add_theme_constant_override("separation", 28)
	_content.add_child(_receptors_row)
	for i in 3:
		var icon := TextureRect.new()
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		icon.custom_minimum_size = Vector2(92, 92)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.pivot_offset = Vector2(46, 46)
		_receptors_row.add_child(icon)
		_rec_icons.append(icon)

	var pill_style := _box(Color("1a0f30"), GOLD, 48, 3)
	pill_style.content_margin_left = 34
	pill_style.content_margin_right = 34
	pill_style.content_margin_top = 12
	pill_style.content_margin_bottom = 12
	_coins_pill.mouse_filter = MOUSE_FILTER_IGNORE
	_coins_pill.size_flags_horizontal = SIZE_SHRINK_CENTER
	_coins_pill.add_theme_stylebox_override("panel", pill_style)
	var coins_row := HBoxContainer.new()
	coins_row.mouse_filter = MOUSE_FILTER_IGNORE
	coins_row.alignment = BoxContainer.ALIGNMENT_CENTER
	coins_row.add_theme_constant_override("separation", 12)
	_coins_pill.add_child(coins_row)
	_coins_label.add_theme_font_size_override("font_size", 34)
	_coins_label.add_theme_color_override("font_color", GOLD)
	_coins_total_label.add_theme_font_size_override("font_size", 24)
	_coins_total_label.add_theme_color_override("font_color", SOFT)
	coins_row.add_child(_coins_label)
	coins_row.add_child(_coins_total_label)
	_content.add_child(_coins_pill)

	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal.add_theme_font_size_override("font_size", 26)
	_goal.add_theme_color_override("font_color", GOLD)

	var fact_style := _box(Color("1a0f30ee"), FRAME, 28, 3)
	fact_style.content_margin_left = 28
	fact_style.content_margin_right = 28
	fact_style.content_margin_top = 20
	fact_style.content_margin_bottom = 20
	_fact_card.mouse_filter = MOUSE_FILTER_IGNORE
	_fact_card.add_theme_stylebox_override("panel", fact_style)
	var fact_box := VBoxContainer.new()
	fact_box.mouse_filter = MOUSE_FILTER_IGNORE
	fact_box.add_theme_constant_override("separation", 6)
	_fact_card.add_child(fact_box)
	_fact_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fact_title.add_theme_font_size_override("font_size", 30)
	_fact_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fact_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fact_body.add_theme_font_size_override("font_size", 24)
	_fact_body.add_theme_color_override("font_color", Color("f3efff"))
	fact_box.add_child(_fact_title)
	fact_box.add_child(_fact_body)
	_content.add_child(_fact_card)
	_content.add_child(_goal)

	_actions.mouse_filter = MOUSE_FILTER_IGNORE
	_actions.add_theme_constant_override("separation", 16)
	layout.add_child(_actions)

	play_again_button = _button(_actions, "ResultPlayAgain", "Jugar otra vez", WIN_COLOR, WIN_COLOR, DARK, 98, 36)
	play_again_button.pressed.connect(func(): play_again_requested.emit())

	_pair_row.mouse_filter = MOUSE_FILTER_IGNORE
	_pair_row.add_theme_constant_override("separation", 16)
	_actions.add_child(_pair_row)
	rematch_button = _button(_pair_row, "ResultRematch", "Cambiar una carta", Color("2a1748"), FRAME, Color("f3efff"), 88, 26)
	rematch_button.size_flags_horizontal = SIZE_EXPAND_FILL
	rematch_button.pressed.connect(func(): rematch_requested.emit())
	practice_button = _button(_pair_row, "ResultPractice", "Practicar", Color("2a1748"), FRAME, Color("f3efff"), 88, 26)
	practice_button.size_flags_horizontal = SIZE_EXPAND_FILL
	practice_button.pressed.connect(func(): practice_requested.emit())

	home_button = _button(_actions, "ResultHome", "Volver al inicio", Color.TRANSPARENT, Color.TRANSPARENT, SOFT, 68, 28)
	home_button.pressed.connect(func(): home_requested.emit())
	resized.connect(_fit_hero)


func open(info: Dictionary) -> void:
	_mode = str(info.get("result", "lose"))
	_abandoned = bool(info.get("abandoned", false))
	_sparks = _mode == "win"
	_coins_label.add_theme_font_size_override("font_size", 28 if _abandoned else 34)
	_reward = int(info.get("reward", 0))
	_total_coins = int(info.get("total_coins", 0))

	var title_color := WIN_COLOR if _mode == "win" else (LOSE_COLOR if _mode == "lose" else DRAW_COLOR)
	_title.text = {"win": "VICTORIA", "lose": "DERROTA", "draw": "EMPATE"}.get(_mode, "DERROTA")
	_title.add_theme_color_override("font_color", title_color)
	_title.add_theme_color_override("font_outline_color", Color(title_color.r, title_color.g, title_color.b, 0.35))

	# Al ganar una carta, la pantalla es suya: personaje, nombre y dato. Si no, lo que falta para la siguiente.
	var won: Dictionary = info.get("new_card", {}) if _mode == "win" else {}
	var next: Dictionary = info.get("next_card", {}) if _mode == "win" else {}
	_goal.visible = not won.is_empty() or not next.is_empty()
	if not won.is_empty():
		_goal.text = "Ya puedes añadirla a tu mazo"
	elif not next.is_empty():
		var left := int(info.get("wins_left", 0))
		_goal.text = (tr("1 victoria más y consigues %s") % tr(next.name)) if left == 1 else tr("%d victorias más y consigues %s") % [left, tr(next.name)]
	var card: Dictionary = info.get("card", {}) if won.is_empty() else won
	_has_hero = _mode in ["win", "lose"] and not _abandoned and card.has("sprite")
	_has_fact = _mode in ["win", "lose"] and not _abandoned and not card.is_empty() and card.has("name") and card.has("fact")
	_hero.visible = _has_hero
	if _has_hero:
		_sprite.texture = card.sprite
		_hero.queue_redraw()
	_fact_card.visible = _has_fact
	if _has_fact:
		_fact_title.text = (tr("Carta nueva: %s") if not won.is_empty() else tr("%s fue clave") if _mode == "win" else tr("%s te frenó")) % tr(card.name)
		_fact_title.add_theme_color_override("font_color", WIN_COLOR if _mode == "win" else Color("ff9dbd"))
		_fact_body.text = tr(card.fact)   # traducido ya: _fit_hero mide este texto
	_fit_hero()

	_rec_families.assign(info.get("receptor_families", ["dopamina", "serotonina", "glutamato"]))
	while _rec_families.size() < 3:
		_rec_families.append("dopamina")
	_rec_target_on.assign(info.get("receptor_states", [false, false, false]))
	while _rec_target_on.size() < 3:
		_rec_target_on.append(false)
	_lit_target = 0
	for on in _rec_target_on:
		if on:
			_lit_target += 1

	var in_room := bool(info.get("in_room", false))
	var can_rematch := bool(info.get("can_rematch", false))
	var contextual := bool(info.get("contextual_practice", false))
	play_again_button.visible = not in_room
	rematch_button.visible = not in_room and can_rematch
	practice_button.visible = not in_room
	_pair_row.visible = not in_room
	if contextual:
		practice_button.text = "Probar la jugada\n(unos 20 s)"
		practice_button.add_theme_font_size_override("font_size", 21)
	else:
		practice_button.text = "Practicar"
		practice_button.add_theme_font_size_override("font_size", 26)
	_style_home_button(in_room)

	_anim_t = 0.0
	_lock_buttons(true)
	_apply_anim()
	show()
	_bg.queue_redraw()
	if in_room:
		home_button.grab_focus()
	else:
		play_again_button.grab_focus()


# Con un dato largo en una pantalla baja, el personaje cede el alto para que «Volver al inicio» no se salga.
# ponytail: cuentas hechas para la base de 720×1280, donde caben dos líneas de dato con el personaje entero.
func _fit_hero() -> void:
	var lines := 2
	if _has_fact:
		var font := _fact_body.get_theme_font("font")
		var height := font.get_multiline_string_size(_fact_body.text, HORIZONTAL_ALIGNMENT_CENTER, size.x - 126, 24).y
		lines = maxi(2, roundi(height / font.get_height(24)))
	var missing := 20.0 + (lines - 2) * 38.0 + (60.0 if _goal.visible else 0.0) - maxf(0.0, size.y - 1280.0)
	_hero.custom_minimum_size = Vector2.ONE * clampf(HERO_SIDE - maxf(0.0, missing), 240.0, HERO_SIDE)


func close() -> void:
	hide()


# Los botones ocupan el sitio de la mano: quien tocaba una carta al acabar la partida pulsaría uno sin querer.
# Durante la animación el toque los atraviesa y solo la salta. Se sueltan en el fotograma siguiente porque un
# mismo clic llega dos veces (ratón y toque emulado) y el segundo ya caería en el botón.
func _lock_buttons(locked: bool) -> void:
	_locked = locked
	for button in [play_again_button, rematch_button, practice_button, home_button]:
		button.mouse_filter = MOUSE_FILTER_IGNORE if locked else MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	if not visible:
		return
	if _anim_t < ANIM_DURATION:
		advance(delta)
	elif _locked:
		_lock_buttons(false)


func advance(delta: float) -> void:
	_anim_t = minf(_anim_t + delta, ANIM_DURATION)
	_apply_anim()


func skip_animation() -> void:
	_anim_t = ANIM_DURATION
	_apply_anim()


func _on_input(event: InputEvent) -> void:
	if _anim_t < ANIM_DURATION and event is InputEventScreenTouch and event.pressed:
		skip_animation()
		accept_event()


func _gui_input(event: InputEvent) -> void:
	_on_input(event)


func _apply_anim() -> void:
	# 1. Entrada del título y personaje (0.00 -> 0.30 s)
	var head_k := clampf(_anim_t / 0.30, 0.0, 1.0)
	var head_ease := 1.0 - pow(1.0 - head_k, 3.0)
	_title.modulate.a = head_ease
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2.ONE * lerpf(0.86, 1.0, head_ease)
	if _has_hero:
		_hero.modulate.a = head_ease
		_hero.pivot_offset = _hero.size * 0.5
		_hero.scale = Vector2.ONE * lerpf(0.90, 1.0, head_ease)

	# 2. Encender receptores uno a uno (0.30, 0.50, 0.70 s)
	_lit_shown = 0
	for i in 3:
		var fam: String = _rec_families[i]
		var starts_at := 0.30 + i * 0.20
		var should_light: bool = _rec_target_on[i] and _anim_t >= starts_at
		if should_light:
			_lit_shown += 1
		var icon := _rec_icons[i]
		icon.texture = Receptor.TEX_ON.get(fam, Receptor.TEX_ON["dopamina"]) if should_light else Receptor.TEX_OFF.get(fam, Receptor.TEX_OFF["dopamina"])
		if should_light:
			var pop_k := clampf((_anim_t - starts_at) / 0.18, 0.0, 1.0)
			var bump := 1.0 + sin(pop_k * PI) * 0.24
			icon.scale = Vector2.ONE * bump
			icon.modulate = Color.WHITE
		else:
			icon.scale = Vector2.ONE
			icon.modulate = Color(0.55, 0.55, 0.62, 0.65)

	# 3. Suben las monedas (0.55 -> 1.15 s)
	var coin_k := clampf((_anim_t - 0.55) / 0.60, 0.0, 1.0)
	var coin_ease := 1.0 - pow(1.0 - coin_k, 2.0)
	if _abandoned:
		_shown_coins = 0
		_coins_label.text = "Abandono · sin monedas"
		_coins_total_label.text = tr("· tienes %d") % _total_coins
	else:
		_shown_coins = int(round(_reward * coin_ease))
		var shown_total := _total_coins - _reward + _shown_coins
		_coins_label.text = tr("+%d monedas") % _shown_coins
		_coins_total_label.text = tr("· tienes %d") % shown_total

	# Tarjeta de carta entra suavemente al final
	if _has_fact:
		var fact_k := clampf((_anim_t - 0.45) / 0.30, 0.0, 1.0)
		_fact_card.modulate.a = fact_k
	_bg.queue_redraw()


func _draw_bg() -> void:
	var tex := _bg_tex_win if _mode == "win" else (_bg_tex_lose if _mode == "lose" else _bg_tex_draw)
	_bg.draw_texture_rect(tex, Rect2(Vector2.ZERO, _bg.size), false)
	if _sparks:
		var spark_alpha := clampf(_anim_t / 0.35, 0.0, 1.0)
		var max_y := _bg.size.y * 0.61
		for i in 46:
			var px := _hash(i) * _bg.size.x
			var py := _hash(i + 99) * max_y
			var r := 2.0 + _hash(i + 7) * 5.2
			var col: Color = SPARK_COLORS[i % SPARK_COLORS.size()]
			col.a = (0.35 + _hash(i + 3) * 0.6) * spark_alpha
			_bg.draw_circle(Vector2(px, py), r, col)


func _draw_hero() -> void:
	if not _has_hero:
		return
	var center := _hero.size * 0.5
	var radius := minf(_hero.size.x, _hero.size.y) * 0.49
	var glow_tint := Color.WHITE if _mode == "win" else Color(1, 1, 1, 0.45)
	_hero.draw_texture_rect(_glow_tex, Rect2(Vector2.ZERO, _hero.size), false, glow_tint)
	var border_col := Color("8fffea") if _mode == "win" else LOSE_COLOR
	_hero.draw_arc(center, radius, 0.0, TAU, 64, border_col, 4.0, true)


func _style_home_button(prominent: bool) -> void:
	var fill := Color("2a1748") if prominent else Color.TRANSPARENT
	var border := FRAME if prominent else Color.TRANSPARENT
	var ink := Color("f3efff") if prominent else SOFT
	home_button.custom_minimum_size.y = 88 if prominent else 68
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := _box(fill.lightened(0.12) if state == "hover" and fill.a > 0.0 else fill, border, 26, 2)
		if state == "focus":
			style.draw_center = false
			style.border_color = Color.WHITE
			style.set_expand_margin_all(4)
		home_button.add_theme_stylebox_override(state, style)
		home_button.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", ink)


# ---------- Lectura para tests ----------

func title_text() -> String:
	return _title.text

func sparks_enabled() -> bool:
	return _sparks

func character_visible() -> bool:
	return _has_hero and _hero.visible

func fact_visible() -> bool:
	return _has_fact and _fact_card.visible

func fact_title() -> String:
	return _fact_title.text

func fact_body() -> String:
	return _fact_body.text

func goal_text() -> String:
	return _goal.text

func lit_receptors() -> int:
	return _lit_shown

func coins_text() -> String:
	return _coins_label.text + " " + _coins_total_label.text

func shown_coins() -> int:
	return _shown_coins

func anim_time() -> float:
	return _anim_t

func is_animating() -> bool:
	return _anim_t < ANIM_DURATION


# ---------- Utilidades visuales ----------

func _button(parent: Control, id: String, caption: String, fill: Color, border: Color, ink: Color, height: int, font_size: int) -> Button:
	var button := Button.new()
	button.name = id
	button.text = caption
	button.custom_minimum_size.y = height
	button.add_theme_font_size_override("font_size", font_size)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := _box(fill.lightened(0.12) if state == "hover" and fill.a > 0.0 else fill, border, 26, 2)
		if state == "focus":
			style.draw_center = false
			style.border_color = Color.WHITE
			style.set_expand_margin_all(4)
		button.add_theme_stylebox_override(state, style)
		button.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", ink)
	parent.add_child(button)
	return button


static func _radial(inner: Color, outer: Color, stop: float, center_y: float = 0.5) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, center_y)
	tex.fill_to = Vector2(1.0, center_y)
	tex.gradient = Gradient.new()
	tex.gradient.offsets = PackedFloat32Array([0.0, stop, 1.0])
	tex.gradient.colors = PackedColorArray([inner, outer, outer])
	return tex


static func _box(fill: Color, border: Color, radius: int, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	return style


static func _hash(i: int) -> float:
	return fposmod(sin(float(i) * 91.7) * 43758.5, 1.0)
