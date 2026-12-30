# Cartas por victorias: 40 libres; el resto, una cada 2 victorias, de la más barata a la más cara.
extends SceneTree

const Cards = preload("res://cards.gd")
const Progress = preload("res://progress.gd")
const SAVE := "user://test_desbloqueo.cfg"
const DECK := "user://test_desbloqueo_mazo.cfg"


func _clean() -> void:
	for path in [SAVE, DECK]:
		for ext in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ext))


func _loaded() -> Progress:
	var p := Progress.new()
	p.path = SAVE
	p.load_file()
	return p


# Guardado como el de una versión con «count» cartas, sin la clave nueva.
func _old_save(count: int) -> void:
	var cfg := ConfigFile.new()
	var levels := []
	levels.resize(count)
	levels.fill(1)
	cfg.set_value("progreso", "niveles", levels)
	cfg.set_value("progreso", "partidas", 9)
	cfg.save(SAVE)


func _initialize() -> void:
	_clean()
	run.call_deferred()


func _arena() -> Node:
	var a = load("res://main.tscn").instantiate()
	a.started = false
	a.bot_enabled = false
	a.tutorial_enabled = false
	a.progress_path = SAVE
	a.deck_path = DECK
	root.add_child(a)
	a.set_process(false)
	return a


func run() -> void:
	var total := Cards.LIST.size()
	# Jugador nuevo: 40 libres y 14 por ganar.
	var p := _loaded()
	assert(p.available() == range(40), "un jugador nuevo empieza con las 40 primeras")
	assert(p.pending().size() == total - 40)
	var costs: Array = p.pending().map(func(i): return Cards.LIST[i].cost)
	var sorted_costs := costs.duplicate()
	sorted_costs.sort()
	assert(costs == sorted_costs and Cards.LIST[p.pending()[0]].name == "Óxido Nítrico", "de la más barata a la más cara")
	assert(p.wins_left(p.pending()[0]) == 2 and p.wins_left(p.pending()[1]) == 4 and p.wins_left(0) == 0)

	# Solo cuentan las victorias, y la cuenta sobrevive a cerrar el juego.
	var first: int = p.pending()[0]
	p.reward("lose")
	p.reward("draw")
	p.forfeit()
	assert(p.wins_left(first) == 2, "ni derrota, ni empate, ni abandono")
	p.reward("win")
	assert(p.new_card == -1 and p.wins_left(first) == 1 and not p.is_unlocked(first))
	p = _loaded()
	assert(p.wins_left(first) == 1)
	p.reward("win")
	assert(p.new_card == first and p.is_unlocked(first) and p.available().size() == 41)
	p.reward("lose")
	assert(p.new_card == -1, "la carta nueva se anuncia una vez")
	for i in 26:
		p.reward("win")
	assert(p.pending().is_empty() and p.available() == range(total), "28 victorias, colección completa")
	p.reward("win")
	p.reward("win")
	assert(p.new_card == -1, "sin cartas pendientes no pasa nada")
	assert(_loaded().available() == range(total))

	# A quien ya jugaba no se le quita nada: conserva las cartas que existían en su versión.
	_old_save(46)
	p = _loaded()
	assert(p.available() == range(46) and p.pending().size() == total - 46, "un jugador de la 1.2 conserva sus 46")
	_old_save(54)
	assert(_loaded().available() == range(54), "quien probó las 54 las conserva")
	# También al restaurar su copia de seguridad.
	_old_save(46)
	var code: String = _loaded().export_code(range(8))
	_clean()
	p = _loaded()
	assert(p.import_code(code) != null and p.available() == range(46), "la copia conserva las cartas")

	# Un guardado manipulado o roto no mete cartas imposibles.
	var cfg := ConfigFile.new()
	cfg.set_value("cartas", "desbloqueadas", [3, 999, "x", 45, 45, -1])
	cfg.set_value("cartas", "victorias", -7)
	cfg.save(SAVE)
	p = _loaded()
	assert(p.unlocked == [45] and p.wins == 0)

	# En el juego: colección, ficha, mazo, revancha y final de partida.
	_clean()
	var arena := _arena()
	arena.progress.wins = 1
	arena.progress.save()
	var target: int = arena.progress.pending()[0]
	var page = arena.collection
	page.show_collection()
	page.find_child("TabDecks", true, false).pressed.emit()
	page.find_child("DeckAll", true, false).pressed.emit()
	assert(arena.deck == range(40), "«Todas» usa las disponibles")
	page.entries.get_child(target).pressed.emit()
	assert(arena.deck.size() == 40 and page.caption.text.contains("Falta 1 victoria"), "una bloqueada no entra y dice por qué")
	page.find_child("TabCards", true, false).pressed.emit()
	var entry: Button = page.entries.get_child(target)
	assert(entry.find_child("EntryLevel", true, false).text == "Falta 1 victoria")
	assert(page.entries.get_child(arena.progress.pending()[1]).find_child("EntryLevel", true, false).text == "Faltan 3 victorias")
	assert(entry.find_child("EntryPortrait", true, false).self_modulate != Color.WHITE, "bloqueada: solo la silueta")
	assert(page.entries.get_child(0).find_child("EntryPortrait", true, false).self_modulate == Color.WHITE)
	page.show_card(target)
	assert(page.find_child("DeckToggle", true, false) == null and page.find_child("LevelUp", true, false) == null, "ni mazo ni mejora")
	assert(page.find_child("CardLocked", true, false).text.contains("1 victoria"))
	arena.deck.assign(range(8))
	arena.find_child("StartGame", true, false).pressed.emit()
	arena.bot_enabled = true
	arena.time_left = 0.05
	arena.receptors.filter(func(r): return r.team == 1)[0].bound = true
	arena.step(0.2)
	assert(arena.result == "win" and arena.progress.new_card == target)
	assert(arena.result_screen.fact_title() == "Carta nueva: Óxido Nítrico", arena.result_screen.fact_title())
	assert(arena.result_screen.goal_text() == "Ya puedes añadirla a tu mazo")
	arena._open_rematch()
	assert(arena.swap_picker.available == arena.progress.available(), "la revancha ofrece solo las tuyas")
	arena.queue_free()
	await process_frame

	# Un mazo guardado con cartas bloqueadas se limpia; si queda corto, vuelve al inicial.
	_clean()
	for case in [[range(38, 54), range(8)], [range(30, 54), range(30, 40)]]:
		var saved := ConfigFile.new()
		saved.set_value("mazo", "cartas", case[0])
		saved.save(DECK)
		arena = _arena()
		assert(arena.deck == case[1], str(arena.deck))
		arena.queue_free()
		await process_frame
	_clean()
	# la app de pruebas las trae todas; el guardado sigue contando las ganadas de verdad.
	arena = _arena()
	assert(arena.progress.available().size() == 40)
	arena.progress.all_cards = true
	assert(arena.progress.available().size() == Cards.LIST.size() and arena.progress.pending().is_empty())
	arena.collection.show_collection()
	assert(arena.collection.entries.get_child(53).find_child("EntryLevel", true, false).text == "Niv. 1", "sin candado")
	assert(arena.progress.reward("win") > 0 and arena.progress.reward("win") > 0 and arena.progress.new_card == -1, "ganar sigue funcionando")
	assert(arena.progress.unlocked.is_empty(), "al quitar la marca se vuelve al progreso real")
	_clean()
	print("OK: una carta cada 2 victorias, en orden, sin quitar nada a quien ya jugaba")
	quit()
