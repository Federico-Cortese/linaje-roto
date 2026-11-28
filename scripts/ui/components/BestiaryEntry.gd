extends Button

## Fila del bestiario: sprite del enemigo, nombre (o ??? si nunca lo venciste) y victorias.

signal entry_pressed(enemy_id: String)

@onready var item_icon: TextureRect = %ItemIcon
@onready var item_name: Label = %ItemName
@onready var diff_label: Label = %DiffLabel
@onready var selected_frame: Panel = %SelectedFrame

var enemy_id: String = ""

func _ready() -> void:
	pressed.connect(func(): entry_pressed.emit(enemy_id))

func setup(data: Dictionary, kills: int, mastered: bool) -> void:
	enemy_id = str(data.get("id", ""))
	item_icon.texture = first_frame(enemy_id)
	var known := kills > 0
	item_icon.modulate = Color.WHITE if known else Color(0, 0, 0, 0.75)
	item_name.text = str(data.get("name", enemy_id)) if known else "???"
	if not known:
		diff_label.text = "Sin registrar"
		diff_label.theme_type_variation = &"LabelSoft"
	elif mastered:
		diff_label.text = "Dominado  ·  %d victorias" % kills
		diff_label.theme_type_variation = &"LabelGold"
	else:
		diff_label.text = "%d / %d victorias" % [kills, maxi(1, int(data.get("mastery_kills", 10)))]
		diff_label.theme_type_variation = &"LabelSoft"
	UIStyle.fit_row(self, 64.0)

func set_selected(is_selected: bool) -> void:
	selected_frame.visible = is_selected

# Primer cuadro de la hoja del enemigo (assets/art/battle/enemy_<id>.png, 2 cuadros)
static func first_frame(id: String) -> Texture2D:
	var path := "res://assets/art/battle/enemy_%s.png" % id
	if not ResourceLoader.exists(path):
		path = "res://assets/art/battle/enemy_slime.png"
	var tex: Texture2D = load(path)
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(0, 0, tex.get_width() / 2, tex.get_height())
	return atlas
