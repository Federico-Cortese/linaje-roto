class_name UITheme
extends RefCounted

## Estilos compartidos para la UI (botones grandes y redondeados, pensados para pantallas táctiles).

const PANEL_BG := Color("#1e1b2e")
const PANEL_BORDER := Color("#3d3760")
const TEXT := Color("#f4f1ff")
const TEXT_SOFT := Color("#b9b3d6")
const GOLD := Color("#f2c14e")

# Colores por función
const INVENTORY := Color("#b8732e")
const SKILLS := Color("#7a4fc9")
const SAVE := Color("#3f9a4f")
const ATTACK := Color("#c94a40")
const ITEM := Color("#2f8f86")
const FLEE := Color("#5b5f73")
const LOCKED := Color("#3a3848")

# Colores por tipo de habilidad (la técnica comparte el naranja de la barra de PT)
const TYPE_COLORS := {
	"basico": Color("#6b6b80"),
	"tecnica": Color("#e08a1e"),
	"magia": Color("#3a6fd8"),
}

# Colores por rama
const BRANCH_COLORS := {
	"guerrero": Color("#d0583c"),
	"mago": Color("#4f7fe0"),
	"asesino": Color("#5fae5a"),
}

static func make_box(bg: Color, radius: int = 14, border: Color = Color(0, 0, 0, 0), border_width: int = 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(radius)
	if border_width > 0:
		box.border_color = border
		box.set_border_width_all(border_width)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	box.anti_aliasing = true
	return box

static func make_panel(bg: Color = PANEL_BG, border: Color = PANEL_BORDER, radius: int = 18) -> StyleBoxFlat:
	var box := make_box(bg, radius, border, 2)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 14
	box.content_margin_bottom = 14
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 8
	return box

# Botón "con relieve": borde inferior más oscuro que se hunde al presionar.
static func style_button(btn: Button, color: Color, font_size: int = 0, highlight: Color = Color(0, 0, 0, 0)) -> void:
	var normal := make_box(color, 14)
	normal.border_color = color.darkened(0.4)
	normal.border_width_bottom = 5
	if highlight.a > 0.0:
		normal.border_color = highlight
		normal.set_border_width_all(3)
		normal.border_width_bottom = 5

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = color.lightened(0.12)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = color.darkened(0.15)
	pressed.border_width_bottom = 1
	pressed.content_margin_top = 12

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = color.darkened(0.55)
	disabled.border_color = color.darkened(0.7)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("hover_pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	btn.add_theme_color_override("font_color", TEXT)
	btn.add_theme_color_override("font_hover_color", TEXT)
	btn.add_theme_color_override("font_pressed_color", TEXT)
	btn.add_theme_color_override("font_disabled_color", TEXT_SOFT.darkened(0.3))
	btn.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	btn.add_theme_constant_override("outline_size", 4)
	if font_size > 0:
		btn.add_theme_font_size_override("font_size", font_size)

static func style_label(label: Label, font_size: int = 16, color: Color = TEXT) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
