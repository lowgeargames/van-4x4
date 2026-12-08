extends RefCounted
## Preferências de exibição do jogador: modo, monitor, resolução, V-Sync, limite de FPS e qualidade
## gráfica. Aplicação, validação e gravação em user://settings.cfg (junto do áudio). Não é Autoload: o
## menu ou a pausa chamam start() uma vez. Nada altera o modo de vídeo do Windows nem a frequência do
## monitor.
##
## "Resolução" tem dois sentidos, conforme o modo: em janela é o tamanho dela; em tela cheia e sem
## bordas é a resolução interna do 3D (a interface continua na resolução do monitor). A escala 3D da
## qualidade gráfica multiplica a resolução interna, num único lugar (internal_scale).

const SETTINGS_PATH := "user://settings.cfg"
const SECTION := "display"

## Tela cheia exclusiva; tela cheia em janela sem bordas (troca de programa imediata); janela.
const FULLSCREEN := "fullscreen"
const BORDERLESS := "borderless"
const WINDOWED := "windowed"
const MODES: Array[String] = [FULLSCREEN, BORDERLESS, WINDOWED]
const MODE_LABELS: Dictionary = {FULLSCREEN: "Tela cheia", BORDERLESS: "Janela sem bordas", WINDOWED: "Janela"}

const FPS_UNLIMITED: int = 0
const FPS_MONITOR: int = -1
const FPS_STEPS: Array[int] = [30, 60, 75, 90, 120, 144, 165, 240]

## Tamanhos de janela conhecidos; só entram os que cabem e têm 16:9 ou a proporção do monitor.
const WINDOW_SIZES: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1440, 900), Vector2i(1600, 900), Vector2i(1680, 1050),
	Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1080), Vector2i(2560, 1440), Vector2i(2560, 1600),
	Vector2i(3440, 1440), Vector2i(3840, 2160),
]
## Alturas oferecidas para o 3D abaixo da nativa; a largura segue a proporção do monitor.
const RENDER_HEIGHTS: Array[int] = [720, 900, 1080, 1200, 1440]
## Moldura e barra de título, quando o sistema não informa.
const DEFAULT_DECORATION := Vector2i(18, 47)
const ASPECT_TOLERANCE: float = 0.03

## Qualidade gráfica: só o desenho. Física, colisões, pontuação e missão são iguais em todos os níveis.
## "high" é a aparência aprovada; "custom" guarda os valores escolhidos um a um.
const QUALITIES: Array[String] = ["very_low", "low", "medium", "high"]
const CUSTOM := "custom"
const QUALITY_LABELS: Dictionary = {"very_low": "Muito baixo", "low": "Baixo", "medium": "Médio", "high": "Alto", CUSTOM: "Personalizado"}
const PRESETS: Dictionary = {
	"very_low": {"scale_3d": 0.55, "detail": 4.0, "shadows": "off", "tree_shadows": false, "terrain": "simple"},
	"low": {"scale_3d": 0.75, "detail": 2.5, "shadows": "low", "tree_shadows": false, "terrain": "simple"},
	"medium": {"scale_3d": 0.9, "detail": 1.5, "shadows": "medium", "tree_shadows": true, "terrain": "full"},
	"high": {"scale_3d": 1.0, "detail": 1.0, "shadows": "high", "tree_shadows": true, "terrain": "full"},
}
## Escolhas dos ajustes individuais. "detail" é o mesh_lod_threshold: quanto maior, mais cedo simplifica.
const SCALES: Array[float] = [0.55, 0.65, 0.75, 0.9, 1.0]
const DETAILS: Array[float] = [4.0, 2.5, 1.5, 1.0]
const DETAIL_LABELS: Array[String] = ["Mínimo", "Reduzido", "Médio", "Alto"]
const SHADOW_LEVELS: Array[String] = ["off", "low", "medium", "high"]
const SHADOW_LABELS: Array[String] = ["Desligadas", "Curtas", "Médias", "Altas"]
const SHADOWS: Dictionary = {
	"low": {"mode": DirectionalLight3D.SHADOW_ORTHOGONAL, "distance": 50.0, "atlas": 2048},
	"medium": {"mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "distance": 80.0, "atlas": 2048},
	"high": {"mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "distance": 110.0, "atlas": 4096},
}
const TERRAINS: Array[String] = ["simple", "full"]
## A cena do jogo entra neste grupo para aplicar o que é dela (sol, árvores e terreno).
const GRAPHICS_GROUP := &"graphics_quality"

## Preferências em vigor (o que a tela mostra como atual).
static var current: Dictionary = {}
static var _started: bool = false


static func defaults() -> Dictionary:
	var out := {"mode": FULLSCREEN, "resolution": Vector2i.ZERO, "monitor": -1, "monitor_size": Vector2i.ZERO,
		"monitor_position": Vector2i.ZERO, "vsync": true, "fps": FPS_UNLIMITED, "quality": "high"}
	out.merge(PRESETS.high)
	return out


## Preferências com um nível de qualidade escolhido.
static func with_quality(settings: Dictionary, quality: String) -> Dictionary:
	var out: Dictionary = settings.duplicate()
	out.quality = quality
	out.merge(PRESETS.get(quality, {}), true)
	return out


## Lê e aplica as preferências ao abrir o jogo; as chamadas seguintes não fazem nada.
## No editor, sem preferência salva, a janela fica como a Godot a abriu.
static func start(tree: SceneTree) -> void:
	if _started:
		return
	_started = true
	var saved: bool = has_saved()
	current = load_saved()
	var touch: bool = can_change_window() and not _has_window_arguments() and (OS.has_feature("template") or saved)
	if not touch:
		_describe_window(tree.root, current)
	apply(current, tree, touch)


## Embutido no editor ou sem janela não há o que mudar.
static func can_change_window() -> bool:
	return DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor()


static func has_saved() -> bool:
	var config := ConfigFile.new()
	return config.load(SETTINGS_PATH) == OK and config.has_section(SECTION)


## Preferências do arquivo, valor a valor; o que faltar ou estiver errado cai no padrão.
static func load_saved(path: String = SETTINGS_PATH) -> Dictionary:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return defaults()
	var raw: Dictionary = {}
	for key: String in defaults():
		if config.has_section_key(SECTION, key):
			raw[key] = config.get_value(SECTION, key)
	return sanitize(raw)


static func sanitize(raw: Dictionary) -> Dictionary:
	var out: Dictionary = defaults()
	var mode: Variant = raw.get("mode")
	if mode is String and mode in MODES:
		out.mode = mode
	for key: String in ["resolution", "monitor_size"]:
		var size: Variant = raw.get(key)
		if size is Vector2i and size.x >= 320 and size.y >= 200 and size.x <= 16384 and size.y <= 16384:
			out[key] = size
	if raw.get("monitor_position") is Vector2i:
		out.monitor_position = raw.monitor_position
	var monitor: Variant = raw.get("monitor")
	if monitor is int and monitor >= 0 and monitor < 16:
		out.monitor = monitor
	if raw.get("vsync") is bool:
		out.vsync = raw.vsync
	var fps: Variant = raw.get("fps")
	if fps is int and (fps == FPS_UNLIMITED or fps == FPS_MONITOR or fps in FPS_STEPS):
		out.fps = fps
	var quality: Variant = raw.get("quality")
	if quality is String and quality in QUALITIES:
		out = with_quality(out, quality)
	elif quality is String and quality == CUSTOM:
		out.quality = CUSTOM
		var scale: Variant = raw.get("scale_3d")
		if scale is float and scale >= SCALES[0] and scale <= 1.0:
			out.scale_3d = scale
		var detail: Variant = raw.get("detail")
		if detail is float and detail >= 1.0 and detail <= DETAILS[0]:
			out.detail = detail
		var shadows: Variant = raw.get("shadows")
		if shadows is String and shadows in SHADOW_LEVELS:
			out.shadows = shadows
		if raw.get("tree_shadows") is bool:
			out.tree_shadows = raw.tree_shadows
		var terrain: Variant = raw.get("terrain")
		if terrain is String and terrain in TERRAINS:
			out.terrain = terrain
	return out


## Grava preservando as outras seções do arquivo.
static func save(settings: Dictionary, path: String = SETTINGS_PATH) -> void:
	var config := ConfigFile.new()
	config.load(path)
	for key: String in defaults():
		config.set_value(SECTION, key, settings[key])
	var error: Error = config.save(path)
	if error != OK:
		push_warning("DisplaySettings: não foi possível salvar %s: %s" % [path, error_string(error)])


# ------------------------------------------------------------------ o que o sistema informa
## Monitores ligados agora: {size, position, usable, refresh}.
static func monitors() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for i in maxi(1, DisplayServer.get_screen_count()):
		list.append({"size": DisplayServer.screen_get_size(i), "position": DisplayServer.screen_get_position(i),
			"usable": DisplayServer.screen_get_usable_rect(i).size, "refresh": DisplayServer.screen_get_refresh_rate(i)})
	return list


static func primary_monitor() -> int:
	return maxi(0, DisplayServer.get_primary_screen())


## O monitor salvo, reconhecido pelo lugar e tamanho; se sumiu, o principal.
static func find_monitor(settings: Dictionary, list: Array[Dictionary], primary: int) -> int:
	var wanted: int = settings.monitor
	if wanted < 0:
		return primary
	for i in list.size():
		if list[i].size == settings.monitor_size and list[i].position == settings.monitor_position:
			return i
	if wanted < list.size() and list[wanted].size == settings.monitor_size:
		return wanted
	return primary


## Guarda nas preferências a identidade do monitor escolhido.
static func with_monitor(settings: Dictionary, index: int, list: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = settings.duplicate()
	out.monitor = index
	out.monitor_size = list[index].size
	out.monitor_position = list[index].position
	return out


## Resoluções oferecidas para um modo num monitor, da menor para a maior.
static func resolutions(mode: String, screen: Vector2i, usable: Vector2i, frame: Vector2i = DEFAULT_DECORATION) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	var aspect: float = float(screen.x) / screen.y
	if mode == WINDOWED:
		var room: Vector2i = usable - frame
		for size: Vector2i in WINDOW_SIZES:
			var ratio: float = float(size.x) / size.y
			var fits_shape: bool = absf(ratio - 16.0 / 9.0) < ASPECT_TOLERANCE or absf(ratio - aspect) < ASPECT_TOLERANCE
			if fits_shape and size.x <= room.x and size.y <= room.y:
				list.append(size)
		if list.is_empty():
			var width: int = mini(room.x, floori(room.y * 16.0 / 9.0))
			list.append(Vector2i(width, floori(width * 9.0 / 16.0)))
	else:
		for height: int in RENDER_HEIGHTS:
			# Só alturas que fecham em pixels inteiros na proporção do monitor.
			var width: float = height * aspect
			if height < screen.y and absf(width - roundf(width)) < 0.1:
				list.append(Vector2i(roundi(width), height))
		list.append(screen)
	return list


## A escolha salva, se ainda existir; senão a resolução segura do modo: a nativa em tela cheia, a
## maior janela que ocupe até 85% da altura útil.
static func pick_resolution(wanted: Vector2i, mode: String, options: Array[Vector2i], usable: Vector2i) -> Vector2i:
	if wanted in options:
		return wanted
	if mode != WINDOWED:
		return options[-1]
	var best: Vector2i = options[0]
	for size: Vector2i in options:
		if size.y <= usable.y * 0.85:
			best = size
	return best


## Escala do 3D para a resolução interna escolhida; em janela é sempre 1.
static func render_scale(mode: String, resolution: Vector2i, screen: Vector2i) -> float:
	if mode == WINDOWED or resolution.y <= 0 or screen.y <= 0:
		return 1.0
	return clampf(float(resolution.y) / screen.y, 0.25, 1.0)


## Fração final do 3D: a resolução escolhida vezes a escala da qualidade.
static func internal_scale(settings: Dictionary, resolution: Vector2i, screen: Vector2i) -> float:
	return clampf(render_scale(settings.mode, resolution, screen) * float(settings.scale_3d), 0.25, 1.0)


## Valores do limite de FPS, com a taxa do monitor quando conhecida.
static func fps_options(refresh: float) -> Array[int]:
	var list: Array[int] = []
	list.append_array(FPS_STEPS)
	if refresh > 0.0:
		list.append(FPS_MONITOR)
	list.append(FPS_UNLIMITED)
	return list


static func fps_label(value: int, refresh: float) -> String:
	match value:
		FPS_UNLIMITED:
			return "Sem limite"
		FPS_MONITOR:
			return "Igual ao monitor (%d)" % roundi(refresh)
	return "%d FPS" % value


static func fps_limit(value: int, refresh: float) -> int:
	if value == FPS_MONITOR:
		return roundi(refresh) if refresh > 0.0 else 0
	return value


## Mudanças que podem deixar a imagem inutilizável pedem confirmação.
static func needs_confirmation(before: Dictionary, after: Dictionary) -> bool:
	return before.mode != after.mode or before.resolution != after.resolution or before.monitor != after.monitor


# ------------------------------------------------------------------ aplicação
## Aplica as preferências. Sem "change_window" a janela não é tocada (só V-Sync, FPS e escala).
static func apply(settings: Dictionary, tree: SceneTree, change_window: bool = true) -> void:
	var list: Array[Dictionary] = monitors()
	var index: int = find_monitor(settings, list, primary_monitor())
	var screen: Dictionary = list[index]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = fps_limit(settings.fps, screen.refresh)
	var window: Window = tree.root
	var options: Array[Vector2i] = resolutions(settings.mode, screen.size, screen.usable, decoration())
	var resolution: Vector2i = pick_resolution(settings.resolution, settings.mode, options, screen.usable)
	if change_window and can_change_window():
		_apply_window(window, settings.mode, resolution, index)
	window.scaling_3d_scale = internal_scale(settings, resolution, screen.size)
	window.mesh_lod_threshold = settings.detail
	if SHADOWS.has(settings.shadows):
		RenderingServer.directional_shadow_atlas_set_size(SHADOWS[settings.shadows].atlas, true)
	tree.call_group(GRAPHICS_GROUP, &"apply_graphics", settings)


## O que o V-Sync está fazendo de fato, segundo o sistema.
static func is_vsync_on() -> bool:
	return DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED


static func decoration() -> Vector2i:
	if DisplayServer.get_name() == "headless" or DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return DEFAULT_DECORATION
	var extra: Vector2i = DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
	return extra if extra.y > 0 and extra.x >= 0 else DEFAULT_DECORATION


static func _apply_window(window: Window, mode: String, resolution: Vector2i, index: int) -> void:
	# Passa pela janela comum para trocar de monitor e de modo sem estados misturados.
	if window.mode != Window.MODE_WINDOWED:
		window.mode = Window.MODE_WINDOWED
	window.borderless = false
	window.current_screen = index
	var area: Rect2i = DisplayServer.screen_get_usable_rect(index)
	if mode == WINDOWED:
		window.size = resolution
		var extra: Vector2i = decoration()
		# Centrada na área útil, com a barra de título sempre alcançável.
		var corner: Vector2i = area.position + Vector2i((Vector2(area.size - resolution - extra) * 0.5).floor())
		var border: int = floori(extra.x / 2.0)
		window.position = Vector2i(maxi(corner.x, area.position.x) + border, maxi(corner.y, area.position.y) + extra.y - border)
	else:
		window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN if mode == FULLSCREEN else Window.MODE_FULLSCREEN


# Preferências que descrevem a janela como está, quando ela não será alterada.
static func _describe_window(window: Window, settings: Dictionary) -> void:
	if DisplayServer.get_name() == "headless":
		return
	match window.mode:
		Window.MODE_EXCLUSIVE_FULLSCREEN:
			settings.mode = FULLSCREEN
		Window.MODE_FULLSCREEN:
			settings.mode = BORDERLESS
		_:
			settings.mode = WINDOWED
			settings.resolution = window.size


# Opções de janela na linha de comando valem mais que as preferências ao abrir.
static func _has_window_arguments() -> bool:
	for argument: String in OS.get_cmdline_args():
		if argument in ["--windowed", "-w", "--fullscreen", "-f", "--maximized", "-m", "--resolution", "--screen", "--position"]:
			return true
	return false
