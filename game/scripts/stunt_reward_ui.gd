extends CanvasLayer
## Recompensa das façanhas (WP-10.2): uma pequena explosão gráfica no alto e no meio da tela, só com o
## número, o multiplicador, as estrelas do resultado e, nos níveis altos, uma onomatopeia. Estatísticas
## detalhadas (tempo de drift, distância, saltos, giros, pouso) não aparecem aqui: ficam nos resultados.

const StuntMonitor = preload("res://scripts/stunt_monitor.gd")
const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const RewardArt = preload("res://scripts/stunt_reward_art.gd")
const RewardFx = preload("res://scripts/stunt_reward_fx.gd")

## Frase humorada do resultado, só para combos de três estrelas (os demais mostram apenas o número).
const MESSAGES: Array[String] = [
	"Newton não aprovou!", "A van tem asas?!",
	"A física pediu demissão!", "Esqueceram de avisar a gravidade!",
	"Isso não é uma pista de pouso!", "Essa van não conhece limites!",
	"Alguém avisa o controle aéreo!", "O cliente vai receber por via aérea!",
	"Destino: órbita!", "Decolagem não autorizada!",
	"360° de pura competência!", "Pirueta de duas toneladas!",
	"Aterrissagem cinematográfica!", "Cadê o lado de cima?!",
]
const DRIFT_MESSAGES: Array[String] = ["Mestre da derrapagem!", "A curva pediu arrego!", "Isso foi arte em movimento!"]

## Onomatopeias que estouram quando o combo sobe de nível (2 a 6), sem repetir a anterior. Os níveis 0 e 1
## ficam sem palavra. As de ar, de drift e de destruição entram no lugar das gerais quando foi isso que mais pesou.
const SHOUTS: Dictionary = {
	2: ["POW!", "ISSO!", "TCHAM!"],
	3: ["BRUTAL!", "KABUM!", "VRAU!"],
	4: ["ABSURDO!", "BAAAM!", "QUEBRA TUDO!"],
	5: ["INSANO!", "SEM NOÇÃO!", "KRABUUM!"],
	6: ["KABOOOOM!", "O CHÃO PEDIU DEMISSÃO!", "PARA TUDO!"],
}
const SHOUTS_AIR: Dictionary = {
	3: ["VAN VOADORA!", "PIUUU!"], 4: ["VAN VOADORA!", "SEM ASAS, SEM PROBLEMA!"],
	5: ["A GRAVIDADE É OPCIONAL!", "DESTINO: ÓRBITA!"], 6: ["A GRAVIDADE É OPCIONAL!", "CONTROLE AÉREO, SOCORRO!"],
}
const SHOUTS_DRIFT: Dictionary = {
	2: ["CHIIIII!", "SLIDE!"], 3: ["PNEU NO TALO!", "FUMACEIRA!"],
	4: ["QUE CURVA!", "A TERRA VOOU!"], 5: ["O PNEU PEDIU AJUDA!", "DRIFT SEM FREIO!"], 6: ["A CURVA PEDIU ARREGO!", "DE LADO, COM GLÓRIA!"],
}
const SHOUTS_SMASH: Dictionary = {
	3: ["CRASH!", "QUEBROU!"], 4: ["QUEBRA TUDO!", "TCHAU, CAIXA!"], 5: ["DEMOLIÇÃO!", "SOBROU NADA!"], 6: ["DEMOLIÇÃO TOTAL!", "ISSO ERA UMA CERCA?!"],
}
## Largura máxima da exclamação, em pixels da tela de referência.
const SHOUT_WIDTH: float = 560.0
## O centro do número fica a esta fração da altura da tela (entre 8% e 12%), como a bússola de um jogo de exploração.
const CORE_FRACTION: float = 0.11
const PANEL_WIDTH: float = 600.0
## Cor do número por nível: do creme-âmbar do jogo ao quase branco quente.
const LEVEL_COLORS: Array[Color] = [Color(1.0, 0.82, 0.49), Color(1.0, 0.78, 0.4), Color(1.0, 0.72, 0.3), Color("ff9a3c"), Color("ff8a2a"), Color("ffc060"), Color("fff3c4")]
const NUMBER_OUTLINE := Color("4a2418")
## Brilho das estrelas por nível.
const STAR_GLOW: Array[float] = [0.0, 0.0, 0.0, 0.6, 1.0, 1.4, 1.8]

@export_range(1.0, 5.0, 0.1) var result_duration: float = 2.8
@export var show_session_total: bool = false
@export var mission_panel_path: NodePath = NodePath("../RepairAntenna/MissionUI/Panel")
@export var driving_hud_panel_path: NodePath = NodePath("../DrivingHUD/Panel")

var _fx: Control
var _shout: Label
var _shout_tween: Tween
var _shout_left: bool = false
var _level: int = 0
var _pending_pop: int = 0
var _last_shout: String = ""
var _tween: Tween
var _spin_tween: Tween
var _shown_serial: int = -1
var _generation: int = 0
var _mode: String = "hidden"
var _placed: bool = false
var _settle: int = 0
var _last_message: int = -1
var _clock: float = 0.0
var _tilt: float = -0.06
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
	_center_layout()
	_add_effects()
	_monitor.sequence_updated.connect(_show_sequence)
	_monitor.flight_cancelled.connect(_hide_reward)
	_monitor.stunt_landed.connect(_show_result)
	_monitor.level_reached.connect(_on_level_reached)
	_panel.resized.connect(_update_pivot)
	get_viewport().size_changed.connect(_viewport_changed)
	set_process(false)


# Efeitos por nível e a exclamação: um nó de desenho e um rótulo, criados uma vez e reaproveitados.
func _add_effects() -> void:
	_fx = RewardFx.new()
	_fx.name = "Fx"
	_panel.add_child(_fx)
	# Atrás das letras: primeiro a explosão de estrelas, depois os efeitos, depois o conteúdo.
	_panel.move_child(_burst, 0)
	_panel.move_child(_fx, 1)
	_shout = ArcadeUi.make_title("", 40, Color("fff3c4"), ArcadeUi.WINE_DEEP)
	_shout.add_theme_color_override("font_outline_color", NUMBER_OUTLINE)
	_shout.add_theme_constant_override("outline_size", 12)
	_shout.visible = false
	_fx.add_child(_shout)


## Chamado pelo monitor quando o combo cruza um limite. A exclamação espera a apresentação existir;
## o primeiro nível é só pulso e faíscas, sem palavra.
func _on_level_reached(level: int) -> void:
	if level >= 2:
		_pending_pop = level


func _pop_shout(level: int, preview: Dictionary) -> void:
	level = clampi(level, 2, 6)
	var pool: Array = SHOUTS[level]
	var in_air: bool = preview.get("jumps", 0) > 0 or preview.get("rotations", 0) > 0
	if preview.get("destroyed", 0) > 0 and preview.get("last_feat", &"") == &"destroy" and SHOUTS_SMASH.has(level):
		pool = SHOUTS_SMASH[level]
	elif in_air and SHOUTS_AIR.has(level):
		pool = SHOUTS_AIR[level]
	elif preview.get("drifts", 0) > 0 and not in_air:
		pool = SHOUTS_DRIFT[level]
	var text: String = pool[_rng.randi_range(0, pool.size() - 1)]
	if text == _last_shout and pool.size() > 1:
		text = pool[(pool.find(text) + 1) % pool.size()]
	_last_shout = text
	_shout.text = text
	# O tamanho cresce com o nível, mas a frase sempre cabe na largura reservada.
	var font_size: int = 30 + 5 * level
	while font_size > 26 and ArcadeUi.DISPLAY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > SHOUT_WIDTH:
		font_size -= 2
	_shout.add_theme_font_size_override("font_size", font_size)
	_shout.size = _shout.get_combined_minimum_size()
	_shout.pivot_offset = _shout.size * 0.5
	# Alterna o lado e a inclinação: nunca a mesma figura duas vezes seguidas.
	_shout_left = not _shout_left
	_shout.rotation = _rng.randf_range(0.07, 0.17) * (-1.0 if _shout_left else 1.0)
	_place_shout()
	_shout.visible = true
	_shout.modulate.a = 1.0
	# Entra amassada e estoura até o tamanho certo.
	_shout.scale = Vector2(1.8, 0.6)
	if _shout_tween != null and _shout_tween.is_valid():
		_shout_tween.kill()
	_shout_tween = create_tween()
	_shout_tween.tween_property(_shout, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_shout_tween.tween_interval(0.5 + 0.08 * level)
	_shout_tween.tween_property(_shout, "modulate:a", 0.0, 0.3)
	_shout_tween.tween_callback(_shout.hide)
	# O "TCHAM": uma explosão a partir do número e, nos níveis altos, a descarga de raios.
	_fx.burst()


# A exclamação se apoia no topo do número, um pouco para o lado, e nunca sai pela borda de cima da tela.
func _place_shout() -> void:
	var rect: Rect2 = _fx.focus
	var side: float = -1.0 if _shout_left else 1.0
	var x: float = rect.get_center().x + side * rect.size.x * 0.3 - _shout.size.x * 0.5
	var y: float = rect.position.y - _shout.size.y * 0.55
	# A inclinação sobe um canto: conta a meia altura do retângulo girado para o topo nunca ser cortado.
	var tilt: float = _shout.rotation
	var half_height: float = (absf(sin(tilt)) * _shout.size.x + absf(cos(tilt)) * _shout.size.y) * 0.5
	var top: float = _panel.global_position.y + y + _shout.size.y * 0.5 - half_height
	if top < 8.0:
		y += 8.0 - top
	# Se tocar o objetivo da missão (ou outro bloco fixo), desliza para o lado oposto a ele.
	var bounds := Rect2(_panel.global_position + Vector2(x, y), _shout.size)
	var middle: float = get_viewport().get_visible_rect().size.x * 0.5
	for control in _protected_controls:
		if is_instance_valid(control) and control.is_visible_in_tree() and bounds.grow(6.0).intersects(control.get_global_rect()):
			var other: Rect2 = control.get_global_rect()
			var shift: float = other.end.x + 10.0 - bounds.position.x if other.get_center().x < middle else other.position.x - 10.0 - bounds.end.x
			x += shift
			bounds.position.x += shift
	_shout.position = Vector2(x, y)


# Aplica o nível à apresentação: cor e tamanho do número e efeitos.
func _apply_level(level: int) -> void:
	_level = level
	_fx.set_level(level)
	_points.add_theme_color_override("font_color", LEVEL_COLORS[clampi(level, 0, 6)])
	# O número cresce com o nível: a pontuação pequena é compacta e a grande ocupa mais.
	_points.add_theme_font_size_override("font_size", (72 if _mode == "result" else 56) + 5 * clampi(level, 0, 6))


## Progresso dentro do nível (0 a 1) a partir dos limiares do monitor: o efeito cresce aos poucos.
func _intensity(points: float, level: int) -> float:
	var thresholds: PackedInt32Array = _monitor.level_points
	var low: float = float(thresholds[level - 1]) if level > 0 and level <= thresholds.size() else 0.0
	var high: float = float(thresholds[level]) if level < thresholds.size() else maxf(low * 1.6, 1.0)
	return clampf((points - low) / maxf(high - low, 1.0), 0.0, 1.0)


# Composição centrada, feita por script (a cena segue como era): número inclinado, multiplicador discreto e
# estrelas. As linhas de estatística existem na cena mas nunca aparecem.
func _center_layout() -> void:
	_panel.custom_minimum_size.x = PANEL_WIDTH
	for label: Label in [_title, _stats, _landing, _total]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for label: Label in [_stats, _landing, _total]:
		label.hide()
	$Reward/Margin/Content/Score.alignment = BoxContainer.ALIGNMENT_CENTER
	_stars.alignment = BoxContainer.ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_outline_color", NUMBER_OUTLINE)
	_title.add_theme_constant_override("outline_size", 7)
	# Número de desenho animado: contorno marrom grosso e sombra curta.
	_points.add_theme_color_override("font_outline_color", NUMBER_OUTLINE)
	_points.add_theme_constant_override("outline_size", 14)
	_points.add_theme_constant_override("shadow_offset_x", 3)
	_points.add_theme_constant_override("shadow_offset_y", 4)
	_points.rotation = _tilt
	# O multiplicador é secundário: sem placa, menor, com contorno.
	_combo.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_combo.add_theme_font_size_override("font_size", 36)
	_combo.add_theme_color_override("font_color", ArcadeUi.AMBER_LIGHT)
	_combo.add_theme_color_override("font_outline_color", NUMBER_OUTLINE)
	_combo.add_theme_constant_override("outline_size", 9)
	_combo.rotation = 0.1


## Retângulo do que aparece de fato (número, multiplicador, estrelas e frase), sem a folga transparente do painel.
func _content_rect() -> Rect2:
	var rect: Rect2 = _points.get_global_rect()
	if _combo.is_visible_in_tree():
		rect = rect.merge(_combo.get_global_rect())
	# As estrelas e a frase ocupam a largura toda do bloco, mas só aparece o que está no meio.
	for star in _star_pool:
		if star.visible and _stars.is_visible_in_tree():
			rect = rect.merge(star.get_global_rect())
	if _title.is_visible_in_tree():
		var text_width: float = _title.get_minimum_size().x
		var middle: float = _title.get_global_rect().get_center().x
		rect = rect.merge(Rect2(middle - text_width * 0.5, _title.get_global_rect().position.y, text_width, _title.size.y))
	return rect


func _blocked(rect: Rect2) -> bool:
	for control in _protected_controls:
		if is_instance_valid(control) and control.is_visible_in_tree() and rect.grow(8.0).intersects(control.get_global_rect()):
			return true
	return false


func _process(delta: float) -> void:
	if not visible:
		_hide_panel()
		return
	_clock += delta
	# O número balança de leve, mais nos níveis altos.
	_points.rotation = _tilt + sin(_clock * 5.5) * 0.012 * minf(_level, 4)
	if _placed:
		# Mantém a posição durante a apresentação. Se um marcador móvel a invadir,
		# oculta só este feedback até liberar espaço, sem disputar o marcador.
		_panel.visible = not _blocked(_content_rect())


func _viewport_changed() -> void:
	_placed = false
	_settle = 0
	_layout_presentation.call_deferred(_generation)


func _update_pivot() -> void:
	_panel.pivot_offset = Vector2.ZERO


func _layout_presentation(generation: int) -> void:
	if generation != _generation or _mode == "hidden":
		return
	_panel.reset_size()
	_update_pivot()
	_points.pivot_offset = _points.size * 0.5
	_combo.pivot_offset = _combo.size * 0.5
	for star in _star_pool:
		star.pivot_offset = star.size * 0.5
	_burst.origin = _stars.get_global_rect().position + Vector2(_stars.get_child_count() * 24.0, 26.0) - _panel.global_position
	_burst.pivot_offset = _burst.origin
	_fx.focus = Rect2(_points.global_position - _panel.global_position, _points.size)
	if _shout.visible:
		_place_shout()
	var screen := get_viewport().get_visible_rect().size
	# Meio de cima da tela, como a faixa de uma bússola: o centro do número fica a CORE_FRACTION da altura.
	# O contêiner só define os tamanhos finais depois de um quadro, então o ajuste se repete mais duas vezes.
	var core: float = _fx.focus.get_center().y
	var target := Vector2((screen.x - _panel.size.x) * 0.5, maxf(screen.y * CORE_FRACTION - core, 4.0))
	# No primeiro quadro os retângulos ainda são os antigos: coloca no alto e só confere os blocos fixos depois.
	if _settle == 0:
		_panel.position = target
		_placed = true
		_panel.show()
		_settle_layout(generation)
		return
	# Se algum bloco fixo estiver ali (missão em tela estreita), desce para logo abaixo dele.
	var candidate := target
	var content: Rect2 = _content_rect()
	var offset: Vector2 = content.position - _panel.global_position
	for attempt in _protected_controls.size() + 1:
		for control in _protected_controls:
			if is_instance_valid(control) and control.is_visible_in_tree():
				if Rect2(candidate + offset, content.size).grow(8.0).intersects(control.get_global_rect()):
					candidate.y = maxf(candidate.y, control.get_global_rect().end.y + 32.0)
		if candidate.y + _panel.size.y > screen.y - 24.0:
			break
		if not _blocked(Rect2(candidate + offset, content.size)):
			_panel.position = candidate
			_placed = true
			_panel.show()
			_settle_layout(generation)
			return
	# Sem espaço, preserva a prioridade da missão/contagem.
	_placed = false
	_panel.hide()


func _settle_layout(generation: int) -> void:
	if _settle < 2:
		_settle += 1
		# Um quadro de verdade entre as passadas: só então o contêiner terminou de arrumar os filhos.
		get_tree().process_frame.connect(_layout_presentation.bind(generation), CONNECT_ONE_SHOT)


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
	# Os efeitos acabam junto com a apresentação: nada fica ligado nem visível depois dela.
	if _shout_tween != null and _shout_tween.is_valid():
		_shout_tween.kill()
	_pending_pop = 0
	if _fx != null:
		_shout.hide()
		_apply_level(0)
	for star in _star_pool:
		star.hide()
		star.scale = Vector2.ONE
		star.modulate = Color.WHITE
		star.glow = 0.0


## Blocos fixos que a recompensa respeita: o objetivo da missão, o HUD e a legenda. Alguns são montados por script depois
## do `_ready`, então a lista é refeita a cada apresentação. O marcador de objetivo anda pela borda e não bloqueia.
func _collect_protected() -> void:
	_protected_controls.clear()
	for path in [mission_panel_path, driving_hud_panel_path, NodePath("../DrivingHUD/Legend"), NodePath("../ObjectiveUI/Panel"), NodePath("../SessionUI/Center/Panel")]:
		var control := get_node_or_null(path) as Control
		if control != null:
			_protected_controls.append(control)


func _begin_presentation(mode: String) -> void:
	_collect_protected()
	_mode = mode
	_stop_animation()
	_placed = false
	_settle = 0
	# Uma leve inclinação diferente a cada apresentação.
	_tilt = _rng.randf_range(-0.09, -0.03)
	_panel.show()
	set_process(true)


## Sequência em andamento: só o número provisório, o multiplicador e, nos níveis altos, a onomatopeia.
func _show_sequence(preview: Dictionary) -> void:
	var entering: bool = _mode != "flight"
	if entering:
		_begin_presentation("flight")
		_shown_serial = -1
		_title.hide()
		_stars.hide()
		_total.hide()
	var changed: bool = preview.feat_serial != _shown_serial
	_shown_serial = preview.feat_serial
	_set_display_points(preview.points)
	var level: int = int(preview.get("level", 0))
	if level != _level:
		_apply_level(level)
	_fx.intensity = _intensity(preview.points, level)
	if _pending_pop > 0:
		var popped: int = _pending_pop
		_pending_pop = 0
		_pop_shout(popped, preview)
	_combo.visible = preview.feats >= 2
	_combo.text = _multiplier_text(preview)
	if entering or changed:
		_pulse(entering, level)
		_layout_presentation.call_deferred(_generation)


# Pequena deformação de entrada (amassado) ou de cada nova façanha (esticado), que volta com "mola".
func _pulse(entry: bool, level: int) -> void:
	if _spin_tween != null and _spin_tween.is_valid():
		_spin_tween.kill()
	_points.scale = Vector2(1.5, 0.62) if entry else Vector2(1.08 + 0.04 * level, 1.2 + 0.05 * level)
	_combo.scale = Vector2.ONE * (1.3 + 0.08 * level)
	if level >= 3 and not entry:
		_fx.explode(_fx.focus.get_center(), 0.6 + 0.15 * level)
	_spin_tween = create_tween().set_parallel(true)
	_spin_tween.tween_property(_points, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_spin_tween.tween_property(_combo, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _multiplier_text(data: Dictionary) -> String:
	return "x" + ("%.1f" % data.multiplier).trim_suffix(".0").replace(".", ",")


func _set_display_points(value: float) -> void:
	_points.text = "+" + ArcadeUi.format_thousands(roundi(value))


func _show_result(result: Dictionary) -> void:
	_begin_presentation("result")
	var level: int = int(result.get("level", 0))
	var drift_only: bool = result.get("ground_only", false) and result.get("drifts", 0) > 0
	# Só os combos de três estrelas ganham a frase humorada; o resto é o número e as estrelas.
	_title.visible = result.stars >= 3
	if _title.visible:
		_title.text = _choose_message(drift_only)
	_combo.visible = result.feats >= 2
	_combo.text = _multiplier_text(result)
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
	# O nível do combo segue durante o resultado (chamas, faíscas, raios) e acende as estrelas.
	_apply_level(level)
	_fx.intensity = _intensity(result.points, level)
	for star in _star_pool:
		star.glow = STAR_GLOW[clampi(level, 0, 6)]
	_total.visible = show_session_total
	if show_session_total:
		_total.text = "Total: %s pontos" % ArcadeUi.format_thousands(result.session_points)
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
		var impact: float = 1.5 + 0.1 * i + (0.25 if result.stars == 3 and i == 2 else 0.0) + 0.07 * level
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
	if level >= 3:
		_tween.tween_callback(_fx.burst).set_delay(0.42)
	# Combos grandes ficam um pouco mais, para dar tempo de saborear. Chamas e raios deixam de nascer cerca de
	# um segundo antes do fim e terminam sozinhos; no fim o resultado se dissolve.
	var hold: float = maxf(result_duration, 1.2) + minf(result.feats * 0.2, 1.2)
	_tween.tween_callback(_fx.calm).set_delay(hold - 1.3)
	_tween.tween_property(_panel, "modulate:a", 0.0, 0.45).set_delay(hold - 0.45)
	_tween.chain().tween_callback(_hide_panel)
	_layout_presentation.call_deferred(_generation)


func _choose_message(drift_only: bool) -> String:
	var options: Array[String] = DRIFT_MESSAGES if drift_only else MESSAGES
	var index: int = _rng.randi_range(0, options.size() - 1)
	if _last_message >= 0 and options.size() > 1:
		index = (_last_message + 1 + _rng.randi_range(0, options.size() - 2)) % options.size()
	_last_message = index
	return options[index]


## Há uma recompensa na tela (a rádio espera para anunciar a faixa).
func is_showing() -> bool:
	return _panel.visible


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
