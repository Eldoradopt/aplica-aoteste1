# investimento.gd
# Painel de Investimento com gráfico, tabela anual, projeção de rendimento e exportação CSV.

extends MarginContainer

signal calculo_atualizado(resultado: Calculadora.ResultadoInvestimento)

@onready var input_cap_inicial = $HSplit/FormPanel/VBox/InputCapInicial
@onready var input_mensal      = $HSplit/FormPanel/VBox/InputMensal
@onready var input_taxa_juro   = $HSplit/FormPanel/VBox/InputTaxaJuro
@onready var input_periodo     = $HSplit/FormPanel/VBox/InputPeriodo
@onready var input_imposto     = $HSplit/FormPanel/VBox/InputImposto
@onready var input_inflacao    = $HSplit/FormPanel/VBox/InputInflacao

@onready var opt_periodo_tipo:     OptionButton = $HSplit/FormPanel/VBox/HBoxPeriodo/OptPeriodoTipo
@onready var list_depositos_extra: ItemList     = $HSplit/FormPanel/VBox/ListDepositosExtra
@onready var input_extra_mes       = $HSplit/FormPanel/VBox/HBoxExtra/InputExtraMes
@onready var input_extra_valor     = $HSplit/FormPanel/VBox/HBoxExtra/InputExtraValor
@onready var btn_add_extra:        Button       = $HSplit/FormPanel/VBox/HBoxExtra/BtnAddExtra

@onready var tree_historico_ganhos: Tree           = $HSplit/VisualPanel/VBox/TreeHistorico
@onready var panel_grafico_container: PanelContainer = $HSplit/VisualPanel/VBox/PanelGrafico
@onready var btn_export_csv:          Button         = $HSplit/VisualPanel/VBox/HBoxAcoes/BtnExportCSV
@onready var label_status_export:     Label          = $HSplit/VisualPanel/VBox/HBoxAcoes/LabelStatusExport
@onready var panel_projecao:          PanelContainer = $HSplit/VisualPanel/VBox/PanelProjecao
@onready var label_projecao:          Label          = $HSplit/VisualPanel/VBox/PanelProjecao/LblProjecao

@onready var check_total   = $HSplit/VisualPanel/VBox/HBoxVisibilidade/CheckTotal
@onready var check_capital = $HSplit/VisualPanel/VBox/HBoxVisibilidade/CheckCapital
@onready var check_juros   = $HSplit/VisualPanel/VBox/HBoxVisibilidade/CheckJuros
@onready var check_liquido = $HSplit/VisualPanel/VBox/HBoxVisibilidade/CheckLiquido
@onready var check_real    = $HSplit/VisualPanel/VBox/HBoxVisibilidade/CheckReal

var grafico: Control
var resultado_atual: Calculadora.ResultadoInvestimento
var depositos_extras: Array = []

func _ready() -> void:
	grafico = preload("res://scripts/grafico.gd").new()
	grafico.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grafico.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	panel_grafico_container.add_child(grafico)

	opt_periodo_tipo.add_item("Anos")
	opt_periodo_tipo.add_item("Meses")
	opt_periodo_tipo.selected = 0

	input_cap_inicial.value_changed.connect(func(_v): _recalcular())
	input_mensal.value_changed.connect(func(_v): _recalcular())
	input_taxa_juro.value_changed.connect(func(_v): _recalcular())
	input_periodo.value_changed.connect(func(_v): _recalcular())
	input_imposto.value_changed.connect(func(_v): _recalcular())
	input_inflacao.value_changed.connect(func(_v): _recalcular())
	opt_periodo_tipo.item_selected.connect(func(_idx): _recalcular())

	btn_add_extra.pressed.connect(_adicionar_deposito_extra)
	list_depositos_extra.item_clicked.connect(_remover_deposito_extra)

	check_total.toggled.connect(func(v): grafico.set_visibilidade_linha("total",   v))
	check_capital.toggled.connect(func(v): grafico.set_visibilidade_linha("capital", v))
	check_juros.toggled.connect(func(v): grafico.set_visibilidade_linha("juros",   v))
	check_liquido.toggled.connect(func(v): grafico.set_visibilidade_linha("liquido", v))
	check_real.toggled.connect(func(v): grafico.set_visibilidade_linha("real",    v))

	btn_export_csv.pressed.connect(_exportar_csv)

	tree_historico_ganhos.columns = 4
	tree_historico_ganhos.set_column_title(0, "Ano")
	tree_historico_ganhos.set_column_title(1, "Total")
	tree_historico_ganhos.set_column_title(2, "Rend. Mensal")
	tree_historico_ganhos.set_column_title(3, "Rend. Diário")
	tree_historico_ganhos.column_titles_visible = true

	input_cap_inicial.set_val(10000.0)
	input_mensal.set_val(250.0)
	input_taxa_juro.set_val(8.0)
	input_periodo.set_val(10.0)
	input_imposto.set_val(28.0)
	input_inflacao.set_val(2.0)

	atualizar_tema()
	if get_node_or_null("/root/ThemeManager") != null:
		ThemeManager.theme_changed.connect(func(_d): atualizar_tema())

# ─── CÁLCULO ──────────────────────────────────────────────────────────────────

func _recalcular() -> void:
	var cap      = input_cap_inicial.value
	var mens     = input_mensal.value
	var taxa     = input_taxa_juro.value
	var per_val  = int(input_periodo.value)
	var imp      = input_imposto.value
	var inf      = input_inflacao.value
	var meses    = per_val * (12 if opt_periodo_tipo.selected == 0 else 1)

	if meses <= 0:
		return

	resultado_atual = Calculadora.calcular_investimento(cap, mens, taxa, meses, imp, inf, depositos_extras)
	grafico.atualizar_dados(resultado_atual.evolucao_mensal)
	_atualizar_tabela_tree()
	_atualizar_projecao()
	calculo_atualizado.emit(resultado_atual)

# ─── PROJEÇÃO 1/5/10 ANOS ─────────────────────────────────────────────────────

func _atualizar_projecao() -> void:
	if resultado_atual == null:
		return
	var saldo_final = resultado_atual.valor_bruto
	var taxa        = input_taxa_juro.value
	var mens        = input_mensal.value
	var proj        = Calculadora.projecao_rendimento(saldo_final, taxa, mens, [1, 5, 10])
	var linhas      = ["📈  Projeção de Rendimento Passivo:"]
	linhas.append("Agora:     %s/dia   %s/mês" % [
		Calculadora.formatar_euro(resultado_atual.rendimento_diario),
		Calculadora.formatar_euro(resultado_atual.rendimento_mensal)])
	for p in proj:
		linhas.append("Daqui a %d ano%s:  %s/dia   %s/mês" % [
			p["anos"], "s" if p["anos"] > 1 else "",
			Calculadora.formatar_euro(p["rendimento_diario"]),
			Calculadora.formatar_euro(p["rendimento_mensal"])])
	label_projecao.text = "\n".join(linhas)

# ─── TABELA ANUAL ─────────────────────────────────────────────────────────────

func _atualizar_tabela_tree() -> void:
	tree_historico_ganhos.clear()
	var root = tree_historico_ganhos.create_item()
	var item_zero = tree_historico_ganhos.create_item(root)
	item_zero.set_text(0, "Início")
	item_zero.set_text(1, Calculadora.formatar_euro(resultado_atual.capital_inicial))
	item_zero.set_text(2, Calculadora.formatar_euro(0.0))
	item_zero.set_text(3, Calculadora.formatar_euro(0.0))
	for ano_info in resultado_atual.evolucao_anual:
		var item = tree_historico_ganhos.create_item(root)
		item.set_text(0, "Ano %d" % ano_info["ano"])
		item.set_text(1, Calculadora.formatar_euro(ano_info["total"]))
		item.set_text(2, Calculadora.formatar_euro(ano_info["rendimento_mensal"]))
		item.set_text(3, Calculadora.formatar_euro(ano_info["rendimento_diario"]))

# ─── DEPÓSITOS EXTRA ──────────────────────────────────────────────────────────

func _adicionar_deposito_extra() -> void:
	var mes   = int(input_extra_mes.value)
	var valor = input_extra_valor.value
	if mes > 0 and valor > 0.0:
		depositos_extras.append({"mes": mes, "valor": valor})
		depositos_extras.sort_custom(func(a, b): return a["mes"] < b["mes"])
		_atualizar_lista_extras()
		_recalcular()

func _remover_deposito_extra(idx: int, _pos: Vector2, _btn: int) -> void:
	depositos_extras.remove_at(idx)
	_atualizar_lista_extras()
	_recalcular()

func _atualizar_lista_extras() -> void:
	list_depositos_extra.clear()
	for extra in depositos_extras:
		list_depositos_extra.add_item(
			"Mês %d:  %s" % [extra["mes"], Calculadora.formatar_euro(extra["valor"])])

# ─── EXPORTAÇÃO CSV ───────────────────────────────────────────────────────────

func _exportar_csv() -> void:
	if resultado_atual == null:
		return
	var user_dir = "user://exports/"
	if not DirAccess.dir_exists_absolute(user_dir):
		DirAccess.make_dir_absolute(user_dir)

	# Timestamp no nome para nunca sobrescrever
	var dt   = Time.get_datetime_dict_from_system()
	var ts   = "%04d%02d%02d_%02d%02d%02d" % [dt.year, dt.month, dt.day, dt.hour, dt.minute, dt.second]
	var path = user_dir + "investimento_%s.csv" % ts

	var exportar = preload("res://scripts/exportar.gd")
	if exportar.exportar_csv(path, resultado_atual):
		label_status_export.text = "✅ Exportado: " + ProjectSettings.globalize_path(path)
		label_status_export.add_theme_color_override("font_color", ThemeManager.get_success_color())
	else:
		label_status_export.text = "❌ Falha ao exportar."
		label_status_export.add_theme_color_override("font_color", ThemeManager.get_danger_color())

# ─── TEMA ─────────────────────────────────────────────────────────────────────

func atualizar_tema() -> void:
	if get_node_or_null("/root/ThemeManager") == null:
		return
	var sb = ThemeManager.make_panel_stylebox(12, 15)
	$HSplit/FormPanel.add_theme_stylebox_override("panel", sb)
	$HSplit/VisualPanel.add_theme_stylebox_override("panel", sb)
	var cor_txt = ThemeManager.get_text_color()
	$HSplit/FormPanel/VBox/LabelTitulo.add_theme_color_override("font_color", cor_txt)
	$HSplit/VisualPanel/VBox/LabelTitulo.add_theme_color_override("font_color", cor_txt)
	$HSplit/VisualPanel/VBox/LabelHist.add_theme_color_override("font_color", ThemeManager.get_muted_color())
	panel_projecao.add_theme_stylebox_override("panel", ThemeManager.make_accent_panel_stylebox(8, 0.10))
	label_projecao.add_theme_color_override("font_color", ThemeManager.get_text_color())
