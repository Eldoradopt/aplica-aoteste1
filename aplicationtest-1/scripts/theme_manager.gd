# theme_manager.gd
# Singleton global de temas claro e escuro — paleta premium com helpers de estilo.

extends Node

signal theme_changed(is_dark: bool)

var is_dark_mode: bool = true

# ─── PALETA ESCURA PREMIUM ────────────────────────────────────────────────────
const COLOR_DARK_BG      = Color("080d1a")
const COLOR_DARK_PANEL   = Color("101525")
const COLOR_DARK_CARD    = Color("18213a")
const COLOR_DARK_TEXT    = Color("e8eaf6")
const COLOR_DARK_MUTED   = Color("7986a8")
const COLOR_DARK_ACCENT  = Color("7c6ffc")
const COLOR_DARK_SUCCESS = Color("00e676")
const COLOR_DARK_DANGER  = Color("ff5252")
const COLOR_DARK_WARNING = Color("ffab40")
const COLOR_DARK_BORDER  = Color("222d4a")

# ─── PALETA CLARA PREMIUM ─────────────────────────────────────────────────────
const COLOR_LIGHT_BG      = Color("eef1f8")
const COLOR_LIGHT_PANEL   = Color("ffffff")
const COLOR_LIGHT_CARD    = Color("f5f7ff")
const COLOR_LIGHT_TEXT    = Color("1a1f36")
const COLOR_LIGHT_MUTED   = Color("5a6080")
const COLOR_LIGHT_ACCENT  = Color("5e50f9")
const COLOR_LIGHT_SUCCESS = Color("00a843")
const COLOR_LIGHT_DANGER  = Color("d32f2f")
const COLOR_LIGHT_WARNING = Color("e65100")
const COLOR_LIGHT_BORDER  = Color("d8deee")

func _ready() -> void:
	load_theme_preference()

func toggle_theme() -> void:
	is_dark_mode = !is_dark_mode
	save_theme_preference()
	theme_changed.emit(is_dark_mode)

# ─── GETTERS DE COR ──────────────────────────────────────────────────────────

func get_bg_color()      -> Color: return COLOR_DARK_BG      if is_dark_mode else COLOR_LIGHT_BG
func get_panel_color()   -> Color: return COLOR_DARK_PANEL   if is_dark_mode else COLOR_LIGHT_PANEL
func get_card_color()    -> Color: return COLOR_DARK_CARD    if is_dark_mode else COLOR_LIGHT_CARD
func get_text_color()    -> Color: return COLOR_DARK_TEXT     if is_dark_mode else COLOR_LIGHT_TEXT
func get_muted_color()   -> Color: return COLOR_DARK_MUTED   if is_dark_mode else COLOR_LIGHT_MUTED
func get_accent_color()  -> Color: return COLOR_DARK_ACCENT  if is_dark_mode else COLOR_LIGHT_ACCENT
func get_success_color() -> Color: return COLOR_DARK_SUCCESS if is_dark_mode else COLOR_LIGHT_SUCCESS
func get_danger_color()  -> Color: return COLOR_DARK_DANGER  if is_dark_mode else COLOR_LIGHT_DANGER
func get_warning_color() -> Color: return COLOR_DARK_WARNING if is_dark_mode else COLOR_LIGHT_WARNING
func get_border_color()  -> Color: return COLOR_DARK_BORDER  if is_dark_mode else COLOR_LIGHT_BORDER

# ─── HELPER BUILDERS ─────────────────────────────────────────────────────────

func make_panel_stylebox(radius: int = 12, margin: int = 15) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = get_panel_color()
	_set_radius(sb, radius)
	_set_margins(sb, margin)
	sb.border_width_left = 1; sb.border_width_right = 1
	sb.border_width_top  = 1; sb.border_width_bottom = 1
	sb.border_color = get_border_color()
	return sb

func make_card_stylebox(radius: int = 14, margin: int = 16) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = get_card_color()
	_set_radius(sb, radius)
	_set_margins(sb, margin)
	sb.shadow_size  = 8 if is_dark_mode else 4
	sb.shadow_color = Color(0, 0, 0, 0.25) if is_dark_mode else Color(0, 0, 0, 0.07)
	sb.border_width_left = 1; sb.border_width_right = 1
	sb.border_width_top  = 1; sb.border_width_bottom = 1
	sb.border_color = get_border_color()
	return sb

func make_input_stylebox(valid: bool = true) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = get_card_color()
	sb.border_width_bottom = 2
	sb.border_color = get_danger_color() if not valid else get_accent_color()
	sb.corner_radius_top_left    = 6; sb.corner_radius_top_right    = 6
	sb.corner_radius_bottom_left = 6; sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 8; sb.content_margin_right  = 8
	sb.content_margin_top  = 6; sb.content_margin_bottom = 6
	return sb

func make_button_stylebox(bg: Color = Color(), radius: int = 8) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg if bg != Color() else get_accent_color()
	_set_radius(sb, radius)
	sb.content_margin_left = 14; sb.content_margin_right  = 14
	sb.content_margin_top  = 8;  sb.content_margin_bottom = 8
	return sb

func make_accent_panel_stylebox(radius: int = 8, alpha: float = 0.12) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	var c = get_accent_color()
	sb.bg_color = Color(c.r, c.g, c.b, alpha)
	_set_radius(sb, radius)
	_set_margins(sb, 10)
	sb.border_width_left = 1; sb.border_width_right = 1
	sb.border_width_top  = 1; sb.border_width_bottom = 1
	sb.border_color = Color(c.r, c.g, c.b, 0.4)
	return sb

func make_success_panel_stylebox(radius: int = 8) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	var c = get_success_color()
	sb.bg_color = Color(c.r, c.g, c.b, 0.12)
	_set_radius(sb, radius)
	_set_margins(sb, 10)
	sb.border_width_bottom = 2; sb.border_color = c
	return sb

func make_danger_panel_stylebox(radius: int = 8) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	var c = get_danger_color()
	sb.bg_color = Color(c.r, c.g, c.b, 0.12)
	_set_radius(sb, radius)
	_set_margins(sb, 10)
	sb.border_width_bottom = 2; sb.border_color = c
	return sb

# ─── PRIVADOS ────────────────────────────────────────────────────────────────

func _set_radius(sb: StyleBoxFlat, r: int) -> void:
	sb.corner_radius_top_left    = r; sb.corner_radius_top_right    = r
	sb.corner_radius_bottom_left = r; sb.corner_radius_bottom_right = r

func _set_margins(sb: StyleBoxFlat, m: int) -> void:
	sb.content_margin_left = m; sb.content_margin_right  = m
	sb.content_margin_top  = m; sb.content_margin_bottom = m

# ─── PERSISTÊNCIA ────────────────────────────────────────────────────────────

func save_theme_preference() -> void:
	var file = FileAccess.open("user://theme_settings.dat", FileAccess.WRITE)
	if file:
		file.store_8(1 if is_dark_mode else 0)

func load_theme_preference() -> void:
	if FileAccess.file_exists("user://theme_settings.dat"):
		var file = FileAccess.open("user://theme_settings.dat", FileAccess.READ)
		if file:
			is_dark_mode = file.get_8() == 1
