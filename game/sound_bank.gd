# Efectos originales sintetizados: sin descargas ni archivos de audio externos.
extends Node

signal event_requested(event: String, variant: String, pitch: float)

const RATE := 22050
const VOICES := 12
const TONES := {
	"select": [880.0, 0.07, 1.3], "error": [160.0, 0.14, 0.5],
	"deploy": [320.0, 0.18, 2.1], "attack": [240.0, 0.09, 0.6],
	"impact": [110.0, 0.1, 0.3], "heal": [660.0, 0.22, 1.5],
	"slow": [270.0, 0.16, 0.5], "stun": [960.0, 0.12, 0.3],
	"confuse": [440.0, 0.22, 1.8], "shield": [520.0, 0.2, 1.5],
	"bond": [390.0, 0.22, 1.4], "teleport": [180.0, 0.22, 4.0],
	"death": [170.0, 0.18, 0.3], "destroy": [90.0, 0.4, 0.2],
	"gate": [70.0, 0.6, 0.2], "receptor": [540.0, 0.5, 2.0],
	"win": [523.25, 0.9, 2.0], "lose": [330.0, 0.8, 0.4],
	"draw": [330.0, 0.6, 1.0], "countdown": [800.0, 0.06, 1.0],
	"tower_hit": [300.0, 0.08, 0.7],
	# Latido (D-029): golpe grave que cae de tono; 120 Hz y su armónico para que se oiga en altavoz de móvil.
	"heartbeat": [120.0, 0.14, 0.5],
}
# Solo suenan si existe el archivo: un tono sintetizado no hace de voz (D-025).
const RECORDED_ONLY := ["voice"]
# Variantes "bien"/"mal" (favorece o no al jugador): si falta su archivo, usan el del evento.
const SIDES := ["bien", "mal"]
var volume := 0.55
var muted := false
# Música de batalla PROVISIONAL (D-043): neon_1, en bucle (loop=true en su .import).
# Para cambiarla basta con sustituir el archivo (y poner loop=true en su .import).
const MUSIC_PATH := "res://assets/audio/music_battle.mp3"
const MUSIC_DB := -14.0   # ponytail: nivel fijo por debajo de los efectos; deslizador propio si hace falta
var music_on := true       # lo que eligió el jugador con el botón
var music_active := false  # si debería estar sonando ahora (partida en curso y música encendida)
var music: AudioStreamPlayer
var _in_battle := false
var streams: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var last_played: Dictionary = {}


func _ready() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		# Stream permite controlar volumen de audio generado también en Web.
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(player)
		players.append(player)
	music = AudioStreamPlayer.new()
	music.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	music.stream = load(MUSIC_PATH)
	music.volume_db = MUSIC_DB
	add_child(music)


# Se llama cada paso con «hay partida en curso»; solo actúa si cambia algo.
func sync_music(in_battle: bool) -> void:
	_in_battle = in_battle
	var want := in_battle and music_on
	if want == music_active:
		return
	music_active = want
	if DisplayServer.get_name() == "headless":
		return
	if want:
		music.play()
	else:
		music.stop()


func set_music(on: bool) -> void:
	music_on = on
	sync_music(_in_battle)


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		for player in players:
			player.stop()


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	for player in players:
		player.volume_db = linear_to_db(volume * 0.45) if volume > 0 else -80.0


func play_event(event: String, variant := "", pitch := 1.0) -> void:
	if not TONES.has(event) and event not in RECORDED_ONLY:
		return
	event_requested.emit(event, variant, pitch)
	if muted or volume <= 0 or DisplayServer.get_name() == "headless":
		return
	var now := Time.get_ticks_msec()
	# Las auras y enjambres pueden emitir muchos eventos en el mismo fotograma.
	var slot := event + ":" + variant if event == "tower_hit" else event   # el aviso propio no tapa al rival
	if now - last_played.get(slot, -10000) < cooldown_for(event, variant):
		return
	var stream := stream_for(event, variant)
	if stream == null:
		return
	for player in players:
		if not player.playing:
			last_played[slot] = now
			player.stream = stream
			player.pitch_scale = pitch
			# El golpe a tu defensa avisa por debajo de la batalla, no encima.
			player.volume_db = linear_to_db(volume * (0.25 if event == "tower_hit" and variant == "mal" else 0.45))
			player.play()
			return


# ms mínimos entre dos sonidos iguales: las auras y enjambres emiten muchos en el mismo fotograma.
func cooldown_for(event: String, variant := "") -> int:
	if event == "tower_hit":
		return 700 if variant == "mal" else 120
	return 350 if event in ["heal", "slow", "stun", "confuse", "shield", "bond"] else 65


func stream_for(event: String, variant := "") -> AudioStream:
	var key := event + ":" + variant
	if streams.has(key):
		return streams[key]
	var names := [event + ("_" + variant if variant != "" else "")]
	if variant in SIDES:
		names.append(event)
	for filename in names:
		for extension in ["ogg", "wav", "mp3"]:
			var path: String = "res://assets/audio/" + filename + "." + extension
			if ResourceLoader.exists(path):
				var recorded := load(path) as AudioStream
				if recorded:
					streams[key] = recorded
					return recorded
	if event in RECORDED_ONLY:
		return null
	if variant in SIDES:
		variant = ""
	var tone: Array = TONES[event]
	var frequency: float = tone[0]
	if variant != "":
		frequency *= 0.75 + float(variant.hash() % 80) / 100.0
	var duration: float = tone[1]
	var count := int(RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += TAU * frequency * lerpf(1.0, tone[2], t) / RATE
		var envelope := minf(t * 40.0, 1.0) * pow(1.0 - t, 2.0)
		var sample := (sin(phase) + 0.25 * sin(phase * 2.01)) * envelope * 0.65
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	streams[key] = stream
	return stream
