class_name UIStyle
extends RefCounted

## Nombres de las variaciones del Theme (res://assets/ui/game_theme.tres) que el código
## elige según los datos. Los colores y formas se editan en el Theme, no acá.

const TYPE_BUTTON: Dictionary = {"basico": &"BtnBasico", "tecnica": &"BtnTecnica", "magia": &"BtnMagia"}
const TYPE_BUTTON_LOCKED: Dictionary = {"basico": &"BtnBasicoLocked", "tecnica": &"BtnTecnicaLocked", "magia": &"BtnMagiaLocked"}
const TYPE_BUTTON_DARK: Dictionary = {"basico": &"BtnBasicoDark", "tecnica": &"BtnTecnicaDark", "magia": &"BtnMagiaDark"}
const TYPE_LABEL: Dictionary = {"basico": &"LabelBasico", "tecnica": &"LabelTecnica", "magia": &"LabelMagia"}
const BRANCH_SUFFIX: Dictionary = {"guerrero": "Guerrero", "mago": "Mago", "asesino": "Asesino"}
const STAT_SUFFIX: Dictionary = {"fuerza": "Fuerza", "magia": "Mente", "mente": "Mente", "agilidad": "Agilidad"}

# Ej: UIStyle.branch("Panel", "mago") -> &"PanelMago"
static func branch(prefix: String, branch_id: String, fallback: StringName = &"") -> StringName:
	if BRANCH_SUFFIX.has(branch_id):
		return StringName(prefix + BRANCH_SUFFIX[branch_id])
	return fallback

static func stat(prefix: String, stat_id: String) -> StringName:
	return StringName(prefix + STAT_SUFFIX.get(stat_id, "Fuerza"))
