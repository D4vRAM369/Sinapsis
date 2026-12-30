# El sueño no se alarga y al despertar hay un segundo a salvo: nadie muere sin haber despertado.
extends SceneTree

const Cards = preload("res://cards.gd")
const DT := 1.0 / 60.0
var _done := false


func _card(id: String) -> Dictionary:
	return Cards.LIST.filter(func(c): return c.name == id)[0]


func _arena() -> Node2D:
	var m = load("res://main.tscn").instantiate()
	m.bot_enabled = false
	root.add_child(m)
	m.started = true
	return m


func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	var m := _arena()
	var u = m.spawn_unit(Vector2(540, 560), 1, _card("GABA"))
	u.apply_buff("stun", 1.5)
	for i in 60:
		m.step(DT)
	u.apply_buff("stun", 1.5)
	assert(u._stun_t < 0.6, "el segundo golpe no debe alargar el sueño")
	for i in 40:
		m.step(DT)
	assert(u._stun_t == 0.0 and u.state != "stunned", "despierta cuando acaba el primer sueño")
	u.apply_buff("stun", 1.5)
	assert(u._stun_t == 0.0, "recién despierto, no se le puede dormir")
	for i in 60:
		m.step(DT)
	u.apply_buff("stun", 1.5)
	assert(u._stun_t == 1.5, "pasado el respiro, se le puede volver a dormir")
	u.apply_status("cleanse", 0.6, u)
	assert(u._stun_t == 0.0, "Naloxono y Orexina siguen despertando")
	for i in 30:
		m.step(DT)
	u.apply_buff("stun", 1.5)
	assert(u._stun_t == 0.0, "si le despierta un aliado también tiene respiro")
	for i in 31:
		m.step(DT)
	u.apply_buff("stun", 1.5)
	assert(u._stun_t == 1.5, "el respiro dura un segundo, no más")
	m.free()

	# Un gigante contra una, dos y tres cartas de sueño.
	for group in [["Melatonina"], ["Melatonina", "Acetilcolina"], ["Melatonina", "Roxy", "Acetilcolina"]]:
		m = _arena()
		var giant = m.spawn_unit(Vector2(540, 560), 1, _card("Encefalín"))
		for i in group.size():
			m.spawn_unit(Vector2(500 + i * 40, 660), 0, _card(group[i]))
		var asleep := 0.0
		var longest := 0.0
		var awake := 0.0
		var shortest := 99.0
		var slept := false
		var hits := 0
		for i in 900:
			m.step(DT)
			if giant._stun_t > 0:
				if slept and awake > 0.0:
					shortest = minf(shortest, awake)
				slept = true
				awake = 0.0
				asleep += DT
				longest = maxf(longest, asleep)
			else:
				awake += DT
				asleep = 0.0
			if giant._strike == 0.18:
				hits += 1
		assert(longest > 0.7 and longest < 1.6, "%s: duerme a ratos, no sin fin: %.1f s" % [group, longest])
		assert(shortest > 0.95, "%s: entre sueño y sueño pasa un segundo: %.2f s" % [group, shortest])
		assert(hits > 0, "%s: el gigante consigue golpear" % [group])
		print("%s: racha %.1f s, despierto al menos %.2f s, %d golpes" % [group, longest, shortest, hits])
		m.free()

	# Oppiunman duerme a quien le pega; el respiro vale también para él.
	m = _arena()
	var tank = m.spawn_unit(Vector2(540, 560), 1, _card("Oppiunman"))
	var fast = m.spawn_unit(Vector2(540, 600), 0, _card("Metaxelerón"))
	var woke := 99.0
	var naps := 0
	var was := false
	for i in 480:
		m.step(DT)
		if not is_instance_valid(fast) or fast.hp <= 0:
			break
		if fast._stun_t > 0 and not was:
			naps += 1
			assert(woke > 0.95, "Oppiunman lo durmió %.2f s después de despertar" % woke)
		if fast._stun_t <= 0:
			woke = woke + DT if not was else 0.0
		was = fast._stun_t > 0
	assert(naps >= 2 and tank.hp < tank.max_hp, "Oppiunman sigue durmiendo a quien le pega")
	m.free()
	print("OK: el sueño no se alarga y deja un segundo despierto")
	return true
