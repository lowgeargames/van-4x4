extends CanvasLayer
## Encerramento do plantão (WP-12E): à esquerda a conquista (pontuação, as quatro etapas e o que
## realmente aconteceu na partida), à direita os créditos subindo, ao som do saxofone. Tudo entra aos poucos,
## em uns 12 a 18 s; qualquer tecla ou botão mostra tudo na hora, sem acionar o menu.
## Recebe um retrato final das estatísticas e não calcula regras.

signal restart_requested
signal menu_requested

const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const MenuItem = preload("res://scripts/ui/menu_item.gd")
const KeyChip = preload("res://scripts/ui/key_chip.gd")
const Livery = preload("res://scripts/ui/livery.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")
const EndingCredits = preload("res://scripts/ui/ending_credits.gd")
const UiAudio = preload("res://audio/ui_audio.gd")
const Kit = preload("res://audio/audio_kit.gd")
const Music = preload("res://audio/music_director.gd")

## As quatro etapas, na ordem do plantão.
const MISSIONS: Array[String] = ["Gerador resgatado", "Repetidor energizado", "Módulo transportado", "Abastecimento restabelecido"]
## Colunas de estatísticas: [título, [chave, rótulo, formato, mínimo para aparecer]...]. Zeros não entram.
const GROUPS: Array = [
	["Pilotagem", [
		["max_speed", "Velocidade máxima", "speed", 20.0],
		["jumps", "Saltos", "int", 1.0],
		["longest_jump", "Maior salto", "meters", 1.0],
		["longest_air_time", "Maior tempo no ar", "seconds", 0.5],
		["total_air_time", "Tempo total no ar", "seconds", 1.0],
		["clean_landings", "Pousos limpos", "int", 1.0],
		["brutal_landings", "Pousos brutais", "int", 1.0],
		["turbo_time", "Tempo de turbo", "time", 2.0],
		["mud_time", "Tempo na lama", "time", 2.0],
		["water_entries", "Entradas na água", "int", 1.0],
		["water_time", "Tempo na água", "time", 2.0],
		["recoveries", "Resgates", "int", 1.0],
	]],
	["Manobras", [
		["best_combo", "Maior combo", "int", 2.0],
		["drifts", "Drifts", "int", 1.0],
		["longest_drift", "Maior drift", "seconds", 0.5],
		["drift_time", "Tempo em drift", "seconds", 1.0],
		["drift_distance", "Distância em drift", "meters", 5.0],
		["drift_points", "Pontos de drift", "points", 1.0],
		["pitch_rotations", "Mortais", "int", 1.0],
		["spin_rotations", "Giros horizontais", "int", 1.0],
		["roll_rotations", "Capotamentos", "int", 1.0],
		["rollovers", "Pousos capotados", "int", 1.0],
		["points", "Pontos de façanhas", "points", 1.0],
	]],
	["Bagunça e serviço", [
		["trees_broken", "Árvores derrubadas", "int", 1.0],
		["tree_points", "Pontos de árvores", "points", 1.0],
		["crates_destroyed", "Caixas destruídas", "int", 1.0],
		["best_destruction_chain", "Maior quebradeira", "int", 3.0],
		["barrels_hit", "Barris atingidos", "int", 1.0],
		["cones_hit", "Cones atingidos", "int", 1.0],
		["prop_points", "Pontos de bagunça", "points", 1.0],
		["tow_connections", "Engates do guincho", "int", 1.0],
		["tow_distance", "Sucata arrastada", "meters", 1.0],
		["relief_bursts", "Válvulas estouradas", "int", 1.0],
	]],
]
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
const COLUMN_WIDTH: float = 392.0
const SCROLL_SPEED: float = 520.0
const SKIP_CREDITS := "Pular créditos"
const REPLAY_CREDITS := "Rever créditos"
## Ritmo da revelação, em segundos (WP-12E.2): título, pontuação, números, etapas e estatísticas.
const CREDITS_AT: float = 1.2
const SCORE_AT: float = 1.5
const SCORE_TIME: float = 2.4
const METRICS_AT: float = 4.0
const MISSIONS_AT: float = 6.0
const MISSION_STEP: float = 0.5
const STATS_AT: float = 8.0
## As estatísticas se repartem por esta janela, entre um passo mínimo e um máximo.
const STATS_WINDOW: float = 7.5
const STAT_STEP := Vector2(0.22, 0.5)

var credits: EndingCredits

var _results: Dictionary = {}
## Valores animados por chave: {"label", "value", "format", "box", "shown"}.
var _entries: Dictionary = {}
var _card_keys: Array[String] = []
var _remarks: Array[String] = []
var _chips: Array[Control] = []
## Título de cada coluna e a primeira estatística dela, para entrarem juntos.
var _headers: Array = []
var _animation: Tween
var _revealed: bool = false
var _skip_event: InputEvent
var _since_tick: float = 1.0

var _screen: Control
var _shade: Control
var _content: Control
var _headline: Control
var _subtitle: Control
var _stripes: Control
var _highlight: Control
var _stats: ScrollContainer
var _remark_box: VBoxContainer
var _restart: Button
var _menu: Button
var _credits_button: Button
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
	# Atrás dos créditos o fundo escurece aos poucos, sem borda: a Serra continua à vista.
	var dusk := ArcadeUi.make_shade(Vector2(0, 0), Vector2(1, 0),
		PackedColorArray([Color(ArcadeUi.GRAPHITE, 0.0), Color(ArcadeUi.GRAPHITE, 0.44), Color(ArcadeUi.GRAPHITE, 0.56)]),
		PackedFloat32Array([0.0, 0.45, 1.0]))
	dusk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dusk.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	dusk.offset_left = -820.0
	_shade.add_child(dusk)


func present(final_results: Dictionary) -> void:
	_cancel_animation()
	_results = final_results.duplicate(true)
	_results.make_read_only()
	_build()
	_revealed = false
	_skip_event = null
	show()
	# A rádio sai de cena e o saxofone entra.
	Music.ending()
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
	_subtitle.modulate.a = 1.0
	_stripes.reveal = 1.0
	for chip: Control in _chips:
		chip.modulate.a = 1.0
	for header: Array in _headers:
		header[0].modulate.a = 1.0
	for key: String in _entries:
		var entry: Dictionary = _entries[key]
		entry.box.modulate.a = 1.0
		entry.label.scale = Vector2.ONE
		entry.label.self_modulate = Color.WHITE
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
	if credits != null:
		credits.clear()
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
	if not visible:
		return
	if _hint != null and _hint.visible and _hint.get_meta("gamepad") != InputDevice.gamepad:
		_build_hint()
	if _revealed:
		# Cima e baixo percorrem as estatísticas quando elas não cabem.
		var axis: float = Input.get_axis("ui_up", "ui_down")
		if not is_zero_approx(axis):
			_stats.scroll_vertical += roundi(axis * SCROLL_SPEED * delta)
		_credits_button.text = SKIP_CREDITS if credits.running else REPLAY_CREDITS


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
		_screen.remove_child(_content)
		_content.queue_free()
	_entries.clear()
	_card_keys.clear()
	_chips.clear()
	_headers.clear()
	_highlight = null
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: Array in [["left", 72], ["right", 60], ["top", 30], ["bottom", 28]]:
		margin.add_theme_constant_override("margin_" + side[0], side[1])
	_screen.add_child(margin)
	_content = margin
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	margin.add_child(row)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 14)
	row.add_child(column)
	credits = EndingCredits.new()
	row.add_child(credits)
	credits.clear()
	_build_header(column)
	_build_totals(column)
	_build_missions(column)
	_build_stats(column)
	_build_remarks(column)
	_build_footer(column)


func _build_header(parent: Control) -> void:
	var header := VBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	parent.add_child(header)
	_headline = ArcadeUi.make_title("Plantão concluído!", 94, ArcadeUi.CREAM, ArcadeUi.WINE)
	_headline.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	header.add_child(_headline)
	_subtitle = ArcadeUi.make_label("A Serra sobreviveu. A van também.", 32, ArcadeUi.AMBER_LIGHT, ArcadeUi.STRONG)
	header.add_child(_subtitle)
	_stripes = Livery.create(560.0, 22.0)
	header.add_child(_stripes)


# Pontuação em destaque, tempo, distância e a melhor sequência.
func _build_totals(parent: Control) -> void:
	# Em fluxo: números enormes quebram a linha em vez de empurrar os créditos para fora da tela.
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 40)
	parent.add_child(row)
	if float(_results.get("total_points", 0)) > 0.0:
		_metric(row, "total_points", "Pontuação final", "points", 92, ArcadeUi.AMBER_LIGHT)
	_metric(row, "elapsed_time", "Tempo de plantão", "time", 44)
	_metric(row, "distance", "Distância", "distance", 44)
	if int(_results.get("best_sequence_points", 0)) > 0:
		_build_highlight(row)
	for box: Node in row.get_children():
		(box as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER


# A melhor sequência ganha uma placa própria, carimbada no fim.
func _build_highlight(parent: Control) -> void:
	var plate := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(ArcadeUi.WINE, 0.92)
	box.set_corner_radius_all(14)
	box.skew = Vector2(0.08, 0.0)
	box.content_margin_left = 30.0
	box.content_margin_right = 30.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 12.0
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_offset = Vector2(6, 8)
	box.shadow_size = 2
	plate.add_theme_stylebox_override("panel", box)
	parent.add_child(plate)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -6)
	plate.add_child(column)
	column.add_child(ArcadeUi.make_label("Melhor sequência", 22, ArcadeUi.CREAM, ArcadeUi.STRONG))
	_metric(column, "best_sequence_points", "", "bonus", 44, ArcadeUi.AMBER_LIGHT)
	var feats: int = _results.get("best_sequence_feats", 0)
	column.add_child(ArcadeUi.make_label("%d façanhas de uma vez" % feats if feats >= 2 else "Uma façanha caprichada", 20, ArcadeUi.CREAM))
	_highlight = plate


func _build_missions(parent: Control) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 30)
	flow.add_theme_constant_override("v_separation", 6)
	parent.add_child(flow)
	for i in mini(int(_results.get("services_completed", MISSIONS.size())), MISSIONS.size()):
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 8)
		var mark := Control.new()
		mark.custom_minimum_size = Vector2(20.0, 20.0)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mark.draw.connect(func() -> void: ArcadeUi.draw_diamond(mark, Vector2(10.0, 10.0), 9.0, ArcadeUi.AMBER))
		chip.add_child(mark)
		chip.add_child(ArcadeUi.make_label(MISSIONS[i], 26, ArcadeUi.CREAM, ArcadeUi.STRONG))
		flow.add_child(chip)
		_chips.append(chip)


func _build_stats(parent: Control) -> void:
	_stats = ScrollContainer.new()
	_stats.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(_stats)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 34)
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats.add_child(columns)
	for group: Array in GROUPS:
		var shown: Array = (group[1] as Array).filter(func(card: Array) -> bool: return float(_results.get(card[0], 0)) >= card[3])
		if shown.is_empty():
			continue
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", -2)
		column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		column.custom_minimum_size.x = COLUMN_WIDTH
		columns.add_child(column)
		var header := ArcadeUi.make_label(group[0], 26, ArcadeUi.AMBER, ArcadeUi.STRONG)
		column.add_child(header)
		_headers.append([header, shown[0][0]])
		for card: Array in shown:
			_card_keys.append(card[0])
			_stat_row(column, card[0], card[1], card[2])


# Rótulo à esquerda, valor à direita.
func _stat_row(parent: Control, key: String, caption: String, format: String) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var title := ArcadeUi.make_label(caption, 23, ArcadeUi.CREAM_DIM)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var value: float = float(_results.get(key, 0))
	var label := ArcadeUi.make_label(_format(value, format), 25, ArcadeUi.CREAM, ArcadeUi.STRONG)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(label)
	_entries[key] = {"label": label, "value": value, "format": format, "box": row, "shown": value}


func _build_remarks(parent: Control) -> void:
	_remarks = choose_remarks(_results)
	_remark_box = VBoxContainer.new()
	_remark_box.add_theme_constant_override("separation", -2)
	parent.add_child(_remark_box)
	for text: String in _remarks:
		_remark_box.add_child(ArcadeUi.make_label("“%s”" % text, 28, ArcadeUi.CREAM_DIM, ArcadeUi.STRONG))


func _build_footer(parent: Control) -> void:
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 34)
	parent.add_child(footer)
	_restart = MenuItem.create("Jogar novamente", 48)
	_menu = MenuItem.create("Menu principal", 36)
	_credits_button = MenuItem.create(SKIP_CREDITS, 30)
	for button: Button in [_restart, _menu, _credits_button]:
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.disabled = true
		button.modulate.a = 0.0
		# Cima e baixo ficam para as estatísticas.
		button.focus_neighbor_top = ^"."
		button.focus_neighbor_bottom = ^"."
		footer.add_child(button)
	_restart.pressed.connect(_request_restart)
	_menu.pressed.connect(_request_menu)
	_credits_button.pressed.connect(_toggle_credits)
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
	_hint.add_child(ArcadeUi.make_label("mostrar tudo", 24, ArcadeUi.CREAM_DIM))


# Um número grande com rótulo. A largura final fica reservada para nada se deslocar na contagem.
func _metric(parent: Control, key: String, caption: String, format: String, font_size: int, color: Color = ArcadeUi.CREAM) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -10)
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
# Roteiro do encerramento: cada bloco tem sua hora, e os créditos sobem junto.
func _animate() -> void:
	_shade.modulate.a = 0.0
	_headline.modulate.a = 0.0
	_subtitle.modulate.a = 0.0
	_stripes.reveal = 0.0
	_remark_box.modulate.a = 0.0
	for chip: Control in _chips:
		chip.modulate.a = 0.0
	for header: Array in _headers:
		header[0].modulate.a = 0.0
	for key: String in _entries:
		var entry: Dictionary = _entries[key]
		entry.box.modulate.a = 0.0
		entry.shown = 0.0
		entry.label.text = _format(0.0, entry.format)
	_animation = create_tween().set_parallel(true)
	_animation.tween_property(_shade, "modulate:a", 1.0, 0.6)
	_headline.pivot_offset = Vector2(0.0, 70.0)
	_headline.scale = Vector2.ONE * 1.35
	_animation.tween_property(_headline, "modulate:a", 1.0, 0.18).set_delay(0.2)
	_animation.tween_property(_headline, "scale", Vector2.ONE, 0.5).set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_animation.tween_property(_stripes, "reveal", 1.0, 0.7).set_delay(0.55).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_animation.tween_property(_subtitle, "modulate:a", 1.0, 0.5).set_delay(0.75)
	_animation.tween_callback(credits.start).set_delay(CREDITS_AT)

	if _entries.has("total_points"):
		_count("total_points", SCORE_AT, SCORE_TIME, true, true)
		_animation.tween_callback(_play_finale.bind(float(_entries.total_points.value))).set_delay(SCORE_AT + SCORE_TIME)

	_count("elapsed_time", METRICS_AT, 0.9, false, true)
	_count("distance", METRICS_AT + 0.55, 0.9, false, true)
	if _highlight != null:
		var stamp_at: float = METRICS_AT + 1.15
		_highlight.modulate.a = 0.0
		_highlight.scale = Vector2.ONE * 1.3
		_animation.tween_callback(func() -> void: _highlight.pivot_offset = _highlight.size * 0.5).set_delay(stamp_at)
		_animation.tween_property(_highlight, "modulate:a", 1.0, 0.12).set_delay(stamp_at)
		_animation.tween_property(_highlight, "scale", Vector2.ONE, 0.36).set_delay(stamp_at).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_count("best_sequence_points", stamp_at + 0.1, 0.7, false, true)

	var at: float = MISSIONS_AT
	for chip: Control in _chips:
		_animation.tween_property(chip, "modulate:a", 1.0, 0.3).set_delay(at)
		_animation.tween_callback(Kit.shot.bind(_stamp, -15.0, 1.0)).set_delay(at)
		at += MISSION_STEP

	# Uma estatística de cada vez, coluna a coluna, sem estalos: só um toque leve quando a coluna começa.
	at = STATS_AT
	var step: float = clampf(STATS_WINDOW / maxf(1.0, _card_keys.size()), STAT_STEP.x, STAT_STEP.y)
	for key: String in _card_keys:
		for header: Array in _headers:
			if header[1] == key:
				_animation.tween_property(header[0], "modulate:a", 1.0, 0.35).set_delay(at)
				_animation.tween_callback(Kit.shot.bind(_stamp, -19.0, 1.15)).set_delay(at)
		_count(key, at, 0.7, false, false)
		var label: Label = _entries[key].label
		label.self_modulate = Color(1.0, 0.72, 0.3)
		_animation.tween_property(label, "self_modulate", Color.WHITE, 0.9).set_delay(at + 0.5)
		at += step
	at += 0.7
	_animation.tween_property(_remark_box, "modulate:a", 1.0, 0.5).set_delay(at)
	_animation.tween_callback(_complete).set_delay(at + 0.5)


# Um número entra, sobe acelerando e freando, e bate no valor final.
func _count(key: String, delay: float, duration: float, stamp: bool, ticks: bool) -> void:
	var entry: Dictionary = _entries[key]
	var label: Label = entry.label
	_animation.tween_property(entry.box, "modulate:a", 1.0, 0.3).set_delay(delay)
	_animation.tween_method(_set_shown.bind(key, ticks), 0.0, entry.value, duration).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_animation.tween_callback(func() -> void:
		label.pivot_offset = Vector2(label.size.x * 0.3, label.size.y * 0.6)
		label.scale = Vector2.ONE * 1.18
		if stamp:
			Kit.shot(_stamp, -13.0, 1.0)).set_delay(delay + duration)
	_animation.tween_property(label, "scale", Vector2.ONE, 0.22).set_delay(delay + duration + 0.02).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_shown(value: float, key: String, ticks: bool) -> void:
	var entry: Dictionary = _entries[key]
	var text: String = _format(value, entry.format)
	if text == (entry.label as Label).text:
		return
	entry.shown = value
	entry.label.text = text
	# Estalos curtos acompanham a subida, um de cada vez, mais agudos perto do fim.
	if ticks and _since_tick >= TICK_GAP:
		_since_tick = 0.0
		var done: float = clampf(value / maxf(entry.value, 0.001), 0.0, 1.0)
		Kit.shot(_tick, -4.0, 0.85 + 0.6 * done)


func _play_finale(points: float) -> void:
	_finale.stream = Kit.sound("stunt/finish_big.wav" if points >= 900.0 else "stunt/finish_mid.wav")
	Kit.shot(_finale, -5.0)


func _complete() -> void:
	var first: bool = not _revealed
	_revealed = true
	_hint.visible = false
	for button: Button in [_restart, _menu, _credits_button]:
		button.modulate.a = 1.0
	# Pulada a revelação, os créditos seguem de onde estão.
	if first and not credits.started:
		credits.start()
	if _skip_event == null:
		_enable_buttons()


func _enable_buttons() -> void:
	if not visible or not _revealed or not _restart.disabled:
		return
	_restart.disabled = false
	_menu.disabled = false
	_credits_button.disabled = false
	_restart.grab_focus()


func _toggle_credits() -> void:
	if credits.running:
		credits.finish()
	else:
		credits.start()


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
	_credits_button.disabled = true
	dismiss()
	request.emit()


func _exit_tree() -> void:
	_cancel_animation()
