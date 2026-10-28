extends Control

## Pantalla de inicio de Linaje Roto.
## Login automático: el juego genera un código de sesión, abre el navegador en el server
## y le pregunta cada POLL_INTERVAL segundos si el login con Google ya terminó.
## El ingreso manual del código queda como respaldo.

const POLL_INTERVAL: float = 1.5
const LOGIN_TIMEOUT: float = 300.0

@onready var title_label: Label = %Title
@onready var subtitle_label: Label = %Subtitle
@onready var card: PanelContainer = %Card
@onready var btn_google: Button = %BtnGoogle
@onready var btn_cancel: Button = %BtnCancel
@onready var status_label: Label = %Status
@onready var manual_toggle: LinkButton = %ManualToggle
@onready var manual_box: VBoxContainer = %ManualBox
@onready var token_input: LineEdit = %TokenInput
@onready var btn_confirm_token: Button = %BtnConfirmToken

var session_id: String = ""
var _poll_timer: Timer
var _poll_http: HTTPRequest
var _waiting_since: float = 0.0
var _dots: int = 0

func _ready() -> void:
	AudioManager.play_music("title")
	btn_google.pressed.connect(_on_google_login_pressed)
	btn_cancel.pressed.connect(_cancel_login)
	btn_confirm_token.pressed.connect(_on_confirm_token_pressed)
	token_input.text_submitted.connect(func(_t): _on_confirm_token_pressed())
	manual_toggle.pressed.connect(func():
		manual_box.visible = not manual_box.visible
		if manual_box.visible:
			token_input.grab_focus())

	_poll_timer = Timer.new()
	_poll_timer.wait_time = POLL_INTERVAL
	_poll_timer.timeout.connect(_poll_login)
	add_child(_poll_timer)
	_poll_http = HTTPRequest.new()
	_poll_http.timeout = 10.0
	_poll_http.request_completed.connect(_on_poll_completed)
	add_child(_poll_http)

	if not APIService.game_loaded.is_connected(_on_game_loaded):
		APIService.game_loaded.connect(_on_game_loaded)
	if not APIService.load_failed.is_connected(_on_load_failed):
		APIService.load_failed.connect(_on_load_failed)
	if not APIService.skills_loaded.is_connected(DataManager.set_skills):
		APIService.skills_loaded.connect(DataManager.set_skills)
	if not APIService.classes_loaded.is_connected(DataManager.set_classes):
		APIService.classes_loaded.connect(DataManager.set_classes)
	if not APIService.enemies_loaded.is_connected(DataManager.set_enemies):
		APIService.enemies_loaded.connect(DataManager.set_enemies)
	if not APIService.items_loaded.is_connected(DataManager.set_items):
		APIService.items_loaded.connect(DataManager.set_items)
	if not APIService.shops_loaded.is_connected(DataManager.set_shops):
		APIService.shops_loaded.connect(DataManager.set_shops)
	if not APIService.quests_loaded.is_connected(QuestManager.set_quests):
		APIService.quests_loaded.connect(QuestManager.set_quests)

	manual_box.visible = false
	btn_cancel.visible = false
	_set_status("")
	_play_intro()

func _play_intro() -> void:
	for node in [title_label, subtitle_label, card]:
		node.modulate.a = 0.0
	title_label.pivot_offset = title_label.size / 2.0
	title_label.scale = Vector2(0.9, 0.9)
	var tween := create_tween()
	tween.tween_property(title_label, "modulate:a", 1.0, 0.6)
	tween.parallel().tween_property(title_label, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(subtitle_label, "modulate:a", 1.0, 0.4)
	tween.tween_property(card, "modulate:a", 1.0, 0.4)

func _set_status(text: String, style: StringName = &"LabelSoft") -> void:
	status_label.text = text
	status_label.theme_type_variation = style
	status_label.visible = text != ""

# --- Login automático ---
func _on_google_login_pressed() -> void:
	session_id = Crypto.new().generate_random_bytes(16).hex_encode()
	OS.shell_open("%s/auth/google?session=%s" % [APIService.base_url, session_id])
	_waiting_since = Time.get_ticks_msec() / 1000.0
	_set_waiting(true)
	_set_status("Completá el inicio de sesión en el navegador...")

func _set_waiting(is_waiting: bool) -> void:
	btn_google.disabled = is_waiting
	btn_cancel.visible = is_waiting
	if is_waiting:
		_poll_timer.start()
	else:
		_poll_timer.stop()
		_poll_http.cancel_request()

func _cancel_login() -> void:
	session_id = ""
	_set_waiting(false)
	_set_status("Inicio de sesión cancelado.")

func _poll_login() -> void:
	if session_id == "":
		return
	if Time.get_ticks_msec() / 1000.0 - _waiting_since > LOGIN_TIMEOUT:
		_set_waiting(false)
		_set_status("Se venció el tiempo para iniciar sesión. Probá de nuevo.", &"LabelMissing")
		return
	_dots = (_dots + 1) % 4
	_set_status("Completá el inicio de sesión en el navegador" + ".".repeat(_dots + 1))
	if _poll_http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return # todavía esperamos la respuesta anterior
	_poll_http.request("%s/auth/poll?session=%s" % [APIService.base_url, session_id])

func _on_poll_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if session_id == "":
		return
	if result != HTTPRequest.RESULT_SUCCESS:
		_set_status("No hay conexión con el servidor. Reintentando...", &"LabelMissing")
		return
	match response_code:
		200:
			var data = JSON.parse_string(body.get_string_from_utf8())
			if data is Dictionary and str(data.get("token", "")) != "":
				_login_with_token(str(data["token"]))
		202:
			pass # sigue esperando
		404:
			_set_waiting(false)
			_set_status("El inicio de sesión venció. Probá de nuevo.", &"LabelMissing")
		_:
			_set_status("El servidor respondió un error (%d). Reintentando..." % response_code, &"LabelMissing")

# --- Ingreso con token (automático o manual) ---
func _login_with_token(token: String) -> void:
	session_id = ""
	_set_waiting(false)
	btn_google.disabled = true
	btn_confirm_token.disabled = true
	_set_status("¡Sesión iniciada! Cargando tu partida...", &"LabelOk")
	APIService.set_jwt_token(token)
	APIService.fetch_items()
	APIService.fetch_skills()
	APIService.fetch_classes()
	APIService.fetch_enemies()
	APIService.fetch_shops()
	APIService.fetch_quests()
	APIService.load_game()

func _on_confirm_token_pressed() -> void:
	var token := _clean_token_input(token_input.text.strip_edges())
	if token == "":
		_set_status("Pegá el código que te mostró el navegador.", &"LabelMissing")
		return
	_login_with_token(token)

func _on_game_loaded(save_data: Dictionary) -> void:
	DataManager.set_save_data(save_data)
	GameFlow.go_to_title()

func _on_load_failed(response_code: int) -> void:
	btn_google.disabled = false
	btn_confirm_token.disabled = false
	if response_code == 401:
		_set_status("La sesión no es válida o venció. Iniciá sesión de nuevo.", &"LabelMissing")
	else:
		_set_status("No se pudo cargar la partida (error %d). ¿Está prendido el servidor?" % response_code, &"LabelMissing")

# Acepta el token solo o el JSON {"token": "..."} que mostraban versiones anteriores
func _clean_token_input(input_text: String) -> String:
	if input_text.begins_with("{") and input_text.contains('"token"'):
		var data = JSON.parse_string(input_text)
		if data is Dictionary and data.has("token"):
			return str(data["token"])
	return input_text
