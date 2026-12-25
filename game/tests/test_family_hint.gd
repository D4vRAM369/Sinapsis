extends SceneTree

var arena

func _initialize() -> void:
	arena = load("res://main.tscn").instantiate()
	arena.bot_enabled = false
	root.add_child(arena)

func highlighted() -> Array:
	return arena.receptors.filter(func(r): return r.family_hint)

func _process(_delta: float) -> bool:
	arena.started = true
	arena.hand.assign([0, 1, 2, 6])
	arena.selected = 0
	arena._process(0.0)
	var matching := highlighted()
	assert(matching.size() == 1 and matching[0].family == "dopamina" and matching[0].team == 1)
	matching[0].bound = true
	arena._process(0.0)
	assert(highlighted().is_empty())
	arena.selected = 1
	arena.lan.role = "client"
	arena._process(0.0)
	assert(highlighted().size() == 1 and highlighted()[0].family == "serotonina")
	arena.selected = 3  # Serpiente carece de familia.
	arena._process(0.0)
	assert(highlighted().is_empty())
	arena.selected = -1
	arena._process(0.0)
	assert(highlighted().is_empty())
	arena.selected = 1
	arena.result = "draw"
	arena._process(0.0)
	assert(highlighted().is_empty())
	print("OK: el pulso sigue a la carta local, solo sobre el receptor rival libre compatible")
	quit()
	return true
