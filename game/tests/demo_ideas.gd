# Las diez sinergias propuestas, una tras otra, sobre la arena real. Coreografía: sin daño ni reglas.
# godot --path game --audio-driver Dummy --script tests/demo_ideas.gd
extends SceneTree

const Arena = preload("res://main.gd")
const Ideas = preload("res://idea_fx.gd")
const SCENE := Ideas.CYCLE
const FEET := Vector2(0, 38)   # del centro del cuerpo a los pies
var arena := Arena.new()
var stage := Node2D.new()
var title := Label.new()
var index := -1
var clock := SCENE
var tower_home := Vector2.ZERO


func _initialize() -> void:
	seed(42)
	_setup.call_deferred()


func _setup() -> void:
	arena.ephemeral = true
	arena.started = true
	arena.tutorial_enabled = false
	arena.deck_path = ""      # sin tocar el guardado del jugador
	arena.progress_path = ""
	arena.bot_enabled = false
	root.add_child(arena)
	arena.set_process(false)
	arena.set_process_unhandled_input(false)
	TranslationServer.set_locale("es")
	tower_home = arena.towers[0].position
	stage.z_index = 4001
	stage.draw.connect(_paint)
	title.position = Vector2(20, 226)
	title.size = Vector2(680, 110)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_outline_color", Color("120525"))
	title.add_theme_constant_override("outline_size", 14)
	title.z_index = 4002
	var band := StyleBoxFlat.new()   # tapa los rótulos MAO y COMT
	band.bg_color = Color("120525")
	band.set_corner_radius_all(16)
	title.add_theme_stylebox_override("normal", band)
	arena.add_child(title)
	arena.add_child(stage)


func _next() -> void:
	index += 1
	clock = 0.0
	for u in arena.units:
		u.queue_free()
	arena.units.clear()
	arena.towers[0].position = tower_home
	if index >= Ideas.LIST.size():
		index = 0
		if OS.get_cmdline_user_args().has("--una-vez"):
			quit()
	var idea: Dictionary = Ideas.LIST[index]
	title.text = Ideas.title(idea)
	for spec in idea.units:
		if spec[0] == Ideas.MAO:
			arena.towers[0].position = spec[1]
		else:
			arena.spawn_unit(spec[1] + FEET, spec[2], arena.Cards.LIST[spec[0]])


func _process(delta: float) -> bool:
	if stage.get_parent() == null:
		return false
	clock += delta
	if clock >= SCENE:
		_next()
	for unit in arena.units:
		unit._t += delta
		unit.animate(delta)
	stage.queue_redraw()
	return false


func _paint() -> void:
	if index < 0:
		return
	var idea: Dictionary = Ideas.LIST[index]
	Ideas.play(stage, idea, clock)
	title.text = "%s\n%s" % [Ideas.title(idea), tr(Ideas.step(idea, clock))]
