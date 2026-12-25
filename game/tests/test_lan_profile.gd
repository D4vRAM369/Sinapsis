# El anfitrión acepta solo mazos y niveles válidos antes de empezar la partida.
extends SceneTree

const Cards = preload("res://cards.gd")
const Progress = preload("res://progress.gd")
const Lan = preload("res://lan_session.gd")

var frame := 0
var lobby: Node


func _initialize() -> void:
	var levels: Array = []
	levels.resize(Cards.LIST.size())
	levels.fill(1)
	assert(Lan.valid_profile(range(Cards.DECK_SIZE), levels, 1))
	assert(Lan.valid_profile(range(Cards.LIST.size()), levels, Progress.MAX_LEVEL))
	for broken in [[], range(Cards.DECK_SIZE - 1), range(Cards.LIST.size() + 1), [0, 0, 1, 2, 3, 4, 5, 6], [0, 1, 2, 3, 4, 5, 6, -1], [0, 1, 2, 3, 4, 5, 6, 99], [0, 1, 2, 3, 4, 5, 6, "7"]]:
		assert(not Lan.valid_profile(broken, levels, 1), "rechaza mazo incompleto, duplicado o índices inválidos")
	assert(not Lan.valid_profile(range(Cards.DECK_SIZE), [], 1), "rechaza niveles incompletos")
	for bad_level in [0, Progress.MAX_LEVEL + 1, "1", 1.5]:
		var broken := levels.duplicate()
		broken[0] = bad_level
		assert(not Lan.valid_profile(range(Cards.DECK_SIZE), broken, 1), "niveles enteros y acotados")
	assert(not Lan.valid_profile(range(Cards.DECK_SIZE), levels, 0))
	assert(not Lan.valid_profile(range(Cards.DECK_SIZE), levels, Progress.MAX_LEVEL + 1))
	assert(not Lan.valid_profile(range(Cards.DECK_SIZE), levels, 1, Lan.version() + 1), "misma versión del protocolo")
	# Cambiar el coste de una carta o su orden es otra versión aunque nadie suba PROTOCOL.
	var tweaked := Cards.LIST.duplicate(true)
	tweaked[0].cost += 1
	assert(Lan.version(tweaked) != Lan.version(), "un coste distinto cambia la versión")
	var swapped := Cards.LIST.duplicate()
	swapped.reverse()
	assert(Lan.version(swapped) != Lan.version(), "otro orden de cartas cambia la versión")
	assert(Lan.version(Cards.LIST.duplicate(true)) == Lan.version(), "mismas cartas, misma versión")
	# Android: el teclado numérico no tiene punto y el decimal solo admite uno; una IP lleva tres.
	lobby = preload("res://lan_lobby.gd").new()
	root.add_child(lobby)


func _process(_delta: float) -> bool:
	frame += 1
	lobby.show()   # oculta no se coloca: se mide como la ve el jugador
	if frame < 3:
		return false
	var ip_field: LineEdit = lobby.find_child("HostIP", true, false)
	assert(ip_field.virtual_keyboard_type == LineEdit.KEYBOARD_TYPE_URL, "teclado de la IP con punto")
	# etiquetas con autowrap sin ancho estiraban la sala hasta dejarla vacía en pantalla.
	assert(lobby.size.y <= 1280, "la sala cabe en la pantalla vertical (mide %d)" % lobby.size.y)
	print("OK: perfil LAN, mazo único, niveles acotados, protocolo compatible y teclado de IP con punto")
	return true
