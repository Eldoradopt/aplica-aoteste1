# cenarios.gd
# Módulo de Comparação de Cenários.
# Permite gerir e comparar múltiplos cenários de investimento em simultâneo num único gráfico.

extends MarginContainer

@onready var panel_grafico_container: PanelContainer = $HSplit/VisualPanel/VBox/PanelGrafico
@onready var list_cenarios: ItemList = $HSplit/FormPanel/VBox/ListCenarios

# Inputs para criação de novos cenários
@onready var input_nome = $HSplit/FormPanel/VBox/HBoxNome/InputNome
@onready var input_inicial = $HSplit/FormPanel/VBox/InputInicial
@onready var input_mensal = $HSplit/FormPanel/VBox/InputMensal
@onready var input_taxa = $HSplit/FormPanel/VBox/InputTaxa
@onready var input_anos = $HSplit/FormPanel/VBox/InputAnos
@onready var btn_add_cenario = $HSplit/FormPanel/VBox/BtnAddCenario

var grafico: Control
var cenarios_salvos: Array = []

func _ready() -> void:
	grafico = load("res://scripts/grafico.gd").new()
	grafico.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grafico.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_grafico_container.add_child(grafico)
	
	btn_add_cenario.pressed.connect(_adicionar_cenario)
	list_cenarios.item_clicked.connect(_remover_cenario)
	
	# Adiciona cenários padrão sugeridos
	_pre_carregar_cenarios()
	
	atualizar_tema()
	if get_node_or_null("/root/ThemeManager") != null:
		ThemeManager.theme_changed.connect(func(_is_dark): atualizar_tema())

func _pre_carregar_cenarios() -> void:
	cenarios_salvos = [
		{"nome": "ETF 8%", "inicial": 5000.0, "mensal": 150.0, "taxa": 8.0, "anos": 10},
		{"nome": "ETF 10%", "inicial": 5000.0, "mensal": 150.0, "taxa": 10.0, "anos": 10},
		{"nome": "Poupança 3%", "inicial": 5000.0, "mensal": 150.0, "taxa": 3.0, "anos": 10},
		{"nome": "Imobiliário 6%", "inicial": 5000.0, "mensal": 150.0, "taxa": 6.0, "anos": 10}
	]
	_atualizar_e_renderizar()

func _adicionar_cenario() -> void:
	var nome = input_nome.text.strip_edges()
	if nome.is_empty():
		nome = "Cenário " + str(cenarios_salvos.size() + 1)
		
	var novo = {
		"nome": nome,
		"inicial": input_inicial.value,
		"mensal": input_mensal.value,
		"taxa": input_taxa.value,
		"anos": int(input_anos.value)
	}
	cenarios_salvos.append(novo)
	input_nome.text = ""
	_atualizar_e_renderizar()

func _remover_cenario(idx: int, _at_position: Vector2, _mouse_button_index: int) -> void:
	cenarios_salvos.remove_at(idx)
	_atualizar_e_renderizar()

func _atualizar_e_renderizar() -> void:
	# Atualiza a lista visualmente
	list_cenarios.clear()
	for c in cenarios_salvos:
		list_cenarios.add_item("%s (Taxa: %.1f%%, Anos: %d)" % [c["nome"], c["taxa"], c["anos"]])
		
	# Calcula as curvas para cada cenário
	if cenarios_salvos.is_empty():
		grafico.atualizar_dados([])
		return
		
	# Encontra a duração máxima em meses de todos os cenários para igualar o eixo X
	var max_meses = 0
	for c in cenarios_salvos:
		max_meses = max(max_meses, c["anos"] * 12)
		
	if max_meses == 0:
		return
		
	# Monta um array unificado contendo os valores finais de cada cenário mês a mês
	var dados_comparativos = []
	
	# Prepara dados simulando cada um dos cenários individualmente
	var simulacoes = []
	for c in cenarios_salvos:
		var sim = Calculadora.calcular_investimento(
			c["inicial"], c["mensal"], c["taxa"], max_meses, 0.0, 0.0, []
		)
		simulacoes.append(sim)
		
	# Cria a estrutura de dados a ser lida pelo custom draw do gráfico
	for m in range(max_meses):
		var pt = {"mes": m + 1}
		for i in range(cenarios_salvos.size()):
			var chave = cenarios_salvos[i]["nome"]
			var sim = simulacoes[i]
			pt[chave] = sim.evolucao_mensal[m]["total"]
		dados_comparativos.append(pt)
		
	# Configura cores e chaves de linha customizadas para o gráfico dinamicamente
	var chaves = []
	var cores = {}
	var nomes = {}
	var visivel = {}
	
	# Paleta de cores para os múltiplos cenários
	var paleta = [
		Color("6c63ff"), Color("4caf50"), Color("ffb703"), 
		Color("2196f3"), Color("f44336"), Color("9c27b0"),
		Color("00bcd4"), Color("e91e63"), Color("ff5722")
	]
	
	for i in range(cenarios_salvos.size()):
		var c_nome = cenarios_salvos[i]["nome"]
		chaves.append(c_nome)
		nomes[c_nome] = c_nome
		cores[c_nome] = paleta[i % paleta.size()]
		visivel[c_nome] = true
		
	grafico.chaves_linhas = chaves
	grafico.nomes_linhas = nomes
	grafico.cores_linhas = cores
	grafico.visibilidade_linhas = visivel
	
	grafico.atualizar_dados(dados_comparativos, chaves)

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
	$HSplit/FormPanel/VBox/LabelForm.add_theme_color_override("font_color", cor_txt)
	$HSplit/VisualPanel/VBox/LabelTitulo.add_theme_color_override("font_color", cor_txt)
	
	# Estilo LineEdit de nome de cenário
	var sb_edit = StyleBoxFlat.new()
	sb_edit.bg_color = ThemeManager.get_panel_color().lightened(0.05) if ThemeManager.is_dark_mode else ThemeManager.get_panel_color().darkened(0.05)
	sb_edit.border_width_bottom = 2
	sb_edit.border_color = ThemeManager.get_accent_color()
	input_nome.add_theme_stylebox_override("normal", sb_edit)
	input_nome.add_theme_color_override("font_color", cor_txt)
