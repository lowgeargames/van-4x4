extends RefCounted
## Gravação local do playtest (WP-07): uma pasta por sessão com linhas JSON acumuladas na memória e
## descarregadas de tempos em tempos, um resumo regravado inteiro e uma linha por sessão no CSV
## geral. Só escreve em disco dentro da raiz recebida; nada sai do computador.
## Formato descrito em docs/TELEMETRIA.md.

const STREAMS: Array[String] = ["events", "samples", "performance"]
const SUMMARY := "session.json"
const CSV := "sessions.csv"

var folder: String = ""
var _root: String = ""
var _files: Dictionary = {}
var _pending: Dictionary = {}


## Cria a pasta da sessão e os arquivos de linhas. Falso se o disco não permitir.
func open(root: String, session_id: String, stamp: String) -> bool:
	_root = root
	folder = root.path_join("sessions").path_join("%s_%s" % [stamp, session_id])
	var error: Error = DirAccess.make_dir_recursive_absolute(folder)
	if error != OK:
		return false
	for stream: String in STREAMS:
		var file := FileAccess.open(folder.path_join(stream + ".jsonl"), FileAccess.WRITE)
		if file == null:
			return false
		_files[stream] = file
		_pending[stream] = PackedStringArray()
	return true


func is_open() -> bool:
	return not _files.is_empty()


## Guarda uma linha; o disco só é tocado em flush().
func push(stream: String, record: Dictionary) -> void:
	if _pending.has(stream):
		_pending[stream].append(JSON.stringify(_finite(record), "", false))


# Infinito e "não é número" não existem em JSON: viram null, para a linha continuar legível.
static func _finite(value: Variant) -> Variant:
	if value is float and not is_finite(value):
		return null
	if value is Dictionary:
		var table: Dictionary = {}
		for key: Variant in value:
			table[key] = _finite(value[key])
		return table
	if value is Array:
		return (value as Array).map(_finite)
	return value


func pending_lines() -> int:
	var total: int = 0
	for stream: String in _pending:
		total += _pending[stream].size()
	return total


## Descarrega o acumulado. Falso se alguma escrita falhou (as linhas daquela vez se perdem).
func flush() -> bool:
	var written: bool = true
	for stream: String in _files:
		var lines: PackedStringArray = _pending[stream]
		if lines.is_empty():
			continue
		var file: FileAccess = _files[stream]
		written = file.store_string("\n".join(lines) + "\n") and written
		file.flush()
		_pending[stream] = PackedStringArray()
	return written


## Regrava o resumo por inteiro, trocando o arquivo só depois de pronto. Falso se não gravou.
func write_summary(data: Dictionary) -> bool:
	if folder.is_empty():
		return false
	var target: String = folder.path_join(SUMMARY)
	var draft: String = target + ".tmp"
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		return false
	var stored: bool = file.store_string(JSON.stringify(_finite(data), "\t", false) + "\n")
	file.close()
	if not stored:
		return false
	if DirAccess.rename_absolute(draft, target) != OK:
		DirAccess.remove_absolute(target)
		return DirAccess.rename_absolute(draft, target) == OK
	return true


## Uma linha no CSV geral; o cabeçalho entra quando o arquivo nasce. Um CSV com outras colunas (de
## uma versão anterior) é guardado com outro nome, para as linhas não se desalinharem.
func append_csv(header: PackedStringArray, row: PackedStringArray) -> void:
	var path: String = _root.path_join(CSV)
	var fresh: bool = not FileAccess.file_exists(path)
	if not fresh:
		var reader := FileAccess.open(path, FileAccess.READ)
		if reader == null:
			return
		var found: PackedStringArray = reader.get_csv_line()
		reader.close()
		if found != header:
			var aside: String = _root.path_join("sessions_anterior_%d.csv" % int(Time.get_unix_time_from_system()))
			if DirAccess.rename_absolute(path, aside) != OK:
				return
			fresh = true
	var file := FileAccess.open(path, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
	if file == null:
		return
	if fresh:
		file.store_csv_line(header)
	else:
		file.seek_end()
	file.store_csv_line(row)
	file.close()


func close() -> void:
	flush()
	for stream: String in _files:
		(_files[stream] as FileAccess).close()
	_files.clear()
	_pending.clear()


## Sessões anteriores que ficaram sem encerramento (travamento, queda de energia, processo morto).
static func unfinished(root: String, limit: int = 20) -> PackedStringArray:
	var found := PackedStringArray()
	var sessions: String = root.path_join("sessions")
	if not DirAccess.dir_exists_absolute(sessions):
		return found
	var names: PackedStringArray = DirAccess.get_directories_at(sessions)
	names.reverse()
	for entry: String in names.slice(0, limit):
		var path: String = sessions.path_join(entry).path_join(SUMMARY)
		if not FileAccess.file_exists(path):
			continue
		# Um resumo cortado por uma queda é esperado: ler sem parse_string, que registra erro.
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
			continue
		var status: Variant = (parser.data as Dictionary).get("status")
		if status is String and status == "incomplete":
			found.append(entry)
	return found
