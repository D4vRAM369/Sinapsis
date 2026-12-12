# Test headless: godot --headless --path game --script tests/test_easy_bot.gd --quit-after 300
# Bot suave al empezar (D-031, opción A): las 3 primeras partidas de un jugador nuevo el
# bot genera elixir al 70 %. Un guardado anterior a esta regla cuenta como veterano.
# Usa su propio archivo, nunca el guardado real (user://progreso.cfg).
extends SceneTree

const Progress = preload("res://progress.gd")
const Bot = preload("res://bot.gd")
const FILE := "user://test_easy_bot.cfg"
var m


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	m.bot_enabled = false
	root.add_child(m)


func _process(_delta: float) -> bool:
	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(FILE + ext)

	# Jugador nuevo: cuenta partidas y lo guarda
	var p := Progress.new()
	p.path = FILE
	p.load_file()
	assert(p.matches == 0, "jugador nuevo: 0 partidas")
	for i in Progress.BOT_EASY_MATCHES:
		p.reward("lose")
	var again := Progress.new()
	again.path = FILE
	again.load_file()
	assert(again.matches == Progress.BOT_EASY_MATCHES, "las partidas se guardan")

	# Guardado antiguo sin contador: veterano, sin ayuda
	var old := ConfigFile.new()
	old.set_value("progreso", "monedas", 200)
	old.save(FILE)
	var veteran := Progress.new()
	veteran.path = FILE
	veteran.load_file()
	assert(veteran.matches >= Progress.BOT_EASY_MATCHES, "guardado antiguo = veterano")
	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(FILE + ext)

	# El bot genera elixir al 70 % mientras dura la ayuda
	m.started = true
	var bot := Bot.new(1)
	bot.arena = m
	m.progress.matches = 0
	bot.elixir = 0.0
	bot.step(1.0)
	var easy: float = bot.elixir
	m.progress.matches = Progress.BOT_EASY_MATCHES
	bot.elixir = 0.0
	bot.step(1.0)
	var normal: float = bot.elixir
	assert(normal > 0.0 and is_equal_approx(easy, normal * Progress.BOT_EASY_ELIXIR), "elixir al 70 %% (%.3f vs %.3f)" % [easy, normal])
	print("OK: bot con elixir al 70 % las 3 primeras partidas de un jugador nuevo")
	quit()
	return true
