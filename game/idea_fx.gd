# Diez sinergias: datos y dibujo, para la pantalla Sinergias y la demo grabada.
# `live`: ya funciona en las partidas (synergies.gd) y fx_layer usa su dibujo. Las demás solo se ven.
# `a` causa el efecto, `b` lo recibe y `c` es el tercero, si lo hay. `t` va de 0 a 1.
# Rojo y azul quedan para los bandos.
extends RefCounted

const Cards = preload("res://cards.gd")
const DARK := Color("190e36")
const HEAD := Vector2(0, -98)   # del centro del cuerpo a encima de la cabeza
const HEAL := Color("80ed99")
const GOLD := Color("ffda72")
const ORANGE := Color("ff982d")
const TEAL := Color("58f2cd")
const VIOLET := Color("bc65ff")
const GREEN := Color("8df06a")
const PINK := Color("ff9bd2")
const START := 1.5    # s de situación antes del efecto
const LENGTH := 2.8   # lo que dura aquí, para poder leerlo; en una partida sería más corto
const CYCLE := 4.6
const GAS_AT := Vector2(545, 640)   # Óxido Nítrico en su lección: de él sale el gas
const MAO := -1       # en `units`, la defensa en lugar de una carta
# units: [carta, centro del cuerpo, bando]
const LIST := [
	{"pair": [26, "+", 27], "kind": "despertar", "steps": ["GABA está dormido", "El disparo cae cerca", "¡Despierta!"], "a": Vector2(190, 680), "b": Vector2(480, 500), "c": Vector2(400, 610),
		"units": [[26, Vector2(150, 700), 0], [27, Vector2(250, 660), 0], [2, Vector2(400, 610), 0], [5, Vector2(520, 460), 1]],
		"rule": "Si Histamina dispara cerca de Orexina, su impacto despertaría también a los aliados dormidos.",
		"fact": "La orexina es el despertador que activa a otras neuronas, como las que liberan histamina. Juntas sostienen la vigilia."},
	{"pair": [45, "×", 49], "kind": "calma", "steps": ["Sustancia P enseña sus púas", "El escudo las redondea", "Apenas frenan"], "a": Vector2(360, 455), "b": Vector2(360, 640), "c": Vector2(0, 0),
		"units": [[49, Vector2(360, 455), 1], [0, Vector2(360, 640), 0], [45, Vector2(235, 690), 0]],
		"rule": "El escudo de Encefalín amortiguaría la lentitud que dejan las púas de Sustancia P.",
		"fact": "La sustancia P lleva avisos de dolor. En células de laboratorio, una encefalina hizo que se liberara menos: el aviso sale más débil."},
	{"pair": [42, "×", 3], "kind": "retorno", "steps": ["Glutamato ataca", "2-Araquidon responde", "El atacante queda frenado"], "a": Vector2(250, 450), "b": Vector2(440, 670), "c": Vector2(0, 0),
		"units": [[42, Vector2(440, 670), 0], [3, Vector2(250, 450), 1]],
		"rule": "2-Araquidon devolvería un freno a quien le ataque.",
		"fact": "El 2-AG es una señal retrógrada, un mensaje de vuelta: la neurona que recibe demasiado le pide a la que envía que baje el volumen."},
	{"live": true, "pair": [52, "×", 3], "kind": "captacion", "steps": ["El rayo rival busca dos cartas", "Llega primero a Astrocito", "Se queda en él y le da vida"], "a": Vector2(250, 440), "b": Vector2(420, 650), "c": Vector2(0, 0),
		"units": [[52, Vector2(420, 650), 0], [3, Vector2(250, 440), 1], [0, Vector2(540, 700), 0]],
		"rule": "Si el rayo de un Glutamato rival llega a tu Astrocito, se queda en él: no lo aturde y le da 30 de vida. Ponlo delante.",
		"fact": "Los astrocitos limpian la sinapsis: recogen el glutamato sobrante con sus transportadores. Una parte la reciclan y otra la usan como energía."},
	{"live": true, "pair": [21, "×", 17], "kind": "desalojo", "steps": ["Naloxono ocupa la cerradura", "El acorde de Roxy no puede entrar", "Tu carta sigue despierta"], "a": Vector2(230, 690), "b": Vector2(390, 640), "c": Vector2(500, 440),
		"units": [[21, Vector2(230, 690), 0], [2, Vector2(390, 640), 0], [17, Vector2(500, 440), 1]],
		"rule": "Roxy no puede aturdir a quien está junto a Naloxono. La protección dura 2 s más cuando se aleja.",
		"fact": "La oxicodona y la naloxona compiten por el mismo receptor opioide. La naloxona lo ocupa sin activarlo y deja fuera a la otra."},
	{"live": true, "pair": [31, "+", 39], "kind": "recuerdo", "steps": ["Mnemósine cae y deja dos ecos", "Neurotrofina refuerza uno a distancia", "El eco reforzado aguanta más"], "a": Vector2(180, 660), "b": Vector2(370, 600), "c": Vector2(530, 600),
		"units": [[31, Vector2(180, 660), 0], [3, Vector2(450, 420), 1]],
		"rule": "Si Neurotrofina sigue viva cuando cae Mnemósine, un eco nace con un 50 % más de vida que el otro. Da igual la distancia.",
		"fact": "Aprender refuerza conexiones entre neuronas. El BDNF, una neurotrofina, ayuda a que ese refuerzo dure, como quien afianza un sendero."},
	{"live": true, "pair": [3, "+", 46], "kind": "gas", "steps": ["Glutamato y D-Serina ponen las dos llaves", "Óxido Nítrico suelta su gas", "Tus cartas andan y golpean más deprisa"], "a": Vector2(190, 650), "b": Vector2(330, 480), "c": Vector2(360, 680),
		"units": [[3, Vector2(190, 650), 0], [35, Vector2(360, 680), 0], [46, GAS_AT, 0], [5, Vector2(330, 480), 1]],
		"rule": "Junta las dos llaves del NMDA con Óxido Nítrico vivo en cualquier parte: tus cartas cercanas al rival andan y golpean un 35 % más deprisa 3 s.",
		"fact": "Al abrirse el receptor NMDA entra calcio y la neurona fabrica óxido nítrico. Ese gas ensancha los vasos cercanos y llega más sangre."},
	{"pair": [6, "+", 43], "kind": "atasco", "steps": ["MAO funciona", "Las lianas la rodean", "MAO deja de disparar"], "a": Vector2(210, 660), "b": Vector2(360, 490), "c": Vector2(520, 660),
		"units": [[6, Vector2(210, 660), 0], [43, Vector2(520, 660), 0], [MAO, Vector2(360, 490), 1]],
		"rule": "Juntas contra MAO, una haría el daño y la otra interrumpiría sus disparos.",
		"fact": "La enzima MAO-A descompone mensajeros como la serotonina. La harmina de Serpiente y la harmalina son inhibidores: atascan esa máquina."},
	{"pair": [3, "+", 2], "kind": "conversion", "steps": ["Glutamato prepara su rayo", "El último salto se calma", "Llega como un freno"], "a": Vector2(220, 680), "b": Vector2(260, 480), "c": Vector2(520, 470),
		"units": [[3, Vector2(220, 680), 0], [2, Vector2(400, 690), 0], [5, Vector2(260, 480), 1], [17, Vector2(520, 470), 1]],
		"rule": "Con GABA cerca, el último salto del rayo frenaría en vez de aturdir.",
		"fact": "El acelerador puede volverse freno: dentro de algunas neuronas, la enzima GAD transforma el glutamato en GABA."},
	{"pair": [47, "×", 0], "kind": "apagon", "steps": ["El escuadrón va a toda velocidad", "Adenosina suelta su arena", "Avanzan más despacio"], "a": Vector2(360, 600), "b": Vector2(360, 480), "c": Vector2(0, 0),
		"units": [[47, Vector2(360, 600), 0], [0, Vector2(360, 480), 1], [0, Vector2(275, 490), 1], [0, Vector2(445, 490), 1]],
		"rule": "Adenosina frenaría más al escuadrón de Miss Dopamina.",
		"fact": "En ciertas neuronas del movimiento, los receptores A2A de la adenosina y D2 de la dopamina se oponen, como un freno y un acelerador."},
]


static func pick(live: bool) -> Array:
	return LIST.filter(func(idea): return idea.has("live") == live)


static func title(idea: Dictionary) -> String:
	var names := [Cards.LIST[idea.pair[0]].name, Cards.LIST[idea.pair[2]].name].map(func(n): return TranslationServer.translate(n))
	return "%s %s %s" % [names[0], idea.pair[1], names[1]]


# Rótulo del momento: qué pasa antes, cómo se encuentran y qué cambia.
static func step(idea: Dictionary, clock: float) -> String:
	var t := (clock - START) / LENGTH
	return idea.steps[0 if t < 0 else (1 if t < 0.5 else 2)]


# Quién es quién: con su nombre solo quien hace falta; los demás podrían ser cualquiera.
static func label(idea: Dictionary, spec: Array) -> String:
	if spec[0] == MAO:
		return "MAO"
	var name: String = Cards.LIST[spec[0]].name
	if spec[0] in idea.pair or idea.steps.any(func(step): return step.contains(name)):
		return name
	return "Cualquier rival" if spec[2] == 1 else "Otra carta tuya"


static func play(on: CanvasItem, idea: Dictionary, clock: float) -> void:
	var t := (clock - START) / LENGTH
	if t < 0:
		_before(on, idea, clampf(clock / START, 0, 1))
	elif t <= 1:
		draw(on, idea.kind, idea.a, idea.b, idea.c, t)
	elif idea.kind == "recuerdo":
		_echoes(on, idea.b, idea.c, 1, 0)


# La situación previa, solo donde hace falta para entender el efecto. `p` va de 0 a 1.
static func _before(on: CanvasItem, idea: Dictionary, p: float) -> void:
	var a: Vector2 = idea.a
	var b: Vector2 = idea.b
	var c: Vector2 = idea.c
	match idea.kind:
		"despertar":
			for i in 3:
				_z(on, c + HEAD + Vector2(38 + i * 20, -8 - i * 20 + sin(p * 9 + i) * 4), 9 + i * 2, VIOLET)
			if p > 0.6:
				on.draw_circle(Vector2(250, 640).lerp(b, (p - 0.6) / 0.4), 10, PINK)
		"retorno":
			if p > 0.5:
				_zigzag(on, a, b, ORANGE, p, 1 - (p - 0.5) * 2)
		"desalojo":
			_lock(on, b, smoothstep(0.3, 0.8, p), 1)
		"recuerdo":   # la giganta se desvanece y quedan sus dos ecos
			var gone := smoothstep(0.35, 0.8, p)
			_echoes(on, b, c, gone, gone)
			_art(on, Cards.LIST[39].sprite, (b + c) / 2 + Vector2(0, -22), 150, 1 - gone)
		"gas":
			for i in 2:   # las dos llaves, una detrás de otra
				var k := (p - 0.25 - i * 0.35) / 0.35
				if k > 0:
					_zigzag(on, [a, c][i], b, [ORANGE, GOLD][i], p, clampf(1 - k * 0.7, 0, 1))
			_gate(on, b + HEAD, 0, smoothstep(0.25, 0.35, p), smoothstep(0.6, 0.7, p))


static func draw(on: CanvasItem, kind: String, a: Vector2, b: Vector2, c: Vector2, t: float) -> void:
	var fade := 1.0 - smoothstep(0.8, 1.0, t)
	match kind:
		"despertar": _wake(on, b, c, t, fade)
		"calma": _soothe(on, a, b, t, fade)
		"retorno": _return(on, a, b, t, fade)
		"captacion": _absorb(on, a, b, t, fade)
		"desalojo": _block(on, c, b, t, fade)
		"recuerdo": _remember(on, a, b, c, t, fade)
		"gas": _gas(on, b, [a, c], t, fade)
		"atasco": _jam(on, a, b, c, t, fade)
		"conversion": _convert(on, a, b, c, t, fade)
		"apagon": _dim(on, a, [b, b + Vector2(-85, 10), b + Vector2(85, 10)], t, fade)


# La señal en la partida: `at` son los pies de quien recibe el efecto y `from`, de dónde viene.
static func live(on: CanvasItem, kind: String, at: Vector2, from: Vector2, t: float) -> void:
	var fade := 1.0 - smoothstep(0.75, 1.0, t)
	var body := at + Vector2(0, -38)
	match kind:
		"captacion": _absorb(on, from, body, t, fade)
		"desalojo": _block(on, from, body, t, fade)
		"recuerdo": _branch(on, from + Vector2(0, -38), body, smoothstep(0.0, 0.4, t), fade)
		"gas": _breath(on, from + Vector2(0, -38), body, t, fade)


# Orexina + Histamina: donde cae el disparo amanece y las Z se rompen.
static func _wake(on: CanvasItem, at: Vector2, ally: Vector2, t: float, fade: float) -> void:
	var rise := smoothstep(0.1, 0.5, t)
	_ring(on, at + Vector2(0, 38), 130 * smoothstep(0.0, 0.4, t), GOLD, fade * 0.8)
	var sun := ally + HEAD + Vector2(0, 34 * (1 - rise))
	on.draw_circle(sun, 27, Color(DARK, fade * 0.9))
	on.draw_circle(sun, 13, Color(GOLD, fade))
	for i in 10:
		var ray := Vector2.RIGHT.rotated(i * TAU / 10 + t)
		on.draw_line(sun + ray * 18, sun + ray * (18 + 17 * rise), Color(GOLD, fade), 4, true)
	var drop := smoothstep(0.15, 0.7, t)
	for i in 3:   # las Z salen despedidas y se deshacen
		var p := ally + HEAD + Vector2(38 + i * 20 + 34 * drop, -8 - i * 20 + 26 * drop)
		_z(on, p, 9 + i * 2, Color(VIOLET, 1 - drop))


# Encefalín × Sustancia P: las púas llegan afiladas y se redondean contra el escudo.
static func _soothe(on: CanvasItem, a: Vector2, b: Vector2, t: float, fade: float) -> void:
	var dome := smoothstep(0.0, 0.2, t)
	on.draw_circle(b, 58 * dome, Color(PINK, 0.2 * fade))
	on.draw_arc(b, 58 * dome, 0, TAU, 48, Color(PINK, fade), 4, true)
	var from := a.direction_to(b)
	for i in 5:
		var hit := clampf((t - 0.12 - i * 0.07) / 0.3, 0, 1)
		var dir := from.rotated((i - 2) * 0.33)
		var edge := b - dir * 62
		var p := (a + dir * 30).lerp(edge - dir * 32, hit)
		if hit < 1:
			var side := dir.orthogonal() * 11
			on.draw_colored_polygon(PackedVector2Array([p + dir * 32, p + side, p - side]), Color(ORANGE, fade))
		else:   # ya no pincha: gota que resbala y se apaga
			var fall := clampf((t - 0.42 - i * 0.07) / 0.35, 0, 1)
			on.draw_circle(edge + Vector2(0, 40 * fall * fall), 8 * (1 - fall * 0.6), Color(PINK.lerp(ORANGE, 1 - fall), fade * (1 - fall * 0.7)))
			on.draw_arc(b, 58 + 14 * fall, (-dir).angle() - 0.25, (-dir).angle() + 0.25, 10, Color(Color.WHITE, fade * (1 - fall)), 3, true)


# 2-Araquidon × atacante: el mensaje vuelve por donde vino y frena al que lo envió.
static func _return(on: CanvasItem, attacker: Vector2, b: Vector2, t: float, fade: float) -> void:
	var go := smoothstep(0.0, 0.55, t)
	var bend := (b + attacker) / 2 + (attacker - b).orthogonal().normalized() * 95
	var path := PackedVector2Array()
	for i in 25:
		var s := go * i / 24.0
		path.append(b.lerp(bend, s).lerp(bend.lerp(attacker, s), s))
	if go > 0.02:
		on.draw_polyline(path, Color(GREEN, 0.3 * fade), 16, true)
		on.draw_polyline(path, Color(GREEN, fade), 5, true)
		var tip := path[24]
		var dir := path[22].direction_to(tip)
		var side := dir.orthogonal() * 15
		on.draw_colored_polygon(PackedVector2Array([tip + dir * 20, tip + side - dir * 8, tip - side - dir * 8]), Color(GREEN.lightened(0.3), fade))
	if t > 0.5:
		_brake(on, attacker + HEAD, (t - 0.5) / 0.5, fade, GREEN)


# Astrocito × Glutamato: el rayo se curva hacia la estrella, que se lo bebe.
static func _absorb(on: CanvasItem, a: Vector2, star: Vector2, t: float, fade: float) -> void:
	var drink := smoothstep(0.2, 0.75, t)
	if drink < 1:
		_zigzag(on, a.lerp(star, drink), star, ORANGE, t, fade)
	for i in 10:   # chispas en espiral hacia el centro
		var s := fmod(t * 1.8 + i * 0.1, 1.0)
		var p := star + Vector2.RIGHT.rotated(i * TAU / 10 + s * 4) * 74 * (1 - s)
		on.draw_circle(p, 5 * (1 - s) + 1, Color(ORANGE.lerp(GOLD, s), fade * (1 - drink * 0.7)))
	var grow := 20 + 10 * drink + 6 * sin(clampf((t - 0.7) / 0.2, 0, 1) * PI)
	on.draw_circle(star + HEAD, grow + 9, Color(DARK, fade * 0.9))
	var points := PackedVector2Array()
	for i in 10:
		points.append(star + HEAD + Vector2.UP.rotated(i * TAU / 10) * grow * (1.0 if i % 2 == 0 else 0.45))
	on.draw_colored_polygon(points, Color(GOLD, fade))
	var rise := clampf((t - 0.5) / 0.5, 0, 1)   # cruces verdes que suben: le da vida
	for i in 3 if rise > 0 else 0:
		var c := star + Vector2((i - 1) * 30, -34 - 46 * rise - (14 if i == 1 else 0))
		on.draw_line(c - Vector2(9, 0), c + Vector2(9, 0), Color(HEAL, fade), 6)
		on.draw_line(c - Vector2(0, 9), c + Vector2(0, 9), Color(HEAL, fade), 6)


# Naloxono × Roxy: la cerradura ya está ocupada y la llave de Roxy rebota.
static func _block(on: CanvasItem, roxy: Vector2, b: Vector2, t: float, fade: float) -> void:
	_lock(on, b, 1, fade)
	var p := b + HEAD + Vector2(0, -8)
	var side := signf(roxy.x - p.x) if roxy.x != p.x else 1.0
	var touch := p + Vector2(20 * side, -34)
	var go := smoothstep(0.0, 0.4, t)
	var out := smoothstep(0.4, 0.8, t)
	var ball := roxy.lerp(touch, go) + Vector2(80 * side * out, -30 * sin(out * PI) + 40 * out)
	on.draw_circle(ball, 14, Color(VIOLET, fade * (1 - out)))
	on.draw_circle(ball + Vector2(-4, -4), 4, Color(Color.WHITE, 0.7 * fade * (1 - out)))
	if t > 0.4:
		on.draw_arc(p, 36 + 24 * out, 0, TAU, 40, Color(ORANGE, fade * (1 - out)), 4, true)


# El receptor opioide, una copa abierta, y la pieza de Naloxono que la tapa.
static func _lock(on: CanvasItem, b: Vector2, plugged: float, fade: float) -> void:
	var p := b + HEAD + Vector2(0, -8)
	on.draw_circle(p, 36, Color(DARK, fade * 0.92))
	on.draw_arc(p, 30, -PI * 0.28, PI * 1.28, 36, Color(TEAL, fade), 7, true)
	var plug := p + Vector2(0, -62 * (1 - plugged))
	on.draw_rect(Rect2(plug - Vector2(13, 13), Vector2(26, 26)), Color(ORANGE, fade * smoothstep(0.0, 0.3, plugged)))


# Neurotrofina + Mnemósine: una rama crece hasta un eco. Llega el golpe: el conectado aguanta, el otro no.
static func _remember(on: CanvasItem, a: Vector2, echo: Vector2, other: Vector2, t: float, fade: float) -> void:
	var grow := smoothstep(0.0, 0.4, t)
	_branch(on, a, echo, grow, fade)
	var hit := clampf((t - 0.5) / 0.2, 0, 1)
	_echoes(on, echo, other, 1, 1 - smoothstep(0.58, 0.75, t))
	if grow > 0.9:
		_halo(on, echo, fade)
	if hit > 0 and hit < 1:   # el mismo rayo rival contra los dos
		for victim in [echo, other]:
			_zigzag(on, Vector2(450, 420), victim + Vector2(0, -30), ORANGE, t, 1 - hit)
	if t > 0.58:
		var pop := smoothstep(0.58, 0.85, t)
		on.draw_arc(echo, 48 + 22 * pop, 0, TAU, 48, Color(Color.WHITE, 1 - pop), 4, true)
		for i in 8:   # el otro se deshace
			on.draw_circle(other + Vector2.RIGHT.rotated(i * TAU / 8) * 46 * pop, 6 * (1 - pop) + 1, Color(GOLD, 1 - pop))


static func _halo(on: CanvasItem, echo: Vector2, fade: float) -> void:
	on.draw_circle(echo, 48, Color(GOLD, 0.18 * fade))
	on.draw_arc(echo, 48, 0, TAU, 48, Color(GOLD, fade), 5, true)


static func _branch(on: CanvasItem, a: Vector2, echo: Vector2, grow: float, fade: float) -> void:
	var side := a.direction_to(echo).orthogonal()
	var path := PackedVector2Array()
	for i in 21:
		var s := grow * i / 20.0
		path.append(a.lerp(echo, s) + side * sin(s * TAU) * 14)
	if grow > 0.02:
		on.draw_polyline(path, Color(GREEN, 0.25 * fade), 24, true)
		on.draw_polyline(path, Color(GREEN, fade), 3 + 5 * grow, true)
	for i in 3:   # brotes a los lados
		var s := 0.25 + i * 0.22
		var bud := smoothstep(s, s + 0.2, grow)
		if bud > 0:
			var stem := a.lerp(echo, s) + side * sin(s * TAU) * 14
			var end := stem + (side * (1 if i % 2 else -1) + a.direction_to(echo) * 0.6) * 24 * bud
			on.draw_line(stem, end, Color(GREEN, fade), 3, true)
			on.draw_circle(end, 6 * bud, Color(GOLD, fade))


static func _echoes(on: CanvasItem, echo: Vector2, other: Vector2, first: float, second: float) -> void:
	_art(on, Cards.LIST[39].sprite, echo, 76, first)
	_art(on, Cards.LIST[39].sprite, other, 76, second)


static func _art(on: CanvasItem, art: Texture2D, at: Vector2, height: float, alpha: float) -> void:
	var area := art.get_size() * height / art.get_height()
	on.draw_texture_rect(art, Rect2(at - area / 2, area), false, Color(1, 1, 1, alpha))


# Glutamato + Óxido Nítrico: se abre la puerta, entra calcio y el gas da prisa a los aliados.
static func _gas(on: CanvasItem, b: Vector2, allies: Array, t: float, fade: float) -> void:
	var gate := b + HEAD
	_gate(on, gate, smoothstep(0.0, 0.12, t), fade, fade)
	for i in 6:   # el calcio que entra avisa a Óxido Nítrico, que es quien suelta el gas
		var k := clampf((t - 0.05 - i * 0.04) / 0.2, 0, 1)
		if k > 0 and k < 1:
			on.draw_circle(gate.lerp(GAS_AT, k) + Vector2(0, sin(i * 2.3) * 9), 6, Color(Color.WHITE, fade))
	var puff := smoothstep(0.2, 0.45, t)
	for j in 9:
		on.draw_circle(GAS_AT + Vector2.RIGHT.rotated(j * TAU / 9 + t) * (30 + 34 * puff), 14, Color(PINK, 0.6 * sin(puff * PI)))
	for ally in allies:
		_breath(on, GAS_AT, ally, clampf((t - 0.3) / 0.7, 0, 1), fade)


# Burbujas que llegan a un aliado y flechas de prisa que suben a su lado.
static func _breath(on: CanvasItem, from: Vector2, ally: Vector2, t: float, fade: float) -> void:
	var go := smoothstep(0.0, 0.35, t)
	if t > 0 and go < 1:
		for j in 6:
			on.draw_circle(from.lerp(ally, maxf(0, go - j * 0.08)) + Vector2(0, sin(j * 2 + t * 20) * 8), 14 - j * 2, Color(PINK, 0.7 - j * 0.1))
	if go < 1:
		return
	var puff := smoothstep(0.35, 0.8, t)
	for j in 9:
		on.draw_circle(ally + Vector2.RIGHT.rotated(j * TAU / 9 + t) * (34 + 30 * puff), 13 * (1 - puff * 0.6), Color(PINK, 0.6 * fade * (1 - puff)))
	for side in [-1, 1]:
		for j in 3:
			var rise := fmod(t * 2.5 + j / 3.0, 1.0)
			var p := ally + Vector2(side * 52, 40 - 90 * rise)
			on.draw_polyline(PackedVector2Array([p + Vector2(-11, 9), p, p + Vector2(11, 9)]), Color(PINK, fade * sin(rise * PI)), 5, true)


# El receptor NMDA: dos mitades de hexágono, una por llave.
static func _gate(on: CanvasItem, at: Vector2, open: float, left: float, right: float) -> void:
	on.draw_circle(at, 30, Color(DARK, 0.9 * maxf(left, right)))
	for s in [-1, 1]:
		var half := PackedVector2Array()
		for i in 4:
			half.append(at + Vector2(s * 11 * open, 0) + Vector2.UP.rotated(s * i * PI / 3) * 24)
		on.draw_polyline(half, Color(ORANGE, left) if s < 0 else Color(GOLD, right), 5, true)


# Serpiente + Harmalina: dos lianas se cierran y el engranaje de MAO se atasca.
static func _jam(on: CanvasItem, a: Vector2, tower: Vector2, helper: Vector2, t: float, fade: float) -> void:
	var grip := smoothstep(0.0, 0.45, t)
	for pair in [[a, 1.0], [helper, -1.0]]:
		var vine := PackedVector2Array()
		for i in maxi(2, int(40 * grip)):
			var s := i / 39.0
			var start: Vector2 = pair[0]
			var angle: float = (start - tower).angle() + pair[1] * maxf(0, s - 0.45) * 7.0
			var reach := lerpf(start.distance_to(tower), 66, smoothstep(0.0, 0.5, s)) + sin(s * 22) * 8
			vine.append(tower + Vector2.RIGHT.rotated(angle) * reach)
		on.draw_polyline(vine, Color(GREEN.darkened(0.35), fade), 11, true)
		on.draw_polyline(vine, Color(GREEN if pair[1] > 0 else TEAL, fade), 5, true)
		for i in range(4, vine.size() - 1, 6):   # hojas
			var out := vine[i].direction_to(vine[i + 1]).orthogonal() * (12 if i % 4 else -12)
			on.draw_circle(vine[i] + out, 6, Color(GREEN if pair[1] > 0 else TEAL, fade))
	var gear := tower + Vector2(0, -96)
	var spin := minf(t, 0.45) * 9 + (sin(t * 70) * 0.07 if t > 0.45 else 0.0)   # gira, se traba y tiembla
	var tint := GOLD.lerp(Color("8a8299"), smoothstep(0.45, 0.6, t))
	on.draw_circle(gear, 33, Color(DARK, fade * 0.92))
	for i in 8:
		var tooth := Vector2.RIGHT.rotated(i * TAU / 8 + spin)
		on.draw_line(gear + tooth * 14, gear + tooth * 27, Color(tint, fade), 9, true)
	on.draw_arc(gear, 15, 0, TAU, 30, Color(tint, fade), 7, true)
	if t > 0.45:
		var bar := smoothstep(0.45, 0.55, t)
		on.draw_line(gear + Vector2(-26, 26) * bar, gear + Vector2(26, -26) * bar, Color(GREEN, fade), 8, true)


# Glutamato + GABA: el último salto cambia de naranja a turquesa y llega como freno.
static func _convert(on: CanvasItem, a: Vector2, b: Vector2, c: Vector2, t: float, fade: float) -> void:
	_zigzag(on, a, a.lerp(b, smoothstep(0.0, 0.15, t)), ORANGE, t, fade * (1 - smoothstep(0.45, 0.6, t)))
	if t < 0.17:
		return
	var go := smoothstep(0.15, 0.55, t)
	var wave := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 31:
		var s := go * i / 30.0
		var calm := smoothstep(0.25, 0.75, s)
		var jag := (1.0 if i % 2 else -1.0) * 13
		wave.append(b.lerp(c, s) + Vector2(0, lerpf(jag, sin(s * TAU * 1.5) * 13, calm)))   # de zigzag a onda
		colors.append(Color(ORANGE.lerp(TEAL, calm), fade))
	on.draw_polyline_colors(wave, colors, 6, true)
	if t > 0.5:
		_brake(on, c + HEAD, (t - 0.5) / 0.5, fade, TEAL)


# Adenosina × Miss Dopamina: cae arena y se apaga la chispa de cada una.
static func _dim(on: CanvasItem, a: Vector2, squad: Array, t: float, fade: float) -> void:
	_ring(on, a + Vector2(0, 38), 235 * smoothstep(0.0, 0.4, t), VIOLET, fade * 0.7)
	for i in squad.size():
		var p: Vector2 = squad[i] + HEAD
		var k := clampf((t - 0.15 - i * 0.09) / 0.4, 0, 1)
		on.draw_circle(p, 23, Color(DARK, fade * 0.9))
		var flame := 1 - 0.72 * k
		var tint := GOLD.lerp(VIOLET, k)
		for j in 6:   # la chispa de dopamina encoge
			var ray := Vector2.UP.rotated(j * TAU / 6)
			on.draw_line(p + ray * 4, p + ray * 19 * flame, Color(tint, fade), 5, true)
		on.draw_circle(p, 7 * flame + 1, Color(tint.lightened(0.4), fade))
		for j in 7:   # granos
			var s := fmod(t * 2.2 + j * 0.143, 1.0)
			on.draw_circle(p + Vector2(sin(j * 2.4) * 15, -36 + 62 * s), 3, Color(VIOLET, fade * (1 - s) * (1 - k * 0.5)))


static func _brake(on: CanvasItem, p: Vector2, t: float, fade: float, tint: Color) -> void:
	on.draw_circle(p, 27, Color(DARK, fade * 0.92))
	on.draw_arc(p, 23, 0, TAU, 40, Color(tint, fade), 4, true)
	for side in [-1, 1]:
		var x: float = side * (7 + 8 * (1 - smoothstep(0, 0.4, t)))
		on.draw_line(p + Vector2(x, -11), p + Vector2(x, 11), Color(tint, fade), 6, true)


static func _ring(on: CanvasItem, at: Vector2, r: float, tint: Color, alpha: float) -> void:
	on.draw_set_transform(at, 0, Vector2(1, 0.55))
	on.draw_circle(Vector2.ZERO, r, Color(tint, alpha * 0.18))
	on.draw_arc(Vector2.ZERO, r, 0, TAU, 56, Color(tint, alpha), 4, true)
	on.draw_set_transform(Vector2.ZERO)


static func _z(on: CanvasItem, p: Vector2, s: float, tint: Color) -> void:
	on.draw_polyline(PackedVector2Array([p + Vector2(-s, -s), p + Vector2(s, -s), p + Vector2(-s, s), p + Vector2(s, s)]), tint, 4, true)


static func _zigzag(on: CanvasItem, a: Vector2, b: Vector2, tint: Color, t: float, alpha: float) -> void:
	var path := PackedVector2Array()
	for i in 9:
		path.append(a.lerp(b, i / 8.0) + a.direction_to(b).orthogonal() * sin(i * 4.1 + t * 30) * (0 if i in [0, 8] else 11))
	for w in [16, 6, 2]:
		on.draw_polyline(path, Color(Color.WHITE if w == 2 else tint, alpha * (0.3 if w == 16 else 1.0)), w, true)
