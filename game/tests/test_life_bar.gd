# La vida de las defensas se ve aunque un grupo las tape.
extends SceneTree

const Cards = preload("res://cards.gd")
const FxLayer = preload("res://fx_layer.gd")
const NetworkView = preload("res://network_view.gd")
var m


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	m.bot_enabled = false
	root.add_child(m)
	m.started = true


func _process(_delta: float) -> bool:
	for t in m.towers:
		for i in 8:   # ocho personajes amontonados delante de cada defensa
			m.spawn_unit(t.position + Vector2(i * 6 - 24, 20 + i * 3), 1 - t.team, Cards.LIST[i])
	m.step(0.05)
	var front := -4096
	for u in m.units:
		front = maxi(front, u.z_index)
	var fx: Node2D = null
	for n in m.get_children():
		if n is FxLayer:
			fx = n
	for t in m.towers:
		var bar: Node2D = t.find_child("Life", false, false)
		assert(bar != null, "la defensa no tiene barra propia")
		assert(not bar.z_as_relative and bar.z_index > front, "un personaje tapa la vida de la defensa")
		assert(bar.z_index < fx.z_index, "la vida tapa los disparos y el tutorial")
		assert(bar.visible, "la vida se ve con la defensa en pie")
		t.take_damage(t.max_hp * 10.0)
		assert(not bar.visible, "una defensa caída no enseña vida")
	m.level_defenses()   # empieza otra partida: defensas enteras
	for t in m.towers:
		assert(t.find_child("Life", false, false).visible, "la vida vuelve en la partida siguiente")
	# El invitado de una sala no simula: solo recibe la vida. La barra debe seguirla igual.
	var guest = load("res://main.tscn").instantiate()
	guest.bot_enabled = false
	root.add_child(guest)
	guest.started = false   # el invitado no simula
	m.towers[0].hp = 0.0
	m.lan.guest_hand = [0, 1, 2, 3]   # sin mano, el invitado descarta los datos
	m.lan.guest_queue = [4, 5, 6, 7]
	NetworkView.new().apply(guest, NetworkView.new().capture(m))
	for i in 6:   # el invitado ve el campo girado: la defensa 0 es su 3
		assert(guest.towers[i].find_child("Life", false, false).visible == (i != 3), "el invitado ve la vida que recibe")
	print("OK: la vida de las seis defensas queda por encima de los personajes")
	quit()
	return true
