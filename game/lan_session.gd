# El anfitrión simula la partida; el invitado solo envía jugadas y recibe el campo.
extends Node

signal status_changed(message: String)

const Cards = preload("res://cards.gd")
const Progress = preload("res://progress.gd")
const OnlinePeer = preload("res://online_peer.gd")
# Relay en Render.
const RELAY_URL := "wss://sinapsis-relay.onrender.com"
const LOCAL_RELAY_URL := "ws://127.0.0.1:8090"   # el de tools/play_web.sh
const PROTOCOL := 5   # Astrocito, Naloxono, Neurotrofina y el gas en ambos dispositivos
const PORT := 24567
const TIMEOUT_MS := 10000
# Render puede tardar alrededor de un minuto en despertar tras un periodo sin tráfico.
const ONLINE_TIMEOUT_MS := 75000

var arena: Node
var role := ""
var online := false
var relay_url := relay_for()
var room_code := ""
var guest_id := 0
var guest_hand: Array = []
var guest_queue: Array = []
var guest_elixir := 5.0
var guest_swap_wait := 0.0
var guest_levels: Array = []
var guest_defense_level := 1
var active_match := false
var result_delivered := false
var _deadline := 0
var _snapshot_time := 0.0
var _last_play := -60
var _closing := false
var _has_snapshot := false


func _ready() -> void:
	arena = get_parent()
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(func(): _fail("No se pudo conectar con el servidor de salas. Comprueba tu conexión." if online else "No se pudo conectar. Comprueba la IP y la misma Wi-Fi."))
	multiplayer.server_disconnected.connect(func(): _fail("Se perdió la conexión con el servidor de salas." if online and role == "host" else "El anfitrión se ha desconectado. Partida detenida."))
	multiplayer.peer_connected.connect(_peer_connected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)


func host(port: int = PORT) -> Error:
	close()
	if OS.has_feature("web") or port < 1 or port > 65535:
		status_changed.emit("Las salas Wi-Fi requieren la app Android o de escritorio.")
		return ERR_UNAVAILABLE
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, 1, 2)
	if error != OK:
		peer.close()
		status_changed.emit("No se pudo crear la sala. El puerto puede estar ocupado.")
		return error
	role = "host"
	multiplayer.multiplayer_peer = peer
	status_changed.emit("Sala creada. Esperando al otro jugador…")
	return OK


func join(address: String, port: int = PORT) -> Error:
	close()
	address = address.strip_edges()
	if OS.has_feature("web") or not address.is_valid_ip_address() or port < 1 or port > 65535:
		status_changed.emit("Introduce la IP local del anfitrión desde la app Android o de escritorio.")
		return ERR_INVALID_PARAMETER
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, port, 2)
	if error != OK:
		peer.close()
		status_changed.emit("No se pudo iniciar la conexión con esa IP.")
		return error
	role = "client"
	_deadline = Time.get_ticks_msec() + TIMEOUT_MS
	multiplayer.multiplayer_peer = peer
	status_changed.emit("Conectando con la sala…")
	return OK


# La web servida desde este ordenador usa el relay local; el resto, el público.
static func relay_for(page_host := "") -> String:
	if page_host == "" and OS.has_feature("web"):
		page_host = str(JavaScriptBridge.eval("location.hostname", true))
	if page_host in ["127.0.0.1", "localhost"]:
		return LOCAL_RELAY_URL
	return RELAY_URL


# Sala por Internet: el relay da un código de 4 letras y empareja; la partida es la misma que en Wi-Fi.
func host_online() -> Error:
	return _start_online("")


func join_online(code: String) -> Error:
	code = code.strip_edges()
	if code.is_empty():
		status_changed.emit("Escribe el código que te ha pasado el anfitrión.")
		return ERR_INVALID_PARAMETER
	return _start_online(code)


func _start_online(code: String) -> Error:
	close()
	var peer := OnlinePeer.new()
	var error := peer.start(relay_url, code)
	if error != OK:
		status_changed.emit("No se pudo conectar con el servidor de salas.")
		return error
	online = true
	role = "client" if code != "" else "host"
	peer.room_created.connect(func(new_code: String):
		room_code = new_code
		_deadline = 0
		print("Sala online creada: ", new_code)   # tools/web_check.mjs lo lee para unirse desde otra pestaña
		status_changed.emit(tr("Código de sala: %s\nPásaselo al otro jugador. Esperando…") % new_code))
	peer.room_missing.connect(func(): _fail("No existe ninguna sala libre con ese código."))
	_deadline = Time.get_ticks_msec() + ONLINE_TIMEOUT_MS
	multiplayer.multiplayer_peer = peer
	status_changed.emit("Conectando con el servidor de salas…")
	return OK


func close() -> void:
	_closing = true
	active_match = false
	result_delivered = false
	if role != "":
		arena.started = false
		if multiplayer.multiplayer_peer:
			multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	role = ""
	online = false
	room_code = ""
	guest_id = 0
	guest_hand.clear()
	guest_queue.clear()
	guest_levels.clear()
	guest_elixir = 5.0
	guest_swap_wait = 0.0
	guest_defense_level = 1
	_deadline = 0
	_snapshot_time = 0.0
	_last_play = -60
	_has_snapshot = false
	_closing = false


func _exit_tree() -> void:
	close()


func _fail(message: String) -> void:
	if _closing or role == "":
		return
	close()
	status_changed.emit(message)


func _connected() -> void:
	if role == "client":
		_hello.rpc_id(1, version(), arena.deck, arena.progress.levels, arena.progress.defense_level)


func _peer_connected(id: int) -> void:
	if role != "host":
		return
	if guest_id != 0:
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	guest_id = id
	_deadline = Time.get_ticks_msec() + TIMEOUT_MS


func _peer_disconnected(id: int) -> void:
	if role == "host" and id == guest_id:
		_fail("El invitado se ha desconectado. Partida detenida.")


# Versión de red: PROTOCOL más lo que el invitado usa de sus propias cartas (orden y coste).
# Así un cambio de cartas separa versiones aunque nadie se acuerde de subir PROTOCOL.
# ponytail: solo nombre y coste; vida y daño los simula el anfitrión y no desincronizan.
static func version(list: Array = Cards.LIST) -> int:
	var parts: Array = [PROTOCOL]
	for card in list:
		parts.append([card.name, card.cost])
	return str(parts).hash()


static func valid_profile(deck: Array, levels: Array, defense_level: int, protocol: int = version()) -> bool:
	if protocol != version():
		return false
	if deck.size() < Cards.DECK_SIZE or deck.size() > Cards.LIST.size() or levels.size() != Cards.LIST.size():
		return false
	if defense_level < 1 or defense_level > Progress.MAX_LEVEL:
		return false
	var seen := {}
	for index in deck:
		if not index is int or index < 0 or index >= Cards.LIST.size() or seen.has(index):
			return false
		seen[index] = true
	for level in levels:
		if not level is int or level < 1 or level > Progress.MAX_LEVEL:
			return false
	return true


@rpc("any_peer", "call_remote", "reliable")
func _hello(protocol: int, deck: Array, levels: Array, defense_level: int) -> void:
	if role != "host" or active_match or multiplayer.get_remote_sender_id() != guest_id:
		return
	if not valid_profile(deck, levels, defense_level, protocol):
		_rejected.rpc_id(guest_id)
		# La respuesta viaja antes del cierre; el cliente cerrará al recibirla.
		_deadline = Time.get_ticks_msec() + 1000
		return
	var shuffled := deck.duplicate()
	shuffled.shuffle()
	Cards.deal_into(shuffled, guest_hand, guest_queue)
	guest_levels.assign(levels)
	guest_defense_level = defense_level
	guest_elixir = 5.0
	guest_swap_wait = 0.0
	active_match = true
	_deadline = 0
	_start_client.rpc_id(guest_id)
	arena.start_lan_match()
	status_changed.emit("Jugador conectado. ¡Empieza la partida!")
	_send_snapshot()


@rpc("authority", "call_remote", "reliable")
func _rejected() -> void:
	if role == "client":
		_fail("Versiones o datos incompatibles. Los dos tenéis que jugar con la misma versión.")


@rpc("authority", "call_remote", "reliable")
func _start_client() -> void:
	if role != "client":
		return
	active_match = true
	_deadline = 0
	arena.start_lan_match()
	status_changed.emit("Conectado. ¡Empieza la partida!")


func before_step(delta: float) -> void:
	if role == "host" and active_match and arena.started and arena.result == "":
		guest_elixir = minf(guest_elixir + arena.elixir_gain(delta), arena.ELIXIR_MAX)
		guest_swap_wait = maxf(guest_swap_wait - delta, 0.0)


func submit_play(slot: int, pos: Vector2) -> bool:
	if role != "client" or not active_match or not _has_snapshot or not arena.started or arena.result != "":
		return false
	if slot < 0 or slot >= arena.hand.size() or not pos.is_finite() or not arena.in_deploy_zone(pos, 0):
		return false
	var card: Dictionary = Cards.LIST[arena.hand[slot]]
	if card.cost > arena.elixir:
		return false
	_request_play.rpc_id(1, slot, pos)
	return true


@rpc("any_peer", "call_remote", "reliable")
func _request_play(slot: int, local_pos: Vector2) -> void:
	if role != "host" or not active_match or multiplayer.get_remote_sender_id() != guest_id:
		return
	var now := Time.get_ticks_msec()
	if now - _last_play < 60:
		return
	_last_play = now
	if not arena.started or arena.result != "" or slot < 0 or slot >= guest_hand.size() or not local_pos.is_finite():
		return
	var pos := Vector2(local_pos.x, arena.ARENA_H - local_pos.y)
	var index: int = guest_hand[slot]
	var card: Dictionary = Cards.LIST[index]
	if card.cost > guest_elixir or not arena.in_deploy_zone(pos, 1):
		return
	guest_elixir -= card.cost
	arena.deploy(Progress.scaled(card, guest_levels[index]), pos, 1)
	Cards.cycle(guest_hand, guest_queue, slot)
	_send_snapshot()


func submit_swap(slot: int) -> bool:
	if role != "client" or not active_match or not _has_snapshot:
		return false
	_request_swap.rpc_id(1, slot)
	return true


# El anfitrión lleva la espera: un invitado modificado no puede cambiar más a menudo.
@rpc("any_peer", "call_remote", "reliable")
func _request_swap(slot: int) -> void:
	if role != "host" or not active_match or multiplayer.get_remote_sender_id() != guest_id:
		return
	if not arena.started or arena.result != "" or guest_swap_wait > 0.0 or slot < 0 or slot >= guest_hand.size():
		return
	Cards.cycle(guest_hand, guest_queue, slot)
	guest_swap_wait = arena.SWAP_TIME
	_send_snapshot()


func _process(delta: float) -> void:
	if _deadline > 0 and Time.get_ticks_msec() >= _deadline:
		_fail("La conexión ha tardado demasiado. Vuelve a intentarlo." if online else "La conexión ha tardado demasiado. Comprueba la misma Wi-Fi y vuelve a intentarlo.")
		return
	if role != "host" or not active_match:
		return
	_snapshot_time += delta
	if arena.result != "":
		if not result_delivered and _snapshot_time >= 0.5:
			finish()
		return
	if _snapshot_time >= 0.1 and arena.started:
		_snapshot_time = 0.0
		_send_snapshot()


func _send_snapshot() -> void:
	if role == "host" and active_match and guest_id != 0 and arena.result == "":
		_snapshot.rpc_id(guest_id, arena.network_snapshot())


# shortcut: campo completo a 10 Hz para LAN; usar deltas antes de Internet o ejércitos grandes.
@rpc("authority", "call_remote", "reliable", 1)
func _snapshot(state: Dictionary) -> void:
	if role == "client" and active_match and multiplayer.get_remote_sender_id() == 1 and arena.result == "" and state.get("result", "") == "":
		_has_snapshot = true
		arena.apply_network_snapshot(state)


# El resultado necesita entrega fiable: no puede depender del último paquete del campo.
func finish() -> void:
	if role == "host" and active_match and guest_id != 0 and arena.result != "" and not result_delivered:
		_snapshot_time = 0.0
		_finish.rpc_id(guest_id, arena.network_snapshot())


@rpc("authority", "call_remote", "reliable")
func _finish(state: Dictionary) -> void:
	if role != "client" or not active_match or multiplayer.get_remote_sender_id() != 1 or state.get("result") not in ["win", "lose", "draw"]:
		return
	if not result_delivered:
		arena.apply_network_snapshot(state)
	if arena.result != state.result:
		return
	result_delivered = true
	_finish_ack.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _finish_ack() -> void:
	if role == "host" and active_match and arena.result != "" and multiplayer.get_remote_sender_id() == guest_id:
		result_delivered = true
