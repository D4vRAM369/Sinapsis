# Música de batalla: suena en bucle solo durante la partida y tiene su propio botón.
extends SceneTree

const SAVE := "user://test_musica.cfg"
var m


func _arena() -> Node:
	var a = load("res://main.tscn").instantiate()
	a.started = false
	a.bot_enabled = false
	a.progress_path = SAVE
	root.add_child(a)
	return a


func _initialize() -> void:
	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))
	m = _arena()


func _process(_delta: float) -> bool:
	var stream: AudioStream = load(m.sound.MUSIC_PATH)
	assert(stream != null and stream.loop, "la música existe y se repite en bucle")

	m.step(0.1)
	assert(not m.sound.music_active, "en el menú no suena")
	m.started = true
	m.step(0.1)
	assert(m.sound.music_active, "suena al empezar la partida")

	var toggle: Button = m.find_child("MusicToggle", true, false)
	assert(toggle != null, "hay botón de música")
	toggle.button_pressed = true
	assert(not m.sound.music_active and not m.sound.music_on, "el botón la apaga")
	toggle.button_pressed = false
	m.step(0.1)
	assert(m.sound.music_active, "y la vuelve a encender")

	var mute: Button = m.find_child("SoundMute", true, false)
	# Las etiquetas más largas caben entre el marcador y la carta levantada, también en LAN.
	var sound_bar: Control = mute.get_parent()
	mute.button_pressed = true
	toggle.button_pressed = true
	m.lan_leave.show()
	var sound_rect := Rect2(sound_bar.position, sound_bar.get_combined_minimum_size())
	var leave_rect := Rect2(m.lan_leave.position, m.lan_leave.get_combined_minimum_size())
	assert(sound_rect.end.x <= 720 and not sound_rect.intersects(leave_rect))
	for rect in [sound_rect, leave_rect]:
		assert(rect.position.y >= m.SCORE_RECT.end.y and rect.end.y <= m.CARD_Y - 14)
		assert(not rect.intersects(m.elixir_rect()))
	# en móviles alargados bajan a la franja libre, con tamaño para el dedo y sin pisar la mano.
	for tall in [1600, 1616, 1800]:
		m.fit_screen(Vector2(720, tall))
		sound_bar.notification(Container.NOTIFICATION_SORT_CHILDREN)   # coloca los botones sin esperar al fotograma
		assert(sound_bar.position.y >= m.CARD_Y + m.card_size().y + 8, "debajo de las cartas")
		assert(sound_bar.get_rect().end.y <= 1280 + m.screen_off.y - 24 and sound_bar.get_rect().end.x <= 720, "cabe en pantalla")
		for control in [mute, toggle]:
			assert(control.size.y >= 74 and control.size.x >= 180, "se acierta con el dedo (%s)" % control.size)
		assert(m.elixir_rect().end.x > 700, "el elixir ocupa el sitio que queda libre")
		m.selected = -1
		var tap := InputEventScreenTouch.new()
		tap.pressed = true
		tap.position = m.get_global_transform_with_canvas() * Vector2(180, sound_bar.position.y + 4)
		m._unhandled_input(tap)
		assert(m.selected == -1, "tocar el sonido no elige una carta")
		tap.position = m.get_global_transform_with_canvas() * Vector2(180, m.CARD_Y + m.card_size().y - 4)
		m._unhandled_input(tap)
		assert(m.selected == 0, "la parte baja de la carta sí responde")
		m.selected = -1
	m.fit_screen(Vector2(720, 1280))
	assert(sound_bar.get_rect().end.y <= m.CARD_Y - 14, "en la pantalla base vuelven a su fila")
	m.lan_leave.hide()
	mute.button_pressed = false
	toggle.button_pressed = false
	assert(mute != null, "el botón de efectos tiene nombre")
	var vol: HSlider = m.find_child("SoundVolume", true, false)
	assert(vol != null and is_equal_approx(vol.value, 0.8) and is_equal_approx(m.sound.volume, 0.8), "los efectos empiezan fuertes, no a medias")
	vol.value = 0.4
	assert(is_equal_approx(m.sound.volume, 0.4), "el deslizador cambia el volumen")
	mute.button_pressed = true
	assert(m.sound.muted, "«Silenciar» silencia los efectos")
	m.step(0.1)
	assert(m.sound.music_active, "silenciar efectos no apaga la música")

	m.result = "win"
	m.step(0.1)
	assert(not m.sound.music_active, "se calla al terminar la partida")
	# Las elecciones se recuerdan al volver a abrir el juego
	toggle.button_pressed = true
	var again = _arena()
	assert(not again.sound.music_on and again.find_child("MusicToggle", true, false).button_pressed, "recuerda «Sin música»")
	assert(again.sound.muted and again.find_child("SoundMute", true, false).button_pressed, "recuerda «Silenciar»")
	assert(is_equal_approx(again.sound.volume, 0.4) and is_equal_approx(again.find_child("SoundVolume", true, false).value, 0.4), "recuerda el volumen")
	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))
	print("OK: música de batalla en bucle, solo en partida, con botón propio y elección guardada")
	quit()
	return true
