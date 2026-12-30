# Partida: arena, torres, elixir, mano de cartas, reloj y resultado.
# Un solo reloj: step(delta) mueve todo (torres y unidades), así el test puede simular la partida.
extends Node2D

const SynergyFx = preload("res://synergy_fx.gd")
const SynergyPage = preload("res://synergy_page.gd")
const SynergyTour = preload("res://synergy_tour.gd")
const WelcomePage = preload("res://welcome_page.gd")
const Nmda = preload("res://nmda.gd")
var nmda := Nmda.new()
const Synergies = preload("res://synergies.gd")
var synergies := Synergies.new()
var synergy_page: NeonPage       # lecciones, recorrido o bienvenida: solo una a la vez
var notice := {}                 # paso de SynergyTour que se está nombrando en la partida
var notice_t := 0.0
var met := []                 # sinergias ya nombradas en esta partida; la escena nueva la vacía
const NOTICE_TIME := 5.0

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
const PauseMenu = preload("res://pause_menu.gd")
const ResultScreen = preload("res://result_screen.gd")
const Progress = preload("res://progress.gd")
const LanSession = preload("res://lan_session.gd")
const LanLobby = preload("res://lan_lobby.gd")
const NeonPage = preload("res://neon_page.gd")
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
const GATE_HALF := 30.0                  # medio hueco: se cruza por todo él, no por una línea
const RECEPTOR_Y := {0: 1018.0, 1: 62.0}
const FAMILIES := ["dopamina", "serotonina", "gaba", "glutamato", "opioide", "cannabinoide"]
const RECEPTOR_X := [70.0, 186.0, 302.0, 418.0, 534.0, 650.0]
const FIRE_THRESHOLD := Receptor.FIRE_THRESHOLD   # receptores activados para que la neurona dispare
const ELIXIR_MAX := 10.0
const ELIXIR_RATE := 1.0 / 2.2   # doble durante los últimos 60 s
const HAND_X := 110.0
const CARD_STEP := 152.0
const CARD_SIZE := Vector2(140, 104)     # mínimo; card_size() la agranda si sobra pantalla
const CARD_GROW := 56.0                  # tope: a 160 de alto el dibujo ya ocupa todo el ancho
const CARD_Y := 1168.0
const CARD_LIFT := 14.0
const SWAP_TIME := 10.0                 # segundos de partida entre dos cambios de carta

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
const SCORE_RECT := Rect2(0, 1070, 636, 40)   # a su derecha va el botón de pausa
const SCORE_OFFSET := 312.0   # distancia de un punto al mismo punto del otro bando
var hand: Array = []             # índices de Cards.LIST en la mano (4)
var queue: Array = []            # el resto del mazo; queue[0] es la siguiente
var deck: Array = range(Cards.DECK_SIZE)   # índices de Cards.LIST que forman el mazo del jugador
var deck_size := Cards.DECK_SIZE   # 8, 12, 16 o 0 = todas
var decks := {}                    # tamaño → último mazo montado con ese tamaño; lo comparte la colección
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
var pause_button: Button
var pause_menu: PauseMenu
var result_screen: ResultScreen
var abandoned := false          # la partida acabó abandonándola: derrota sin monedas
var selected := -1               # hueco de la mano seleccionado
var _selected_at := 0.0          # cuándo se eligió (reloj _anim_t): un doble toque no debe cambiarla
var swap_wait := 0.0             # lo que falta para poder cambiar otra carta
var result := ""                 # "" en juego · "win" · "lose" · "draw"
var draw_order: Array = []       # las mismas unidades, de detrás a delante
var projectiles: Array = []      # {team, data, target, from, pos, last, t, dur, trail}
var fx: Array = []               # efectos visuales cortos {kind, pos, to, col, r, t, dur}
var _anim_t := 0.0               # reloj solo para animar el fondo
var _elixir_seen := 0            # último número dibujado, para el destello al ganar un punto
var _elixir_pop := -1.0          # cuándo empezó ese destello (reloj _anim_t)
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
	drop_locked()
	var pending = get_tree().root.get_meta("sinapsis_rematch", {})
	if pending is Dictionary and not pending.is_empty():
		get_tree().root.remove_meta("sinapsis_rematch")
		progress = pending.progress
		deck.assign(pending.deck)
		rematch_bot_data = pending.bot
		rematch_bot_level = pending.level
		started = true
		tutorial_enabled = false
	var replay = get_tree().root.get_meta("sinapsis_play_again", {})
	if replay is Dictionary and not replay.is_empty():
		get_tree().root.remove_meta("sinapsis_play_again")
		progress = replay.progress
		deck.assign(replay.deck)   # el de la partida que acaba, también si venía de «Cambiar una carta»
		started = true
		if tutorial_enabled and not progress.tutorial_done:
			tutorial = 0
	time_bonus = progress.collect_time(int(Time.get_unix_time_from_system()))
	apply_language()
	_build_controls()
	if not started and not ephemeral:
		_first_steps()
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


# ---------- Idioma: el español del código es la clave; el inglés sale de i18n/en.po ----------

# Manda el elegido a mano. Si no hay, español solo con el dispositivo en español.
static func locale_for(chosen: String, device: String) -> String:
	if chosen != "":
		return chosen
	return "es" if device == "es" else "en"


func apply_language() -> void:
	# Los tests comparan textos en español: sin ventana no cuenta el idioma del equipo.
	var device := "es" if DisplayServer.get_name() == "headless" else OS.get_locale_language()
	TranslationServer.set_locale(locale_for(progress.language, device))


# Lo escrito tal cual en un botón o etiqueta cambia solo; lo compuesto con tr() necesita rehacer el menú.
func set_language(code: String) -> void:
	progress.language = code
	progress.save()
	apply_language()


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
	cfg.set_value("mazo", "tamano", deck_size)
	cfg.set_value("mazo", "mazos", decks)
	Progress.write_safely(cfg, deck_path)


# Un guardado ausente, roto o de otra versión del juego se ignora: queda el mazo que había.
func load_deck() -> void:
	var cfg := Progress.read_safely(deck_path)
	if cfg == null:
		return
	var saved = cfg.get_value("mazo", "cartas", [])
	if Progress.valid_deck(saved):
		deck.assign(saved)   # assign y no "=": la colección comparte este mismo array
		deck_size = Cards.deck_size_for(deck.size())
		var size = cfg.get_value("mazo", "tamano", deck_size)
		if size is int and (size == 0 or (size in Cards.DECK_SIZES and deck.size() <= size)):
			deck_size = size
	decks.clear()
	var others = cfg.get_value("mazo", "mazos", {})
	if others is Dictionary:
		for size in Cards.DECK_SIZES:
			var other = others.get(size)
			if Progress.valid_deck(other) and other.size() <= size:
				decks[size] = other


# Un mazo con cartas que este jugador no tiene (guardado de otro sitio) se queda con las suyas.
func drop_locked() -> void:
	var own := deck.filter(progress.is_unlocked)
	deck.assign(own if own.size() >= Cards.DECK_SIZE else range(Cards.DECK_SIZE))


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
	mat.set_shader_parameter("team_color", Unit.TEAM[team])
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
	var playing := started and result == ""
	sound.sync_music(playing)
	pause_button.visible = playing
	if not playing:
		pause_menu.close()   # también si la sala termina o se corta con el menú abierto
		return
	if pause_menu.visible and lan.role == "":   # en sala la partida es de dos: el menú no la para
		return
	if lan.role == "client":
		network_view.advance(self, delta)
		return
	if tutorial >= 0:
		_step_tutorial(delta)
		if tutorial == 0 or tutorial == 1:   # la partida espera a tu primera carta: solo sube el elixir
			elixir = minf(elixir + elixir_gain(delta), ELIXIR_MAX)
			return
	notice_t = maxf(notice_t - delta, 0.0)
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
	swap_wait = maxf(swap_wait - delta, 0.0)
	time_left = maxf(time_left - delta, 0.0)
	_step_heartbeat(delta)
	nmda.advance(delta)
	synergies.advance()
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
	draw_order = Unit.stack(draw_order, units)
	Unit.spread(units, delta)
	_check_end()
	if result != "":
		_finish_match()
	elif int(ceil(time_left)) != previous_second and time_left <= 10.0:
		sound.play_event("countdown")


func _finish_match() -> void:
	if abandoned:   # sin monedas, y la partida guiada queda pendiente para la próxima
		tutorial = -1
		progress.forfeit()
	else:
		if tutorial >= 0:   # acabar la primera partida cuenta como tutorial visto, se haya completado o no
			_end_tutorial()
		reward = progress.reward(result)
	show_result()
	sound.play_event(result)
	if lan.role == "host":
		lan.finish()


func show_result() -> void:
	var in_room: bool = lan.role != "" or lan_match_played
	var rival_recs := receptors.filter(func(r): return r.team == 1)
	var lit_fams: Array[String] = []
	var off_fams: Array[String] = []
	for r in rival_recs:
		if r.bound:
			lit_fams.append(r.family)
		else:
			off_fams.append(r.family)
	var rec_families: Array[String] = []
	var rec_states: Array[bool] = []
	for fam in lit_fams:
		if rec_families.size() < 3:
			rec_families.append(fam)
			rec_states.append(true)
	for fam in off_fams:
		if rec_families.size() < 3:
			rec_families.append(fam)
			rec_states.append(false)
	var contextual: bool = not in_room and gate_of(1).hp <= 0 and crowns(0) == 0
	result_screen.open({
		"result": result,
		"abandoned": abandoned,
		"card": key_card(),
		"receptor_families": rec_families,
		"receptor_states": rec_states,
		"reward": reward,
		"total_coins": progress.coins,
		"new_card": Cards.LIST[progress.new_card] if progress.new_card >= 0 else {},
		"next_card": Cards.LIST[progress.pending()[0]] if not progress.pending().is_empty() else {},
		"wins_left": progress.wins_left(progress.pending()[0]) if not progress.pending().is_empty() else 0,
		"in_room": in_room,
		"can_rematch": not in_room and bot != null,
		"contextual_practice": contextual,
	})


func play_again() -> void:
	if lan.role != "" or lan_match_played:
		_leave_lan()
		return
	get_tree().root.set_meta("sinapsis_play_again", {"progress": progress, "deck": deck.duplicate()})
	get_tree().reload_current_scene()


# ---------- Pausa ----------

func open_pause() -> void:
	if started and result == "" and not pause_menu.visible:
		selected = -1
		pause_menu.open(lan.role != "")


func _leave_match() -> void:
	if lan.role != "":
		_leave_lan()
		return
	abandoned = true
	result = "lose"
	pause_menu.close()
	_finish_match()


# Botón o gesto Atrás de Android: vuelve a la pantalla anterior; en partida abre o cierra la pausa.
func go_back() -> void:
	if synergy_page:
		synergy_page.back.pressed.emit()
	elif practice_layer:
		practice_layer.get_node("ReceptorLesson").closed.emit()
	elif swap_layer:
		swap_picker.cancelled.emit()
	elif pause_menu.visible:
		pause_menu.back()
	elif result != "":
		_leave_lan()
	elif started:
		open_pause()
	elif collection.visible:
		collection.back.pressed.emit()
	elif defense_info.visible:
		defense_info.closed.emit()
	elif lan_lobby.visible:
		_leave_lan()
	else:
		for id in ["BackupBack", "CreditsBack", "HomeMoreBack"]:
			var back := start_panel.find_child(id, true, false) as Button
			if back and back.is_visible_in_tree():
				back.pressed.emit()
				return
		get_tree().quit()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and lan.role == "":
		open_pause()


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
		add_fx("heal", Unit.seen(u), Unit.seen(u), d.color, h, 0.5)
	var muzzle: Vector2 = Unit.seen(u) + Vector2(0, -30)   # solo se ve; el tiempo de vuelo usa la posición real
	var at: Vector2 = Unit.seen(target)
	if d.has("projectile"):
		launch_projectile(u.team, d, target, u.position + Vector2(0, -30), mult)
		projectiles.back().from = muzzle
		return
	match u.style:
		"whip": add_fx("arc", muzzle, at + Vector2(0, -10), d.color, 0, 0.18)
		"bash": add_fx("wave", at, at, d.color, 45, 0.3)
		"slam": add_fx("ring", at, at, d.color, d.get("splash", 50.0), 0.45)
		"lull": add_fx("crescent", at, at, d.color, 0, 0.5)
		"float": add_fx("wave", at, at, d.color, 35, 0.4)
		"cheer", "dash", "smash": add_fx("wave", at, at, d.color, 30 if mult == 1.0 else 55, 0.25)
		"yawn": add_fx("crescent", at, at, d.color, 0, 0.5)
		"phase": add_fx("portal", at, at, d.color, 22, 0.3)
	apply_hit(d, u.team, target, target.position, muzzle, mult, u)


# Daño + área + cadena + efectos sobre los objetivos alcanzados.
func apply_hit(d: Dictionary, team: int, target: Node2D, at: Vector2, src: Vector2, mult := 1.0, attacker: Node2D = null) -> void:
	sound.play_event("impact", _card_id(d))
	var victims: Array = []
	if is_instance_valid(target) and target.hp > 0:
		victims.append(target)
	var chain: int = d.get("chain", 0)
	if chain > 1 and not victims.is_empty():
		var others := enemy_units(team).filter(func(e): return e != target and e.position.distance_to(at) <= Nmda.RANGE)
		others.sort_custom(func(a, b): return a.position.distance_to(at) < b.position.distance_to(at))
		victims.append_array(others.slice(0, chain - 1))
		synergies.stop_ray(self, d, victims)
	var splash: float = d.get("splash", 0.0)
	if splash > 0.0:
		for e in enemy_units(team) + enemy_towers(team):
			if e not in victims and e.position.distance_to(at) <= splash + e.radius:
				victims.append(e)
		if d.get("style") == "lob":
			add_fx("burst", at, at, d.color, splash, 0.4)
	nmda.resolve(self, d, team, victims, at, mult)
	var prev := src
	for v in victims:
		if d.get("style") == "zap":
			add_fx("bolt", prev, Unit.seen(v) + Vector2(0, -20), d.color, 0, 0.2)
			prev = Unit.seen(v) + Vector2(0, -20)
		if d.get("name") == "Glutamato" and synergies.feed(self, v, src):
			continue
		var dmg: float = d.damage * mult
		if v != target:
			dmg *= d.get("chain_damage", 1.0)
		if v.get("kind") == "enzyme":
			dmg *= d.get("vs_enzyme", 1.0)
		var key := _impact_key(d)
		if v in towers and key != "":   # para la lección del resultado
			impact[team][key] = impact[team].get(key, 0.0) + dmg
		v.take_damage(dmg)
		if d.has("buff"):
			var duration: float = d.buff.time
			if d.get("name") == "GABA" and v in units and v.team != team:
				for ally in units:
					if ally.team == team and ally.hp > 0 and ally.data.get("name") == "Diazepino" and ally.position.distance_to(v.position) <= ally.data.aura.radius:
						duration += ally.data.aura.gaba_bonus
						v.brake_t = duration
						meet("gaba_brake", team)
						add_fx("gaba_brake", Unit.seen(v), Unit.seen(v), Color.WHITE, 0, SynergyFx.DURATION)
						break  # varias auras no acumulan el bonus
			if not synergies.blocks_stun(self, d, v, src):
				v.apply_buff(d.buff.type, duration)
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
		"last": target.position, "t": 0.0, "dur": maxf(dist / d.projectile.speed, 0.05), "trail": [], "mult": mult, "shift": 0.0})


func _step_projectiles(delta: float) -> void:
	for p in projectiles:
		p.t += delta
		if is_instance_valid(p.target) and p.target.hp > 0:
			p.last = p.target.position + Vector2(0, -15)   # persigue al objetivo
			p.shift = Unit.seen(p.target).x - p.target.position.x   # y vuela hacia donde se le ve
		var k := minf(p.t / p.dur, 1.0)
		var arc: float = p.data.projectile.get("arc", 0.0)
		p.pos = p.from.lerp(p.last + Vector2(p.shift, 0), k) + Vector2(0, -arc * 4.0 * k * (1.0 - k))   # parábola
		p.trail.append(p.pos)   # todo proyectil deja estela, se lee mejor de dónde viene
		if p.trail.size() > 8:
			p.trail.pop_front()
		if k >= 1.0:   # un objetivo liberado no se puede pasar a un parámetro Node2D
			apply_hit(p.data, p.team, p.target if is_instance_valid(p.target) else null, p.last, p.last, p.mult)
			if p.data.get("style") == "missile":
				add_fx("impact", p.pos, p.pos, p.data.projectile.color, 30, 0.3)
	projectiles = projectiles.filter(func(p): return p.t < p.dur)


# Pulso de aura: ralentiza enemigos (slow) o da escudo/vínculo a aliados.
func apply_aura(u: Node2D) -> void:
	var a: Dictionary = u.data.aura
	if a.kind == "slow":
		for e in enemy_units(u.team):
			if e.position.distance_to(u.position) <= a.radius:
				e.apply_buff("slow", a.time)
				if u.data.get("name") == "Adenosina":
					e.adenosine_t = a.time
	else:
		for ally in units:
			if ally.team == u.team and ally.hp > 0 and ally.position.distance_to(u.position) <= a.radius:
				if a.kind == "bond" and ally == u:
					continue
				if u.data.get("name") == "Cafeína" and ally.adenosine_t > 0.0:
					meet("wake_clock", u.team)
					add_fx("wake_clock", Unit.seen(ally), Unit.seen(ally), Color.WHITE, 0, SynergyFx.DURATION)
				ally.apply_status(a.kind, a.time, u)
				synergies.protect(u, ally)
	add_fx("aura", Unit.seen(u), Unit.seen(u), u.color, a.radius, 0.5)


func _on_death(u: Node2D) -> void:
	if not u.bound:
		sound.play_event("death")
		add_fx("poof", Unit.seen(u), Unit.seen(u), u.color, 34, 0.45)
	var ds: Dictionary = u.data.get("death_spawn", {})
	if ds.is_empty() or u.bound:
		return
	add_fx("burst", Unit.seen(u), Unit.seen(u), u.color, 40, 0.4)
	for i in ds.count:
		var a: float = i * TAU / ds.count
		var child := spawn_unit(u.position + Vector2(cos(a), sin(a) * 0.6) * 18, u.team, Progress.scaled(Cards.MINIS[ds.card], u.data.get("level", 1)))
		if i == 0:
			synergies.remember(self, u, child)


# En cada partida, la primera vez que el jugador logra una sinergia se la nombra sin parar el juego.
# La partida guiada ya tiene sus carteles: ahí no avisa.
# ponytail: si coincide con otro aviso no se apunta y saldrá la próxima vez que ocurra. En sala solo avisa al anfitrión.
func meet(kind: String, team: int) -> void:
	if team != 0 or notice_t > 0.0 or tutorial >= 0 or kind in met:
		return
	for data in SynergyTour.STEPS:
		if data.fx == kind:
			notice = data
			notice_t = NOTICE_TIME
			met.append(kind)


const NOTICE_BOX := Rect2(20, 400, 680, 124)
const NOTICE_TEXT := 540.0


func draw_notice(on: CanvasItem) -> void:
	if notice_t <= 0.0:
		return
	var opacity := minf(minf(notice_t, (NOTICE_TIME - notice_t) * 4.0), 1.0)
	on.draw_rect(NOTICE_BOX, Color(0.05, 0.02, 0.12, 0.92 * opacity))
	on.draw_rect(NOTICE_BOX, Color(1, 0.894, 0.251, opacity), false, 2.0)
	var art: Texture2D = Cards.LIST[notice.card].sprite
	var extent := art.get_size() * (100.0 / maxf(art.get_width(), art.get_height()))
	on.draw_texture_rect(art, Rect2(NOTICE_BOX.position + Vector2(64, 62) - extent / 2, extent), false, Color(1, 1, 1, opacity))
	var font := ThemeDB.fallback_font
	on.draw_string(font, NOTICE_BOX.position + Vector2(126, 36), tr("Sinergia: %s") % tr(notice.title), HORIZONTAL_ALIGNMENT_LEFT, NOTICE_TEXT, 26, Color(1, 0.855, 0.447, opacity))
	on.draw_multiline_string(font, NOTICE_BOX.position + Vector2(126, 70), tr(notice.win), HORIZONTAL_ALIGNMENT_LEFT, NOTICE_TEXT, 24, -1, Color(1, 1, 1, opacity))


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
	if gate_of(enemy).hp <= 0 and fam != "" and not (u.is_gas() and u.data.has("condense")):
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


# Cambiar una carta: la elegida va al fondo de la cola y entra la siguiente. Gratis, cada SWAP_TIME.
func can_swap() -> bool:
	return started and result == "" and swap_wait <= 0.0 and not _guided()


func _guided() -> bool:   # primeros pasos del tutorial: la primera carta se juega, no se cambia
	return tutorial == 0 or tutorial == 1


# Zona del botón «Cambiar»: la mitad de abajo de la carta elegida, más alta que lo pintado para acertar con el dedo.
func swap_rect(slot: int) -> Rect2:
	var size := card_size()
	return Rect2(HAND_X + slot * CARD_STEP, CARD_Y - CARD_LIFT + size.y * 0.5, size.x, size.y * 0.5 + CARD_LIFT)


func swap_card(slot: int) -> bool:
	if not can_swap() or slot < 0 or slot >= hand.size():
		sound.play_event("error")
		return false
	if lan.role == "client":
		if not lan.submit_swap(slot):
			return false
	else:
		Cards.cycle(hand, queue, slot)
		swap_wait = SWAP_TIME
	sound.play_event("select")
	selected = -1
	return true


# Vida y daño de las defensas según su nivel: las del jugador, el que ha comprado; las del bot,
# el mismo que sus cartas. Se llama al crear la arena y otra vez al pulsar Jugar, porque en el
# menú se pueden comprar mejoras.
func level_defenses() -> void:
	for t in towers:
		var enemy_level: int = lan.guest_defense_level if lan.role == "host" and lan.active_match else Progress.bot_follow(progress.defense_level)
		var mult: float = Progress.mult(progress.defense_level if t.team == 0 else enemy_level)
		var base: Array = t.get_meta("base")
		t.max_hp = base[0] * mult
		t.hp = t.max_hp
		t.damage = base[1] * mult


# Nivel de las cartas del bot: sigue al nivel medio del mazo del jugador, hacia abajo.
func bot_level() -> int:
	if rematch_bot_level > 0:
		return rematch_bot_level
	var total := 0
	for i in deck:
		total += progress.levels[i]
	return Progress.bot_follow(total / deck.size())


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


# A los invisibles y a los que aún son gas no se les puede apuntar.
func enemy_units(team: int) -> Array:
	return units.filter(func(u): return u.team != team and u.hp > 0 and not u.invisible and not u.is_gas())


func _unhandled_input(event: InputEvent) -> void:
	if practice_layer or swap_layer or pause_menu.visible or not started:
		return
	if not (event is InputEventScreenTouch and event.pressed):
		return
	if result != "":
		return   # fuera de los botones no hace nada (la animación la salta result_screen)
	var p: Vector2 = make_input_local(event).position
	if p.y > CARD_Y + card_size().y + 6:
		return   # franja libre bajo la mano, junto al gesto de inicio
	if p.y >= CARD_Y - CARD_LIFT:
		var slot := int((p.x - HAND_X) / CARD_STEP)
		if selected >= 0 and not _guided() and swap_rect(selected).has_point(p):
			if _anim_t - _selected_at > 0.25:
				swap_card(selected)
		elif p.x >= HAND_X and slot < 4:
			sound.play_event("select")
			selected = -1 if selected == slot else slot
			_selected_at = _anim_t
		elif p.x < HAND_X and selected >= 0:
			swap_card(selected)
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
	_draw_terminal(1, RIVER_Y - RIVER_H / 2 - 4, Color("2a0716"), Unit.TEAM[1])
	_draw_terminal(0, RIVER_Y + RIVER_H / 2 + 4, Color("0c1430"), Unit.TEAM[0])
	for i in 36:   # neurotransmisores a la deriva por la hendidura
		var dir := 1.0 if i % 2 == 0 else -1.0
		var x := fposmod(i * 53.0 + t * (18.0 + (i % 5) * 7.0) * dir, 720.0)
		var y := RIVER_Y + sin(t * 1.3 + i * 1.7) * (RIVER_H / 2 - 4)
		var c: Color = TRANSMITTERS[i % TRANSMITTERS.size()]
		draw_circle(Vector2(x, y), 6, c * Color(1, 1, 1, 0.2))
		draw_circle(Vector2(x, y), 2.5, c)
	for team in [1, 0]:   # membrana interior: zona activa con los receptores, se cruza por la compuerta
		var my: float = MEMBRANE[team]
		var col: Color = Unit.TEAM[team]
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
	draw_string(font, Vector2(228, 1102), clock, HORIZONTAL_ALIGNMENT_CENTER, 180, 34, Color("fee440") if in_overtime else Color.WHITE)
	for team in 2:
		var col := (Unit.TEAM[team] as Color).lightened(0.35)
		var x := 10 if team == 0 else 538
		draw_string(font, Vector2(x, 1100), tr("Tú") if team == 0 else tr("Rival"), HORIZONTAL_ALIGNMENT_CENTER, 90, 28, col)
		var slots := score_slots(team)
		for i in slots.size():
			var point := _score_point(team, i)
			if slots[i]:
				draw_circle(point, 16, Color(col, 0.16), true, -1, true)
			draw_circle(point, 11, col, slots[i], -1.0 if slots[i] else 3.0, true)


func elixir_rect() -> Rect2:
	return Rect2(8, 1114, SCORE_RECT.size.x - 14, 36)


# Barra E3 · Líquido: un tubo con fluido, el número en un disco como el coste de las cartas,
# borde amarillo con lo que cuesta la carta elegida y turquesa al llenarse (ya se desperdicia elixir).
func elixir_bar() -> Rect2:
	var area := elixir_rect()
	var bar := Rect2(area.position + Vector2(46, 4), Vector2(area.size.x - 46, 28))
	if in_overtime or time_left <= 60.0:
		bar.size.x -= 44   # sitio para «×2»
	return bar


# Parte de la barra (0 a 1) que cuesta la carta elegida.
func elixir_need() -> float:
	if selected < 0 or selected >= hand.size():
		return 0.0
	return Cards.LIST[hand[selected]].cost / ELIXIR_MAX


# Contorno del líquido: el tubo recortado por una superficie que ondula.
func liquid_shape(bar: Rect2, amount: float, t: float) -> PackedVector2Array:
	if amount <= 0.0:
		return PackedVector2Array()
	var r := bar.size.y / 2.0
	var tube := PackedVector2Array()
	for i in 13:
		tube.append(Vector2(bar.position.x + r, bar.position.y + r) + Vector2.from_angle(PI / 2 + PI * i / 12.0) * r)
	for i in 13:
		tube.append(Vector2(bar.end.x - r, bar.position.y + r) + Vector2.from_angle(-PI / 2 + PI * i / 12.0) * r)
	if amount >= ELIXIR_MAX:
		return tube
	var level := bar.position.x + bar.size.x * amount / ELIXIR_MAX
	var fluid := PackedVector2Array([Vector2(bar.position.x - 9, bar.end.y + 1), Vector2(bar.position.x - 9, bar.position.y - 1)])
	var wave := minf(2.5, minf(level - bar.position.x, bar.end.x - level) * 0.5)   # se calma junto a los extremos
	for i in 9:
		fluid.append(Vector2(level + sin(i * 0.7 + t * 5.0) * wave, bar.position.y - 1 + (bar.size.y + 2) * i / 8.0))
	var cut := Geometry2D.intersect_polygons(tube, fluid)
	return cut[0] if not cut.is_empty() else PackedVector2Array()


func _tube(rect: Rect2, fill: Color, border := Color.TRANSPARENT, width := 0, glow := Color.TRANSPARENT) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.draw_center = fill.a > 0.0
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(int(rect.size.y / 2.0))
	style.shadow_color = glow
	style.shadow_size = 7 if glow.a > 0.0 else 0
	draw_style_box(style, rect)


func _draw_elixir(font: Font) -> void:
	var area := elixir_rect()
	var bar := elixir_bar()
	var full := elixir >= ELIXIR_MAX
	var fast := in_overtime or time_left <= 60.0
	if fast:
		draw_string(font, bar.end + Vector2(5, -5), "×2", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("fee440"))
	var light := Color("c4fff2") if full else Color("e9bcff")
	var main := Color("6effe2") if full else Color("b765ff")
	var dark := Color("1fae98") if full else Color("7a2fd0")
	var flow := _anim_t * (2.0 if fast else 1.0)
	_tube(bar, Color("21113c"))
	var shape := liquid_shape(bar, elixir, flow)
	if shape.size() >= 3:
		var width := bar.size.x * elixir / ELIXIR_MAX
		if width >= bar.size.y:   # más corto no llega a formar un tubo
			_tube(Rect2(bar.position, Vector2(width, bar.size.y)).grow(-1), Color(main, 0.01), Color.TRANSPARENT, 0, Color(main, 0.35))
		# Dos franjas de degradado: el color depende solo de la altura, así que no hay costuras.
		var middle := bar.position.y + bar.size.y * 0.42
		for half in [[bar.position.y - 1, middle, light, main], [middle, bar.end.y + 1, main, dark]]:
			var band := PackedVector2Array([Vector2(bar.position.x - 9, half[0]), Vector2(bar.end.x + 9, half[0]), Vector2(bar.end.x + 9, half[1]), Vector2(bar.position.x - 9, half[1])])
			for piece in Geometry2D.intersect_polygons(shape, band):
				var colors := PackedColorArray()
				for p in piece:
					colors.append(half[2].lerp(half[3], clampf((p.y - half[0]) / (half[1] - half[0]), 0.0, 1.0)))
				if piece.size() >= 3 and not Geometry2D.triangulate_polygon(piece).is_empty():
					draw_polygon(piece, colors)
		var reach := bar.size.x * elixir / ELIXIR_MAX - 8.0
		for i in int(bar.size.x / 22.0):   # burbujas que derivan hacia la superficie
			var x := fposmod(i * 22.0 + flow * (9.0 + i % 3 * 4.0), bar.size.x)
			if x > 10.0 and x < reach:
				draw_circle(bar.position + Vector2(x, 13.0 + i * 7 % 10), 1.6 + i % 3 * 0.7, Color(1, 1, 1, 0.45), true, -1, true)
	for i in range(1, int(ELIXIR_MAX)):   # una marca por punto
		var x := bar.position.x + bar.size.x * i / ELIXIR_MAX
		draw_line(Vector2(x, bar.end.y - 11), Vector2(x, bar.end.y - 2), Color(1, 1, 1, 0.55), 2.0)
	_tube(bar, Color.TRANSPARENT, Color("8154ba"), 2)
	if elixir_need() > 0.0:
		_tube(Rect2(bar.position, Vector2(maxf(bar.size.x * elixir_need(), bar.size.y), bar.size.y)), Color.TRANSPARENT, Color("ffe14d"), 3)
	if int(elixir) != _elixir_seen:
		_elixir_pop = _anim_t if int(elixir) > _elixir_seen else -1.0
		_elixir_seen = int(elixir)
	var center := area.position + Vector2(20, 18)
	var pop := clampf(1.0 - (_anim_t - _elixir_pop) / 0.35, 0.0, 1.0) if _elixir_pop >= 0.0 else 0.0
	if pop > 0.0:   # destello al ganar un punto
		draw_circle(center, 18 + 4 * pop, Color(main, 0.5 * pop), true, -1, true)
	draw_circle(center, 18, Color("6effe2") if full else Color("9b5de5"), true, -1, true)
	draw_string(font, center + Vector2(-20, 8), str(int(elixir)), HORIZONTAL_ALIGNMENT_CENTER, 40, 23, Color("10081f") if full else Color.WHITE)


# en móviles alargados sobra una franja bajo la mano; las cartas crecen hacia ella.
# Se dejan 24 libres abajo para el gesto de inicio del teléfono.
func card_size() -> Vector2:
	return CARD_SIZE + Vector2(0, clampf(screen_off.y - 24.0, 0.0, CARD_GROW))


func next_rect() -> Rect2:
	return Rect2(14, CARD_Y + 22, 80, 80)


func _draw_hand(font: Font) -> void:
	# Siguiente carta, en pequeño. Se ilumina cuando puede entrar en lugar de la elegida.
	var next := next_rect()
	var offer := selected >= 0 and can_swap()
	draw_string(font, Vector2(8, CARD_Y + 14), tr("Sig."), HORIZONTAL_ALIGNMENT_CENTER, 92, 18, Color("fee440") if offer else COL_TEXT)
	_draw_card(font, Cards.LIST[queue[0]], next, false)
	if offer:
		draw_rect(next.grow(3), Color(1, 0.894, 0.251, 0.75 + 0.25 * sin(_anim_t * 5.0)), false, 4.0)
	for i in 4:
		var y := CARD_Y - (CARD_LIFT if selected == i else 0.0)
		_draw_card(font, Cards.LIST[hand[i]], Rect2(Vector2(HAND_X + i * CARD_STEP, y), card_size()), selected == i, progress.levels[hand[i]])
	if selected >= 0 and not _guided():
		_draw_swap_button(font)


# Botón al pie de la carta elegida, donde ya está el dedo. En la espera se va llenando y dice los segundos.
func _draw_swap_button(font: Font) -> void:
	var card := Rect2(Vector2(HAND_X + selected * CARD_STEP, CARD_Y - CARD_LIFT), card_size())
	var r := Rect2(card.position.x + 4, card.end.y - 42, card.size.x - 8, 38)
	var ready := can_swap()
	_tube(r, Color("fee440") if ready else Color("21113c"))
	if not ready:
		var done := r.size.x * (1.0 - swap_wait / SWAP_TIME)
		if done >= r.size.y:
			_tube(Rect2(r.position, Vector2(done, r.size.y)), Color("7a2fd0"))
		_tube(r, Color.TRANSPARENT, Color("8154ba"), 2)
	draw_string(font, r.position + Vector2(0, 27), tr("Cambiar") if ready else tr("%d s") % ceili(swap_wait), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 23, Color("10081f") if ready else Color.WHITE)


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
		draw_string(font, r.position + Vector2(0, r.size.y - 7), tr(card.name), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, COL_TEXT)
	if is_selected and card.family != "":
		Receptor.draw_family_badge(self, card.family, Rect2(r.position + Vector2(70, r.size.y - 69), Vector2(66, 23)))
	draw_circle(r.position + Vector2(16, 16) * s, 15 * s, Color("9b5de5"))
	draw_string(font, r.position + Vector2(1, 23 * s), str(card.cost), HORIZONTAL_ALIGNMENT_CENTER, 30 * s, int(20 * s), Color.WHITE)
	if level > 1:   # nivel de la carta, arriba a la derecha
		draw_string(font, r.position + Vector2(r.size.x - 62, 24), tr("Nv %d") % level, HORIZONTAL_ALIGNMENT_RIGHT, 54, 18, Color("fee440"))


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
	on.draw_multiline_string(ThemeDB.fallback_font, Vector2(30, 452), tr(TUTORIAL[tutorial]), HORIZONTAL_ALIGNMENT_CENTER, 660, 26, -1, Color(1, 1, 1, opacity))


# La partida como lección contra el bot: al perder, la carta rival clave; al ganar, la tuya;
# con su dato de ciencia. Las minis cuentan como su carta (mismo sprite).
# ponytail: ni en LAN (el invitado no lleva la cuenta) ni en empate.
func key_card() -> Dictionary:
	if result not in ["win", "lose"] or lan.role != "" or abandoned:
		return {}
	var weights: Dictionary = impact[0 if result == "win" else 1]
	if weights.is_empty():
		return {}
	var best: String = weights.keys().reduce(func(a, b): return a if weights[a] >= weights[b] else b)
	for card in Cards.LIST:
		if (card.has("sprite") and card.sprite.resource_path == best) or card.name == best:
			return card
	return {}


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
	# Práctica y revancha van en su propia capa, sin desplazar: ocupan la pantalla desde cero.
	for page in [practice_layer.get_node("ReceptorLesson") if practice_layer else null, swap_picker]:
		if page:
			page.fill(screen_size)
	if ui_layer:
		ui_layer.offset = screen_off
		for panel in [start_panel, collection, defense_info, lan_lobby, pause_menu, result_screen, synergy_page]:
			if panel:
				panel.position = -screen_off
				if panel is NeonPage:
					panel.fill(screen_size)
				else:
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
		var texture := preload("res://assets/miss_dopamina_inicio.png")   # arte grande: el de la partida se vería borroso
		var extent := texture.get_size() * (radius / texture.get_height())
		portrait.draw_texture_rect(texture, Rect2(center - extent, extent * 2), false))


# Quién ve qué al abrir: jugador nuevo, la bienvenida; tras su primera partida, las sinergias.
func _first_steps() -> void:
	if progress.matches == 0 and not progress.tutorial_done:
		_open_welcome()
	elif progress.matches > 0 and not progress.tour_done:
		_open_tour()


func _open_page(page: NeonPage, id: String, focus: String) -> void:
	start_panel.hide()
	synergy_page = page
	page.name = id
	ui_layer.add_child(page)
	page.closed.connect(func():
		synergy_page = null
		page.hide()
		page.queue_free()
		start_panel.show()
		start_panel.find_child(focus, true, false).grab_focus())
	fit_screen(screen_size)


func _open_synergies() -> void:
	if not synergy_page:
		_open_page(SynergyPage.new(), "SynergyTutorial", "SynergyOpen")


func _open_tour() -> void:
	_open_page(SynergyTour.new(), "SynergyTour", "StartGame")
	synergy_page.closed.connect(func():
		progress.tour_done = true
		progress.save())


func _open_welcome(again := false) -> void:
	var page := WelcomePage.new()
	page.again = again
	_open_page(page, "Welcome", "StartGame")
	page.known.connect(func():
		progress.tutorial_done = true
		progress.save()
		page.closed.emit())
	page.play.connect(func():
		page.closed.emit()
		start_panel.find_child("StartGame", true, false).pressed.emit())
	page.tour.connect(func():
		page.closed.emit()
		_open_tour())


func _build_controls() -> void:
	var layer := CanvasLayer.new()
	ui_layer = layer
	add_child(layer)
	get_viewport().size_changed.connect(fit_screen)
	pause_button = Button.new()
	pause_button.name = "PauseOpen"
	pause_button.tooltip_text = "Pausa, sonido y salir"
	pause_button.accessibility_name = tr("Pausa")
	pause_button.focus_mode = Control.FOCUS_NONE   # Espacio e Intro no deben pausar a mitad de partida
	pause_button.position = Vector2(642, 1074)
	pause_button.size = Vector2(74, 76)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("502a80") if state == "pressed" else Color("2a1748")
		style.border_color = Color("8fffea") if state == "hover" else Color("8154ba")
		style.set_border_width_all(2)
		style.set_corner_radius_all(20)
		pause_button.add_theme_stylebox_override(state, style)
	pause_button.draw.connect(func():
		for x in [25, 40]:
			pause_button.draw_rect(Rect2(x, 24, 9, 28), Color.WHITE))
	pause_button.pressed.connect(func():
		sound.play_event("select")
		open_pause())
	layer.add_child(pause_button)
	pause_button.hide()
	result_screen = ResultScreen.new()
	result_screen.name = "ResultScreen"
	layer.add_child(result_screen)
	result_rematch = result_screen.rematch_button
	result_practice = result_screen.practice_button
	result_screen.play_again_requested.connect(play_again)
	result_screen.rematch_requested.connect(_open_rematch)
	result_screen.practice_requested.connect(func(): _open_practice(result_practice))
	result_screen.home_requested.connect(_leave_lan)
	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	pause_menu.sound = sound
	pause_menu.progress = progress
	pause_menu.z_index = 1
	layer.add_child(pause_menu)
	pause_menu.refresh()   # aplica el sonido guardado
	pause_menu.left.connect(_leave_match)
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
	var more := _home_button(header, "HomeMore", "Ajustes", 76, 28)
	more.tooltip_text = "Idioma, copia de seguridad y créditos"
	more.accessibility_name = tr(more.tooltip_text)
	more.custom_minimum_size.x = 132
	more.size_flags_horizontal = Control.SIZE_SHRINK_END
	var title := _home_label(box, "SINAPSIS", 78, Color("6effe2"))
	title.z_index = 1  # por delante del halo
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_color_override("font_outline_color", Color("6effe2"))
	_home_portrait(box)
	_home_label(box, tr("Rompe la compuerta rival.\nActiva %d receptores para ganar.") % FIRE_THRESHOLD, 30, Color("dcd3f2"))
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
	var synergy := _home_button(learning_row, "SynergyOpen", "Sinergias", 86, 30)
	synergy.pressed.connect(_open_synergies)
	var fort := _home_button(box, "DefenseUp", "", 118, 27)
	var refresh := func():
		purse.text = tr("Monedas: %d") % progress.coins
		bonus.text = tr("+%d por volver") % time_bonus
		bonus.visible = time_bonus > 0
		var price: int = progress.defense_cost()
		fort.disabled = price < 0 or progress.coins < price
		fort.text = tr("Defensas · nivel %d") % progress.defense_level + "\n"
		fort.text += tr("Nivel máximo") if price < 0 else tr("Mejorar por %d monedas · +10 %%") % price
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
		defense_info.back.grab_focus())
	defense_info.upgraded.connect(refresh)
	defense_info.closed.connect(func():
		defense_info.hide()
		refresh.call()
		start_panel.show()
		learn_defenses.grab_focus())
	collection = CardCollection.new()
	collection.deck = deck
	collection.decks = decks
	collection.deck_size = deck_size
	collection.progress = progress
	collection.sound = sound
	layer.add_child(collection)
	browse.pressed.connect(func():
		start_panel.hide()
		collection.show_collection()
		sound.play_event("select"))
	collection.closed.connect(func():
		deck_size = collection.deck_size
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
		lan_lobby.show()
		lan_lobby.back.grab_focus())
	var menu := VBoxContainer.new()
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_theme_constant_override("separation", 24)
	start_panel.add_child(menu)
	menu.hide()
	var heading := _home_label(menu, "AJUSTES", 46, Color("6effe2"))
	heading.name = "SettingsTitle"
	_home_label(menu, "Idioma", 28, Color("dcd3f2"))
	var languages := HBoxContainer.new()
	languages.add_theme_constant_override("separation", 16)
	menu.add_child(languages)
	# Cada idioma con su propio nombre: se encuentra aunque no se entienda el resto de la pantalla.
	for option in [["LanguageEs", "Español", "es"], ["LanguageEn", "English", "en"]]:
		var pick := _home_button(languages, option[0], option[1], 88, 30)
		pick.toggle_mode = true
		pick.set_pressed_no_signal(TranslationServer.get_locale() == option[2])
		if pick.button_pressed:
			var marked := pick.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
			marked.bg_color = Color("502a80")
			marked.border_color = Color("6effe2")
			for state in ["pressed", "hover_pressed"]:
				pick.add_theme_stylebox_override(state, marked)
		pick.pressed.connect(func():
			if TranslationServer.get_locale() == option[2]:
				pick.set_pressed_no_signal(true)   # tocar el idioma actual no lo desmarca
				return
			set_language(option[2])
			get_tree().reload_current_scene())
	var guide := _home_button(menu, "GuideOpen", "Cómo se juega", 88, 30)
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
	guide.pressed.connect(func():
		menu.hide()
		home.show()
		_open_welcome(true)
		sound.play_event("select"))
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


# Aviso del tutorial sobre la pausa y el sonido: marco que late alrededor y cartel encima.
const SOUND_TIP := "Aquí abajo, a la derecha, pausas la partida. Dentro tienes el volumen de los efectos y la música."


func _draw_sound_tip(on: CanvasItem) -> void:
	var opacity := minf(sound_tip_time, 1.0)
	var glow := Color(1, 0.9, 0.25, (0.55 + 0.45 * sin(_anim_t * 5.0)) * opacity)
	on.draw_rect(pause_button.get_rect().grow(4), glow, false, 3.0)
	var box := Rect2(20, 860, 680, 140)
	on.draw_rect(box, Color(0.05, 0.02, 0.12, 0.9 * opacity))
	on.draw_rect(box, Color(1, 0.894, 0.251, opacity), false, 2.0)
	on.draw_multiline_string(ThemeDB.fallback_font, Vector2(30, 900), tr(SOUND_TIP), HORIZONTAL_ALIGNMENT_CENTER, 660, 26, -1, Color(1, 1, 1, opacity))


# Copia de seguridad: el progreso como un código de texto. Sirve para pasarlo a otro
# móvil, a la Web, a otra versión de la app o para recuperarlo tras reinstalar.
func backup_page(on_close: Callable, safe_top: int = -1) -> Control:
	var page := NeonPage.new()
	page.name = "Backup"
	var layout := page.build_page("‹ Volver", "COPIA", 0, safe_top)
	page.back.name = "BackupBack"
	layout.add_child(page._label("Tu progreso cabe en un código: monedas, niveles, mazo y ajustes.", 26, NeonPage.SOFT))
	var save := page._section(layout, "Guardar")
	var copied := page._label("Cópialo y pégalo en tus notas.", 25, NeonPage.SOFT)
	copied.name = "BackupCopied"
	save.add_child(copied)
	var export := page._pill("Copiar mi código", 32, true)
	export.name = "BackupExport"
	export.custom_minimum_size.y = 92
	save.add_child(export)
	var recover := page._section(layout, "Recuperar")
	var field := page._field("Pega aquí tu código", 25)
	field.name = "BackupCode"
	field.select_all_on_focus = true
	recover.add_child(field)
	var status := page._label("Sustituye el progreso de este dispositivo.", 25, NeonPage.GOLD)
	status.name = "BackupStatus"
	recover.add_child(status)
	var restore := page._pill("Restaurar", 30)
	restore.name = "BackupImport"
	restore.custom_minimum_size.y = 92
	recover.add_child(restore)
	export.pressed.connect(func():
		field.text = progress.export_code(deck)
		DisplayServer.clipboard_set(field.text)
		copied.text = "Código copiado. Si no se ha copiado solo, mantén pulsado el recuadro de abajo y cópialo."
		sound.play_event("select"))
	restore.pressed.connect(func():
		var restored = progress.import_code(field.text)
		if restored == null:
			status.text = tr("Ese código no es válido. Cópialo entero: empieza por %s") % Progress.CODE_PREFIX
			return
		deck.assign(restored)   # assign: la colección comparte este array
		drop_locked()
		deck_size = Cards.deck_size_for(deck.size())
		collection.deck_size = deck_size
		save_deck()
		deal()
		pause_menu.refresh()
		status.text = tr("Progreso restaurado: %d monedas y un mazo de %d cartas.") % [progress.coins, deck.size()]
		sound.play_event("select"))
	return _closable(page, on_close)


# Créditos. La licencia MIT de Godot y las de sus componentes de terceros deben acompañar
# a todo juego exportado; Engine las da completas y en sincronía con la versión que se exporta.
const CREDITS := "Código GPL-3.0. Arte, sonidos, música y personajes: todos los derechos reservados.\n\nVoces, efectos y música generados con IA (ElevenLabs); ilustraciones, con ayuda de IA.\n\nLetra: Lexend, © 2018 The Lexend Project Authors, licencia OFL 1.1."


# Volver cierra la página, devuelve el foco al menú y suena.
func _closable(page: NeonPage, on_close: Callable) -> Control:
	page.back.pressed.connect(func():
		page.hide()
		page.queue_free()
		on_close.call()
		sound.play_event("select"))
	page.back.grab_focus.call_deferred()
	return page


func credits_text() -> String:
	var text := "Godot Engine\n\n" + reflow(Engine.get_license_text())
	text += "\n\n— %s —" % tr("Componentes de terceros incluidos en Godot")
	for info in Engine.get_copyright_info():
		text += "\n\n" + info.name
		for part in info.parts:
			text += "\n© " + ", ".join(part.copyright) + " · " + part.license
	var licenses := Engine.get_license_info()
	for name in licenses:
		text += "\n\n— " + tr("Licencia %s") % name + " —\n\n" + reflow(licenses[name])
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
	var page := NeonPage.new()
	page.name = "Credits"
	var layout := page.build_page("‹ Volver", "CRÉDITOS", 0, safe_top)
	page.back.name = "CreditsBack"
	var game := page._section(layout)
	for line in [["SINAPSIS", 52, NeonPage.ACTION], ["Creado por D4vRAM369", 28, NeonPage.TEXT], [CREDITS, 24, NeonPage.SOFT], ["github.com/D4vRAM369/Sinapsis", 24, Color("b9a3ff")]]:
		var label := page._label(line[0], line[1], line[2])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		game.add_child(label)
	game.get_child(2).name = "CreditsGame"
	layout.add_child(page._label("Hecho con Godot Engine · licencias", 26))
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", page._surface(NeonPage.SURFACE, 24, 20))
	layout.add_child(card)
	var scroll := page._scroll()
	card.add_child(scroll)
	var pad := MarginContainer.new()   # aire entre el texto y la barra de desplazamiento
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 12)
	scroll.add_child(pad)
	var text := page._label(credits_text(), 20, NeonPage.SOFT)
	text.name = "CreditsText"
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(text)
	return _closable(page, on_close)


# La práctica tiene su propia capa: al cerrarla se recuperan el menú o el resultado y su foco.
func _open_practice(origin: Button) -> void:
	if practice_layer or lan.role != "" or lan_match_played or (started and result == ""):
		return
	ui_layer.hide()
	practice_layer = CanvasLayer.new()
	add_child(practice_layer)
	var challenge := ReceptorLesson.new()
	challenge.name = "ReceptorLesson"
	challenge.closed.connect(func():
		practice_layer.hide()
		practice_layer.queue_free()
		practice_layer = null
		ui_layer.show()
		origin.grab_focus(), CONNECT_ONE_SHOT)
	practice_layer.add_child(challenge)
	fit_screen()


func _open_rematch() -> void:
	if swap_layer or result == "" or lan.role != "" or lan_match_played or bot == null:
		return
	ui_layer.hide()
	swap_layer = CanvasLayer.new()
	add_child(swap_layer)
	swap_picker = RematchPicker.new()
	swap_picker.deck = deck.duplicate()
	swap_picker.available = progress.available()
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
	fit_screen()


func start_lan_match() -> void:
	result_screen.close()
	result_practice.hide()
	result_rematch.hide()
	bot_enabled = false
	bot = null
	tutorial = -1
	time_left = MATCH_TIME
	in_overtime = false
	elixir = 5.0
	swap_wait = 0.0
	result = ""
	reward = 0
	lan_match_played = true
	met.clear()
	level_defenses()
	if is_instance_valid(start_panel):
		start_panel.hide()
	if is_instance_valid(lan_lobby):
		lan_lobby.hide()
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
