# main.gd
# Cena Raiz da aplicação.
# Gerencia a navegação por Abas (Tabs), a sincronização do cálculo de investimento
# entre os componentes, a persistência de projetos (Guardar/Carregar), a exportação Excel/PDF,
# e o modo claro/escuro global da aplicação.

extends Control

@onready var tab_container: TabContainer = $VBox/TabContainer
@onready var dashboard = $VBox/TabContainer/Dashboard
@onready var investimento = $VBox/TabContainer/Investimento
@onready var emprestimos = $VBox/TabContainer/Emprestimos
@onready var cenarios = $VBox/TabContainer/Cenarios
@onready var extras = $VBox/TabContainer/Extras

@onready var header_panel: PanelContainer = $VBox/HeaderPanel
@onready var label_logo: Label = $VBox/HeaderPanel/HBox/LabelLogo
@onready var btn_tema: Button = $VBox/HeaderPanel/HBox/BtnTema
@onready var btn_salvar_proj: Button = $VBox/HeaderPanel/HBox/BtnSalvarProj
@onready var btn_carregar_proj: Button = $VBox/HeaderPanel/HBox/BtnCarregarProj

# Diálogos nativos de Ficheiros e Inputs
var input_dialog: ConfirmationDialog
var input_dialog_edit: LineEdit
var storage_node: Node

func _ready() -> void:
	# Instancia o node de Storage
	storage_node = load("res://scripts/storage.gd").new()
	add_child(storage_node)
	
	# Criação dinâmica de diálogo simples para inserir nome do projeto ao salvar
	_criar_dialogo_input()

	# Ligação das pontes de sinal para atualização automática
	investimento.calculo_atualizado.connect(_on_investimento_calculo_atualizado)
	
	btn_tema.pressed.connect(_on_btn_tema_pressed)
	btn_salvar_proj.pressed.connect(_on_btn_salvar_proj_pressed)
	btn_carregar_proj.pressed.connect(_on_btn_carregar_proj_pressed)
	
	# Inicialização visual de tema de acordo com as preferências salvas
	ThemeManager.theme_changed.connect(_on_theme_changed)
	_on_theme_changed(ThemeManager.is_dark_mode)
	
	# Força recalculo inicial
	investimento._recalcular()

func _on_investimento_calculo_atualizado(res: Calculadora.ResultadoInvestimento) -> void:
	dashboard.atualizar_dashboard(res)

# ─── MODO CLARO / ESCURO ──────────────────────────────────────────────────────

func _on_btn_tema_pressed() -> void:
	ThemeManager.toggle_theme()

func _on_theme_changed(is_dark: bool) -> void:
	# Cores globais do ecrã principal
	var sb_bg = StyleBoxFlat.new()
	sb_bg.bg_color = ThemeManager.get_bg_color()
	add_theme_stylebox_override("panel", sb_bg)
	
	# Estilo do Header
	var sb_header = StyleBoxFlat.new()
	sb_header.bg_color = ThemeManager.get_panel_color()
	sb_header.content_margin_left = 15
	sb_header.content_margin_right = 15
	sb_header.content_margin_top = 8
	sb_header.content_margin_bottom = 8
	header_panel.add_theme_stylebox_override("panel", sb_header)
	
	# Cores de texto do cabeçalho
	var cor_txt = ThemeManager.get_text_color()
	label_logo.add_theme_color_override("font_color", ThemeManager.get_accent_color())
	
	# Atualiza o botão de tema
	btn_tema.text = "☀️ Modo Claro" if is_dark else "🌙 Modo Escuro"
	
	# Estilo do TabContainer
	var sb_tab_panel = StyleBoxFlat.new()
	sb_tab_panel.bg_color = ThemeManager.get_bg_color()
	tab_container.add_theme_stylebox_override("panel", sb_tab_panel)

# ─── PERSISTÊNCIA: GUARDAR / CARREGAR PROJETOS ───────────────────────────────

func _criar_dialogo_input() -> void:
	input_dialog = ConfirmationDialog.new()
	input_dialog.title = "Guardar Projeto"
	input_dialog.size = Vector2i(300, 120)
	
	var vbox = VBoxContainer.new()
	var label = Label.new()
	label.text = "Insira o nome do projeto:"
	vbox.add_child(label)
	
	input_dialog_edit = LineEdit.new()
	vbox.add_child(input_dialog_edit)
	
	input_dialog.add_child(vbox)
	add_child(input_dialog)
	
	input_dialog.confirmed.connect(_salvar_projeto_confirmado)

func _on_btn_salvar_proj_pressed() -> void:
	input_dialog_edit.text = "Novo Projeto"
	input_dialog.popup_centered()

func _salvar_projeto_confirmado() -> void:
	var nome = input_dialog_edit.text.strip_edges()
	if nome.is_empty():
		return
		
	# Recolhe dados do estado atual dos simuladores
	var dados = {
		"capital_inicial": investimento.input_cap_inicial.value,
		"deposito_mensal": investimento.input_mensal.value,
		"taxa_juro": investimento.input_taxa_juro.value,
		"periodo": investimento.input_periodo.value,
		"periodo_tipo": investimento.opt_periodo_tipo.selected,
		"imposto": investimento.input_imposto.value,
		"inflacao": investimento.input_inflacao.value,
		"depositos_extras": investimento.depositos_extras
	}
	
	if storage_node.salvar_projeto(nome, dados):
		print("Projeto salvo com sucesso!")
		# Atualiza a lista de histórico no tab extras
		if extras.has_method("_atualizar_lista_historico"):
			extras._atualizar_lista_historico()

func _on_btn_carregar_proj_pressed() -> void:
	# Abre painel de projetos simples (ou simplesmente carrega o primeiro que existir por simplicidade)
	var projetos = storage_node.listar_projetos()
	if projetos.is_empty():
		return
		
	# Carrega o primeiro projeto encontrado para demonstrar
	carregar_dados_simulacao(projetos[0]["dados"])

func carregar_dados_simulacao(dados: Dictionary) -> void:
	if dados.is_empty():
		return
		
	investimento.input_cap_inicial.set_val(dados.get("capital_inicial", 10000.0))
	investimento.input_mensal.set_val(dados.get("deposito_mensal", 200.0))
	investimento.input_taxa_juro.set_val(dados.get("taxa_juro", 8.0))
	investimento.input_periodo.set_val(dados.get("periodo", 10.0))
	investimento.opt_periodo_tipo.selected = dados.get("periodo_tipo", 0)
	investimento.input_imposto.set_val(dados.get("imposto", 28.0))
	investimento.input_inflacao.set_val(dados.get("inflacao", 2.0))
	
	investimento.depositos_extras = dados.get("depositos_extras", [])
	investimento._atualizar_lista_extras()
	investimento._recalcular()
	
	# Muda para a aba de investimento para ver os novos resultados
	tab_container.current_tab = 1
