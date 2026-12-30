# Progresión del jugador: monedas y nivel de cada carta (economía «B · Media»).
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
const BOT_EASY_MATCHES := 3     # partidas con bot suave para un jugador nuevo
const BOT_EASY_ELIXIR := 0.7    # en ellas, el bot genera elixir al 70 %
const FREE_CARDS := 40          # las primeras de Cards.LIST son de todos; las demás se ganan
const WINS_PER_CARD := 2        # victorias por cada carta nueva

var path := ""                  # "" = no se guarda (tests y demos)
var coins := 0
var levels: Array = []          # nivel de cada carta, mismo orden que Cards.LIST
var defense_level := 1         # nivel de las tres defensas del jugador
var tour_done := false        # ya vio el recorrido por las sinergias
var tutorial_done := false     # la primera partida guiada ya se jugó
var matches := BOT_EASY_MATCHES   # partidas terminadas; sin guardado nuevo cuenta como veterano
var wins := 0                   # victorias desde que existen los desbloqueos
var all_cards := OS.has_feature("todas_las_cartas")   # solo la app de pruebas; no se guarda
var unlocked: Array = range(FREE_CARDS, Cards.LIST.size())   # ganadas; todas mientras no se lea un guardado (tests y demos)
var new_card := -1              # la que ha dado la última partida; -1 = ninguna
var last_tick := 0              # hora (unix) desde la que se cuentan las monedas por tiempo
var music_on := true            # ajustes del jugador: botón «Música»
var sound_muted := false        # y botón «Silenciar» efectos
var volume := 0.8               # deslizador de volumen de efectos
var language := ""              # "es" o "en" elegido a mano; "" = el del dispositivo

const CODE_PREFIX := "SINAPSIS1-"   # copia de seguridad: prefijo + ConfigFile comprimido en base64
const FORMAT := 1                   # versión del guardado, para migrarlo si algún día cambia


func _init() -> void:
	levels.resize(Cards.LIST.size())
	levels.fill(1)


# Lo leído de disco se valida pieza a pieza: lo que no encaja se queda en su valor inicial.
func load_file() -> void:
	if path == "":
		return
	var cfg := read_safely(path)
	if cfg == null:
		matches = 0   # no hay guardado: jugador nuevo, le toca el bot suave
		unlocked = []
		return
	_apply(cfg)
	var saved_language = cfg.get_value("ajustes", "idioma", "")
	if saved_language in ["es", "en"]:
		language = saved_language


func _apply(cfg: ConfigFile) -> void:
	var saved_matches = cfg.get_value("progreso", "partidas", BOT_EASY_MATCHES)   # guardado antiguo = veterano
	if saved_matches is int and saved_matches >= 0:
		matches = saved_matches
	var saved_coins = cfg.get_value("progreso", "monedas", 0)
	if saved_coins is int:
		coins = maxi(saved_coins, 0)
	var saved_tick = cfg.get_value("progreso", "ultima_hora", 0)
	if saved_tick is int and saved_tick > 0:
		last_tick = saved_tick
	var saved_tour = cfg.get_value("progreso", "recorrido", false)
	tour_done = saved_tour is bool and saved_tour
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
	var saved_volume = cfg.get_value("ajustes", "volumen", volume)
	if saved_volume is float or saved_volume is int:
		volume = clampf(saved_volume, 0.0, 1.0)
	var saved_levels = cfg.get_value("progreso", "niveles", [])
	if saved_levels is Array:
		# ponytail: niveles por posición en Cards.LIST; añadir cartas al final, nunca reordenar ni borrar.
		for i in mini(saved_levels.size(), levels.size()):
			if saved_levels[i] is int:
				levels[i] = clampi(saved_levels[i], 1, MAX_LEVEL)
	# Un guardado anterior a las cartas por victorias conserva las cartas que ya existían en su versión: tantas como niveles tiene.
	var had := mini(saved_levels.size(), Cards.LIST.size()) if saved_levels is Array else 0
	var saved_unlocked = cfg.get_value("cartas", "desbloqueadas", range(FREE_CARDS, had))
	unlocked = []
	if saved_unlocked is Array:
		for i in saved_unlocked:
			if i is int and i >= FREE_CARDS and i < Cards.LIST.size() and i not in unlocked:
				unlocked.append(i)
	var saved_wins = cfg.get_value("cartas", "victorias", 0)
	wins = maxi(saved_wins, 0) if saved_wins is int else 0


func _to_cfg() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.set_value("guardado", "formato", FORMAT)
	cfg.set_value("progreso", "monedas", coins)
	cfg.set_value("progreso", "ultima_hora", last_tick)
	cfg.set_value("progreso", "niveles", levels)
	cfg.set_value("progreso", "defensas", defense_level)
	cfg.set_value("progreso", "tutorial", tutorial_done)
	cfg.set_value("progreso", "recorrido", tour_done)
	cfg.set_value("progreso", "partidas", matches)
	cfg.set_value("cartas", "desbloqueadas", unlocked)
	cfg.set_value("cartas", "victorias", wins)
	cfg.set_value("ajustes", "musica", music_on)
	cfg.set_value("ajustes", "silencio", sound_muted)
	cfg.set_value("ajustes", "volumen", volume)
	return cfg


func save() -> void:
	if path != "":
		var cfg := _to_cfg()
		cfg.set_value("ajustes", "idioma", language)   # solo aquí: la copia por código no cambia el idioma de otro dispositivo
		write_safely(cfg, path)


# Escribe primero en .tmp y lo cambia por el bueno de golpe; el anterior queda en .bak.
# Si el juego se cierra a mitad, el archivo principal sigue entero (o queda la copia).
static func write_safely(cfg: ConfigFile, file: String) -> void:
	cfg.set_value("fin", "completo", true)   # última sección: si falta, el archivo quedó cortado
	if cfg.save(file + ".tmp") != OK:
		return
	if FileAccess.file_exists(file):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(file), ProjectSettings.globalize_path(file + ".bak"))
	DirAccess.rename_absolute(ProjectSettings.globalize_path(file + ".tmp"), ProjectSettings.globalize_path(file))


# El guardado entero más reciente: el principal o, si está roto, la copia anterior. null si no hay ninguno.
static func read_safely(file: String) -> ConfigFile:
	for candidate in [file, file + ".bak"]:
		var cfg := ConfigFile.new()
		if cfg.load(candidate) == OK and _complete(cfg):
			return cfg
	return null


# Los guardados anteriores a la copia de seguridad por código no tienen «formato» ni «fin» y se aceptan tal cual.
static func _complete(cfg: ConfigFile) -> bool:
	return not cfg.has_section("guardado") or cfg.get_value("fin", "completo", false) == true


static func valid_deck(saved) -> bool:
	if not saved is Array or saved.size() < Cards.DECK_SIZE or saved.size() > Cards.LIST.size():
		return false
	var seen := {}
	for i in saved:
		if not i is int or i < 0 or i >= Cards.LIST.size() or seen.has(i):
			return false
		seen[i] = true
	return true


# Código de copia de seguridad: progreso, ajustes y mazo en una línea para copiar y pegar.
func export_code(deck: Array) -> String:
	var cfg := _to_cfg()
	cfg.set_value("mazo", "cartas", deck)
	cfg.set_value("fin", "completo", true)
	var packed := cfg.encode_to_text().to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)
	return CODE_PREFIX + Marshalls.raw_to_base64(packed)


# Restaura un código y lo guarda. Devuelve el mazo, o null si el código no vale (entonces no cambia nada).
func import_code(code: String):
	code = code.strip_edges()
	if not code.begins_with(CODE_PREFIX):
		return null
	var packed := Marshalls.base64_to_raw(code.substr(CODE_PREFIX.length()))
	if packed.is_empty():
		return null
	var text := packed.decompress_dynamic(1 << 16, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
	var cfg := ConfigFile.new()
	if text == "" or cfg.parse(text) != OK or not cfg.has_section("guardado") or not _complete(cfg):
		return null
	var deck = cfg.get_value("mazo", "cartas", [])
	if not valid_deck(deck):
		return null
	_apply(cfg)
	save()
	return deck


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
	new_card = -1
	if result == "win":
		wins += 1
		if wins % WINS_PER_CARD == 0 and not pending().is_empty():
			new_card = pending()[0]
			unlocked.append(new_card)
	save()
	return REWARD[result]


# ---------- Cartas por victorias ----------

func is_unlocked(index: int) -> bool:
	return all_cards or index < FREE_CARDS or index in unlocked


func available() -> Array:
	return range(Cards.LIST.size()).filter(is_unlocked)


# Las que faltan, en el orden en que llegarán: de la más barata a la más cara.
func pending() -> Array:
	var left := range(FREE_CARDS, Cards.LIST.size()).filter(func(i): return not is_unlocked(i))
	left.sort_custom(func(a, b): return [Cards.LIST[a].cost, a] < [Cards.LIST[b].cost, b])
	return left


# Victorias que faltan para esa carta; 0 si ya es tuya.
func wins_left(index: int) -> int:
	return 0 if is_unlocked(index) else (pending().find(index) + 1) * WINS_PER_CARD - wins % WINS_PER_CARD


# Partida abandonada: cuenta como jugada, pero no da monedas.
func forfeit() -> void:
	matches += 1
	save()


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


# Nivel del bot según el tuyo: sube la mitad, a 1, 1, 2, 2 y 3, para que mejorar se note.
static func bot_follow(level: int) -> int:
	return (level + 1) / 2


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
