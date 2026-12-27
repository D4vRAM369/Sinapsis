# Con la compuerta rota, un grupo entra sin atascarse. Sin rivales ni defensas: solo se mide el paso.
extends SceneTree

const Cards = preload("res://cards.gd")
const DT := 1.0 / 60.0
const GROUP := ["Psilocina", "Glutamato", "Melatonina", "Miss Dopamina", "Morfeo", "Cannabyll", "Roxy"]
var done := false


func card(cname: String) -> Dictionary:
	for c in Cards.LIST:
		if c.name == cname:
			return c
	return {}


# Segundos hasta activar los tres receptores. Comprueba además que nadie atraviesa la pared.
func time_to_win(count: int, team: int) -> float:
	var m = load("res://main.tscn").instantiate()
	m.bot_enabled = false
	root.add_child(m)
	m.started = true
	for t in m.towers:
		if t.team != team:
			t.hp = 0.0
	var line: float = m.MEMBRANE[1 - team]
	var out := 1.0 if team == 0 else -1.0
	for i in count:
		m.spawn_unit(Vector2(300 + (i % 3) * 60, line + out * (120 + (i / 3) * 60)), team, card(GROUP[i]))
	var t := 0.0
	while t < 40.0 and m.crowns(team) < 3:
		var before := {}
		for u in m.units:
			before[u] = u.position.y
		m.step(DT)
		t += DT
		for u in m.units:
			if before.has(u) and (before[u] - line) * out > 0.0 and (u.position.y - line) * out <= 0.0:
				assert(absf(u.position.x - m.GATE_X) <= 44.0, "%s atraviesa la pared en x=%.0f" % [u.data.name, u.position.x])
	m.queue_free()
	return t


func _process(_delta: float) -> bool:
	if done:
		return true
	done = true
	var slow := []
	for team in [0, 1]:
		for count in [3, 5, 7]:
			var t := time_to_win(count, team)
			print("bando %d, %d personajes: %.1f s" % [team, count, t])
			if t > 6.0:
				slow.append(count)
	assert(slow.is_empty(), "atasco en la compuerta rota con %s personajes" % [slow])
	if slow.is_empty():
		print("OK: un grupo cruza la compuerta rota sin atascarse")
	return true
