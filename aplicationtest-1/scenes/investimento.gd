# investimento.gd
# Painel de Investimento.
# Contém formulário com inputs, tabela com o histórico de ganhos diários detalhados ano a ano,
# controlo de depósitos extraordinários opcionais e exportação de CSV.

extends MarginContainer

signal calculo_atualizado(resultado: Calculadora.ResultadoInvestimento)

@onready var input_cap_inicial = $HSplit/FormPanel/VBox/InputCapInicial
@onready var input_mensal = $HSplit/FormPanel/VBox/InputMensal
@onready var input_taxa_juro = $HSplit/FormPanel/VBox/InputTaxaJuro
@onready var input_periodo = $HSplit/FormPanel/VBox/InputPeriodo
@onready var input_imposto = $HSplit/FormPanel/VBox/InputImposto
@onready var input_inflacao = $HSplit/FormPanel/VBox/InputInflacao

@onready var opt_periodo_tipo: OptionButton = $HSplit/FormPanel/VBox/HBoxPeriodo/OptPeriodoTipo
@onready var list_depositos_extra: ItemList = $HSplit/FormPanel/VBox/ListDepositosExtra
@onready var input_extra_mes = $HSplit/FormPanel/VBox/HBoxExtra/InputExtraMes
@onready var input_extra_valor = $HSplit/FormPanel/VBox/HBoxExtra/InputExtraValor
@onready var btn_add_extra: Button = $HSplit/FormPanel/VBox/HBoxExtra/BtnAddExtra

@onready var tree_historico_ganhos: Tree = $HSplit/VisualPanel/VBox/TreeHistorico
@onready var panel_grafico_container: PanelContainer = $HSplit/VisualPanel/VBox/PanelGrafico
@onready var btn_export_csv: Button = $HSplit/VisualPanel/VBox/HBoxAcoes/BtnExportCSV
@onready var label_status_export: Label = $HSplit/VisualPanel/VBox/HBoxAcoes/LabelStatusExport

# Controlos de visibilidade das linhas do gráfico
@onready var check_total = $HSplit/VisualPanel/VBox/HBoxVisibilidade/CheckTotal
@onready var check_capital = $HSplit/VisualPanel/VBox/HBoxVisibilidade/CheckCapital
@onready var check_juros = $HSplit/VisualPanel/VBox/HBoxVisibilidade/CheckJuros
@onready var check_liquido = $HSplit/VisualPanel/VBox/HBoxVisibilidade/CheckLiquido
@onready var check_real = $HSplit/VisualPanel/VBox/HBoxVisibilidade/CheckReal

var grafico: Control
var resultado_atual: Calculadora.ResultadoInvestimento
var depositos_extras: Array = []

func _ready() -> void:
	# Instancia o gráfico manualmente para maior robustez
	grafico = load("res://scripts/grafico.gd").new()
	grafico.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grafico.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_grafico_container.add_child(grafico)
	
	# Configurar OptionButton de período
	opt_periodo_tipo.add_item("Anos")
	opt_periodo_tipo.add_item("Meses")
	opt_periodo_tipo.selected = 0
	
	# Sinais dos inputs
	input_cap_inicial.value_changed.connect(func(_v): _recalcular())
	input_mensal.value_changed.connect(func(_v): _recalcular())
	input_taxa_juro.value_changed.connect(func(_v): _recalcular())
	input_periodo.value_changed.connect(func(_v): _recalcular())
	input_imposto.value_changed.connect(func(_v): _recalcular())
	input_inflacao.value_changed.connect(func(_v): _recalcular())
	opt_periodo_tipo.item_selected.connect(func(_idx): _recalcular())
	
	# Depósitos extra
	btn_add_extra.pressed.connect(_adicionar_deposito_extra)
	list_depositos_extra.item_clicked.connect(_remover_deposito_extra)
	
	# Visibilidade do gráfico
	check_total.toggled.connect(func(v): grafico.set_visibilidade_linha("total", v))
	check_capital.toggled.connect(func(v): grafico.set_visibilidade_linha("capital", v))
	check_juros.toggled.connect(func(v): grafico.set_visibilidade_linha("juros", v))
	check_liquido.toggled.connect(func(v): grafico.set_visibilidade_linha("liquido", v))
	check_real.toggled.connect(func(v): grafico.set_visibilidade_linha("real", v))

	btn_export_csv.pressed.connect(_exportar_csv)
	
	# Inicialização da Tree
	tree_historico_ganhos.columns = 4
	tree_historico_ganhos.set_column_title(0, "Ano")
	tree_historico_ganhos.set_column_title(1, "Total")
	tree_historico_ganhos.set_column_title(2, "Rend. Mensal")
	tree_historico_ganhos.set_column_title(3, "Rend. Diário")
	tree_historico_ganhos.column_titles_visible = true

	# Carregar dados padrão de forma elegante
	input_cap_inicial.set_val(10000.0)
	input_mensal.set_val(250.0)
	input_taxa_juro.set_val(8.0)
	input_periodo.set_val(10.0)
	input_imposto.set_val(28.0)
	input_inflacao.set_val(2.0)
	
	atualizar_tema()
	if get_node_or_null("/root/ThemeManager") != null:
		ThemeManager.theme_changed.connect(func(_is_dark): atualizar_tema())

func _recalcular() -> void:
	var cap = input_cap_inicial.value
	var mens = input_mensal.value
	var taxa = input_taxa_juro.value
	var per_val = int(input_periodo.value)
	var imp = input_imposto.value
	var inf = input_inflacao.value
	
	var meses = per_val
	if opt_periodo_tipo.selected == 0: # Anos
		meses = per_val * 12
		
	if meses <= 0:
		return
		
	resultado_atual = Calculadora.calcular_investimento(cap, mens, taxa, meses, imp, inf, depositos_extras)
	
	# Atualizar o gráfico
	grafico.atualizar_dados(resultado_atual.evolucao_mensal)
	
	# Atualizar tabela Tree de evolução dos ganhos
	_atualizar_tabela_tree()
	
	# Propaga o cálculo para o dashboard e cenários
	calculo_atualizado.emit(resultado_atual)

func _adicionar_deposito_extra() -> void:
	var mes = int(input_extra_mes.value)
	var valor = input_extra_valor.value
	if mes > 0 and valor > 0.0:
		depositos_extras.append({"mes": mes, "valor": valor})
		depositos_extras.sort_custom(func(a, b): return a["mes"] < b["mes"])
		_atualizar_lista_extras()
		_recalcular()

func _remover_deposito_extra(idx: int, _at_position: Vector2, _mouse_button_index: int) -> void:
	depositos_extras.remove_at(idx)
	_atualizar_lista_extras()
	_recalcular()

func _atualizar_lista_extras() -> void:
	list_depositos_extra.clear()
	for extra in depositos_extras:
		list_depositos_extra.add_item("Mês %d: %s" % [extra["mes"], Calculadora.formatar_euro(extra["valor"])])

func _atualizar_tabela_tree() -> void:
	tree_historico_ganhos.clear()
	var root = tree_historico_ganhos.create_item()
	
	# Ponto zero
	var item_zero = tree_historico_ganhos.create_item(root)
	item_zero.set_text(0, "Início")
	item_zero.set_text(1, Calculadora.formatar_euro(resultado_atual.capital_inicial))
	item_zero.set_text(2, Calculadora.formatar_euro(0.0))
	item_zero.set_text(3, Calculadora.formatar_euro(0.0))
	
	# Evolução Anual
	for ano_info in resultado_atual.evolucao_anual:
		var item = tree_historico_ganhos.create_item(root)
		item.set_text(0, "Ano %d" % ano_info["ano"])
		item.set_text(1, Calculadora.formatar_euro(ano_info["total"]))
		item.set_text(2, Calculadora.formatar_euro(ano_info["rendimento_mensal"]))
		item.set_text(3, Calculadora.formatar_euro(ano_info["rendimento_diario"]))

func _exportar_csv() -> void:
	if resultado_atual == null:
		return
	
	var user_dir = "user://exports/"
	if not DirAccess.dir_exists_absolute(user_dir):
		DirAccess.make_dir_absolute(user_dir)
		
	var path = user_dir + "investimento_evolucao.csv"
	var exportar_script = load("res://scripts/exportar.gd")
	if exportar_script.exportar_csv(path, resultado_atual):
		label_status_export.text = "Exportado para: " + ProjectSettings.globalize_path(path)
		label_status_export.add_theme_color_override("font_color", Color("4caf50"))
	else:
		label_status_export.text = "Falha ao exportar."
		label_status_export.add_theme_color_override("font_color", Color("f44336"))

func atualizar_tema() -> void:
	var is_dark = true
	if get_node_or_null("/root/ThemeManager") != null:
		is_dark = ThemeManager.is_dark_mode
	
	# Estiliza painéis esquerda e direita
	var sb_form = StyleBoxFlat.new()
	sb_form.bg_color = ThemeManager.get_panel_color()
	sb_form.corner_radius_top_left = 12
	sb_form.corner_radius_top_right = 12
	sb_form.corner_radius_bottom_left = 12
	sb_form.corner_radius_bottom_right = 12
	sb_form.content_margin_left = 15
	sb_form.content_margin_right = 15
	sb_form.content_margin_top = 15
	sb_form.content_margin_bottom = 15
	
	$HSplit/FormPanel.add_theme_stylebox_override("panel", sb_form)
	$HSplit/VisualPanel.add_theme_stylebox_override("panel", sb_form)
	
	var cor_txt = ThemeManager.get_text_color()
	$HSplit/FormPanel/VBox/LabelTitulo.add_theme_color_override("font_color", cor_txt)
	$HSplit/VisualPanel/VBox/LabelTitulo.add_theme_color_override("font_color", cor_txt)
	$HSplit/VisualPanel/VBox/LabelHist.add_theme_color_override("font_color", cor_txt)
