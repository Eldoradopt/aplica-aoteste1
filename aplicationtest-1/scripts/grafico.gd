# grafico.gd
# Componente de Gráficos customizados interativos que desenha linhas no CanvasItem.
# Suporta zoom, arrastar (pan), seleção de intervalo, tooltips e alternância de linhas.

extends Control

# Sinais para interactividade
signal range_selected(start_index: int, end_index: int)
signal hovered_index_changed(index: int)

# Configuração de estilo do gráfico
var font: Font = ThemeDB.fallback_font
var font_size: int = 12

# Dados a desenhar
# Array de Dictionaries contendo chaves: "capital", "juros", "total", "liquido", "real" (ou dados de cenários)
var dados_pontos: Array = []
var chaves_linhas: Array = ["total", "capital", "juros", "liquido", "real"]
var nomes_linhas: Dictionary = {
	"total": "Valor Total",
	"capital": "Capital Investido",
	"juros": "Juros Gerados",
	"liquido": "Valor Líquido",
	"real": "Valor Real (Inflação)"
}
var cores_linhas: Dictionary = {
	"total": Color("6c63ff"),      # Violeta
	"capital": Color("4caf50"),    # Verde
	"juros": Color("ffb703"),      # Amarelo/Laranja
	"liquido": Color("2196f3"),    # Azul
	"real": Color("f44336")        # Vermelho
}
var visibilidade_linhas: Dictionary = {
	"total": true,
	"capital": true,
	"juros": true,
	"liquido": true,
	"real": true
}

# Zoom e Pan
var zoom_fator: float = 1.0
var offset_pan: float = 0.0
var arrastando: bool = false
var inicio_arraste: float = 0.0

# Seleção de intervalo
var modo_selecao: bool = false
var index_selecao_inicio: int = -1
var index_selecao_fim: int = -1

# Cursor e Tooltip
var index_hovered: int = -1
var pos_mouse: Vector2 = Vector2.ZERO

func _ready() -> void:
	clip_contents = true
	set_process_input(true)

# ─── MÉTODOS PÚBLICOS DE CONFIGURAÇÃO ─────────────────────────────────────────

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
	zoom_fator = 1.0
	offset_pan = 0.0
	index_selecao_inicio = -1
	index_selecao_fim = -1
	queue_redraw()

# ─── DESENHO (DRAWING) ────────────────────────────────────────────────────────

func _draw() -> void:
	# Cores de background baseadas no tema
	var is_dark = true
	if get_node_or_null("/root/ThemeManager") != null:
		is_dark = get_node("/root/ThemeManager").is_dark_mode
	var cor_fundo = Color("1b263b") if is_dark else Color("ffffff")
	var cor_linhas_grade = Color("2d3d5a") if is_dark else Color("e0e0e0")
	var cor_texto = Color("e0e1dd") if is_dark else Color("2b2d42")

	# Desenhar background
	draw_rect(Rect2(Vector2.ZERO, size), cor_fundo)

	if dados_pontos.is_empty():
		draw_string(font, size / 2.0 - Vector2(100, 0), "Sem dados para exibir", HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, cor_texto)
		return

	# Margens para eixos
	var margem_esquerda = 80.0
	var margem_direita = 20.0
	var margem_topo = 30.0
	var margem_base = 40.0

	var area_largura = size.x - margem_esquerda - margem_direita
	var area_altura = size.y - margem_topo - margem_base

	# Encontrar limites dos dados considerando as linhas visíveis
	var max_valor = 0.0
	var min_valor = 0.0

	for pt in dados_pontos:
		for chave in chaves_linhas:
			if visibilidade_linhas.get(chave, true) and pt.has(chave):
				var val = pt[chave]
				if val > max_valor:
					max_valor = val
	
	if max_valor == 0.0:
		max_valor = 100.0

	# Arredondar max_valor para uma escala bonita
	var magnitude = pow(10, floor(log(max_valor) / log(10)))
	if magnitude > 0:
		var passo = magnitude / 2.0
		max_valor = ceil(max_valor / passo) * passo

	# Calcular índices visíveis baseados no Zoom e Pan
	var total_pontos = dados_pontos.size()
	var pontos_visiveis = clamp(int(total_pontos / zoom_fator), 2, total_pontos)
	
	var max_offset = max(0, total_pontos - pontos_visiveis)
	offset_pan = clamp(offset_pan, 0, max_offset)
	
	var index_inicio = int(offset_pan)
	var index_fim = clamp(index_inicio + pontos_visiveis, 0, total_pontos)
	if index_fim - index_inicio < 2:
		index_fim = min(index_inicio + 2, total_pontos)

	# ─── DESENHAR GRELHA E EIXO Y ───────────────────────────────────────────────
	var num_linhas_y = 5
	for i in range(num_linhas_y + 1):
		var r = float(i) / num_linhas_y
		var val_y = max_valor * r
		var y = size.y - margem_base - (r * area_altura)
		
		# Linha horizontal
		draw_line(Vector2(margem_esquerda, y), Vector2(size.x - margem_direita, y), cor_linhas_grade, 1.0)
		
		# Texto do eixo Y
		var label_y = formatar_abreviado(val_y)
		draw_string(font, Vector2(10, y + font_size / 3.0), label_y, HORIZONTAL_ALIGNMENT_LEFT, margem_esquerda - 20, font_size, cor_texto)

	# ─── DESENHAR EIXO X (MESES / ANOS) ─────────────────────────────────────────
	var step_x = area_largura / float(index_fim - index_inicio - 1)
	var num_labels_x = 6
	var step_label = max(1, int((index_fim - index_inicio) / num_labels_x))

	for idx in range(index_inicio, index_fim):
		var i_visivel = idx - index_inicio
		var x = margem_esquerda + (i_visivel * step_x)
		
		if (idx - index_inicio) % step_label == 0 or idx == index_fim - 1:
			# Desenha linha de grelha vertical curta
			draw_line(Vector2(x, size.y - margem_base), Vector2(x, size.y - margem_base + 5), cor_texto, 1.0)
			
			var pt = dados_pontos[idx]
			var label_x = ""
			if pt.has("mes"):
				label_x = "M%d" % pt["mes"]
			elif pt.has("ano"):
				label_x = "A%d" % pt["ano"]
			else:
				label_x = str(idx)
				
			draw_string(font, Vector2(x - 20, size.y - 15), label_x, HORIZONTAL_ALIGNMENT_CENTER, 40, font_size, cor_texto)

	# ─── DESENHAR SELEÇÃO DE INTERVALO ──────────────────────────────────────────
	if index_selecao_inicio != -1 and index_selecao_fim != -1:
		var sel_min = min(index_selecao_inicio, index_selecao_fim)
		var sel_max = max(index_selecao_inicio, index_selecao_fim)
		
		var x_start = margem_esquerda + clamp(sel_min - index_inicio, 0, index_fim - index_inicio) * step_x
		var x_end = margem_esquerda + clamp(sel_max - index_inicio, 0, index_fim - index_inicio) * step_x
		
		var cor_sel = Color(1, 1, 1, 0.15)
		draw_rect(Rect2(Vector2(x_start, margem_topo), Vector2(x_end - x_start, area_altura)), cor_sel)

	# ─── DESENHAR LINHAS DE DADOS ────────────────────────────────────────────────
	for chave in chaves_linhas:
		if not visibilidade_linhas.get(chave, true):
			continue
			
		var cor = cores_linhas.get(chave, Color.WHITE)
		var pontos_desenho = PackedVector2Array()
		
		for idx in range(index_inicio, index_fim):
			var pt = dados_pontos[idx]
			if pt.has(chave):
				var val = pt[chave]
				var i_visivel = idx - index_inicio
				var x = margem_esquerda + (i_visivel * step_x)
				var y = size.y - margem_base - ((val / max_valor) * area_altura)
				pontos_desenho.append(Vector2(x, y))
				
		if pontos_desenho.size() >= 2:
			draw_polyline(pontos_desenho, cor, 2.5, true)

	# ─── DESENHAR INDICADOR DE HOVER / CURSOR ───────────────────────────────────
	if index_hovered >= index_inicio and index_hovered < index_fim:
		var x = margem_esquerda + ((index_hovered - index_inicio) * step_x)
		draw_line(Vector2(x, margem_topo), Vector2(x, size.y - margem_base), Color(1, 1, 1, 0.4), 1.0)
		
		# Desenhar círculos de interseção
		var pt = dados_pontos[index_hovered]
		for chave in chaves_linhas:
			if visibilidade_linhas.get(chave, true) and pt.has(chave):
				var val = pt[chave]
				var y = size.y - margem_base - ((val / max_valor) * area_altura)
				draw_circle(Vector2(x, y), 5.0, cores_linhas.get(chave, Color.WHITE))
				draw_circle(Vector2(x, y), 3.0, cor_fundo)

# ─── INTERATIVIDADE E EVENTOS DO RATO ─────────────────────────────────────────

func _input(event: InputEvent) -> void:
	if dados_pontos.is_empty():
		return
		
	var margem_esquerda = 80.0
	var margem_direita = 20.0
	var area_largura = size.x - margem_esquerda - margem_direita
	
	var total_pontos = dados_pontos.size()
	var pontos_visiveis = clamp(int(total_pontos / zoom_fator), 2, total_pontos)
	var index_inicio = int(offset_pan)
	var index_fim = clamp(index_inicio + pontos_visiveis, 0, total_pontos)
	var step_x = area_largura / float(index_fim - index_inicio - 1)

	if event is InputEventMouseMotion:
		pos_mouse = event.position
		# Descobre o índice correspondente
		var x_local = pos_mouse.x - margem_esquerda
		var idx_relativo = round(x_local / step_x)
		var idx_global = index_inicio + idx_relativo
		
		if idx_global >= index_inicio and idx_global < index_fim:
			if index_hovered != idx_global:
				index_hovered = idx_global
				hovered_index_changed.emit(index_hovered)
				queue_redraw()
		else:
			if index_hovered != -1:
				index_hovered = -1
				hovered_index_changed.emit(-1)
				queue_redraw()

		# Arrastamento (Pan) ou Seleção
		if arrastando:
			var diff = event.position.x - inicio_arraste
			if modo_selecao:
				index_selecao_fim = idx_global
				queue_redraw()
			else:
				var pontos_movidos = (diff / step_x)
				offset_pan = clamp(offset_pan - pontos_movidos, 0, total_pontos - pontos_visiveis)
				inicio_arraste = event.position.x
				queue_redraw()

	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				# Shift ou Alt pode indicar que pretendemos selecionar intervalo
				modo_selecao = event.shift_pressed or event.ctrl_pressed
				arrastando = true
				inicio_arraste = event.position.x
				var x_local = event.position.x - margem_esquerda
				var idx = int(index_inicio + round(x_local / step_x))
				idx = clamp(idx, index_inicio, index_fim - 1)
				
				if modo_selecao:
					index_selecao_inicio = idx
					index_selecao_fim = idx
				else:
					index_selecao_inicio = -1
					index_selecao_fim = -1
				queue_redraw()
			else:
				arrastando = false
				if modo_selecao and index_selecao_inicio != -1 and index_selecao_fim != -1:
					range_selected.emit(min(index_selecao_inicio, index_selecao_fim), max(index_selecao_inicio, index_selecao_fim))
				queue_redraw()
				
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			# Zoom In
			zoom_fator = clamp(zoom_fator * 1.15, 1.0, 10.0)
			queue_redraw()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			# Zoom Out
			zoom_fator = clamp(zoom_fator / 1.15, 1.0, 10.0)
			queue_redraw()

# ─── MÉTODOS AUXILIARES ───────────────────────────────────────────────────────

func formatar_abreviado(valor: float) -> String:
	if valor >= 1000000.0:
		return "€%.1fM" % (valor / 1000000.0)
	elif valor >= 1000.0:
		return "€%.1fk" % (valor / 1000.0)
	return "€%.0f" % valor
