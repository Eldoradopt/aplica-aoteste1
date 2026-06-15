# theme_manager.gd
# Gerenciamento global de temas claro e escuro.
# Altera as cores de background e texto de forma dinâmica.

extends Node

signal theme_changed(is_dark: bool)

var is_dark_mode: bool = true

const COLOR_DARK_BG = Color("0d1b2a")      # Fundo escuro premium
const COLOR_DARK_PANEL = Color("1b263b")   # Painel escuro
const COLOR_DARK_TEXT = Color("e0e1dd")    # Texto claro
const COLOR_DARK_ACCENT = Color("6c63ff")  # Accent violeta

const COLOR_LIGHT_BG = Color("f4f5f7")     # Fundo claro
const COLOR_LIGHT_PANEL = Color("ffffff")  # Painel claro
const COLOR_LIGHT_TEXT = Color("2b2d42")   # Texto escuro
const COLOR_LIGHT_ACCENT = Color("5e50f9") # Accent claro

func _ready() -> void:
	# Carrega a preferência guardada
	load_theme_preference()

func toggle_theme() -> void:
	is_dark_mode = !is_dark_mode
	save_theme_preference()
	theme_changed.emit(is_dark_mode)

func get_bg_color() -> Color:
	return COLOR_DARK_BG if is_dark_mode else COLOR_LIGHT_BG

func get_panel_color() -> Color:
	return COLOR_DARK_PANEL if is_dark_mode else COLOR_LIGHT_PANEL

func get_text_color() -> Color:
	return COLOR_DARK_TEXT if is_dark_mode else COLOR_LIGHT_TEXT

func get_accent_color() -> Color:
	return COLOR_DARK_ACCENT if is_dark_mode else COLOR_LIGHT_ACCENT

func save_theme_preference() -> void:
	var file = FileAccess.open("user://theme_settings.dat", FileAccess.WRITE)
	if file:
		file.store_8(1 if is_dark_mode else 0)

func load_theme_preference() -> void:
	if FileAccess.file_exists("user://theme_settings.dat"):
		var file = FileAccess.open("user://theme_settings.dat", FileAccess.READ)
		if file:
			is_dark_mode = file.get_8() == 1
