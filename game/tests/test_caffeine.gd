extends SceneTree

const Cards = preload("res://cards.gd")


func _initialize() -> void:
	check.call_deferred()


func check() -> void:
	var arena = load("res://main.tscn").instantiate()
	arena.bot_enabled = false
	root.add_child(arena)
	var ally = arena.spawn_unit(Vector2(270, 500), 0, Cards.LIST[2])
	var caffeine = arena.spawn_unit(Vector2(180, 500), 0, Cards.LIST[18])
	var adenosine = arena.spawn_unit(Vector2(360, 500), 1, Cards.LIST[47])
	var myelin = arena.spawn_unit(Vector2(170, 500), 0, Cards.LIST[48])
	arena.apply_aura(adenosine)
	assert(ally._slow_t > 0.0)
	arena.apply_aura(caffeine)
	assert(ally._slow_t == 0.0 and ally._haste_t == 0.6)
	var clocks = arena.fx.filter(func(f): return f.kind == "wake_clock")
	assert(clocks.size() == 1 and clocks[0].pos == ally.position)
	arena.apply_aura(caffeine)
	ally.apply_buff("slow", 1.0)
	arena.apply_aura(caffeine)
	arena.apply_aura(adenosine)
	arena.apply_aura(myelin)
	arena.apply_aura(caffeine)
	assert(ally._slow_t == 0.0)
	assert(arena.fx.filter(func(f): return f.kind == "wake_clock").size() == 1)
	print("OK: solo Cafeína despejando la lentitud de Adenosina muestra el reloj")
	quit()
