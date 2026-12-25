# Consulta las defensas y mejora las tres con la economía ya existente.
extends Control

signal closed
signal upgraded

const Tower = preload("res://tower.gd")
const BG := Color("120525")
const TEXT := Color("ede6ff")
const ACCENT := Color("00f5d4")

var progress: RefCounted
var sound: Node
var buy: Button
var balance: Label


func _ready() -> void:
	size = Vector2(720, 1280)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_label("Tus defensas", Rect2(36, 34, 460, 72), 42, ACCENT)
	var back := _button("Volver", Rect2(522, 38, 162, 68))
	back.name = "Volver"
	back.pressed.connect(func(): closed.emit())
	_section("MAO", "En el cerebro, descompone\nmonoaminas como dopamina y\nserotonina. Aquí dispara un rayo.", Tower.TEX["MAO"][0], 150)
	_section("COMT", "En el cerebro, participa en la\ndegradación de catecolaminas como\nla dopamina. Aquí lanza misiles.", Tower.TEX["COMT"][0], 403)
	_section("Compuerta", "En el juego, protege la entrada\na los receptores. Si la rompes,\ntus unidades pueden alcanzarlos.", Tower.GATE_TEX[0], 656)
	_label("MAO, COMT y compuerta suben juntas.\nCada nivel aumenta vida y daño un 10 %.", Rect2(36, 920, 648, 100), 24, TEXT)
	balance = _label("", Rect2(36, 1035, 648, 50), 27, Color("fee440"))
	buy = _button("", Rect2(36, 1112, 648, 94))
	buy.pressed.connect(_upgrade)
	_refresh()
	back.grab_focus()


func _section(name: String, description: String, texture: Texture2D, top: float) -> void:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.position = Vector2(36, top)
	image.size = Vector2(125, 125)
	add_child(image)
	_label(name, Rect2(178, top, 500, 48), 32, ACCENT)
	_label(description, Rect2(178, top + 50, 500, 157), 24, TEXT)


func _label(caption: String, bounds: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.position = bounds.position
	label.size = bounds.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func _button(caption: String, bounds: Rect2) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = bounds.position
	button.size = bounds.size
	button.add_theme_font_size_override("font_size", 26)
	add_child(button)
	return button


func _refresh() -> void:
	var cost: int = progress.defense_cost()
	balance.text = "Nivel %d · Tienes %d monedas" % [progress.defense_level, progress.coins]
	buy.text = "Nivel máximo" if cost < 0 else "Mejorar las tres · %d monedas" % cost
	buy.disabled = cost < 0 or progress.coins < cost


func _upgrade() -> void:
	if progress.upgrade_defense():
		sound.play_event("select")
		upgraded.emit()
	_refresh()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
