# Test headless: godot --headless --path game --script tests/test_orphan_shots.gd --quit-after 300
# E-024: un proyectil cuyo objetivo ya se liberó (queue_free entre frames) rompía _step_projectiles
# con un SCRIPT ERROR al pasar el objeto liberado a apply_hit(target: Node2D). El bucle se cortaba
# antes del filtro: ningún proyectil se borraba y los nuevos se quedaban quietos donde nacían.
# Los tests corren muchos step() en un mismo frame, así que queue_free nunca llegaba: aquí se usa free().
extends SceneTree

const Cards = preload("res://cards.gd")
var m


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	m.bot_enabled = false
	root.add_child(m)


func _process(_delta: float) -> bool:
	m.started = true
	var serotonina: Dictionary = Cards.LIST[1]
	var victim = m.spawn_unit(Vector2(360, 500), 1, Cards.LIST[2])
	m.launch_projectile(0, serotonina, victim, Vector2(360, 900))
	m.step(0.05)
	m.units.erase(victim)
	victim.free()   # lo que hace queue_free al acabar el frame en el juego real
	m.launch_projectile(0, serotonina, m.towers[1], Vector2(360, 900))   # otro disparo, detrás
	for i in 60:
		m.step(0.05)
	assert(m.projectiles.is_empty(), "los proyectiles terminan aunque su objetivo ya no exista (%d quedan)" % m.projectiles.size())
	print("OK: un proyectil sin objetivo llega a su último punto y desaparece; los demás siguen")
	quit()
	return true
