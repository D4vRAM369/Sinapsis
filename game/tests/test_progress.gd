# Progresión: monedas por tiempo y por partida, mejora de cartas, niveles en combate y guardado.
extends SceneTree

const Cards = preload("res://cards.gd")
const Progress = preload("res://progress.gd")
const SAVE := "user://test_progreso.cfg"
const HOUR := 3600


func _new_arena() -> Node:
	var a = load("res://main.tscn").instantiate()
	a.started = false
	a.bot_enabled = false
	a.progress_path = SAVE
	root.add_child(a)
	return a


func _initialize() -> void:
	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))


func _process(_delta: float) -> bool:
	# --- Reglas de la economía, sin partida ---
	var p := Progress.new()
	assert(p.collect_time(1000) == 0, "el primer arranque no regala monedas")
	assert(p.collect_time(1000 + HOUR - 1) == 0)
	assert(p.collect_time(1000 + HOUR) == 10 and p.coins == 10, "10 monedas por hora")
	assert(p.collect_time(1000 + HOUR + HOUR / 2) == 0)
	assert(p.collect_time(1000 + 2 * HOUR) == 10, "media hora ya pasada cuenta para la siguiente")
	assert(p.collect_time(1000 + 60 * HOUR) == 100 and p.coins == 120, "tope de 100 por ausencia")
	assert(p.collect_time(500) == 0 and p.coins == 120, "un reloj atrasado no da ni quita")
	p.coins = 0
	assert(p.reward("win") == 30 and p.reward("draw") == 15 and p.reward("lose") == 10 and p.coins == 55)
	assert(p.cost(0) == 50 and p.upgrade(0) and p.levels[0] == 2 and p.coins == 5)
	assert(p.cost(0) == 100 and not p.upgrade(0) and p.levels[0] == 2, "sin monedas no hay mejora")
	p.levels[1] = Progress.MAX_LEVEL
	p.coins = 9999
	assert(p.cost(1) == -1 and not p.upgrade(1) and p.coins == 9999, "nivel 5 es el máximo")
	p.coins = 150
	assert(p.defense_cost() == 150 and p.upgrade_defense() and p.defense_level == 2 and p.coins == 0)
	assert(p.defense_cost() == 300 and not p.upgrade_defense(), "sin monedas no se mejoran las defensas")
	var base: Dictionary = Cards.LIST[0]
	assert(Progress.scaled(base, 1) == base)
	var strong := Progress.scaled(base, 5)
	assert(is_equal_approx(strong.hp, base.hp * 1.4) and is_equal_approx(strong.damage, base.damage * 1.4))
	assert(base.hp == 220.0, "mejorar no altera los datos de la carta")

	for broken in [{"monedas": -5, "niveles": [99, "x", 0]}, {"monedas": "muchas", "niveles": "x"}]:
		var cfg := ConfigFile.new()
		for key in broken:
			cfg.set_value("progreso", key, broken[key])
		cfg.save(SAVE)
		var q := Progress.new()
		q.path = SAVE
		q.load_file()
		assert(q.coins == 0 and q.levels.size() == Cards.LIST.size(), "un guardado inválido no rompe nada")
		for level in q.levels:
			assert(level >= 1 and level <= Progress.MAX_LEVEL)
	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))

	# --- En el juego: mejorar desde la ficha, combatir con el nivel y cobrar la partida ---
	var arena := _new_arena()
	arena.progress.coins = 60
	var purse: Label = arena.find_child("Coins", true, false)
	arena.find_child("CollectionOpen", true, false).pressed.emit()
	var collection: PanelContainer = arena.collection
	collection.show_card(0)
	var upgrade: Button = collection.find_child("LevelUp", true, false)
	assert(not upgrade.disabled and upgrade.text.contains("50"))
	upgrade.pressed.emit()
	assert(arena.progress.levels[0] == 2 and arena.progress.coins == 10)
	assert(collection.find_child("Stat_hp", true, false).text.begins_with("242"), "la ficha enseña la vida del nivel")
	assert(collection.find_child("CardLevel", true, false).text.contains("Nivel 2"))
	assert(collection.find_child("LevelUp", true, false).disabled, "no alcanza para el nivel 3")
	collection.back.pressed.emit()
	collection.back.pressed.emit()
	assert(purse.text == "Monedas: 10", "el menú refleja el gasto")

	var fort: Button = arena.find_child("DefenseUp", true, false)
	assert(fort.disabled and fort.text.contains("150"), "con 10 monedas no se compran defensas")
	var bonus: Label = arena.find_child("TimeBonus", true, false)
	assert(not bonus.visible)
	arena.progress.defense_level = Progress.MAX_LEVEL
	arena.progress.coins = 123456789
	arena.time_bonus = 100
	arena.find_child("CollectionOpen", true, false).pressed.emit()
	collection.back.pressed.emit()
	assert(fort.disabled and fort.text.contains("máximo"))
	assert(bonus.is_visible_in_tree() and "+100" in bonus.text)
	assert(arena.start_panel.get_combined_minimum_size().x <= 720)
	assert(arena.start_panel.get_combined_minimum_size().y <= 1280)
	arena.progress.defense_level = 1
	arena.time_bonus = 0
	arena.progress.coins = 160
	arena.find_child("CollectionOpen", true, false).pressed.emit()   # volver de la colección refresca el menú
	collection.back.pressed.emit()
	assert(not fort.disabled and not bonus.visible)
	fort.pressed.emit()
	assert(arena.progress.defense_level == 2 and purse.text == "Monedas: 10" and fort.text.contains("nivel 2"))
	for i in arena.deck:
		arena.progress.levels[i] = 3

	arena.start_panel.find_child("StartGame", true, false).pressed.emit()
	assert(is_equal_approx(arena.towers[3].max_hp, 1400 * 1.1) and is_equal_approx(arena.towers[5].damage, 70 * 1.1), "tus defensas pelean con su nivel")
	assert(is_equal_approx(arena.towers[0].max_hp, 1400) and is_equal_approx(arena.towers[2].hp, 2400), "subir cartas no refuerza las defensas del bot")
	arena.hand[0] = 0
	arena.elixir = 10.0
	assert(arena.play_card(0, Vector2(360, 900)))
	assert(is_equal_approx(arena.units[0].max_hp, 220 * 1.2) and is_equal_approx(arena.units[0].damage, 60 * 1.2), "la carta pelea con su nivel")
	assert(arena.bot_level() == 2, "con el mazo a 3, el bot juega a 2")
	arena.progress.levels[0] = 5
	assert(arena.bot_level() == 2, "una sola carta alta no sube al bot")
	# El bot sube la mitad que tú: cartas según tus cartas y defensas según tus defensas.
	var kept: Array = arena.progress.levels.duplicate()
	for level in range(1, 6):
		var bot_at: int = [1, 1, 2, 2, 3][level - 1]
		arena.progress.levels.fill(level)
		arena.progress.defense_level = 1
		arena.level_defenses()
		assert(arena.bot_level() == bot_at and is_equal_approx(arena.towers[0].max_hp, 1400), "cartas del bot con las tuyas a %d" % level)
		arena.progress.levels.fill(1)
		arena.progress.defense_level = level
		arena.level_defenses()
		assert(arena.bot_level() == 1 and is_equal_approx(arena.towers[0].max_hp, 1400 * arena.Progress.mult(bot_at)), "defensas del bot con las tuyas a %d" % level)
	arena.progress.levels = kept
	arena.progress.defense_level = 2
	arena.level_defenses()

	var bound := 0
	for r in arena.receptors:
		if r.team == 1 and bound < arena.FIRE_THRESHOLD:
			r.bound = true
			bound += 1
	arena.step(0.1)
	assert(arena.result == "win" and arena.reward == 30 and arena.progress.coins == 40, "ganar da 30 monedas")
	arena.step(5.0)
	assert(arena.progress.coins == 40, "la recompensa se entrega una sola vez")
	var layer: Node2D = arena.get_children().filter(func(c): return c.get_script() == load("res://fx_layer.gd"))[0]
	for u in arena.units:
		assert(layer.z_index > u.z_index, "el resultado se pinta por encima de las unidades")

	var again := _new_arena()
	assert(again.progress.coins == 40 and again.progress.levels[0] == 5 and again.progress.defense_level == 2, "monedas y niveles sobreviven a cerrar el juego")
	assert(again.find_child("Coins", true, false).text == "Monedas: 40")

	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))
	print("OK: monedas por tiempo y partida, mejoras de cartas y defensas con coste, niveles en combate y guardado validado")
	quit()
	return true
