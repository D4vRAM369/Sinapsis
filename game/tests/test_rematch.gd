extends SceneTree

var arena

func _initialize() -> void:
	arena = load("res://main.tscn").instantiate()
	root.add_child(arena)
	current_scene = arena
	run.call_deferred()

func run() -> void:
	arena.set_process(false)
	arena.progress.matches = arena.Progress.BOT_EASY_MATCHES - 1
	arena.progress.levels[0] = 1
	for id in range(1, 8):
		arena.progress.levels[id] = 2
	arena.progress.levels[8] = 5
	arena.step(0.01)
	var opening: Array = (arena.bot.hand + arena.bot.queue).duplicate()
	arena.time_left = 0.1
	arena.receptors[0].bound = true
	arena.step(0.2)
	assert(arena.result == "win")
	var coins: int = arena.progress.coins
	var matches: int = arena.progress.matches
	var level: int = arena.bot_level()
	var old_deck: Array = arena.deck.duplicate()
	arena.result_rematch.pressed.emit()
	var picker = arena.swap_picker
	picker.outgoing.select(0)
	picker.outgoing.item_selected.emit(0)
	picker.incoming.select(0)
	picker.incoming.item_selected.emit(0)
	picker.back.pressed.emit()
	assert(arena.swap_picker == null and arena.deck == old_deck and arena.result == "win")
	arena.result_rematch.pressed.emit()
	picker = arena.swap_picker
	assert(picker.play.disabled)
	picker.outgoing.select(0)
	picker.outgoing.item_selected.emit(0)
	picker.incoming.select(0)
	picker.incoming.item_selected.emit(0)
	picker.play.pressed.emit()
	await scene_changed
	var next = current_scene
	next.set_process(false)
	next.step(0.01)
	assert(next.started and next.result == "" and next.reward == 0)
	assert(next.bot.hand + next.bot.queue == opening and next.bot_level() == level)
	assert(is_equal_approx(next.bot.elixir_rate, next.Progress.BOT_EASY_ELIXIR))
	assert(next.progress.coins == coins and next.progress.matches == matches)
	old_deck[0] = 8
	assert(next.deck == old_deck and next.hand.size() == 4)
	assert(next.crowns(0) == 0 and not next.result_rematch.visible)
	next.deck.assign(range(next.Cards.LIST.size()))
	next.time_left = 0.1
	next.receptors[0].bound = true
	next.step(0.2)
	next.result_rematch.pressed.emit()
	assert(not next.swap_picker.play.disabled and not next.swap_picker.incoming.visible)
	next.swap_picker.back.pressed.emit()
	next.start_lan_match()
	assert(not next.result_rematch.visible)
	print("OK: revancha cambia una carta, conserva el rival y la dificultad y admite el mazo completo")
	quit()
