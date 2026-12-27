# Mano garantizada: nunca más de 2 cartas caras en la mano, y si ya hay 2, la siguiente es barata.
# Además, siempre una carta de 3 de elixir o menos y nunca dos de 6 o más.
# Peor caso: el jugador siempre juega la más barata y las caras se acumulan.
extends SceneTree

const Cards = preload("res://cards.gd")


func _heavy(c: int) -> bool:
	return Cards.LIST[c].cost >= Cards.HEAVY_COST


func _check(deck: Array, games: int) -> void:
	var sorted_deck := deck.duplicate()
	sorted_deck.sort()
	# Con una sola barata en el mazo no se puede exigir: recién jugada, está en la cola.
	var few := deck.filter(func(c): return Cards.LIST[c].cost <= 3).size() < 2
	for game in games:
		var hand := []
		var queue := []
		var order := deck.duplicate()
		order.shuffle()
		Cards.deal_into(order, hand, queue)
		for turn in 60:
			var heavies := hand.filter(_heavy).size()
			assert(heavies <= 2, "mazo de %d, partida %d turno %d: %d caras en mano %s" % [deck.size(), game, turn, heavies, hand])
			if heavies == 2:
				assert(not _heavy(queue[0]), "con 2 caras, la siguiente debe ser barata")
			assert(few or hand.any(func(c): return Cards.LIST[c].cost <= 3), "sin salida barata: %s" % [hand])
			assert(hand.filter(func(c): return Cards.LIST[c].cost >= 6).size() <= 1, "dos enormes a la vez: %s" % [hand])
			var slot := 0
			for i in 4:
				if Cards.LIST[hand[i]].cost < Cards.LIST[hand[slot]].cost:
					slot = i
			if turn % 5 == 4:
				slot = randi() % 4   # a veces se juega otra, también cara
			var preview: int = queue[0]
			Cards.cycle(hand, queue, slot)
			assert(hand[slot] == preview, "entra la carta que se veía como siguiente")
			var all := hand + queue
			all.sort()
			assert(all == sorted_deck, "no se pierde ni se duplica ninguna carta")


func _initialize() -> void:
	var every := range(Cards.LIST.size())
	var cheap := every.filter(func(c): return not _heavy(c))
	var heavy := every.filter(_heavy)
	_check(every, 200)
	_check(cheap.slice(0, 3) + heavy.slice(0, 5), 200)   # con 3 baratas ya se puede cumplir siempre
	_check([4, 0, 3, 8, 6, 12, 1, 2], 200)   # mazo de 8 con pocas baratas
	# Un mazo casi todo caro no puede cumplirlo: se juega igual, sin perder cartas ni bloquearse.
	var hand := []
	var queue := []
	Cards.deal_into(heavy.slice(0, 8), hand, queue)
	for turn in 20:
		Cards.cycle(hand, queue, turn % 4)
	assert(hand.size() == 4 and queue.size() == 4, "un mazo de 8 caras sigue rotando")
	print("OK: como mucho 2 cartas caras en mano y siempre una barata, con todas las cartas y con mazos de 8")
	quit()
