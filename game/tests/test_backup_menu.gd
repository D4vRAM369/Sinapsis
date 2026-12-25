# Pantalla «Copia de seguridad»: el código sale en pantalla (y al portapapeles)
# y, pegado en otra instalación, devuelve monedas, niveles, mazo y ajustes.
extends SceneTree

const SAVE := "user://test_copia_menu.cfg"
const DECK := "user://test_copia_mazo.cfg"
var frame := 0
var arena: Node
var code := ""


func _clean() -> void:
	for f in [SAVE, DECK]:
		for ext in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f + ext))


func _arena() -> Node:
	var a = load("res://main.tscn").instantiate()
	a.started = false
	a.bot_enabled = false
	a.progress_path = SAVE
	a.deck_path = DECK
	root.add_child(a)
	return a


func _initialize() -> void:
	_clean()
	arena = _arena()


func _process(_delta: float) -> bool:
	frame += 1
	if frame == 1:
		arena.progress.coins = 140
		arena.progress.levels[2] = 4
		arena.deck.assign([9, 8, 7, 6, 5, 4, 3, 2, 1])
		arena.start_panel.find_child("HomeMore", true, false).pressed.emit()
		var open: Button = arena.start_panel.find_child("BackupOpen", true, false)
		assert(open != null, "el menú tiene botón de copia de seguridad")
		open.pressed.emit()
		assert(not open.is_visible_in_tree(), "la copia tapa el menú")
		arena.start_panel.find_child("BackupExport", true, false).pressed.emit()
		var field: LineEdit = arena.start_panel.find_child("BackupCode", true, false)
		code = field.text
		assert(code.begins_with("SINAPSIS1-"), "el código queda a la vista para copiarlo a mano")
		arena.start_panel.find_child("BackupBack", true, false).pressed.emit()
		arena.queue_free()
		_clean()
		return false
	if frame == 3:
		arena = _arena()   # otra instalación: empieza de cero
		assert(arena.progress.coins == 0)
		arena.start_panel.find_child("HomeMore", true, false).pressed.emit()
		arena.start_panel.find_child("BackupOpen", true, false).pressed.emit()
		return false
	if frame == 5:
		var field: LineEdit = arena.start_panel.find_child("BackupCode", true, false)
		var status: Label = arena.start_panel.find_child("BackupStatus", true, false)
		field.text = "esto no es un código"
		arena.start_panel.find_child("BackupImport", true, false).pressed.emit()
		assert(arena.progress.coins == 0 and "no es válido" in status.text, "un código malo avisa y no cambia nada")
		field.text = code
		arena.start_panel.find_child("BackupImport", true, false).pressed.emit()
		assert(arena.progress.coins == 140 and arena.progress.levels[2] == 4, "vuelven monedas y niveles")
		assert(arena.deck == [9, 8, 7, 6, 5, 4, 3, 2, 1], "vuelve el mazo")
		assert("140" in status.text, "avisa de lo restaurado")
		arena.start_panel.find_child("BackupBack", true, false).pressed.emit()
		return false
	if frame == 7:
		var open: Button = arena.start_panel.find_child("BackupOpen", true, false)
		assert(open.is_visible_in_tree() and open.has_focus())
		assert(not arena.started and arena.time_left == 300.0)
		open.pressed.emit()
		return false
	if frame == 9:
		var back: Button = arena.start_panel.find_child("BackupBack", true, false)
		assert(back.is_visible_in_tree() and back.has_focus())
		back.pressed.emit()
		arena.start_panel.find_child("HomeMoreBack", true, false).pressed.emit()
		return false
	if frame == 11:
		var purse: Label = arena.start_panel.find_child("Coins", true, false)
		assert(purse.is_visible_in_tree() and "140" in purse.text, "el menú enseña las monedas restauradas")
		arena.queue_free()
		return false
	if frame == 13:
		arena = _arena()
		assert(arena.progress.coins == 140 and arena.deck == [9, 8, 7, 6, 5, 4, 3, 2, 1], "lo restaurado queda guardado")
		_clean()
		print("OK: copia de seguridad desde el menú: exportar, rechazar códigos malos e importar")
		quit()
		return true
	return false
