extends Node

## Música y efectos de sonido.
##   AudioManager.play_music("raiz_baja")   tema en loop con fundido (assets/audio/music/<nombre>.ogg)
##   AudioManager.play_sfx("hit")           efecto (assets/audio/sfx/<nombre>.wav)
## El volumen se guarda en user://settings.cfg. Los botones suenan solos al tocarlos.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const SETTINGS_PATH := "user://settings.cfg"
const SFX_VOICES := 10
# Botones que "vuelven" suenan distinto a los que confirman
const BACK_WORDS := ["back", "close", "cancel", "volver", "cerrar", "skip"]

var music_volume: float = 0.8
var sfx_volume: float = 0.8
var current_music: String = ""

var _players: Array[AudioStreamPlayer] = []   # dos, para hacer fundidos cruzados
var _active: int = 0
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_next: int = 0
var _streams: Dictionary = {}
var _info: Dictionary = {}
var _resume_at: Dictionary = {}   # tema de mapa -> segundo donde quedó (al volver de un combate sigue de ahí)
var _fade: Tween
var _last_sfx_time: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)
	for i in SFX_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_players.append(p)
	if FileAccess.file_exists(MUSIC_DIR + "music_info.json"):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(MUSIC_DIR + "music_info.json"))
		if parsed is Dictionary:
			_info = parsed
	_load_settings()
	get_tree().node_added.connect(_on_node_added)

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")

# ---------------- música ----------------
func play_music(track: String, fade_time: float = 0.8) -> void:
	if track == current_music and _players[_active].playing:
		return
	var stream := _music_stream(track)
	if stream == null:
		return
	# guardamos dónde quedó el tema que suena (solo los de mapa, para retomarlo)
	var old := _players[_active]
	if current_music != "" and old.playing and _is_resumable(current_music):
		_resume_at[current_music] = old.get_playback_position()
	current_music = track
	_active = 1 - _active
	var new_player := _players[_active]
	new_player.stream = stream
	new_player.volume_db = -40.0
	var from := 0.0
	if _resume_at.has(track):
		from = float(_resume_at[track])
		_resume_at.erase(track)
	new_player.play(from)
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(new_player, "volume_db", 0.0, fade_time).set_trans(Tween.TRANS_SINE)
	_fade.tween_property(old, "volume_db", -60.0, fade_time).set_trans(Tween.TRANS_SINE)
	_fade.chain().tween_callback(old.stop)

func stop_music(fade_time: float = 0.8) -> void:
	var p := _players[_active]
	if current_music != "" and _is_resumable(current_music):
		_resume_at[current_music] = p.get_playback_position()
	current_music = ""
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(p, "volume_db", -60.0, fade_time)
	_fade.tween_callback(p.stop)

func _is_resumable(track: String) -> bool:
	return GameFlow.MAPS.has(track)

func _music_stream(track: String) -> AudioStream:
	if _streams.has(track):
		return _streams[track]
	var path := MUSIC_DIR + track + ".ogg"
	if not ResourceLoader.exists(path):
		push_warning("Falta la música: " + path)
		return null
	var stream: AudioStream = load(path)
	var meta: Dictionary = _info.get(track, {"loop": true, "loop_offset": 0.0})
	if stream is AudioStreamOggVorbis:
		stream.loop = bool(meta.get("loop", true))
		stream.loop_offset = float(meta.get("loop_offset", 0.0))
	_streams[track] = stream
	return stream

# ---------------- efectos ----------------
## pitch_range: variación al azar del tono (ej. 0.08) para que los golpes no suenen todos iguales
func play_sfx(sfx: String, volume_db: float = 0.0, pitch_range: float = 0.0) -> void:
	# el mismo efecto no se repite más de una vez cada 40 ms (evita que se amontonen)
	var now := Time.get_ticks_msec()
	if now - int(_last_sfx_time.get(sfx, -1000)) < 40:
		return
	_last_sfx_time[sfx] = now
	var stream := _sfx_stream(sfx)
	if stream == null:
		return
	var p := _sfx_players[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_range, pitch_range) if pitch_range > 0.0 else 1.0
	p.play()

func _sfx_stream(sfx: String) -> AudioStream:
	if _streams.has("sfx:" + sfx):
		return _streams["sfx:" + sfx]
	var path := SFX_DIR + sfx + ".wav"
	if not ResourceLoader.exists(path):
		push_warning("Falta el efecto: " + path)
		return null
	var stream: AudioStream = load(path)
	_streams["sfx:" + sfx] = stream
	return stream

# Todos los botones suenan al tocarlos, sin tener que conectarlos uno por uno
func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta("no_sfx"):
		var n := String(node.name).to_lower()
		var is_back := false
		for w in BACK_WORDS:
			if n.contains(w):
				is_back = true
		node.pressed.connect(func(): play_sfx("ui_cancel" if is_back else "ui_confirm", -4.0))
		node.focus_entered.connect(func():
			if Input.is_action_pressed("ui_up") or Input.is_action_pressed("ui_down") or Input.is_action_pressed("ui_left") or Input.is_action_pressed("ui_right"):
				play_sfx("ui_move", -6.0))

# ---------------- volumen ----------------
func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_volume("Music", music_volume)
	_save_settings()

func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply_volume("SFX", sfx_volume)
	_save_settings()

func _apply_volume(bus_name: String, value: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_mute(idx, value <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(value, 0.001)))

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		music_volume = float(cfg.get_value("audio", "music", music_volume))
		sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))
	_apply_volume("Music", music_volume)
	_apply_volume("SFX", sfx_volume)

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.save(SETTINGS_PATH)
