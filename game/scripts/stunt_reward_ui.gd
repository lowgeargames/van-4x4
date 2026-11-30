extends CanvasLayer

const StuntMonitor = preload("res://scripts/stunt_monitor.gd")
const ArcadeUi = preload("res://scripts/arcade_ui.gd")

const MESSAGES: Dictionary = {
	# Intensidade definida apenas pelas estrelas já calculadas pelo monitor.
	1: [
		"Isso era pra ser um salto?", "Até que saiu do chão!",
		"O chão já sentiu saudade!", "Tá pegando o jeito!",
		"Quase um voo!", "Foi um bom começo!",
		"A van deu um pulinho!", "Tentativa honesta!",
		"Foi quase bonito!", "Ainda tá inteira!",
		"Era pra ser assim?", "Pouso tecnicamente realizado!",
	],
	2: [
		"Agora sim, um salto!", "Entrega expressa!",
		"A suspensão vai reclamar!", "Nada mal pra uma van!",
		"O caminho ficou pra trás!", "Esse pouso vai pra conta!",
		"Isso merece um replay!", "Quem precisa de estrada?",
		"Voou longe!", "Isso não tava no manual!",
		"Tá tudo sob controle…", "Como se nada tivesse acontecido!",
		"Pouso de profissional!", "Nem arranhou a pintura!",
		"Tudo calculado!", "A suspensão agradece!",
		"O chão veio muito rápido!", "O seguro não cobre!",
		"O mecânico vai chorar!", "A oficina vai ter trabalho!",
	],
	3: [
		"Newton não aprovou!", "A van tem asas?!",
		"A física pediu demissão!", "Esqueceram de avisar a gravidade!",
		"Isso não é uma pista de pouso!", "Essa van não conhece limites!",
		"Alguém avisa o controle aéreo!", "O cliente vai receber por via aérea!",
		"Destino: órbita!", "Decolagem não autorizada!",
		"360° de pura competência!", "Pirueta de duas toneladas!",
		"Aterrissagem cinematográfica!", "Cadê o lado de cima?!",
	],
}
const LANDING_TYPE_LABELS: Array[String] = ["Pouso suave", "Pouso firme", "Pouso brutal", "Capotou"]
# Chamada da façanha recém-concluída durante a sequência.
const FEAT_TITLES: Dictionary = {&"jump": "Salto!", &"roll": "Capotamento!", &"pitch": "Mortal!", &"spin": "Giro completo!"}
const BIG_JUMP_TITLE := "Salto insano!"
## A partir desta distância o salto ganha a chamada maior, em metros.
const BIG_JUMP: float = 30.0
## Margem esquerda, alinhada ao objetivo.
const COLUMN_X: float = 52.0

@export_range(1.0, 5.0, 0.1) var result_duration: float = 2.8
@export var show_session_total: bool = true
@export var mission_panel_path: NodePath = NodePath("../RepairAntenna/MissionUI/Panel")
@export var objective_marker_path: NodePath = NodePath("../ObjectiveUI/ObjectiveMarker")
@export var driving_hud_panel_path: NodePath = NodePath("../DrivingHUD/Panel")

const RewardArt = preload("res://scripts/stunt_reward_art.gd")
var _tween: Tween
var _spin_tween: Tween
var _shown_serial: int = -1
var _generation: int = 0
var _mode: String = "hidden"
var _placed: bool = false
var _last_messages: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _protected_controls: Array[Control] = []
var _star_pool: Array[Control] = []
@onready var _monitor: StuntMonitor = $StuntMonitor
@onready var _panel: PanelContainer = $Reward
@onready var _title: Label = $Reward/Margin/Content/Title
@onready var _points: Label = $Reward/Margin/Content/Score/Points
@onready var _combo: Label = $Reward/Margin/Content/Score/Combo
@onready var _stars: HBoxContainer = $Reward/Margin/Content/Stars
@onready var _total: Label = $Reward/Margin/Content/Total
@onready var _stats: Label = $Reward/Margin/Content/Stats
@onready var _landing: Label = $Reward/Margin/Content/Landing
@onready var _burst: Control = $Reward/Burst


func _ready() -> void:
	_rng.randomize()
	_add_shade()
	for path in [mission_panel_path, objective_marker_path, driving_hud_panel_path, NodePath("../SessionUI/Center/Panel")]:
		var control := get_node_or_null(path) as Control
		if control != null:
			_protected_controls.append(control)
	_monitor.sequence_updated.connect(_show_sequence)
	_monitor.flight_cancelled.connect(_hide_reward)
	_monitor.stunt_landed.connect(_show_result)
	_panel.resized.connect(_update_pivot)
	get_viewport().size_changed.connect(_viewport_changed)
	set_process(false)


# Um degradê atrás das letras, para ler contra o céu claro sem virar painel. Sobra além do bloco,
# numa moldura própria (o contêiner redimensionaria o degradê e deixaria a borda à vista).
func _add_shade() -> void:
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := ArcadeUi.make_shade(Vector2(0.5, 0.5), Vector2(1.0, 0.5),
		PackedColorArray([Color(ArcadeUi.GRAPHITE, 0.46), Color(ArcadeUi.GRAPHITE, 0.24), Color(ArcadeUi.GRAPHITE, 0.0)]),
		PackedFloat32Array([0.0, 0.55, 1.0]), true)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.offset_left = -260.0
	shade.offset_top = -110.0
	shade.offset_right = 140.0
	shade.offset_bottom = 110.0
	frame.add_child(shade)
	_panel.add_child(frame)
	_panel.move_child(frame, 0)
	# A explosão passa por trás das letras.
	_panel.move_child(_burst, 1)


func _blocked(rect: Rect2) -> bool:
	for control in _protected_controls:
		if is_instance_valid(control) and control.is_visible_in_tree() and rect.grow(20.0).intersects(control.get_global_rect()):
			return true
	return false


func _process(_delta: float) -> void:
	if not visible:
		_hide_panel()
		return
	if _placed:
		# Mantém a posição durante a apresentação. Se um marcador móvel a invadir,
		# oculta só este feedback até liberar espaço, sem disputar o marcador.
		_panel.visible = not _blocked(_panel.get_global_rect())


func _viewport_changed() -> void:
	_placed = false
	_layout_presentation.call_deferred(_generation)


func _update_pivot() -> void:
	_panel.pivot_offset = Vector2.ZERO


func _layout_presentation(generation: int) -> void:
	if generation != _generation or _mode == "hidden":
		return
	_panel.reset_size()
	_update_pivot()
	_points.pivot_offset = _points.size * Vector2(0.1, 0.5)
	_combo.pivot_offset = _combo.size * 0.5
	for star in _star_pool:
		star.pivot_offset = star.size * 0.5
	_burst.origin = _stars.get_global_rect().position + Vector2(_stars.get_child_count() * 24.0, 26.0) - _panel.global_position
	_burst.pivot_offset = _burst.origin
	if _placed:
		return
	var screen := get_viewport().get_visible_rect().size
	var below_mission: float = 40.0
	var mission := get_node_or_null(mission_panel_path) as Control
	if is_instance_valid(mission) and mission.is_visible_in_tree():
		below_mission = mission.get_global_rect().end.y + 40.0
	# Voo e resultado compartilham a coluna esquerda; o mesmo painel é reutilizado.
	# Se houver outro controle nessa faixa, empilha abaixo dele sem ir ao centro.
	var candidate := Vector2(COLUMN_X, below_mission)
	for attempt in _protected_controls.size() + 1:
		for control in _protected_controls:
			if is_instance_valid(control) and control.is_visible_in_tree():
				if Rect2(candidate, _panel.size).grow(20.0).intersects(control.get_global_rect()):
					candidate.y = maxf(candidate.y, control.get_global_rect().end.y + 32.0)
		if candidate.y + _panel.size.y > screen.y - 24.0:
			break
		if not _blocked(Rect2(candidate, _panel.size)):
			_panel.position = candidate
			_placed = true
			_panel.show()
			return
	# Sem espaço na coluna esquerda, preserva a prioridade da missão/contagem.
	_panel.hide()


func _stop_animation() -> void:
	_generation += 1
	for animation in [_tween, _spin_tween]:
		if animation != null and animation.is_valid():
			animation.kill()
	_panel.scale = Vector2.ONE
	_panel.modulate = Color.WHITE
	_points.scale = Vector2.ONE
	_combo.scale = Vector2.ONE
	_title.modulate = Color.WHITE
	_burst.hide()
	_burst.scale = Vector2.ONE
	_burst.modulate = Color.WHITE
	for star in _star_pool:
		star.hide()
		star.scale = Vector2.ONE
		star.modulate = Color.WHITE


func _begin_presentation(mode: String) -> void:
	_stop_animation()
	_mode = mode
	_placed = false
	_panel.show()
	set_process(true)


## Sequência em andamento: pontuação provisória, a última façanha e o combo.
func _show_sequence(preview: Dictionary) -> void:
	var entering: bool = _mode != "flight"
	if entering:
		_begin_presentation("flight")
		_shown_serial = -1
		_stars.hide()
		_total.hide()
		_title.add_theme_font_size_override("font_size", 34)
		_points.add_theme_font_size_override("font_size", 64)
	var changed: bool = preview.feat_serial != _shown_serial
	_shown_serial = preview.feat_serial
	_set_display_points(preview.points)
	var jumping: bool = preview.airborne and preview.current_distance >= BIG_JUMP
	if jumping:
		_title.text = BIG_JUMP_TITLE
	elif changed or entering:
		_title.text = FEAT_TITLES.get(preview.last_feat, "Salto!")
		if preview.last_feat == &"jump" and preview.longest_jump >= BIG_JUMP:
			_title.text = BIG_JUMP_TITLE
	_stats.text = _describe(preview)
	_combo.visible = preview.feats >= 2
	_combo.text = _multiplier_text(preview)
	_landing.visible = preview.feats >= 2
	_landing.text = "%d façanhas seguidas" % preview.feats
	_landing.modulate = Color.WHITE
	if changed and not entering:
		if _spin_tween != null and _spin_tween.is_valid():
			_spin_tween.kill()
		_points.scale = Vector2.ONE * 1.18
		_combo.scale = Vector2.ONE * 1.35
		_title.modulate = Color(1.0, 0.82, 0.45)
		_spin_tween = create_tween().set_parallel(true)
		_spin_tween.tween_property(_points, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_spin_tween.tween_property(_combo, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_spin_tween.tween_property(_title, "modulate", Color.WHITE, 0.35)
	if entering or changed:
		_layout_presentation.call_deferred(_generation)


# Distância e tempo de voo, saltos e giros da sequência.
func _describe(data: Dictionary) -> String:
	var distance: float = data.distance
	var air: float = data.air_time
	if data.get("airborne", false) and data.jumps == 0:
		distance = data.current_distance
	var parts := PackedStringArray()
	if distance > 0.0:
		parts.append(ArcadeUi.format_decimal(distance) + " m")
	if air > 0.0:
		parts.append(ArcadeUi.format_decimal(air) + " s no ar")
	if data.jumps >= 2:
		parts.append("%d saltos" % data.jumps)
	if data.rotations > 0:
		parts.append("1 giro" if data.rotations == 1 else "%d giros" % data.rotations)
	return " · ".join(parts)


func _multiplier_text(data: Dictionary) -> String:
	return "x" + ("%.1f" % data.multiplier).trim_suffix(".0").replace(".", ",")


func _set_display_points(value: float) -> void:
	_points.text = "+" + ArcadeUi.format_thousands(roundi(value))


func _show_result(result: Dictionary) -> void:
	_begin_presentation("result")
	_title.text = _choose_message(result.stars)
	_title.add_theme_font_size_override("font_size", 32)
	_points.add_theme_font_size_override("font_size", 76)
	_stats.text = _describe(result)
	_combo.visible = result.feats >= 2
	_combo.text = _multiplier_text(result)
	var ending := PackedStringArray()
	if result.feats >= 2:
		ending.append("Combo de %d" % result.feats)
	if result.recovery_bonus > 0:
		ending.append("Ainda de pé! +%d" % result.recovery_bonus)
	else:
		ending.append(LANDING_TYPE_LABELS[result.landing_type])
	_landing.text = " · ".join(ending)
	_landing.modulate = Color(1.0, 0.86, 0.55) if result.recovery_bonus > 0 else Color.WHITE
	_landing.show()
	_set_display_points(0)
	_stars.show()
	while _star_pool.size() < result.stars:
		var star := Control.new()
		star.set_script(RewardArt)
		star.kind = 0
		star.custom_minimum_size = Vector2(46, 50)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stars.add_child(star)
		_star_pool.append(star)
	_total.text = "Total: %s pontos" % ArcadeUi.format_thousands(result.session_points)
	_total.visible = show_session_total
	_tween = create_tween().set_parallel(true)
	# Só anima uma cópia visual do valor final recebido; não escreve no resultado.
	_tween.tween_method(_set_display_points, 0.0, float(result.points), 0.4).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_points, "scale", Vector2.ONE * 1.12, 0.08).set_delay(0.4)
	_tween.tween_property(_points, "scale", Vector2.ONE, 0.16).set_delay(0.48)
	for i in result.stars:
		var star: Control = _star_pool[i]
		# Modulate permite reservar o espaço no HBox antes do carimbo aparecer.
		star.show()
		star.modulate.a = 0.0
		var impact: float = 1.5 + 0.1 * i + (0.25 if result.stars == 3 and i == 2 else 0.0)
		star.scale = Vector2.ONE * impact
		var delay: float = 0.08 + i * 0.14
		_tween.tween_property(star, "modulate:a", 1.0, 0.07).set_delay(delay)
		_tween.tween_property(star, "scale", Vector2.ONE * 0.9, 0.17).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween.tween_property(star, "scale", Vector2.ONE, 0.13).set_delay(delay + 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if result.stars == 3:
		_burst.show()
		_burst.modulate.a = 0.0
		_burst.scale = Vector2.ONE * 0.7
		_tween.tween_property(_burst, "modulate:a", 1.0, 0.05).set_delay(0.4)
		_tween.tween_property(_burst, "scale", Vector2.ONE * 1.45, 0.4).set_delay(0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_burst, "modulate:a", 0.0, 0.35).set_delay(0.45)
	# Combos grandes ficam um pouco mais, para dar tempo de saborear; no fim o resultado se dissolve.
	var hold: float = maxf(result_duration, 1.2) + minf(result.feats * 0.2, 1.2)
	_tween.tween_property(_panel, "modulate:a", 0.0, 0.45).set_delay(hold - 0.45)
	_tween.chain().tween_callback(_hide_panel)
	_layout_presentation.call_deferred(_generation)


func _choose_message(stars: int) -> String:
	var options: Array = MESSAGES[stars]
	var previous: int = _last_messages.get(stars, -1)
	var index: int = _rng.randi_range(0, options.size() - 1)
	if previous >= 0:
		index = (previous + 1 + _rng.randi_range(0, options.size() - 2)) % options.size()
	_last_messages[stars] = index
	return options[index]


func _hide_panel() -> void:
	_stop_animation()
	_mode = "hidden"
	_panel.hide()
	set_process(false)


func _hide_reward() -> void:
	# Um salto inválido não apaga uma recompensa ainda em apresentação.
	if _mode != "result":
		_hide_panel()


func _exit_tree() -> void:
	_stop_animation()
