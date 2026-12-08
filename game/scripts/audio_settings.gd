extends RefCounted
## Volumes do jogador (geral, música, veículo, efeitos e ambiente): aplicação aos barramentos, persistência
## mínima em user://settings.cfg e as linhas de controle usadas no menu e na pausa.
## Não é Autoload: quem abre o jogo (menu ou pausa) chama load_and_apply().

const ArcadeUi = preload("res://scripts/arcade_ui.gd")

const SETTINGS_PATH := "user://settings.cfg"
const SECTION := "audio"
const DEFAULT_VOLUME: float = 1.0
const VOLUME_STEP: float = 0.05
const SILENT_DB: float = -80.0
## Chave no arquivo, barramento e rótulo de cada controle.
const CHANNELS: Array = [
	{"key": "master", "bus": &"Master", "label": "Volume geral"},
	{"key": "music", "bus": &"Music", "label": "Música", "default": 0.5},
	{"key": "vehicle", "bus": &"Vehicle", "label": "Veículo"},
	{"key": "effects", "bus": &"SFX", "label": "Efeitos"},
	{"key": "ambient", "bus": &"Ambient", "label": "Ambiente"},
]

static var _volumes: Dictionary = {}
static var _loaded: bool = false


## Lê o arquivo (se existir e for válido) e aplica os volumes. Chamadas seguintes
## só reaplicam; arquivo ausente ou inválido cai no volume padrão.
static func load_and_apply() -> void:
	if not _loaded:
		_loaded = true
		var config := ConfigFile.new()
		var error: Error = config.load(SETTINGS_PATH)
		for channel in CHANNELS:
			var fallback: float = channel.get("default", DEFAULT_VOLUME)
			var value: Variant = fallback
			if error == OK:
				value = config.get_value(SECTION, channel.key, fallback)
			_volumes[channel.key] = _sanitize(value, fallback)
	for channel in CHANNELS:
		_apply(channel.bus, _volumes[channel.key])


static func get_volume(key: String) -> float:
	return float(_volumes.get(key, DEFAULT_VOLUME))


static func set_volume(key: String, linear: float) -> void:
	_volumes[key] = clampf(linear, 0.0, 1.0)
	for channel in CHANNELS:
		if channel.key == key:
			_apply(channel.bus, _volumes[key])


## Grava os volumes preservando outras seções do arquivo.
static func save() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	for channel in CHANNELS:
		config.set_value(SECTION, channel.key, get_volume(channel.key))
	var error: Error = config.save(SETTINGS_PATH)
	if error != OK:
		push_warning("AudioSettings: não foi possível salvar %s: %s" % [SETTINGS_PATH, error_string(error)])


## Cria uma linha (rótulo, controle deslizante, porcentagem) por canal. Devolve o
## primeiro controle, para o chamador dar o foco inicial.
static func add_volume_rows(parent: Control) -> Control:
	load_and_apply()
	var first: Control = null
	for channel in CHANNELS:
		var key: String = channel.key
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 28)
		parent.add_child(row)
		var title := ArcadeUi.make_label(channel.label, 32)
		title.custom_minimum_size.x = 220.0
		row.add_child(title)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = VOLUME_STEP
		slider.value = get_volume(key)
		slider.custom_minimum_size = Vector2(420.0, 48.0)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(slider)
		var percent := ArcadeUi.make_label(_percent_text(slider.value), 32, ArcadeUi.CREAM_DIM, ArcadeUi.STRONG)
		percent.custom_minimum_size.x = 100.0
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(percent)
		slider.value_changed.connect(func(value: float) -> void:
			set_volume(key, value)
			percent.text = _percent_text(value))
		# Mouse: grava ao soltar. Teclado e controle: o chamador chama save() ao fechar.
		slider.drag_ended.connect(func(_changed: bool) -> void: save())
		# A linha em uso acende junto com o controle; o mouse leva o foco consigo.
		slider.focus_entered.connect(_light_row.bind(title, percent, true))
		slider.focus_exited.connect(_light_row.bind(title, percent, false))
		slider.mouse_entered.connect(slider.grab_focus)
		if first == null:
			first = slider
	return first


static func _light_row(title: Label, percent: Label, lit: bool) -> void:
	title.add_theme_color_override("font_color", ArcadeUi.AMBER_LIGHT if lit else ArcadeUi.CREAM)
	percent.add_theme_color_override("font_color", ArcadeUi.AMBER_LIGHT if lit else ArcadeUi.CREAM_DIM)


static func _percent_text(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


static func _sanitize(value: Variant, fallback: float) -> float:
	if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
		return fallback
	var number: float = float(value)
	if is_nan(number) or is_inf(number):
		return fallback
	return clampf(number, 0.0, 1.0)


static func _apply(bus_name: StringName, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, SILENT_DB if linear <= 0.001 else linear_to_db(linear))
	# Em zero, nada vaza (nem o mais alto dos sons).
	AudioServer.set_bus_mute(index, linear <= 0.001)
