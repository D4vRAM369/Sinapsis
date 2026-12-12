extends PanelContainer

signal closed

const Cards = preload("res://cards.gd")
const INK := Color("120525")
const TEXT := Color("e9e1fa")
const MUTED := Color("b9a8d1")
const ACCENT := Color("00f5d4")
const TOP_MARGIN := 24

var progress: RefCounted   # progress.gd: monedas y niveles
var deck: Array = []   # el mismo array que main.gd: aquí se edita, allí se guarda y se baraja
var selected_index := -1
var entries: GridContainer
var back: Button
var heading: Label
var caption: Label
var scroll: ScrollContainer
var body: VBoxContainer
var sound: Node            # banco de sonido de la partida; lo pone main.gd


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(720, 1280)
	var background := StyleBoxFlat.new()
	background.bg_color = INK
	background.content_margin_left = 32
	background.content_margin_right = 32
	background.content_margin_top = TOP_MARGIN
	background.content_margin_bottom = 24
	add_theme_stylebox_override("panel", background)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	add_child(layout)
	back = Button.new()
	back.custom_minimum_size.y = 80
	back.add_theme_font_size_override("font_size", 26)
	layout.add_child(back)
	back.pressed.connect(func():
		if selected_index >= 0:
			show_collection()
		else:
			hide()
			closed.emit())
	heading = _label("COLECCIÓN", 40, ACCENT)
	layout.add_child(heading)
	caption = _label("", 24, MUTED)
	layout.add_child(caption)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	scroll.add_theme_constant_override("scrollbar_h_separation", 8)
	layout.add_child(scroll)
	var scrollbar := scroll.get_v_scroll_bar()
	var track := StyleBoxFlat.new()
	track.bg_color = Color("302044")
	track.set_corner_radius_all(8)
	# ScrollContainer reserva el ancho mínimo del tema al colocar las cartas.
	track.content_margin_left = 12
	track.content_margin_right = 12
	scrollbar.add_theme_stylebox_override("scroll", track)
	scrollbar.add_theme_stylebox_override("scroll_focus", track)
	var grabber := track.duplicate() as StyleBoxFlat
	grabber.bg_color = ACCENT.darkened(0.25)
	scrollbar.add_theme_stylebox_override("grabber", grabber)
	var active_grabber := grabber.duplicate() as StyleBoxFlat
	active_grabber.bg_color = ACCENT
	scrollbar.add_theme_stylebox_override("grabber_highlight", active_grabber)
	scrollbar.add_theme_stylebox_override("grabber_pressed", active_grabber)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_theme_constant_override("separation", 20)
	scroll.add_child(body)
	hide()


func set_safe_top(pixels: int) -> void:
	var scale_y := get_viewport().get_stretch_transform().get_scale().y
	var panel := get_theme_stylebox("panel") as StyleBoxFlat
	panel.content_margin_top = TOP_MARGIN + ceilf(pixels / scale_y)


func show_collection() -> void:
	if OS.has_feature("android"):
		set_safe_top(DisplayServer.get_display_safe_area().position.y)
	_clear_body()
	selected_index = -1
	back.text = "Volver al inicio"
	heading.text = "COLECCIÓN"
	var missing: int = maxi(Cards.DECK_SIZE - deck.size(), 0)
	back.disabled = missing != 0   # no se vuelve al inicio con el mazo incompleto
	caption.text = "Mazo: %d cartas · " % deck.size() + ("%d monedas · Toca una carta" % progress.coins if missing == 0 else "Mínimo %d: añade %d" % [Cards.DECK_SIZE, missing])
	if deck.size() < Cards.LIST.size():   # atajo al mazo completo
		var all := Button.new()
		all.name = "DeckAll"
		all.mouse_filter = Control.MOUSE_FILTER_PASS
		all.text = "Usar las %d cartas en el mazo" % Cards.LIST.size()
		all.custom_minimum_size.y = 72
		all.add_theme_font_size_override("font_size", 26)
		all.pressed.connect(func():
			deck.assign(range(Cards.LIST.size()))
			show_collection())
		body.add_child(all)
	entries = GridContainer.new()
	entries.columns = 2
	entries.mouse_filter = Control.MOUSE_FILTER_PASS
	entries.add_theme_constant_override("h_separation", 16)
	entries.add_theme_constant_override("v_separation", 16)
	body.add_child(entries)
	for i in Cards.LIST.size():
		var card: Dictionary = Cards.LIST[i]
		var text_color: Color = card.color.lightened(0.4)
		var button := Button.new()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(300, 312)
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.tooltip_text = "Ver ficha de " + card.name
		var normal := _surface(card.color)
		if i in deck:
			normal.border_color = ACCENT
			normal.set_border_width_all(4)
		button.add_theme_stylebox_override("normal", normal)
		var focus := _surface(card.color)
		focus.border_color = card.color
		focus.bg_color = Color("302044")
		button.add_theme_stylebox_override("hover", focus)
		button.add_theme_stylebox_override("focus", focus)
		entries.add_child(button)
		var content := VBoxContainer.new()
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.offset_left = 16
		content.offset_right = -16
		content.offset_top = 16
		content.offset_bottom = -16
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_theme_constant_override("separation", 8)
		button.add_child(content)
		var cost := _label("%d ELIXIR · NIV %d" % [card.cost, progress.levels[i]] + (" · MAZO" if i in deck else ""), 22, ACCENT if i in deck else text_color)
		content.add_child(cost)
		content.add_child(_portrait(card, 124))
		var title := _label(card.name, 28)
		title.custom_minimum_size.y = 66
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(title)
		var role := _label(card.role, 22, MUTED)
		role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(role)
		button.pressed.connect(show_card.bind(i))
	show()
	back.grab_focus()


func show_card(index: int) -> void:
	_clear_body()
	selected_index = index
	var level: int = progress.levels[index]
	var card: Dictionary = progress.scaled(Cards.LIST[index], level)   # las cifras de la ficha son las del combate
	var text_color: Color = card.color.lightened(0.4)
	back.text = "Volver a la colección"
	back.disabled = false
	heading.text = "FICHA DE CARTA"
	caption.text = "%02d / %02d · %s · %d monedas" % [index + 1, Cards.LIST.size(), card.role, progress.coins]
	var portrait := _portrait(card, 200)
	portrait.name = "CardPortrait"
	body.add_child(portrait)
	_bounce(portrait)
	if sound and card.has("sprite"):   # ficha viva (D-027): la carta se presenta con su voz
		sound.play_event("voice", card.sprite.resource_path.get_file().get_basename())
	var title := _label(card.name, 42, text_color)
	title.name = "CardName"
	body.add_child(title)
	var toggle := Button.new()
	toggle.name = "DeckToggle"
	toggle.custom_minimum_size.y = 80
	toggle.add_theme_font_size_override("font_size", 28)
	toggle.text = "Quitar del mazo" if index in deck else "Añadir al mazo"
	toggle.pressed.connect(func():
		if index in deck:
			deck.erase(index)
		else:
			deck.append(index)
		show_card(index))
	body.add_child(toggle)
	var rank := _label("NIVEL %d / %d" % [level, progress.MAX_LEVEL] + (" · +%d %% de vida y daño" % roundi(progress.LEVEL_BONUS * (level - 1) * 100) if level > 1 else ""), 26, text_color)
	rank.name = "CardLevel"
	body.add_child(rank)
	var upgrade := Button.new()
	upgrade.name = "LevelUp"
	upgrade.custom_minimum_size.y = 80
	upgrade.add_theme_font_size_override("font_size", 28)
	var price: int = progress.cost(index)
	if price < 0:
		upgrade.text = "Nivel máximo"
		upgrade.disabled = true
	elif progress.coins < price:
		upgrade.text = "Nivel %d: %d monedas · Te faltan %d" % [level + 1, price, price - progress.coins]
		upgrade.disabled = true
	else:
		upgrade.text = "Mejorar a nivel %d · %d monedas" % [level + 1, price]
	upgrade.pressed.connect(func():
		progress.upgrade(index)
		show_card(index))
	body.add_child(upgrade)
	var description := _label(card.description, 28)
	description.name = "CardDescription"
	body.add_child(description)
	var fact := _label("Ciencia: " + card.fact, 24, MUTED)
	fact.name = "CardFact"
	body.add_child(fact)
	var family_text: String = "Receptor: " + card.family if card.family != "" else "No activa receptores · Especialista contra enzimas"
	var family := _label(family_text, 24, text_color)
	family.name = "CardFamily"
	body.add_child(family)
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 12)
	stats.add_theme_constant_override("v_separation", 12)
	body.add_child(stats)
	var fields := {"hp": "VIDA / UNIDAD", "damage": "DAÑO / GOLPE", "cost": "COSTE DE ELIXIR", "count": "UNIDADES", "hit": "RECARGA", "load": "PREPARACIÓN", "range": "ALCANCE", "speed": "VELOCIDAD"}
	for key in fields:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", _surface(card.color))
		stats.add_child(tile)
		var column := VBoxContainer.new()
		tile.add_child(column)
		column.add_child(_label(fields[key], 20, MUTED))
		var value := str(card[key])
		if key in ["hit", "load"]:
			value += " s"
		var number := _label(value, 32)
		number.name = "Stat_" + key
		column.add_child(number)
	body.add_child(_label("HABILIDADES", 26, text_color))
	var abilities := _label(ability_text(card), 27)
	abilities.name = "CardAbilities"
	body.add_child(abilities)
	body.add_child(_label("Valores por unidad. Cada ataque necesita preparación además de la recarga. Alcance y velocidad usan las unidades del campo.", 22, MUTED))
	show()
	back.grab_focus()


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


func _label(text: String, font_size: int, color := TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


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


func _surface(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("211331")
	style.border_color = Color(color, 0.45)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(16)
	return style


static func ability_text(card: Dictionary) -> String:
	var lines: Array[String] = []
	if card.count > 1:
		lines.append("Invoca %d unidades que se mueven y atacan por separado." % card.count)
	if card.has("heal"):
		lines.append("Al atacar, cura %s de vida a aliados en un radio de %s." % [card.heal.amount, card.heal.radius])
	if card.has("chain"):
		lines.append("Su rayo alcanza hasta %d objetivos en total." % card.chain)
	if card.has("splash"):
		lines.append("Golpe en área con radio de %s." % card.splash)
	if card.get("buildings_only", false):
		lines.append("Busca defensas y compuertas como objetivo" + ("; su golpe en área también puede alcanzar unidades cercanas." if card.has("splash") else " e ignora a las unidades."))
	if card.has("buff"):
		var effects := {"slow": "Ralentiza al objetivo", "stun": "Aturde al objetivo", "confuse": "Hace que el objetivo ataque a sus aliados"}
		lines.append("%s durante %s s." % [effects[card.buff.type], card.buff.time])
	if card.has("death_spawn"):
		var mini: Dictionary = Cards.MINIS[card.death_spawn.card]
		lines.append("Al morir en combate, libera %d %s." % [card.death_spawn.count, mini.name])
	if card.has("vs_enzyme"):
		lines.append("Inflige %s de daño base contra enzimas (%s× su golpe normal)." % [card.damage * card.vs_enzyme, card.vs_enzyme])
	if card.has("aura"):
		var aura: Dictionary = card.aura
		match aura.kind:
			"slow": lines.append("Ralentiza el movimiento y el ataque de enemigos en un radio de %s." % aura.radius)
			"shield": lines.append("Reduce el daño que reciben los aliados en un radio de %s, incluida ella misma." % aura.radius)
			"haste": lines.append("Los aliados en un radio de %s se mueven un 35 %% más rápido y dejan de estar ralentizados." % aura.radius)
			"command": lines.append("Los aliados en un radio de %s golpean un 40 %% más rápido." % aura.radius)
			"cleanse": lines.append("Libra a los aliados en un radio de %s, incluido él mismo, de aturdimiento, confusión y ralentización." % aura.radius)
			"bond": lines.append("Vincula aliados en un radio de %s: regenera %s de vida/s y absorbe la mitad del daño que reciben." % [aura.radius, aura.regen])
	if card.has("charge"):
		lines.append("Tras recorrer %s, corre a %s× su velocidad y duplica el primer golpe de la carga." % [card.charge.dist, card.charge.mult])
	if card.has("thorns"):
		var thorn_verbs := {"stun": "Aturde", "slow": "Ralentiza", "confuse": "Confunde"}
		lines.append("%s durante %s s a quien le ataque cuerpo a cuerpo." % [thorn_verbs[card.thorns.type], card.thorns.time])
	if card.has("rage"):
		lines.append("Al perder vida, acelera hasta %s× la recarga y la preparación de sus golpes." % card.rage.max)
	if card.has("decay"):
		lines.append("Pierde %s de vida por segundo ella sola: dura como mucho %d s en el campo." % [card.decay, roundi(card.hp / card.decay)])
	if card.get("infiltrate", false):
		lines.append("Al invocarla aparece delante de la compuerta rival, no donde tocas.")
	if card.has("invisible"):
		lines.append("Se oculta tras %s s sin atacar. Al acercarse a %s del objetivo, salta hasta él y rompe el sigilo al golpear." % [card.invisible.after, card.invisible.blink])
	return "• " + "\n\n• ".join(lines)
