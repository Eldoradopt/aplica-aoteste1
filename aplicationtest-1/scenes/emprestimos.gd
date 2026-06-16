# emprestimos.gd
# Módulo de Empréstimos — calcula prestação e compara cenários A vs B com cores adaptativas.

extends MarginContainer

@onready var input_valor_emp   = $HSplit/FormPanel/VBox/InputValorEmp
@onready var input_taxa_emp    = $HSplit/FormPanel/VBox/InputTaxaEmp
@onready var input_duracao_emp = $HSplit/FormPanel/VBox/InputDuracaoEmp
@onready var input_entrada_emp = $HSplit/FormPanel/VBox/InputEntradaEmp
@onready var opt_duracao_tipo: OptionButton = $HSplit/FormPanel/VBox/HBoxDuracao/OptDuracaoTipo
@onready var input_taxa_inv    = $HSplit/FormPanel/VBox/InputTaxaInv
@onready var input_imposto_inv = $HSplit/FormPanel/VBox/InputImpostoInv

@onready var lbl_prestacao  = $HSplit/ResultPanel/VBox/Grid/LblPrestacao
@onready var lbl_total_pago = $HSplit/ResultPanel/VBox/Grid/LblTotalPago
@onready var lbl_juros_pagos = $HSplit/ResultPanel/VBox/Grid/LblJurosPagos
@onready var lbl_cenario_a  = $HSplit/ResultPanel/VBox/GridComparacao/LblCenarioA
@onready var lbl_cenario_b  = $HSplit/ResultPanel/VBox/GridComparacao/LblCenarioB
@onready var panel_veredict = $HSplit/ResultPanel/VBox/PanelVeredict
@onready var lbl_veredict   = $HSplit/ResultPanel/VBox/PanelVeredict/LblVeredict

func _ready() -> void:
	opt_duracao_tipo.add_item("Anos")
	opt_duracao_tipo.add_item("Meses")
	opt_duracao_tipo.selected = 0

	input_valor_emp.value_changed.connect(func(_v): _recalcular())
	input_taxa_emp.value_changed.connect(func(_v): _recalcular())
	input_duracao_emp.value_changed.connect(func(_v): _recalcular())
	input_entrada_emp.value_changed.connect(func(_v): _recalcular())
	opt_duracao_tipo.item_selected.connect(func(_i): _recalcular())
	input_taxa_inv.value_changed.connect(func(_v): _recalcular())
	input_imposto_inv.value_changed.connect(func(_v): _recalcular())

	input_valor_emp.set_val(150000.0)
	input_taxa_emp.set_val(3.5)
	input_duracao_emp.set_val(30.0)
	input_entrada_emp.set_val(30000.0)
	input_taxa_inv.set_val(7.0)
	input_imposto_inv.set_val(28.0)

	atualizar_tema()
	if get_node_or_null("/root/ThemeManager") != null:
		ThemeManager.theme_changed.connect(func(_d): atualizar_tema())

func _recalcular() -> void:
	var valor    = input_valor_emp.value
	var taxa_emp = input_taxa_emp.value
	var duracao  = int(input_duracao_emp.value)
	var entrada  = input_entrada_emp.value
	var taxa_inv = input_taxa_inv.value
	var imposto  = input_imposto_inv.value
	var meses    = duracao * (12 if opt_duracao_tipo.selected == 0 else 1)
	if meses <= 0:
		return

	var emp_res = Calculadora.calcular_emprestimo(valor, taxa_emp, meses, entrada)
	lbl_prestacao.text  = Calculadora.formatar_euro(emp_res.prestacao_mensal)
	lbl_total_pago.text = Calculadora.formatar_euro(emp_res.custo_total_com_entrada)
	lbl_juros_pagos.text = Calculadora.formatar_euro(emp_res.juros_pagos)

	var comp = Calculadora.comparar_emprestimo_vs_investimento(
		valor, taxa_emp, meses, entrada, taxa_inv, imposto)

	lbl_cenario_a.text = "Custo total a pronto: %s" % Calculadora.formatar_euro(comp.cenario_a_custo)
	lbl_cenario_b.text = "Património final (investir): %s\nCusto real empréstimo: %s" % [
		Calculadora.formatar_euro(comp.cenario_b_patrimonio_final),
		Calculadora.formatar_euro(comp.cenario_b_custo_emprestimo)]

	lbl_veredict.text = "%s\n💰 Diferença: %s" % [
		comp.descricao, Calculadora.formatar_euro(comp.diferenca)]

	# Cores adaptativas via ThemeManager
	var sb = ThemeManager.make_success_panel_stylebox(8) if comp.compensa_investir \
		else ThemeManager.make_danger_panel_stylebox(8)
	panel_veredict.add_theme_stylebox_override("panel", sb)

	var cor_veredict = ThemeManager.get_success_color() if comp.compensa_investir \
		else ThemeManager.get_danger_color()
	lbl_veredict.add_theme_color_override("font_color", cor_veredict)

func atualizar_tema() -> void:
	if get_node_or_null("/root/ThemeManager") == null:
		return
	var sb = ThemeManager.make_panel_stylebox(12, 15)
	$HSplit/FormPanel.add_theme_stylebox_override("panel", sb)
	$HSplit/ResultPanel.add_theme_stylebox_override("panel", sb)
	var cor_txt = ThemeManager.get_text_color()
	var cor_mut = ThemeManager.get_muted_color()
	$HSplit/FormPanel/VBox/LabelTitulo.add_theme_color_override("font_color", cor_txt)
	$HSplit/FormPanel/VBox/LabelComparacao.add_theme_color_override("font_color", cor_mut)
	$HSplit/ResultPanel/VBox/LabelTitulo.add_theme_color_override("font_color", cor_txt)
	$HSplit/ResultPanel/VBox/LabelResultados.add_theme_color_override("font_color", cor_mut)
