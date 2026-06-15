# extras.gd
# Módulo de Funcionalidades Extra.
# Implementa: Previsão de Objetivo Financeiro, Calculadora de Dividendos,
# Calculadora de Crescimento Salarial e Histórico/Favoritos persistidos.

extends MarginContainer

@onready var input_obj_alvo = $HSplit/FormPanel/VBox/InputObjAlvo
@onready var input_obj_inicial = $HSplit/FormPanel/VBox/InputObjInicial
@onready var input_obj_mensal = $HSplit/FormPanel/VBox/InputObjMensal
@onready var input_obj_taxa = $HSplit/FormPanel/VBox/InputObjTaxa
@onready var lbl_obj_resultado = $HSplit/FormPanel/VBox/PanelObj/LblObjResultado

# Dividendos
@onready var input_div_carteira = $HSplit/FormPanel/VBox/InputDivCarteira
@onready var input_div_yield = $HSplit/FormPanel/VBox/InputDivYield
@onready var input_div_imposto = $HSplit/FormPanel/VBox/InputDivImposto
@onready var lbl_div_resultado = $HSplit/FormPanel/VBox/PanelDiv/LblDivResultado

# Crescimento Salarial
@onready var input_sal_atual = $HSplit/VisualPanel/VBox/GridSal/InputSalAtual
@onready var input_sal_cresc = $HSplit/VisualPanel/VBox/GridSal/InputSalCresc
@onready var input_sal_anos = $HSplit/VisualPanel/VBox/GridSal/InputSalAnos
@onready var input_sal_inflacao = $HSplit/VisualPanel/VBox/GridSal/InputSalInflacao
@onready var tree_salario: Tree = $HSplit/VisualPanel/VBox/TreeSalario

# Histórico e Favoritos
@onready var list_historico: ItemList = $HSplit/VisualPanel/VBox/ListHistorico
@onready var btn_favorito: Button = $HSplit/VisualPanel/VBox/HBoxHist/BtnFavorito
@onready var btn_carregar_hist: Button = $HSplit/VisualPanel/VBox/HBoxHist/BtnCarregarHist

var storage_node: Node

func _ready() -> void:
	storage_node = load("res://scripts/storage.gd").new()
	add_child(storage_node)

	# Conectar sinais
	input_obj_alvo.value_changed.connect(func(_v): _recalcular_objetivo())
	input_obj_inicial.value_changed.connect(func(_v): _recalcular_objetivo())
	input_obj_mensal.value_changed.connect(func(_v): _recalcular_objetivo())
	input_obj_taxa.value_changed.connect(func(_v): _recalcular_objetivo())
	
	input_div_carteira.value_changed.connect(func(_v): _recalcular_dividendos())
	input_div_yield.value_changed.connect(func(_v): _recalcular_dividendos())
	input_div_imposto.value_changed.connect(func(_v): _recalcular_dividendos())
	
	input_sal_atual.value_changed.connect(func(_v): _recalcular_salario())
	input_sal_cresc.value_changed.connect(func(_v): _recalcular_salario())
	input_sal_anos.value_changed.connect(func(_v): _recalcular_salario())
	input_sal_inflacao.value_changed.connect(func(_v): _recalcular_salario())

	btn_favorito.pressed.connect(_favoritar_selecionado)
	btn_carregar_hist.pressed.connect(_carregar_historico_selecionado)

	# Valores padrão
	input_obj_alvo.set_val(100000.0)
	input_obj_inicial.set_val(5000.0)
	input_obj_mensal.set_val(300.0)
	input_obj_taxa.set_val(8.0)
	
	input_div_carteira.set_val(50000.0)
	input_div_yield.set_val(4.5)
	input_div_imposto.set_val(28.0)
	
	# Inicializar Tree Salarial
	tree_salario.columns = 4
	tree_salario.set_column_title(0, "Ano")
	tree_salario.set_column_title(1, "Nominal")
	tree_salario.set_column_title(2, "Real")
	tree_salario.set_column_title(3, "Aumento")
	tree_salario.column_titles_visible = true

	input_sal_atual.set_val(1500.0)
	input_sal_cresc.set_val(3.5)
	input_sal_anos.set_val(10.0)
	input_sal_inflacao.set_val(2.0)

	_recalcular_objetivo()
	_recalcular_dividendos()
	_recalcular_salario()
	_atualizar_lista_historico()
	
	atualizar_tema()
	if get_node_or_null("/root/ThemeManager") != null:
		ThemeManager.theme_changed.connect(func(_is_dark): atualizar_tema())

func _recalcular_objetivo() -> void:
	var res = Calculadora.calcular_objetivo(
		input_obj_inicial.value,
		input_obj_mensal.value,
		input_obj_taxa.value,
		input_obj_alvo.value
	)
	if res["atingivel"]:
		lbl_obj_resultado.text = "Atingirá o objetivo em %d anos e %d meses (%s).\nSaldo Final: %s" % [
			res["anos"], res["meses_restantes"], res["data"], Calculadora.formatar_euro(res["saldo_final"])
		]
	else:
		lbl_obj_resultado.text = "Objetivo não atingível com estes valores em menos de 100 anos."

func _recalcular_dividendos() -> void:
	var res = Calculadora.calcular_dividendos(
		input_div_carteira.value,
		input_div_yield.value,
		input_div_imposto.value
	)
	lbl_div_resultado.text = "Rendimento Anual Líquido: %s\nRendimento Mensal Líquido: %s\nRendimento Diário Líquido: %s" % [
		Calculadora.formatar_euro(res["liquido_anual"]),
		Calculadora.formatar_euro(res["liquido_mensal"]),
		Calculadora.formatar_euro(res["liquido_diario"])
	]

func _recalcular_salario() -> void:
	tree_salario.clear()
	var root = tree_salario.create_item()
	var res = Calculadora.calcular_crescimento_salarial(
		input_sal_atual.value,
		input_sal_cresc.value,
		int(input_sal_anos.value),
		input_sal_inflacao.value
	)
	
	for ano_info in res:
		var item = tree_salario.create_item(root)
		item.set_text(0, "Ano %d" % ano_info["ano"])
		item.set_text(1, Calculadora.formatar_euro(ano_info["nominal"]))
		item.set_text(2, Calculadora.formatar_euro(ano_info["real"]))
		item.set_text(3, Calculadora.formatar_percentagem(ano_info["aumento_total"]))

# ─── HISTÓRICO E FAVORITOS ───────────────────────────────────────────────────

func _atualizar_lista_historico() -> void:
	list_historico.clear()
	var hist = storage_node.carregar_historico()
	for entrada in hist:
		var fav_str = "⭐ " if entrada.get("favorito", false) else ""
		list_historico.add_item("%s%s (%s)" % [fav_str, entrada.get("nome"), entrada.get("data")])

func _favoritar_selecionado() -> void:
	var selecionados = list_historico.get_selected_items()
	if selecionados.is_empty():
		return
	var hist = storage_node.carregar_historico()
	var index = selecionados[0]
	if index < hist.size():
		var entrada = hist[index]
		storage_node.alternar_favorito(entrada.get("nome"))
		_atualizar_lista_historico()

func _carregar_historico_selecionado() -> void:
	var selecionados = list_historico.get_selected_items()
	if selecionados.is_empty():
		return
	var hist = storage_node.carregar_historico()
	var index = selecionados[0]
	if index < hist.size():
		var entrada = hist[index]
		var dados = entrada.get("dados", {})
		if not dados.is_empty():
			# Recarrega o estado nos simuladores via script root se aplicável
			var main_node = get_node("/root/Main")
			if main_node and main_node.has_method("carregar_dados_simulacao"):
				main_node.carregar_dados_simulacao(dados)

func atualizar_tema() -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = ThemeManager.get_panel_color()
	sb.corner_radius_top_left = 12
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12
	sb.corner_radius_bottom_right = 12
	sb.content_margin_left = 15
	sb.content_margin_right = 15
	sb.content_margin_top = 15
	sb.content_margin_bottom = 15
	
	$HSplit/FormPanel.add_theme_stylebox_override("panel", sb)
	$HSplit/VisualPanel.add_theme_stylebox_override("panel", sb)
	
	var cor_txt = ThemeManager.get_text_color()
	$HSplit/FormPanel/VBox/LabelTitulo.add_theme_color_override("font_color", cor_txt)
	$HSplit/FormPanel/VBox/LabelObj.add_theme_color_override("font_color", cor_txt)
	$HSplit/FormPanel/VBox/LabelDiv.add_theme_color_override("font_color", cor_txt)
	$HSplit/VisualPanel/VBox/LabelTitulo.add_theme_color_override("font_color", cor_txt)
	$HSplit/VisualPanel/VBox/LabelSal.add_theme_color_override("font_color", cor_txt)
	$HSplit/VisualPanel/VBox/LabelHist.add_theme_color_override("font_color", cor_txt)
	
	# Estilos para painéis internos de resultados
	var sb_res = StyleBoxFlat.new()
	sb_res.bg_color = ThemeManager.get_panel_color().lightened(0.05) if ThemeManager.is_dark_mode else ThemeManager.get_panel_color().darkened(0.05)
	sb_res.corner_radius_top_left = 6
	sb_res.corner_radius_top_right = 6
	sb_res.corner_radius_bottom_left = 6
	sb_res.corner_radius_bottom_right = 6
	sb_res.content_margin_left = 8
	sb_res.content_margin_right = 8
	sb_res.content_margin_top = 6
	sb_res.content_margin_bottom = 6
	
	$HSplit/FormPanel/VBox/PanelObj.add_theme_stylebox_override("panel", sb_res)
	$HSplit/FormPanel/VBox/PanelDiv.add_theme_stylebox_override("panel", sb_res)
