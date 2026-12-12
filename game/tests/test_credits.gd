# Créditos y licencias desde el menú (D-048): la licencia de Godot y la de sus componentes
# de terceros deben acompañar a todo juego exportado.
extends SceneTree
var arena: Node
var frame := 0
var box: Control

func _initialize() -> void:
	arena = load("res://main.tscn").instantiate()
	arena.started = false
	arena.bot_enabled = false
	root.add_child(arena)

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 1:
		box = arena.start_panel.get_child(0)
		var open: Button = arena.start_panel.find_child("CreditsOpen", true, false)
		assert(open != null, "el menú tiene botón de créditos")
		open.pressed.emit()
		assert(not box.visible, "los créditos tapan el menú")
		var text: Label = arena.start_panel.find_child("CreditsText", true, false)
		assert(text != null, "hay texto de créditos")
		assert("GPL-3.0" in text.text and "todos los derechos reservados" in text.text, "licencias del juego")
		assert("Godot Engine" in text.text and Engine.get_license_text() in text.text, "licencia de Godot completa")
		assert("FreeType" in text.text, "componentes de terceros de Godot")
		for name in Engine.get_license_info():
			assert(Engine.get_license_info()[name] in text.text, "falta la licencia " + name)
		var back: Button = arena.start_panel.find_child("CreditsBack", true, false)
		back.pressed.emit()
		assert(box.visible, "volver enseña el menú")
		return false
	assert(arena.start_panel.find_child("Credits", true, false) == null, "la página de créditos se cierra")
	print("OK: créditos con licencias del juego, de Godot y de sus componentes; se abren y se cierran")
	quit()
	return true
