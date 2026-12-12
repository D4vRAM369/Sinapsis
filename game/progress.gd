# Progresión del jugador: monedas y nivel de cada carta (D-020, economía «B · Media»).
# Reequilibrar la economía = cambiar estas constantes; nada más las repite.
extends RefCounted

const Cards = preload("res://cards.gd")

const REWARD := {"win": 30, "draw": 15, "lose": 10}   # monedas al terminar una partida
const TICK_SECONDS := 3600      # cada cuánto llegan monedas por tiempo (también con el juego cerrado)
const TICK_COINS := 10
const TICK_CAP := 100           # máximo que se acumula por tiempo entre dos visitas
const LEVEL_COSTS := [50, 100, 200, 400]   # coste de subir a nivel 2, 3, 4 y 5
const MAX_LEVEL := 5
const LEVEL_BONUS := 0.10       # +10 % de vida y de daño por nivel por encima del 1
const DEFENSE_COST_MULT := 3   # mejorar las defensas cuesta como 3 cartas: sube MAO, COMT y compuerta a la vez
const BOT_EASY_MATCHES := 3     # partidas con bot suave para un jugador nuevo (D-031, opción A)
const BOT_EASY_ELIXIR := 0.7    # en ellas, el bot genera elixir al 70 %
const BOT_FOLLOWS := true       # cartas y defensas del bot van al nivel medio del mazo del jugador (hacia abajo)

var path := ""                  # "" = no se guarda (tests y demos)
var coins := 0
var levels: Array = []          # nivel de cada carta, mismo orden que Cards.LIST
var defense_level := 1         # nivel de las tres defensas del jugador
var tutorial_done := false     # la primera partida guiada ya se jugó
var matches := BOT_EASY_MATCHES   # partidas terminadas; sin guardado nuevo cuenta como veterano
var last_tick := 0              # hora (unix) desde la que se cuentan las monedas por tiempo
var music_on := true            # ajustes del jugador: botón «Música» (D-043)
var sound_muted := false        # y botón «Silenciar» efectos


func _init() -> void:
	levels.resize(Cards.LIST.size())
	levels.fill(1)


# Lo leído de disco se valida pieza a pieza: lo que no encaja se queda en su valor inicial.
func load_file() -> void:
	var cfg := ConfigFile.new()
	if path == "":
		return
	if cfg.load(path) != OK:
		matches = 0   # no hay guardado: jugador nuevo, le toca el bot suave
		return
	var saved_matches = cfg.get_value("progreso", "partidas", BOT_EASY_MATCHES)   # guardado antiguo = veterano
	if saved_matches is int and saved_matches >= 0:
		matches = saved_matches
	var saved_coins = cfg.get_value("progreso", "monedas", 0)
	if saved_coins is int and saved_coins >= 0:
		coins = saved_coins
	var saved_tick = cfg.get_value("progreso", "ultima_hora", 0)
	if saved_tick is int and saved_tick > 0:
		last_tick = saved_tick
	var saved_tutorial = cfg.get_value("progreso", "tutorial", false)
	if saved_tutorial is bool:
		tutorial_done = saved_tutorial
	var saved_defense = cfg.get_value("progreso", "defensas", 1)
	if saved_defense is int:
		defense_level = clampi(saved_defense, 1, MAX_LEVEL)
	var saved_music = cfg.get_value("ajustes", "musica", true)
	if saved_music is bool:
		music_on = saved_music
	var saved_muted = cfg.get_value("ajustes", "silencio", false)
	if saved_muted is bool:
		sound_muted = saved_muted
	var saved_levels = cfg.get_value("progreso", "niveles", [])
	if saved_levels is Array:
		for i in mini(saved_levels.size(), levels.size()):
			if saved_levels[i] is int:
				levels[i] = clampi(saved_levels[i], 1, MAX_LEVEL)


func save() -> void:
	if path == "":
		return
	var cfg := ConfigFile.new()
	cfg.set_value("progreso", "monedas", coins)
	cfg.set_value("progreso", "ultima_hora", last_tick)
	cfg.set_value("progreso", "niveles", levels)
	cfg.set_value("progreso", "defensas", defense_level)
	cfg.set_value("progreso", "tutorial", tutorial_done)
	cfg.set_value("progreso", "partidas", matches)
	cfg.set_value("ajustes", "musica", music_on)
	cfg.set_value("ajustes", "silencio", sound_muted)
	cfg.save(path)


# Entrega las monedas por el tiempo pasado desde la última vez. Devuelve cuántas.
# ponytail: usa la hora del dispositivo; cambiándola se hacen trampas. Hora de servidor si algún día hay tienda.
func collect_time(now: int) -> int:
	if last_tick <= 0 or now < last_tick:   # primer arranque, o reloj atrasado: se empieza a contar ahora
		last_tick = now
		save()
		return 0
	var ticks := (now - last_tick) / TICK_SECONDS
	if ticks == 0:
		return 0
	var gained := ticks * TICK_COINS
	if gained > TICK_CAP:
		gained = TICK_CAP
		last_tick = now
	else:
		last_tick += ticks * TICK_SECONDS   # la fracción de hora ya transcurrida no se pierde
	coins += gained
	save()
	return gained


func reward(result: String) -> int:
	coins += REWARD[result]
	matches += 1
	save()
	return REWARD[result]


# Ritmo de elixir del bot: más lento en las primeras partidas de un jugador nuevo.
func bot_elixir_rate() -> float:
	return BOT_EASY_ELIXIR if matches < BOT_EASY_MATCHES else 1.0


# Coste de la siguiente mejora de esa carta; -1 si ya está al máximo.
func cost(index: int) -> int:
	return -1 if levels[index] >= MAX_LEVEL else LEVEL_COSTS[levels[index] - 1]


func upgrade(index: int) -> bool:
	var price := cost(index)
	if price < 0 or coins < price:
		return false
	coins -= price
	levels[index] += 1
	save()
	return true


func defense_cost() -> int:
	return -1 if defense_level >= MAX_LEVEL else LEVEL_COSTS[defense_level - 1] * DEFENSE_COST_MULT


func upgrade_defense() -> bool:
	var price := defense_cost()
	if price < 0 or coins < price:
		return false
	coins -= price
	defense_level += 1
	save()
	return true


# Multiplicador de vida y daño de un nivel; lo comparten cartas y defensas.
static func mult(level: int) -> float:
	return 1.0 + LEVEL_BONUS * (level - 1)


# La carta con la vida y el daño de ese nivel. El combate y las fichas usan esta misma función.
static func scaled(card: Dictionary, level: int) -> Dictionary:
	if level <= 1:
		return card
	var out := card.duplicate()
	out.hp = snappedf(card.hp * mult(level), 0.1)
	out.damage = snappedf(card.damage * mult(level), 0.1)
	out.level = level
	return out
