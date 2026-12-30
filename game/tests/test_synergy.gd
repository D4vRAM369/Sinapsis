extends SceneTree

const Cards = preload("res://cards.gd")
const Progress = preload("res://progress.gd")
const SAVE := "user://test_nmda_intro.cfg"
var arena
var enemies := []


func _initialize() -> void:
	run.call_deferred()


func setup_fight() -> void:
	if arena:
		arena.free()
	arena = load("res://main.tscn").instantiate()
	arena.bot_enabled = false
	root.add_child(arena)
	enemies.clear()
	for x in [220, 260, 310, 420]:
		enemies.append(arena.spawn_unit(Vector2(x, 500), 1, Cards.LIST[2]))


func hit(index: int, enemy := 0) -> void:
	var target = enemies[enemy]
	arena.apply_hit(Cards.LIST[index], 0, target, target.position, Vector2.ZERO)


func run() -> void:
	for partner in [25, 35]:
		for pair in [[3, partner], [partner, 3]]:
			setup_fight()
			var expected: float = enemies[2].hp - Cards.LIST[3].damage
			if partner == 35:
				expected -= Cards.LIST[35].damage
			hit(pair[0])
			hit(pair[1])
			assert(enemies[2].hp == expected and enemies[2]._stun_t == 0.5)
			assert(enemies[3].hp == enemies[3].max_hp)
			hit(25, 1)
			assert(enemies[2].hp == expected, "un único salto por rayo")
			assert(arena.fx.filter(func(f): return f.kind == "nmda").size() == 1)
	setup_fight()
	hit(3)
	arena.step(2.1)
	hit(25)
	assert(enemies[2]._stun_t == 0)
	setup_fight()
	hit(25)
	hit(35)
	assert(enemies[2]._stun_t == 0)
	setup_fight()
	hit(3)
	enemies[2].invisible = true
	hit(25)
	assert(enemies[2].hp == enemies[2].max_hp and enemies[3].hp == enemies[3].max_hp)
	setup_fight()
	hit(3)
	arena.nmda.advance(1.0)
	arena.nmda.advance(1.0)
	hit(25, 1)
	assert(enemies[2].hp == enemies[2].max_hp - Cards.LIST[3].damage)
	var network: Dictionary = arena.network_view.capture(arena)
	var flash: Dictionary = network.fx.filter(func(f): return f.kind == "nmda")[0]
	assert(flash.pos == Vector2(260, 580) and flash.to == Vector2(310, 580))
	setup_fight()
	hit(3)
	arena.nmda.advance(1.1)
	arena.nmda.advance(1.1)
	assert(arena.nmda.marks.is_empty())
	hit(3)
	enemies[0].free()
	arena.nmda.advance(0.1)
	assert(arena.nmda.marks.size() == 1)
	arena.free()
	var progress := Progress.new()
	progress.path = SAVE
	progress.tour_done = true
	progress.save()
	var loaded := Progress.new()
	loaded.path = SAVE
	loaded.load_file()
	assert(loaded.tour_done and not loaded.tutorial_done)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))
	print("OK: sinergia NMDA en combate y recorrido independiente del tutorial de partida")
	quit()
