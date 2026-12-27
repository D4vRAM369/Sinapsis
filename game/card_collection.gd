extends "res://neon_page.gd"

signal closed

const Cards = preload("res://cards.gd")
const Receptor = preload("res://receptor.gd")
const ENTRY_HEIGHT := 336         # retrato, nombre, función en dos líneas y nivel

var progress: RefCounted   # progress.gd: monedas y niveles
var deck: Array = []   # el mismo array que main.gd: aquí se edita, allí se guarda y se baraja
var selected_index := -1
var list_scroll := 0       # por dónde iba la lista al abrir una ficha
var pending_scroll := 0    # posición por recuperar en cuanto la lista vuelva a tener altura
var entries: GridContainer
var caption: Label
var all: Button            # atajo al mazo completo
var glow: GradientTexture2D
var scroll: ScrollContainer
var body: VBoxContainer
var sound: Node            # banco de sonido de la partida; lo pone main.gd


func _ready() -> void:
	var layout := build_page("", "COLECCIÓN")
	back.pressed.connect(func():
		if selected_index >= 0:
			show_collection()
		else:
			hide()
			closed.emit())
	purse.name = "CollectionCoins"
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 12)
	layout.add_child(tools)
	caption = _label("", 24, MUTED)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tools.add_child(caption)
	all = _pill("", 24)
	all.name = "DeckAll"
	all.custom_minimum_size = Vector2(290, 72)
	all.pressed.connect(func():
		deck.assign(progress.available())
		show_collection())
	tools.add_child(all)
	glow = _halo()
	scroll = _scroll()
	layout.add_child(scroll)
	# La lista recién creada mide cero: se coloca cuando la barra conoce su altura, antes de dibujar.
	scroll.get_v_scroll_bar().changed.connect(func():
		if pending_scroll > 0:
			scroll.scroll_vertical = pending_scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_theme_constant_override("separation", 20)
	scroll.add_child(body)
	hide()


func show_collection() -> void:
	if OS.has_feature("android"):
		set_safe_top(DisplayServer.get_display_safe_area().position.y)
	_clear_body()
	if selected_index >= 0 and list_scroll > 0:
		pending_scroll = list_scroll
		get_tree().process_frame.connect(func(): pending_scroll = 0, CONNECT_ONE_SHOT)
	selected_index = -1
	back.text = "‹ Inicio"
	heading.text = "COLECCIÓN"
	var missing: int = maxi(Cards.DECK_SIZE - deck.size(), 0)
	back.disabled = missing != 0   # no se vuelve al inicio con el mazo incompleto
	purse.text = tr("%d monedas") % progress.coins
	caption.text = tr("Mazo · %d cartas") % deck.size()
	if missing != 0:
		caption.text += "\n" + tr("Mínimo %d: añade %d") % [Cards.DECK_SIZE, missing]
	all.text = tr("Usar las %d cartas") % progress.available().size()
	all.visible = deck.size() < progress.available().size()
	entries = GridContainer.new()
	entries.columns = 2
	entries.mouse_filter = Control.MOUSE_FILTER_PASS
	entries.add_theme_constant_override("h_separation", 16)
	entries.add_theme_constant_override("v_separation", 16)
	body.add_child(entries)
	for i in Cards.LIST.size():
		entries.add_child(_entry(i))
	show()
	back.grab_focus()


# Una carta de la galería (C1). Todo el botón es la zona táctil; lo de dentro solo se mira.
func _entry(index: int) -> Button:
	var card: Dictionary = Cards.LIST[index]
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(300, ENTRY_HEIGHT)
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.tooltip_text = tr("Ver ficha de %s") % tr(card.name)
	button.accessibility_name = tr("%s, coste %d, nivel %d") % [tr(card.name), card.cost, progress.levels[index]] + (tr(", en el mazo") if index in deck else "")
	_frame(button, Color("1d1036"), 24)
	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 5)
	button.add_child(content)
	var stage := CenterContainer.new()   # se dibuja antes que su hijo: el halo queda detrás del personaje
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.draw.connect(func():
		stage.draw_texture_rect(glow, Rect2(stage.size / 2 - Vector2(130, 90), Vector2(260, 180)), false))
	content.add_child(stage)
	var portrait := _portrait(card, 156)
	portrait.name = "EntryPortrait"
	portrait.custom_minimum_size.x = 148   # deja libres las esquinas del coste y de las siglas
	stage.add_child(portrait)
	var title := _entry_label(content, "EntryName", card.name, 27, TEXT)
	title.size_flags_vertical = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_entry_label(content, "EntryRole", card.role, 22, Color("d4c6ee"))
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_constant_override("separation", 14)
	content.add_child(footer)
	var locked: bool = not progress.is_unlocked(index)
	_entry_label(footer, "EntryLevel", locked_text(index) if locked else tr("Niv. %d") % progress.levels[index], 22, GOLD if locked else Color("c1b4db"), false)
	if locked:   # por ganar: silueta y victorias que faltan
		portrait.self_modulate = Color(0.05, 0.02, 0.1, 0.85)
		button.accessibility_name = tr(card.name) + ". " + locked_text(index)
	var mark := _entry_label(footer, "DeckMark", "Mazo", 22, ACCENT, false)
	mark.visible = index in deck
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT   # centrado, Godot no cuenta el hueco de la marca
	# La fuente del juego no trae «✓» y en Web no hay fuentes del sistema: la marca se dibuja.
	var room := StyleBoxEmpty.new()
	room.content_margin_left = 30
	mark.add_theme_stylebox_override("normal", room)
	mark.draw.connect(func():
		var y := mark.size.y / 2
		mark.draw_polyline(PackedVector2Array([Vector2(2, y), Vector2(8, y + 7), Vector2(19, y - 7)]), ACCENT, 4.0, true))
	_cost_disc(button, "EntryCost", card.cost, 44)
	if card.family != "":
		var badge := _entry_label(button, "FamilyBadge", Receptor.FAMILY_LABELS[card.family], 24, Receptor.FAMILY_COLORS[card.family], false)
		badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN   # las siglas crecen hacia dentro
	button.pressed.connect(show_card.bind(index))
	return button


func locked_text(index: int) -> String:
	var left: int = progress.wins_left(index)
	return tr("Falta 1 victoria") if left == 1 else tr("Faltan %d victorias") % left


func _entry_label(parent: Control, id: String, text: String, font_size: int, color: Color, wrap := true) -> Label:
	var label := _label(text, font_size, color)
	label.name = id
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
	parent.add_child(label)
	return label


func show_card(index: int) -> void:
	if selected_index < 0:
		list_scroll = scroll.scroll_vertical
	pending_scroll = 0
	_clear_body()
	selected_index = index
	var level: int = progress.levels[index]
	var card: Dictionary = progress.scaled(Cards.LIST[index], level)   # las cifras de la ficha son las del combate
	back.text = "‹ Colección"
	back.disabled = false
	heading.text = "FICHA"
	purse.text = tr("%d monedas") % progress.coins
	caption.text = "%02d / %02d · %s" % [index + 1, Cards.LIST.size(), tr(card.role)]
	all.hide()
	var hero := PanelContainer.new()   # la carta en grande: mismo marco, halo y esquinas que en la galería
	hero.name = "CardHero"
	hero.mouse_filter = Control.MOUSE_FILTER_PASS
	hero.add_theme_stylebox_override("panel", _surface(Color("1d1036"), 24, 16))
	body.add_child(hero)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	hero.add_child(column)
	var stage := Control.new()
	stage.custom_minimum_size.y = 236
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.draw.connect(func():
		stage.draw_texture_rect(glow, Rect2(stage.size / 2 - Vector2(250, 126), Vector2(500, 252)), false))
	column.add_child(stage)
	var portrait := _portrait(card, 236)
	portrait.name = "CardPortrait"
	stage.add_child(portrait)
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bounce(portrait)
	if sound and card.has("sprite"):   # ficha viva: la carta se presenta con su voz
		sound.play_event("voice", card.sprite.resource_path.get_file().get_basename())
	_cost_disc(stage, "CardCost", card.cost, 60)
	_entry_label(column, "CardName", card.name, 42, TEXT)
	var family_text := "No activa receptores · Especialista contra enzimas"
	if card.family != "":
		family_text = tr("Receptor de %s · %s") % [tr(card.family), Receptor.FAMILY_LABELS[card.family]]
	_entry_label(column, "CardFamily", family_text, 24, Receptor.FAMILY_COLORS.get(card.family, MUTED))
	_entry_label(column, "CardLevel", tr("Nivel %d de %d") % [level, progress.MAX_LEVEL] + (tr(" · +%d %% de vida y daño") % roundi(progress.LEVEL_BONUS * (level - 1) * 100) if level > 1 else ""), 24, Color("d4c6ee"))
	if progress.is_unlocked(index):
		_card_actions(index, level)
	else:
		var goal := _label(locked_text(index), 30, GOLD)
		goal.name = "CardLocked"
		goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(goal)
	var description := _label(card.description, 28)
	description.name = "CardDescription"
	body.add_child(description)
	var science := PanelContainer.new()
	science.mouse_filter = Control.MOUSE_FILTER_PASS
	science.add_theme_stylebox_override("panel", _surface(Color("1d1036"), 18, 16))
	body.add_child(science)
	var fact := _label(tr("Ciencia: %s") % tr(card.fact), 24, Color("d4c6ee"))
	fact.name = "CardFact"
	science.add_child(fact)
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 12)
	stats.add_theme_constant_override("v_separation", 12)
	body.add_child(stats)
	var fields := {"hp": "VIDA / UNIDAD", "damage": "DAÑO / GOLPE", "cost": "COSTE DE ELIXIR", "count": "UNIDADES", "hit": "RECARGA", "load": "PREPARACIÓN", "range": "ALCANCE", "speed": "VELOCIDAD"}
	for key in fields:
		var tile := PanelContainer.new()
		tile.mouse_filter = Control.MOUSE_FILTER_PASS   # deja pasar el arrastre a la lista
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", _surface(Color("1d1036"), 18, 16))
		stats.add_child(tile)
		var cell := VBoxContainer.new()
		tile.add_child(cell)
		cell.add_child(_label(fields[key], 20, MUTED))
		var value := String.num(card[key], 2).trim_suffix(".0")   # sin «.0»: 800 y no 800.0
		if key in ["hit", "load"]:
			value += " s"
		var number := _label(value, 32)
		number.name = "Stat_" + key
		cell.add_child(number)
	body.add_child(_label("HABILIDADES", 26, ACCENT))
	var abilities := _label(ability_text(card), 27)
	abilities.name = "CardAbilities"
	body.add_child(abilities)
	body.add_child(_label("Valores por unidad. Cada ataque necesita preparación además de la recarga. Alcance y velocidad usan las unidades del campo.", 22, MUTED))
	show()
	back.grab_focus()


# Mejorar y poner o quitar del mazo: solo en las cartas que ya son del jugador.
func _card_actions(index: int, level: int) -> void:
	var price: int = progress.cost(index)
	var upgrade := _pill("", 28, price >= 0 and progress.coins >= price)
	upgrade.name = "LevelUp"
	upgrade.custom_minimum_size.y = 88
	if price < 0:
		upgrade.text = "Nivel máximo"
		upgrade.disabled = true
	elif progress.coins < price:
		upgrade.text = tr("Nivel %d: %d monedas · Te faltan %d") % [level + 1, price, price - progress.coins]
		upgrade.disabled = true
	else:
		upgrade.text = tr("Mejorar a nivel %d · %d monedas") % [level + 1, price]
	upgrade.pressed.connect(func():
		progress.upgrade(index)
		show_card(index))
	body.add_child(upgrade)
	var toggle := _pill("Quitar del mazo" if index in deck else "Añadir al mazo", 28)
	toggle.name = "DeckToggle"
	toggle.custom_minimum_size.y = 80
	toggle.pressed.connect(func():
		if index in deck:
			deck.erase(index)
		else:
			deck.append(index)
		show_card(index))
	body.add_child(toggle)


# Rebote de entrada: se aplasta desde los pies, se estira y vuelve a su forma.
func _bounce(portrait: Control) -> void:
	portrait.resized.connect(func(): portrait.pivot_offset = Vector2(portrait.size.x / 2, portrait.size.y))
	portrait.scale = Vector2(1.3, 0.6)
	var tween := portrait.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(portrait, "scale", Vector2(0.88, 1.15), 0.12)
	tween.tween_property(portrait, "scale", Vector2(1.05, 0.95), 0.1)
	tween.tween_property(portrait, "scale", Vector2.ONE, 0.12)


func _clear_body() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0


func _portrait(card: Dictionary, height: float) -> Control:
	if card.has("sprite"):
		var portrait := TextureRect.new()
		portrait.texture = card.sprite
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size.y = height
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return portrait
	# ponytail: emblema provisional mientras la carta no tiene sprite propio
	var badge := Control.new()
	badge.custom_minimum_size.y = height
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col: Color = card.color
	var letter: String = card.letter
	badge.draw.connect(func():
		var center := badge.size / 2.0
		var r := height * 0.34
		badge.draw_circle(center, r * 1.18, Color(col, 0.22))
		badge.draw_circle(center, r, col)
		badge.draw_arc(center, r, 0, TAU, 36, Color.WHITE, 3.0)
		var fsz := int(r * 0.85)
		badge.draw_string(ThemeDB.fallback_font, Vector2(center.x - r, center.y + fsz * 0.34), letter, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fsz, INK))
	return badge


func ability_text(card: Dictionary) -> String:
	var lines: Array[String] = []
	if card.count > 1:
		lines.append(tr("Invoca %d unidades que se mueven y atacan por separado.") % card.count)
	if card.has("heal"):
		lines.append(tr("Al atacar, cura %s de vida a aliados en un radio de %s.") % [card.heal.amount, card.heal.radius])
	if card.has("chain"):
		lines.append(tr("Su rayo alcanza hasta %d objetivos en total.") % card.chain)
	if card.has("splash"):
		lines.append(tr("Golpe en área con radio de %s.") % card.splash)
	if card.get("buildings_only", false):
		lines.append(tr("Busca defensas y compuertas como objetivo; su golpe en área también puede alcanzar unidades cercanas.") if card.has("splash") else tr("Busca defensas y compuertas como objetivo e ignora a las unidades."))
	if card.has("buff"):
		var effects := {"slow": "Ralentiza al objetivo", "stun": "Aturde al objetivo", "confuse": "Hace que el objetivo ataque a sus aliados"}
		lines.append(tr("%s durante %s s.") % [tr(effects[card.buff.type]), card.buff.time])
	if card.has("death_spawn"):
		var mini: Dictionary = Cards.MINIS[card.death_spawn.card]
		lines.append(tr("Al morir en combate, libera %d %s.") % [card.death_spawn.count, tr(mini.name)])
	if card.has("vs_enzyme"):
		lines.append(tr("Inflige %s de daño base contra enzimas (%s× su golpe normal).") % [card.damage * card.vs_enzyme, card.vs_enzyme])
	if card.has("aura"):
		var aura: Dictionary = card.aura
		match aura.kind:
			"slow": lines.append(tr("Ralentiza el movimiento y el ataque de enemigos en un radio de %s.") % aura.radius)
			"shield": lines.append(tr("Reduce el daño que reciben los aliados en un radio de %s, incluida ella misma.") % aura.radius)
			"haste": lines.append(tr("Los aliados en un radio de %s se mueven un 35 %% más rápido y dejan de estar ralentizados.") % aura.radius)
			"command": lines.append(tr("Los aliados en un radio de %s golpean un 40 %% más rápido.") % aura.radius)
			"cleanse": lines.append(tr("Libra a los aliados en un radio de %s, incluido él mismo, de aturdimiento, confusión y ralentización.") % aura.radius)
			"bond": lines.append(tr("Vincula aliados en un radio de %s: regenera %s de vida/s y absorbe la mitad del daño que reciben.") % [aura.radius, aura.regen])
	if card.has("charge"):
		lines.append(tr("Tras recorrer %s, corre a %s× su velocidad y duplica el primer golpe de la carga.") % [card.charge.dist, card.charge.mult])
	if card.has("thorns"):
		var thorn_verbs := {"stun": "Aturde", "slow": "Ralentiza", "confuse": "Confunde"}
		lines.append(tr("%s durante %s s a quien le ataque cuerpo a cuerpo.") % [tr(thorn_verbs[card.thorns.type]), card.thorns.time])
	if card.has("rage"):
		lines.append(tr("Al perder vida, acelera hasta %s× la recarga y la preparación de sus golpes.") % card.rage.max)
	if card.has("decay"):
		lines.append(tr("Pierde %s de vida por segundo ella sola: dura como mucho %d s en el campo.") % [card.decay, roundi(card.hp / card.decay)])
	if card.get("infiltrate", false):
		lines.append(tr("Al invocarla aparece delante de la compuerta rival, no donde tocas."))
	if card.has("gas"):
		lines.append(tr("Aparece como un gas: durante %s s nadie puede apuntarle, y ella sí ataca.") % card.gas)
	if card.has("condense"):
		lines.append(tr("Mientras es gas no activa receptores."))
	if card.has("invisible"):
		lines.append(tr("Se oculta tras %s s sin atacar. Al acercarse a %s del objetivo, salta hasta él y rompe el sigilo al golpear.") % [card.invisible.after, card.invisible.blink])
	# «3.0 s» se lee «3 s»; \b protege decimales de verdad como 1.05
	return RegEx.create_from_string("\\.0\\b").sub("• " + "\n\n• ".join(lines), "", true)
