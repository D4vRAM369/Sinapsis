# Replica visual del invitado: orientación, estado estable y resultado terminal.
extends SceneTree
const Cards = preload("res://cards.gd")
const View = preload("res://network_view.gd")
class Guest extends RefCounted:
	var guest_hand := [0, 1, 2, 3]
	var guest_queue := [4, 5, 6, 7]
	var guest_elixir := 3.5
	var guest_swap_wait := 4.0
class Arena extends Node2D:
	const ARENA_H := 1080.0
	var time_left := 80.0
	var in_overtime := true
	var result := ""
	var hand := []
	var queue := []
	var elixir := 0.0
	var swap_wait := 0.0
	var towers := []
	var receptors := []
	var units := []
	var projectiles := []
	var fx := []
	var network_events := [{"id":1,"event":"attack","variant":"dopamina"}]
	var lan = Guest.new()
	var progress = preload("res://progress.gd").new()
	var sound = preload("res://sound_bank.gd").new()
	var reward := 0
	var results_shown := 0
	func show_result() -> void:
		results_shown += 1
	func _ready() -> void:
		add_child(sound)
		for i in 6:
			var tower = preload("res://tower.gd").new()
			tower.team = 1 if i < 3 else 0
			tower.label = "MAO"
			add_child(tower)
			towers.append(tower)
		for i in 12:
			var receptor = preload("res://receptor.gd").new()
			receptor.team = 1 if i < 6 else 0
			receptor.family = "dopamina"
			add_child(receptor)
			receptors.append(receptor)
	func spawn_unit(pos: Vector2, team: int, card: Dictionary):
		var unit = preload("res://unit.gd").new()
		unit.setup(card)
		unit.position = pos
		unit.team = team
		unit.arena = self
		add_child(unit)
		units.append(unit)
		return unit
func _initialize() -> void:
	call_deferred("check")
func check() -> void:
	var host = Arena.new()
	var client = Arena.new()
	root.add_child(host)
	root.add_child(client)
	var a = host.spawn_unit(Vector2(150, 200), 1, Cards.LIST[0])
	a.hp = 70.0
	a._aim = Vector2(0.6, 0.8)
	var mini = host.spawn_unit(Vector2(90, 950), 0, Cards.MINIS.psilocina_mini)
	host.towers[0].hp = 123.0
	host.receptors[0].bound = true
	host.projectiles = [{"data":{"projectile":{"size":5.0,"color":Color.RED,"sprite":preload("res://assets/defensas/misil.png")}},"pos":Vector2(120,300),"from":Vector2(140,200),"trail":[Vector2(120,280)],"t":0.2}]
	host.fx = [{"kind":"spark","pos":Vector2(10,20),"to":Vector2(30,40),"col":Color.BLUE,"r":12.0,"t":0.1,"dur":0.3}]
	var view = View.new()
	var state = view.capture(host)
	assert(state.units[0].team == 0 and state.units[0].pos == Vector2(150,880))
	assert(state.units[0]._aim == Vector2(0.6,-0.8))
	assert(state.units[1].card == -1 and state.units[1].team == 1)
	assert(state.towers[3].hp == 123.0 and state.receptors[6].bound)
	assert(state.projectiles[0].pos == Vector2(120,780))
	assert(state.fx[0].to == Vector2(30,1040))
	var arena = load("res://main.tscn").instantiate()
	arena.bot_enabled = false
	arena.started = false   # la réplica recibe proyectiles visuales sin objetivo de simulación
	root.add_child(arena)
	var guest_view := View.new()
	guest_view.apply(arena, state)
	assert(arena.receptors[6].bound and not arena.receptors[0].bound)
	assert(arena.score_slots(0) == [false, false, false] and arena.score_slots(1) == [true, false, false])
	host.receptors[6].bound = true
	host.receptors[7].bound = true
	guest_view.apply(arena, view.capture(host))
	assert(arena.score_slots(0) == [true, true, false] and arena.score_slots(1) == [true, false, false])
	var decoded = bytes_to_var(var_to_bytes(state))
	view.apply(client, decoded)
	assert(client.units.size() == 2 and client.hand == host.lan.guest_hand)
	assert(client.swap_wait == 4.0 and client.elixir == 3.5 and client.time_left == 80.0 and client.in_overtime)
	assert(client.towers[3].hp == 123.0 and client.receptors[6].bound)
	assert(client.projectiles[0].data.projectile.sprite is Texture2D)
	assert(view.last_sound == 1)
	var first = client.units[0]
	view.apply(client, state)
	assert(client.units[0] == first and client.units.size() == 2)
	state.units[0].pos = Vector2(200,800)
	view.apply(client,state)
	view.advance(client, 0.02)
	assert(first.position.x > 150 and first.position.x < 200)
	host.units.erase(mini)
	mini.queue_free()
	view.apply(client,view.capture(host))
	assert(client.units.size() == 1)
	var invalid = state.duplicate(true)
	invalid.hand = [999, 1, 2, 3]
	view.apply(client, invalid)
	assert(client.units.size() == 1 and client.result == "", "rechaza una mano inválida")
	host.result = "win"
	view.apply(client,view.capture(host))
	assert(client.result == "lose" and client.progress.coins == 10 and client.reward == 10)
	view.apply(client,view.capture(host))
	assert(client.progress.coins == 10)
	var late = state.duplicate(true)
	late.result = ""
	view.apply(client, late)
	assert(client.result == "lose" and client.progress.coins == 10, "un snapshot tardío no reabre la partida")
	view.apply(client, view.capture(host))
	assert(client.result == "lose" and client.progress.coins == 10, "repetir el resultado no duplica monedas")
	assert(client.results_shown == 1, "el invitado ve el resultado una sola vez")
	print("OK: network_view reflejo, serialización sin recursos, unidades estables, interpolación, eliminación y recompensa única")
	quit()
