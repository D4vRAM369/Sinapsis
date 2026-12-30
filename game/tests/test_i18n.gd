# Inglés: ninguna frase del juego se queda sin traducir, los huecos (%d, %s) coinciden,
# el idioma se elige solo o a mano, y los textos en inglés caben en su sitio.
extends SceneTree

const Cards = preload("res://cards.gd")
const Receptor = preload("res://receptor.gd")
const Progress = preload("res://progress.gd")
const Main = preload("res://main.gd")
const SAVE := "user://test_i18n.cfg"
# Literales que parecen frases pero el jugador no los lee como texto traducible.
const NOT_TEXT := ["SINAPSIS", "English", "Español", "Godot Engine\n\n", "Copyright", "github.com/D4vRAM369/Sinapsis",
	"COMT", "Glu", "Opi", "SINAPSIS1-", "hacia fuera",   # siglas, prefijo de la copia y un comentario
	"OnlineTab", "WifiTab", "BackupBack", "CreditsBack", "HomeMoreBack", "StartGame", "LanOpen", "DefenseUp",   # nombres de nodos
	"SynergyTour", "Welcome", "SynergyTutorial", "SynergyOpen", "SynergyGlycine", "IdeaNext",   # nombres de nodos de las dos páginas NMDA
	"HomeMore", "DefenseInfoOpen", "Halo", "Portrait", "SlotOut", "LanguageEs", "LanguageEn"]
# Nombre inglés con tilde a propósito: el único que no cuenta como español olvidado.
const ACCENTED := "Catecholamín"
# relay.gd es el servidor de salas y sound_bank.gd, unit.gd… no escriben frases.
const SKIP := ["relay.gd", "cards.gd", "online_peer.gd"]

var en: Translation
var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FALLO: ", what)


func _initialize() -> void:
	run.call_deferred()


func translated(key: String) -> bool:
	return String(en.get_message(key)) != ""


# Literales de cada script que el jugador puede leer: con tildes, con espacios o en mayúscula inicial.
func sources() -> Dictionary:
	var out := {}
	var ids := RegEx.create_from_string("(name = |name == |get_node\\(|find_child\\(|play_event\\(|get\\(|Color\\(|preload\\(|load\\(|has_feature\\(|_VALUE\\()\"[^\"]*\"")
	var made := RegEx.create_from_string("(_button|_action|_entry_label|_cost_disc|_choice)\\((\\w+), \"[^\"]*\"")
	var comment := RegEx.create_from_string("(^|\\s)#[^\"]*$")
	var literal := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var phrase := RegEx.create_from_string("[áéíóúñÁÉÍÓÚÑ¿¡‹]|[a-záéíóúñ]{2,} [a-z%0-9]|^[A-ZÁÉÍÓÚ][a-záéíóúñ.]{2,}|^[A-Z][a-z] [a-z]|^[A-ZÁÉÍÓÚÑ]{4,}|%d [a-z]")
	for file in DirAccess.get_files_at("res://"):
		if not file.ends_with(".gd") or file in SKIP:
			continue
		for line in FileAccess.get_file_as_string("res://" + file).split("\n"):
			if line.strip_edges().begins_with("#") or line.contains("print(") or line.contains("printerr("):
				continue
			line = made.sub(ids.sub(comment.sub(line, ""), "", true), "$1($2", true)
			for m in literal.search_all(line):
				var text := m.get_string(1).c_unescape()
				if phrase.search(text) and not text in NOT_TEXT:
					out[text] = file
	return out


func holes(text: String) -> Array:
	return RegEx.create_from_string("%(%|0?\\d*[ds])").search_all(text).map(func(m): return m.get_string())


func press(arena: Node, id: String) -> void:
	arena.find_child(id, true, false).pressed.emit()


func arena_with(path: String) -> Node:
	var arena = load("res://main.tscn").instantiate()
	arena.started = false
	arena.bot_enabled = false
	arena.progress_path = path
	root.add_child(arena)
	return arena


func width(text: String, font_size: int) -> float:
	return ThemeDB.fallback_font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func lines(text: String, area: float, font_size: int) -> int:
	var font := ThemeDB.fallback_font
	return roundi(font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, area, font_size).y / font.get_height(font_size))


func run() -> void:
	en = load("res://i18n/en.po")
	check(en != null, "existe la tabla de inglés")
	if en == null:
		quit()
		return
	# 1. Todo está en la tabla.
	for card in Cards.LIST + Cards.MINIS.values():
		for key in ["name", "role", "description", "fact"]:
			if card.has(key):
				check(translated(card[key]), "carta sin inglés: " + card[key])
	for family in Receptor.FAMILY_LABELS:
		check(translated(family), "familia sin inglés: " + family)
	var texts := sources()
	check(texts.size() > 120, "el rastreo encuentra las frases (%d)" % texts.size())
	for text in texts:
		check(translated(text), "%s: sin inglés «%s»" % [texts[text], text.c_escape()])
	# 2. Mismos huecos en el mismo orden, y ningún resultado se vuelve a traducir por accidente.
	for key in en.get_message_list():
		var value := String(en.get_message(key))
		check(holes(key) == holes(value), "huecos distintos: «%s» → «%s»" % [key, value])
		check(not translated(value) or String(en.get_message(value)) == value, "se traduciría dos veces: " + value)
		check(RegEx.create_from_string("[áéíóúñ¿¡]").search(value.replace(ACCENTED, "")) == null, "queda español: " + value)
	# 3. Idioma: el elegido manda; si no hay, español solo con el dispositivo en español.
	check(Main.locale_for("", "es") == "es" and Main.locale_for("", "en") == "en" and Main.locale_for("", "fr") == "en", "idioma del dispositivo")
	check(Main.locale_for("en", "es") == "en" and Main.locale_for("es", "de") == "es", "el idioma elegido manda")
	for ext in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))
	var arena = arena_with(SAVE)
	await process_frame
	press(arena, "HomeMore")
	check(arena.find_child("HomeMore", true, false).text == "Ajustes" and arena.find_child("SettingsTitle", true, false).is_visible_in_tree(), "el menú se llama Ajustes")
	var english: Button = arena.find_child("LanguageEn", true, false)
	var spanish: Button = arena.find_child("LanguageEs", true, false)
	var start: Button = arena.find_child("StartGame", true, false)
	check(english != null and english.is_visible_in_tree() and english.text == "English" and spanish.text == "Español", "Ajustes ofrece los dos idiomas, cada uno en su lengua")
	check(spanish.button_pressed and not english.button_pressed, "marcado el español")
	check(start.atr(start.text) == "Jugar", "en español no se cuela el inglés")
	arena.set_language("en")
	check(start.atr(start.text) == "Play", "el cambio traduce el menú")
	var saved := Progress.new()
	saved.path = SAVE
	saved.load_file()
	check(saved.language == "en", "la elección se guarda")
	# La copia de seguridad no cambia el idioma de otro dispositivo.
	var other := Progress.new()
	other.language = "es"
	check(other.import_code(saved.export_code(range(8))) != null and other.language == "es", "la copia respeta el idioma")
	arena.queue_free()
	await process_frame
	arena = arena_with(SAVE)
	await process_frame
	check(TranslationServer.get_locale() == "en" and arena.find_child("LanguageEn", true, false).button_pressed, "al volver a abrir sigue en inglés")
	# 4. En inglés, lo dibujado a mano cabe: nombres en la mano, tutorial y aviso de sonido.
	for card in Cards.LIST:
		check(width(tr(card.name), 16) <= 138, "no cabe en la mano: " + tr(card.name))
	for step in Main.TUTORIAL:
		check(lines(tr(step), 660, 26) <= 2, "tutorial largo: " + tr(step))
	check(lines(tr(Main.SOUND_TIP), 660, 26) <= 3, "aviso de sonido largo")
	check(width(tr("Sig."), 18) <= 90 and width(tr("Cambiar"), 23) <= 124 and width(tr("Tú"), 28) <= 90 and width(tr("Rival"), 28) <= 90, "marcador")
	# Colección y ficha: ninguna palabra desborda y no queda español a la vista.
	arena.progress.coins = 98765
	press(arena, "CollectionOpen")
	await process_frame
	await process_frame
	check_view(arena.collection, "colección")
	for i in Cards.LIST.size():
		arena.collection.show_card(i)
		await process_frame
		check_view(arena.collection, "ficha de " + Cards.LIST[i].name)
	arena.queue_free()
	for ext in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))
	if failures == 0:
		print("OK: inglés completo, mismos huecos, idioma automático y a mano, y textos que caben")
	quit()


func check_view(page: Control, title: String) -> void:
	var spanish := RegEx.create_from_string("(?i)[áéíóúñ¿¡]|\\b(de|del|la|las|los|una|por|con|que|monedas|nivel|cartas)\\b")
	var area := page.get_global_rect()
	for node in page.find_children("*", "Control", true, false):
		if not node.is_visible_in_tree() or not (node is Label or node is Button) or node.text == "":
			continue
		var shown: String = node.atr(node.text)
		check(spanish.search(shown.replace(ACCENTED, "")) == null, "%s: queda español «%s»" % [title, shown])
		var box: Rect2 = node.get_global_rect()
		check(box.position.x >= area.position.x - 1 and box.end.x <= area.end.x + 1, "%s: «%s» se sale" % [title, shown])
