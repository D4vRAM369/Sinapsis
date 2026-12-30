# Escena de prueba en bucle. Las posiciones y los impactos están coreografiados.
extends SceneTree

const Arena = preload("res://main.gd")
const Fx = preload("res://nmda_fx.gd")
const TARGET := Vector2(350, 520)
const SECOND := Vector2(223, 498)
const THIRD := Vector2(484, 498)
const GLU := Vector2(297, 629)
const SER := Vector2(448, 650)
var arena := Arena.new()
var mark := Fx.new()
var clock := 0.0


func _initialize() -> void:
	seed(42)
	_setup.call_deferred()


func _setup() -> void:
	arena.ephemeral = true
	arena.started = true
	arena.tutorial_enabled = false
	arena.deck_path = ""
	arena.progress_path = ""
	arena.bot_enabled = false
	root.add_child(arena)
	arena.set_process(false)
	arena.set_process_unhandled_input(false)
	TranslationServer.set_locale("es")
	arena.hand.assign([3, 35, 25, 2])
	arena.queue.assign([0, 1, 4, 5])
	for pair in [[TARGET, 2], [SECOND, 12], [THIRD, 5], [GLU, 3], [SER, 35]]:
		arena.spawn_unit(pair[0] + Vector2.DOWN * 20, int(pair[0].y < 600), arena.Cards.LIST[pair[1]])
	mark.position = TARGET
	mark.third = THIRD - TARGET
	mark.z_index = 4001
	arena.add_child(mark)


func _process(delta: float) -> bool:
	var previous := clock
	clock += delta
	for unit in arena.units:
		unit._t += delta  # La arena está en pausa. Completar la caída y la respiración.
		unit.animate(delta)
	for effect in arena.fx:
		effect.t += delta
	arena.fx = arena.fx.filter(func(f): return f.t < f.dur)
	mark.advance(delta)
	if previous < 0.55 and clock >= 0.55:
		arena.add_fx("bolt", GLU, TARGET, Fx.ORANGE, 0, 0.32)
		arena.add_fx("bolt", TARGET, SECOND, Fx.ORANGE, 0, 0.32)
		mark.hit("Glutamato")
	if previous < 1.65 and clock >= 1.65:
		arena.add_fx("bolt", SER, TARGET, Fx.GOLD, 0, 0.32)
		mark.hit("D-Serina")
	if clock >= 3.6:
		clock = 0.0
		mark.reset()
	return false
