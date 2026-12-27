extends SceneTree

func _initialize() -> void:
	var sound = load("res://sound_bank.gd").new()
	root.add_child(sound)
	for event in sound.TONES:
		var stream: AudioStream = sound.stream_for(event)
		assert(stream.get_length() > 0, event + ": sin audio")
		if stream is AudioStreamWAV:  # tono generado (sin archivo grabado)
			assert(stream.data.size() > 100)
			assert(stream.data.count(0) < stream.data.size(), "audio no silencioso")
		assert(sound.stream_for(event) == stream, "reutiliza el audio generado")
	assert(sound.stream_for("attack", "whip").data != sound.stream_for("attack", "zap").data)
	var with_voice := 0
	var main_script = load("res://main.gd")
	var list: Array = preload("res://cards.gd").LIST
	for card in list:
		# mismo id que usa la partida: sprite si lo hay, si no el nombre en snake_case
		var variant: String = main_script._card_id(card)
		with_voice += 1
		for event in ["deploy", "attack", "impact"]:
			var stream: AudioStream = sound.stream_for(event, variant)
			assert(not stream.resource_path.is_empty(), card.name + ": falta sonido personalizado de " + event)
			assert(stream.get_length() > 0, card.name + ": sonido vacío de " + event)
			assert(sound.stream_for(event, variant) == stream, "reutiliza el sonido de la carta")
		var voice: AudioStream = sound.stream_for("voice", variant)
		assert(voice != null and not voice.resource_path.is_empty(), card.name + ": falta voice_" + variant)
		assert(voice.get_length() > 0.3 and voice.get_length() < 1.2, card.name + ": voz fuera de 0,3-1,2 s")
	assert(with_voice == 54, "las 54 cartas tienen voz y efectos grabados")
	sound.set_volume(-1)
	assert(sound.volume == 0)
	sound.set_volume(2)
	assert(sound.volume == 1)
	sound.set_muted(true)
	assert(sound.muted)
	print("OK: audio generado, 54 cartas con voz, invocación, ataque e impacto personalizados, cache y volumen")
	quit()
