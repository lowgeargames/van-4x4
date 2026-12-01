extends RefCounted
## Liga e desliga o registro local de playtest. A escolha fica em user://settings.cfg (seção
## "playtest"), junto das preferências de áudio e exibição; "-- --sem-telemetria" desliga de vez.

const PATH := "user://settings.cfg"
const SECTION := "playtest"
const KEY := "record"
const OFF_ARGUMENT := "--sem-telemetria"


static func is_enabled() -> bool:
	if OS.get_cmdline_user_args().has(OFF_ARGUMENT):
		return false
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return true
	# Só um "false" de verdade desliga; comparar outro tipo com bool seria erro de execução.
	var value: Variant = config.get_value(SECTION, KEY, true)
	return not (value is bool and value == false)


## Grava preservando as outras seções.
static func set_enabled(enabled: bool) -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	config.set_value(SECTION, KEY, enabled)
	var error: Error = config.save(PATH)
	if error != OK:
		push_warning("PlaytestSettings: não foi possível salvar %s: %s" % [PATH, error_string(error)])
