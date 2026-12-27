# Fixture de dos procesos reales; tools/test_lan.py prepara y verifica cada pareja.
extends SceneTree

var arena: Node
var host_side := false
var scenario := ""
var folder := ""


func _initialize() -> void:
	call_deferred("run")


func mark(name: String) -> void:
	var file := FileAccess.open(folder.path_join(name), FileAccess.WRITE)
	file.store_string("ok")


func until(condition: Callable, message: String) -> void:
	var deadline := Time.get_ticks_msec() + 12000
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			printerr("FALLO LAN: " + message)
			quit(1)
			return
		await process_frame


func affordable_slot() -> int:
	for slot in 4:
		if arena.Cards.LIST[arena.hand[slot]].cost <= arena.elixir:
			return slot
	return -1


func run() -> void:
	var args := OS.get_cmdline_user_args()
	host_side = args[0] == "host"
	scenario = args[2]
	folder = args[3]
	arena = load("res://main.tscn").instantiate()
	arena.name = "Main"
	arena.started = false
	arena.bot_enabled = false
	arena.tutorial_enabled = false
	arena.progress_path = ""
	arena.deck_path = ""
	root.add_child(arena)
	# Sala mixta: el anfitrión juega en español y el invitado en inglés.
	TranslationServer.set_locale("es" if host_side else "en")
	if host_side:
		assert(arena.lan.host(int(args[1])) == OK)
		mark("listening")
	else:
		assert(arena.lan.join("127.0.0.1", int(args[1])) == OK)
	await until(func(): return arena.lan.active_match and arena.started, "inicia sesión")
	assert(not arena.bot_enabled and arena.tutorial == -1)
	assert(TranslationServer.get_locale() == ("es" if host_side else "en") and arena.tr("Jugar") == ("Jugar" if host_side else "Play"), "cada jugador conserva su idioma")
	if host_side:
		arena.towers[0].hp = 777.0
		assert(arena.play_card(affordable_slot(), Vector2(540, 800)))
		await until(func(): return FileAccess.file_exists(folder.path_join("invalid_checked")), "invitado comprueba órdenes inválidas")
		assert(arena.deploy_log.filter(func(d): return d[0] == 1).is_empty(), "órdenes inválidas no despliegan")
		mark("invalid_rejected")
		await until(func(): return arena.deploy_log.any(func(d): return d[0] == 1), "jugada del invitado")
		var deployed: Array = arena.deploy_log.filter(func(d): return d[0] == 1)
		assert(deployed[0][1] == Vector2(180, 280), "reflejo de coordenadas del invitado")
		assert(arena.lan.guest_elixir < 5.0 and arena.progress.coins == 0)
		await until(func(): return FileAccess.file_exists(folder.path_join("swapped")), "invitado cambia una carta")
		arena.time_left = 0.0
		arena._check_end()
		assert(arena.in_overtime and arena.time_left == 90.0)
		await until(func(): return FileAccess.file_exists(folder.path_join("overtime_seen")), "prórroga sincronizada")
		if scenario == "finish":
			for r in arena.receptors.filter(func(r): return r.team == 1).slice(0, 3):
				r.bound = true
			await until(func(): return arena.result == "win", "resultado del anfitrión")
			assert(arena.reward == 30 and arena.progress.coins == 30)
			var already_delivered: bool = arena.lan.result_delivered
			arena.lan.result_delivered = false
			arena._leave_lan()
			assert(arena.lan.role == "host" and arena.lan.active_match, "no permite salir antes de confirmar el resultado")
			arena.lan.result_delivered = already_delivered
			await until(func(): return arena.lan.result_delivered, "confirmación fiable de resultado")
			assert(arena.progress.coins == 30, "premio único del anfitrión")
		else:
			assert(arena.result == "" and arena.progress.coins == 0)
		arena.lan.close()
		await until(func(): return FileAccess.file_exists(folder.path_join("client_done")), "invitado concluye")
		print("OK: LAN host ", scenario, ": ambos despliegan, prórroga y cierre")
	else:
		await until(func(): return arena.lan._has_snapshot and arena.towers[3].hp == 777.0, "snapshot orientado al invitado")
		assert(arena.units.any(func(u): return u.team == 1), "ve las unidades del anfitrión como rivales")
		var old_hand: Array = arena.hand.duplicate()
		arena.lan._request_play.rpc_id(1, 99, Vector2(180, 800))
		await create_timer(0.1).timeout
		arena.lan._request_play.rpc_id(1, 0, Vector2(180, 100))
		await create_timer(0.1).timeout
		arena.lan._request_play.rpc_id(1, 0, Vector2(NAN, 800))
		await create_timer(0.1).timeout
		assert(arena.hand == old_hand and arena.progress.coins == 0)
		mark("invalid_checked")
		await until(func(): return FileAccess.file_exists(folder.path_join("invalid_rejected")), "host rechazó las órdenes")
		assert(arena.play_card(affordable_slot(), Vector2(180, 800)))
		await until(func(): return arena.hand != old_hand, "mano rota tras jugada aceptada")
		assert(arena.units.any(func(u): return u.team == 0), "ve sus unidades abajo")
		# Cambiar una carta: el anfitrión la acepta una vez y rechaza la segunda antes de tiempo.
		assert(arena.swap_wait == 0.0)
		var incoming: int = arena.queue[0]
		var held: float = arena.elixir
		assert(arena.swap_card(0))
		await until(func(): return arena.swap_wait > 0.0, "cambio de carta aceptado")
		assert(arena.hand[0] == incoming and arena.elixir >= held, "entra la siguiente y no cuesta elixir")
		var kept: Array = arena.hand.duplicate()
		assert(not arena.swap_card(1), "el invitado espera")
		arena.lan._request_swap.rpc_id(1, 1)   # saltándose la espera local
		arena.lan._request_swap.rpc_id(1, 99)
		await create_timer(0.4).timeout
		assert(arena.hand == kept, "el anfitrión también exige la espera")
		mark("swapped")
		await until(func(): return arena.in_overtime, "recibe prórroga")
		mark("overtime_seen")
		if scenario == "finish":
			await until(func(): return arena.result == "lose", "recibe resultado opuesto")
			assert(arena.reward == 10 and arena.progress.coins == 10)
			await until(func(): return arena.lan.role == "", "cierre tras resultado")
			assert(arena.progress.coins == 10, "ni snapshots repetidos ni desconexión duplican el premio")
		else:
			await until(func(): return arena.lan.role == "", "desconexión")
			assert(not arena.started and arena.result == "" and arena.progress.coins == 0, "desconectar no da una victoria ni monedas")
		mark("client_done")
		print("OK: LAN client ", scenario, ": reflejo, mano, resultado y monedas")
	quit()
