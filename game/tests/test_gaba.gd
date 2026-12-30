extends SceneTree

const Cards = preload("res://cards.gd")


func _initialize() -> void:
	check.call_deferred()


# Cuánto se consume de la recarga en un paso: el ritmo al que golpea ahora mismo.
func pace(unit: Node2D) -> float:
	unit._cd = 9.0
	unit.step(0.1)
	return (9.0 - unit._cd) / 0.1


func check() -> void:
	var arena = load("res://main.tscn").instantiate()
	arena.bot_enabled = false
	root.add_child(arena)
	var enemy = arena.spawn_unit(Vector2(300, 500), 1, Cards.LIST[2])
	var diazepino = arena.spawn_unit(Vector2(421, 500), 0, Cards.LIST[22])
	arena.spawn_unit(Vector2(290, 500), 1, Cards.LIST[22])
	arena.apply_hit(Cards.LIST[2], 0, enemy, enemy.position, Vector2.ZERO)
	assert(enemy._slow_t == 2.5 and is_equal_approx(pace(enemy), 0.6), "GABA solo: el freno de siempre")
	enemy._slow_t = 2.5
	diazepino.position.x = 420
	arena.spawn_unit(Vector2(400, 500), 0, Cards.LIST[22])
	arena.apply_hit(Cards.LIST[2], 0, enemy, enemy.position, Vector2.ZERO)
	assert(enemy._slow_t == 3.0)
	assert(arena.fx.filter(func(f): return f.kind == "gaba_brake").size() == 1)
	arena.apply_hit(Cards.LIST[2], 0, enemy, enemy.position, Vector2.ZERO)
	assert(enemy._slow_t == 3.0)
	assert(is_equal_approx(pace(enemy), 0.45), "con Diazepino cerca frena más, no solo más tiempo")
	enemy.apply_status("cleanse", 1.0, null)
	enemy.apply_buff("slow", 1.0)
	assert(is_equal_approx(pace(enemy), 0.6), "limpiar el freno quita también el refuerzo")
	enemy._slow_t = 0.0
	arena.apply_hit(Cards.LIST[25], 0, enemy, enemy.position, Vector2.ZERO)
	assert(enemy._slow_t == 1.0)
	print("OK: GABA en aura aliada de Diazepino, alcance inclusivo, sin acumulación ni efecto en Glicina")
	quit()
