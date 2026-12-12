# Relay de salas online: empareja anfitrión e invitado por código y reenvía sus paquetes sin leerlos.
# El anfitrión sigue siendo la autoridad de la partida (D-034); el relay solo hace de cartero.
# Arrancar: godot --headless --path game --script relay.gd -- --port=8090
# En Render (D-036) el puerto llega en la variable PORT; ver relay/Dockerfile.
extends SceneTree

const CODE_LENGTH := 4


func _initialize() -> void:
	var port := int(OS.get_environment("PORT")) if OS.has_environment("PORT") else 8090
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = int(arg.trim_prefix("--port="))
	var server := Server.new()
	if server.listen(port) != OK:
		printerr("No se pudo escuchar en el puerto %d" % port)
		quit(1)
		return
	root.add_child(server)
	print("Relay de Sinapsis escuchando en el puerto %d" % server.port)


class Server extends Node:
	# Sin I, L, O, 0 ni 1: se dictan por voz sin confusiones.
	const CODE_CHARS := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
	const MAX_PACKET := 1 << 18
	const MAX_CLIENTS := 200          # ponytail: tope fijo por proceso; repartir en varias máquinas si se llena
	const HANDSHAKE_MS := 10000       # sin abrir la conexión en este tiempo, fuera
	const LOBBY_MS := 15 * 60 * 1000  # una sala sin invitado caduca a los 15 minutos
	const MAX_JOIN_TRIES := 5         # adivinar códigos a fuerza bruta cuesta reconectar

	var port := 0
	var tcp := TCPServer.new()
	var clients: Array[Client] = []
	var rooms := {}   # código -> Client anfitrión

	class Client:
		var ws: WebSocketPeer
		var since := 0
		var code := ""
		var partner: Client
		var tries := 0

	func listen(at_port: int, bind := "*") -> Error:
		var error := tcp.listen(at_port, bind)
		port = tcp.get_local_port()
		return error

	func _process(_delta: float) -> void:
		poll()

	func _exit_tree() -> void:
		for client in clients:
			client.ws.close()
		tcp.stop()

	func poll() -> void:
		while tcp.is_connection_available():
			var stream := tcp.take_connection()
			if clients.size() >= MAX_CLIENTS:
				stream.disconnect_from_host()
				continue
			var ws := WebSocketPeer.new()
			ws.inbound_buffer_size = MAX_PACKET
			ws.outbound_buffer_size = MAX_PACKET
			ws.heartbeat_interval = 20.0   # los proxies de Render/Fly cortan conexiones mudas
			ws.accept_stream(stream)
			var client := Client.new()
			client.ws = ws
			client.since = Time.get_ticks_msec()
			clients.append(client)
		var now := Time.get_ticks_msec()
		for client in clients.duplicate():
			var ws: WebSocketPeer = client.ws
			ws.poll()
			match ws.get_ready_state():
				WebSocketPeer.STATE_CLOSED:
					_drop(client)
				WebSocketPeer.STATE_CONNECTING:
					if now - client.since > HANDSHAKE_MS:
						ws.close()
				WebSocketPeer.STATE_OPEN:
					if client.code != "" and client.partner == null and now - client.since > LOBBY_MS:
						ws.close(1000, "Sala caducada")
					while ws.get_available_packet_count() > 0:
						var data := ws.get_packet()
						if ws.was_string_packet():
							_command(client, data.get_string_from_utf8())
						elif client.partner != null:
							client.partner.ws.put_packet(data)

	func _command(client: Client, text: String) -> void:
		if client.code != "" or client.partner != null:
			return
		if text == "host":
			var code := _new_code()
			client.code = code
			client.since = Time.get_ticks_msec()
			rooms[code] = client
			client.ws.send_text("code " + code)
		elif text.begins_with("join "):
			client.tries += 1
			var host: Client = rooms.get(text.trim_prefix("join ").strip_edges().to_upper())
			if host == null or host.partner != null:
				client.ws.send_text("error missing")
				if client.tries >= MAX_JOIN_TRIES:
					client.ws.close()
				return
			rooms.erase(host.code)
			host.partner = client
			client.partner = host
			host.ws.send_text("paired")
			client.ws.send_text("paired")

	func _drop(client: Client) -> void:
		clients.erase(client)
		if rooms.get(client.code) == client:
			rooms.erase(client.code)
		if client.partner != null:
			client.partner.partner = null
			client.partner.ws.close(1000, "El otro jugador se ha ido")
			client.partner = null

	func _new_code() -> String:
		while true:
			var code := ""
			for i in CODE_LENGTH:
				code += CODE_CHARS[randi() % CODE_CHARS.length()]
			if not rooms.has(code):
				return code
		return ""
