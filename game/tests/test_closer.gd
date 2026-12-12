# Test headless: godot --headless --path game --script tests/test_closer.gd --quit-after 300
# Personajes y ataques más grandes y nítidos (D-028): el muñeco se dibuja 1,5× y su archivo
# tiene píxeles de sobra para la pantalla del móvil (1,5× el lienzo); los proyectiles también
# crecen y todos dejan estela.
extends SceneTree

const Cards = preload("res://cards.gd")
const FxLayer = preload("res://fx_layer.gd")
const PHONE := 1.5   # 1080 px de pantalla / 720 de lienzo
var m


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	m.bot_enabled = false
	root.add_child(m)


func _process(_delta: float) -> bool:
	var dopamina: Dictionary = Cards.LIST[0]
	var u = m.spawn_unit(Vector2(360, 900), 0, dopamina)
	assert(u.sprite_size().y >= 80.0, "Miss Dopamina se ve 1,5× más grande (antes 55 px)")
	assert(u.SPRITE_SCALE * PHONE <= 1.0, "el muñeco no se estira en el móvil: el archivo tiene píxeles de sobra")
	for card in Cards.LIST:   # todos los archivos 1,5× más altos (el más bajo medía 85 px)
		if card.has("sprite"):
			assert(card.sprite.get_height() >= 120, card.name + ": sprite sin ampliar")

	var serotonina: Dictionary = Cards.LIST[1]
	assert(FxLayer.projectile_radius(serotonina.projectile) >= 10.0, "proyectil más grande (antes 7)")
	var shooter = m.spawn_unit(Vector2(360, 900), 0, serotonina)
	m.launch_projectile(0, serotonina, m.towers[1], shooter.position)
	for i in 6:
		m.step(0.03)
	assert(m.projectiles.size() == 1 and m.projectiles[0].trail.size() > 2, "todo proyectil deja estela")
	# D-032: las vesículas del fondo no se confunden con chispas de muerte ni proyectiles
	assert(m.VESICLE_ALPHA <= 0.3, "vesículas del fondo atenuadas")
	print("OK: personajes 1,5× más grandes y nítidos, proyectiles más grandes y con estela, fondo tenue")
	quit()
	return true
