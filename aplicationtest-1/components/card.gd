# card.gd
# Elemento moderno de Dashboard para exibir métricas com animações de Tween.

extends PanelContainer

@onready var label_titulo: Label = $VBox/Titulo
@onready var label_valor: Label = $VBox/Valor
@onready var label_detalhe: Label = $VBox/Detalhe

var valor_atual: float = 0.0
var prefixo: String = "€"
var sufixo: String = ""
var casas_decimais: int = 2
var eh_percentagem: bool = false

func _ready() -> void:
	# Configura estilos iniciais premium
	custom_minimum_size = Vector2(180, 100)
	atualizar_tema()
	if get_node_or_null("/root/ThemeManager") != null:
		ThemeManager.theme_changed.connect(func(_is_dark): atualizar_tema())

func configurar(titulo: String, valor_inicial: float, detalhe: String = "", e_pct: bool = false) -> void:
	label_titulo.text = titulo
	valor_atual = valor_inicial
	eh_percentagem = e_pct
	if eh_percentagem:
		prefixo = ""
		sufixo = "%"
	else:
		prefixo = "€"
		sufixo = ""
	
	label_detalhe.text = detalhe
	atualizar_label_valor(valor_inicial)

func animar_para_valor(novo_valor: float) -> void:
	var tween = create_tween()
	# Transição suave para um novo valor monetário ou percentual
	tween.tween_method(atualizar_label_valor, valor_atual, novo_valor, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	valor_atual = novo_valor

func atualizar_label_valor(val: float) -> void:
	if eh_percentagem:
		label_valor.text = Calculadora.formatar_percentagem(val, casas_decimais)
	else:
		label_valor.text = Calculadora.formatar_euro(val, casas_decimais)

func atualizar_tema() -> void:
	var is_dark = true
	if get_node_or_null("/root/ThemeManager") != null:
		is_dark = ThemeManager.is_dark_mode
		
	# Estilo customizado do painel
	var sb = StyleBoxFlat.new()
	sb.bg_color = ThemeManager.get_panel_color()
	sb.corner_radius_top_left = 12
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12
	sb.corner_radius_bottom_right = 12
	sb.shadow_size = 4
	sb.shadow_color = Color(0, 0, 0, 0.15) if is_dark else Color(0, 0, 0, 0.05)
	
	add_theme_stylebox_override("panel", sb)
	
	# Cores de fontes
	var cor_txt = ThemeManager.get_text_color()
	var cor_accent = ThemeManager.get_accent_color()
	
	label_titulo.add_theme_color_override("font_color", cor_txt.darkened(0.2) if not is_dark else cor_txt.lightened(0.2))
	label_valor.add_theme_color_override("font_color", cor_accent)
	label_detalhe.add_theme_color_override("font_color", cor_txt.darkened(0.4) if not is_dark else cor_txt.lightened(0.4))
