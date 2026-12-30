extends SceneTree

const Cards = preload("res://cards.gd")


func _initialize() -> void:
	check.call_deferred()


func check() -> void:
	var arena = load("res://main.tscn").instantiate()
	arena.started = false
	root.add_child(arena)
	var page = arena.collection
	arena.deck.assign([0, 6, 10, 14, 18, 20, 27, 30])
	page.show_collection()
	assert(page.caption.text.contains("1/3") and not page.back.disabled)
	arena.deck.append(2)
	page.show_collection()
	assert(page.caption.text.contains("2/3"))
	arena.deck.append(1)
	page.show_collection()
	assert(not page.caption.text.contains("/3"))
	arena.deck.assign([6, 18, 20, 27, 30, 47, 48, 49])
	page.show_collection()
	assert(page.caption.text.contains("0/3") and not page.back.disabled)
	page.choose_size(0)
	assert(not page.caption.text.contains("/3"))
	for index in Cards.LIST.size():
		if Cards.LIST[index].family.is_empty():
			page.show_card(index)
			var label = page.find_child("CardFamily", true, false)
			assert(label.text.contains("Especialista") == Cards.LIST[index].has("vs_enzyme"))
	# la melatonina actúa en sus propios receptores (MT1 y MT2), no en el de GABA.
	assert(Cards.LIST[7].name == "Melatonina" and Cards.LIST[7].family == "")
	# orexina (OX1, OX2) y BDNF (TrkB) también tienen los suyos. Glicina se queda en GABA: es un freno.
	for want in [[26, "Orexina", ""], [31, "Neurotrofina", ""], [25, "Glicina", "gaba"]]:
		assert(Cards.LIST[want[0]].name == want[1] and Cards.LIST[want[0]].family == want[2], want[1])
	print("OK: cobertura de 0 a 3 familias, mazo completo y especialistas reales")
	quit()
