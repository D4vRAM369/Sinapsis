# Las cuatro sinergias de la alpha.5 en combate: qué cambia y cuándo no debe cambiar nada.
extends SceneTree

const Cards = preload("res://cards.gd")
const GABA := 2
const GLU := 3
const ROXY := 17
const NALOXONO := 21
const GLICINA := 25
const SERINE := 35
const NEUROTROFINA := 31
const MNEMOSINE := 39
const GAS := 46
const ASTROCITO := 52
var arena


func _initialize() -> void:
	run.call_deferred()


func fresh() -> void:
	if arena:
		arena.free()
	arena = load("res://main.tscn").instantiate()
	arena.bot_enabled = false
	root.add_child(arena)


func put(card: int, x: float, y: float, team: int) -> Node2D:
	return arena.spawn_unit(Vector2(x, y), team, Cards.LIST[card])


func hit(card: int, team: int, target: Node2D) -> void:
	arena.apply_hit(Cards.LIST[card], team, target, target.position, Vector2.ZERO)


func shown(kind: String) -> int:
	return arena.fx.filter(func(f): return f.kind == kind).size()


func run() -> void:
	astrocyte()
	naloxone()
	memory()
	gas()
	arena.free()
	print("OK: Astrocito corta el rayo y se alimenta de él, Naloxono protege de Roxy, Neurotrofina refuerza un eco y el gas da prisa")
	quit()


func astrocyte() -> void:
	fresh()
	var star := put(ASTROCITO, 300, 500, 0)
	var friend := put(2, 340, 500, 0)
	star.hp = 500.0
	hit(GLU, 1, star)
	assert(star.hp == 530 and star._stun_t == 0, "el glutamato alimenta a Astrocito: +30 y sin aturdir")
	assert(friend.hp == friend.max_hp and shown("captacion") == 1, "el rayo no salta")
	fresh()
	star = put(ASTROCITO, 300, 500, 0)
	star.hp = star.max_hp - 10
	hit(GLU, 1, star)
	assert(star.hp == star.max_hp and shown("captacion") == 1, "también él solo, y sin pasar de su vida máxima")
	hit(GABA, 1, star)
	assert(star.hp < star.max_hp and star._slow_t > 0, "los demás golpes le afectan como siempre")
	fresh()   # el salto de la descarga NMDA que acaba en él también lo alimenta
	var one := put(2, 160, 500, 0)
	var two := put(2, 200, 500, 0)
	star = put(ASTROCITO, 250, 500, 0)
	star.hp = 500.0
	hit(GLICINA, 1, one)
	hit(GLU, 1, one)
	assert(two.hp < two.max_hp and shown("nmda") == 1)
	assert(star.hp == 530 and star._stun_t == 0)
	fresh()   # el rayo que acaba en Astrocito tampoco da el salto de la descarga NMDA
	var first := put(2, 260, 500, 0)
	star = put(ASTROCITO, 290, 500, 0)
	friend = put(2, 350, 500, 0)
	star.hp = 500.0
	hit(GLU, 1, first)
	assert(star.hp == 530 and first.hp < first.max_hp and friend.hp == friend.max_hp)
	hit(GLICINA, 1, first)   # D-Serina no: tiene cadena propia
	assert(friend.hp == friend.max_hp and friend._stun_t == 0 and shown("captacion") == 1)
	fresh()   # la cadena de otras cartas no se corta
	star = put(ASTROCITO, 300, 500, 0)
	friend = put(2, 340, 500, 0)
	var other: Dictionary = Cards.LIST[GLU].duplicate()
	other.name = "Otra"
	arena.apply_hit(other, 1, star, star.position, Vector2.ZERO)
	assert(friend.hp < friend.max_hp)


func naloxone() -> void:
	fresh()
	var guard := put(NALOXONO, 300, 700, 0)
	var ally := put(2, 380, 700, 0)
	var far := put(2, 600, 700, 0)
	arena.apply_aura(guard)
	guard.hp = 0   # la protección dura aunque Naloxono ya no esté
	hit(ROXY, 1, ally)
	hit(ROXY, 1, far)
	assert(ally._stun_t == 0 and ally.hp == ally.max_hp - Cards.LIST[ROXY].damage, "no se aturde, pero sí recibe el daño")
	assert(far._stun_t == Cards.LIST[ROXY].buff.time and shown("desalojo") == 1)
	hit(GLU, 1, ally)
	assert(ally._stun_t == 0.5, "solo protege de Roxy")
	fresh()
	guard = put(NALOXONO, 300, 700, 0)
	ally = put(2, 380, 700, 0)
	arena.apply_aura(guard)
	guard.position.x = 9000
	for i in 21:
		ally.step(0.1)
	hit(ROXY, 1, ally)
	assert(ally._stun_t == Cards.LIST[ROXY].buff.time, "a los 2 s se acaba")


func memory() -> void:
	for mini in Cards.MINIS.values():
		assert(mini.has("sprite"), mini.name + " se ve como su carta, no como una letra")
	for case in [[0, true, 480.0], [1, true, 320.0], [0, false, 320.0]]:   # aliada, rival, aliada caída
		fresh()
		var giant := put(MNEMOSINE, 200, 400, 0)
		var helper := put(NEUROTROFINA, 600, 1000, case[0])
		if not case[1]:
			helper.hp = 0
		arena._on_death(giant)
		var echoes: Array = arena.units.filter(func(u): return u.data.name == "Eco de Mnemósine")
		assert(echoes.size() == 2 and echoes[0].hp == case[2] and echoes[0].max_hp == case[2])
		assert(echoes[0].sprite == giant.sprite and echoes[0].sprite_size().y < giant.sprite_size().y, "el eco se reconoce como Mnemósine")
		assert(echoes[1].hp == 320 and echoes[0].damage == echoes[1].damage)
		assert(shown("recuerdo") == (1 if case[2] == 480.0 else 0))
		var row: Dictionary = arena.network_view.capture(arena).units.filter(func(r): return r.card < 0)[0]
		assert(row.max_hp == case[2], "el invitado de una sala también lo ve")


func gas() -> void:
	for with_gas in [true, false]:
		fresh()
		var enemy := put(2, 300, 500, 1)
		var near := put(0, 300, 600, 0)
		var far := put(0, 300, 700, 0)
		var source: Node2D
		if with_gas:
			source = put(GAS, 600, 1000, 0)   # en cualquier parte
		put(GAS, 100, 100, 1)        # el del rival no cuenta
		hit(GLU, 0, enemy)
		assert(near._haste_t == 0, "una sola llave no abre la puerta")
		hit(SERINE, 0, enemy)
		assert(near._haste_t == (3.0 if with_gas else 0.0) and far._haste_t == 0 and enemy._haste_t == 0)
		assert(near.gas_t == near._haste_t and far.gas_t == 0, "la prisa vale también para golpear")
		var punches := [near, far].map(func(u): u._cd = 9.0; u.step(0.1); return 9.0 - u._cd)
		assert(is_equal_approx(punches[0] / punches[1], 1.35 if with_gas else 1.0), "golpea un 35 % más rápido")
		assert(shown("gas") == (1 if with_gas else 0))
		if with_gas:
			assert(arena.fx.filter(func(f): return f.kind == "gas")[0].to == arena.Unit.seen(source), "el gas sale de Óxido Nítrico, no del rival")
