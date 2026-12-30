# Unidad: elige objetivo (unidad enemiga cercana o torre), cruza por el puente, prepara el golpe
# (load) y lo suelta. Qué hace el golpe lo decide la carta (cards.gd) y lo resuelve arena.unit_attack().
# La mueve arena.step(), no _process.
extends Node2D

const SPRITE_SCALE := 0.5    # sprites guardados al 60 % de la alineación; en juego, la mitad.
                             # En un móvil de 1080 px eso es 0,75 del archivo: nunca se estira.
const SIGHT := 220.0         # px a los que ve unidades enemigas
const FALL := 0.3            # s de caída al ser invocada
const LAND := 0.25           # s de aplastamiento al aterrizar
const REST := 1.0           # s despierto asegurados entre un sueño y el siguiente
const SPREAD_MAX := 55.0     # px que se puede apartar el dibujo de su posición real: medio cuerpo
const SPREAD_SPEED := 110.0  # px/s a los que se aparta y vuelve
const SPREAD_WIDTH := 0.9    # parte del ancho del dibujo que debe quedar a la vista entre dos vecinas

const TEAM := [Color("2f9bff"), Color("ff3b4e")]   # azul tú, rojo rival: lo usa todo lo que indica bando
const OUTLINE := 3.0         # px de contorno alrededor del dibujo

static var _outline_mat: ShaderMaterial   # una para todas: así Godot las dibuja agrupadas

var team := 0
var arena: Node2D
var data: Dictionary = {}
var letter := "D"
var color := Color("fee440")
var max_hp := 220.0
var hp := 220.0
var speed := 70.0
var damage := 60.0
var attack_cooldown := 1.0
var attack_range := 8.0
var radius := 16.0
var style := "whip"
var load_time := 0.3
var buildings_only := false
var sprite: Texture2D
var sprite_scale := 1.0
var state := "walk"          # walk | attack | idle | stunned
var target_ref: Node2D       # objetivo actual (lo leen los tests)
var invisible := false
var bound := false           # entró en un receptor
var charging := false

var _cd := 0.0
var _windup := -1.0          # -1 = no preparando; si no, segundos preparando el golpe
var _strike := 0.0           # s que quedan de la pose de golpe
var _aim := Vector2.RIGHT    # dirección al objetivo al empezar a preparar
var _t := 0.0
var _flash := 0.0
var _heal_glow := 0.0
var _face := 1.0
const SLOWED := 0.6     # ritmo de quien va frenado, al andar y al golpear
const BRAKED := 0.45    # con el freno reforzado
const HURRIED := 1.35   # con prisa
var _slow_t := 0.0
var brake_t := 0.0           # freno reforzado: GABA junto a Diazepino
var adenosine_t := 0.0   # qué parte de la lentitud puede señalar el reloj de Cafeína
var _stun_t := 0.0
var roxy_guard_t := 0.0  # s que le queda de protección de Naloxono contra Roxy
var _rest_t := 0.0           # hasta que llegue a 0 no se le puede dormir
var _confuse_t := 0.0
var _shield_t := 0.0
var _bond_t := 0.0
var _bond_src: Node2D
var _bond_regen := 0.0
var _haste_t := 0.0          # prisa de Cafeína: se mueve más rápido
var _command_t := 0.0        # orden de Acetilcolina: golpea más rápido
var gas_t := 0.0             # gas de Óxido Nítrico: golpea más rápido; no se suma a la orden
var _aura_cd := 0.0
var _run_dist := 0.0
var _since_attack := 999.0
var _blinked := false
# Solo para el dibujo, los calcula animate(). El combate no los lee.
var _walk := 0.0             # 0 quieto → 1 andando
var _prep := 0.0             # preparación del golpe, 0 → 1
var _side := 1.0             # hacia dónde se le ve mirar
var _turn_t := 0.0
var _hit_glow := 0.0         # destello de golpe visible
var _hit_wait := 0.0
var _shift := 0.0            # px que se aparta el dibujo para no tapar a sus vecinas


func setup(card: Dictionary) -> void:
	if _outline_mat == null:
		_outline_mat = ShaderMaterial.new()
		_outline_mat.shader = preload("res://unit_outline.gdshader")
	material = _outline_mat
	data = card
	letter = card.letter
	color = card.color
	max_hp = card.hp
	hp = card.hp
	speed = card.speed
	damage = card.damage
	attack_cooldown = card.hit
	attack_range = card.range
	radius = card.radius
	style = card.get("style", "whip")
	load_time = card.get("load", 0.3)
	buildings_only = card.get("buildings_only", false)
	sprite = card.get("sprite")
	sprite_scale = card.get("scale", 1.0)


func step(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	_heal_glow = maxf(_heal_glow - delta, 0.0)
	_strike = maxf(_strike - delta, 0.0)
	_slow_t = maxf(_slow_t - delta, 0.0)
	brake_t = maxf(brake_t - delta, 0.0)
	adenosine_t = maxf(adenosine_t - delta, 0.0)
	_stun_t = maxf(_stun_t - delta, 0.0)
	roxy_guard_t = maxf(roxy_guard_t - delta, 0.0)
	_rest_t = maxf(_rest_t - delta, 0.0)
	_confuse_t = maxf(_confuse_t - delta, 0.0)
	_shield_t = maxf(_shield_t - delta, 0.0)
	_bond_t = maxf(_bond_t - delta, 0.0)
	_haste_t = maxf(_haste_t - delta, 0.0)
	_command_t = maxf(_command_t - delta, 0.0)
	gas_t = maxf(gas_t - delta, 0.0)
	_since_attack += delta
	animate(delta)
	if hp <= 0:
		return
	if data.has("decay"):               # se desgasta sola (Metaxelerón); la arena la retira al llegar a 0
		hp = maxf(hp - data.decay * delta, 0.0)
		if hp <= 0:
			return
	if _bond_t > 0:
		hp = minf(hp + _bond_regen * delta, max_hp)
	if data.has("aura"):
		_aura_cd -= delta
		if _aura_cd <= 0.0:
			_aura_cd = 0.5
			arena.apply_aura(self)
	if data.has("invisible"):
		invisible = _since_attack >= data.invisible.after
	if _stun_t > 0:
		state = "stunned"
		_windup = -1.0          # aturdir cancela el golpe que estaba preparando
		charging = false
		_run_dist = 0.0
		return
	var rate := 1.0 if _slow_t <= 0 else (BRAKED if brake_t > 0 else SLOWED)
	var hit_rate := rate * rage_factor() * (1.4 if _command_t > 0 else (HURRIED if gas_t > 0 else 1.0))
	var walk_rate := rate * (HURRIED if _haste_t > 0 else 1.0)
	_cd = maxf(_cd - delta * hit_rate, 0.0)
	var target := _pick_target()
	target_ref = target
	if target == null:
		state = "idle"
		_windup = -1.0
	elif target.get("is_receptor") == true and position.distance_to(target.position) <= radius + target.radius:
		arena.bind(self, target)
	elif target.get("is_receptor") != true and position.distance_to(target.position) <= radius + target.radius + attack_range:
		state = "attack"
		_look_at_x(target.position.x)
		if _windup >= 0.0:
			_windup += delta * hit_rate
			if _windup >= load_time:
				_windup = -1.0
				_cd = attack_cooldown
				_strike = 0.18
				_since_attack = 0.0
				_blinked = false
				invisible = false
				var mult := 2.0 if charging else 1.0
				charging = false
				_run_dist = 0.0
				arena.unit_attack(self, target, mult)
		elif _cd == 0.0:
			_windup = 0.0
			_aim = position.direction_to(target.position)
	else:
		state = "walk"
		_windup = -1.0
		if invisible and not _blinked and position.distance_to(target.position) <= data.invisible.blink:
			_blink_to(target)
			return
		var goal := _waypoint(target)
		_look_at_x(goal.x)
		var before := position
		var boost: float = data.charge.mult if charging else 1.0
		position = position.move_toward(goal, speed * walk_rate * boost * delta)
		if data.has("charge"):
			_run_dist += before.distance_to(position)
			charging = charging or _run_dist >= data.charge.dist


# En un barullo las unidades se empujan en cada fotograma y su estado, su dirección o su orden van y vienen;
# dibujado tal cual, parpadean. Aquí se suaviza lo que se ve. La llaman step() y la vista del invitado.
func animate(delta: float) -> void:
	_walk = move_toward(_walk, 1.0 if state == "walk" else 0.0, delta / 0.15)
	var w := clampf(_windup / load_time, 0.0, 1.0) if _windup >= 0.0 else 0.0
	_prep = w if w >= _prep or _strike > 0.0 else move_toward(_prep, w, delta / 0.15)
	_turn_t = _turn_t + delta if _face != _side else 0.0
	if _turn_t >= 0.12:
		_side = _face
		_turn_t = 0.0
	_hit_glow = maxf(_hit_glow - delta, 0.0)
	_hit_wait = maxf(_hit_wait - delta, 0.0)
	if _flash > 0.0 and _hit_wait == 0.0:   # menos de tres destellos por segundo aunque lluevan golpes
		_hit_glow = 0.12
		_hit_wait = 0.36
	queue_redraw()


# Los de más abajo se pintan delante. `order` es el orden del fotograma anterior: quien va delante sigue
# delante hasta que otro lo adelanta 4 px; así, dos vecinos a la misma altura no se alternan. Devuelve el nuevo.
static func stack(order: Array, units: Array) -> Array:
	var sorted: Array = order.filter(func(u): return is_instance_valid(u) and units.has(u))
	for u in units:
		if not sorted.has(u):
			sorted.append(u)
	for i in range(1, sorted.size()):
		var u: Node2D = sorted[i]
		var j := i
		while j > 0 and sorted[j - 1].position.y > u.position.y + 4.0:
			sorted[j] = sorted[j - 1]
			j -= 1
		sorted[j] = u
	var z := -4096
	for u in sorted:
		z = maxi(int(u.position.y), z + 1)   # sin empates: con la misma altura decidiría el orden de creación
		u.z_index = z
	return sorted


# Aparta hacia los lados el dibujo de las unidades que se tapan. `position` no cambia: alcances,
# choques y daño siguen igual. Un muelle las devuelve a su sitio al quedarse solas.
# ponytail: O(n²), como los choques de main.gd; con > 60 unidades, rejilla espacial.
static func spread(units: Array, delta: float) -> void:
	var shown: Array = units.filter(func(u): return not u.invisible)   # una rival invisible no se delata
	var push := {}
	for u in units:
		push[u] = 0.0
	var crowded := {}
	for i in shown.size():
		var a: Node2D = shown[i]
		var sa: Vector2 = a.body_size()
		for j in range(i + 1, shown.size()):
			var b: Node2D = shown[j]
			var sb: Vector2 = b.body_size()
			var near := 1.0 - absf(a.position.y - b.position.y) / (minf(sa.y, sb.y) * 0.9)
			if near <= 0.0:
				continue
			crowded[a] = true
			crowded[b] = true
			var gap: float = seen(b).x - seen(a).x
			var need := (sa.x + sb.x) * 0.5 * SPREAD_WIDTH * minf(near * 2.0, 1.0)
			if absf(gap) < need:
				var p := (need - absf(gap)) * 0.5 * (1.0 if gap >= 0.0 else -1.0)
				push[a] -= p
				push[b] += p
	for u in units:
		var spring := 0.05 if crowded.has(u) else 0.5   # sola vuelve en un segundo; acompañada, cede
		var want: float = u._shift + (push[u] - spring * u._shift) * minf(8.0 * delta, 0.2)
		var half: float = u.body_size().x / 2.0   # junto al borde de la pantalla, el cuerpo entero queda dentro
		want = clampf(want, clampf(half - u.position.x, -SPREAD_MAX, SPREAD_MAX), clampf(720.0 - half - u.position.x, -SPREAD_MAX, SPREAD_MAX))
		u._shift = move_toward(u._shift, want, SPREAD_SPEED * delta)


# Dónde se ve algo: las unidades pueden estar apartadas; defensas y receptores, no. Solo para efectos.
static func seen(n: Node2D) -> Vector2:
	return n.position + Vector2(n._shift if "_shift" in n else 0.0, 0)


# Furia: el ritmo de golpe sube con la vida perdida (1 con vida llena, rage.max casi muerto).
# Altura sobre el suelo al aparecer: cae acelerando, como con gravedad. Solo visual.
func spawn_offset() -> float:
	if _t >= FALL:
		return 0.0
	return -70.0 * (1.0 - pow(_t / FALL, 2.0))


func rage_factor() -> float:
	if not data.has("rage"):
		return 1.0
	var mx: float = data.rage.max
	return 1.0 + (mx - 1.0) * (1.0 - hp / max_hp)


# Salto entre dimensiones: aparece pegado al objetivo.
func _blink_to(target: Node2D) -> void:
	var from := position
	var reach: float = radius + target.radius + attack_range - 2.0
	position = target.position - position.direction_to(target.position) * reach
	arena.sound.play_event("teleport")
	_blinked = true
	arena.add_fx("portal", from, from, color, 26, 0.4)
	arena.add_fx("portal", position, position, color, 26, 0.4)


func take_damage(amount: float) -> void:
	if _shield_t > 0:
		amount *= 0.65                  # escudo de Endorfium
	if _bond_t > 0 and is_instance_valid(_bond_src) and _bond_src != self and _bond_src.hp > 0:
		var half := amount / 2.0        # vínculo de Amy: la mitad la absorbe ella
		_bond_src.hp = maxf(_bond_src.hp - half, 0.0)
		_bond_src._flash = 0.12
		amount -= half
	hp = maxf(hp - amount, 0.0)
	_flash = 0.12


func heal(amount: float) -> void:
	if hp < max_hp and amount > 0:
		arena.sound.play_event("heal")
	hp = minf(hp + amount, max_hp)
	_heal_glow = 0.4


func apply_buff(kind: String, time: float) -> void:
	arena.sound.play_event(kind)
	if kind == "slow":
		_slow_t = maxf(_slow_t, time)
	elif kind == "stun":
		if _rest_t <= 0:                # dormido o recién despierto, no cuenta
			_stun_t = time
			_rest_t = time + REST
	elif kind == "confuse":
		_confuse_t = maxf(_confuse_t, time)


# Estados de aura que dan los aliados (escudo de Endorfium, vínculo de Amy, prisa de Cafeína,
# orden de Acetilcolina, limpieza de Naloxono).
func apply_status(kind: String, time: float, src: Node2D) -> void:
	arena.sound.play_event(kind)
	if kind == "shield":
		_shield_t = maxf(_shield_t, time)
	elif kind == "haste":
		_haste_t = maxf(_haste_t, time)
		adenosine_t = 0.0
		_slow_t = 0.0
		brake_t = 0.0
	elif kind == "command":
		_command_t = maxf(_command_t, time)
	elif kind == "cleanse":
		adenosine_t = 0.0
		_slow_t = 0.0
		brake_t = 0.0
		_stun_t = 0.0
		_rest_t = minf(_rest_t, REST)   # el respiro cuenta desde que le despiertan
		_confuse_t = 0.0
	elif kind == "bond":
		_bond_t = maxf(_bond_t, time)
		_bond_src = src
		_bond_regen = src.data.aura.get("regen", 0.0)


# Unidad enemiga a la vista; si no hay (o solo ataca edificios), la torre más cercana.
# Confundido: el aliado más cercano a la vista, o nada.
func _pick_target() -> Node2D:
	var best: Node2D = null
	if _confuse_t > 0:
		for u in arena.units:
			if u != self and u.team == team and u.hp > 0:
				var d := position.distance_to(u.position)
				if d <= SIGHT and (best == null or d < position.distance_to(best.position)):
					best = u
		return best
	if not buildings_only:
		for u in arena.enemy_units(team):
			var d := position.distance_to(u.position)
			if d <= SIGHT and (best == null or d < position.distance_to(best.position)):
				best = u
		if best:
			return best
	return arena.objective_for(self)


func _look_at_x(x: float) -> void:
	if absf(x - position.x) > 2.0:
		_face = signf(x - position.x)


# Ruta: salir de una neurona por su compuerta → cruzar el río por el puente → entrar en la
# neurona del objetivo por su compuerta. Si no hace falta ninguna, directo al objetivo.
func _waypoint(target: Node2D) -> Vector2:
	var my_side: int = arena.inside_side(position.y)
	var t_side: int = arena.inside_side(target.position.y)
	if my_side != -1 and my_side != t_side:
		return _through_gate(my_side, true)
	var river := _river_waypoint(target.position)
	if river != target.position:
		return river
	if t_side != -1 and my_side != t_side:
		return _through_gate(t_side, false)
	return target.position


# Pasar por la compuerta de la neurona `side`: primero al punto de este lado, luego al del otro.
func _through_gate(side: int, leaving: bool) -> Vector2:
	var m: float = arena.MEMBRANE[side]
	var out := 1.0 if side == 1 else -1.0           # dirección "hacia fuera" de esa neurona
	# Cada uno cruza por su sitio dentro del hueco. Con un único punto, los empujones no dejaban pasar a nadie.
	var x := clampf(position.x, arena.GATE_X - arena.GATE_HALF, arena.GATE_X + arena.GATE_HALF)
	var a := Vector2(x, m - out * arena.GATE_PASS)   # punto dentro
	var b := Vector2(x, m + out * arena.GATE_PASS)   # punto fuera
	var first := a if leaving else b
	var second := b if leaving else a
	var on_line := absf(position.x - x) < 1.0 and (position.y - a.y) * (position.y - b.y) <= 0.0
	return second if on_line else first


# Cruzar el río: orilla de mi lado en el carril del puente → orilla contraria.
func _river_waypoint(goal: Vector2) -> Vector2:
	var ry: float = arena.RIVER_Y
	var bank: float = arena.RIVER_H / 2 + 2          # justo fuera del agua
	var dy := position.y - ry
	var goal_side := signf(goal.y - ry)
	var lanes: Array = arena.LANES
	var lane: float = lanes[0] if absf(position.x - lanes[0]) < absf(position.x - lanes[1]) else lanes[1]
	if absf(dy) < bank - 1:                          # sobre el puente: terminar de cruzar
		return Vector2(lane, ry + goal_side * bank)
	if signf(dy) != goal_side:                       # hay que cruzar
		if absf(position.x - lane) > 0.5:
			return Vector2(lane, ry + signf(dy) * bank)
		return Vector2(lane, ry - signf(dy) * bank)
	return goal


# ---------- Dibujo: animación por código sobre un único dibujo ----------
# ponytail: sin esqueleto; animación por piezas (Skeleton2D) cuando el arte esté separado en partes.
func sprite_size() -> Vector2:
	return sprite.get_size() * SPRITE_SCALE * sprite_scale if sprite else Vector2.ZERO


func body_size() -> Vector2:
	return sprite_size() if sprite else Vector2(2.7, 3.1) * radius * sprite_scale


# Contorno del bando. Una invisible no lo lleva: la delataría. Una de gas tampoco: taparía la transparencia.
func has_outline() -> bool:
	return sprite != null and not invisible and not is_gas()


# Recién aparecida, una carta de gas no se deja apuntar. Sale de _t, que el invitado ya recibe en las salas.
func is_gas() -> bool:
	return _t < data.get("gas", 0.0)


func _draw() -> void:
	var base := Vector2(_shift, 0)
	var w := _prep   # preparación 0→1
	var striking := _strike > 0.0
	var off := Vector2(0, -absf(sin(_t * 10.0)) * 6.0 * _walk)
	var squash := lerpf(0.025 * sin(_t * 3.0), 0.06 * sin(_t * 20.0), _walk)
	var sx := 1.0 + squash
	var sy := 1.0 - squash
	var tilt := sin(_t * 10.0) * 0.07 * _walk
	var team_col: Color = TEAM[team]

	# Pose de ataque según el estilo de la carta
	match style:
		"whip":   # se echa atrás y restalla
			tilt += -0.3 * w * _side + (0.35 * _side if striking else 0.0)
			off += _aim * (12.0 if striking else 0.0)
		"cast":   # levita y se carga
			off.y -= 10.0 * w
			if striking:
				sx *= 1.12; sy *= 1.12
		"bash":   # se agacha y embiste
			sy *= 1.0 - 0.18 * w; sx *= 1.0 + 0.12 * w
			off += _aim * (18.0 if striking else -6.0 * w)
		"zap":    # tiembla cargando electricidad
			off.x += sin(_t * 90.0) * 3.0 * w
		"slam":   # crece y cae
			sy *= 1.0 + 0.2 * w; off.y -= 8.0 * w
			if striking:
				sy *= 0.75; sx *= 1.25
		"lob":    # bambolea antes de lanzar
			tilt += sin(_t * 20.0) * 0.2 * w
			off.y -= 6.0 if striking else 0.0
		"spit":   # se echa atrás y escupe
			off += _aim * (14.0 if striking else -8.0 * w)
		"lull":   # se mece
			tilt += sin(_t * 4.0) * 0.15 * (1.0 - _walk)
			if striking:
				sx *= 1.08; sy *= 1.08
		"float":  # levita siempre, se eleva al concentrarse
			off.y += -8.0 + sin(_t * 2.0) * 4.0 - 6.0 * w
			tilt = sin(_t * 1.5) * 0.08
		"cheer":  # brincos de celebración, puñetazo
			off.y -= absf(sin(_t * 8.0)) * 5.0
			off += _aim * (14.0 if striking else -4.0 * w)
			if striking:
				sy *= 1.1
		"dash":   # siempre inclinado hacia delante; carga = más inclinado
			tilt += 0.18 * _side + (0.15 * _side if charging else 0.0)
			off += _aim * (16.0 if striking else 0.0)
		"prism":  # alza la varita y vibra
			off.y -= 6.0 * w
			tilt += sin(_t * 30.0) * 0.05 * w
		"yawn":   # balanceo pesado, se estira al bostezar
			tilt += sin(_t * 2.0) * 0.06
			sy *= 1.0 + 0.12 * w
			if striking:
				sy *= 0.85; sx *= 1.15
		"glow":   # brillo facetado
			if striking:
				sx *= 1.1; sy *= 1.1
		"smash":  # late; más herido, más rápido
			var beat := absf(sin(_t * 6.0 * rage_factor()))
			sx *= 1.0 + 0.04 * beat
			sy *= 1.0 + 0.04 * beat
			off += _aim * (20.0 if striking else -8.0 * w)
		"phase":  # flota entre dimensiones
			off.x += sin(_t * 7.0) * 2.0
	off.y += spawn_offset()
	if _t >= FALL and _t < FALL + LAND:   # aterrizaje: se aplasta y rebota
		var k := (_t - FALL) / LAND
		var squish := 0.3 * sin(k * PI) * (1.0 - k)
		sx *= 1.0 + squish
		sy *= 1.0 - squish
	if _hit_glow > 0:   # golpe recibido: se encoge hacia atrás un instante
		var f := _hit_glow / 0.12
		sx *= 1.0 + 0.12 * f
		sy *= 1.0 - 0.1 * f

	# sombra y aro del bando bajo los pies
	draw_set_transform(base, 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, radius * 1.4, Color(0, 0, 0, 0.4))
	draw_arc(Vector2.ZERO, radius * 1.4, 0, TAU, 32, team_col, 2.5)
	if w > 0.0:   # aura de carga en el suelo
		draw_arc(Vector2.ZERO, radius * (1.4 + w), 0, TAU, 32, color * Color(1, 1, 1, w), 3)

	var h := radius * 4.0
	var tint := Color.WHITE
	if _confuse_t > 0:
		tint = Color.from_hsv(fmod(_t * 1.5, 1.0), 0.5, 1.0)
	if style == "smash" and hp < max_hp:
		tint = tint.lerp(Color(1, 0.5, 0.4), (1.0 - hp / max_hp) * 0.5 * absf(sin(_t * 8.0)))
	if _hit_glow > 0.06:   # destello blanco y después rojo
		tint = Color(2.2, 2.2, 2.2)
	elif _hit_glow > 0:
		tint = Color(1, 0.45, 0.45)
	elif _heal_glow > 0:
		tint = Color.WHITE.lerp(Color(0.6, 1, 0.75), _heal_glow / 0.4)   # se desvanece: las auras curan cada 0,5 s
	elif _slow_t > 0:
		tint = Color(0.6, 0.8, 1)
	if is_gas():   # se ve a medias y con un velo de su bando, porque va sin contorno
		tint = Color(tint.lerp(team_col, 0.35), 0.55 + 0.1 * sin(_t * 8.0))
	if sprite:
		var size := sprite_size()
		h = size.y
		draw_set_transform(base + off, tilt, Vector2(sx * _side, sy))
		if invisible:
			tint.a = 0.35 if team == 0 else 0.12
		var rect := Rect2(Vector2(-size.x / 2, -size.y + 4), size)
		if has_outline():   # el shader rellena de color las copias marcadas con +8 en rojo
			var mark := Color(team_col.r + 8.0, team_col.g, team_col.b)
			for i in 8:
				draw_texture_rect(sprite, Rect2(rect.position + Vector2.from_angle(i * TAU / 8) * OUTLINE, size), false, mark)
		draw_texture_rect(sprite, rect, false, tint)
	else:
		var r_vis := radius * 1.35 * sprite_scale
		h = r_vis * 2.3
		draw_set_transform(base + off + Vector2(0, -r_vis), tilt, Vector2(sx, sy))
		if invisible:
			tint.a = 0.35 if team == 0 else 0.12
		var c := tint * color
		draw_circle(Vector2.ZERO, r_vis, c)
		draw_arc(Vector2.ZERO, r_vis, 0, TAU, 28, Color(1, 1, 1, 0.75 * c.a), 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(-r_vis, r_vis * 0.35), letter, HORIZONTAL_ALIGNMENT_CENTER, r_vis * 2.0, maxi(int(r_vis * 0.9), 11), Color(0.07, 0.02, 0.15, c.a))
	draw_set_transform(base)

	if _shield_t > 0:               # burbuja de escudo, blanca: el rojo y el azul son de los bandos
		draw_arc(Vector2(0, -h * 0.5), h * 0.6, 0, TAU, 28, Color(1, 1, 1, 0.4), 2.0)
	if charging:                     # líneas de velocidad detrás
		for i in 3:
			var y := -h * (0.3 + i * 0.2)
			draw_line(Vector2(-_side * radius, y), Vector2(-_side * (radius + 18 + i * 6), y), Color("ff2e3b"), 2)
	if style == "zap" and w > 0.0:   # chispas al cargar
		for i in 4:
			var a := _t * 30.0 + i * TAU / 4
			draw_line(Vector2(cos(a), sin(a)) * radius - Vector2(0, h * 0.5),
				Vector2(cos(a), sin(a)) * radius * 1.6 - Vector2(0, h * 0.5), Color("ff7b00"), 2)
	if state == "stunned":           # "Z" flotando: dormido / aturdido
		for i in 2:
			var p := Vector2(8 + i * 10, -h - 6 - fmod(_t * 20 + i * 12, 24))
			draw_string(ThemeDB.fallback_font, p, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, 16 - i * 4, Color("c9b6ff"))
	if hp < max_hp:
		var bw := maxf(radius * 2.4, 30.0)
		draw_rect(Rect2(-bw / 2, -h - 8, bw, 5), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-bw / 2, -h - 8, bw * hp / max_hp, 5), team_col)
