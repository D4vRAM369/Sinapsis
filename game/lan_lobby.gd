# Salas online (código) y Wi-Fi (IP): el menú y el combate reutilizan la misma sesión del anfitrión.
# Cada forma de conectar tiene su pestaña; en la Web solo hay Internet y no salen pestañas.
extends "res://neon_page.gd"

signal back_requested

const CODE_LENGTH := 4

var arena: Node
var status: Label
var host_button: Button
var join_button: Button
var address: LineEdit
var online_host: Button
var online_join: Button
var code_field: LineEdit
var _tabs: Array[Button] = []
var _pages: Array[VBoxContainer] = []


func _ready() -> void:
	var layout := build_page("‹ Inicio", "JUGAR JUNTOS")
	back.pressed.connect(func(): back_requested.emit())
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	bar.visible = not OS.has_feature("web")   # el navegador no puede abrir conexiones directas
	layout.add_child(bar)
	for tab in [["OnlineTab", "Por Internet"], ["WifiTab", "Misma Wi-Fi"]]:
		var button := _pill(tab[1], 26)
		button.name = tab[0]
		button.custom_minimum_size.y = 80
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(show_tab.bind(_tabs.size()))
		bar.add_child(button)
		_tabs.append(button)
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 20)
		layout.add_child(page)
		_pages.append(page)
	# Por Internet: funciona en navegador y en la app (relay.gd empareja por código).
	var invite := _section(_pages[0], "Invitar")
	invite.add_child(_label("Creas la sala y le pasas las 4 letras.", 25, SOFT))
	online_host = _action(invite, "OnlineHost", "Crear sala", true)
	online_host.pressed.connect(func(): arena.lan.host_online())
	var guest := _section(_pages[0], "Me han invitado")
	code_field = _code_boxes()
	guest.add_child(code_field)
	online_join = _action(guest, "OnlineJoin", "Unirse")
	online_join.pressed.connect(func(): arena.lan.join_online(code_field.text))
	code_field.text_submitted.connect(func(_text): arena.lan.join_online(code_field.text))
	# Misma Wi-Fi, sin servidor: solo en la app.
	var ips: Array[String] = []
	for ip in IP.get_local_addresses():
		if ip.contains(".") and not ip.begins_with("127.") and not ip.begins_with("169.254."):
			ips.append(ip)
	var wifi_invite := _section(_pages[1], "Invitar")
	wifi_invite.add_child(_label("Sin Internet: creas la sala y le dices tu IP.", 25, SOFT))
	wifi_invite.add_child(_label(tr("Tu IP: %s") % (", ".join(ips) if not ips.is_empty() else tr("conecta el dispositivo a la Wi-Fi")), 25, GOLD))
	host_button = _action(wifi_invite, "WifiHost", "Crear sala Wi-Fi", true)
	host_button.pressed.connect(func(): arena.lan.host())
	var wifi_guest := _section(_pages[1], "Me han invitado")
	address = _field("IP del anfitrión, por ejemplo 192.168.1.20", 25)
	address.name = "HostIP"
	# Teclado de URL: trae números y punto. El numérico de Android no tiene punto y el decimal admite solo uno.
	address.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	wifi_guest.add_child(address)
	join_button = _action(wifi_guest, "WifiJoin", "Unirse por Wi-Fi")
	join_button.pressed.connect(func(): arena.lan.join(address.text))
	var notice := _section(layout)
	status = _label("Crea una sala o escribe un código.", 26, SOFT)
	status.name = "ConnectionStatus"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_child(status)
	show_tab(0)
	hide()


func show_tab(index: int) -> void:
	for i in _tabs.size():
		var on := i == index
		_pages[i].visible = on
		_frame(_tabs[i], Color("502a80") if on else INK, 24, ACTION if on else FRAME)
	if arena and arena.lan and arena.lan.role == "":
		status.text = "Crea una sala o escribe un código." if index == 0 else "Los dos tenéis que estar en la misma Wi-Fi."


func set_status(message: String) -> void:
	status.text = message
	var busy: bool = arena.lan.role != "" or arena.lan_match_played
	for button in [host_button, join_button, online_host, online_join] + _tabs:
		button.disabled = busy
	address.editable = not busy
	code_field.editable = not busy
	# El código que hay que dictar al otro jugador, bien grande.
	status.add_theme_font_size_override("font_size", 36 if arena.lan.room_code != "" else 26)
	status.add_theme_color_override("font_color", ACTION if arena.lan.room_code != "" else SOFT)
	if not arena.lan.active_match:
		show()


func _action(parent: Control, id: String, caption: String, primary := false) -> Button:
	var button := _pill(caption, 32 if primary else 29, primary)
	button.name = id
	button.custom_minimum_size.y = 92
	parent.add_child(button)
	return button


# Un solo campo de texto pintado como cuatro casillas: pegar, borrar y el teclado siguen siendo los normales.
func _code_boxes() -> LineEdit:
	var field := _field("", 30)
	field.name = "RoomCode"
	field.max_length = CODE_LENGTH
	field.custom_minimum_size.y = 108
	field.accessibility_name = tr("Código de sala de 4 letras")
	for tint in ["font_color", "font_uneditable_color", "font_selected_color", "caret_color", "selection_color"]:
		field.add_theme_color_override(tint, Color.TRANSPARENT)
	for state in ["normal", "focus", "read_only"]:
		field.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	field.draw.connect(func():
		var width := (field.size.x - 14.0 * (CODE_LENGTH - 1)) / CODE_LENGTH
		var font := field.get_theme_font("font")
		for i in CODE_LENGTH:
			var box := Rect2(i * (width + 14.0), 0, width, field.size.y)
			var style := _surface(Color("0b0618"), 18)
			if field.has_focus() and i == mini(field.text.length(), CODE_LENGTH - 1):
				style.border_color = ACTION
				style.set_border_width_all(3)
			field.draw_style_box(style, box)
			if i < field.text.length():
				field.draw_string(font, Vector2(box.position.x, box.get_center().y + 18), field.text[i].to_upper(), HORIZONTAL_ALIGNMENT_CENTER, width, 50, TEXT))
	field.text_changed.connect(func(_text): field.queue_redraw())
	return field
