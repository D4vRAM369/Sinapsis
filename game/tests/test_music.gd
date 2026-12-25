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

	# El sonido vive en el menú de pausa.
	var toggle: Button = m.pause_menu.find_child("MusicToggle", true, false)
	assert(toggle != null and toggle.button_pressed, "hay interruptor de música, encendido de fábrica")
	toggle.button_pressed = false
	assert(not m.sound.music_active and not m.sound.music_on, "el interruptor la apaga")
	toggle.button_pressed = true
	m.step(0.1)
	assert(m.sound.music_active, "y la vuelve a encender")
	m.open_pause()
	m.step(0.1)
	assert(m.sound.music_active, "en pausa sigue sonando, para ajustarla de oído")
	m.pause_menu.close()

	var vol: HSlider = m.pause_menu.find_child("SoundVolume", true, false)
	assert(vol != null and is_equal_approx(vol.value, 0.8) and is_equal_approx(m.sound.volume, 0.8), "los efectos empiezan fuertes, no a medias")
	vol.value = 0.4
	assert(is_equal_approx(m.sound.volume, 0.4) and not m.sound.muted, "el deslizador cambia el volumen")
	vol.value = 0.0
	assert(m.sound.muted and is_equal_approx(m.progress.volume, 0.4), "a cero silencia y conserva el volumen anterior")
	m.step(0.1)
	assert(m.sound.music_active, "silenciar efectos no apaga la música")
	# En la fila del elixir solo quedan el tubo y la pausa, en cualquier pantalla.
	for tall in [1280, 1600, 1800]:
		m.fit_screen(Vector2(720, tall))
		assert(m.elixir_bar().size.x > 550, "el elixir ocupa el sitio del sonido")
	m.fit_screen(Vector2(720, 1280))

	m.result = "win"
	m.step(0.1)
	assert(not m.sound.music_active, "se calla al terminar la partida")
	# Las elecciones se recuerdan al volver a abrir el juego
	toggle.button_pressed = false
	var again = _arena()
	var again_vol: HSlider = again.pause_menu.find_child("SoundVolume", true, false)
	assert(not again.sound.music_on and not again.pause_menu.find_child("MusicToggle", true, false).button_pressed, "recuerda la música apagada")
	assert(again.sound.muted and again_vol.value == 0.0, "recuerda el silencio, también el del antiguo «Silenciar»")
	again_vol.value = 0.6
	assert(not again.sound.muted and is_equal_approx(again.sound.volume, 0.6), "y subir el volumen lo quita")
	for ext in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + ext))
	print("OK: música de batalla en bucle, solo en partida, con interruptor propio y elección guardada")
	quit()
	return true
