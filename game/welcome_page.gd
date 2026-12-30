# Bienvenida: cómo se gana, en tres dibujos, y qué hay de ciencia real detrás.
extends "res://neon_page.gd"

signal closed
signal play          # a la primera partida
signal known         # «Ya sé jugar»: sin partida guiada
signal tour          # abierta desde Ajustes: sigue con las sinergias

const Receptor = preload("res://receptor.gd")
const DOPAMINE := preload("res://assets/units/dopamina.png")
const GATE := preload("res://assets/defensas/gate_l.png")
const ISSUES := "https://github.com/D4vRAM369/Sinapsis/issues/new"

var again := false   # la abre quien ya jugó, desde Ajustes
var content: VBoxContainer
var science := false


func _ready() -> void:
	theme = Theme.new()   # Lexend es solo del onboarding; el resto conserva su letra
	theme.default_font = preload("res://fonts/Lexend.ttf")
	var layout := build_page("‹ Volver", "")
	purse.hide()
	back.pressed.connect(func():
		if science:
			_show(false)
		else:
			closed.emit())
	content = VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 20)
	layout.add_child(content)
	_show(false)


func _show(science_page: bool) -> void:
	science = science_page
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	heading.text = "CIENCIA REAL" if science else "ASÍ SE JUEGA"
	back.visible = science or again
	if science:
		_science()
	else:
		_goal()
	_spacer(content)
	var next := _pill("Siguiente", 32, true)
	next.name = "WelcomeNext"
	next.custom_minimum_size.y = 92
	if science:
		next.text = "Ver las sinergias" if again else "Jugar mi primera partida"
	next.pressed.connect(func():
		if not science:
			_show(true)
		elif again:
			tour.emit()
		else:
			play.emit())
	content.add_child(next)
	if not again:
		var skip := _pill("Ya sé jugar", 26)
		skip.name = "WelcomeSkip"
		skip.custom_minimum_size.y = 76
		skip.pressed.connect(func(): known.emit())
		content.add_child(skip)
	next.grab_focus()


func _goal() -> void:
	_text("Lleva tus moléculas a la neurona rival y activa sus receptores.", 28, SOFT)
	_row(DOPAMINE, "Elige una carta y toca tu mitad del campo.")
	_row(GATE, "Tus cartas avanzan solas. Rompe la compuerta rival para entrar.")
	_row(null, "Cada carta activa un receptor de su color. Con 3 ganas.")


func _science() -> void:
	_text("Este juego también enseña cómo se comunican las neuronas.", 30, TEXT)
	var facts := _section(content, "Con base real")
	facts.add_child(_label("Las moléculas, sus receptores y las sinergias se inspiran en cómo funciona el cerebro. Los textos de Ciencia se han contrastado con estudios publicados.", 26, SOFT))
	var limits := _section(content, "Y con licencias de juego")
	limits.add_child(_label("Los personajes, los números y la forma de puntuar son inventados. El cerebro es más complejo, y nada de esto es consejo médico.", 26, SOFT))
	var help := _section(content, "¿Ves algo que corregir?")
	help.add_child(_label("Cuéntalo con un Issue en GitHub. Lo revisaré y te lo agradeceré.", 26, SOFT))
	var report := _pill("Avisar en GitHub", 28)
	report.name = "ReportIssue"
	report.custom_minimum_size.y = 80
	report.pressed.connect(func(): OS.shell_open(ISSUES))
	help.add_child(report)


func _text(caption: String, font_size: int, tint: Color) -> void:
	var label := _label(caption, font_size, tint)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(label)


# Dibujo a la izquierda y paso a la derecha. Sin textura, los tres receptores.
func _row(art: Texture2D, caption: String) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _surface(SURFACE, 24, 16))
	content.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	panel.add_child(row)
	var picture := Control.new()
	picture.custom_minimum_size = Vector2(190, 190)
	picture.draw.connect(func():
		if art:
			var extent := art.get_size() * (minf(190 / art.get_size().x, 180 / art.get_size().y))
			picture.draw_texture_rect(art, Rect2(picture.size / 2 - extent / 2, extent), false)
			return
		var kinds := ["dopamina", "serotonina", "gaba"]
		for i in 3:
			var tint: Color = Receptor.FAMILY_COLORS[kinds[i]]
			var at := Vector2(34 + i * 61, picture.size.y / 2)
			picture.draw_arc(at, 22, 0, PI, 24, tint, 7, true)
			for side in [-22, 22]:
				picture.draw_line(at + Vector2(side, 1), at + Vector2(side, -26), tint, 7)
			picture.draw_circle(at + Vector2(0, -6), 11, tint))
	row.add_child(picture)
	var label := _label(caption, 28)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
