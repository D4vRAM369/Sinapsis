# Consulta las defensas y mejora las tres con la economía ya existente.
extends "res://neon_page.gd"

signal closed
signal upgraded

const Tower = preload("res://tower.gd")

var progress: RefCounted
var sound: Node
var buy: Button
var balance: Label


func _ready() -> void:
	var layout := build_page("‹ Inicio", "DEFENSAS")
	back.name = "Volver"
	back.pressed.connect(func(): closed.emit())
	var mao: Array = Tower.TEX["MAO"]
	var comt: Array = Tower.TEX["COMT"]
	_defense(layout, "MAO", "Descompone monoaminas, como dopamina y serotonina.", "En el juego: dispara un rayo", [[mao[0], 0], [mao[1], 0]])
	_defense(layout, "COMT", "Ayuda a degradar catecolaminas, como la dopamina.", "En el juego: lanza misiles", [[comt[0], 0], [comt[1], 0]])
	_defense(layout, "Compuerta", "Protege la entrada a los receptores.", "Si cae, el rival puede activarlos", [[Tower.GATE_TEX[0], -26], [Tower.GATE_TEX[1], 26]])
	_spacer(layout)
	balance = _label("", 25, SOFT)
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(balance)
	buy = _pill("", 34, true)
	buy.custom_minimum_size.y = 100
	buy.pressed.connect(_upgrade)
	layout.add_child(buy)
	refresh()
	back.grab_focus()


func _defense(parent: Control, title: String, science: String, game: String, images: Array) -> void:
	var column := _section(parent)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	column.add_child(row)
	var art := Control.new()
	art.custom_minimum_size = Vector2(146, 146)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art)
	for image in images:   # base y cañón, o las dos hojas de la compuerta
		var part := TextureRect.new()
		part.texture = image[0]
		part.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		part.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		part.position.x = image[1]
		part.size = Vector2(146, 146)
		art.add_child(part)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text)
	text.add_child(_label(title, 32, ACCENT))
	text.add_child(_label(science, 25, SOFT))
	text.add_child(_label(game, 24, GOLD))


func refresh() -> void:
	var cost: int = progress.defense_cost()
	purse.text = tr("%d monedas") % progress.coins
	balance.text = tr("Nivel %d · las tres suben juntas\nCada nivel: +10 %% de vida y daño") % progress.defense_level
	buy.text = "Nivel máximo" if cost < 0 else tr("Mejorar · %d monedas") % cost
	buy.disabled = cost < 0 or progress.coins < cost


func _upgrade() -> void:
	if progress.upgrade_defense():
		sound.play_event("select")
		upgraded.emit()
	refresh()
