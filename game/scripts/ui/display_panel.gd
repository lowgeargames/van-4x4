extends VBoxContainer
## Conteúdo da página Exibição: as opções que o sistema oferece, Aplicar e Restaurar padrões. As
## mudanças só valem ao aplicar; modo, monitor e resolução ainda pedem confirmação antes de gravar.

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const MenuItem = preload("res://scripts/ui/menu_item.gd")
const OptionRow = preload("res://scripts/ui/option_row.gd")
const ConfirmVideo = preload("res://scripts/ui/confirm_video.gd")
const DisplaySettings = preload("res://scripts/display_settings.gd")
const PlaytestSettings = preload("res://scripts/telemetry/playtest_settings.gd")

## Escolhas na tela, ainda não aplicadas.
var pending: Dictionary = {}
var mode_row: Button
var monitor_row: Button
var resolution_row: Button
var vsync_row: Button
var fps_row: Button
var apply_button: Button
var restore_button: Button
## Registro local de playtest (WP-07): vale na hora, sem Aplicar.
var record_row: Button
var dialog: CanvasLayer

var _monitors: Array[Dictionary] = []
var _resolutions: Array[Vector2i] = []
var _fps_values: Array[int] = []
var _note: Label
## Preferências que voltam se a mudança em teste não for confirmada.
var _revert_to: Dictionary = {}


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mode_row = _add_row("Modo")
	monitor_row = _add_row("Monitor")
	resolution_row = _add_row("Resolução")
	vsync_row = _add_row("V-Sync")
	fps_row = _add_row("Limite de FPS")
	_note = ArcadeUi.make_label("", 24, ArcadeUi.CREAM_DIM)
	_note.custom_minimum_size = Vector2(960.0, 70.0)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_note)
	apply_button = MenuItem.create("Aplicar", 38)
	add_child(apply_button)
	restore_button = MenuItem.create("Restaurar padrões", 38)
	add_child(restore_button)
	record_row = _add_row("Registro de playtest")
	var privacy := ArcadeUi.make_label("Dados da partida gravados só neste computador, sem identificar você.", 22, ArcadeUi.CREAM_DIM)
	add_child(privacy)
	record_row.changed.connect(func(index: int) -> void: PlaytestSettings.set_enabled(index == 0))
	mode_row.changed.connect(_on_mode)
	monitor_row.changed.connect(_on_monitor)
	resolution_row.changed.connect(func(index: int) -> void: _set_value("resolution", _resolutions[index]))
	vsync_row.changed.connect(func(index: int) -> void: _set_value("vsync", index == 0))
	fps_row.changed.connect(func(index: int) -> void: _set_value("fps", _fps_values[index]))
	apply_button.pressed.connect(func() -> void: _apply(pending))
	restore_button.pressed.connect(func() -> void: _apply(DisplaySettings.defaults()))


## Primeira linha, para o foco ao abrir a página.
func first_row() -> Control:
	return mode_row


## Descarta o que não foi aplicado e relê o que está valendo.
func refresh() -> void:
	if DisplaySettings.current.is_empty():
		DisplaySettings.current = DisplaySettings.load_saved()
	pending = DisplaySettings.current.duplicate()
	_monitors = DisplaySettings.monitors()
	record_row.set_choices(PackedStringArray(["Ligado", "Desligado"]), 0 if PlaytestSettings.is_enabled() else 1)
	_show()


# Reconstrói as listas conforme o modo e o monitor escolhidos.
func _show() -> void:
	var index: int = DisplaySettings.find_monitor(pending, _monitors, DisplaySettings.primary_monitor())
	var screen: Dictionary = _monitors[index]
	mode_row.set_choices(PackedStringArray(DisplaySettings.MODES.map(func(mode: String) -> String: return DisplaySettings.MODE_LABELS[mode])),
		DisplaySettings.MODES.find(pending.mode))
	monitor_row.visible = _monitors.size() > 1
	var names := PackedStringArray()
	for i in _monitors.size():
		var pixels: Vector2i = _monitors[i].size
		names.append("%d · %d × %d%s" % [i + 1, pixels.x, pixels.y, " (principal)" if i == DisplaySettings.primary_monitor() else ""])
	monitor_row.set_choices(names, index)
	var windowed: bool = pending.mode == DisplaySettings.WINDOWED
	_resolutions = DisplaySettings.resolutions(pending.mode, screen.size, screen.usable, DisplaySettings.decoration())
	var chosen: Vector2i = DisplaySettings.pick_resolution(pending.resolution, pending.mode, _resolutions, screen.usable)
	var labels := PackedStringArray()
	for option: Vector2i in _resolutions:
		labels.append("%d × %d%s" % [option.x, option.y, " (nativa)" if not windowed and option == screen.size else ""])
	resolution_row.caption = "Tamanho da janela" if windowed else "Resolução do 3D"
	resolution_row.set_choices(labels, _resolutions.find(chosen))
	vsync_row.set_choices(PackedStringArray(["Ligado", "Desligado"]), 0 if pending.vsync else 1)
	_fps_values = DisplaySettings.fps_options(screen.refresh)
	var fps := PackedStringArray()
	for value: int in _fps_values:
		fps.append(DisplaySettings.fps_label(value, screen.refresh))
	fps_row.set_choices(fps, _fps_values.find(pending.fps))
	_describe(screen, windowed)


func _describe(screen: Dictionary, windowed: bool) -> void:
	var parts := PackedStringArray()
	parts.append("Taxa do monitor: %d Hz." % roundi(screen.refresh) if screen.refresh > 0.0 else "Taxa do monitor não informada.")
	if pending.vsync:
		parts.append("Com o V-Sync ligado, os quadros não passam dessa taxa.")
	if not windowed:
		parts.append("A interface continua na resolução do monitor.")
	if pending.vsync == DisplaySettings.current.get("vsync") and DisplaySettings.is_vsync_on() != pending.vsync and DisplaySettings.can_change_window():
		parts.append("O sistema está mantendo o V-Sync %s." % ("ligado" if DisplaySettings.is_vsync_on() else "desligado"))
	if not DisplaySettings.can_change_window():
		parts.append("Janela embutida no editor: modo e tamanho valem no jogo aberto à parte.")
	_note.text = " ".join(parts)


func _on_mode(index: int) -> void:
	pending.mode = DisplaySettings.MODES[index]
	# Cada modo tem a própria lista: volta à resolução segura dele.
	pending.resolution = Vector2i.ZERO
	_show()


func _on_monitor(index: int) -> void:
	pending = DisplaySettings.with_monitor(pending, index, _monitors)
	pending.resolution = Vector2i.ZERO
	_show()


func _set_value(key: String, value: Variant) -> void:
	pending[key] = value
	_show()


func _apply(wanted: Dictionary) -> void:
	if dialog != null:
		return
	var before: Dictionary = DisplaySettings.current.duplicate()
	var after: Dictionary = wanted.duplicate()
	DisplaySettings.current = after
	DisplaySettings.apply(after, get_tree())
	pending = after.duplicate()
	_show()
	if not DisplaySettings.needs_confirmation(before, after):
		DisplaySettings.save(after)
		return
	_revert_to = before
	dialog = ConfirmVideo.new()
	dialog.name = "ConfirmVideo"
	dialog.answered.connect(_on_answer.bind(after))
	add_child(dialog)


# Só grava depois do "Manter"; qualquer outra saída devolve o que valia.
func _on_answer(keep: bool, after: Dictionary) -> void:
	dialog = null
	if keep:
		DisplaySettings.save(after)
	else:
		_revert()
	refresh()
	if is_visible_in_tree():
		apply_button.grab_focus.call_deferred()


func _revert() -> void:
	DisplaySettings.current = _revert_to
	DisplaySettings.apply(_revert_to, get_tree())


# Saindo da cena com a pergunta aberta, nada fica gravado e a imagem volta.
func _exit_tree() -> void:
	if dialog != null:
		dialog = null
		_revert()


func _add_row(label: String) -> Button:
	var row: Button = OptionRow.create(label)
	add_child(row)
	return row
