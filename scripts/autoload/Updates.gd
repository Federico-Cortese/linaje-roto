extends Node

## Versiones nuevas del juego (autoload "Updates"). Solo hace algo en Android (plugin PlayUpdates).
##  - Versión mínima: el server dice cuál es (/api/version, MIN_VERSION_CODE). Si la instalada es
##    más vieja, no se puede jugar hasta actualizar.
##  - Versión nueva normal: el aviso de Google Play; se descarga mientras jugás y después se
##    reinicia el juego con ella (aunque ya estés en una partida: por eso vive en un autoload).

var _plugin: Object = null
var _http: HTTPRequest

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	_http.timeout = 10.0
	add_child(_http)
	if Engine.has_singleton("PlayUpdates"):
		_plugin = Engine.get_singleton("PlayUpdates")
		_plugin.connect("update_checked", _on_update_checked)
		_plugin.connect("update_downloaded", _on_update_downloaded)
		_plugin.connect("update_failed", func(msg: String): push_warning("Actualización de Play: " + msg))

## Al abrir el juego. Devuelve true si esta versión ya no sirve (y deja el aviso en pantalla).
func check_at_startup() -> bool:
	if _plugin == null:
		return false
	if await _version_is_too_old():
		return true
	_plugin.call("checkForUpdate")
	return false

func _version_is_too_old() -> bool:
	var mine := int(_plugin.call("getVersionCode"))
	if mine <= 0 or _http.request("%s/version" % APIService.base_url) != OK:
		return false
	var res: Array = await _http.request_completed
	var data = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8()) if res[1] == 200 else null
	if not data is Dictionary or mine >= int(data.get("min_version_code", 0)):
		return false
	_force_update.call_deferred(str(data.get("message", "")))
	return true

func _force_update(message: String) -> void:
	if message == "":
		message = "Hay una versión nueva del juego y la que tenés ya no funciona. Actualizala desde Google Play para seguir jugando."
	while true:
		await Dialog.ask("Linaje Roto", message, ["Actualizar"])
		_plugin.call("openStore")
		await get_tree().create_timer(1.0).timeout

func _on_update_checked(available: bool, _version_code: int) -> void:
	if not available:
		return
	var choice: int = await Dialog.ask("Linaje Roto", "¡Hay una versión nueva de Linaje Roto! Se descarga mientras jugás y, cuando esté lista, se reinicia el juego.", ["Actualizar", "Más tarde"])
	if choice == 0:
		_plugin.call("startUpdate")

func _on_update_downloaded() -> void:
	var choice: int = await Dialog.ask("Linaje Roto", "La actualización ya se descargó. ¿Reiniciamos el juego para usarla?", ["Reiniciar", "Después"])
	if choice != 0:
		return
	# Si estás en el mundo, se guarda la partida antes de reiniciar
	var scene := get_tree().current_scene
	if scene and scene.scene_file_path.contains("/maps/"):
		GameFlow.save_game(EncounterManager.last_player_position)
		await get_tree().create_timer(1.5).timeout
	_plugin.call("completeUpdate")
