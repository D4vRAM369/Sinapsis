# Música de batalla (D-043): suena en bucle solo durante la partida y tiene su propio botón.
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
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
	assert(mute != null, "el botón de efectos tiene nombre")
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("OK: música de batalla en bucle, solo en partida, con botón propio y elección guardada")
	quit()
	return true
