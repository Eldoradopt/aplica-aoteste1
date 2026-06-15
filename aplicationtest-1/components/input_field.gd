# input_field.gd
# Elemento reutilizável de entrada numérica estilizado.

extends HBoxContainer

signal value_changed(value: float)

@onready var label: Label = $Label
@onready var line_edit: LineEdit = $LineEdit

@export var label_text: String = "Valor:"
@export var default_value: float = 1000.0
@export var suffix: String = "€"
@export var step: float = 1.0

var value: float = 0.0

func _ready() -> void:
	label.text = label_text
	value = default_value
	line_edit.text = str(default_value)
	line_edit.text_submitted.connect(_on_text_submitted)
	line_edit.focus_exited.connect(_on_focus_exited)
	atualizar_tema()
	if get_node_or_null("/root/ThemeManager") != null:
		ThemeManager.theme_changed.connect(func(_is_dark): atualizar_tema())

func set_val(val: float) -> void:
	value = val
	line_edit.text = str(val)
	value_changed.emit(value)

func _on_text_submitted(new_text: String) -> void:
	var val = new_text.to_float()
	if val != value:
		value = val
		value_changed.emit(value)

func _on_focus_exited() -> void:
	var val = line_edit.text.to_float()
	if val != value:
		value = val
		value_changed.emit(value)

func atualizar_tema() -> void:
	var is_dark = true
	if get_node_or_null("/root/ThemeManager") != null:
		is_dark = ThemeManager.is_dark_mode
		
	var cor_txt = ThemeManager.get_text_color()
	label.add_theme_color_override("font_color", cor_txt)
	
	# Estilo do LineEdit
	var sb = StyleBoxFlat.new()
	sb.bg_color = ThemeManager.get_panel_color().lightened(0.05) if is_dark else ThemeManager.get_panel_color().darkened(0.05)
	sb.border_width_bottom = 2
	sb.border_color = ThemeManager.get_accent_color()
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	
	line_edit.add_theme_stylebox_override("normal", sb)
	line_edit.add_theme_stylebox_override("focus", sb)
	line_edit.add_theme_color_override("font_color", cor_txt)
