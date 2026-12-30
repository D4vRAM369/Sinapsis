# Recorrido por las siete sinergias. La primera la hace el jugador; las demás se ven, de fácil a difícil.
# `win` es también el aviso que sale la primera vez que ocurre en cada partida (main.gd, meet).
extends "res://synergy_page.gd"

const STEPS := [
	{"fx": "wake_clock", "lesson": Lesson.CAFFEINE, "card": CAFFEINE, "ally": false, "title": "El reloj dorado",
		"do": "Adenosina frena a tu Miss Dopamina. Toca la carta de Cafeína y luego el círculo.",
		"win": "Cafeína quita el freno de Adenosina: tu carta vuelve a correr."},
	{"fx": "gaba_brake", "lesson": Lesson.GABA, "card": DIAZEPINO, "ally": true, "title": "El doble freno",
		"do": "Haz que GABA golpee a un rival que esté cerca de tu Diazepino.",
		"win": "El rival anda y golpea a menos de la mitad de su ritmo durante 3 s."},
	{"fx": "nmda", "lesson": Lesson.NMDA, "card": GLU, "ally": true, "title": "Las dos llaves",
		"do": "Golpea al mismo rival con Glutamato y con D-Serina o Glicina, en menos de 2 s.",
		"win": "Con las dos llaves, un rayo violeta salta a otro rival cercano."},
	{"fx": "gas", "lesson": Lesson.MORE, "card": 46, "ally": true, "title": "El gas mensajero",
		"do": "Golpea a un rival con las dos llaves mientras Óxido Nítrico siga vivo, esté donde esté.",
		"win": "Tus cartas cerca de ese rival andan y golpean más deprisa durante 3 s."},
	{"fx": "captacion", "lesson": Lesson.MORE, "card": 52, "ally": false, "title": "El rayo recogido",
		"do": "Pon a Astrocito delante cuando el rival use Glutamato.",
		"win": "El rayo de Glutamato no salta a otra carta y le da vida a Astrocito."},
	{"fx": "desalojo", "lesson": Lesson.MORE, "card": 21, "ally": false, "title": "La cerradura ocupada",
		"do": "Junta tus cartas a Naloxono antes de enfrentarte a Roxy.",
		"win": "Roxy no aturde a quien ha estado junto a Naloxono en los últimos 2 s."},
	{"fx": "recuerdo", "lesson": Lesson.MORE, "card": 31, "ally": true, "title": "El recuerdo que dura",
		"do": "Mantén viva a Neurotrofina mientras Mnemósine pelea.",
		"win": "Al caer Mnemósine, deja dos ecos: uno nace con un 50 % más de vida que el otro."},
]
const ZONE := Vector2(328, 290)      # dónde hay que soltar a Cafeína
const RIVAL := Vector2(444, 118)
const START_Y := 172.0

var step := 0
var picked := false
var placed_at := -1.0                # segundo en que se soltó; -1 = todavía no
var kind: Label
var hand: HBoxContainer
var card: Button
var drop: Button
var texts: VBoxContainer
var win: Label
var why: Label
var next: Button
var skip: Button


func _ready() -> void:
	theme = Theme.new()   # Lexend es solo del onboarding; el resto conserva su letra
	theme.default_font = preload("res://fonts/Lexend.ttf")
	var layout := build_page("‹ Atrás", "SINERGIAS")
	layout.add_theme_constant_override("separation", 11)
	back.pressed.connect(func():
		if step == 0:
			closed.emit()
		else:
			_show_step(step - 1))
	title = _center(layout, "", 36, TEXT)
	kind = _center(layout, "", 24, GOLD)
	prompt = _center(layout, "", 27, SOFT)
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_build_field(layout)
	drop = Button.new()
	drop.name = "TourDrop"
	drop.accessibility_name = "Círculo junto a Miss Dopamina"
	drop.size = Vector2(170, 130)
	drop.position = ZONE - drop.size / 2
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		drop.add_theme_stylebox_override(state, StyleBoxEmpty.new())   # el círculo lo pinta _draw_first
	drop.pressed.connect(_drop)
	field.add_child(drop)
	hand = HBoxContainer.new()
	hand.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(hand)
	card = _card_button(Cards.LIST[CAFFEINE], 210, tr(Cards.LIST[CAFFEINE].name))
	card.name = "TourCard"
	card.custom_minimum_size.x = 190
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.pressed.connect(func():
		picked = true
		_pick_frame(card, true)
		drop.grab_focus())
	hand.add_child(card)
	texts = VBoxContainer.new()
	texts.add_theme_constant_override("separation", 11)
	layout.add_child(texts)
	win = _label("", 27)
	_section(texts, "Qué ganas").add_child(win)
	why = _label("", 24, SOFT)
	_section(texts, "En el cerebro").add_child(why)
	_spacer(layout)
	var bar := HBoxContainer.new()   # juntos: en 720×1280 no caben uno sobre otro
	bar.add_theme_constant_override("separation", 14)
	layout.add_child(bar)
	skip = _pill("Saltar", 26)
	skip.name = "TourSkip"
	skip.pressed.connect(func(): closed.emit())
	next = _pill("Siguiente", 32, true)
	next.name = "TourNext"
	next.pressed.connect(func():
		if step == STEPS.size() - 1:
			closed.emit()
		else:
			_show_step(step + 1))
	for button in [skip, next]:
		button.custom_minimum_size = Vector2(200, 84)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(button)
	next.size_flags_stretch_ratio = 2
	_show_step(0)


func _show_step(index: int) -> void:
	step = index
	var data: Dictionary = STEPS[step]
	lesson = data.lesson
	picked = false
	placed_at = -1.0
	prompt.custom_minimum_size.y = 0
	elapsed = 0.0
	mark.reset()
	mark.visible = lesson == Lesson.NMDA
	sketch.visible = lesson == Lesson.MORE
	field.custom_minimum_size.y = 440 if sketch.visible else 370
	if sketch.visible:
		ideas = Ideas.pick(true)
		idea = ideas.find_custom(func(i): return i.kind == data.fx)
	title.text = data.title
	kind.text = tr("%d de %d") % [step + 1, STEPS.size()] + " · " + tr("En equipo" if data.ally else "Contra el rival")
	prompt.text = data.do
	win.text = data.win
	var fact: String = ideas[idea].fact if sketch.visible else Cards.LIST[{Lesson.CAFFEINE: CAFFEINE, Lesson.GABA: DIAZEPINO, Lesson.NMDA: SER}[lesson]].fact
	why.text = fact
	_pick_frame(card, false)
	next.text = "Entendido" if step == STEPS.size() - 1 else "Siguiente"
	skip.visible = step < STEPS.size() - 1
	_refresh()


# En la primera, la explicación y «Siguiente» esperan a que el jugador lo haga.
func _refresh() -> void:
	var waiting := step == 0 and placed_at < 0
	if waiting:
		prompt.text = tr("Dos cartas pueden ayudarse o frenarse: eso es una sinergia.") + "\n" + tr(STEPS[0].do)
	hand.visible = waiting
	drop.visible = waiting
	texts.visible = not waiting
	next.visible = not waiting
	(card if waiting else next).grab_focus()


func _drop() -> void:
	if not picked:
		prompt.text = "Primero toca la carta de Cafeína, aquí debajo."
		return
	placed_at = elapsed
	prompt.custom_minimum_size.y = prompt.size.y   # que el campo no salte bajo el dedo
	prompt.text = "Hecho. Mira cómo cambia su paso."
	_refresh()


func _process(delta: float) -> void:
	if step > 0:
		super(delta)
		return
	elapsed += delta
	field.queue_redraw()


func _draw_field() -> void:
	if step > 0:
		super()
		return
	field.draw_style_box(_surface(SURFACE, 24), Rect2(Vector2.ZERO, field.size))
	var since := elapsed - placed_at if placed_at >= 0 else -1.0
	field.draw_circle(RIVAL, 150, Color(FRAME, 0.2))
	field.draw_arc(RIVAL, 150, 0, TAU, 64, FRAME, 3, true)
	_ring(RIVAL, 1)
	_portrait(ADENOSINE, RIVAL)
	field.draw_string(get_theme_default_font(), RIVAL + Vector2(-40, 80), tr(Cards.LIST[ADENOSINE].name), HORIZONTAL_ALIGNMENT_CENTER, 200, 24, TEXT)
	# Antes avanza a pasos cortos y lentos; después sale corriendo.
	var her := Vector2(328, START_Y - 6 * sin(elapsed * 1.3))
	if since >= 0:
		her.y = lerpf(START_Y, 66, smoothstep(0.7, 1.5, since)) + 5 * sin(elapsed * 9)
		field.draw_circle(ZONE, 130, Color(GOLD, 0.09))
		field.draw_arc(ZONE, 130, 0, TAU, 64, Color(GOLD, 0.65), 3, true)
		_ring(ZONE, 0)
		_portrait(CAFFEINE, ZONE)
	else:
		var glow := Color(GOLD, 0.55 + 0.45 * sin(elapsed * 5) if picked else 0.55)
		field.draw_circle(ZONE, 62, Color(GOLD, 0.12))
		for i in 16:
			field.draw_arc(ZONE, 62, i * TAU / 16, (i + 0.6) * TAU / 16, 6, glow, 4, true)
	_ring(her, 0)
	_portrait(0, her)
	if since >= 0 and since < SynergyFx.DURATION * 2:
		SynergyFx.draw(field, "wake_clock", her + Vector2(70, -10), since / (SynergyFx.DURATION * 2))
