# card.gd
# Card premium do Dashboard com animação Tween e barra de accent lateral.

extends PanelContainer

@onready var label_titulo: Label = $VBox/Titulo
@onready var label_valor:  Label = $VBox/Valor
@onready var label_detalhe: Label = $VBox/Detalhe

var valor_atual:    float  = 0.0
var casas_decimais: int    = 2
var eh_percentagem: bool   = false
var cor_accent:     Color  = Color("7c6ffc")

func _ready() -> void:
	custom_minimum_size = Vector2(180, 110)
	atualizar_tema()
	if get_node_or_null("/root/ThemeManager") != null:
		ThemeManager.theme_changed.connect(func(_d): atualizar_tema())

func configurar(titulo: String, valor_inicial: float, detalhe: String = "",
		e_pct: bool = false, accent: Color = Color()) -> void:
	label_titulo.text  = titulo
	label_detalhe.text = detalhe
	valor_atual        = valor_inicial
	eh_percentagem     = e_pct
	if accent != Color():
		cor_accent = accent
	_atualizar_label(valor_inicial)

func animar_para_valor(novo_valor: float) -> void:
	var tw = create_tween()
	tw.tween_method(_atualizar_label, valor_atual, novo_valor, 0.6)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	valor_atual = novo_valor

func _atualizar_label(val: float) -> void:
	if eh_percentagem:
		label_valor.text = Calculadora.formatar_percentagem(val, casas_decimais)
	else:
		label_valor.text = Calculadora.formatar_euro(val, casas_decimais)

func _draw() -> void:
	# Barra de accent no lado esquerdo do card
	var h = size.y
	draw_rect(Rect2(0, h * 0.2, 3, h * 0.6), cor_accent)

func atualizar_tema() -> void:
	if get_node_or_null("/root/ThemeManager") == null:
		return
	var sb = ThemeManager.make_card_stylebox(14, 16)
	add_theme_stylebox_override("panel", sb)

	var cor_txt    = ThemeManager.get_text_color()
	var cor_muted  = ThemeManager.get_muted_color()
	label_titulo.add_theme_color_override("font_color", cor_muted)
	label_titulo.add_theme_font_size_override("font_size", 11)
	label_valor.add_theme_color_override("font_color", cor_accent)
	label_valor.add_theme_font_size_override("font_size", 22)
	label_detalhe.add_theme_color_override("font_color", cor_muted)
	label_detalhe.add_theme_font_size_override("font_size", 10)
	queue_redraw()
