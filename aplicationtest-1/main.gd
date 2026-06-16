# main.gd
# Cena raiz — navegação por TabContainer, persistência de projetos,
# exportação e modo claro/escuro global.

extends Control

@onready var tab_container:     TabContainer  = $VBox/TabContainer
@onready var dashboard                        = $VBox/TabContainer/Dashboard
@onready var investimento                     = $VBox/TabContainer/Investimento
@onready var emprestimos                      = $VBox/TabContainer/Emprestimos
@onready var cenarios                         = $VBox/TabContainer/Cenarios
@onready var extras                           = $VBox/TabContainer/Extras

@onready var header_panel:      PanelContainer = $VBox/HeaderPanel
@onready var label_logo:        Label          = $VBox/HeaderPanel/HBox/LabelLogo
@onready var btn_tema:          Button         = $VBox/HeaderPanel/HBox/BtnTema
@onready var btn_salvar_proj:   Button         = $VBox/HeaderPanel/HBox/BtnSalvarProj
@onready var btn_carregar_proj: Button         = $VBox/HeaderPanel/HBox/BtnCarregarProj

# Diálogo de guardar
var _dlg_guardar:  ConfirmationDialog
var _edit_nome:    LineEdit

# Diálogo de carregar
var _dlg_carregar: AcceptDialog
var _list_proj:    ItemList
var _btn_eliminar: Button

func _ready() -> void:
	# Liga sinais principais
	investimento.calculo_atualizado.connect(_on_investimento_calculo_atualizado)
	btn_tema.pressed.connect(_on_btn_tema_pressed)
	btn_salvar_proj.pressed.connect(_on_btn_salvar_pressed)
	btn_carregar_proj.pressed.connect(_on_btn_carregar_pressed)

	_criar_dlg_guardar()
	_criar_dlg_carregar()

	ThemeManager.theme_changed.connect(_on_theme_changed)
	_on_theme_changed(ThemeManager.is_dark_mode)

	investimento._recalcular()

func _on_investimento_calculo_atualizado(res: Calculadora.ResultadoInvestimento) -> void:
	dashboard.atualizar_dashboard(res)

# ─── TEMA ─────────────────────────────────────────────────────────────────────

func _on_btn_tema_pressed() -> void:
	ThemeManager.toggle_theme()

func _on_theme_changed(is_dark: bool) -> void:
	add_theme_stylebox_override("panel", ThemeManager.make_panel_stylebox(0, 0))

	var sb_bg = StyleBoxFlat.new()
	sb_bg.bg_color = ThemeManager.get_bg_color()
	add_theme_stylebox_override("panel", sb_bg)

	var sb_header = ThemeManager.make_panel_stylebox(0, 10)
	sb_header.bg_color = ThemeManager.get_panel_color()
	sb_header.corner_radius_top_left    = 0; sb_header.corner_radius_top_right    = 0
	sb_header.corner_radius_bottom_left = 0; sb_header.corner_radius_bottom_right = 0
	header_panel.add_theme_stylebox_override("panel", sb_header)

	label_logo.add_theme_color_override("font_color", ThemeManager.get_accent_color())
	btn_tema.text = "☀️ Claro" if is_dark else "🌙 Escuro"

	var sb_tabs = StyleBoxFlat.new()
	sb_tabs.bg_color = ThemeManager.get_bg_color()
	tab_container.add_theme_stylebox_override("panel", sb_tabs)

# ─── GUARDAR PROJETO ──────────────────────────────────────────────────────────

func _criar_dlg_guardar() -> void:
	_dlg_guardar       = ConfirmationDialog.new()
	_dlg_guardar.title = "Guardar Simulação"
	_dlg_guardar.size  = Vector2i(340, 130)
	var vb             = VBoxContainer.new()
	var lbl            = Label.new()
	lbl.text           = "Nome do projeto:"
	vb.add_child(lbl)
	_edit_nome         = LineEdit.new()
	_edit_nome.placeholder_text = "Ex: ETF Reforma 2045"
	vb.add_child(_edit_nome)
	_dlg_guardar.add_child(vb)
	add_child(_dlg_guardar)
	_dlg_guardar.confirmed.connect(_confirmar_guardar)

func _on_btn_salvar_pressed() -> void:
	_edit_nome.text = "Simulação %s" % Time.get_date_string_from_system()
	_dlg_guardar.popup_centered()

func _confirmar_guardar() -> void:
	var nome = _edit_nome.text.strip_edges()
	if nome.is_empty():
		return
	var dados = _recolher_dados_investimento()
	if StorageManager.salvar_projeto(nome, dados):
		if extras.has_method("_atualizar_lista_historico"):
			extras._atualizar_lista_historico()

func _recolher_dados_investimento() -> Dictionary:
	return {
		"capital_inicial":  investimento.input_cap_inicial.value,
		"deposito_mensal":  investimento.input_mensal.value,
		"taxa_juro":        investimento.input_taxa_juro.value,
		"periodo":          investimento.input_periodo.value,
		"periodo_tipo":     investimento.opt_periodo_tipo.selected,
		"imposto":          investimento.input_imposto.value,
		"inflacao":         investimento.input_inflacao.value,
		"depositos_extras": investimento.depositos_extras
	}

# ─── CARREGAR PROJETO ─────────────────────────────────────────────────────────

func _criar_dlg_carregar() -> void:
	_dlg_carregar       = AcceptDialog.new()
	_dlg_carregar.title = "Carregar Simulação"
	_dlg_carregar.size  = Vector2i(420, 320)

	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)

	var lbl      = Label.new()
	lbl.text     = "Selecione um projeto guardado:"
	vb.add_child(lbl)

	_list_proj = ItemList.new()
	_list_proj.custom_minimum_size = Vector2(0, 180)
	_list_proj.add_theme_font_size_override("font_size", 12)
	vb.add_child(_list_proj)

	var hb          = HBoxContainer.new()
	_btn_eliminar   = Button.new()
	_btn_eliminar.text = "🗑 Eliminar Selecionado"
	hb.add_child(_btn_eliminar)
	vb.add_child(hb)

	_dlg_carregar.add_child(vb)
	add_child(_dlg_carregar)

	_dlg_carregar.confirmed.connect(_confirmar_carregar)
	_btn_eliminar.pressed.connect(_eliminar_projeto_selecionado)

func _on_btn_carregar_pressed() -> void:
	_popular_lista_projetos()
	_dlg_carregar.popup_centered()

func _popular_lista_projetos() -> void:
	_list_proj.clear()
	var projetos = StorageManager.listar_projetos()
	for p in projetos:
		var data = p.get("data_modificacao", "")
		_list_proj.add_item("📁  %s    (%s)" % [p["nome"], data])

func _confirmar_carregar() -> void:
	var sel = _list_proj.get_selected_items()
	if sel.is_empty():
		return
	var projetos = StorageManager.listar_projetos()
	var idx      = sel[0]
	if idx < projetos.size():
		carregar_dados_simulacao(projetos[idx]["dados"])

func _eliminar_projeto_selecionado() -> void:
	var sel = _list_proj.get_selected_items()
	if sel.is_empty():
		return
	var projetos = StorageManager.listar_projetos()
	var idx      = sel[0]
	if idx < projetos.size():
		StorageManager.eliminar_projeto(projetos[idx]["nome"])
		_popular_lista_projetos()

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
	tab_container.current_tab = 1
