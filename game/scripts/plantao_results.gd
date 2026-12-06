extends CanvasLayer
## Resultado da missão: a celebração sobre o cenário escurecido. Tempo, distância e pontos entram
## contando; depois só o que realmente aconteceu na partida, a melhor sequência em destaque e um
## comentário ou dois. Qualquer tecla ou botão mostra tudo na hora, sem acionar o menu.
## Recebe um retrato final das estatísticas e não calcula regras.

signal restart_requested
signal menu_requested

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const MenuItem = preload("res://scripts/ui/menu_item.gd")
const KeyChip = preload("res://scripts/ui/key_chip.gd")
const Livery = preload("res://scripts/ui/livery.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")
const UiAudio = preload("res://audio/ui_audio.gd")
const Kit = preload("res://audio/audio_kit.gd")
const STUDIO_LOGO: Texture2D = preload("res://assets/ui/brand/low_gear_games.png")

## Estatísticas das façanhas, em ordem de interesse: [chave, rótulo, formato, mínimo para aparecer].
const CARDS: Array = [
	["tow_distance", "Sucata arrastada", "meters", 1.0],
	["relief_bursts", "Válvulas estouradas", "int", 1.0],
	["trees_broken", "Árvores derrubadas", "int", 1.0],
	["crates_destroyed", "Caixas destruídas", "int", 1.0],
	["best_destruction_chain", "Maior quebradeira", "int", 3.0],
	["barrels_hit", "Barris atingidos", "int", 1.0],
	["prop_points", "Pontos de bagunça", "points", 1.0],
	["longest_jump", "Maior salto", "meters", 1.0],
	["jumps", "Saltos", "int", 1.0],
	["best_combo", "Maior combo", "int", 2.0],
	["drifts", "Drifts", "int", 1.0],
	["longest_drift", "Maior drift", "seconds", 0.5],
	["drift_distance", "Distância em drift", "meters", 5.0],
	["drift_points", "Pontos de drift", "points", 1.0],
	["max_speed", "Velocidade máxima", "speed", 20.0],
	["roll_rotations", "Capotamentos", "int", 1.0],
	["pitch_rotations", "Mortais", "int", 1.0],
	["spin_rotations", "Giros horizontais", "int", 1.0],
	["longest_air_time", "Maior tempo no ar", "seconds", 0.5],
	["water_entries", "Entradas na água", "int", 1.0],
	["water_time", "Tempo na água", "time", 2.0],
	["recoveries", "Resgates", "int", 1.0],
	["turbo_time", "Tempo de turbo", "time", 2.0],
	["mud_time", "Tempo na lama", "time", 2.0],
	["rollovers", "Pousos capotados", "int", 1.0],
	["brutal_landings", "Pousos brutais", "int", 1.0],
]
const MAX_CARDS: int = 12
const TOTAL_SIZE: int = 76
const CARD_SIZE: int = 52
const QUIET_TOTAL_SIZE: int = 112
const QUIET_CARD_SIZE: int = 76
## Comentários: [chave, valor que merece o comentário, texto]. Entram no máximo os dois mais fortes.
const REMARKS: Array = [
	["trees_broken", 8.0, "A floresta manda lembranças."],
	["roll_rotations", 3.0, "Era pra testar a suspensão?"],
	["longest_jump", 45.0, "Isso aqui ainda é uma van?"],
	["max_speed", 130.0, "O fabricante não recomenda."],
	["water_time", 15.0, "Anfíbia, aparentemente."],
	["recoveries", 3.0, "A assistência técnica agradece."],
	["best_combo", 5.0, "A garantia acabou de expirar."],
	["relief_bursts", 2.0, "A válvula pediu demissão."],
	["tow_distance", 40.0, "A caçamba agora mora longe."],
	["crates_destroyed", 12.0, "O estoque não resistiu."],
	["longest_drift", 8.0, "O pneu pediu aposentadoria."],
]
const QUIET_REMARK := "Nenhum arranhão. Quase suspeito."
## Intervalo mínimo entre dois estalos de contagem.
const TICK_GAP: float = 0.065

var _results: Dictionary = {}
## Valores animados por chave: {"label", "value", "format", "box", "shown"}.
var _entries: Dictionary = {}
var _card_keys: Array[String] = []
var _remarks: Array[String] = []
var _animation: Tween
var _revealed: bool = false
var _skip_event: InputEvent
var _since_tick: float = 1.0

var _screen: Control
var _shade: Control
var _content: VBoxContainer
var _headline: Control
var _stripes: Control
var _highlight: Control
var _remark_box: VBoxContainer
var _restart: Button
var _menu: Button
var _hint: HBoxContainer
var _tick: AudioStreamPlayer
var _stamp: AudioStreamPlayer
var _finale: AudioStreamPlayer


func _ready() -> void:
	layer = 40
	hide()
	_tick = Kit.player(self, Kit.sound("ui/slider.wav"), &"UI", 1)
	_stamp = Kit.player(self, Kit.sound("stunt/star.wav"), &"SFX", 2)
	_finale = Kit.player(self, Kit.sound("stunt/finish_big.wav"), &"SFX", 1)
	_screen = Control.new()
	_screen.name = "Screen"
	_screen.theme = ArcadeUi.build_theme()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_to_group(InputDevice.CURSOR_GROUP)
	add_child(_screen)
	_shade = ArcadeUi.make_shade(Vector2(0, 0), Vector2(1, 0.35),
		PackedColorArray([Color(ArcadeUi.GRAPHITE, 0.95), Color(ArcadeUi.GRAPHITE, 0.86), Color(ArcadeUi.WINE_DEEP, 0.7)]),
		PackedFloat32Array([0.0, 0.55, 1.0]))
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_shade)


func present(final_results: Dictionary) -> void:
	_cancel_animation()
	_results = final_results.duplicate(true)
	_results.make_read_only()
	_build()
	_revealed = false
	_skip_event = null
	show()
	var sounds: Node = UiAudio.get_instance()
	if sounds != null:
		sounds.play("results")
	_animate()


func is_revealed() -> bool:
	return _revealed


## Estatísticas opcionais que apareceram, na ordem.
func get_card_keys() -> Array[String]:
	return _card_keys


func get_remarks() -> Array[String]:
	return _remarks


func has_entry(key: String) -> bool:
	return _entries.has(key)


func get_value_text(key: String) -> String:
	return (_entries[key].label as Label).text if _entries.has(key) else ""


## Mostra tudo já no valor final, sem sons pendentes.
func show_all() -> void:
	_cancel_animation()
	_stop_sounds()
	_shade.modulate.a = 1.0
	_headline.modulate.a = 1.0
	_headline.scale = Vector2.ONE
	_stripes.reveal = 1.0
	for key: String in _entries:
		var entry: Dictionary = _entries[key]
		entry.box.modulate.a = 1.0
		entry.label.scale = Vector2.ONE
		entry.shown = entry.value
		entry.label.text = _format(entry.value, entry.format)
	if _highlight != null:
		_highlight.modulate.a = 1.0
		_highlight.scale = Vector2.ONE
	_remark_box.modulate.a = 1.0
	_complete()


func dismiss() -> void:
	_cancel_animation()
	_stop_sounds()
	hide()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var button: bool = event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton
	if not button:
		return
	if _skip_event != null:
		# Os botões só ligam depois de soltar o que pulou a animação.
		if not event.is_pressed() and _same_control(event, _skip_event):
			_skip_event = null
			get_viewport().set_input_as_handled()
			_enable_buttons.call_deferred()
	elif not _revealed and event.is_pressed() and not event.is_echo():
		_skip_event = event
		get_viewport().set_input_as_handled()
		show_all()


func _process(delta: float) -> void:
	_since_tick += delta
	if visible and _hint != null and _hint.visible and _hint.get_meta("gamepad") != InputDevice.gamepad:
		_build_hint()


func _same_control(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return a.keycode == b.keycode and a.physical_keycode == b.physical_keycode
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return a.button_index == b.button_index
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return a.button_index == b.button_index
	return false


# ------------------------------------------------------------------ montagem
func _build() -> void:
	if _content != null:
		_screen.remove_child(_content.get_parent())
		_content.get_parent().queue_free()
	_entries.clear()
	_card_keys.clear()
	_highlight = null
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: Array in [["left", 124], ["right", 100], ["top", 44], ["bottom", 40]]:
		margin.add_theme_constant_override("margin_" + side[0], side[1])
	_screen.add_child(margin)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 22)
	margin.add_child(_content)
	_build_header()
	_build_totals()
	_build_body()
	_build_remarks()
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(space)
	_build_footer()


func _build_header() -> void:
	var header := HBoxContainer.new()
	_content.add_child(header)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -6)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(column)
	column.add_child(ArcadeUi.make_label("Missão concluída", 30, ArcadeUi.AMBER, ArcadeUi.STRONG))
	_headline = ArcadeUi.make_title("Água de volta!", 132, ArcadeUi.CREAM, ArcadeUi.WINE)
	_headline.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_headline)
	_stripes = Livery.create(640.0, 30.0)
	column.add_child(_stripes)
	var logo := TextureRect.new()
	logo.texture = STUDIO_LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(190.0, 146.0)
	logo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	header.add_child(logo)


func _build_totals() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 96)
	_content.add_child(row)
	var size: int = QUIET_TOTAL_SIZE if _is_quiet() else TOTAL_SIZE
	_metric(row, "elapsed_time", "Tempo", "time", size)
	_metric(row, "distance", "Distância", "distance", size)
	if float(_results.get("points", 0)) > 0.0:
		_metric(row, "points", "Pontos de façanhas", "points", size, ArcadeUi.AMBER_LIGHT)


# Partida com pouco a contar: os números crescem para a tela não ficar vazia.
func _is_quiet() -> bool:
	return _shown_cards().size() <= 3 and int(_results.get("best_sequence_points", 0)) <= 0


func _shown_cards() -> Array:
	var shown: Array = []
	for card: Array in CARDS:
		if shown.size() < MAX_CARDS and float(_results.get(card[0], 0)) >= card[3]:
			shown.append(card)
	return shown


func _build_body() -> void:
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 64)
	_content.add_child(body)
	var shown: Array = _shown_cards()
	var quiet: bool = _is_quiet()
	var best: int = _results.get("best_sequence_points", 0)
	if not shown.is_empty():
		var grid := GridContainer.new()
		grid.columns = mini(shown.size(), 4 if best > 0 else 6)
		grid.add_theme_constant_override("h_separation", 46)
		grid.add_theme_constant_override("v_separation", 14)
		grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		body.add_child(grid)
		for card: Array in shown:
			_card_keys.append(card[0])
			var box: Control = _metric(grid, card[0], card[1], card[2], QUIET_CARD_SIZE if quiet else CARD_SIZE)
			box.custom_minimum_size.x = 320.0 if quiet else 214.0
	if best > 0:
		_build_highlight(body)
	body.visible = body.get_child_count() > 0


# A melhor sequência ganha uma placa própria, carimbada no fim.
func _build_highlight(parent: Control) -> void:
	var plate := PanelContainer.new()
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var box := StyleBoxFlat.new()
	box.bg_color = Color(ArcadeUi.WINE, 0.92)
	box.set_corner_radius_all(14)
	box.skew = Vector2(0.08, 0.0)
	box.content_margin_left = 44.0
	box.content_margin_right = 36.0
	box.content_margin_top = 18.0
	box.content_margin_bottom = 24.0
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_offset = Vector2(8, 10)
	box.shadow_size = 2
	plate.add_theme_stylebox_override("panel", box)
	parent.add_child(plate)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	plate.add_child(column)
	column.add_child(ArcadeUi.make_label("Sua melhor sequência", 30, ArcadeUi.CREAM, ArcadeUi.STRONG))
	_metric(column, "best_sequence_points", "", "bonus", 92, ArcadeUi.AMBER_LIGHT)
	var feats: int = _results.get("best_sequence_feats", 0)
	var detail: String = "%d façanhas de uma vez só" % feats if feats >= 2 else "Uma façanha caprichada"
	column.add_child(ArcadeUi.make_label(detail, 28, ArcadeUi.CREAM))
	_highlight = plate


func _build_remarks() -> void:
	_remarks = choose_remarks(_results)
	_remark_box = VBoxContainer.new()
	_remark_box.add_theme_constant_override("separation", 4)
	_content.add_child(_remark_box)
	for text: String in _remarks:
		_remark_box.add_child(ArcadeUi.make_label("“%s”" % text, 36, ArcadeUi.CREAM_DIM, ArcadeUi.STRONG))


func _build_footer() -> void:
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 40)
	_content.add_child(footer)
	_restart = MenuItem.create("Jogar novamente", 58)
	_menu = MenuItem.create("Menu principal", 42)
	for button: Button in [_restart, _menu]:
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.disabled = true
		button.modulate.a = 0.0
		footer.add_child(button)
	_restart.pressed.connect(_request_restart)
	_menu.pressed.connect(_request_menu)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(space)
	_hint = HBoxContainer.new()
	_hint.add_theme_constant_override("separation", 12)
	_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(_hint)
	_build_hint()


func _build_hint() -> void:
	for child: Node in _hint.get_children():
		child.queue_free()
	_hint.set_meta("gamepad", InputDevice.gamepad)
	_hint.add_child(KeyChip.for_action(&"skip", InputDevice.gamepad, 34.0))
	_hint.add_child(ArcadeUi.make_label("pular", 24, ArcadeUi.CREAM_DIM))


# Um número com rótulo. A largura final fica reservada para nada se deslocar na contagem.
func _metric(parent: Control, key: String, caption: String, format: String, font_size: int, color: Color = ArcadeUi.CREAM) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -8)
	parent.add_child(box)
	if not caption.is_empty():
		box.add_child(ArcadeUi.make_label(caption, 24, ArcadeUi.CREAM_DIM, ArcadeUi.STRONG))
	var value: float = float(_results.get(key, 0))
	var label := ArcadeUi.make_title("", font_size, color)
	label.text = _format(value, format)
	label.custom_minimum_size.x = ArcadeUi.DISPLAY.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 8.0
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(label)
	_entries[key] = {"label": label, "value": value, "format": format, "box": box, "shown": value}
	return box


static func choose_remarks(results: Dictionary) -> Array[String]:
	var ranked: Array = []
	for remark: Array in REMARKS:
		var strength: float = float(results.get(remark[0], 0)) / float(remark[1])
		if strength >= 1.0:
			ranked.append([strength, remark[2]])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var chosen: Array[String] = []
	for item: Array in ranked.slice(0, 2):
		chosen.append(item[1])
	if (chosen.is_empty() and int(results.get("jumps", 0)) == 0 and int(results.get("trees_broken", 0)) == 0
			and int(results.get("crates_destroyed", 0)) == 0 and int(results.get("recoveries", 0)) == 0 and int(results.get("rotations", 0)) == 0):
		chosen.append(QUIET_REMARK)
	return chosen


static func _format(value: float, format: String) -> String:
	match format:
		"time":
			return ArcadeUi.format_time(value)
		"distance":
			return ArcadeUi.format_decimal(value / 1000.0, 2) + " km" if value >= 1000.0 else "%d m" % roundi(value)
		"meters":
			return ArcadeUi.format_decimal(value) + " m"
		"seconds":
			return ArcadeUi.format_decimal(value) + " s"
		"speed":
			return "%d km/h" % roundi(value)
		"bonus":
			return "+" + ArcadeUi.format_thousands(roundi(value))
	return ArcadeUi.format_thousands(roundi(value))


# ------------------------------------------------------------------ apresentação
func _animate() -> void:
	_shade.modulate.a = 0.0
	_headline.modulate.a = 0.0
	_stripes.reveal = 0.0
	_remark_box.modulate.a = 0.0
	for key: String in _entries:
		var entry: Dictionary = _entries[key]
		entry.box.modulate.a = 0.0
		entry.shown = 0.0
		entry.label.text = _format(0.0, entry.format)
	_animation = create_tween().set_parallel(true)
	_animation.tween_property(_shade, "modulate:a", 1.0, 0.4)
	_headline.pivot_offset = Vector2(0.0, 90.0)
	_headline.scale = Vector2.ONE * 1.35
	_animation.tween_property(_headline, "modulate:a", 1.0, 0.18).set_delay(0.2)
	_animation.tween_property(_headline, "scale", Vector2.ONE, 0.5).set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_animation.tween_property(_stripes, "reveal", 1.0, 0.5).set_delay(0.45).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	var at: float = 0.7
	for key: String in ["elapsed_time", "distance", "points"]:
		if _entries.has(key):
			_count(key, at, 0.9)
			at += 0.28
	at += 0.55
	var step: float = minf(0.14, 1.4 / maxf(1.0, _card_keys.size()))
	for key: String in _card_keys:
		_count(key, at, 0.42)
		at += step
	if not _card_keys.is_empty():
		at += 0.35
	if _highlight != null:
		_highlight.modulate.a = 0.0
		_highlight.scale = Vector2.ONE * 1.3
		_animation.tween_callback(func() -> void: _highlight.pivot_offset = _highlight.size * 0.5).set_delay(at)
		_animation.tween_property(_highlight, "modulate:a", 1.0, 0.12).set_delay(at)
		_animation.tween_property(_highlight, "scale", Vector2.ONE, 0.36).set_delay(at).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_count("best_sequence_points", at + 0.1, 0.75, false)
		_animation.tween_callback(_play_finale.bind(float(_entries.best_sequence_points.value))).set_delay(at + 0.85)
		at += 1.25
	elif _entries.has("points"):
		_animation.tween_callback(_play_finale.bind(float(_entries.points.value))).set_delay(at)
		at += 0.4
	_animation.tween_property(_remark_box, "modulate:a", 1.0, 0.3).set_delay(at)
	if not _remarks.is_empty():
		at += 0.35
	_animation.tween_callback(_complete).set_delay(at + 0.1)


# Um número entra, sobe acelerando e freando, e bate no valor final.
func _count(key: String, delay: float, duration: float, stamp: bool = true) -> void:
	var entry: Dictionary = _entries[key]
	var label: Label = entry.label
	_animation.tween_property(entry.box, "modulate:a", 1.0, 0.14).set_delay(delay)
	_animation.tween_method(_set_shown.bind(key), 0.0, entry.value, duration).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_animation.tween_callback(func() -> void:
		label.pivot_offset = Vector2(label.size.x * 0.3, label.size.y * 0.6)
		label.scale = Vector2.ONE * 1.22
		if stamp:
			Kit.shot(_stamp, -15.0, 1.0)).set_delay(delay + duration)
	_animation.tween_property(label, "scale", Vector2.ONE, 0.22).set_delay(delay + duration + 0.02).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_shown(value: float, key: String) -> void:
	var entry: Dictionary = _entries[key]
	var text: String = _format(value, entry.format)
	if text == (entry.label as Label).text:
		return
	entry.shown = value
	entry.label.text = text
	# Estalos curtos acompanham a subida, um de cada vez, mais agudos perto do fim.
	if _since_tick >= TICK_GAP:
		_since_tick = 0.0
		var done: float = clampf(value / maxf(entry.value, 0.001), 0.0, 1.0)
		Kit.shot(_tick, -4.0, 0.85 + 0.6 * done)


func _play_finale(points: float) -> void:
	_finale.stream = Kit.sound("stunt/finish_big.wav" if points >= 900.0 else "stunt/finish_mid.wav")
	Kit.shot(_finale, -5.0)


func _complete() -> void:
	_revealed = true
	_hint.visible = false
	for button: Button in [_restart, _menu]:
		button.modulate.a = 1.0
	if _skip_event == null:
		_enable_buttons()


func _enable_buttons() -> void:
	if not visible or not _revealed or not _restart.disabled:
		return
	_restart.disabled = false
	_menu.disabled = false
	_restart.grab_focus()


func _stop_sounds() -> void:
	for player: AudioStreamPlayer in [_tick, _stamp, _finale]:
		player.stop()


func _cancel_animation() -> void:
	if _animation != null and _animation.is_valid():
		_animation.kill()
	_animation = null


func _request_restart() -> void:
	_leave(restart_requested)


func _request_menu() -> void:
	_leave(menu_requested)


func _leave(request: Signal) -> void:
	_restart.disabled = true
	_menu.disabled = true
	dismiss()
	request.emit()


func _exit_tree() -> void:
	_cancel_animation()
