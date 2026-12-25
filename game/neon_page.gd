# Base de las pantallas a página completa: cabecera con volver, título y saldo, y las piezas
# del estilo neón. La usan la colección, revancha, defensas, práctica, salas, copia y créditos.
extends PanelContainer

const INK := Color("120525")
const TEXT := Color("e9e1fa")
const MUTED := Color("b9a8d1")
const SOFT := Color("d4c6ee")
const ACCENT := Color("00f5d4")
const GOLD := Color("ffda72")
const FRAME := Color("8154ba")    # marcos violetas del contrato visual
const SURFACE := Color("1d1036")
const COST := Color("ae73ff")
const ACTION := Color("6effe2")   # la acción principal, como Jugar en el inicio
const TOP_MARGIN := 24

var page_size := Vector2(720, 1280)
var back: Button
var heading: Label
var purse: Label


# Monta fondo y cabecera; devuelve la columna donde cada pantalla añade lo suyo.
# safe_top: píxeles tapados por la cámara; -1 = preguntar al sistema.
func build_page(back_text: String, title: String, side := 32, safe_top := -1) -> VBoxContainer:
	fill(page_size)
	# Un texto con ajuste de línea mide altísimo hasta saber su ancho y estira la página, que ya no
	# encoge sola: se devuelve a su tamaño en cuanto el contenido se coloca.
	minimum_size_changed.connect(func():
		if not get_parent() is Container:
			set_deferred("size", page_size))
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background := StyleBoxFlat.new()
	background.bg_color = INK if side > 0 else Color.TRANSPARENT   # sin margen: va dentro de otro panel
	background.content_margin_left = side
	background.content_margin_right = side
	background.content_margin_bottom = 24
	add_theme_stylebox_override("panel", background)
	if safe_top < 0:
		safe_top = DisplayServer.get_display_safe_area().position.y if OS.has_feature("android") else 0
	set_safe_top(safe_top)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	add_child(layout)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	layout.add_child(header)
	back = _pill(back_text, 24)
	back.custom_minimum_size = Vector2(168, 80)
	header.add_child(back)
	heading = _label(title, 34, ACCENT)
	heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(heading)
	purse = _label("", 22, GOLD)
	purse.autowrap_mode = TextServer.AUTOWRAP_OFF
	purse.custom_minimum_size.x = 168   # como Volver: el título queda centrado
	purse.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(purse)
	return layout


func fill(area: Vector2) -> void:
	page_size = area
	size = area


func set_safe_top(pixels: int) -> void:
	# La raíz y no get_viewport(): la página puede montarse antes de entrar en el árbol.
	var scale_y: float = Engine.get_main_loop().root.get_stretch_transform().get_scale().y
	var panel := get_theme_stylebox("panel") as StyleBoxFlat
	panel.content_margin_top = TOP_MARGIN + ceilf(pixels / scale_y)


func _label(text: String, font_size: int, color := TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _pill(text: String, font_size: int, primary := false) -> Button:
	var button := Button.new()
	button.mouse_filter = Control.MOUSE_FILTER_PASS   # un arrastre que empieza en el botón también desliza
	button.text = text
	button.add_theme_font_size_override("font_size", font_size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color("100b25") if primary else Color("e3daf7"))
	button.add_theme_color_override("font_disabled_color", Color("a996c4"))
	_frame(button, ACTION if primary else Color("281745"), 24, ACTION if primary else FRAME)
	return button


# Marco violeta redondeado; turquesa al pasar por encima y blanco con el foco, como en el inicio.
func _frame(button: Button, fill: Color, radius: int, border := FRAME) -> void:
	for state in ["normal", "disabled", "hover", "pressed", "focus"]:
		var style := _surface(fill, radius)
		style.border_color = {"hover": ACCENT, "pressed": ACCENT, "focus": Color.WHITE}.get(state, border)
		if state == "pressed":
			style.bg_color = Color("38d8bd") if fill == ACTION else Color("502a80")
		elif state == "focus":
			style.draw_center = false   # se dibuja encima del estado normal
		elif state == "disabled" and fill == ACTION:   # la acción principal se apaga hasta que se pueda usar
			style.bg_color = Color("281745")
			style.border_color = Color("4b2f70")
		button.add_theme_stylebox_override(state, style)


# Carta que se puede elegir. Sin borde al pasar por encima: en el móvil el último toque lo deja
# puesto y parecería que hay dos elegidas.
func _pick_frame(button: Button, picked: bool) -> void:
	_frame(button, Color("3a2068") if picked else SURFACE, 22, ACTION if picked else FRAME)
	button.add_theme_stylebox_override("hover", button.get_theme_stylebox("normal"))


func _surface(fill: Color, radius: int, margin := 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = FRAME
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style


# Tarjeta con marco; devuelve su columna interior.
func _section(parent: Control, title := "") -> VBoxContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", _surface(SURFACE, 24, 24))
	parent.add_child(card)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_theme_constant_override("separation", 16)
	card.add_child(column)
	if title != "":
		column.add_child(_label(title, 30))
	return column


func _field(placeholder: String, font_size: int) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.custom_minimum_size.y = 88
	field.add_theme_font_size_override("font_size", font_size)
	field.add_theme_color_override("font_color", TEXT)
	field.add_theme_color_override("font_placeholder_color", Color("8d80a8"))
	for state in ["normal", "focus", "read_only"]:
		var style := _surface(Color("0b0618"), 20, 20)
		style.draw_center = state != "focus"
		if state == "focus":
			style.border_color = ACTION
		field.add_theme_stylebox_override(state, style)
	return field


func _spacer(parent: Control) -> void:
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(gap)


# Lista que se desliza con el dedo, con la barra violeta y turquesa.
func _scroll() -> ScrollContainer:
	var list := ScrollContainer.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.scroll_deadzone = 12
	list.add_theme_constant_override("scrollbar_h_separation", 8)
	var bar := list.get_v_scroll_bar()
	var track := StyleBoxFlat.new()
	track.bg_color = Color("302044")
	track.set_corner_radius_all(8)
	# ScrollContainer reserva el ancho mínimo del tema al colocar el contenido.
	track.content_margin_left = 12
	track.content_margin_right = 12
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	var grabber := track.duplicate() as StyleBoxFlat
	grabber.bg_color = ACCENT.darkened(0.25)
	bar.add_theme_stylebox_override("grabber", grabber)
	var active := grabber.duplicate() as StyleBoxFlat
	active.bg_color = ACCENT
	bar.add_theme_stylebox_override("grabber_highlight", active)
	bar.add_theme_stylebox_override("grabber_pressed", active)
	return list


func _cost_disc(parent: Control, id: String, cost: int, side: int) -> void:
	var label := _label(str(cost), roundi(side * 0.57), Color("160627"))
	label.name = id
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var disc := StyleBoxFlat.new()
	disc.bg_color = COST
	disc.set_corner_radius_all(side / 2)
	label.add_theme_stylebox_override("normal", disc)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	label.position = Vector2(12, 12)
	label.size = Vector2(side, side)


static func _halo() -> GradientTexture2D:
	var halo := GradientTexture2D.new()
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0.0, 1.0])
	halo.gradient.colors = PackedColorArray([Color("6a35ad"), Color("6a35ad00")])
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5, 0.5)
	halo.fill_to = Vector2(1, 0.5)
	return halo


# Botón con el dibujo de una carta y, si se pide, un texto debajo («CardCaption»).
func _card_button(card: Dictionary, height: int, caption := "", tint := TEXT) -> Button:
	var button := Button.new()
	button.custom_minimum_size.y = height
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.tooltip_text = card.get("name", "")
	button.accessibility_name = tr(card.get("name", caption))
	_pick_frame(button, false)
	for layer in [["Halo", _halo(), 4], ["Portrait", card.get("sprite"), 12]]:
		var image := TextureRect.new()
		image.name = layer[0]
		image.texture = layer[1]
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(image)
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, layer[2])
		if caption != "":
			image.offset_bottom -= 34 * (caption.count("\n") + 1)
	if caption != "":
		var label := _label(caption, 26, tint)
		label.name = "CardCaption"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		button.add_child(label)
		label.grow_vertical = Control.GROW_DIRECTION_BEGIN   # crece hacia arriba: abajo está el borde
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 8)
	return button
