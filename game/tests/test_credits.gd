# Créditos y licencias desde el menú: la licencia de Godot y la de sus componentes
# de terceros deben acompañar a todo juego exportado.
extends SceneTree
var arena: Node
var frame := 0
var open: Button

func _initialize() -> void:
	arena = load("res://main.tscn").instantiate()
	arena.started = false
	arena.bot_enabled = false
	root.add_child(arena)

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 1:
		arena.start_panel.find_child("HomeMore", true, false).pressed.emit()
		open = arena.start_panel.find_child("CreditsOpen", true, false)
		assert(open != null, "el menú tiene botón de créditos")
		open.pressed.emit()
		assert(not open.is_visible_in_tree(), "los créditos tapan el menú")
		return false
	if frame == 3:   # deja que el contenedor coloque el texto
		var text: Label = arena.start_panel.find_child("CreditsText", true, false)
		assert(text != null, "hay texto de créditos")
		var flat := flat(text.text)
		var game: Label = arena.start_panel.find_child("CreditsGame", true, false)
		assert("GPL-3.0" in game.text and "todos los derechos reservados" in game.text and game.is_visible_in_tree(), "licencias del juego")
		assert("Godot Engine" in text.text and flat(Engine.get_license_text()) in flat, "licencia de Godot completa")
		assert("FreeType" in text.text, "componentes de terceros de Godot")
		for name in Engine.get_license_info():
			assert(flat(Engine.get_license_info()[name]) in flat, "falta la licencia " + name)
		# Las licencias vienen cortadas a 80 columnas: en pantalla, cada párrafo debe fluir entero.
		assert(not ("obtaining a copy\nof this" in text.text), "párrafos sin saltos de línea a mitad de frase")
		var scroll: ScrollContainer = text.get_parent().get_parent()
		var bar := scroll.get_v_scroll_bar()
		assert(text.get_global_rect().end.x + 12 <= bar.get_global_rect().position.x, "aire entre el texto y la barra")
		assert(text.get_global_rect().position.x - arena.start_panel.get_global_rect().position.x >= 48, "margen izquierdo como el resto del menú")
		var back: Button = arena.start_panel.find_child("CreditsBack", true, false)
		back.pressed.emit()
		return false
	if frame == 5:
		assert(open.is_visible_in_tree() and open.has_focus())
		assert(not arena.started and arena.time_left == 300.0)
		open.pressed.emit()
		return false
	if frame == 7:
		var back: Button = arena.start_panel.find_child("CreditsBack", true, false)
		assert(back.is_visible_in_tree() and back.has_focus())
		back.pressed.emit()
		return false
	if frame == 9:
		# Recorte de cámara simulado de 152 píxeles: el botón queda por debajo.
		arena.start_panel.add_child(arena.credits_page(func(): pass, 152))
		return false
	if frame == 11:
		var back: Button = arena.start_panel.find_child("CreditsBack", true, false)
		var y: float = back.get_global_transform_with_canvas().origin.y
		assert(y * root.get_stretch_transform().get_scale().y >= 152, "volver queda por debajo de la cámara")
		back.pressed.emit()
		return false
	if frame < 13:
		return false
	assert(arena.start_panel.find_child("Credits", true, false) == null, "la página de créditos se cierra")
	print("OK: créditos con licencias del juego, de Godot y de sus componentes; se abren y se cierran")
	quit()
	return true


func flat(s: String) -> String:
	var r := RegEx.create_from_string("\\s+")
	return r.sub(s, " ", true).strip_edges()
