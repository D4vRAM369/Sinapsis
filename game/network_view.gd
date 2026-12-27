# El invitado recibe datos visuales, nunca objetivos Node ni recursos por la red.
extends RefCounted

const Cards = preload("res://cards.gd")
const Progress = preload("res://progress.gd")
const Unit = preload("res://unit.gd")
const MISSILE := preload("res://assets/defensas/misil.png")
# shortcut: el vínculo se colorea pero no replica su hilo; añadir su emisor si la lectura visual lo necesita.
const UNIT_FIELDS := ["hp", "max_hp", "state", "_windup", "_strike", "_t", "_flash", "_heal_glow", "_face", "charging", "invisible", "_slow_t", "_stun_t", "_confuse_t", "_shield_t", "_bond_t"]
const TOWER_FIELDS := ["hp", "max_hp", "damage", "_shot_t", "_t", "_hit_t"]

var units: Dictionary = {}
var draw_order: Array = []
var last_sound := 0


func capture(arena: Node) -> Dictionary:
	var towers: Array = []
	towers.resize(arena.towers.size())
	for i in arena.towers.size():
		var tower: Node2D = arena.towers[i]
		var row := _fields(tower, TOWER_FIELDS)
		row._shot_to = Vector2(tower._shot_to.x, -tower._shot_to.y)
		row._aim = -tower._aim
		towers[(i + 3) % 6] = row
	var receptors: Array = []
	receptors.resize(arena.receptors.size())
	for i in arena.receptors.size():
		var receptor: Node2D = arena.receptors[i]
		receptors[(i + 6) % 12] = {"bound": receptor.bound, "bound_color": receptor.bound_color}
	var creatures: Array = []
	for unit in arena.units:
		var row := _fields(unit, UNIT_FIELDS)
		row.id = unit.get_instance_id()
		row.card = _card_index(unit.data.name)
		row.level = unit.data.get("level", 1)
		row.team = 1 - unit.team
		row.pos = _mirror(unit.position, arena.ARENA_H)
		row._aim = Vector2(unit._aim.x, -unit._aim.y)
		creatures.append(row)
	var projectiles: Array = []
	for projectile in arena.projectiles:
		var spec: Dictionary = projectile.data.projectile
		var trail: Array = []
		for point in projectile.trail:
			trail.append(_mirror(point, arena.ARENA_H))
		projectiles.append({"pos": _mirror(projectile.pos, arena.ARENA_H), "from": _mirror(projectile.from, arena.ARENA_H), "trail": trail,
			"size": spec.size, "color": spec.color, "rainbow": spec.get("rainbow", false), "missile": spec.has("sprite"), "t": projectile.t})
	var effects: Array = []
	for effect in arena.fx:
		var row: Dictionary = effect.duplicate()
		row.pos = _mirror(effect.pos, arena.ARENA_H)
		if effect.kind == "signal":
			# El marcador cambia los bandos, pero ambos llenan sus círculos de izquierda a derecha.
			row.to.x += arena.SCORE_OFFSET if effect.to.x < 360 else -arena.SCORE_OFFSET
		else:
			row.to = _mirror(effect.to, arena.ARENA_H)
		effects.append(row)
	return {"time_left": arena.time_left, "in_overtime": arena.in_overtime, "result": _opposite_result(arena.result),
		"hand": arena.lan.guest_hand.duplicate(), "queue": arena.lan.guest_queue.duplicate(), "elixir": arena.lan.guest_elixir, "swap_wait": arena.lan.guest_swap_wait,
		"towers": towers, "receptors": receptors, "units": creatures, "projectiles": projectiles, "fx": effects,
		"events": arena.network_events.duplicate(true)}


func apply(arena: Node, state: Dictionary) -> void:
	# El resultado fiable es terminal aunque llegue después un snapshot de otro canal.
	if arena.result != "" or not _valid_state(arena, state):
		return
	var previous: String = arena.result
	arena.time_left = state.time_left
	arena.in_overtime = state.in_overtime
	arena.result = state.result
	arena.hand.assign(state.hand)
	arena.queue.assign(state.queue)
	arena.elixir = state.elixir
	arena.swap_wait = state.swap_wait
	for i in arena.towers.size():
		var tower: Node2D = arena.towers[i]
		var row: Dictionary = state.towers[i]
		for key in TOWER_FIELDS:
			tower.set(key, row[key])
		tower._shot_to = row._shot_to
		tower._aim = row._aim
		tower.queue_redraw()
	for i in arena.receptors.size():
		arena.receptors[i].bound = state.receptors[i].bound
		arena.receptors[i].bound_color = state.receptors[i].bound_color
		arena.receptors[i].queue_redraw()
	var alive := {}
	var mini_keys: Array = Cards.MINIS.keys()
	for row in state.units:
		if not row is Dictionary or not row.get("id") is int or not row.get("card") is int or not row.get("level") is int:
			continue
		if row.card < -mini_keys.size() or row.card >= Cards.LIST.size() or row.level < 1 or row.level > Progress.MAX_LEVEL:
			continue
		if not row.get("pos") is Vector2 or not row.pos.is_finite() or row.get("team", -1) not in [0, 1]:
			continue
		var unit: Node2D = units.get(row.id)
		if not is_instance_valid(unit):
			var card: Dictionary = Cards.MINIS[mini_keys[-1 - row.card]] if row.card < 0 else Cards.LIST[row.card]
			unit = arena.spawn_unit(row.pos, row.team, Progress.scaled(card, row.level))
			units[row.id] = unit
		unit.set_meta("network_goal", row.pos)
		for key in UNIT_FIELDS:
			unit.set(key, row[key])
		unit._aim = row._aim
		unit.queue_redraw()
		alive[row.id] = true
	for id in units.keys():
		if not alive.has(id):
			var unit: Node2D = units[id]
			arena.units.erase(unit)
			if is_instance_valid(unit):
				unit.queue_free()
			units.erase(id)
	arena.projectiles.clear()
	for row in state.projectiles:
		var spec := {"size": row.size, "color": row.color, "rainbow": row.rainbow}
		if row.missile:
			spec.sprite = MISSILE
		arena.projectiles.append({"data": {"projectile": spec}, "pos": row.pos, "from": row.from, "trail": row.trail, "t": row.t})
	arena.fx.assign(state.fx)
	for event in state.events:
		if event.id > last_sound:
			last_sound = event.id
			if event.event not in ["win", "lose", "draw"]:
				arena.sound.play_event(event.event, side_for_guest(event.variant), event.get("pitch", 1.0))
	if previous == "" and arena.result != "":
		arena.reward = arena.progress.reward(arena.result)
		arena.show_result()
		arena.sound.play_event(arena.result)
	arena.queue_redraw()


func advance(arena: Node, delta: float) -> void:
	for unit in units.values():
		if not is_instance_valid(unit):
			continue
		unit.position = unit.position.lerp(unit.get_meta("network_goal", unit.position), minf(delta * 18.0, 1.0))
		unit._t += delta
		unit._strike = maxf(unit._strike - delta, 0.0)
		unit._flash = maxf(unit._flash - delta, 0.0)
		unit._heal_glow = maxf(unit._heal_glow - delta, 0.0)
		unit.animate(delta)
	var alive: Array = units.values().filter(func(u): return is_instance_valid(u))
	draw_order = Unit.stack(draw_order, alive)
	Unit.spread(alive, delta)
	for tower in arena.towers:
		tower._t += delta
		tower._shot_t = maxf(tower._shot_t - delta, 0.0)
		tower.queue_redraw()
	for effect in arena.fx:
		effect.t += delta
	arena.fx = arena.fx.filter(func(effect): return effect.t < effect.dur)
	for projectile in arena.projectiles:
		projectile.t += delta


static func _fields(source: Object, names: Array) -> Dictionary:
	var out := {}
	for name in names:
		out[name] = source.get(name)
	return out


static func _mirror(point: Vector2, height: float) -> Vector2:
	return Vector2(point.x, height - point.y)


static func _card_index(card_name: String) -> int:
	for i in Cards.LIST.size():
		if Cards.LIST[i].name == card_name:
			return i
	var mini_keys: Array = Cards.MINIS.keys()
	for i in mini_keys.size():
		if Cards.MINIS[mini_keys[i]].name == card_name:
			return -1 - i
	return -1


static func _opposite_result(result: String) -> String:
	return "lose" if result == "win" else ("win" if result == "lose" else result)


static func _valid_state(arena: Node, state: Dictionary) -> bool:
	for key in ["hand", "queue", "towers", "receptors", "units", "projectiles", "fx", "events"]:
		if not state.get(key) is Array:
			return false
	if state.towers.size() != arena.towers.size() or state.receptors.size() != arena.receptors.size() or state.hand.size() != 4 or state.queue.is_empty():
		return false
	for index in state.hand + state.queue:
		if not index is int or index < 0 or index >= Cards.LIST.size():
			return false
	return state.get("time_left") is float and state.get("in_overtime") is bool and state.get("result") in ["", "win", "lose", "draw"] and state.get("elixir") is float and state.get("swap_wait") is float


# El invitado ve la partida desde el otro lado: lo que es bueno para el anfitrión es malo para él.
static func side_for_guest(variant: String) -> String:
	return {"bien": "mal", "mal": "bien"}.get(variant, variant)
