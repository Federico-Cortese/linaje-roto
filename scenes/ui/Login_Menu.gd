extends Control

@onready var token_input: LineEdit = $VBoxContainer/TokenInput
@onready var status_label: Label = $VBoxContainer/StatusLabel
@onready var btn_google_login: Button = $VBoxContainer/BtnGoogleLogin
@onready var btn_confirm_token: Button = $VBoxContainer/BtnConfirmToken

func _ready() -> void:
	btn_google_login.pressed.connect(_on_google_login_pressed)
	btn_confirm_token.pressed.connect(_on_confirm_token_pressed)
	
	# Conectamos las señales del APIService para responder a la red
	if not APIService.game_loaded.is_connected(_on_game_loaded):
		APIService.game_loaded.connect(_on_game_loaded)
	if not APIService.skills_loaded.is_connected(DataManager.set_skills):
		APIService.skills_loaded.connect(DataManager.set_skills)
	if not APIService.classes_loaded.is_connected(DataManager.set_classes):
		APIService.classes_loaded.connect(DataManager.set_classes)
		
	status_label.text = "Inicia sesión para continuar."

# 1. Abre el navegador con la URL del backend Go
func _on_google_login_pressed() -> void:
	OS.shell_open("http://localhost:8080/api/auth/google")
	status_label.text = "Completa el login en el navegador y copia el token generado."

# 2. Valida el token e inicia las peticiones al servidor Go
func _on_confirm_token_pressed() -> void:
	var raw_input = token_input.text.strip_edges()
	var token = _clean_token_input(raw_input)
	
	if token != "":
		APIService.set_jwt_token(token)
		status_label.text = "¡Token guardado! Cargando datos..."
		
		# Deshabilitar botones para evitar clicks repetidos
		btn_confirm_token.disabled = true
		btn_google_login.disabled = true
		
		# Cargar ítems globales y la partida guardada
		APIService.fetch_items()
		APIService.fetch_skills()
		APIService.fetch_classes()
		APIService.load_game()
	else:
		status_label.text = "Por favor ingresa un token válido."

# 3. Callback al recibir los datos de la partida
func _on_game_loaded(save_data: Dictionary) -> void:
	status_label.text = "Carga completa. Entrando al juego..."
	
	# Guardamos los datos en el DataManager (que a su vez actualiza CharacterStats)
	DataManager.set_save_data(save_data)
	
	# Cambiamos de escena únicamente tras recibir la confirmación del backend
	get_tree().change_scene_to_file("res://scenes/main.tscn")

# Helper para limpiar la entrada del token
func _clean_token_input(input_text: String) -> String:
	if input_text.begins_with("{") and input_text.contains('"token"'):
		var json = JSON.new()
		if json.parse(input_text) == OK:
			var data = json.get_data()
			if data.has("token"):
				return data["token"]
	return input_text
