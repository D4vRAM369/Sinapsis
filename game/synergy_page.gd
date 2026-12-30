# Lecciones de sinergias. synergy_tour.gd las recorre en orden con los mismos dibujos.
extends "res://neon_page.gd"

signal closed

# La ficha de Glicina cuenta que frena; aquí hace falta su otro papel, la llave del NMDA.
const GLYCINE_KEY := "El receptor NMDA es como una puerta con dos cerraduras. El glutamato abre una. La otra admite glicina o D-serina: basta una de las dos."
const Cards = preload("res://cards.gd")
const Nmda = preload("res://nmda_fx.gd")
const SynergyFx = preload("res://synergy_fx.gd")
const Ideas = preload("res://idea_fx.gd")
const Unit = preload("res://unit.gd")
const MAO_ART := preload("res://assets/defensas/mao_base.png")
enum Lesson { NMDA, CAFFEINE, GABA, MORE, IDEAS }
const GABA := 2
const CAFFEINE := 18
const DIAZEPINO := 22
const ADENOSINE := 47
const GLU := 3
const SER := 35
const GLY := 25
const TARGET := Vector2(328, 140)
const FIRST_HIT := 0.55
const SECOND_HIT := 1.8
const CYCLE := 3.65

var lesson := Lesson.NMDA
var tabs: Array[Button] = []
var title: Label
var prompt: Label
var choices: VBoxContainer
var rule: Label
var science: Label
var partner := SER
var elapsed := 0.0
var mark := Nmda.new()
var field := Control.new()
var options: Array[Button] = []
var idea := 0                # cuál de `ideas` se ve
var ideas := []              # las que ya se juegan (MORE) o las propuestas (IDEAS)
var idea_nav: HBoxContainer
var sketch := Node2D.new()   # las ideas usan coordenadas de arena; aquí se encogen al recuadro


func _ready() -> void:
	var layout := build_page("‹ Salir", "SINERGIAS")
	back.pressed.connect(func(): closed.emit())
	layout.add_theme_constant_override("separation", 9)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	layout.add_child(bar)
	# ponytail: Lesson.IDEAS sigue hecha, sin pestaña, hasta que esas combinaciones se jueguen.
	for caption in ["NMDA", "Cafeína", "GABA", "Nuevas"]:
		var tab := _pill(caption, 25)
		tab.name = "SynergyTab%d" % tabs.size()
		tab.custom_minimum_size.y = 76
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_show_lesson.bind(tabs.size()))
		tabs.append(tab)
		bar.add_child(tab)
	title = _center(layout, "", 34, TEXT)
	prompt = _center(layout, "", 26, SOFT)
	_build_field(layout)
	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", 5)
	layout.add_child(choices)
	_center(choices, "Elige la segunda llave para ver la descarga", 24, ACCENT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	choices.add_child(row)
	for index in [SER, GLY]:
		var card: Dictionary = Cards.LIST[index]
		var option := _card_button(card, 112, tr(card.name))
		option.name = "SynergySerine" if index == SER else "SynergyGlycine"
		option.pressed.connect(_choose.bind(index))
		options.append(option)
		row.add_child(option)
	idea_nav = HBoxContainer.new()
	idea_nav.add_theme_constant_override("separation", 16)
	layout.add_child(idea_nav)
	for step in [-1, 1]:
		var arrow := _pill("‹ Anterior" if step < 0 else "Siguiente ›", 27)
		arrow.name = "IdeaPrevious" if step < 0 else "IdeaNext"
		arrow.custom_minimum_size.y = 76
		arrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		arrow.pressed.connect(func():
			idea = posmod(idea + step, ideas.size())
			_show_lesson(lesson))
		idea_nav.add_child(arrow)
	rule = _label("", 25)
	layout.add_child(rule)
	var panel := PanelContainer.new()
	panel.name = "SynergyScience"
	panel.add_theme_stylebox_override("panel", _surface(SURFACE, 18, 12))
	layout.add_child(panel)
	science = _label("", 24, SOFT)
	panel.add_child(science)
	_show_lesson(Lesson.NMDA)
	_spacer(layout)
	var close := _pill("Entendido", 32, true)
	close.name = "SynergyClose"
	close.custom_minimum_size.y = 80
	close.pressed.connect(func(): closed.emit())
	layout.add_child(close)
	close.grab_focus()


func _build_field(layout: VBoxContainer) -> void:
	field.name = "SynergyDemo"
	field.custom_minimum_size = Vector2(656, 370)
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.draw.connect(_draw_field)
	layout.add_child(field)
	mark.position = TARGET
	mark.third = Vector2(136, -12)
	field.add_child(mark)
	field.clip_contents = true   # un aura de las ideas puede ser mayor que el recuadro
	sketch.scale = Vector2.ONE * 0.82
	sketch.position = Vector2(328 - 360 * 0.82, 8 - 315 * 0.82)
	sketch.draw.connect(_draw_idea)
	sketch.visible = false
	field.add_child(sketch)


func _center(parent: Control, caption: String, font_size: int, tint: Color) -> Label:
	var label := _label(caption, font_size, tint)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _show_lesson(index: int) -> void:
	if index != lesson:
		idea = 0
	lesson = index
	ideas = Ideas.pick(lesson == Lesson.MORE)
	for i in tabs.size():
		_pick_frame(tabs[i], i == lesson)
	choices.visible = lesson == Lesson.NMDA
	mark.visible = choices.visible
	field.custom_minimum_size.y = 440 if lesson >= Lesson.MORE else 370   # sitio para el rótulo
	idea_nav.visible = lesson >= Lesson.MORE
	sketch.visible = idea_nav.visible
	_choose(partner)
	match lesson:
		Lesson.NMDA:
			title.text = "Las dos llaves del NMDA"
			prompt.text = "Glutamato y D-Serina o Glicina deben golpear al mismo rival en 2 s. El orden da igual."
			rule.text = "El rayo violeta salta a un tercer rival cercano con el daño y aturdimiento de Glutamato. No se acumula ni alcanza defensas."
		Lesson.CAFFEINE:
			title.text = "El reloj dorado"
			prompt.text = "Adenosina ralentiza a un aliado. Acerca a Cafeína para que recupere el ritmo."
			rule.text = "El reloj dorado aparece cuando Cafeína quita la lentitud de Adenosina. El aliado vuelve a moverse más deprisa."
			science.text = tr("Ciencia: %s") % tr(Cards.LIST[CAFFEINE].fact)
		Lesson.GABA:
			title.text = "El doble freno"
			prompt.text = "Haz que GABA golpee a un rival dentro del aura de tu Diazepino."
			rule.text = "Las dos barras turquesas indican un freno más fuerte: el rival anda y golpea a menos de la mitad de su ritmo durante 3 s."
			science.text = tr("Ciencia: %s") % tr(Cards.LIST[DIAZEPINO].fact)
		Lesson.MORE, Lesson.IDEAS:
			var data: Dictionary = ideas[idea]
			title.text = Ideas.title(data)
			prompt.text = (tr("Sinergia %d de %d. Ya funciona en las partidas.") if data.has("live") else tr("Idea %d de %d. Todavía no ocurre en las partidas.")) % [idea + 1, ideas.size()]
			rule.text = data.rule
			science.text = tr("Ciencia: %s") % tr(data.fact)


func _choose(index: int) -> void:
	partner = index
	if lesson == Lesson.NMDA:
		science.text = tr("Ciencia: %s") % tr(GLYCINE_KEY if partner == GLY else Cards.LIST[partner].fact)
	for i in options.size():
		_pick_frame(options[i], [SER, GLY][i] == partner)
	elapsed = 0.0
	mark.reset()
	field.queue_redraw()


func _process(delta: float) -> void:
	var before := elapsed
	elapsed += delta
	mark.advance(delta)
	if lesson == Lesson.NMDA and before < FIRST_HIT and elapsed >= FIRST_HIT:
		mark.hit(Cards.LIST[GLU].name)
	if lesson == Lesson.NMDA and before < SECOND_HIT and elapsed >= SECOND_HIT:
		mark.hit(Cards.LIST[partner].name)
	if elapsed >= (Ideas.CYCLE if lesson >= Lesson.MORE else CYCLE):
		elapsed = 0.0
		mark.reset()
	field.queue_redraw()
	sketch.queue_redraw()


func _draw_field() -> void:
	field.draw_style_box(_surface(SURFACE, 24), Rect2(Vector2.ZERO, field.size))
	if lesson >= Lesson.MORE:
		return   # lo pinta _draw_idea
	if lesson != Lesson.NMDA:
		_draw_aura()
		return
	field.draw_dashed_line(Vector2(24, 208), Vector2(632, 208), FRAME, 2, 12)
	field.draw_string(get_theme_default_font(), Vector2(24, 196), tr("Rivales"), HORIZONTAL_ALIGNMENT_LEFT, 120, 21, SOFT)
	field.draw_string(get_theme_default_font(), Vector2(24, 234), tr("Tus cartas"), HORIZONTAL_ALIGNMENT_LEFT, 120, 21, SOFT)
	var second := TARGET + Vector2(-136, -12)
	for rival in [[12, second], [2, TARGET], [5, TARGET + mark.third]]:
		_ring(rival[1], 1)
		_portrait(rival[0], rival[1])
	_bolt(TARGET, second, FIRST_HIT, Nmda.ORANGE)
	for i in 2:
		var index := GLU if i == 0 else partner
		var point := Vector2(194 + i * 268, 274)
		var tint := Nmda.ORANGE if i == 0 else Nmda.GOLD
		_ring(point, 0)
		_portrait(index, point)
		field.draw_string(get_theme_default_font(), point + Vector2(-125, 72), tr(Cards.LIST[index].name), HORIZONTAL_ALIGNMENT_CENTER, 250, 25, tint)
		_bolt(point, TARGET, FIRST_HIT if i == 0 else SECOND_HIT, tint)


# La misma escena muestra dos situaciones. La señal se coloca sobre quien recibe el efecto.
func _draw_aura() -> void:
	var wake := lesson == Lesson.CAFFEINE
	var tint := GOLD if wake else ACCENT
	var trigger := SECOND_HIT
	var approach := smoothstep(FIRST_HIT, trigger, elapsed)
	var target := Vector2(328, 164)
	var left := Vector2(110 + 110 * approach, 222)
	var right := Vector2(441, 222)
	if wake:
		target.y -= 63 * smoothstep(trigger, trigger + 0.9, elapsed)
	var source := left if wake else right
	field.draw_circle(source, 130, Color(tint, 0.09))
	field.draw_arc(source, 130, 0, TAU, 64, Color(tint, 0.65), 3, true)
	if wake:
		field.draw_circle(right, 130, Color(FRAME, 0.18))
		field.draw_arc(right, 130, 0, TAU, 64, FRAME, 3, true)
	_ring(target, 0 if wake else 1)
	_portrait(0 if wake else GLU, target)
	for i in 2:
		var index: int = [CAFFEINE, ADENOSINE][i] if wake else [GABA, DIAZEPINO][i]
		var point := left if i == 0 else right
		_ring(point, 1 if wake and i == 1 else 0)
		_portrait(index, point)
		field.draw_string(get_theme_default_font(), point + Vector2(-105, 78), tr(Cards.LIST[index].name), HORIZONTAL_ALIGNMENT_CENTER, 210, 25, TEXT)
	if not wake:
		field.draw_string(get_theme_default_font(), target + Vector2(-260, -18), tr("Cualquier rival"), HORIZONTAL_ALIGNMENT_RIGHT, 205, 21, SOFT)
		_bolt(left, target, trigger, tint)
	if elapsed >= trigger and elapsed < trigger + SynergyFx.DURATION:
		SynergyFx.draw(field, "wake_clock" if wake else "gaba_brake", target + Vector2.UP * 65, (elapsed - trigger) / SynergyFx.DURATION)


func _draw_idea() -> void:
	var data: Dictionary = ideas[idea]
	var named := []   # un escuadrón se nombra una vez
	for spec in data.units:
		var art: Texture2D = MAO_ART if spec[0] == Ideas.MAO else Cards.LIST[spec[0]].sprite
		var side := art.get_size() * (112.0 / maxf(art.get_width(), art.get_height()))
		sketch.draw_set_transform(spec[1] + Vector2(0, 52), 0, Vector2(1, 0.4))   # aro del bando, como en la arena
		sketch.draw_arc(Vector2.ZERO, 38, 0, TAU, 40, Unit.TEAM[spec[2]], 6, true)
		sketch.draw_set_transform(Vector2.ZERO)
		sketch.draw_texture_rect(art, Rect2(spec[1] - side / 2, side), false)
		if spec[0] not in named:
			named.append(spec[0])
			sketch.draw_set_transform(spec[1] + Vector2(0, 92), 0, Vector2.ONE / sketch.scale)
			sketch.draw_string(get_theme_default_font(), Vector2(-100, 0), tr(Ideas.label(data, spec)), HORIZONTAL_ALIGNMENT_CENTER, 200, 21, SOFT)
			sketch.draw_set_transform(Vector2.ZERO)
	Ideas.play(sketch, data, elapsed)
	var caption := tr(Ideas.step(data, elapsed))
	sketch.draw_set_transform(Vector2(360, 830), 0, Vector2.ONE / sketch.scale)   # letra a tamaño real
	sketch.draw_string(get_theme_default_font(), Vector2(-320, 0), caption, HORIZONTAL_ALIGNMENT_CENTER, 640, 27, GOLD)
	sketch.draw_set_transform(Vector2.ZERO)


func _portrait(index: int, point: Vector2) -> void:
	var texture: Texture2D = Cards.LIST[index].sprite
	var side := texture.get_size() * (96.0 / texture.get_size()[texture.get_size().max_axis_index()])
	field.draw_texture_rect(texture, Rect2(point - side / 2, side), false)


func _bolt(origin: Vector2, dest: Vector2, start: float, tint: Color) -> void:
	var t := (elapsed - start) / 0.4
	if t < 0.0 or t > 1.0:
		return
	var mid := origin.lerp(dest, 0.5)
	var points := PackedVector2Array([origin, mid + Vector2(10, -5), mid + Vector2(-10, 5), dest])
	field.draw_polyline(points, Color(tint, 1.0 - t), 8, true)
	field.draw_polyline(points, Color(Color.WHITE, 1.0 - t), 3, true)


# Aro del bando bajo los pies, como en la arena.
func _ring(at: Vector2, team: int) -> void:
	field.draw_set_transform(at + Vector2(0, 42), 0, Vector2(1, 0.4))
	field.draw_arc(Vector2.ZERO, 34, 0, TAU, 40, Unit.TEAM[team], 5, true)
	field.draw_set_transform(Vector2.ZERO)
