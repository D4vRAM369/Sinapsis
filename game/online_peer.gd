# Conexión online por el relay (relay.gd): se comporta como la ENet de la LAN, así las RPC de
# lan_session.gd no cambian. Anfitrión = peer 1, invitado = peer 2; WebSocket funciona en navegador y en la app.
extends MultiplayerPeerExtension

signal room_created(code: String)
signal room_missing

const MAX_PACKET := 1 << 18

var ws := WebSocketPeer.new()
var hosting := true
var code := ""
var paired := false
var status := CONNECTION_DISCONNECTED
var incoming: Array[PackedByteArray] = []
var _asked := false


func start(url: String, room := "") -> Error:
	hosting = room == ""
	code = room.strip_edges().to_upper()
	ws.inbound_buffer_size = MAX_PACKET
	ws.outbound_buffer_size = MAX_PACKET
	var error := ws.connect_to_url(url)
	status = CONNECTION_CONNECTING if error == OK else CONNECTION_DISCONNECTED
	return error


func _poll() -> void:
	var keep := self   # una señal puede cerrar la sesión y soltar este peer a mitad de función
	ws.poll()
	match ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if not _asked:
				_asked = true
				ws.send_text("host" if hosting else "join " + code)
			while ws.get_available_packet_count() > 0 and status != CONNECTION_DISCONNECTED:
				var data := ws.get_packet()
				if ws.was_string_packet():
					_command(data.get_string_from_utf8())
				elif paired:
					incoming.append(data)
		WebSocketPeer.STATE_CLOSED:
			_lost()
	keep = null


func _command(text: String) -> void:
	if text.begins_with("code ") and hosting:
		code = text.trim_prefix("code ")
		status = CONNECTION_CONNECTED   # como un servidor ENet: listo aunque aún no haya invitado
		room_created.emit(code)
	elif text == "paired":
		paired = true
		status = CONNECTION_CONNECTED
		peer_connected.emit(2 if hosting else 1)
	elif text.begins_with("error"):
		room_missing.emit()
		_close()


func _lost() -> void:
	if status == CONNECTION_DISCONNECTED:
		return
	if paired:
		paired = false
		peer_disconnected.emit(2 if hosting else 1)
	status = CONNECTION_DISCONNECTED


func _close() -> void:
	ws.close()
	paired = false
	incoming.clear()
	status = CONNECTION_DISCONNECTED


func _disconnect_peer(_peer: int, _force: bool) -> void:
	_close()


func _get_available_packet_count() -> int:
	return incoming.size()


func _get_packet_script() -> PackedByteArray:
	return incoming.pop_front()


func _put_packet_script(buffer: PackedByteArray) -> Error:
	if not paired:
		return ERR_UNCONFIGURED
	return ws.put_packet(buffer)


func _get_max_packet_size() -> int:
	return MAX_PACKET


func _get_packet_peer() -> int:
	return 2 if hosting else 1


func _get_unique_id() -> int:
	return 1 if hosting else 2


func _is_server() -> bool:
	return hosting


func _get_connection_status() -> MultiplayerPeer.ConnectionStatus:
	return status


# WebSocket ya entrega todo fiable y en orden: modo y canal solo se recuerdan para la API.
var _mode := TRANSFER_MODE_RELIABLE
var _channel := 0


func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return TRANSFER_MODE_RELIABLE


func _get_packet_channel() -> int:
	return 0


func _set_transfer_mode(mode: MultiplayerPeer.TransferMode) -> void:
	_mode = mode


func _get_transfer_mode() -> MultiplayerPeer.TransferMode:
	return _mode


func _set_transfer_channel(channel: int) -> void:
	_channel = channel


func _get_transfer_channel() -> int:
	return _channel


func _set_target_peer(_peer: int) -> void:
	pass


func _is_server_relay_supported() -> bool:
	return false
