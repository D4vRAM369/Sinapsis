# Salas online (código) y Wi-Fi (IP): el menú y el combate reutilizan la misma sesión del anfitrión.
extends PanelContainer

signal back_requested

var arena: Node
var status: Label
var host_button: Button
var join_button: Button
var address: LineEdit
var online_host: Button
var online_join: Button
var code_field: LineEdit
var wifi_rows: Array[Control] = []


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(720, 1280)
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("120525")
	surface.content_margin_left = 40
	surface.content_margin_right = 40
	add_theme_stylebox_override("panel", surface)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	add_child(box)
	var title := _label("JUGAR CON OTRA PERSONA", 38)
	title.add_theme_color_override("font_color", Color("00f5d4"))
	box.add_child(title)
	# Por Internet: funciona en navegador y en la app (relay.gd empareja por código).
	box.add_child(_label("Por Internet: uno crea la sala y le pasa el código de 4 letras al otro.", 25))
	online_host = _button("Crear sala online")
	online_host.name = "OnlineHost"
	box.add_child(online_host)
	online_host.pressed.connect(func(): arena.lan.host_online())
	code_field = LineEdit.new()
	code_field.name = "RoomCode"
	code_field.placeholder_text = "Código de sala, por ejemplo K7QM"
	code_field.max_length = 4
	code_field.custom_minimum_size.y = 80
	code_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_field.add_theme_font_size_override("font_size", 30)
	code_field.text_submitted.connect(func(_text): arena.lan.join_online(code_field.text))
	box.add_child(code_field)
	online_join = _button("Unirse con código")
	online_join.name = "OnlineJoin"
	box.add_child(online_join)
	online_join.pressed.connect(func(): arena.lan.join_online(code_field.text))
	status = _label("Crea una sala o escribe un código.", 25)
	status.name = "ConnectionStatus"
	box.add_child(status)
	# Misma Wi-Fi, sin servidor: solo en la app (el navegador no puede abrir conexiones directas).
	var wifi_title := _label("Misma Wi-Fi, sin Internet: uno crea la sala y el otro escribe su IP.", 23)
	wifi_rows.append(wifi_title)
	var ips: Array[String] = []
	for ip in IP.get_local_addresses():
		if ip.contains(".") and not ip.begins_with("127.") and not ip.begins_with("169.254."):
			ips.append(ip)
	wifi_rows.append(_label("IP de este dispositivo: " + (", ".join(ips) if not ips.is_empty() else "conecta el dispositivo a la Wi-Fi"), 22))
	host_button = _button("Crear sala Wi-Fi")
	host_button.name = "WifiHost"
	wifi_rows.append(host_button)
	host_button.pressed.connect(func(): arena.lan.host())
	address = LineEdit.new()
	address.name = "HostIP"
	address.placeholder_text = "IP del anfitrión, por ejemplo 192.168.1.20"
	address.custom_minimum_size.y = 70
	address.add_theme_font_size_override("font_size", 25)
	# Teclado de URL: trae números y punto. El numérico de Android no tiene punto y el decimal admite solo uno.
	address.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	wifi_rows.append(address)
	join_button = _button("Unirse por Wi-Fi")
	join_button.name = "WifiJoin"
	wifi_rows.append(join_button)
	join_button.pressed.connect(func(): arena.lan.join(address.text))
	for row in wifi_rows:
		box.add_child(row)
		row.visible = not OS.has_feature("web")
	var back := _button("Volver al inicio")
	box.add_child(back)
	back.pressed.connect(func(): back_requested.emit())
	hide()


func set_status(message: String) -> void:
	status.text = message
	var busy: bool = arena.lan.role != "" or arena.lan_match_played
	for button in [host_button, join_button, online_host, online_join]:
		button.disabled = busy
	address.editable = not busy
	code_field.editable = not busy
	if not arena.lan.active_match:
		show()


func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 80
	button.add_theme_font_size_override("font_size", 28)
	return button


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 640   # sin ancho, el autowrap mide a 1 px y el panel crece a miles de px (E-025)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("e9e1fa"))
	return label
