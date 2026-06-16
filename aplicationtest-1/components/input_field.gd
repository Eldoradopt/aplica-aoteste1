# input_field.gd
# Campo numérico reutilizável com validação, clamping e feedback visual.

extends HBoxContainer

signal value_changed(value: float)

@onready var label:     Label    = $Label
@onready var line_edit: LineEdit = $LineEdit

@export var label_text:    String = "Valor:"
@export var default_value: float  = 1000.0
@export var suffix:        String = "€"
@export var step:          float  = 1.0
@export var min_value:     float  = 0.0
@export var max_value:     float  = 1e12

var value: float = 0.0

func _ready() -> void:
	label.text = label_text
	value       = default_value
	line_edit.text = _fmt(default_value)
	line_edit.text_submitted.connect(_on_text_submitted)
	line_edit.focus_exited.connect(_on_focus_exited)
	line_edit.text_changed.connect(_on_text_changed)
	atualizar_tema()
	if get_node_or_null("/root/ThemeManager") != null:
		ThemeManager.theme_changed.connect(func(_d): atualizar_tema())

# ─── FORMATAÇÃO ──────────────────────────────────────────────────────────────

func _fmt(val: float) -> String:
	if val == floorf(val) and val < 1e9:
		return str(int(val))
	return "%.2f" % val

# ─── API PÚBLICA ─────────────────────────────────────────────────────────────

func set_val(val: float) -> void:
	value = clampf(val, min_value, max_value)
	line_edit.text = _fmt(value)
	_apply_style(true)
	value_changed.emit(value)

# ─── EVENTOS ─────────────────────────────────────────────────────────────────

func _on_text_changed(_t: String) -> void:
	# Feedback visual imediato enquanto escreve
	var norm = line_edit.text.replace(",", ".")
	_apply_style(norm.is_valid_float() or norm.is_empty())

func _on_text_submitted(new_text: String) -> void:
	_parse_and_apply(new_text)

func _on_focus_exited() -> void:
	_parse_and_apply(line_edit.text)

func _parse_and_apply(text: String) -> void:
	var norm = text.replace(",", ".")
	if norm.is_valid_float():
		var clamped = clampf(norm.to_float(), min_value, max_value)
		line_edit.text = _fmt(clamped)
		_apply_style(true)
		if clamped != value:
			value = clamped
			value_changed.emit(value)
	else:
		# Reverte para o último valor válido com borda de erro momentânea
		_apply_style(false)
		await get_tree().create_timer(0.6).timeout
		line_edit.text = _fmt(value)
		_apply_style(true)

# ─── TEMA ────────────────────────────────────────────────────────────────────

func _apply_style(valid: bool) -> void:
	if get_node_or_null("/root/ThemeManager") == null:
		return
	var sb = ThemeManager.make_input_stylebox(valid)
	line_edit.add_theme_stylebox_override("normal", sb)
	line_edit.add_theme_stylebox_override("focus",  sb)

func atualizar_tema() -> void:
	if get_node_or_null("/root/ThemeManager") == null:
		return
	label.add_theme_color_override("font_color", ThemeManager.get_text_color())
	line_edit.add_theme_color_override("font_color", ThemeManager.get_text_color())
	_apply_style(true)
