# Copia de seguridad del progreso: un código de texto que se copia en una app
# y se pega en otra; y un guardado que no se pierde si el juego se cierra mientras escribe.
extends SceneTree

const Progress = preload("res://progress.gd")
const SAVE := "user://test_copia.cfg"


func _clean() -> void:
	for f in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _initialize() -> void:
	_clean()
	# 1 · Exportar e importar: monedas, niveles, defensas, mazo y ajustes viajan en el código.
	var old := Progress.new()
	old.coins = 140
	old.levels[0] = 3
	old.levels[39] = 2
	old.defense_level = 2
	old.tutorial_done = true
	old.matches = 15
	old.music_on = false
	old.volume = 0.3
	var deck := [5, 1, 2, 3, 4, 0, 6, 7, 30]
	var code: String = old.export_code(deck)
	assert(code.begins_with(Progress.CODE_PREFIX) and code.length() < 600, "código corto con prefijo: " + str(code.length()))
	assert(not "\n" in code, "una sola línea, fácil de pegar")

	var fresh := Progress.new()
	fresh.path = SAVE
	var got = fresh.import_code("  " + code + "\n")   # se tolera el espacio que añade el portapapeles
	assert(got is Array and got == deck, "el mazo vuelve tal cual")
	assert(fresh.coins == 140 and fresh.levels[0] == 3 and fresh.levels[39] == 2 and fresh.defense_level == 2, "monedas y niveles")
	assert(fresh.tutorial_done and fresh.matches == 15 and not fresh.music_on and is_equal_approx(fresh.volume, 0.3), "ajustes y tutorial")
	var reread := Progress.new()
	reread.path = SAVE
	reread.load_file()
	assert(reread.coins == 140 and reread.levels[0] == 3, "importar guarda en disco")

	# 2 · Un código roto o ajeno no toca nada.
	for bad in ["", "hola", Progress.CODE_PREFIX + "%%%", Progress.CODE_PREFIX + Marshalls.utf8_to_base64("[progreso]\nmonedas=\"mil\""),
			code.substr(0, code.length() - 20)]:
		assert(fresh.import_code(bad) == null, "rechaza: " + bad.substr(0, 30))
	assert(fresh.coins == 140, "un código malo no cambia el progreso")
	var hacked := Progress.new()
	hacked.coins = -5
	hacked.levels[1] = 99
	var clamped = fresh.import_code(hacked.export_code([0, 1, 2, 3, 4, 5, 6, 7]))
	assert(clamped != null and fresh.coins == 0 and fresh.levels[1] == Progress.MAX_LEVEL, "valores fuera de rango se corrigen")
	assert(fresh.import_code(old.export_code([0, 0, 1, 2, 3, 4, 5, 6])) == null, "un mazo con cartas repetidas no vale")

	# 3 · Guardado a prueba de cortes: si el archivo principal queda roto, se recupera la copia anterior.
	_clean()
	var p := Progress.new()
	p.path = SAVE
	p.coins = 50
	p.save()
	p.coins = 80
	p.save()
	assert(FileAccess.file_exists(SAVE + ".bak") and not FileAccess.file_exists(SAVE + ".tmp"), "deja copia anterior y no deja temporales")
	var whole := FileAccess.get_file_as_string(SAVE)
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(whole.substr(0, whole.length() / 2))   # archivo cortado a mitad, como tras un cierre inesperado
	f.close()
	var back := Progress.new()
	back.path = SAVE
	back.load_file()
	assert(back.coins == 50, "con el principal roto se lee la copia anterior: " + str(back.coins))
	assert(back.matches != 0, "y no se trata como jugador nuevo")
	# 4 · Un guardado de antes de la copia de seguridad por código (sin «formato» ni «fin») se sigue leyendo.
	_clean()
	f = FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string("[progreso]\n\nmonedas=140\npartidas=15\n\n[ajustes]\n\nmusica=true\n")
	f.close()
	var legacy := Progress.new()
	legacy.path = SAVE
	legacy.load_file()
	assert(legacy.coins == 140 and legacy.matches == 15 and is_equal_approx(legacy.volume, 0.8), "guardado antiguo intacto; volumen por defecto")
	_clean()
	print("OK: copia de seguridad por código y guardado que sobrevive a un corte")
	quit()
