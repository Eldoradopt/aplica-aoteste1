# dashboard.gd
# Painel principal contendo 8 cartões grandes animados e resumo gráfico rápido.

extends MarginContainer

@onready var grid_cards: GridContainer = $VBox/GridCards
@onready var card_val_total = $VBox/GridCards/CardValTotal
@onready var card_total_inv = $VBox/GridCards/CardTotalInv
@onready var card_juros_gen = $VBox/GridCards/CardJurosGen
@onready var card_lucro_liq = $VBox/GridCards/CardLucroLiq
@onready var card_impostos_pag = $VBox/GridCards/CardImpostosPag
@onready var card_rend_diario = $VBox/GridCards/CardRendDiario
@onready var card_rend_mensal = $VBox/GridCards/CardRendMensal
@onready var card_rend_anual = $VBox/GridCards/CardRendAnual

@onready var label_quick_summary = $VBox/QuickSummaryPanel/LabelQuick

func _ready() -> void:
	custom_minimum_size = Vector2(400, 300)
	inicializar_cartoes()
	atualizar_tema()
	if get_node_or_null("/root/ThemeManager") != null:
		ThemeManager.theme_changed.connect(func(_is_dark): atualizar_tema())

func inicializar_cartoes() -> void:
	card_val_total.configurar("Valor Total", 0.0, "Património Bruto acumulado")
	card_total_inv.configurar("Total Investido", 0.0, "Total de depósitos e capital")
	card_juros_gen.configurar("Juros Gerados", 0.0, "Juros brutos obtidos")
	card_lucro_liq.configurar("Lucro Líquido", 0.0, "Lucro total após impostos")
	card_impostos_pag.configurar("Impostos Pagos", 0.0, "Imposto retido na fonte")
	card_rend_diario.configurar("Rendimento Diário", 0.0, "Rendimento passivo diário médio")
	card_rend_mensal.configurar("Rendimento Mensal", 0.0, "Rendimento passivo mensal médio")
	card_rend_anual.configurar("Rendimento Anual", 0.0, "Rendimento passivo anual médio")

func atualizar_dashboard(res: Calculadora.ResultadoInvestimento) -> void:
	# Anima cartões para os novos valores calculados
	card_val_total.animar_para_valor(res.valor_bruto)
	card_total_inv.animar_para_valor(res.total_investido)
	card_juros_gen.animar_para_valor(res.juros_brutos)
	card_lucro_liq.animar_para_valor(res.lucro_liquido)
	card_impostos_pag.animar_para_valor(res.imposto_pago)
	card_rend_diario.animar_para_valor(res.rendimento_diario)
	card_rend_mensal.animar_para_valor(res.rendimento_mensal)
	card_rend_anual.animar_para_valor(res.rendimento_anual)
	
	# Sumário em texto rápido
	var anos = res.evolucao_mensal.size() / 12.0
	label_quick_summary.text = "Em %.1f anos, investindo um capital inicial de %s e contribuições mensais, obteve um ganho real ajustado pela inflação de %s." % [
		anos,
		Calculadora.formatar_euro(res.capital_inicial),
		Calculadora.formatar_euro(res.valor_real)
	]

func atualizar_tema() -> void:
	var is_dark = true
	if get_node_or_null("/root/ThemeManager") != null:
		is_dark = ThemeManager.is_dark_mode
	
	var cor_txt = ThemeManager.get_text_color()
	label_quick_summary.add_theme_color_override("font_color", cor_txt)
	
	# Estilo para o painel de sumário rápido
	var sb = StyleBoxFlat.new()
	sb.bg_color = ThemeManager.get_panel_color()
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	$VBox/QuickSummaryPanel.add_theme_stylebox_override("panel", sb)
