# storage.gd
# Singleton de persistência (autoload: StorageManager).
# Gere Projetos, Histórico, Favoritos e Cenários em JSON.

extends Node

const SAVE_DIR      = "user://projects/"
const HISTORY_FILE  = "user://history.json"
const CENARIOS_FILE = "user://cenarios.json"
const CONTAS_FILE   = "user://contas.json"

func _ready() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_absolute(SAVE_DIR)

# ─── UTIL ─────────────────────────────────────────────────────────────────────

func _ler_json_array(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return []
	var json = JSON.new()
	if json.parse(file.get_as_text()) == OK and typeof(json.data) == TYPE_ARRAY:
		return json.data
	return []

func _ler_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return {}
	var json = JSON.new()
	if json.parse(file.get_as_text()) == OK and typeof(json.data) == TYPE_DICTIONARY:
		return json.data
	return {}

func _gravar_json(path: String, data) -> bool:
	var file = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	return true

# ─── PROJETOS ────────────────────────────────────────────────────────────────

func salvar_projeto(nome: String, dados: Dictionary) -> bool:
	var file_name = nome.validate_filename() + ".json"
	dados["nome"] = nome
	dados["data_modificacao"] = Time.get_datetime_string_from_system()
	if _gravar_json(SAVE_DIR + file_name, dados):
		adicionar_historico(nome, dados)
		return true
	return false

func carregar_projeto(nome: String) -> Dictionary:
	return _ler_json_dict(SAVE_DIR + nome.validate_filename() + ".json")

func listar_projetos() -> Array:
	var projetos = []
	var dir = DirAccess.open(SAVE_DIR)
	if not dir:
		return []
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			var d = _ler_json_dict(SAVE_DIR + file_name)
			if not d.is_empty():
				projetos.append({
					"nome": d.get("nome", file_name.replace(".json", "")),
					"data_modificacao": d.get("data_modificacao", ""),
					"dados": d
				})
		file_name = dir.get_next()
	return projetos

func eliminar_projeto(nome: String) -> bool:
	var path = SAVE_DIR + nome.validate_filename() + ".json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
		return true
	return false

# ─── HISTÓRICO ───────────────────────────────────────────────────────────────

func carregar_historico() -> Array:
	return _ler_json_array(HISTORY_FILE)

func salvar_historico(hist: Array) -> void:
	_gravar_json(HISTORY_FILE, hist)

func adicionar_historico(nome: String, dados: Dictionary) -> void:
	var hist = carregar_historico()
	for i in range(hist.size() - 1, -1, -1):
		if hist[i].get("nome") == nome:
			hist.remove_at(i)
	hist.insert(0, {
		"nome": nome,
		"data": Time.get_datetime_string_from_system(),
		"dados": dados,
		"favorito": false
	})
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

# ─── CENÁRIOS ────────────────────────────────────────────────────────────────

func salvar_cenarios(cenarios: Array) -> void:
	_gravar_json(CENARIOS_FILE, cenarios)

func carregar_cenarios() -> Array:
	return _ler_json_array(CENARIOS_FILE)

# ─── CONTAS ──────────────────────────────────────────────────────────────────

func salvar_contas(dados: Dictionary) -> void:
	_gravar_json(CONTAS_FILE, dados)

func carregar_contas() -> Dictionary:
	return _ler_json_dict(CONTAS_FILE)
