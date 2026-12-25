# Partida: arena, torres, elixir, mano de cartas, reloj y resultado.
# Un solo reloj: step(delta) mueve todo (torres y unidades), así el test puede simular la partida.
extends Node2D

const SoundBank = preload("res://sound_bank.gd")
const Tower = preload("res://tower.gd")
const Receptor = preload("res://receptor.gd")
const Unit = preload("res://unit.gd")
const Cards = preload("res://cards.gd")
const FxLayer = preload("res://fx_layer.gd")
const Bot = preload("res://bot.gd")
const ReceptorLesson = preload("res://receptor_lesson.gd")
const RematchPicker = preload("res://rematch_picker.gd")
const DefenseInfo = preload("res://defense_info.gd")
const CardCollection = preload("res://card_collection.gd")
const Progress = preload("res://progress.gd")
const LanSession = preload("res://lan_session.gd")
const LanLobby = preload("res://lan_lobby.gd")
const NetworkView = preload("res://network_view.gd")
const TEAM_TINT := preload("res://team_tint.gdshader")
const CANAL := [preload("res://assets/defensas/canal_l.png"), preload("res://assets/defensas/canal_r.png")]

const ARENA_H := 1080.0          # debajo va la mano de cartas
const RIVER_Y := 540.0
const RIVER_H := 40.0
const LANES := [180.0, 540.0]    # x de los dos puentes
const MATCH_TIME := 300.0
const OVERTIME_TIME := 90.0
const MEMBRANE := {0: 940.0, 1: 140.0}   # membrana interior de cada neurona (la compuerta está en GATE_X)
const GATE_X := 360.0
const GATE_PASS := 24.0                  # px a cada lado de la membrana para cruzar la compuerta
const RECEPTOR_Y := {0: 1018.0, 1: 62.0}
const FAMILIES := ["dopamina", "serotonina", "gaba", "glutamato", "opioide", "cannabinoide"]
const RECEPTOR_X := [70.0, 186.0, 302.0, 418.0, 534.0, 650.0]
const FIRE_THRESHOLD := 3                # receptores activados para que la neurona dispare
const ELIXIR_MAX := 10.0
const ELIXIR_RATE := 1.0 / 2.2   # doble durante los últimos 60 s
const HAND_X := 110.0
const CARD_STEP := 152.0
const CARD_SIZE := Vector2(140, 104)     # mínimo; card_size() la agranda si sobra pantalla
const CARD_GROW := 56.0                  # tope: a 160 de alto el dibujo ya ocupa todo el ancho
const CARD_Y := 1168.0
const CARD_LIFT := 14.0

# Primera partida guiada. Cada paso avanza cuando el jugador hace lo que pide.
const TUTORIAL := [
	"Elige una carta de abajo.\nEl número es su coste de elixir.",
	"Ahora toca tu mitad del campo para invocarla.",
	"Tus unidades avanzan solas.\nRompe la compuerta rival para entrar.",
	"¡Compuerta rota! Cada carta activa el receptor\nde su familia. Activa 3 para ganar.",
]

const COL_BG := Color("120525")
const COL_GRID := Color(1, 1, 1, 0.04)
const COL_RIVER := Color("00f5d4")
const COL_BRIDGE := Color("3b2a5a")
const COL_TEXT := Color("c9b6ff")

var sound: Node
# Tests (headless) y demos: empiezan en partida y no leen ni escriben el guardado real del jugador.
var ephemeral := DisplayServer.get_name() == "headless" or "--demo" in OS.get_cmdline_user_args() or "--demo-gate" in OS.get_cmdline_user_args()
var started := ephemeral
var start_panel: Control
var practice_layer: CanvasLayer
var result_practice: Button
var result_rematch: Button
var swap_layer: CanvasLayer
var swap_picker: Control
var rematch_bot_data := {}
var rematch_bot_level := 0
var opponent_opening := {}
var collection: PanelContainer
var defense_info: Control

var towers: Array = []           # defensas · 0-2 bot (MAO, COMT, compuerta) · 3-5 jugador
var receptors: Array = []
var units: Array = []
var elixir := 5.0
var time_left := MATCH_TIME
var in_overtime := false
var impact := [{}, {}]            # por equipo: sprite de carta → peso en la victoria
const RECEPTOR_IMPACT := 100000.0  # activar tu receptor pesa más que cualquier daño a defensas
var heart_t := 0.0                 # tiempo hasta el siguiente latido del último minuto
const VESICLE_ALPHA := 0.25   # decorado tenue, no se confunde con chispas de muerte ni proyectiles
const SCORE_RECT := Rect2(0, 1070, 720, 40)
const SCORE_OFFSET := 390.0   # distancia de un punto al mismo punto del otro bando
var hand: Array = []             # índices de Cards.LIST en la mano (4)
var queue: Array = []            # el resto del mazo; queue[0] es la siguiente
var deck: Array = range(Cards.DECK_SIZE)   # índices de Cards.LIST que forman el mazo del jugador
var deck_path := "" if ephemeral else "user://mazo.cfg"
var progress := Progress.new()   # monedas y niveles de cartas
var progress_path := "" if ephemeral else "user://progreso.cfg"
var time_bonus := 0              # monedas por tiempo entregadas al abrir el juego
var reward := 0                  # monedas ganadas en esta partida
var tutorial := -1               # paso de la primera partida guiada (TUTORIAL); -1 = sin tutorial
var tutorial_enabled := not ephemeral
var tutorial_hint_time := 0.0    # los avisos durante el combate dejan libre el mapa tras cinco segundos
var sound_tip_time := 0.0        # aviso de los controles de sonido, tras el primer aviso de combate
var sound_tip_shown := false
var sound_bar: HBoxContainer
var mute_button: Button
var music_button: Button
var volume_slider: HSlider
var selected := -1               # hueco de la mano seleccionado
var result := ""                 # "" en juego · "win" · "lose" · "draw"
var projectiles: Array = []      # {team, data, target, from, pos, last, t, dur, trail}
var fx: Array = []               # efectos visuales cortos {kind, pos, to, col, r, t, dur}
var _anim_t := 0.0               # reloj solo para animar el fondo
# Vibración, en ms: corta al jugar, distinta según la torre que cae.
const BUZZ_PLAY := 25
const BUZZ_FALL_RIVAL := 60
const BUZZ_FALL_OWN := 180
var last_vibration := 0
# Pantalla más alargada que 720×1280: el campo va centrado y el fondo la rellena entera.
const BASE_SIZE := Vector2(720, 1280)
var screen_off := Vector2.ZERO
var screen_size := BASE_SIZE
var ui_layer: CanvasLayer
var bot_enabled := true          # los tests y las demos lo apagan
var bot                          # bot.gd, se crea en el primer step
var deploy_log: Array = []       # [team, pos, nombre] de cada carta jugada (lo leen los tests)
var lan: Node
var lan_lobby: PanelContainer
var lan_leave: Button
var lan_match_played := false
var network_view := NetworkView.new()
var network_events: Array = []
var _network_sound_id := 0


func _ready() -> void:
	sound = SoundBank.new()
	add_child(sound)
	lan = LanSession.new()
	lan.name = "Lan"
	add_child(lan)
	lan.status_changed.connect(_on_lan_status)
	sound.event_requested.connect(_network_sound)
	sound.event_requested.connect(_buzz_for_sound)   # también en LAN: el invitado recibe los mismos eventos
	load_deck()
	progress.path = progress_path
	progress.load_file()
	var pending = get_tree().root.get_meta("sinapsis_rematch", {})
	if pending is Dictionary and not pending.is_empty():
		get_tree().root.remove_meta("sinapsis_rematch")
		progress = pending.progress
		deck.assign(pending.deck)
		rematch_bot_data = pending.bot
		rematch_bot_level = pending.level
		started = true
		tutorial_enabled = false
	time_bonus = progress.collect_time(int(Time.get_unix_time_from_system()))
	_build_controls()
	fit_screen()
	# team 0 = jugador (abajo), team 1 = bot (arriba)
	for team in [1, 0]:   # enzimas, compuerta y receptores de cada neurona
		var ey := 215.0 if team == 1 else 865.0
		_add_tower(team, Vector2(180, ey), 28, 1400, 50, "enzyme", "MAO")
		_add_tower(team, Vector2(540, ey), 28, 1400, 50, "enzyme", "COMT")
		_add_tower(team, Vector2(GATE_X, MEMBRANE[team]), 30, 2400, 70, "gate", "")
		for i in FAMILIES.size():
			var r := Receptor.new()
			r.team = team
			r.family = FAMILIES[i]
			r.position = Vector2(RECEPTOR_X[i], RECEPTOR_Y[team])
			r.z_index = int(r.position.y)
			add_child(r)
			receptors.append(r)
	var layer := FxLayer.new()
	layer.arena = self
	layer.z_index = 4000
	add_child(layer)
	deal()
	level_defenses()
	# ponytail: gancho para capturas automáticas (`-- --demo`); se quita cuando haya bot.
	if "--demo" in OS.get_cmdline_user_args() or "--demo-gate" in OS.get_cmdline_user_args():
		bot_enabled = false
	if "--demo" in OS.get_cmdline_user_args():   # las 8 nuevas (abajo) contra las 8 originales (arriba)
		for i in 8:
			spawn_unit(Vector2(70 + i * 82, 700), 0, Cards.LIST[8 + i])
			spawn_unit(Vector2(70 + (7 - i) * 82, 380), 1, Cards.LIST[i])
	if "--demo-gate" in OS.get_cmdline_user_args():   # compuerta rival ya rota; salen de TU zona y cruzan
		gate_of(1).take_damage(99999)
		for i in 8:
			var pos := Vector2(70 + i * 82, 760)
			assert(in_deploy_zone(pos, 0))
			spawn_unit(pos, 0, Cards.LIST[8 + i])


# ---------- Mazo del jugador: 8 cartas elegidas en la colección, guardadas en disco ----------

func deal() -> void:
	var shuffled := deck.duplicate()
	shuffled.shuffle()
	Cards.deal_into(shuffled, hand, queue)


func save_deck() -> void:
	if deck_path == "":
		return
	var cfg := ConfigFile.new()
	cfg.set_value("guardado", "formato", Progress.FORMAT)
	cfg.set_value("mazo", "cartas", deck)
	Progress.write_safely(cfg, deck_path)


# Un guardado ausente, roto o de otra versión del juego se ignora: queda el mazo que había.
func load_deck() -> void:
	var cfg := Progress.read_safely(deck_path)
	if cfg == null:
		return
	var saved = cfg.get_value("mazo", "cartas", [])
	if Progress.valid_deck(saved):
		deck.assign(saved)   # assign y no "=": la colección comparte este mismo array


func _add_tower(team: int, pos: Vector2, radius: float, hp: float, damage: float, kind: String, label: String) -> void:
	var t := Tower.new()
	t.team = team
	t.kind = kind
	t.label = label
	t.position = pos
	t.radius = radius
	t.max_hp = hp
	t.hp = hp
	t.damage = damage
	t.set_meta("base", [hp, damage])   # valores de nivel 1, para level_defenses()
	t.arena = self
	t.z_index = int(pos.y)
	var mat := ShaderMaterial.new()          # blancos del arte → color del equipo
	mat.shader = TEAM_TINT
	mat.set_shader_parameter("team_color", Color("00f5d4") if team == 0 else Color("f15bb5"))
	t.material = mat
	add_child(t)
	towers.append(t)


func _process(delta: float) -> void:
	_anim_t += delta
	step(delta)
	var family := ""
	if started and result == "" and selected >= 0 and selected < hand.size():
		family = Cards.LIST[hand[selected]].family
	for receptor in receptors:
		receptor.family_hint = receptor.accepts(0, family)
	queue_redraw()


func step(delta: float) -> void:
	sound.sync_music(started and result == "")
	if result != "" or not started:
		return
	if lan.role == "client":
		network_view.advance(self, delta)
		return
	if tutorial >= 0:
		_step_tutorial(delta)
		if tutorial == 0 or tutorial == 1:   # la partida espera a tu primera carta: solo sube el elixir
			elixir = minf(elixir + elixir_gain(delta), ELIXIR_MAX)
			return
	var previous_second := int(ceil(time_left))
	lan.before_step(delta)
	if bot_enabled and bot == null:
		bot = Bot.new()
		bot.arena = self
		if not rematch_bot_data.is_empty():
			bot.hand.assign(rematch_bot_data.hand)
			bot.queue.assign(rematch_bot_data.queue)
			bot.rng.state = rematch_bot_data.state
			bot.elixir_rate = rematch_bot_data.rate
		else:
			bot.elixir_rate = progress.bot_elixir_rate()
			opponent_opening = {"hand": bot.hand.duplicate(), "queue": bot.queue.duplicate(), "state": bot.rng.state, "rate": bot.elixir_rate}
	if bot:
		bot.step(delta)
	elixir = minf(elixir + elixir_gain(delta), ELIXIR_MAX)
	time_left = maxf(time_left - delta, 0.0)
	_step_heartbeat(delta)
	for t in towers:
		t.step(delta)
	for u in units.duplicate():
		u.step(delta)
	_separate_units()
	_step_projectiles(delta)
	for f in fx:
		f.t += delta
	fx = fx.filter(func(f): return f.t < f.dur)
	for u in units.duplicate():
		if u.hp <= 0:
			_on_death(u)
			u.queue_free()
	units = units.filter(func(u): return u.hp > 0)
	_check_end()
	if result != "":
		if tutorial >= 0:   # acabar la primera partida cuenta como tutorial visto, se haya completado o no
			_end_tutorial()
		reward = progress.reward(result)
		result_practice.visible = lan.role == "" and not lan_match_played
		sound_bar.visible = not result_practice.visible
		result_rematch.visible = result_practice.visible and bot != null
		if result_practice.visible and gate_of(1).hp <= 0 and crowns(0) == 0:
			result_practice.text = "Abriste la compuerta · 0 receptores\nProbar la jugada (unos 20 s)"
			result_practice.add_theme_font_size_override("font_size", 25)
		else:
			result_practice.text = "Practicar receptores"
			result_practice.add_theme_font_size_override("font_size", 32)
		sound.play_event(result)
		if lan.role == "host":
			lan.finish()
	elif int(ceil(time_left)) != previous_second and time_left <= 10.0:
		sound.play_event("countdown")


# ---------- Ataques: el golpe se compone con las piezas de la carta ----------

static func _card_id(d: Dictionary) -> String:
	return d.sprite.resource_path.get_file().get_basename() if d.has("sprite") else d.get("parent", d.get("name", d.get("style", ""))).to_snake_case()


static func _impact_key(d: Dictionary) -> String:
	return d.sprite.resource_path if d.has("sprite") else d.get("parent", d.get("name", ""))


func unit_attack(u: Node2D, target: Node2D, mult := 1.0) -> void:
	var d: Dictionary = u.data
	sound.play_event("attack", _card_id(d))
	var h: float = d.get("heal", {}).get("radius", 0.0)
	if h > 0.0:
		for a in units:
			if a.team == u.team and a.hp > 0 and a.position.distance_to(u.position) <= h:
				a.heal(d.heal.amount)
		add_fx("heal", u.position, u.position, d.color, h, 0.5)
	var muzzle: Vector2 = u.position + Vector2(0, -30)
	if d.has("projectile"):
		launch_projectile(u.team, d, target, muzzle, mult)
		return
	match u.style:
		"whip": add_fx("arc", muzzle, target.position + Vector2(0, -10), d.color, 0, 0.18)
		"bash": add_fx("wave", target.position, target.position, d.color, 45, 0.3)
		"slam": add_fx("ring", target.position, target.position, d.color, d.get("splash", 50.0), 0.45)
		"lull": add_fx("crescent", target.position, target.position, d.color, 0, 0.5)
		"float": add_fx("wave", target.position, target.position, d.color, 35, 0.4)
		"cheer", "dash", "smash": add_fx("wave", target.position, target.position, d.color, 30 if mult == 1.0 else 55, 0.25)
		"yawn": add_fx("crescent", target.position, target.position, d.color, 0, 0.5)
		"phase": add_fx("portal", target.position, target.position, d.color, 22, 0.3)
	apply_hit(d, u.team, target, target.position, muzzle, mult, u)


# Daño + área + cadena + efectos sobre los objetivos alcanzados.
func apply_hit(d: Dictionary, team: int, target: Node2D, at: Vector2, src: Vector2, mult := 1.0, attacker: Node2D = null) -> void:
	sound.play_event("impact", _card_id(d))
	var victims: Array = []
	if is_instance_valid(target) and target.hp > 0:
		victims.append(target)
	var chain: int = d.get("chain", 0)
	if chain > 1 and not victims.is_empty():
		var others := enemy_units(team).filter(func(e): return e != target and e.position.distance_to(at) <= 140.0)
		others.sort_custom(func(a, b): return a.position.distance_to(at) < b.position.distance_to(at))
		victims.append_array(others.slice(0, chain - 1))
	var splash: float = d.get("splash", 0.0)
	if splash > 0.0:
		for e in enemy_units(team) + enemy_towers(team):
			if e not in victims and e.position.distance_to(at) <= splash + e.radius:
				victims.append(e)
		if d.get("style") == "lob":
			add_fx("burst", at, at, d.color, splash, 0.4)
	var prev := src
	for v in victims:
		if d.get("style") == "zap":
			add_fx("bolt", prev, v.position + Vector2(0, -20), d.color, 0, 0.2)
			prev = v.position + Vector2(0, -20)
		var dmg: float = d.damage * mult
		if v.get("kind") == "enzyme":
			dmg *= d.get("vs_enzyme", 1.0)
		var key := _impact_key(d)
		if v in towers and key != "":   # para la lección del resultado
			impact[team][key] = impact[team].get(key, 0.0) + dmg
		v.take_damage(dmg)
		if d.has("buff"):
			v.apply_buff(d.buff.type, d.buff.time)
		var vd = v.get("data")          # espinas de sueño (Oppiunman): duerme a quien le pega cuerpo a cuerpo
		if vd is Dictionary and vd.has("thorns") and is_instance_valid(attacker) and attacker.attack_range <= 20.0:
			attacker.apply_buff(vd.thorns.type, vd.thorns.time)


# Colisión blanda: si dos unidades se solapan, se empujan; la grande empuja más (como Mass/CollisionRadius).
# ponytail: O(n²); con > 60 unidades, rejilla espacial.
func _separate_units() -> void:
	for i in units.size():
		for j in range(i + 1, units.size()):
			var a: Node2D = units[i]
			var b: Node2D = units[j]
			var d: Vector2 = b.position - a.position
			var min_d: float = a.radius + b.radius
			var dist := d.length()
			if dist < min_d:
				var n := d / dist if dist > 0.01 else Vector2.RIGHT
				var overlap := min_d - dist
				var wa: float = b.radius / min_d       # cuánto se mueve a
				a.position -= n * overlap * wa
				b.position += n * overlap * (1.0 - wa)


func launch_projectile(team: int, d: Dictionary, target: Node2D, from: Vector2, mult := 1.0) -> void:
	var dist := from.distance_to(target.position)
	projectiles.append({"team": team, "data": d, "target": target, "from": from, "pos": from,
		"last": target.position, "t": 0.0, "dur": maxf(dist / d.projectile.speed, 0.05), "trail": [], "mult": mult})


func _step_projectiles(delta: float) -> void:
	for p in projectiles:
		p.t += delta
		if is_instance_valid(p.target) and p.target.hp > 0:
			p.last = p.target.position + Vector2(0, -15)   # persigue al objetivo
		var k := minf(p.t / p.dur, 1.0)
		var arc: float = p.data.projectile.get("arc", 0.0)
		p.pos = p.from.lerp(p.last, k) + Vector2(0, -arc * 4.0 * k * (1.0 - k))   # parábola
		p.trail.append(p.pos)   # todo proyectil deja estela, se lee mejor de dónde viene
		if p.trail.size() > 8:
			p.trail.pop_front()
		if k >= 1.0:   # un objetivo liberado no se puede pasar a un parámetro Node2D
			apply_hit(p.data, p.team, p.target if is_instance_valid(p.target) else null, p.last, p.last, p.mult)
			if p.data.get("style") == "missile":
				add_fx("impact", p.last, p.last, p.data.projectile.color, 30, 0.3)
	projectiles = projectiles.filter(func(p): return p.t < p.dur)


# Pulso de aura: ralentiza enemigos (slow) o da escudo/vínculo a aliados.
func apply_aura(u: Node2D) -> void:
	var a: Dictionary = u.data.aura
	if a.kind == "slow":
		for e in enemy_units(u.team):
			if e.position.distance_to(u.position) <= a.radius:
				e.apply_buff("slow", a.time)
	else:
		for ally in units:
			if ally.team == u.team and ally.hp > 0 and ally.position.distance_to(u.position) <= a.radius:
				if a.kind == "bond" and ally == u:
					continue
				ally.apply_status(a.kind, a.time, u)
	add_fx("aura", u.position, u.position, u.color, a.radius, 0.5)


func _on_death(u: Node2D) -> void:
	if not u.bound:
		sound.play_event("death")
		add_fx("poof", u.position, u.position, u.color, 34, 0.45)
	var ds: Dictionary = u.data.get("death_spawn", {})
	if ds.is_empty() or u.bound:
		return
	add_fx("burst", u.position, u.position, u.color, 40, 0.4)
	for i in ds.count:
		var a: float = i * TAU / ds.count
		spawn_unit(u.position + Vector2(cos(a), sin(a) * 0.6) * 18, u.team, Progress.scaled(Cards.MINIS[ds.card], u.data.get("level", 1)))


func add_fx(kind: String, pos: Vector2, to: Vector2, col: Color, r: float, dur: float) -> void:
	fx.append({"kind": kind, "pos": pos, "to": to, "col": col, "r": r, "t": 0.0, "dur": dur})


# Victoria: activar FIRE_THRESHOLD receptores rivales (la neurona dispara). Al acabar el tiempo,
# gana quien haya activado más; igualdad = empate.
func _check_end() -> void:
	var mine := crowns(0)
	var theirs := crowns(1)
	if mine >= FIRE_THRESHOLD:
		result = "win"
	elif theirs >= FIRE_THRESHOLD:
		result = "lose"
	elif time_left <= 0.0:
		if mine == theirs and not in_overtime:
			in_overtime = true
			time_left = OVERTIME_TIME
		else:
			result = "win" if mine > theirs else ("lose" if theirs > mine else "draw")


# Puntos de un bando = receptores rivales que ha activado.
func crowns(team: int) -> int:
	return receptors.filter(func(r): return r.team != team and r.bound).size()


func score_slots(team: int) -> Array[bool]:
	var filled := crowns(team)
	var slots: Array[bool] = []
	for i in FIRE_THRESHOLD:
		slots.append(i < filled)
	return slots


func _score_point(team: int, index: int) -> Vector2:
	return Vector2(120 + SCORE_OFFSET * team + 42 * index, SCORE_RECT.get_center().y)


func gate_of(team: int) -> Node2D:
	return towers[2] if team == 1 else towers[5]


# Equipo cuya neurona contiene ese punto (dentro de la membrana interior), o -1 si está fuera.
func inside_side(y: float) -> int:
	if y < MEMBRANE[1]:
		return 1
	if y > MEMBRANE[0]:
		return 0
	return -1


# Objetivo de estructura para una unidad: mientras la compuerta rival viva, defensas (enzimas y
# compuerta); cuando cae, un receptor libre de su familia; si no hay, las enzimas que queden.
func objective_for(u: Node2D) -> Node2D:
	var enemy: int = 1 - u.team
	var fam: String = u.data.get("family", "")
	if gate_of(enemy).hp <= 0 and fam != "":
		var best: Node2D = null
		for r in receptors:
			if r.accepts(u.team, fam):
				if best == null or u.position.distance_to(r.position) < u.position.distance_to(best.position):
					best = r
		if best:
			return best
	var near: Node2D = null
	for t in enemy_towers(u.team):
		if near == null or u.position.distance_to(t.position) < u.position.distance_to(near.position):
			near = t
	return near


# El personaje entra en el receptor: lo activa y desaparece (no suelta minis).
func bind(u: Node2D, r: Node2D) -> void:
	if r.bound:
		return
	r.bound = true
	# Escalera hacia la victoria: cada receptor propio sube; los del rival bajan.
	var step: int = clampi(crowns(u.team), 1, FIRE_THRESHOLD) - 1
	if u.team == 0:
		sound.play_event("receptor", "bien", [1.0, 1.26, 1.5][step])
	else:
		sound.play_event("receptor", "mal", [0.85, 0.75, 0.67][step])
	r.bound_color = u.color
	var key := _impact_key(u.data)
	if key != "":
		impact[u.team][key] = impact[u.team].get(key, 0.0) + RECEPTOR_IMPACT
	u.bound = true
	u.hp = 0.0
	add_fx("spark", r.position, r.position, u.color, 46, 0.7)
	add_fx("signal", r.position, _score_point(u.team, step), u.color, 0, SIGNAL_TIME)   # tu progreso viaja al marcador


const SIGNAL_TIME := 0.9
const BEAT_SLOW := 1.0    # segundos entre latidos al entrar en el último minuto
const BEAT_FAST := 0.45   # y al final


# Último minuto y prórroga: un latido que se acelera cuanto menos tiempo queda.
func _step_heartbeat(delta: float) -> void:
	if time_left > 60.0 and not in_overtime:
		heart_t = 0.0
		return
	heart_t -= delta
	if heart_t <= 0.0:
		var k := clampf(time_left / 60.0, 0.0, 1.0)
		sound.play_event("heartbeat", "", lerpf(1.15, 0.95, k))
		heart_t = lerpf(BEAT_FAST, BEAT_SLOW, k)


# Cae una defensa: tu personaje más cercano reacciona con su voz, grave si es tuya,
# aguda si es del rival. ponytail: en LAN el invitado oye al personaje del anfitrión.
func react_to_fall(tower: Node2D) -> void:
	var near: Node2D = null
	for u in units:
		if u.team == 0 and u.hp > 0 and u.data.has("sprite") and (near == null or u.position.distance_to(tower.position) < near.position.distance_to(tower.position)):
			near = u
	if near:
		sound.play_event("voice", near.data.sprite.resource_path.get_file().get_basename(), 0.75 if tower.team == 0 else 1.3)


func elixir_gain(delta: float) -> float:
	var active := clampf(delta, 0.0, time_left)
	if in_overtime:
		return active * 2.0 * ELIXIR_RATE
	var normal := minf(active, maxf(time_left - 60.0, 0.0))
	return (normal + (active - normal) * 2.0) * ELIXIR_RATE


# Una geometría para validar, resaltar y situar al bot: cada enzima abre solo su carril.
func deploy_zone(team: int, lane: int) -> Rect2:
	var top: float = RIVER_Y + RIVER_H / 2 + 2 if team == 0 else MEMBRANE[1] + 12
	var bottom: float = MEMBRANE[0] - 12 if team == 0 else RIVER_Y - RIVER_H / 2 - 2
	for tower in towers:
		if tower.team != team and tower.kind == "enzyme" and tower.hp <= 0 and int(tower.position.x >= 360) == lane:
			if team == 0:
				top = tower.position.y + tower.radius + 12
			else:
				bottom = tower.position.y - tower.radius - 12
	return Rect2(lane * 360, top, 360, bottom - top)


func in_deploy_zone(pos: Vector2, team: int) -> bool:
	if pos.x < 0 or pos.x > 720:
		return false
	var zone := deploy_zone(team, 0 if pos.x < 360 else 1)
	return pos.y > zone.position.y and pos.y < zone.end.y


func play_card(slot: int, pos: Vector2, team := 0) -> bool:
	if lan.role == "client":
		if lan.submit_play(slot, pos):
			vibrate(BUZZ_PLAY)
			selected = -1
			return true
		return false
	var card: Dictionary = Cards.LIST[hand[slot]]
	if elixir < card.cost or not in_deploy_zone(pos, team):
		sound.play_event("error")
		return false
	elixir -= card.cost
	if team == 0:
		vibrate(BUZZ_PLAY)
	deploy(Progress.scaled(card, progress.levels[hand[slot]]), pos, team)
	Cards.cycle(hand, queue, slot)   # la jugada al fondo, entra la siguiente (mano garantizada)
	selected = -1
	return true


# Vida y daño de las defensas según su nivel: las del jugador, el que ha comprado; las del bot,
# el mismo que sus cartas. Se llama al crear la arena y otra vez al pulsar Jugar, porque en el
# menú se pueden comprar mejoras.
func level_defenses() -> void:
	for t in towers:
		var enemy_level: int = lan.guest_defense_level if lan.role == "host" and lan.active_match else bot_level()
		var mult: float = Progress.mult(progress.defense_level if t.team == 0 else enemy_level)
		var base: Array = t.get_meta("base")
		t.max_hp = base[0] * mult
		t.hp = t.max_hp
		t.damage = base[1] * mult


# Nivel al que juega el bot: el nivel medio del mazo del jugador, hacia abajo.
func bot_level() -> int:
	if rematch_bot_level > 0:
		return rematch_bot_level
	if not Progress.BOT_FOLLOWS:
		return 1
	var total := 0
	for i in deck:
		total += progress.levels[i]
	return total / deck.size()


# Invoca las unidades de una carta (enjambres en fila). Lo usan el jugador y el bot.
func deploy(card: Dictionary, pos: Vector2, team: int) -> void:
	var who := _card_id(card)
	sound.play_event("deploy", who)
	sound.play_event("voice", who)
	deploy_log.append([team, pos, card.name])
	if card.get("infiltrate", false):   # Anandanamius: surge delante de la compuerta rival
		var out := 1.0 if team == 0 else -1.0
		add_fx("portal", pos, pos, card.color, 26, 0.4)
		pos = Vector2(GATE_X, MEMBRANE[1 - team] + out * 60.0)
		add_fx("portal", pos, pos, card.color, 26, 0.4)
		sound.play_event("teleport")
	add_fx("wave", pos, pos, card.color, 30.0 + 10.0 * card.count, 0.5)   # polvo donde aterriza
	for i in card.count:
		spawn_unit(pos + Vector2((i - (card.count - 1) / 2.0) * card.radius * 3.0, (i % 2) * 14.0), team, card)


func spawn_unit(pos: Vector2, team := 0, card: Dictionary = Cards.LIST[0]) -> Node2D:
	var u := Unit.new()
	u.setup(card)
	u.team = team
	u.position = pos
	u.arena = self
	add_child(u)
	units.append(u)
	return u


func enemy_towers(team: int) -> Array:
	return towers.filter(func(t): return t.team != team and t.hp > 0)


# Los invisibles no se pueden apuntar.
func enemy_units(team: int) -> Array:
	return units.filter(func(u): return u.team != team and u.hp > 0 and not u.invisible)


func _unhandled_input(event: InputEvent) -> void:
	if practice_layer or swap_layer or not started:
		return
	if not (event is InputEventScreenTouch and event.pressed):
		return
	if result != "":
		_leave_lan()
		return
	var p: Vector2 = make_input_local(event).position
	if p.y > CARD_Y + card_size().y + 6:
		return   # franja de los controles de sonido
	if p.y >= CARD_Y - CARD_LIFT:
		var slot := int((p.x - HAND_X) / CARD_STEP)
		if p.x >= HAND_X and slot < 4:
			sound.play_event("select")
			selected = -1 if selected == slot else slot
	elif selected >= 0 and p.y < SCORE_RECT.position.y:
		play_card(selected, p)


# ---------- Dibujo ----------

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(-screen_off, screen_size), Color("080212"))
	# Pantallas alargadas: arriba sigue la neurona rival y abajo el panel de la mano,
	# así el sobrante parece parte del escenario y no una franja.
	draw_rect(Rect2(-screen_off.x, -screen_off.y, screen_size.x, screen_off.y), Color("2c0c36"))
	draw_rect(Rect2(-screen_off.x, BASE_SIZE.y, screen_size.x, screen_off.y), Color("1a0b33"))
	_draw_synapse()
	if selected >= 0:   # resalta dónde se puede soltar la carta
		for lane in 2:
			var zone := deploy_zone(0, lane)
			draw_rect(zone, Color(0, 0.96, 0.83, 0.07))
			draw_rect(zone, Color(0, 0.96, 0.83, 0.4), false, 2)

	_draw_score(font)
	_draw_elixir(font)
	_draw_hand(font)


# ---------- Arena = sinapsis ----------
# Arriba la terminal de la neurona rival, abajo la tuya. El río es la hendidura sináptica,
# los puentes son canales iónicos, las torres son receptores y el rey es el núcleo (tower.gd).
const TRANSMITTERS := [Color("fee440"), Color("3dffb0"), Color("00bbf9"), Color("ff7b00"), Color("ff4fd8"), Color("6c7bff")]


func _draw_synapse() -> void:
	var t := _anim_t
	draw_rect(Rect2(0, 0, 720, ARENA_H), Color("05010c"))           # hendidura (fondo)
	_draw_terminal(1, RIVER_Y - RIVER_H / 2 - 4, Color("22082f"), Color("f15bb5"))
	_draw_terminal(0, RIVER_Y + RIVER_H / 2 + 4, Color("0c1430"), Color("00f5d4"))
	for i in 36:   # neurotransmisores a la deriva por la hendidura
		var dir := 1.0 if i % 2 == 0 else -1.0
		var x := fposmod(i * 53.0 + t * (18.0 + (i % 5) * 7.0) * dir, 720.0)
		var y := RIVER_Y + sin(t * 1.3 + i * 1.7) * (RIVER_H / 2 - 4)
		var c: Color = TRANSMITTERS[i % TRANSMITTERS.size()]
		draw_circle(Vector2(x, y), 6, c * Color(1, 1, 1, 0.2))
		draw_circle(Vector2(x, y), 2.5, c)
	for team in [1, 0]:   # membrana interior: zona activa con los receptores, se cruza por la compuerta
		var my: float = MEMBRANE[team]
		var col := Color("f15bb5") if team == 1 else Color("00f5d4")
		var inside := Rect2(0, 0, 720, my) if team == 1 else Rect2(0, my, 720, ARENA_H - my)
		draw_rect(inside, col * Color(1, 1, 1, 0.05))
		for off in [-4.0, 4.0]:
			for seg in [[0.0, GATE_X - 44], [GATE_X + 44, 720.0]]:
				var pts := PackedVector2Array()
				var x: float = seg[0]
				while x <= seg[1]:
					pts.append(Vector2(x, my + off + sin(x * 0.05 + t * 2.0) * 2.0))
					x += 12.0
				draw_polyline(pts, col * Color(1, 1, 1, 0.7), 2.0)
	for x in LANES:   # canal iónico: pasillo de luz entre dos columnas de proteína
		draw_rect(Rect2(x - 26, RIVER_Y - RIVER_H / 2 - 18, 52, RIVER_H + 36), Color(0.78, 0.49, 1.0, 0.10 + 0.05 * sin(t * 3)))
		var csize: Vector2 = CANAL[0].get_size() * (96.0 / CANAL[0].get_height())
		for side in [0, 1]:
			var cx: float = x + (-1 if side == 0 else 1) * (26 + csize.x * 0.4)
			draw_texture_rect(CANAL[side], Rect2(Vector2(cx - csize.x / 2, RIVER_Y - csize.y / 2), csize), false)


# Terminal de neurona: citoplasma, vesículas y membrana doble ondulante en el borde de la hendidura.
func _draw_terminal(team: int, edge: float, fill: Color, col: Color) -> void:
	var t := _anim_t
	var inward := -1.0 if team == 1 else 1.0          # hacia dentro de la terminal
	var outer := PackedVector2Array()
	for i in 37:
		var x := i * 20.0
		outer.append(Vector2(x, edge + sin(x * 0.025 + t * 1.5 + team * 2.0) * 5.0))
	var poly := outer.duplicate()
	var far := 0.0 if team == 1 else ARENA_H
	poly.append(Vector2(720, far))
	poly.append(Vector2(0, far))
	draw_colored_polygon(poly, fill)
	for i in 10:   # vesículas sinápticas cargadas de neurotransmisores
		var span: float = absf(far - edge) - 160.0
		var vy: float = edge + inward * (90.0 + fmod(i * 89.0, span))
		var v := Vector2(40.0 + fmod(i * 137.0 + team * 61.0, 640.0), vy) + Vector2(sin(t * 0.5 + i), cos(t * 0.4 + i)) * 6.0
		var r := 12.0 + (i % 3) * 4.0
		draw_circle(v, r, col * Color(1, 1, 1, 0.04))
		draw_arc(v, r, 0, TAU, 20, col * Color(1, 1, 1, VESICLE_ALPHA * 0.6), 1.0)
		for k in 3:
			var a := t * 0.8 + k * TAU / 3 + i
			draw_circle(v + Vector2(cos(a), sin(a)) * r * 0.45, 1.5, TRANSMITTERS[(i + k) % TRANSMITTERS.size()] * Color(1, 1, 1, VESICLE_ALPHA))
	var inner := PackedVector2Array()   # bicapa lipídica: dos líneas con "cabezas" de lípido
	for p in outer:
		inner.append(p + Vector2(0, inward * 9.0))
	for line in [outer, inner]:
		draw_polyline(line, col * Color(1, 1, 1, 0.8), 2.0)
		for j in range(0, line.size(), 1):
			draw_circle(line[j], 2.5, col)


func _draw_score(font: Font) -> void:
	draw_rect(SCORE_RECT, Color("170d2a"))
	draw_rect(SCORE_RECT, Color("523268"), false, 1.5)
	var secs := int(ceil(time_left))
	var clock := ("+" if in_overtime else "") + "%d:%02d" % [secs / 60, secs % 60]
	draw_string(font, Vector2(270, 1102), clock, HORIZONTAL_ALIGNMENT_CENTER, 180, 34, Color("fee440") if in_overtime else Color.WHITE)
	for team in 2:
		var col := Color("68ffe0") if team == 0 else Color("ff88b4")
		var x := 10 if team == 0 else 620
		draw_string(font, Vector2(x, 1100), "Tú" if team == 0 else "Rival", HORIZONTAL_ALIGNMENT_CENTER, 90, 28, col)
		var slots := score_slots(team)
		for i in slots.size():
			var point := _score_point(team, i)
			if slots[i]:
				draw_circle(point, 16, Color(col, 0.16), true, -1, true)
			draw_circle(point, 11, col, slots[i], -1.0 if slots[i] else 3.0, true)


func elixir_rect() -> Rect2:
	var left := lan_leave.position.x + lan_leave.size.x + 8 if lan_leave.visible else 8.0
	var right := sound_bar.position.x if sound_bar.position.y < CARD_Y else 720.0
	return Rect2(left, 1114, right - left - 8, 36)


func _draw_elixir(font: Font) -> void:
	var area := elixir_rect()
	draw_string(font, area.position + Vector2(0, 27), str(int(elixir)), HORIZONTAL_ALIGNMENT_CENTER, 38, 26, Color("d39aff"))
	var bar := Rect2(area.position + Vector2(42, 8), Vector2(area.size.x - 42, 20))
	if in_overtime or time_left <= 60.0:
		bar.size.x -= 44
		draw_string(font, bar.end + Vector2(4, -1), "×2", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("fee440"))
	draw_rect(bar, Color("37224f"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * elixir / ELIXIR_MAX, bar.size.y)), Color("c77dff"))
	for i in range(1, int(ELIXIR_MAX)):
		var x := bar.position.x + bar.size.x * i / ELIXIR_MAX
		draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), Color("080212"), 2)


# en móviles alargados sobra una franja bajo la mano; las cartas crecen hacia ella.
# Se dejan 24 libres abajo para el gesto de inicio del teléfono.
func card_size() -> Vector2:
	return CARD_SIZE + Vector2(0, clampf(screen_off.y - 24.0, 0.0, CARD_GROW))


# con franja libre bajo la mano, el sonido baja allí con botones grandes.
# ponytail: sin franja (16:9) sigue en su fila de 36 de alto; para agrandarlo ahí haría falta un menú de pausa.
func place_sound_bar() -> void:
	var top := CARD_Y + card_size().y + 12
	var height := minf(BASE_SIZE.y + screen_off.y - 24.0 - top, 84.0)
	var roomy := height >= 74.0
	for button in [mute_button, music_button]:
		button.custom_minimum_size = Vector2(200, height) if roomy else Vector2.ZERO
		button.add_theme_font_size_override("font_size", 24 if roomy else 16)
	volume_slider.custom_minimum_size = Vector2(110, height if roomy else 34.0)
	volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sound_bar.add_theme_constant_override("separation", 16 if roomy else 4)
	sound_bar.position = Vector2(14, top) if roomy else Vector2(354, 1116)
	sound_bar.size = Vector2(692, height) if roomy else Vector2.ZERO


func _draw_hand(font: Font) -> void:
	# Siguiente carta, en pequeño
	draw_string(font, Vector2(14, CARD_Y + 14), "Sig.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, COL_TEXT)
	_draw_card(font, Cards.LIST[queue[0]], Rect2(14, CARD_Y + 22, 80, 80), false)
	for i in 4:
		var y := CARD_Y - (CARD_LIFT if selected == i else 0.0)
		_draw_card(font, Cards.LIST[hand[i]], Rect2(Vector2(HAND_X + i * CARD_STEP, y), card_size()), selected == i, progress.levels[hand[i]])


func _draw_card(font: Font, card: Dictionary, r: Rect2, is_selected: bool, level := 1) -> void:
	var affordable: bool = elixir >= card.cost
	var col: Color = card.color if affordable else Color(0.4, 0.4, 0.45)
	draw_rect(r, Color("1a0b33"))
	draw_rect(r, Color.WHITE if is_selected else col, false, 4.0 if is_selected else 2.0)
	var s := r.size.x / 140.0
	var tex: Texture2D = card.get("sprite")
	if tex:   # muñeco encajado en la carta, gris si no alcanza el elixir
		var area := Rect2(r.position + Vector2(8, 8) * s, Vector2(r.size.x - 16 * s, r.size.y - 32 * s))
		var k := minf(area.size.x / tex.get_width(), area.size.y / tex.get_height())
		var size := tex.get_size() * k
		var tint := Color.WHITE if affordable else Color(0.35, 0.35, 0.4)
		draw_texture_rect(tex, Rect2(area.get_center() - size / 2, size), false, tint)
	else:
		draw_circle(r.position + Vector2(r.size.x / 2, 56 * s), 30 * s, col)
		draw_string(font, r.position + Vector2(0, 66 * s), card.letter, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(26 * s), Color("2a0b4a"))
	if s > 0.9:
		draw_string(font, r.position + Vector2(0, r.size.y - 7), card.name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, COL_TEXT)
	if is_selected and card.family != "":
		Receptor.draw_family_badge(self, card.family, Rect2(r.position + Vector2(70, r.size.y - 48), Vector2(66, 23)))
	draw_circle(r.position + Vector2(16, 16) * s, 15 * s, Color("9b5de5"))
	draw_string(font, r.position + Vector2(1, 23 * s), str(card.cost), HORIZONTAL_ALIGNMENT_CENTER, 30 * s, int(20 * s), Color.WHITE)
	if level > 1:   # nivel de la carta, arriba a la derecha
		draw_string(font, r.position + Vector2(r.size.x - 62, 24), "Nv %d" % level, HORIZONTAL_ALIGNMENT_RIGHT, 54, 18, Color("fee440"))


# ---------- Primera partida guiada ----------

func _step_tutorial(delta: float) -> void:
	var previous := tutorial
	tutorial_hint_time = maxf(tutorial_hint_time - delta, 0.0)
	sound_tip_time = maxf(sound_tip_time - delta, 0.0)
	match tutorial:
		0:
			if selected >= 0:
				tutorial = 1
		1:
			if deploy_log.any(func(d): return d[0] == 0):
				tutorial = 2
			elif selected < 0:
				tutorial = 0
		2:
			if gate_of(1).hp <= 0:
				tutorial = 3
			elif tutorial_hint_time <= 0.0 and not sound_tip_shown:
				sound_tip_shown = true
				sound_tip_time = 6.0
		3:
			if crowns(0) >= 1:
				_end_tutorial()
	if tutorial != previous:
		tutorial_hint_time = 5.0


func _end_tutorial() -> void:
	tutorial = -1
	progress.tutorial_done = true
	progress.save()


# Lo llama fx_layer: marco que late sobre lo que hay que tocar y cartel con la instrucción.
func draw_tutorial(on: CanvasItem) -> void:
	if tutorial == 2 and sound_tip_time > 0.0:
		_draw_sound_tip(on)
		return
	if tutorial >= 2 and tutorial_hint_time <= 0.0:
		return
	var opacity := minf(tutorial_hint_time, 1.0) if tutorial >= 2 else 1.0
	var glow := Color(1, 0.9, 0.25, 0.55 + 0.45 * sin(_anim_t * 5.0))
	glow.a *= opacity
	match tutorial:
		0:
			on.draw_rect(Rect2(HAND_X - 8, CARD_Y - 8, 3 * CARD_STEP + CARD_SIZE.x + 16, card_size().y + 16), glow, false, 5.0)
		1:
			var top := RIVER_Y + RIVER_H / 2 + 2
			on.draw_rect(Rect2(8, top, 704, MEMBRANE[0] - 12 - top), glow, false, 5.0)
		2:
			on.draw_arc(gate_of(1).position, 64, 0, TAU, 48, glow, 5.0)
		3:
			for r in receptors:
				if r.team == 1 and not r.bound:
					on.draw_arc(r.position, 44, 0, TAU, 32, glow, 4.0)
	var box := Rect2(20, 410, 680, 104)
	on.draw_rect(box, Color(0.05, 0.02, 0.12, 0.9 * opacity))
	on.draw_rect(box, Color(1, 0.894, 0.251, opacity), false, 2.0)
	on.draw_multiline_string(ThemeDB.fallback_font, Vector2(30, 452), TUTORIAL[tutorial], HORIZONTAL_ALIGNMENT_CENTER, 660, 26, -1, Color(1, 1, 1, opacity))


# Lo llama fx_layer desde su _draw: esa capa va por encima de las unidades, así nada tapa el texto.
func draw_result(on: CanvasItem) -> void:
	var font := ThemeDB.fallback_font
	on.draw_rect(Rect2(-screen_off, screen_size), Color(0.03, 0.01, 0.07, 0.8))
	var text: String = {"win": "VICTORIA", "lose": "DERROTA", "draw": "EMPATE"}[result]
	var col: Color = {"win": Color("fee440"), "lose": Color("f15bb5"), "draw": COL_TEXT}[result]
	on.draw_string(font, Vector2(0, 600), text, HORIZONTAL_ALIGNMENT_CENTER, 720, 80, col)
	on.draw_string(font, Vector2(0, 670), "%d  -  %d" % [crowns(0), crowns(1)], HORIZONTAL_ALIGNMENT_CENTER, 720, 40, Color.WHITE)
	on.draw_string(font, Vector2(0, 730), "+%d monedas · Tienes %d" % [reward, progress.coins], HORIZONTAL_ALIGNMENT_CENTER, 720, 32, Color("fee440"))
	on.draw_string(font, Vector2(0, 800), "Toca para jugar otra vez", HORIZONTAL_ALIGNMENT_CENTER, 720, 28, COL_TEXT)
	on.draw_rect(Rect2(85, 1010, 550, 216), Color(0.03, 0.01, 0.07, 0.88))
	var learn := lesson()
	if learn != "":
		var box := Rect2(40, 850, 640, 150)
		on.draw_rect(box, Color(0.05, 0.02, 0.12, 0.9))
		on.draw_rect(box, Color("00f5d4"), false, 2.0)
		on.draw_multiline_string(font, Vector2(56, 890), learn, HORIZONTAL_ALIGNMENT_CENTER, 608, 24, -1, Color.WHITE)


# La partida como lección contra el bot: al perder, la carta rival clave; al ganar, la tuya;
# con su dato de ciencia. Las minis cuentan como su carta (mismo sprite).
# ponytail: ni en LAN (el invitado no lleva la cuenta) ni en empate.
func lesson() -> String:
	if result not in ["win", "lose"] or lan.role != "":
		return ""
	var weights: Dictionary = impact[0 if result == "win" else 1]
	if weights.is_empty():
		return ""
	var best: String = weights.keys().reduce(func(a, b): return a if weights[a] >= weights[b] else b)
	for card in Cards.LIST:
		if (card.has("sprite") and card.sprite.resource_path == best) or card.name == best:
			return "%s fue clave en tu %s.\n%s" % [card.name, "victoria" if result == "win" else "derrota", card.fact]
	return ""


# Controles nativos: teclado, ratón y toque, también sobre el canvas web.
func vibrate(ms: int) -> void:
	last_vibration = ms
	if DisplayServer.get_name() != "headless":
		Input.vibrate_handheld(ms)


func _buzz_for_sound(event: String, variant: String, _pitch: float) -> void:
	if event in ["destroy", "gate"]:
		vibrate(BUZZ_FALL_OWN if variant == "mal" else BUZZ_FALL_RIVAL)


# Con stretch aspect="expand" el lienzo crece hasta la pantalla real. Se centra el campo de
# 720×1280 moviendo todo el dibujo, y los menús (720×1280 en su capa) se estiran hasta los bordes.
func fit_screen(size := Vector2.ZERO) -> void:
	if size == Vector2.ZERO:
		size = get_viewport().get_visible_rect().size
	screen_size = size.max(BASE_SIZE)
	screen_off = ((screen_size - BASE_SIZE) / 2.0).floor()
	get_viewport().canvas_transform = Transform2D(0.0, screen_off)
	if practice_layer:
		practice_layer.get_node("ReceptorLesson").position = screen_off
	if ui_layer:
		ui_layer.offset = screen_off
		if music_button:
			place_sound_bar()
		for panel in [start_panel, collection, lan_lobby]:
			if panel:
				panel.position = -screen_off
				panel.size = screen_size
	queue_redraw()


func _home_button(parent: Control, id: String, caption: String, height: int, font_size: int) -> Button:
	var button := Button.new()
	button.name = id
	button.text = caption
	button.custom_minimum_size.y = height
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", font_size)
	var primary := id == "StartGame"
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(28)
	style.set_border_width_all(2)
	style.border_color = Color("6effe2") if primary else Color("7550a4")
	style.bg_color = Color("6effe2") if primary else Color("281745")
	if primary:
		style.shadow_color = Color("5effda40")
		style.shadow_size = 24
	elif id in ["LanOpen", "DefenseUp"]:
		style.bg_color = Color("1b1034")
	elif id in ["HomeMore", "DefenseInfoOpen"]:
		style.bg_color = Color.TRANSPARENT
		style.border_color = Color.TRANSPARENT
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("disabled", style)
	button.add_theme_color_override("font_disabled_color", Color("c6acd9"))
	for state in ["normal", "hover", "pressed", "focus"]:
		var ink := Color("100b25") if primary else Color("e3daf7")
		button.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", ink)
		if state == "normal":
			continue
		var active := style.duplicate() as StyleBoxFlat
		active.border_color = Color("8fffea")
		if state == "focus":
			active.draw_center = false
			active.shadow_size = 0
			active.border_color = Color.WHITE
			active.set_expand_margin_all(4)
		elif state == "hover":
			active.bg_color = Color("95ffec") if primary else Color("39225f")
		else:
			active.bg_color = Color("38d8bd") if primary else Color("502a80")
		button.add_theme_stylebox_override(state, active)
	parent.add_child(button)
	return button


func _home_label(parent: Control, caption: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label


func _home_portrait(box: VBoxContainer) -> void:
	var portrait := Control.new()
	portrait.custom_minimum_size.y = 140
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(portrait)
	var halo := GradientTexture2D.new()
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0.0, 0.42, 0.5, 0.66, 1.0])
	halo.gradient.colors = PackedColorArray([Color("311154"), Color("55278d"), Color("a855ff"), Color("4f2086"), Color("4f208600")])
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5, 0.5)
	halo.fill_to = Vector2(1, 0.5)
	portrait.draw.connect(func():
		var center := portrait.size / 2
		var radius := minf(190, center.y)
		portrait.draw_texture_rect(halo, Rect2(center - Vector2.ONE * radius * 2, Vector2.ONE * radius * 4), false)
		portrait.draw_circle(center, radius, Color("8fffea"), false, 3.0, true)
		var texture := preload("res://assets/units/dopamina.png")
		var extent := texture.get_size() * (radius / texture.get_height())
		portrait.draw_texture_rect(texture, Rect2(center - extent, extent * 2), false))


func _build_controls() -> void:
	var layer := CanvasLayer.new()
	ui_layer = layer
	add_child(layer)
	get_viewport().size_changed.connect(fit_screen)
	var bar := HBoxContainer.new()
	sound_bar = bar
	bar.position = Vector2(354, 1116)
	layer.add_child(bar)
	var mute := Button.new()
	mute_button = mute
	mute.name = "SoundMute"
	mute.toggle_mode = true
	mute.tooltip_text = "Activar o silenciar efectos de sonido"
	bar.add_child(mute)
	var on_mute := func(value: bool) -> void:
		sound.set_muted(value)
		mute.text = "Activar sonido" if value else "Silenciar"
		if progress.sound_muted != value:
			progress.sound_muted = value
			progress.save()
	mute.toggled.connect(on_mute)
	mute.set_pressed_no_signal(progress.sound_muted)
	on_mute.call(progress.sound_muted)   # aplica lo guardado
	var volume := HSlider.new()
	volume_slider = volume
	volume.name = "SoundVolume"
	volume.min_value = 0
	volume.max_value = 1
	volume.step = 0.05
	sound.set_volume(progress.volume)
	volume.value = progress.volume
	volume.custom_minimum_size = Vector2(110, 34)
	volume.tooltip_text = "Volumen de efectos"
	bar.add_child(volume)
	volume.value_changed.connect(func(value: float) -> void:
		sound.set_volume(value)
		if progress.volume != value:
			progress.volume = value
			progress.save())
	var music := Button.new()
	music_button = music
	music.name = "MusicToggle"
	music.text = "Música"
	music.toggle_mode = true
	music.tooltip_text = "Activar o apagar la música de batalla"
	bar.add_child(music)
	var on_music := func(off: bool) -> void:
		sound.set_music(not off)
		music.text = "Sin música" if off else "Música"
		if progress.music_on == off:
			progress.music_on = not off
			progress.save()
	music.toggled.connect(on_music)
	music.set_pressed_no_signal(not progress.music_on)
	on_music.call(not progress.music_on)
	for button in [mute, music]:   # mismo marco que los botones del inicio
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("281745")
			style.border_color = Color("8fffea") if state in ["hover", "focus"] else Color("7550a4")
			style.draw_center = state != "focus"
			style.set_border_width_all(2)
			style.set_corner_radius_all(14)
			style.content_margin_left = 6
			style.content_margin_right = 6
			button.add_theme_stylebox_override(state, style)
	place_sound_bar()
	lan_leave = Button.new()
	lan_leave.text = "Salir de sala"
	lan_leave.position = Vector2(6, 1114)
	lan_leave.custom_minimum_size = Vector2(138, 36)
	lan_leave.add_theme_font_size_override("font_size", 19)
	layer.add_child(lan_leave)
	lan_leave.hide()
	lan_leave.pressed.connect(_leave_lan)
	result_rematch = Button.new()
	result_rematch.text = "Revancha · Cambiar una carta"
	result_rematch.position = Vector2(110, 1026)
	result_rematch.size = Vector2(500, 84)
	result_rematch.add_theme_font_size_override("font_size", 28)
	layer.add_child(result_rematch)
	result_rematch.hide()
	result_rematch.pressed.connect(_open_rematch)
	result_practice = Button.new()
	result_practice.text = "Practicar receptores"
	result_practice.position = Vector2(110, 1130)
	result_practice.size = Vector2(500, 84)
	result_practice.add_theme_font_size_override("font_size", 32)
	layer.add_child(result_practice)
	result_practice.hide()
	result_practice.pressed.connect(_open_practice.bind(result_practice))
	if started:
		return
	start_panel = PanelContainer.new()
	start_panel.position = Vector2.ZERO
	start_panel.size = Vector2(720, 1280)
	var background := StyleBoxFlat.new()
	background.bg_color = Color("110923")
	background.content_margin_left = 48
	background.content_margin_right = 48
	start_panel.add_theme_stylebox_override("panel", background)
	layer.add_child(start_panel)
	var home := MarginContainer.new()
	var safe_top := 0
	var safe_bottom := 0
	if OS.has_feature("android"):
		var safe := DisplayServer.get_display_safe_area()
		var scale_y := get_viewport().get_stretch_transform().get_scale().y
		safe_top = ceili(safe.position.y / scale_y)
		safe_bottom = ceili((DisplayServer.screen_get_size().y - safe.end.y) / scale_y)
	home.add_theme_constant_override("margin_top", maxi(20, safe_top))
	home.add_theme_constant_override("margin_bottom", maxi(24, safe_bottom))
	start_panel.add_child(home)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 20)
	home.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	box.add_child(header)
	var purse := _home_label(header, "", 30, Color("ffd570"))
	purse.name = "Coins"
	purse.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	purse.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	purse.custom_minimum_size.x = 240
	# Antes del primer reparto, el ajuste de línea con ancho cero inflaría la altura del menú.
	purse.size.x = 240
	purse.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bonus := _home_label(header, "", 25, Color("f5dc8e"))
	bonus.name = "TimeBonus"
	var more := _home_button(header, "HomeMore", "•••", 76, 35)
	more.tooltip_text = "Copia de seguridad y créditos"
	more.accessibility_name = more.tooltip_text
	more.custom_minimum_size.x = 88
	more.size_flags_horizontal = Control.SIZE_SHRINK_END
	var title := _home_label(box, "SINAPSIS", 78, Color("6effe2"))
	title.z_index = 1  # por delante del halo
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_color_override("font_outline_color", Color("6effe2"))
	_home_portrait(box)
	_home_label(box, "Rompe la compuerta rival.\nActiva %d receptores para ganar." % FIRE_THRESHOLD, 30, Color("dcd3f2"))
	var start := _home_button(box, "StartGame", "Jugar", 102, 46)
	start.pressed.connect(func():
		started = true
		if tutorial_enabled and not progress.tutorial_done:
			tutorial = 0
		level_defenses()
		start_panel.queue_free()
		sound.play_event("select"))
	start.grab_focus()
	_home_label(box, "Contra el bot · 5 minutos", 28, Color("dcd3f2"))
	var wifi := _home_button(box, "LanOpen", "Jugar con otra persona", 86, 29)
	var learning_row := HBoxContainer.new()
	learning_row.add_theme_constant_override("separation", 16)
	box.add_child(learning_row)
	var browse := _home_button(learning_row, "CollectionOpen", "Ver cartas", 86, 30)
	var practice := _home_button(learning_row, "PracticeOpen", "Practicar", 86, 30)
	practice.pressed.connect(_open_practice.bind(practice))
	var fort := _home_button(box, "DefenseUp", "", 118, 27)
	var refresh := func():
		purse.text = "Monedas: %d" % progress.coins
		bonus.text = "+%d por volver" % time_bonus
		bonus.visible = time_bonus > 0
		var price: int = progress.defense_cost()
		fort.disabled = price < 0 or progress.coins < price
		fort.text = "Defensas · nivel %d\n" % progress.defense_level
		fort.text += "Nivel máximo" if price < 0 else "Mejorar por %d monedas · +10 %%" % price
	refresh.call()
	fort.pressed.connect(func():
		if progress.upgrade_defense():
			sound.play_event("select")
		refresh.call())
	var learn_defenses := _home_button(box, "DefenseInfoOpen", "Conoce tus defensas", 74, 27)
	defense_info = DefenseInfo.new()
	defense_info.name = "DefenseInfo"
	defense_info.progress = progress
	defense_info.sound = sound
	layer.add_child(defense_info)
	defense_info.hide()
	learn_defenses.pressed.connect(func():
		start_panel.hide()
		defense_info.show()
		defense_info.get_node("Volver").grab_focus())
	defense_info.upgraded.connect(refresh)
	defense_info.closed.connect(func():
		defense_info.hide()
		refresh.call()
		start_panel.show()
		learn_defenses.grab_focus())
	collection = CardCollection.new()
	collection.deck = deck
	collection.progress = progress
	collection.sound = sound
	layer.add_child(collection)
	browse.pressed.connect(func():
		start_panel.hide()
		collection.show_collection()
		sound.play_event("select"))
	collection.closed.connect(func():
		save_deck()
		deal()
		refresh.call()
		start_panel.show()
		browse.grab_focus())
	lan_lobby = LanLobby.new()
	lan_lobby.arena = self
	layer.add_child(lan_lobby)
	lan_lobby.back_requested.connect(_leave_lan)
	wifi.pressed.connect(func():
		start_panel.hide()
		lan_lobby.show())
	var menu := VBoxContainer.new()
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_theme_constant_override("separation", 24)
	start_panel.add_child(menu)
	menu.hide()
	var backup_open := _home_button(menu, "BackupOpen", "Copia de seguridad", 88, 30)
	var credits_open := _home_button(menu, "CreditsOpen", "Créditos y licencias", 88, 30)
	var back := _home_button(menu, "HomeMoreBack", "Volver al inicio", 88, 30)
	more.pressed.connect(func():
		home.hide()
		menu.show()
		backup_open.grab_focus())
	back.pressed.connect(func():
		menu.hide()
		home.show()
		more.grab_focus())
	backup_open.pressed.connect(func():
		menu.hide()
		start_panel.add_child(backup_page(func():
			refresh.call()
			menu.show()
			backup_open.grab_focus()))
		sound.play_event("select"))
	credits_open.pressed.connect(func():
		menu.hide()
		start_panel.add_child(credits_page(func():
			menu.show()
			credits_open.grab_focus()))
		sound.play_event("select"))


# Aviso del tutorial sobre los controles de sonido: marco que late alrededor y cartel encima.
const SOUND_TIP := "Abajo tienes el sonido: «Silenciar» quita los efectos, la barra baja su volumen y «Música» la enciende o la apaga."


func _draw_sound_tip(on: CanvasItem) -> void:
	var opacity := minf(sound_tip_time, 1.0)
	var glow := Color(1, 0.9, 0.25, (0.55 + 0.45 * sin(_anim_t * 5.0)) * opacity)
	on.draw_rect(Rect2(sound_bar.position, sound_bar.size).grow(2), glow, false, 3.0)
	var box := Rect2(20, 860, 680, 140)
	on.draw_rect(box, Color(0.05, 0.02, 0.12, 0.9 * opacity))
	on.draw_rect(box, Color(1, 0.894, 0.251, opacity), false, 2.0)
	on.draw_multiline_string(ThemeDB.fallback_font, Vector2(30, 900), SOUND_TIP, HORIZONTAL_ALIGNMENT_CENTER, 660, 26, -1, Color(1, 1, 1, opacity))


# Copia de seguridad: el progreso como un código de texto. Sirve para pasarlo a otro
# móvil, a la Web, a otra versión de la app o para recuperarlo tras reinstalar.
func backup_page(on_close: Callable, safe_top: int = -1) -> Control:
	if safe_top < 0:
		safe_top = DisplayServer.get_display_safe_area().position.y if OS.has_feature("android") else 0
	var page := VBoxContainer.new()
	page.name = "Backup"
	page.add_theme_constant_override("separation", 20)
	var top := Control.new()
	top.custom_minimum_size.y = 24 + ceilf(safe_top / get_viewport().get_stretch_transform().get_scale().y)
	page.add_child(top)
	var back := Button.new()
	back.name = "BackupBack"
	back.text = "Volver al menú"
	back.custom_minimum_size.y = 72
	back.add_theme_font_size_override("font_size", 28)
	page.add_child(back)
	var title := Label.new()
	title.text = "COPIA DE SEGURIDAD"
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("00f5d4"))
	page.add_child(title)
	var info := Label.new()
	info.text = "Tu progreso (monedas, niveles, mazo y ajustes) cabe en un código. Guárdalo en tus notas o envíatelo; pegándolo aquí lo recuperas en otro móvil, en la Web o tras reinstalar."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 24)
	page.add_child(info)
	var export := Button.new()
	export.name = "BackupExport"
	export.text = "Copiar mi código"
	export.custom_minimum_size.y = 80
	export.add_theme_font_size_override("font_size", 30)
	page.add_child(export)
	var field := LineEdit.new()
	field.name = "BackupCode"
	field.placeholder_text = "Pega aquí tu código"
	field.custom_minimum_size.y = 72
	field.add_theme_font_size_override("font_size", 22)
	field.select_all_on_focus = true
	page.add_child(field)
	var restore := Button.new()
	restore.name = "BackupImport"
	restore.text = "Restaurar desde el código"
	restore.custom_minimum_size.y = 80
	restore.add_theme_font_size_override("font_size", 30)
	page.add_child(restore)
	var status := Label.new()
	status.name = "BackupStatus"
	status.text = "Restaurar sustituye el progreso de este dispositivo."
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 22)
	status.add_theme_color_override("font_color", Color("fee440"))
	page.add_child(status)
	export.pressed.connect(func():
		field.text = progress.export_code(deck)
		DisplayServer.clipboard_set(field.text)
		status.text = "Código copiado. Si no se ha copiado solo, mantén pulsado el recuadro y cópialo."
		sound.play_event("select"))
	restore.pressed.connect(func():
		var restored = progress.import_code(field.text)
		if restored == null:
			status.text = "Ese código no es válido. Cópialo entero: empieza por %s" % Progress.CODE_PREFIX
			return
		deck.assign(restored)   # assign: la colección comparte este array
		save_deck()
		deal()
		mute_button.button_pressed = progress.sound_muted
		music_button.button_pressed = not progress.music_on
		volume_slider.value = progress.volume
		status.text = "Progreso restaurado: %d monedas y un mazo de %d cartas." % [progress.coins, deck.size()]
		sound.play_event("select"))
	back.pressed.connect(func():
		page.queue_free()
		on_close.call()
		sound.play_event("select"))
	back.grab_focus.call_deferred()
	return page


# Créditos. La licencia MIT de Godot y las de sus componentes de terceros deben acompañar
# a todo juego exportado; Engine las da completas y en sincronía con la versión que se exporta.
const CREDITS := "SINAPSIS\nCreado por D4vRAM369.\n\nCódigo bajo licencia GPL-3.0. El arte, los sonidos, la música y los personajes tienen todos los derechos reservados.\n\nLas voces, los efectos y la música se han generado con IA (ElevenLabs); las ilustraciones, con ayuda de IA.\n\nCódigo fuente: github.com/D4vRAM369/Sinapsis"


func credits_text() -> String:
	var text := CREDITS + "\n\n— Hecho con Godot Engine —\n\n" + reflow(Engine.get_license_text())
	text += "\n\n— Componentes de terceros incluidos en Godot —"
	for info in Engine.get_copyright_info():
		text += "\n\n" + info.name
		for part in info.parts:
			text += "\n© " + ", ".join(part.copyright) + " · " + part.license
	var licenses := Engine.get_license_info()
	for name in licenses:
		text += "\n\n— Licencia %s —\n\n%s" % [name, reflow(licenses[name])]
	return text


# Las licencias vienen cortadas a ~80 columnas; en un móvil ese corte deja frases partidas.
# Une cada línea larga con la siguiente si esta continúa la frase.
# ponytail: heurística por longitud; una lista con líneas largas sin sangría se uniría.
func reflow(src: String) -> String:
	var lines := src.split("\n")
	var out := ""
	for i in lines.size():
		out += lines[i]
		if i == lines.size() - 1:
			break
		var next := lines[i + 1]
		var joins := lines[i].length() >= 50 and next != "" and next[0] != " " and next[0] != "\t" \
			and not next.begins_with("-") and not next.begins_with("*") and not next.begins_with("(") and not next.begins_with("Copyright")
		out += " " if joins else "\n"
	return out


# safe_top: píxeles de pantalla tapados arriba (cámara, muesca); -1 = preguntar al sistema.
func credits_page(on_close: Callable, safe_top: int = -1) -> Control:
	if safe_top < 0:
		safe_top = DisplayServer.get_display_safe_area().position.y if OS.has_feature("android") else 0
	var page := VBoxContainer.new()
	page.name = "Credits"
	page.add_theme_constant_override("separation", 16)
	var top := Control.new()
	top.custom_minimum_size.y = 24 + ceilf(safe_top / get_viewport().get_stretch_transform().get_scale().y)
	page.add_child(top)
	var back := Button.new()
	back.name = "CreditsBack"
	back.text = "Volver al menú"
	back.custom_minimum_size.y = 72
	back.add_theme_font_size_override("font_size", 28)
	page.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12   # como la colección: arrastrar con el dedo desplaza, tocar no
	page.add_child(scroll)
	var pad := MarginContainer.new()   # aire entre el texto y la barra de desplazamiento
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 20)
	scroll.add_child(pad)
	var text := Label.new()
	text.name = "CreditsText"
	text.text = credits_text()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_size_override("font_size", 20)
	pad.add_child(text)
	var bottom := Control.new()
	bottom.custom_minimum_size.y = 24
	page.add_child(bottom)
	back.pressed.connect(func():
		page.queue_free()
		on_close.call()
		sound.play_event("select"))
	back.grab_focus.call_deferred()
	return page


# La práctica tiene su propia capa: al cerrarla se recuperan el menú o el resultado y su foco.
func _open_practice(origin: Button) -> void:
	if practice_layer or lan.role != "" or lan_match_played or (started and result == ""):
		return
	ui_layer.hide()
	practice_layer = CanvasLayer.new()
	add_child(practice_layer)
	var background := ColorRect.new()
	background.color = COL_BG
	practice_layer.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var challenge := ReceptorLesson.new()
	challenge.name = "ReceptorLesson"
	challenge.position = screen_off
	challenge.closed.connect(func():
		practice_layer.hide()
		practice_layer.queue_free()
		practice_layer = null
		ui_layer.show()
		origin.grab_focus(), CONNECT_ONE_SHOT)
	practice_layer.add_child(challenge)


func _open_rematch() -> void:
	if swap_layer or result == "" or lan.role != "" or lan_match_played or bot == null:
		return
	ui_layer.hide()
	swap_layer = CanvasLayer.new()
	add_child(swap_layer)
	swap_picker = RematchPicker.new()
	swap_picker.deck = deck.duplicate()
	swap_picker.cancelled.connect(func():
		swap_layer.queue_free()
		swap_layer = null
		swap_picker = null
		ui_layer.show()
		result_rematch.grab_focus())
	swap_picker.play_requested.connect(func(next_deck: Array):
		var opening: Dictionary = opponent_opening if not opponent_opening.is_empty() else rematch_bot_data
		get_tree().root.set_meta("sinapsis_rematch", {"deck": next_deck, "bot": opening, "level": bot_level(), "progress": progress})
		get_tree().reload_current_scene())
	swap_layer.add_child(swap_picker)


func start_lan_match() -> void:
	sound_bar.show()
	result_practice.hide()
	result_rematch.hide()
	bot_enabled = false
	bot = null
	tutorial = -1
	time_left = MATCH_TIME
	in_overtime = false
	elixir = 5.0
	result = ""
	reward = 0
	lan_match_played = true
	level_defenses()
	if is_instance_valid(start_panel):
		start_panel.hide()
	if is_instance_valid(lan_lobby):
		lan_lobby.hide()
	lan_leave.show()
	started = true


func _on_lan_status(message: String) -> void:
	if is_instance_valid(lan_lobby):
		lan_lobby.set_status(message)


func _leave_lan() -> void:
	if lan.role == "host" and lan.active_match and result != "" and not lan.result_delivered:
		return   # el invitado confirma el resultado antes de cerrar la sala
	lan.close()
	get_tree().reload_current_scene()


func _network_sound(event: String, variant: String, pitch: float) -> void:
	if lan.role != "host" or not lan.active_match:
		return
	_network_sound_id += 1
	network_events.append({"id": _network_sound_id, "event": event, "variant": variant, "pitch": pitch})
	if network_events.size() > 32:
		network_events.pop_front()


func network_snapshot() -> Dictionary:
	return network_view.capture(self)


func apply_network_snapshot(state: Dictionary) -> void:
	network_view.apply(self, state)
