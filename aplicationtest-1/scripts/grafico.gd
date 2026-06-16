# grafico.gd
# Componente de gráfico customizado interativo.
# Suporta zoom (scroll), arrastar (pan), seleção de intervalo, tooltip e alternância de linhas.
# Usa _gui_input para não capturar eventos fora da sua área.

extends Control

signal range_selected(start_index: int, end_index: int)
signal hovered_index_changed(index: int)

var font: Font     = ThemeDB.fallback_font
var font_size: int = 11

var dados_pontos:       Array      = []
var chaves_linhas:      Array      = ["total","capital","juros","liquido","real"]
var nomes_linhas:       Dictionary = {
	"total":   "Valor Total",
	"capital": "Capital Investido",
	"juros":   "Juros Gerados",
	"liquido": "Valor Líquido",
	"real":    "Valor Real (Inflação)"
}
var cores_linhas: Dictionary = {
	"total":   Color("7c6ffc"),
	"capital": Color("00e676"),
	"juros":   Color("ffab40"),
	"liquido": Color("29b6f6"),
	"real":    Color("ff5252")
}
var visibilidade_linhas: Dictionary = {
	"total": true, "capital": true, "juros": true, "liquido": true, "real": true
}

# Zoom / Pan
var zoom_fator:    float = 1.0
var offset_pan:    float = 0.0
var arrastando:    bool  = false
var inicio_arraste: float = 0.0

# Seleção
var modo_selecao:          bool = false
var index_selecao_inicio:  int  = -1
var index_selecao_fim:     int  = -1

# Hover / Tooltip
var index_hovered: int     = -1
var pos_mouse:     Vector2 = Vector2.ZERO

# Área de desenho (calculada em _draw e reutilizada em _gui_input)
var _margem_esq:     float = 80.0
var _margem_dir:     float = 20.0
var _area_largura:   float = 0.0
var _index_inicio_v: int   = 0
var _index_fim_v:    int   = 0
var _step_x:         float = 1.0

func _ready() -> void:
	clip_contents  = true
	mouse_filter   = Control.MOUSE_FILTER_STOP  # Não deixa eventos escapar para outros nós

# ─── API PÚBLICA ─────────────────────────────────────────────────────────────

func atualizar_dados(novos_dados: Array, chaves_costumizadas: Array = []) -> void:
	dados_pontos = novos_dados
	if not chaves_costumizadas.is_empty():
		chaves_linhas = chaves_costumizadas
	reset_visualizacao()
	queue_redraw()

func set_visibilidade_linha(chave: String, visivel: bool) -> void:
	visibilidade_linhas[chave] = visivel
	queue_redraw()

func reset_visualizacao() -> void:
	zoom_fator            = 1.0
	offset_pan            = 0.0
	index_selecao_inicio  = -1
	index_selecao_fim     = -1
	queue_redraw()

# ─── DESENHO ─────────────────────────────────────────────────────────────────

func _draw() -> void:
	var is_dark     = get_node_or_null("/root/ThemeManager") == null or ThemeManager.is_dark_mode
	var cor_fundo   = Color("101525") if is_dark else Color("f5f7ff")
	var cor_grade   = Color("1e2d4a") if is_dark else Color("e0e6f5")
	var cor_texto   = Color("e8eaf6") if is_dark else Color("1a1f36")
	var cor_muted   = Color("7986a8") if is_dark else Color("5a6080")

	draw_rect(Rect2(Vector2.ZERO, size), cor_fundo)

	if dados_pontos.is_empty():
		draw_string(font, size / 2.0 - Vector2(80, 6), "Sem dados para exibir",
			HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, cor_muted)
		return

	var margem_topo  = 20.0
	var margem_base  = 38.0
	_margem_esq      = 72.0
	_margem_dir      = 12.0
	_area_largura    = size.x - _margem_esq - _margem_dir
	var area_altura  = size.y - margem_topo - margem_base

	# Limites de dados
	var max_valor = 0.0
	for pt in dados_pontos:
		for chave in chaves_linhas:
			if visibilidade_linhas.get(chave, true) and pt.has(chave):
				max_valor = max(max_valor, pt[chave])
	if max_valor <= 0.0:
		max_valor = 100.0

	# Escala bonita (arredondada)
	var magnitude = pow(10, floor(log(max_valor) / log(10)))
	if magnitude > 0:
		var passo = magnitude / 2.0
		max_valor = ceil(max_valor / passo) * passo

	# Zoom / Pan
	var total_pontos   = dados_pontos.size()
	var pontos_visiveis = clamp(int(total_pontos / zoom_fator), 2, total_pontos)
	var max_offset      = max(0, total_pontos - pontos_visiveis)
	offset_pan          = clamp(offset_pan, 0, max_offset)
	_index_inicio_v     = int(offset_pan)
	_index_fim_v        = clamp(_index_inicio_v + pontos_visiveis, 0, total_pontos)
	if _index_fim_v - _index_inicio_v < 2:
		_index_fim_v = min(_index_inicio_v + 2, total_pontos)

	var n_vis = _index_fim_v - _index_inicio_v
	_step_x   = _area_largura / float(max(n_vis - 1, 1))

	# ─── Grade Y ─────────────────────────────────────────────────────────────
	var num_y = 5
	for i in range(num_y + 1):
		var r    = float(i) / num_y
		var val  = max_valor * r
		var y    = size.y - margem_base - (r * area_altura)
		draw_line(Vector2(_margem_esq, y), Vector2(size.x - _margem_dir, y), cor_grade, 1.0)
		draw_string(font, Vector2(4, y + font_size / 2.5),
			_fmt_abrev(val), HORIZONTAL_ALIGNMENT_LEFT, _margem_esq - 8, font_size, cor_muted)

	# ─── Grade X ─────────────────────────────────────────────────────────────
	var num_labels_x = 7
	var step_label   = max(1, int(n_vis / num_labels_x))
	for idx in range(_index_inicio_v, _index_fim_v):
		var i_vis = idx - _index_inicio_v
		var x     = _margem_esq + (i_vis * _step_x)
		if (idx - _index_inicio_v) % step_label == 0 or idx == _index_fim_v - 1:
			draw_line(Vector2(x, size.y - margem_base), Vector2(x, size.y - margem_base + 4), cor_muted, 1.0)
			var pt      = dados_pontos[idx]
			var label_x = ""
			if   pt.has("mes"): label_x = "M%d"  % pt["mes"]
			elif pt.has("ano"): label_x = "A%d"  % pt["ano"]
			else:               label_x = str(idx)
			draw_string(font, Vector2(x - 18, size.y - 10),
				label_x, HORIZONTAL_ALIGNMENT_CENTER, 36, font_size - 1, cor_muted)

	# ─── Seleção de intervalo ────────────────────────────────────────────────
	if index_selecao_inicio != -1 and index_selecao_fim != -1:
		var sel_min = min(index_selecao_inicio, index_selecao_fim)
		var sel_max = max(index_selecao_inicio, index_selecao_fim)
		var x_s = _margem_esq + clamp(sel_min - _index_inicio_v, 0, n_vis) * _step_x
		var x_e = _margem_esq + clamp(sel_max - _index_inicio_v, 0, n_vis) * _step_x
		draw_rect(Rect2(Vector2(x_s, margem_topo), Vector2(x_e - x_s, area_altura)), Color(1,1,1,0.08))

	# ─── Linhas de dados ─────────────────────────────────────────────────────
	for chave in chaves_linhas:
		if not visibilidade_linhas.get(chave, true):
			continue
		var cor    = cores_linhas.get(chave, Color.WHITE)
		var pontos = PackedVector2Array()
		for idx in range(_index_inicio_v, _index_fim_v):
			var pt = dados_pontos[idx]
			if pt.has(chave):
				var i_vis = idx - _index_inicio_v
				var x     = _margem_esq + i_vis * _step_x
				var y     = size.y - margem_base - (pt[chave] / max_valor * area_altura)
				pontos.append(Vector2(x, y))
		if pontos.size() >= 2:
			draw_polyline(pontos, cor, 2.0, true)

	# ─── Cursor / hover ──────────────────────────────────────────────────────
	if index_hovered >= _index_inicio_v and index_hovered < _index_fim_v:
		var x_h = _margem_esq + (index_hovered - _index_inicio_v) * _step_x
		draw_line(Vector2(x_h, margem_topo), Vector2(x_h, size.y - margem_base),
			Color(1, 1, 1, 0.3), 1.0)
		var pt_h = dados_pontos[index_hovered]
		for chave in chaves_linhas:
			if visibilidade_linhas.get(chave, true) and pt_h.has(chave):
				var val  = pt_h[chave]
				var y    = size.y - margem_base - (val / max_valor * area_altura)
				var cor  = cores_linhas.get(chave, Color.WHITE)
				draw_circle(Vector2(x_h, y), 5.0, cor)
				draw_circle(Vector2(x_h, y), 3.0, cor_fundo)

	# ─── Tooltip ─────────────────────────────────────────────────────────────
	if index_hovered >= _index_inicio_v and index_hovered < _index_fim_v:
		var pt_h    = dados_pontos[index_hovered]
		var x_h     = _margem_esq + (index_hovered - _index_inicio_v) * _step_x
		var linhas  = []
		var label_x = ""
		if   pt_h.has("mes"): label_x = "Mês %d"  % pt_h["mes"]
		elif pt_h.has("ano"): label_x = "Ano %d"  % pt_h["ano"]
		linhas.append(label_x)
		for chave in chaves_linhas:
			if visibilidade_linhas.get(chave, true) and pt_h.has(chave):
				linhas.append("%s: %s" % [nomes_linhas.get(chave, chave), _fmt_abrev(pt_h[chave])])

		var tip_w    = 160.0
		var tip_h    = linhas.size() * (font_size + 4) + 12.0
		var tip_x    = min(x_h + 10, size.x - tip_w - 4)
		var tip_y    = clamp(pos_mouse.y - tip_h / 2, 0, size.y - tip_h)
		var tip_bg   = Color("0a0f1e") if is_dark else Color("ffffff")
		var tip_brd  = Color("7c6ffc") if is_dark else Color("5e50f9")

		var tip_sb = StyleBoxFlat.new()
		tip_sb.bg_color = tip_bg; tip_sb.border_color = tip_brd
		tip_sb.border_width_left = 2; tip_sb.border_width_top = 2
		tip_sb.border_width_right = 2; tip_sb.border_width_bottom = 2
		tip_sb.corner_radius_top_left = 6; tip_sb.corner_radius_top_right = 6
		tip_sb.corner_radius_bottom_left = 6; tip_sb.corner_radius_bottom_right = 6
		draw_style_box(tip_sb, Rect2(tip_x, tip_y, tip_w, tip_h))

		for i in range(linhas.size()):
			var col = cor_texto if i > 0 else Color("7c6ffc") if is_dark else Color("5e50f9")
			draw_string(font, Vector2(tip_x + 8, tip_y + 10 + i * (font_size + 4)),
				linhas[i], HORIZONTAL_ALIGNMENT_LEFT, tip_w - 16, font_size, col)

# ─── INTERATIVIDADE ──────────────────────────────────────────────────────────

func _gui_input(event: InputEvent) -> void:
	if dados_pontos.is_empty():
		return

	var n_vis = _index_fim_v - _index_inicio_v
	if n_vis < 2 or _step_x == 0.0:
		return

	if event is InputEventMouseMotion:
		pos_mouse          = event.position
		var x_local        = pos_mouse.x - _margem_esq
		var idx_rel        = roundi(x_local / _step_x)
		var idx_global     = _index_inicio_v + idx_rel

		var novo_hov = clamp(idx_global, _index_inicio_v, _index_fim_v - 1) \
			if (x_local >= 0 and x_local <= _area_largura) else -1

		if novo_hov != index_hovered:
			index_hovered = novo_hov
			hovered_index_changed.emit(index_hovered)
			queue_redraw()

		if arrastando:
			if modo_selecao:
				index_selecao_fim = clamp(idx_global, 0, dados_pontos.size() - 1)
				queue_redraw()
			else:
				var diff  = event.position.x - inicio_arraste
				var moved = diff / _step_x
				offset_pan    = clamp(offset_pan - moved,
					0, dados_pontos.size() - n_vis)
				inicio_arraste = event.position.x
				queue_redraw()

	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				modo_selecao  = event.shift_pressed or event.ctrl_pressed
				arrastando    = true
				inicio_arraste = event.position.x
				var x_local   = event.position.x - _margem_esq
				var idx       = clamp(_index_inicio_v + roundi(x_local / _step_x),
					_index_inicio_v, _index_fim_v - 1)
				if modo_selecao:
					index_selecao_inicio = idx
					index_selecao_fim    = idx
				else:
					index_selecao_inicio = -1
					index_selecao_fim    = -1
				queue_redraw()
			else:
				arrastando = false
				if modo_selecao and index_selecao_inicio != -1:
					range_selected.emit(
						min(index_selecao_inicio, index_selecao_fim),
						max(index_selecao_inicio, index_selecao_fim))
				queue_redraw()

		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom_fator = clampf(zoom_fator * 1.2, 1.0, 12.0)
			queue_redraw()

		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom_fator = clampf(zoom_fator / 1.2, 1.0, 12.0)
			queue_redraw()

# ─── AUXILIARES ──────────────────────────────────────────────────────────────

func _fmt_abrev(valor: float) -> String:
	if   valor >= 1_000_000.0: return "€%.1fM" % (valor / 1_000_000.0)
	elif valor >= 1_000.0:     return "€%.1fk" % (valor / 1_000.0)
	return "€%.0f" % valor
