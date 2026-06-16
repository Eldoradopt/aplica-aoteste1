# dashboard.gd
# Dashboard principal com 8 cartões animados e mini-gráfico de rendimento mensal.

extends MarginContainer

@onready var grid_cards:       GridContainer  = $VBox/GridCards
@onready var card_val_total    = $VBox/GridCards/CardValTotal
@onready var card_total_inv    = $VBox/GridCards/CardTotalInv
@onready var card_juros_gen    = $VBox/GridCards/CardJurosGen
@onready var card_lucro_liq    = $VBox/GridCards/CardLucroLiq
@onready var card_impostos_pag = $VBox/GridCards/CardImpostosPag
@onready var card_rend_diario  = $VBox/GridCards/CardRendDiario
@onready var card_rend_mensal  = $VBox/GridCards/CardRendMensal
@onready var card_rend_anual   = $VBox/GridCards/CardRendAnual
@onready var label_quick:      Label          = $VBox/QuickSummaryPanel/LabelQuick
@onready var panel_grafico:    PanelContainer = $VBox/PanelMiniGrafico

var grafico_mini: Control

func _ready() -> void:
	custom_minimum_size = Vector2(400, 300)

	# Mini-gráfico de rendimento mensal
	grafico_mini = preload("res://scripts/grafico.gd").new()
	grafico_mini.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grafico_mini.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	# Mostra só valor total por defeito
	grafico_mini.chaves_linhas = ["total", "liquido"]
	grafico_mini.nomes_linhas  = {"total": "Valor Total", "liquido": "Valor Líquido"}
	grafico_mini.cores_linhas  = {"total": Color("7c6ffc"), "liquido": Color("29b6f6")}
	grafico_mini.visibilidade_linhas = {"total": true, "liquido": true}
	panel_grafico.add_child(grafico_mini)

	_inicializar_cartoes()
	atualizar_tema()
	if get_node_or_null("/root/ThemeManager") != null:
		ThemeManager.theme_changed.connect(func(_d): atualizar_tema())

func _inicializar_cartoes() -> void:
	card_val_total.configurar("Valor Total",       0.0, "Património Bruto",          false, Color("7c6ffc"))
	card_total_inv.configurar("Total Investido",   0.0, "Capital + Depósitos",       false, Color("00e676"))
	card_juros_gen.configurar("Juros Gerados",     0.0, "Juros brutos acumulados",   false, Color("ffab40"))
	card_lucro_liq.configurar("Lucro Líquido",     0.0, "Após dedução de impostos",  false, Color("29b6f6"))
	card_impostos_pag.configurar("Impostos Pagos", 0.0, "Imposto retido na fonte",   false, Color("ff5252"))
	card_rend_diario.configurar("Rend. Diário",    0.0, "Rendimento passivo diário", false, Color("7c6ffc"))
	card_rend_mensal.configurar("Rend. Mensal",    0.0, "Rendimento passivo mensal", false, Color("00e676"))
	card_rend_anual.configurar("Rend. Anual",      0.0, "Rendimento passivo anual",  false, Color("ffab40"))

func atualizar_dashboard(res: Calculadora.ResultadoInvestimento) -> void:
	card_val_total.animar_para_valor(res.valor_bruto)
	card_total_inv.animar_para_valor(res.total_investido)
	card_juros_gen.animar_para_valor(res.juros_brutos)
	card_lucro_liq.animar_para_valor(res.lucro_liquido)
	card_impostos_pag.animar_para_valor(res.imposto_pago)
	card_rend_diario.animar_para_valor(res.rendimento_diario)
	card_rend_mensal.animar_para_valor(res.rendimento_mensal)
	card_rend_anual.animar_para_valor(res.rendimento_anual)

	var anos = res.evolucao_mensal.size() / 12.0
	label_quick.text = (
		"Em %.1f anos, com um capital inicial de %s e contribuições mensais de %s, " +
		"acumulou um valor líquido de %s (valor real ajustado pela inflação: %s)."
	) % [
		anos,
		Calculadora.formatar_euro(res.capital_inicial),
		Calculadora.formatar_euro(res.depositos_mensais_total / maxf(anos * 12, 1)),
		Calculadora.formatar_euro(res.valor_liquido),
		Calculadora.formatar_euro(res.valor_real)
	]

	# Atualiza mini-gráfico com evolução mensal
	grafico_mini.atualizar_dados(res.evolucao_mensal, ["total", "liquido"])

func atualizar_tema() -> void:
	if get_node_or_null("/root/ThemeManager") == null:
		return
	label_quick.add_theme_color_override("font_color", ThemeManager.get_muted_color())
	label_quick.add_theme_font_size_override("font_size", 12)

	var sb_summary = ThemeManager.make_panel_stylebox(8, 12)
	$VBox/QuickSummaryPanel.add_theme_stylebox_override("panel", sb_summary)

	var sb_graf = ThemeManager.make_panel_stylebox(10, 0)
	panel_grafico.add_theme_stylebox_override("panel", sb_graf)

	var lbl_graf = $VBox/LabelMiniGrafico
	if lbl_graf:
		lbl_graf.add_theme_color_override("font_color", ThemeManager.get_muted_color())
