# Mano garantizada (D-040): nunca 4 cartas caras en la mano, y si ya hay 3, la siguiente es barata.
# Peor caso: mazo con las 40 cartas y el jugador siempre juega la más barata (las caras se acumulan).
extends SceneTree

const Cards = preload("res://cards.gd")


func _heavy(c: int) -> bool:
	return Cards.LIST[c].cost >= Cards.HEAVY_COST


func _initialize() -> void:
	var deck := range(Cards.LIST.size())
	for game in 200:
		var hand := []
		var queue := []
		var order := deck.duplicate()
		order.shuffle()
		Cards.deal_into(order, hand, queue)
		for turn in 60:
			assert(not hand.all(_heavy), "partida %d turno %d: 4 caras en mano %s" % [game, turn, hand])
			if hand.filter(_heavy).size() >= 3:
				assert(not _heavy(queue[0]), "con 3 caras, la siguiente debe ser barata")
			var cheapest := 0
			for i in 4:
				if Cards.LIST[hand[i]].cost < Cards.LIST[hand[cheapest]].cost:
					cheapest = i
			Cards.cycle(hand, queue, cheapest)
			var all := hand + queue
			all.sort()
			assert(all == deck, "no se pierde ni se duplica ninguna carta")
	print("OK: mano garantizada en 200 partidas x 60 jugadas")
	quit()
