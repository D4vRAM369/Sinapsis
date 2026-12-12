# Test headless: godot --headless --path game --script tests/test_combat.gd --quit-after 120
# Una unidad cruza por el puente, no pisa el agua y destruye la torre enemiga izquierda.
extends SceneTree

var main


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.bot_enabled = false
	root.add_child(main)


# Se corre en el primer frame: aquí _ready ya creó las torres.
func _process(_delta: float) -> bool:
	var u = main.spawn_unit(Vector2(120, 900))
	var tower = main.towers[0]
	var dt := 0.05
	for i in int(45.0 / dt):
		u.step(dt)
		var in_water: bool = absf(u.position.y - main.RIVER_Y) < main.RIVER_H / 2
		if in_water and absf(u.position.x - 180.0) > 35.0:
			return _fail("la unidad pisó el agua fuera del puente en %s" % u.position)
	if tower.hp > 0:
		return _fail("la torre sigue con %s de vida" % tower.hp)
	print("OK: torre destruida, unidad en %s, estado %s" % [u.position, u.state])
	quit(0)
	return true


func _fail(msg: String) -> bool:
	printerr("FALLO: " + msg)
	quit(1)
	return true
