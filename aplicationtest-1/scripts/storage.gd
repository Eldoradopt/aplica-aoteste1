# storage.gd
# Gerenciamento de persistência de dados (Projetos e Histórico) usando JSON.

extends Node

const SAVE_DIR = "user://projects/"
const HISTORY_FILE = "user://history.json"

func _ready() -> void:
	# Cria a pasta de projetos se ela não existir
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_absolute(SAVE_DIR)

# ─── GESTÃO DE PROJETOS ───────────────────────────────────────────────────────

func salvar_projeto(nome: String, dados: Dictionary) -> bool:
	# Sanitiza nome de ficheiro
	var file_name = nome.validate_filename() + ".json"
	var file_path = SAVE_DIR + file_name
	
	dados["nome"] = nome
	dados["data_modificacao"] = Time.get_datetime_string_from_system()
	
	var json_str = JSON.stringify(dados, "  ")
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if file:
		file.store_string(json_str)
		file.close()
		# Adiciona ao histórico também
		adicionar_historico(nome, dados)
		return true
	return false

func carregar_projeto(nome: String) -> Dictionary:
	var file_name = nome.validate_filename() + ".json"
	var file_path = SAVE_DIR + file_name
	
	if not FileAccess.file_exists(file_path):
		return {}
		
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file:
		var json_str = file.get_as_text()
		file.close()
		var json = JSON.new()
		var error = json.parse(json_str)
		if error == OK:
			if typeof(json.data) == TYPE_DICTIONARY:
				return json.data
	return {}

func listar_projetos() -> Array:
	var projetos = []
	var dir = DirAccess.open(SAVE_DIR)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.ends_with(".json"):
				var file_path = SAVE_DIR + file_name
				var file = FileAccess.open(file_path, FileAccess.READ)
				if file:
					var json_str = file.get_as_text()
					file.close()
					var json = JSON.new()
					if json.parse(json_str) == OK:
						if typeof(json.data) == TYPE_DICTIONARY:
							projetos.append({
								"nome": json.data.get("nome", file_name.replace(".json", "")),
								"data_modificacao": json.data.get("data_modificacao", ""),
								"dados": json.data
							})
			file_name = dir.get_next()
	return projetos

func eliminar_projeto(nome: String) -> bool:
	var file_name = nome.validate_filename() + ".json"
	var file_path = SAVE_DIR + file_name
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(file_path)
		return true
	return false

# ─── GESTÃO DE HISTÓRICO E FAVORITOS ──────────────────────────────────────────

func carregar_historico() -> Array:
	if not FileAccess.file_exists(HISTORY_FILE):
		return []
	var file = FileAccess.open(HISTORY_FILE, FileAccess.READ)
	if file:
		var json_str = file.get_as_text()
		file.close()
		var json = JSON.new()
		if json.parse(json_str) == OK:
			if typeof(json.data) == TYPE_ARRAY:
				return json.data
	return []

func salvar_historico(historico: Array) -> void:
	var file = FileAccess.open(HISTORY_FILE, FileAccess.WRITE)
	if file:
		var json_str = JSON.stringify(historico)
		file.store_string(json_str)
		file.close()

func adicionar_historico(nome: String, dados: Dictionary) -> void:
	var hist = carregar_historico()
	# Evitar duplicados recentes
	for i in range(hist.size() - 1, -1, -1):
		if hist[i].get("nome") == nome:
			hist.remove_at(i)
	
	var entrada = {
		"nome": nome,
		"data": Time.get_datetime_string_from_system(),
		"dados": dados,
		"favorito": false
	}
	hist.insert(0, entrada)
	
	# Limitar tamanho do histórico a 50
	if hist.size() > 50:
		hist.resize(50)
		
	salvar_historico(hist)

func alternar_favorito(nome: String) -> void:
	var hist = carregar_historico()
	for entrada in hist:
		if entrada.get("nome") == nome:
			entrada["favorito"] = !entrada.get("favorito", false)
			break
	salvar_historico(hist)
