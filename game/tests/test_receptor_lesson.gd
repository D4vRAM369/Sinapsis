extends SceneTree

var lesson
var closed := false

func _initialize() -> void:
	var script = load("res://receptor_lesson.gd")
	assert(script != null, "el reto debe poder cargarse")
	lesson = script.new()
	root.add_child(lesson)

func _process(_delta: float) -> bool:
	lesson.closed.connect(func(): closed = true)
	assert(lesson.action.disabled)
	lesson.options[1].pressed.emit()
	lesson.action.pressed.emit()
	lesson._process(2.0)
	assert(lesson.action.text == "Volver a intentarlo")
	lesson.action.pressed.emit()
	assert(lesson.selected == -1 and lesson.action.disabled)
	lesson.options[1].pressed.emit()
	lesson.options[0].pressed.emit()
	lesson.action.pressed.emit()
	lesson._process(2.0)
	assert(lesson.action.text == "Ahora defiéndelo")
	lesson.action.pressed.emit()
	assert(lesson.defending and lesson.selected == -1)
	lesson.options[0].pressed.emit()
	lesson.action.pressed.emit()
	lesson._process(2.0)
	assert(lesson.action.text == "Volver a intentarlo")
	lesson.action.pressed.emit()
	lesson.options[1].pressed.emit()
	lesson.action.pressed.emit()
	lesson._process(2.0)
	assert(lesson.science.visible)
	lesson.science.pressed.emit()
	assert(lesson.feedback.text.contains("neurotransmisor"))
	lesson.action.pressed.emit()
	assert(closed)
	print("OK: reto de receptores, predicción, reintento, defensa y ciencia opcional")
	quit()
	return true
