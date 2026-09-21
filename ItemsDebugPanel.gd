extends Node

# URL base del backend Go
var api_url: String = "http://localhost:8080/api"

# Token JWT otorgado tras autenticarse
var current_jwt_token: String = ""

# Signal emitida cuando los datos de la partida son recuperados
signal save_data_loaded(data: Dictionary)
signal save_data_failed(error_message: String)

# ==========================================
# METODOS DE AUTENTICACION Y CABECERAS
# ==========================================

func set_jwt_token(token: String) -> void:
	current_jwt_token = token

func _get_auth_headers() -> PackedStringArray:
	var headers = PackedStringArray(["Content-Type: application/json"])
	if current_jwt_token != "":
		headers.append("Authorization: Bearer " + current_jwt_token)
	return headers

# ==========================================
# UTILIDAD: CONVERSION DE IMAGENES BASE64
# ==========================================

func base64_to_texture(base64_string: String) -> ImageTexture:
	if base64_string == "":
		return null
		
	# Limpia el prefijo Data URI si existe (ej. "data:image/png;base64,...")
	var clean_base64 = base64_string
	if "," in clean_base64:
		clean_base64 = clean_base64.split(",")[1]
		
	var buffer = Marshalls.base64_to_raw(clean_base64)
	if buffer.size() == 0:
		return null
		
	var image = Image.new()
	var error = image.load_png_from_buffer(buffer)
	
	if error != OK:
		error = image.load_jpg_from_buffer(buffer)
		
	if error == OK:
		return ImageTexture.create_from_image(image)
		
	return null

# ==========================================
# ENDPOINTS DE PERSISTENCIA (SAVE / LOAD)
# ==========================================

func save_game(level: int, experience: int, pos_x: int, pos_y: int, inventory: Array) -> void:
	if current_jwt_token == "":
		print("Error APIService: No hay token JWT configurado.")
		return

	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_save_request_completed.bind(http_request))

	var payload = {
		"level": level,
		"experience": experience,
		"position_x": pos_x,
		"position_y": pos_y,
		"inventory_data": JSON.stringify(inventory)
	}

	var json_body = JSON.stringify(payload)
	var headers = _get_auth_headers()

	var err = http_request.request(api_url + "/save", headers, HTTPClient.METHOD_POST, json_body)
	if err != OK:
		print("Error APIService: No se pudo enviar la peticion POST /save")

func _on_save_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray, http_node: HTTPRequest) -> void:
	http_node.queue_free()
	if response_code == 200:
		print("APIService: Partida guardada exitosamente.")
	else:
		print("APIService: Error al guardar. Codigo HTTP: ", response_code)

func load_game() -> void:
	if current_jwt_token == "":
		print("Error APIService: No hay token JWT configurado.")
		save_data_failed.emit("Token no valido")
		return

	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_load_request_completed.bind(http_request))

	var headers = _get_auth_headers()
	var err = http_request.request(api_url + "/load", headers, HTTPClient.METHOD_GET)
	if err != OK:
		print("Error APIService: No se pudo enviar la peticion GET /load")

func _on_load_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray, http_node: HTTPRequest) -> void:
	http_node.queue_free()
	if response_code == 200:
		var json = JSON.new()
		if json.parse(body.get_string_from_utf8()) == OK:
			save_data_loaded.emit(json.data)
		else:
			save_data_failed.emit("Error al parsear respuesta JSON")
	else:
		print("APIService: Error al cargar partida. Codigo HTTP: ", response_code)
		save_data_failed.emit("HTTP Error: " + str(response_code))
