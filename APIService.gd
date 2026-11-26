extends Node

signal game_loaded(save_data: Dictionary)
signal load_failed(response_code: int)
signal items_loaded(items_data: Array)
signal skills_loaded(skills_data: Array)
signal classes_loaded(classes_data: Array)
signal enemies_loaded(enemies_data: Array)
signal shops_loaded(shops_data: Array)
signal quests_loaded(quests_data: Array)
signal game_saved(ok: bool)
signal account_deleted(ok: bool, response_code: int)
## Partidas del usuario (resumen de cada una), para elegir cuál jugar
signal saves_listed(saves: Array)
signal save_deleted(ok: bool)

var jwt_token: String = ""
## El APK (Play Store) usa siempre el server público (Google Cloud).
## Desde el editor de Godot se usa el server local; para probar el público desde
## el editor, definí la variable de entorno LINAJE_API con la URL (o "prod").
const PROD_URL := "https://linajeroto.wasabi.net.ar/api"
const DEV_URL := "http://localhost:8080/api"
var base_url: String = PROD_URL

func _ready() -> void:
	var override := OS.get_environment("LINAJE_API")
	if override == "prod":
		base_url = PROD_URL
	elif override != "":
		base_url = override.trim_suffix("/")
	elif OS.has_feature("editor"):
		base_url = DEV_URL

## Partida que se está jugando (1, 2 o 3): ahí se carga y se guarda
var current_slot: int = 1

func set_jwt_token(token: String) -> void:
	jwt_token = token

## Todas las rutas del server (menos el login) piden "Authorization: Bearer <JWT>".
func _auth_headers() -> PackedStringArray:
	return PackedStringArray([
		"Content-Type: application/json",
		"Authorization: Bearer " + jwt_token,
	])

# --- CARGAR PARTIDA ---
## Carga la partida (1 a 3). Si no existe, el server la crea vacía.
func load_game(slot: int = current_slot) -> void:
	current_slot = clampi(slot, 1, 3)
	if jwt_token == "":
		print("APIService: No hay token JWT asignado")
		return

	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_load_completed.bind(http_request))

	var headers = [
		"Content-Type: application/json",
		"Authorization: Bearer " + jwt_token
	]
	
	http_request.request(base_url + "/load?slot=%d" % current_slot, headers, HTTPClient.METHOD_GET)

func _on_load_completed(result, response_code, headers, body, http_node):
	if response_code == 200:
		var json = JSON.new()
		if json.parse(body.get_string_from_utf8()) == OK:
			var save_data = json.get_data()
			print("APIService: Partida cargada con éxito:", save_data)
			game_loaded.emit(save_data)
	else:
		print("APIService: Error al cargar partida. Código:", response_code)
		load_failed.emit(response_code)
	
	http_node.queue_free()

# --- GUARDAR PARTIDA ---
func save_game(save_data: Dictionary) -> void:
	if jwt_token == "":
		print("APIService: No hay token JWT asignado")
		return

	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_save_completed.bind(http_request))

	var headers = [
		"Content-Type: application/json",
		"Authorization: Bearer " + jwt_token
	]
	
	var body_json = JSON.stringify(save_data)
	http_request.request(base_url + "/save?slot=%d" % current_slot, headers, HTTPClient.METHOD_POST, body_json)

func _on_save_completed(result, response_code, headers, body, http_node):
	if response_code == 200:
		print("APIService: Partida guardada correctamente en el servidor")
	else:
		print("APIService: Error al guardar partida. Código:", response_code)
	game_saved.emit(response_code == 200)
		
	http_node.queue_free()

# --- CARGAR ÍTEMS DE LA BASE DE DATOS ---
func fetch_items() -> void:
	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_items_completed.bind(http_request))

	var headers = _auth_headers()
	http_request.request(base_url + "/items", headers, HTTPClient.METHOD_GET)

func _on_items_completed(result, response_code, headers, body, http_node):
	if response_code == 200:
		var json = JSON.new()
		if json.parse(body.get_string_from_utf8()) == OK:
			var items_data = json.get_data()
			print("APIService: Catálogo de ítems obtenido correctamente")
			items_loaded.emit(items_data if items_data is Array else [])
	else:
		print("APIService: Error al obtener catálogo de ítems. Código:", response_code)
		
	http_node.queue_free()

# --- CARGAR CATÁLOGO DE HABILIDADES ---
func fetch_skills() -> void:
	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_skills_completed.bind(http_request))

	var headers = _auth_headers()
	http_request.request(base_url + "/skills", headers, HTTPClient.METHOD_GET)

func _on_skills_completed(result, response_code, headers, body, http_node):
	if response_code == 200:
		var json = JSON.new()
		if json.parse(body.get_string_from_utf8()) == OK and typeof(json.get_data()) == TYPE_ARRAY:
			var skills_data: Array = json.get_data()
			print("APIService: Catálogo de habilidades obtenido (%d)" % skills_data.size())
			skills_loaded.emit(skills_data)
	else:
		print("APIService: Error al obtener catálogo de habilidades. Código:", response_code)

	http_node.queue_free()

# --- CARGAR CATÁLOGO DE CLASES ---
func fetch_classes() -> void:
	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_classes_completed.bind(http_request))
	http_request.request(base_url + "/classes", _auth_headers(), HTTPClient.METHOD_GET)

func _on_classes_completed(result, response_code, headers, body, http_node):
	if response_code == 200:
		var json = JSON.new()
		if json.parse(body.get_string_from_utf8()) == OK and typeof(json.get_data()) == TYPE_ARRAY:
			var classes_data: Array = json.get_data()
			print("APIService: Catálogo de clases obtenido (%d)" % classes_data.size())
			classes_loaded.emit(classes_data)
	else:
		print("APIService: Error al obtener catálogo de clases. Código:", response_code)

	http_node.queue_free()

# --- CARGAR CATÁLOGO DE ENEMIGOS ---
func fetch_enemies() -> void:
	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(_on_enemies_completed.bind(http_request))
	http_request.request(base_url + "/enemies", _auth_headers(), HTTPClient.METHOD_GET)

func _on_enemies_completed(result, response_code, headers, body, http_node):
	if response_code == 200:
		var data = JSON.parse_string(body.get_string_from_utf8())
		if data is Array:
			print("APIService: Catálogo de enemigos obtenido (%d)" % data.size())
			enemies_loaded.emit(data)
	else:
		print("APIService: Error al obtener catálogo de enemigos. Código:", response_code)
	http_node.queue_free()

# --- CARGAR TIENDAS ---
func fetch_shops() -> void:
	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(func(_result, response_code, _headers, body):
		if response_code == 200:
			var data = JSON.parse_string(body.get_string_from_utf8())
			shops_loaded.emit(data if data is Array else [])
		else:
			print("APIService: Error al obtener tiendas. Código:", response_code)
		http_request.queue_free())
	http_request.request(base_url + "/shops", _auth_headers(), HTTPClient.METHOD_GET)

# --- CARGAR MISIONES ---
func fetch_quests() -> void:
	var http_request = HTTPRequest.new()
	add_child(http_request)
	http_request.request_completed.connect(func(_result, response_code, _headers, body):
		if response_code == 200:
			var data = JSON.parse_string(body.get_string_from_utf8())
			quests_loaded.emit(data if data is Array else [])
		else:
			print("APIService: Error al obtener misiones. Código:", response_code)
		http_request.queue_free())
	http_request.request(base_url + "/quests", _auth_headers(), HTTPClient.METHOD_GET)

# --- PARTIDAS (hasta 3 por usuario) ---
## Pide el resumen de las partidas que existen. Responde con saves_listed (o load_failed).
func fetch_saves() -> void:
	var http_request := HTTPRequest.new()
	add_child(http_request)
	http_request.timeout = 15.0
	http_request.request_completed.connect(func(_result, response_code, _headers, body):
		var data = JSON.parse_string(body.get_string_from_utf8()) if response_code == 200 else null
		if data is Array:
			saves_listed.emit(data)
		else:
			load_failed.emit(response_code)
		http_request.queue_free())
	http_request.request(base_url + "/saves", _auth_headers(), HTTPClient.METHOD_GET)

## Borra una partida (para empezar una nueva en ese lugar). Responde con save_deleted.
func delete_save(slot: int) -> void:
	var http_request := HTTPRequest.new()
	add_child(http_request)
	http_request.timeout = 15.0
	http_request.request_completed.connect(func(_result, response_code, _headers, _body):
		save_deleted.emit(response_code == 204 or response_code == 200)
		http_request.queue_free())
	http_request.request(base_url + "/saves/delete?slot=%d" % clampi(slot, 1, 3), _auth_headers(), HTTPClient.METHOD_POST, "{}")

# --- ELIMINAR LA CUENTA (lo exige Google Play) ---
# Borra el usuario y toda su partida en el servidor. Si sale bien, se olvida el token.
func delete_account() -> void:
	if jwt_token == "":
		account_deleted.emit(false, 401)
		return
	var http_request := HTTPRequest.new()
	add_child(http_request)
	http_request.timeout = 15.0
	http_request.request_completed.connect(func(_result, response_code, _headers, _body):
		var ok: bool = response_code == 200
		if ok:
			jwt_token = ""
		account_deleted.emit(ok, response_code)
		http_request.queue_free())
	http_request.request(base_url + "/account/delete", _auth_headers(), HTTPClient.METHOD_POST, "{}")
