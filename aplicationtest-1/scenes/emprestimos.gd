# emprestimos.gd
# Módulo de Empréstimos.
# Permite configurar os campos do empréstimo e compara Cenários A vs B.

extends MarginContainer

@onready var input_valor_emp = $HSplit/FormPanel/VBox/InputValorEmp
@onready var input_taxa_emp = $HSplit/FormPanel/VBox/InputTaxaEmp
@onready var input_duracao_emp = $HSplit/FormPanel/VBox/InputDuracaoEmp
@onready var input_entrada_emp = $HSplit/FormPanel/VBox/InputEntradaEmp
@onready var opt_duracao_tipo: OptionButton = $HSplit/FormPanel/VBox/HBoxDuracao/OptDuracaoTipo

# Configurações do cenário de investimento (Cenário B)
@onready var input_taxa_inv = $HSplit/FormPanel/VBox/InputTaxaInv
@onready var input_imposto_inv = $HSplit/FormPanel/VBox/InputImpostoInv

# Outputs / Resultados
@onready var lbl_prestacao = $HSplit/ResultPanel/VBox/Grid/LblPrestacao
@onready var lbl_total_pago = $HSplit/ResultPanel/VBox/Grid/LblTotalPago
@onready var lbl_juros_pagos = $HSplit/ResultPanel/VBox/Grid/LblJurosPagos

@onready var lbl_cenario_a = $HSplit/ResultPanel/VBox/GridComparacao/LblCenarioA
@onready var lbl_cenario_b = $HSplit/ResultPanel/VBox/GridComparacao/LblCenarioB
@onready var panel_veredict = $HSplit/ResultPanel/VBox/PanelVeredict
@onready var lbl_veredict = $HSplit/ResultPanel/VBox/PanelVeredict/LblVeredict

func _ready() -> void:
	opt_duracao_tipo.add_item("Anos")
	opt_duracao_tipo.add_item("Meses")
	opt_duracao_tipo.selected = 0
	
	input_valor_emp.value_changed.connect(func(_v): _recalcular())
	input_taxa_emp.value_changed.connect(func(_v): _recalcular())
	input_duracao_emp.value_changed.connect(func(_v): _recalcular())
	input_entrada_emp.value_changed.connect(func(_v): _recalcular())
	opt_duracao_tipo.item_selected.connect(func(_idx): _recalcular())
	input_taxa_inv.value_changed.connect(func(_v): _recalcular())
	input_imposto_inv.value_changed.connect(func(_v): _recalcular())

	# Valores iniciais padrão
	input_valor_emp.set_val(150000.0)
	input_taxa_emp.set_val(3.5)
	input_duracao_emp.set_val(30.0) # 30 Anos
	input_entrada_emp.set_val(30000.0)
	input_taxa_inv.set_val(7.0)
	input_imposto_inv.set_val(28.0)
	
	atualizar_tema()
	if get_node_or_null("/root/ThemeManager") != null:
		ThemeManager.theme_changed.connect(func(_is_dark): atualizar_tema())

func _recalcular() -> void:
	var valor = input_valor_emp.value
	var taxa_emp = input_taxa_emp.value
	var duracao = int(input_duracao_emp.value)
	var entrada = input_entrada_emp.value
	var taxa_inv = input_taxa_inv.value
	var imposto = input_imposto_inv.value
	
	var meses = duracao
	if opt_duracao_tipo.selected == 0:
		meses = duracao * 12
		
	if meses <= 0:
		return
		
	# 1. Calcula empréstimo
	var emp_res = Calculadora.calcular_emprestimo(valor, taxa_emp, meses, entrada)
	lbl_prestacao.text = Calculadora.formatar_euro(emp_res.prestacao_mensal)
	lbl_total_pago.text = Calculadora.formatar_euro(emp_res.custo_total_com_entrada)
	lbl_juros_pagos.text = Calculadora.formatar_euro(emp_res.juros_pagos)
	
	# 2. Compara cenários
	var comp = Calculadora.comparar_emprestimo_vs_investimento(
		valor, taxa_emp, meses, entrada, taxa_inv, imposto
	)
	
	lbl_cenario_a.text = Calculadora.formatar_euro(comp.cenario_a_custo)
	lbl_cenario_b.text = "Património final B: %s (Custo total B: %s)" % [
		Calculadora.formatar_euro(comp.cenario_b_patrimonio_final),
		Calculadora.formatar_euro(comp.cenario_b_custo_emprestimo)
	]
	
	lbl_veredict.text = "%s\nDiferença: %s" % [comp.descricao, Calculadora.formatar_euro(comp.diferenca)]
	
	# Cor do veredicto
	var sb_veredict = StyleBoxFlat.new()
	sb_veredict.corner_radius_top_left = 6
	sb_veredict.corner_radius_top_right = 6
	sb_veredict.corner_radius_bottom_left = 6
	sb_veredict.corner_radius_bottom_right = 6
	sb_veredict.content_margin_left = 10
	sb_veredict.content_margin_right = 10
	sb_veredict.content_margin_top = 8
	sb_veredict.content_margin_bottom = 8
	
	if comp.compensa_investir:
		sb_veredict.bg_color = Color("1e4620") # Verde escuro
	else:
		sb_veredict.bg_color = Color("5c1d1d") # Vermelho escuro
		
	panel_veredict.add_theme_stylebox_override("panel", sb_veredict)

func atualizar_tema() -> void:
	var _is_dark = true
	if get_node_or_null("/root/ThemeManager") != null:
		_is_dark = ThemeManager.is_dark_mode
		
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
	$HSplit/ResultPanel.add_theme_stylebox_override("panel", sb)
	
	var cor_txt = ThemeManager.get_text_color()
	$HSplit/FormPanel/VBox/LabelTitulo.add_theme_color_override("font_color", cor_txt)
	$HSplit/FormPanel/VBox/LabelComparacao.add_theme_color_override("font_color", cor_txt)
	$HSplit/ResultPanel/VBox/LabelTitulo.add_theme_color_override("font_color", cor_txt)
	$HSplit/ResultPanel/VBox/LabelResultados.add_theme_color_override("font_color", cor_txt)
