extends Logger
## Ouve erros e avisos do motor durante uma sessão de playtest. Pode ser chamado de qualquer thread:
## só acumula; quem grava é a sonda, na thread principal. Caminhos do computador são apagados.

## Mensagens diferentes guardadas por sessão; repetições só aumentam a contagem.
const LIMIT: int = 60
## Scripts da própria telemetria.
const OWN := "res://scripts/telemetry/"

## Houve um erro dentro da telemetria: a sonda se desliga em vez de repeti-lo a cada quadro.
var fault: bool = false

var _lock := Mutex.new()
## Chave da mensagem -> registro.
var _entries: Dictionary = {}
var _fresh: Array[Dictionary] = []
var _total: int = 0
var _dropped: int = 0
var _paths := RegEx.new()


func _init() -> void:
	# Letra de unidade (não o fim de "res://"), caminhos de rede e pastas pessoais do Unix. Apaga
	# até a próxima aspa ou o fim da linha: nomes de pasta podem ter espaços.
	_paths.compile("((?<![A-Za-z])[A-Za-z]:[\\\\/]|\\\\\\\\|/(home|Users)/)[^\"'<>|\\r\\n]*")


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	var text: String = clean(rationale if not rationale.is_empty() else code)
	var source: String = clean(file)
	var kind: String = "warning" if error_type == ERROR_TYPE_WARNING else "error"
	var key: String = "%s|%s|%d|%s" % [kind, source, line, text]
	_lock.lock()
	if error_type != ERROR_TYPE_WARNING and file.begins_with(OWN):
		fault = true
	_total += 1
	if _entries.has(key):
		_entries[key].count += 1
	elif _entries.size() < LIMIT:
		var entry := {"kind": kind, "source": source, "line": line, "function": function, "message": text, "count": 1}
		_entries[key] = entry
		_fresh.append(entry)
	else:
		_dropped += 1
	_lock.unlock()


## Apaga caminhos absolutos (podem conter o nome de quem usa o computador) e limita o tamanho.
func clean(text: String) -> String:
	return _paths.sub(text, "<caminho>", true).left(300)


## Mensagens novas desde a última chamada.
func take_fresh() -> Array[Dictionary]:
	_lock.lock()
	var out: Array[Dictionary] = []
	for entry: Dictionary in _fresh:
		out.append(entry.duplicate())
	_fresh.clear()
	_lock.unlock()
	return out


func report() -> Dictionary:
	_lock.lock()
	var items: Array = []
	for key: String in _entries:
		items.append(_entries[key].duplicate())
	var out := {"total": _total, "not_listed": _dropped, "items": items}
	_lock.unlock()
	return out
