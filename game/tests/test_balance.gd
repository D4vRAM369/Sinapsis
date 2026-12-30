# Rebajas de las seis cartas que más dominaban: siguen fuertes, pero más cerca de la media.
extends SceneTree

const Cards = preload("res://cards.gd")


func _card(card_name: String) -> Dictionary:
	for c in Cards.LIST:
		if c.name == card_name:
			return c
	return {}


func _init() -> void:
	var h := _card("Histamina")
	assert(h.damage == 55.0 and h.buff.time == 1.0, "Histamina: daño 55 y lentitud 1 s")
	var p := _card("Psilocina")
	assert(p.damage == 68.0 and p.death_spawn.count == 2, "Psilocina: daño 68 y dos pequeñas al caer")
	var r := _card("Roxy")
	assert(r.damage == 52.0 and is_equal_approx(r.buff.time, 0.6), "Roxy: daño 52 y aturde 0,6 s")
	var g := _card("Glutamato")
	assert(g.damage == 78.0 and g.hp == 430.0, "Glutamato: daño 78 y vida 430")
	var l := _card("Lisérgic")
	assert(is_equal_approx(l.buff.time, 1.2), "Lisérgic confunde 1,2 s")
	assert(l.buff.time < l.hit, "Lisérgic deja un respiro entre golpe y golpe")
	var o := _card("Oxitocina")
	assert(o.heal.amount == 30.0 and o.hp == 650.0, "Oxitocina: cura 30 y vida 650")
	print("OK: rebajas de Histamina, Psilocina, Roxy, Glutamato, Lisérgic y Oxitocina")
	quit()
