class_name UIStyle
extends RefCounted

## Nombres de las variaciones del Theme (res://assets/ui/game_theme.tres) que el código
## elige según los datos. Los colores y formas se editan en el Theme, no acá.

const TYPE_BUTTON: Dictionary = {"basico": &"BtnBasico", "tecnica": &"BtnTecnica", "magia": &"BtnMagia"}
const TYPE_BUTTON_LOCKED: Dictionary = {"basico": &"BtnBasicoLocked", "tecnica": &"BtnTecnicaLocked", "magia": &"BtnMagiaLocked"}
const TYPE_BUTTON_DARK: Dictionary = {"basico": &"BtnBasicoDark", "tecnica": &"BtnTecnicaDark", "magia": &"BtnMagiaDark"}
const TYPE_LABEL: Dictionary = {"basico": &"LabelBasico", "tecnica": &"LabelTecnica", "magia": &"LabelMagia"}
const BRANCH_SUFFIX: Dictionary = {"guerrero": "Guerrero", "mago": "Mago", "asesino": "Asesino"}
## Color de las líneas del árbol de cada rama
const BRANCH_COLORS: Dictionary = {"guerrero": Color(0.95, 0.55, 0.3), "mago": Color(0.45, 0.6, 1.0), "asesino": Color(0.45, 0.85, 0.5)}
const STAT_SUFFIX: Dictionary = {"fuerza": "Fuerza", "magia": "Mente", "mente": "Mente", "agilidad": "Agilidad"}

# Ej: UIStyle.branch("Panel", "mago") -> &"PanelMago"
static func branch(prefix: String, branch_id: String, fallback: StringName = &"") -> StringName:
	if BRANCH_SUFFIX.has(branch_id):
		return StringName(prefix + BRANCH_SUFFIX[branch_id])
	return fallback

static func stat(prefix: String, stat_id: String) -> StringName:
	return StringName(prefix + STAT_SUFFIX.get(stat_id, "Fuerza"))

## Las filas de las listas son botones con contenido adentro (Margin): el botón no crece solo,
## así que si el texto ocupa más, se pisaba con la fila de abajo. Esto lo agranda a lo que mide.
## Los textos largos se cortan con "…" en vez de pisar el precio o el ícono.
static func fit_row(row: Control, min_height: float) -> void:
	var margin := row.get_node_or_null("Margin") as Control
	if margin == null:
		return
	for label in margin.find_children("*", "Label", true, false):
		(label as Label).clip_text = true
		(label as Label).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if (label as Label).size_flags_horizontal & Control.SIZE_EXPAND == 0 and label.get_parent() is VBoxContainer:
			(label as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size.y = maxf(min_height, margin.get_combined_minimum_size().y)
