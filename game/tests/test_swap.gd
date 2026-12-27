# Cambiar una carta de la mano: gratis, una vez cada 10 s de partida, con el botón de la propia carta.
extends SceneTree

const Cards = preload("res://cards.gd")
var arena


func _initialize() -> void:
	arena = load("res://main.tscn").instantiate()
	arena.bot_enabled = false
	root.add_child(arena)


func tap(at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = true
	event.position = at + arena.screen_off
	arena._unhandled_input(event)


func _process(_delta: float) -> bool:
	arena.started = true
	var next_slot: Vector2 = arena.next_rect().get_center()
	var card_slot := func(i: int): return Vector2(arena.HAND_X + i * arena.CARD_STEP + 60, arena.CARD_Y + 50)
	# El atasco de la partida grabada: la de 8 ocupa un hueco y tapa a las demás enormes.
	var huge := range(Cards.LIST.size()).filter(func(c): return Cards.LIST[c].cost >= Cards.HUGE_COST)
	var mnemosine: int = huge.filter(func(c): return Cards.LIST[c].cost == 8)[0]
	arena.hand.assign([mnemosine, 0, 3, 1])
	arena.queue.assign(range(Cards.LIST.size()).filter(func(c): return c not in arena.hand))
	arena.elixir = 1.0
	var before: Array = arena.hand + arena.queue
	before.sort()

	tap(next_slot)
	assert(arena.hand[0] == mnemosine and arena.swap_wait == 0.0, "sin carta elegida, la casilla no hace nada")

	var preview: int = arena.queue[0]
	var button: Vector2 = arena.swap_rect(0).get_center()
	assert(arena.swap_rect(0).size.x >= 130 and arena.swap_rect(0).size.y >= 50, "zona cómoda para el dedo")
	tap(button)
	assert(arena.selected == 0, "el primer toque, también abajo, elige")
	tap(button)
	assert(arena.selected == 0 and arena.hand[0] == mnemosine, "un doble toque sin querer no la cambia")
	arena._anim_t += 0.5
	tap(card_slot.call(0) - Vector2(0, 35))
	assert(arena.selected == -1 and arena.hand[0] == mnemosine, "tocar arriba la suelta, como siempre")
	tap(button)
	arena._anim_t += 0.5
	tap(button)
	assert(arena.hand[0] == preview, "entra la carta que se veía como siguiente")
	assert(arena.queue.back() == mnemosine, "la devuelta va al fondo")
	assert(arena.elixir == 1.0 and arena.units.is_empty(), "es gratis y no invoca nada")
	assert(arena.selected == -1 and arena.swap_wait == arena.SWAP_TIME and arena.SWAP_TIME == 10.0)
	var after: Array = arena.hand + arena.queue
	after.sort()
	assert(after == before, "no se pierde ni se duplica ninguna carta")

	var hand: Array = arena.hand.duplicate()
	for i in 98:
		arena.step(0.1)
	tap(card_slot.call(1))
	arena._anim_t += 0.5
	tap(arena.swap_rect(1).get_center())
	assert(arena.hand == hand and arena.selected == 1, "antes de 10 s no cambia y la carta sigue elegida")
	for i in 3:
		arena.step(0.1)
	tap(next_slot)   # la casilla de la siguiente también vale
	assert(arena.hand != hand, "a los 10 s se puede otra vez")

	# Cambiando siempre se respeta la mano garantizada.
	for i in 400:
		arena.swap_wait = 0.0
		assert(arena.swap_card(i * 7 % 4))
		assert(arena.hand.any(func(c): return Cards.LIST[c].cost <= Cards.CHEAP_COST))
		assert(arena.hand.filter(func(c): return Cards.LIST[c].cost >= Cards.HUGE_COST).size() <= 1)

	# Hueco imposible, partida acabada, pausa y primeros pasos del tutorial: nada.
	arena.swap_wait = 0.0
	hand = arena.hand.duplicate()
	assert(not arena.swap_card(-1) and not arena.swap_card(4))
	arena.tutorial = 1
	assert(not arena.swap_card(0), "la primera carta guiada se juega, no se cambia")
	arena.tutorial = -1
	arena.result = "draw"
	assert(not arena.swap_card(0))
	arena.result = ""
	arena.swap_wait = 5.0
	arena.open_pause()
	arena.step(1.0)
	assert(arena.swap_wait == 5.0 and arena.hand == hand, "la pausa también para la espera")
	print("OK: cambiar una carta es gratis, cada 10 s, sin perder cartas ni romper la mano garantizada")
	quit()
	return true
