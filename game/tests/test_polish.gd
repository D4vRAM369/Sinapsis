# Test headless: godot --headless --path game --script tests/test_polish.gd --quit-after 300
# Pulido: ficha viva (rebote y voz), vibración al jugar y al caer torres, y pantalla
# alargada sin franjas negras (campo centrado, menús a pantalla completa, toques bien situados).
extends SceneTree

const Cards = preload("res://cards.gd")
var arena: Node
var heard: Array = []


func _initialize() -> void:
	arena = load("res://main.tscn").instantiate()
	arena.started = false
	arena.bot_enabled = false
	root.add_child(arena)


func _process(_delta: float) -> bool:
	arena.sound.event_requested.connect(func(e, v, _p): heard.append([e, v]))

	# 1 · Ficha viva: al abrir una carta suena su voz y el retrato rebota
	arena.find_child("CollectionOpen", true, false).pressed.emit()
	arena.collection.entries.get_child(0).pressed.emit()
	assert(heard.has(["voice", "dopamina"]), "la ficha suena con la voz de la carta")
	var portrait: Control = arena.collection.find_child("CardPortrait", true, false)
	assert(portrait != null and portrait.scale != Vector2.ONE, "el retrato empieza su rebote")

	# 2 · Vibración: al soltar tu carta y al caer torres (más larga si es tuya)
	arena.started = true
	arena.elixir = 10.0
	assert(arena.play_card(0, Vector2(180, 900)))
	assert(arena.last_vibration == arena.BUZZ_PLAY, "toque corto al soltar carta")
	arena.towers[0].take_damage(99999)
	var rival_fall: int = arena.last_vibration
	arena.towers[3].take_damage(99999)
	assert(rival_fall > 0 and arena.last_vibration > rival_fall, "caída propia vibra más que la rival")

	# 3 · Pantalla alargada (p. ej. Pixel 9a): campo centrado y sin franjas
	arena.fit_screen(Vector2(720, 1600))
	assert(arena.screen_off == Vector2(0, 160), "campo centrado en vertical")
	assert(arena.get_viewport().canvas_transform.origin == Vector2(0, 160))
	assert(arena.start_panel.position == Vector2(0, -160) and arena.start_panel.size == Vector2(720, 1600), "menú a pantalla completa")
	var touch := InputEventScreenTouch.new()
	touch.position = Vector2(360, 160 + 900)
	assert(arena.make_input_local(touch).position.is_equal_approx(Vector2(360, 900)), "el toque cae donde se ve")
	# la mano crece en la franja libre de los móviles alargados y nunca se sale.
	for tall in [1280, 1310, 1440, 1616, 1800]:
		arena.fit_screen(Vector2(720, tall))
		assert(arena.CARD_Y + arena.card_size().y <= 1280 + arena.screen_off.y, "la mano cabe a %d de alto" % tall)
	assert(arena.card_size().y >= 160, "en un móvil alargado las cartas son grandes")
	arena.fit_screen(Vector2(720, 1280))
	assert(arena.card_size() == Vector2(140, 104), "en la pantalla base la mano no cambia")
	assert(arena.screen_off == Vector2.ZERO)
	print("OK: ficha con voz y rebote, vibración al jugar y al caer torres, pantalla alargada centrada")
	quit()
	return true
