# Sala online por código: relay local + anfitrión e invitado en el mismo proceso.
extends SceneTree

const Relay = preload("res://relay.gd")

var relay: Node
var host: Node
var guest: Node


func _initialize() -> void:
	call_deferred("run")


func arena(node_name: String) -> Node:
	var node: Node = load("res://main.tscn").instantiate()
	node.name = node_name
	node.started = false
	node.bot_enabled = false
	node.tutorial_enabled = false
	node.progress_path = ""
	node.deck_path = ""
	# Cada partida con su propio multiplayer: las rutas RPC ("Lan") coinciden en ambos lados.
	set_multiplayer(SceneMultiplayer.new(), NodePath("/root/" + node_name))
	root.add_child(node)
	node.lan.relay_url = "ws://127.0.0.1:%d" % relay.port
	return node


func until(condition: Callable, message: String) -> bool:
	var deadline := Time.get_ticks_msec() + 8000
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			printerr("FALLO online: " + message)
			quit(1)
			return false
		await process_frame
	return true


func run() -> void:
	# La web servida en local prueba contra el relay local, nunca contra el público.
	var Lan = load("res://lan_session.gd")
	assert(Lan.relay_for("127.0.0.1") == Lan.LOCAL_RELAY_URL and Lan.relay_for("localhost") == Lan.LOCAL_RELAY_URL)
	const PUBLIC_RELAY := "wss://sinapsis-relay.onrender.com"
	assert(Lan.relay_for("sinapsis.itch.io") == PUBLIC_RELAY, "la web pública usa el relay de Render")
	assert(Lan.relay_for() == PUBLIC_RELAY, "las apps usan el relay de Render para salas online")
	relay = Relay.Server.new()
	assert(relay.listen(0, "127.0.0.1") == OK, "el relay escucha")
	root.add_child(relay)
	host = arena("Host")
	guest = arena("Guest")

	# La sala Wi-Fi sigue funcionando desde sus botones, como la usa una persona en la app.
	var wifi_host: Button = host.lan_lobby.find_child("WifiHost", true, false)
	var wifi_join: Button = guest.lan_lobby.find_child("WifiJoin", true, false)
	assert(wifi_host.is_visible_in_tree() == false and not OS.has_feature("web"), "botones Wi-Fi existen fuera de la web")
	host.lan_lobby.show()
	guest.lan_lobby.show()
	assert(not wifi_host.is_visible_in_tree() and host.lan_lobby.online_host.is_visible_in_tree(), "se entra por Internet")
	for side in [host, guest]:
		side.lan_lobby.find_child("WifiTab", true, false).pressed.emit()
	assert(wifi_host.is_visible_in_tree() and wifi_join.is_visible_in_tree(), "la parte Wi-Fi se ve en la app")
	wifi_host.pressed.emit()
	assert(host.lan.role == "host" and not host.lan.online, "crear sala Wi-Fi usa la red local")
	assert(host.lan_lobby.status.text.contains("Sala creada"), "la sala Wi-Fi avisa de que espera")
	(guest.lan_lobby.find_child("HostIP", true, false) as LineEdit).text = "127.0.0.1"
	var connecting_since := Time.get_ticks_msec()
	wifi_join.pressed.emit()
	assert(guest.lan._deadline >= connecting_since + 10000 and guest.lan._deadline <= Time.get_ticks_msec() + 10000, "Wi-Fi espera hasta 10 s")
	if not await until(func(): return host.lan.active_match and guest.lan.active_match and guest.lan._has_snapshot, "partida Wi-Fi por botones"): return
	guest.lan.close()
	if not await until(func(): return host.lan.role == "", "el anfitrión Wi-Fi detecta la salida"): return
	host.lan_match_played = false
	guest.lan_match_played = false

	# Un código inexistente avisa y no deja la sesión colgada.
	guest.lan.join_online("ZZZZ")
	if not await until(func(): return guest.lan.role == "", "código inválido cierra la sesión"): return
	assert(guest.lan_lobby.status.text.contains("No existe"), "mensaje de sala inexistente")

	connecting_since = Time.get_ticks_msec()
	assert(host.lan.host_online() == OK)
	assert(host.lan._deadline >= connecting_since + 75000 and host.lan._deadline <= Time.get_ticks_msec() + 75000, "crear sala online espera hasta 75 s")
	if not await until(func(): return host.lan.room_code != "", "el anfitrión recibe código"): return
	var code: String = host.lan.room_code
	assert(code.length() == Relay.CODE_LENGTH, "código corto")
	assert(host.lan_lobby.status.text.contains(code), "el código se ve en la sala")
	connecting_since = Time.get_ticks_msec()
	assert(guest.lan.join_online(code.to_lower()) == OK)   # se acepta escrito en minúsculas
	assert(guest.lan._deadline >= connecting_since + 75000 and guest.lan._deadline <= Time.get_ticks_msec() + 75000, "unirse online espera hasta 75 s")
	if not await until(func(): return host.lan.active_match and guest.lan.active_match and guest.lan._has_snapshot, "empiezan los dos"): return

	# El invitado juega una carta; el anfitrión la simula y la devuelve en el campo.
	guest.elixir = 10.0
	var slot := -1
	for s in 4:
		if guest.Cards.LIST[guest.hand[s]].cost <= 5:
			slot = s
			break
	assert(guest.play_card(slot, Vector2(180, 900)), "el invitado envía jugada")
	if not await until(func(): return host.deploy_log.any(func(d): return d[0] == 1), "el anfitrión despliega la carta del invitado"): return
	if not await until(func(): return guest.units.any(func(u): return u.team == 0), "el invitado ve su unidad"): return

	# Si el invitado se va, el anfitrión no sigue jugando solo.
	guest.lan.close()
	if not await until(func(): return host.lan.role == "", "el anfitrión detecta la salida"): return
	print("OK: sala Wi-Fi por botones, sala online por código, jugada del invitado simulada por el anfitrión y salida detectada")
	quit()
