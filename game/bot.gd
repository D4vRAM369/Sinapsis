# Rival controlado por reglas (fase 3). Juega el bando 1 (arriba) con su propio elixir y mazo.
# Prioridades: 1) defender si hay amenaza en su mitad, 2) atacar por un canal con elixir alto,
# 3) con tu compuerta rota, mandar familias cuyo receptor sigue libre.
# ponytail: reglas fijas; IA con aprendizaje o árbol de comportamiento si las reglas se quedan cortas.
extends RefCounted

const Cards = preload("res://cards.gd")
const TEAM := 1
const THINK_EVERY := 0.6     # s entre decisiones
const REACTION := 0.8        # s que tarda en reaccionar a una amenaza nueva
const ATTACK_AT := 8.5       # elixir a partir del cual ataca sin que le ataquen

var arena: Node2D
var rng := RandomNumberGenerator.new()
var elixir := 5.0
var elixir_rate := -1.0
var hand: Array = []
var queue: Array = []
var _think := 0.0
var _threat_seen := -1.0     # s desde que vio la amenaza actual; -1 = ninguna


func _init(seed_value := -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	var deck := range(Cards.LIST.size())
	for i in range(deck.size() - 1, 0, -1):   # barajar con su propio rng (repetible en tests)
		var j := rng.randi_range(0, i)
		var tmp = deck[i]
		deck[i] = deck[j]
		deck[j] = tmp
	Cards.deal_into(deck, hand, queue)


func step(delta: float) -> void:
	var rate: float = elixir_rate if elixir_rate >= 0.0 else arena.progress.bot_elixir_rate()
	elixir = minf(elixir + arena.elixir_gain(delta) * rate, arena.ELIXIR_MAX)
	var threats := _threats()
	if threats.is_empty():
		_threat_seen = -1.0
	elif _threat_seen < 0.0:
		_threat_seen = 0.0
	else:
		_threat_seen += delta
	_think -= delta
	if _think > 0.0:
		return
	_think = THINK_EVERY
	if not threats.is_empty():
		if _threat_seen >= REACTION:
			_defend(threats)
	elif elixir >= ATTACK_AT:
		_attack()


# Unidades del jugador en la mitad del bot o a punto de cruzar, la más adelantada primero.
func _threats() -> Array:
	var t: Array = arena.units.filter(func(u): return u.team != TEAM and u.hp > 0 and u.position.y < arena.RIVER_Y + 40)
	t.sort_custom(func(a, b): return a.position.y < b.position.y)
	return t


func _defend(threats: Array) -> void:
	var lead: Node2D = threats[0]
	var big := threats.any(func(u): return u.max_hp >= 1200.0)
	var best := -1
	var best_score := -INF
	for slot in 4:
		var c: Dictionary = Cards.LIST[hand[slot]]
		if c.cost > elixir or c.get("buildings_only", false):
			continue
		var score := 0.0
		if threats.size() >= 3 and (c.has("splash") or c.has("chain") or c.get("aura", {}).get("kind", "") == "slow"):
			score += 3.0
		if big and (c.damage / c.hit >= 80.0 or c.get("buff", {}).get("type", "") == "stun"):
			score += 2.0
		if c.range >= 80.0:
			score += 1.0
		score -= c.cost * 0.3
		score += rng.randf() * 0.5
		if score > best_score:
			best_score = score
			best = slot
	if best < 0:
		return
	# entre la amenaza y la defensa propia más cercana, dentro de la zona de invocación
	var home: Node2D = arena.gate_of(TEAM)
	for t in arena.towers:
		if t.team == TEAM and t.hp > 0 and lead.position.distance_to(t.position) < lead.position.distance_to(home.position):
			home = t
	var pos: Vector2 = lead.position + lead.position.direction_to(home.position) * 60.0
	_play(best, _clamp_zone(pos))


func _attack() -> void:
	var player_gate_down: bool = arena.gate_of(1 - TEAM).hp <= 0
	var best := -1
	var best_score := -INF
	for slot in 4:
		var c: Dictionary = Cards.LIST[hand[slot]]
		if c.cost > elixir:
			continue
		var score: float = c.cost * 0.4 + rng.randf()
		if player_gate_down and c.family != "" and _free_receptor(c.family):
			score += 4.0
		if c.hp >= 1300.0:
			score += 1.0   # los tanques abren camino
		if score > best_score:
			best_score = score
			best = slot
	if best < 0:
		return
	# canal con la enzima del jugador más dañada (o al azar si están iguales)
	var lanes: Array = arena.LANES
	var lane: float = lanes[rng.randi_range(0, 1)]
	var weakest := INF
	for t in arena.towers:
		if t.team != TEAM and t.kind == "enzyme" and t.hp > 0 and t.hp < weakest - 1.0:
			weakest = t.hp
			lane = lanes[0] if t.position.x < 360 else lanes[1]
	for t in arena.towers:
		if t.team != TEAM and t.kind == "enzyme" and t.hp <= 0:
			lane = lanes[0] if t.position.x < 360 else lanes[1]
			break   # ganar terreno sirve para avanzar, no seguir atacando desde el río
	var zone: Rect2 = arena.deploy_zone(TEAM, 0 if lane < 360 else 1)
	_play(best, Vector2(lane + rng.randf_range(-20, 20), zone.end.y - 48))


func _free_receptor(fam: String) -> bool:
	for r in arena.receptors:
		if r.team != TEAM and not r.bound and r.family == fam:
			return true
	return false


func _clamp_zone(p: Vector2) -> Vector2:
	var zone: Rect2 = arena.deploy_zone(TEAM, 0 if p.x < 360 else 1)
	return Vector2(clampf(p.x, 20, 700), clampf(p.y, zone.position.y + 2, zone.end.y - 2))


func _play(slot: int, pos: Vector2) -> void:
	var card: Dictionary = Cards.LIST[hand[slot]]
	if card.cost > elixir or not arena.in_deploy_zone(pos, TEAM):
		return
	elixir -= card.cost
	arena.deploy(arena.Progress.scaled(card, arena.bot_level()), pos, TEAM)
	Cards.cycle(hand, queue, slot)
