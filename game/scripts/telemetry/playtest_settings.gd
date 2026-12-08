extends RefCounted
## Liga e desliga o registro local de playtest. Desligado por padrão: só grava quem escolher na
## página Exibição (fica em user://settings.cfg, seção "playtest") ou abrir o jogo com
## "-- --telemetry", para desenvolvimento. "-- --sem-telemetria" desliga e vale sobre tudo.

const PATH := "user://settings.cfg"
const SECTION := "playtest"
const KEY := "record"
const ON_ARGUMENT := "--telemetry"
const OFF_ARGUMENT := "--sem-telemetria"


static func is_enabled() -> bool:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	if arguments.has(OFF_ARGUMENT):
		return false
	if arguments.has(ON_ARGUMENT):
		return true
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return false
	# Só um "true" de verdade liga; comparar outro tipo com bool seria erro de execução.
	var value: Variant = config.get_value(SECTION, KEY, false)
	return value is bool and value == true


## Grava preservando as outras seções.
static func set_enabled(enabled: bool) -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	config.set_value(SECTION, KEY, enabled)
	var error: Error = config.save(PATH)
	if error != OK:
		push_warning("PlaytestSettings: não foi possível salvar %s: %s" % [PATH, error_string(error)])
