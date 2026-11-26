@tool
extends EditorPlugin

## Suma el plugin de Android al exportar (necesita "Usar compilación de Gradle").
## Trae dos singletons: GoogleSignIn (login nativo) y PlayUpdates (actualizaciones de Play).
## El .aar se arma con tools/android_plugin/build.sh.

var _export: AndroidExport

func _enter_tree() -> void:
	_export = AndroidExport.new()
	add_export_plugin(_export)

func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null

class AndroidExport extends EditorExportPlugin:
	func _get_name() -> String:
		return "GoogleSignIn"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["google_sign_in/bin/GoogleSignIn.aar"])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray([
			"androidx.credentials:credentials:1.3.0",
			"androidx.credentials:credentials-play-services-auth:1.3.0",
			"com.google.android.libraries.identity.googleid:googleid:1.1.1",
			# Actualizaciones dentro de la app (singleton PlayUpdates)
			"com.google.android.play:app-update:2.1.0",
		])
