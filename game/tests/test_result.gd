# Pantalla de final de partida (R1 · Personaje): victoria, derrota, empate, abandono,
# animación saltable, botones separados, tocar fuera no hace nada, salas y jugar otra vez.
extends SceneTree

const Cards = preload("res://cards.gd")
const SAVE := "user://test_result.cfg"
const DECK := "user://test_result_mazo.cfg"
var m


func _clean() -> void:
	for path in [SAVE, DECK]:
		for ext in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ext))


func _arena() -> Node:
	var a = load("res://main.tscn").instantiate()
	a.started = false
	a.bot_enabled = false
	a.tutorial_enabled = false
	a.progress_path = SAVE
	a.deck_path = DECK
	root.add_child(a)
	return a


# Todo lo visible cabe en la pantalla más baja (16:9).
func check_fits() -> void:
	m.fit_screen(Vector2(720, 1280))
	for i in 3:
		await process_frame
	var screen := Rect2(0, 0, 720, 1280)
	var s = m.result_screen
	for item in [s.play_again_button, s.rematch_button, s.practice_button, s.home_button, s._coins_pill, s._title]:
		assert(screen.encloses(item.get_global_rect()), "cabe en 720×1280: %s %s" % [item.name, item.get_global_rect()])


# Clic real de ratón: Godot emula además el toque, como en el juego.
func click(button: Button) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = root.get_final_transform() * button.get_global_transform_with_canvas() * (button.size / 2)   # a coordenadas de ventana
		event.global_position = event.position
		Input.parse_input_event(event)
		await process_frame
		await process_frame


func _initialize() -> void:
	_clean()
	run.call_deferred()


func run() -> void:
	m = _arena()
	m.set_process(false)
	m.find_child("StartGame", true, false).pressed.emit()
	assert(m.result_screen != null, "debe existir la pantalla de resultado")
	assert(not m.result_screen.visible, "oculta durante la partida")

	# Victoria con carta clave y 2 receptores activados
	var glu: Dictionary = Cards.LIST[3]
	var gaba: Dictionary = Cards.LIST[2]
	m.apply_hit(glu, 0, m.towers[0], m.towers[0].position, m.towers[0].position, 200.0)
	var rec0 = m.receptors.filter(func(r): return r.team == 1)[0]
	var rec1 = m.receptors.filter(func(r): return r.team == 1)[1]
	m.bind(m.spawn_unit(rec0.position, 0, glu), rec0)
	m.bind(m.spawn_unit(rec1.position, 0, gaba), rec1)
	m.bot_enabled = true
	m.time_left = 0.05
	m.step(0.2)
	assert(m.result == "win" and m.result_screen.visible, "abre resultado al ganar")
	assert(m.result_screen.title_text() == "VICTORIA", "título de victoria")
	assert(m.result_screen.sparks_enabled(), "chispas solo en victoria")
	assert(m.result_screen.character_visible(), "muestra mi carta clave")
	assert(m.result_screen.fact_title().contains("Glutamato fue clave"), "cabecera de carta clave: " + m.result_screen.fact_title())
	assert(m.result_screen.fact_body() == glu.fact, "dato de ciencia de la carta")
	assert(m.result_screen.lit_receptors() == 0, "los receptores empiezan apagados antes de animar")
	assert(m.result_screen.play_again_button.visible, "Jugar otra vez visible contra bot")
	assert(m.result_screen.rematch_button.visible, "Cambiar una carta visible contra bot")
	assert(m.result_screen.practice_button.visible, "Practicar visible contra bot")
	assert(m.result_screen.home_button.visible, "Volver al inicio visible")

	# Quien tocaba una carta al acabar no pulsa «Jugar otra vez» sin querer: ese toque solo salta la animación
	await process_frame
	assert(m.result_screen.is_animating(), "arranca animando")
	var presses := [0]
	var again: Button = m.result_screen.play_again_button
	m.result_screen.play_again_requested.disconnect(m.play_again)
	again.pressed.connect(func(): presses[0] += 1)
	await click(again)
	assert(presses[0] == 0 and not m.result_screen.is_animating(), "el primer toque salta la animación, no pulsa el botón")
	await click(again)
	assert(presses[0] == 1, "con la animación acabada, el botón responde")
	m.show_result()

	# Animación de > 1 s: empieza sin completar y un toque la salta sin cerrar nada
	m.result_screen.advance(0.15)
	assert(m.result_screen.anim_time() < 1.0 and m.result_screen.is_animating(), "sigue animando antes de 1 s")
	var skip_tap := InputEventScreenTouch.new()
	skip_tap.pressed = true
	skip_tap.position = Vector2(50, 50)
	m.result_screen._gui_input(skip_tap)
	assert(not m.result_screen.is_animating(), "un toque salta la animación")
	assert(m.result_screen.lit_receptors() == 2, "enciende los 2 receptores activados al terminar")
	assert(m.result_screen.shown_coins() == m.reward, "muestra las monedas finales tras saltar")
	assert(m.result_screen.visible and m.result == "win", "saltar no cierra el resultado")

	# Tocar fuera de los botones no hace nada más
	m._unhandled_input(skip_tap)
	assert(m.result == "win" and m.result_screen.visible, "tocar fuera no cierra el resultado")

	# Botones dentro del área visible en 720×1280
	await check_fits()
	# …también con el dato de ciencia más largo del juego
	var longest: Dictionary = Cards.LIST.reduce(func(a, b): return a if a.fact.length() >= b.fact.length() else b)
	m.impact[0] = {m._impact_key(longest): 1.0}
	m.show_result()
	await check_fits()
	m.queue_free()
	await process_frame

	# Derrota: título rosa, sin chispas y carta rival que me frenó
	m = _arena()
	m.set_process(false)
	m.find_child("StartGame", true, false).pressed.emit()
	m.apply_hit(gaba, 1, m.towers[3], m.towers[3].position, m.towers[3].position, 300.0)
	var own_rec = m.receptors.filter(func(r): return r.team == 0)[0]
	m.bind(m.spawn_unit(own_rec.position, 1, gaba), own_rec)
	m.bot_enabled = true
	m.time_left = 0.05
	m.step(0.2)
	assert(m.result == "lose" and m.result_screen.title_text() == "DERROTA")
	assert(not m.result_screen.sparks_enabled(), "sin chispas en derrota")
	assert(m.result_screen.character_visible(), "muestra la carta rival que frenó")
	assert(m.result_screen.fact_title().contains("GABA te frenó"), "texto de derrota: " + m.result_screen.fact_title())
	assert(m.result_screen.fact_body() == gaba.fact)
	# Cada carta del juego tiene su derrota: su personaje, su nombre y su dato, y todo cabe
	for card in Cards.LIST:
		m.impact[1] = {m._impact_key(card): 1.0}
		m.show_result()
		assert(m.result_screen.character_visible(), "sin personaje: " + card.name)
		assert(m.result_screen.fact_title() == card.name + " te frenó", card.name + " / " + m.result_screen.fact_title())
		assert(m.result_screen.fact_body() == card.fact, card.name)
		await check_fits()
	TranslationServer.set_locale("en")   # y también en inglés
	for card in Cards.LIST:
		m.impact[1] = {m._impact_key(card): 1.0}
		m.show_result()
		assert(m.result_screen.fact_title() == m.tr(card.name) + " stopped you", m.result_screen.fact_title())
		await check_fits()
	TranslationServer.set_locale("es")
	m.queue_free()
	await process_frame

	# Empate: mismo diseño sin personaje ni chispas ni dato de carta
	m = _arena()
	m.set_process(false)
	m.find_child("StartGame", true, false).pressed.emit()
	m.in_overtime = true
	m.bot_enabled = true
	m.time_left = 0.05
	m.step(0.2)
	assert(m.result == "draw" and m.result_screen.title_text() == "EMPATE")
	assert(not m.result_screen.sparks_enabled(), "sin chispas en empate")
	assert(not m.result_screen.character_visible(), "sin personaje en empate")
	assert(not m.result_screen.fact_visible(), "sin tarjeta de carta en empate")
	m.queue_free()
	await process_frame

	# Abandono: derrota sin monedas ni personaje
	m = _arena()
	m.set_process(false)
	m.find_child("StartGame", true, false).pressed.emit()
	var coins_before: int = m.progress.coins
	m.pause_button.pressed.emit()
	m.pause_menu.find_child("PauseLeave", true, false).pressed.emit()
	m.pause_menu.find_child("LeaveConfirm", true, false).pressed.emit()
	assert(m.result == "lose" and m.abandoned and m.reward == 0)
	assert(m.progress.coins == coins_before, "abandonar no da monedas")
	assert(m.result_screen.title_text() == "DERROTA")
	assert(not m.result_screen.sparks_enabled())
	assert(not m.result_screen.character_visible(), "sin personaje al abandonar")
	assert(not m.result_screen.fact_visible(), "sin tarjeta de carta al abandonar")
	assert(m.result_screen.coins_text().contains("sin monedas"), "avisa que no hay monedas: " + m.result_screen.coins_text())
	m.progress.coins = 99999
	m.show_result()
	await check_fits()
	m.queue_free()
	await process_frame

	# Salas: solo Volver al inicio y el anfitrión no cierra antes de result_delivered
	m = _arena()
	m.set_process(false)
	m.lan.role = "host"
	m.lan.active_match = true
	m.lan.result_delivered = false
	m.start_lan_match()
	m.time_left = 0.05
	m.receptors[0].bound = true
	m.step(0.2)
	assert(m.result == "win" and m.result_screen.visible)
	assert(not m.result_screen.play_again_button.visible, "sin Jugar otra vez en sala")
	assert(not m.result_screen.rematch_button.visible, "sin Cambiar una carta en sala")
	assert(not m.result_screen.practice_button.visible, "sin Practicar en sala")
	assert(m.result_screen.home_button.visible, "solo Volver al inicio en sala")
	m.result_screen.home_button.pressed.emit()
	assert(m.lan.role == "host" and m.lan.active_match, "el anfitrión no cierra la sala sin confirmación")
	m.lan.role = ""
	m.lan.active_match = false
	m.queue_free()
	await process_frame

	# «Jugar otra vez» inicia otra partida directamente contra el bot
	m = _arena()
	m.set_process(false)
	current_scene = m
	m.find_child("StartGame", true, false).pressed.emit()
	m.time_left = 0.05
	m.receptors[0].bound = true
	m.step(0.2)
	var coins_after_win: int = m.progress.coins
	m.deck[0] = 20   # como tras «Cambiar una carta»: aún sin guardar
	var played: Array = m.deck.duplicate()
	m.result_screen.play_again_button.pressed.emit()
	await scene_changed
	var next = current_scene
	next.set_process(false)
	assert(next.started and next.result == "" and next.reward == 0, "empieza otra partida directa")
	assert(next.bot_enabled and not next.result_screen.visible, "contra el bot y con resultado oculto")
	assert(next.progress.coins == coins_after_win, "conserva las monedas")
	assert(next.deck == played, "repite con el mismo mazo")

	_clean()
	print("OK: pantalla de resultado R1, animación saltable, botones, abandono, salas y jugar otra vez")
	quit()
