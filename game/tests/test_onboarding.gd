# Primeros pasos: qué pantalla ve cada jugador al abrir, el recorrido por las siete sinergias
# y el aviso que las nombra una sola vez en la partida.
extends SceneTree

const Cards = preload("res://cards.gd")
const Progress = preload("res://progress.gd")
const Tour = preload("res://synergy_tour.gd")
const SAVE := "user://test_onboarding.cfg"
var arena


func _initialize() -> void:
	run.call_deferred()


func clean() -> void:
	for ext in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))


func open(matches := -1) -> void:
	if arena:
		arena.free()
	if matches >= 0:
		var progress := Progress.new()
		progress.path = SAVE
		progress.load_file()
		progress.matches = matches
		progress.save()
	arena = load("res://main.tscn").instantiate()
	arena.ephemeral = false   # en headless las pantallas de inicio están apagadas; el guardado es el del test
	arena.started = false
	arena.bot_enabled = false
	arena.progress_path = SAVE
	arena.tutorial_enabled = true
	root.add_child(arena)


func press(id: String) -> void:
	arena.find_child(id, true, false).pressed.emit()


# Lexend va solo en estas pantallas: ni el menú ni la partida cambian de letra.
func check_font() -> void:
	for label in arena.synergy_page.find_children("*", "Label", true, false):
		assert(label.get_theme_font("font").get_font_name() == "Lexend", label.text)
	assert(ThemeDB.fallback_font.get_font_name() != "Lexend")
	assert(arena.start_panel.find_child("StartGame", true, false).get_theme_font("font").get_font_name() != "Lexend")


func page() -> String:
	return String(arena.synergy_page.name) if arena.synergy_page else ""


func run() -> void:
	clean()
	who_sees_what()
	tour()
	notices()
	arena.free()
	clean()
	print("OK: bienvenida al estrenar, siete sinergias tras la primera partida y un aviso de cada una por partida")
	quit()


func who_sees_what() -> void:
	open()
	assert(page() == "Welcome", "quien estrena el juego ve la bienvenida")
	check_font()
	press("WelcomeNext")
	assert(arena.find_child("ReportIssue", true, false) != null, "se puede avisar de un error")
	press("WelcomeNext")
	assert(arena.synergy_page == null and arena.started and arena.tutorial == 0, "va directo a la partida guiada")
	open()
	press("WelcomeSkip")
	assert(page() == "" and arena.progress.tutorial_done and not arena.started, "ya sé jugar: sin guía")
	open()
	assert(page() == "", "no vuelve a salir")
	press("HomeMore")
	press("GuideOpen")
	assert(page() == "Welcome" and arena.find_child("WelcomeSkip", true, false) == null)
	press("WelcomeNext")
	press("WelcomeNext")
	assert(page() == "SynergyTour" and not arena.started, "desde Ajustes sigue con las sinergias")
	clean()


func tour() -> void:
	open(1)
	assert(page() == "SynergyTour", "tras la primera partida, las sinergias")
	var tour_page = arena.synergy_page
	assert(tour_page.STEPS.size() == 7)
	check_font()
	press("TourDrop")
	assert(tour_page.placed_at < 0 and not tour_page.next.visible, "primero hay que elegir la carta")
	press("TourCard")
	press("TourDrop")
	assert(tour_page.placed_at >= 0 and tour_page.next.visible and tour_page.texts.visible)
	var seen := {}
	for i in 7:
		assert(tour_page.step == i and tour_page.why.text != "" and tour_page.win.text != "")
		if tour_page.sketch.visible:
			var data: Dictionary = tour_page.ideas[tour_page.idea]
			assert(data.kind == tour_page.STEPS[i].fx, "cada dibujo con su texto")
			if data.kind == "gas":   # el rival golpeado podría ser cualquiera: no lleva nombre
				assert(data.units.map(func(u): return tour_page.Ideas.label(data, u)) == ["Glutamato", "D-Serina", "Óxido Nítrico", "Cualquier rival"])
		seen[tour_page.title.text + tour_page.why.text] = true
		press("TourNext")
	assert(seen.size() == 7 and page() == "" and arena.progress.tour_done)
	open()
	assert(page() == "", "el recorrido no se repite solo")


func put(card: String, at: Vector2, team: int) -> Node2D:
	for data in Cards.LIST:
		if data.name == card:
			return arena.spawn_unit(at, team, data)
	return null


func hit(card: String, team: int, target: Node2D) -> void:
	for data in Cards.LIST:
		if data.name == card:
			arena.apply_hit(data, team, target, target.position, Vector2.ZERO)


# Provoca de verdad cada sinergia en la arena: si una deja de avisar, falla aquí.
func cause(kind: String, team: int) -> void:
	arena.units.map(func(u): u.free())
	arena.units.clear()
	var rival := 1 - team
	match kind:
		"wake_clock":
			put("Miss Dopamina", Vector2(300, 700), team).adenosine_t = 1.0
			arena.apply_aura(put("Cafeína", Vector2(320, 700), team))
		"gaba_brake":
			put("Diazepino", Vector2(320, 700), team)
			hit("GABA", team, put("Glutamato", Vector2(300, 700), rival))
		"nmda", "gas":
			if kind == "gas":
				put("Óxido Nítrico", Vector2(600, 900), team)
				put("GABA", Vector2(300, 720), team)
			var target := put("GABA", Vector2(300, 700), rival)
			for x in [330, 350, 390]:
				put("GABA", Vector2(x, 700), rival)
			hit("Glutamato", team, target)
			hit("Glicina", team, target)
		"captacion":
			var star := put("Astrocito", Vector2(300, 700), team)
			put("GABA", Vector2(340, 700), team)
			hit("Glutamato", rival, star)
		"desalojo":
			var friend := put("GABA", Vector2(300, 700), team)
			friend.roxy_guard_t = 1.0
			hit("Roxy", rival, friend)
		"recuerdo":
			put("Neurotrofina", Vector2(500, 700), team)
			put("Mnemósine", Vector2(300, 700), team).take_damage(99999)
			arena.step(0.05)


func notices() -> void:
	open()
	arena.started = true
	for data in Tour.STEPS:
		arena.met = Tour.STEPS.map(func(s): return s.fx).filter(func(fx): return fx != data.fx)
		arena.notice_t = 0.0
		cause(data.fx, 1)
		assert(arena.notice_t == 0.0, "la jugada del rival no se anuncia: " + data.fx)
		cause(data.fx, 0)
		assert(arena.notice_t == arena.NOTICE_TIME and arena.notice.fx == data.fx, "avisa de " + data.fx)
		arena.step(0.1)
		assert(arena.notice_t < arena.NOTICE_TIME, "la partida sigue y el aviso se consume")
		arena.notice_t = 0.0
		cause(data.fx, 0)
		assert(arena.notice_t == 0.0, "una sola vez por partida: " + data.fx)
	open()   # otra partida: vuelve a avisar de las siete
	arena.started = true
	for data in Tour.STEPS:
		arena.notice_t = 0.0
		cause(data.fx, 0)
		assert(data.fx in arena.met, "en la siguiente partida avisa otra vez: " + data.fx)
	arena.start_lan_match()
	assert(arena.met.is_empty(), "una revancha en sala también empieza de cero")
	arena.notice_t = 0.0
	arena.tutorial = 2
	cause("gaba_brake", 0)
	assert(arena.notice_t == 0.0 and arena.met.is_empty(), "la primera partida guiada no se mezcla con avisos")
	arena.tutorial = -1
	for language in ["es", "en"]:
		TranslationServer.set_locale(language)
		var font := ThemeDB.fallback_font
		for data in Tour.STEPS:
			assert(font.get_string_size(tr("Sinergia: %s") % tr(data.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x <= arena.NOTICE_TEXT, data.title)
			assert(font.get_multiline_string_size(tr(data.win), HORIZONTAL_ALIGNMENT_LEFT, arena.NOTICE_TEXT, 24).y <= 2 * font.get_height(24) + 1, "dos líneas: " + tr(data.win))
