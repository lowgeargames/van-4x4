extends Node
## Sonda de playtest (WP-07). Observa a partida do plantão e grava no computador de quem joga: o que
## aconteceu na missão, como a van foi dirigida, o caminho percorrido, façanhas e desempenho. Só lê
## estados e sinais do próprio jogo; não altera nada, não captura teclado nem tela, não identifica
## ninguém e não envia nada pela rede. Sem o registro ligado, não faz coisa alguma.
## Nunca pode atrapalhar a partida: dado de outro sistema é conferido antes do uso (o que vier errado é
## ignorado e anotado em "data_issues"); erro interno ou disco com problema desligam o registro.
## Formato e campos: docs/TELEMETRIA.md. Mudou o formato, mude SCHEMA e o documento.

const Log = preload("res://scripts/telemetry/playtest_log.gd")
const EngineLog = preload("res://scripts/telemetry/engine_log.gd")
const Settings = preload("res://scripts/telemetry/playtest_settings.gd")
const SessionController = preload("res://scripts/session_controller.gd")
const VanController = preload("res://scripts/van_controller.gd")
const Particles = preload("res://scripts/van_surface_particles.gd")
const Mission = preload("res://scripts/plantao_mission.gd")
const LoadingScreen = preload("res://scripts/ui/loading_screen.gd")
const DisplaySettings = preload("res://scripts/display_settings.gd")
const StuntMonitor = preload("res://scripts/stunt_monitor.gd")
const Playground = preload("res://scripts/serra_playground.gd")

const SCHEMA: int = 4
## Versão da demo gravada em cada sessão; mudar a cada compilação distribuída. A da beta de 02/12/2026
## foi "0.1.0-beta.1" (esquema 3); compilações de desenvolvimento do WP-10 em diante usam outro nome.
const BUILD := "0.2.0-dev.wp10"
## Gravações falhas seguidas antes de desistir do registro.
const STORAGE_LIMIT: int = 3
const DEFAULT_ROOT := "user://telemetry"
## Amostras do caminho por segundo de partida.
const SAMPLE_INTERVAL: float = 0.25
const FLUSH_INTERVAL: float = 2.0
const SUMMARY_INTERVAL: float = 10.0
## Janela das médias de desempenho e histograma de tempos de quadro.
const PERF_WINDOW: float = 10.0
const BIN_MS: float = 0.5
const BINS: int = 400
## Pico: quadro acima deste tempo e deste múltiplo da mediana recente.
const SPIKE_MS: float = 50.0
const SPIKE_FACTOR: float = 2.5
const SPIKE_GAP: float = 0.5
const SPIKE_LIMIT: int = 300
## Depois de liberar ou despausar, este tempo não entra no desempenho.
const SETTLE_TIME: float = 1.0
## Perda de velocidade horizontal num único passo que conta como pancada, em m/s.
const COLLISION_DV: float = 4.0
const COLLISION_GAP: float = 0.6
## Presa: comando sem andar por este tempo. Tombada: parada de lado ou de teto.
const STUCK_TIME: float = 3.0
const TURNED_TIME: float = 2.0
const RESET_GRACE: float = 1.0
const SITE_RADIUS: float = 45.0
const RESERVOIR := Vector3(130.0, 35.0, 8.0)
const RESERVOIR_RADIUS: float = 70.0
const SITES := {"Oficina": "oficina", "Repetidor": "repetidor", "PatioIndustrial": "patio", "Captacao": "captacao"}
const GROUNDS: Array[String] = ["dirt", "grass", "rock", "mud", "water", "asphalt"]
const ROUTE_LIMIT: int = 300
const PROPS := {"physics_crate": "crate", "physics_barrel": "barrel", "physics_cone": "cone"}
## Um objeto solto conta como deslocado além desta distância do lugar; conferido neste intervalo.
const PROP_MOVED: float = 0.6
const PROP_INTERVAL: float = 0.5
## Rampa: aproximação conta ao entrar neste raio da beirada e rearma além do segundo.
const RAMP_NEAR: float = 28.0
const RAMP_FAR: float = 45.0
## Recuperação até este tempo depois de um salto de rampa ou de bater num objeto é ligada a ele.
const AFTER_WINDOW: float = 6.0

## Testes: grava também sem janela e com --script, nesta raiz.
static var test_root: String = ""

var recording: bool = false
## Resumo da sessão, regravado em disco enquanto ela anda.
var summary: Dictionary = {}
var log_files: Log

var _errors: EngineLog
var _controller: SessionController
var _mission: Mission
var _van: VanController
var _particles: Particles
var _limits: Node
var _sites: Dictionary = {}
## Objetos soltos ainda no lugar: {"body", "category", "home"}.
var _props: Array[Dictionary] = []
var _props_left: float = PROP_INTERVAL

var _opened_msec: int = 0
var _state: int = -1
var _finalized: bool = false
var _storage_failures: int = 0
var _paused: bool = false
var _pause_started: int = 0
var _focused: bool = true
var _flush_left: float = FLUSH_INTERVAL
var _summary_left: float = SUMMARY_INTERVAL
var _intro_started: float = -1.0

var _sample_left: float = 0.0
var _have_motion: bool = false
var _last_position := Vector3.ZERO
var _last_velocity := Vector3.ZERO
var _start_position := Vector3.ZERO
var _grace: float = 0.0
var _rescues: int = 0
var _was_pending: bool = false
var _turbo_on: bool = false
var _braking_on: bool = false
var _stuck: float = 0.0
var _turned: float = 0.0
var _collision_quiet: float = 0.0
var _region: String = ""
var _reach: bool = false
var _zone_since: Dictionary = {}
var _jumped_since_sample: bool = false
var _play: Playground
var _near_ramps: Dictionary = {}
var _jump_id: String = ""
var _jump_at: float = -1000.0
var _impact_kind: String = ""
var _impact_at: float = -1000.0

var _last_frame_usec: int = 0
var _settle: float = SETTLE_TIME
var _window := PackedInt32Array()
var _total := PackedInt32Array()
var _window_time: float = 0.0
var _window_max: float = 0.0
var _total_time: float = 0.0
var _total_max: float = 0.0
var _median: float = 16.7
var _spike_quiet: float = 0.0
var _spikes: int = 0


func _ready() -> void:
	# Continua na pausa, para medi-la.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Depois da missão e do controlador, para ler o passo já resolvido.
	process_physics_priority = 250
	set_process(false)
	set_physics_process(false)
	_controller = get_node_or_null("../SessionController") as SessionController
	_mission = get_node_or_null("../Plantao") as Mission
	_van = get_node_or_null("../VanPrototype") as VanController
	if _controller == null or _mission == null or _van == null or _mission.cable == null or _mission.pump == null:
		push_warning("PlaytestProbe: cena sem controlador, missão ou van; nada será gravado.")
		return
	if not Settings.is_enabled() or (test_root.is_empty() and is_automated()):
		return
	_start()


## Execução sem janela ou por script (testes e ferramentas): não é um playtest.
static func is_automated() -> bool:
	var arguments: PackedStringArray = OS.get_cmdline_args()
	return DisplayServer.get_name() == "headless" or arguments.has("--script") or arguments.has("-s")


func _start() -> void:
	var root: String = test_root if not test_root.is_empty() else DEFAULT_ROOT
	var unfinished: PackedStringArray = Log.unfinished(root)
	var session_id: String = Crypto.new().generate_random_bytes(8).hex_encode()
	var now: String = Time.get_datetime_string_from_system(true)
	var stamp: String = now.replace("-", "").replace(":", "").replace("T", "-")
	log_files = Log.new()
	if not log_files.open(root, session_id, stamp):
		push_warning("PlaytestProbe: não foi possível criar a pasta de telemetria; sessão sem registro.")
		return
	_write_readme(root)
	recording = true
	_opened_msec = Time.get_ticks_msec()
	_window.resize(BINS + 1)
	_total.resize(BINS + 1)
	_errors = EngineLog.new()
	OS.add_logger(_errors)
	_particles = _van.get_node_or_null("SurfaceParticles") as Particles
	# Os limites e os objetos das instalações só existem depois que a cena toda fica pronta.
	_find_world.call_deferred()
	_start_position = _van.global_position
	for node_name: String in SITES:
		var marker := get_node_or_null("../World/Sites/" + node_name) as Node3D
		if marker != null:
			_sites[SITES[node_name]] = marker.global_position
	summary = _new_summary(session_id, now)
	summary.previous_unfinished = Array(unfinished)
	_connect()
	_event("session_open", {"restarted_from_previous": LoadingScreen.restarted, "unfinished_before": unfinished.size()})
	log_files.write_summary(summary)
	set_process(true)
	set_physics_process(true)


func _new_summary(session_id: String, now: String) -> Dictionary:
	return {
		"schema": SCHEMA, "build": BUILD, "session_id": session_id, "start_utc": now, "end_utc": null,
		"status": "incomplete", "after_results": null, "restarted_from_previous": LoadingScreen.restarted,
		"source": {"editor": OS.has_feature("editor"), "automated": is_automated(), "release": not OS.is_debug_build()},
		"system": _system(), "display": _display(),
		"loading": {"load_ms": null, "graphics_prep_ms": null, "intro_s": null},
		"time": {"effective_s": 0.0, "wall_s": 0.0, "pauses": 0, "paused_s": 0.0, "unfocused": 0},
		"mission": {
			"current_stage": "", "stages_done": 0, "stages": {}, "zones": {},
			"interactions": {"started": 0, "interrupted": 0, "interrupt_reasons": {}, "idle_presses": 0},
			"tow": {"reach_entries": 0, "attaches": 0, "releases": {}, "attached_s": 0.0, "moved_m": 0.0, "yanks": 0,
				"jams": 0, "load_returns": 0, "first_clear_s": null, "attaches_to_clear": null},
			"pump": {"engages": 0, "releases": {}, "bursts": 0, "engaged_s": null, "solved": false},
			"hints": [],
		},
		"driving": {
			"distance_m": 0.0, "max_speed_kmh": 0.0, "average_moving_kmh": 0.0, "moving_s": 0.0, "stopped_s": 0.0,
			"reverse_s": 0.0, "turbo_s": 0.0, "turbo_uses": 0, "turbo_air_s": 0.0, "turbo_air_uses": 0, "handbrake_s": 0.0, "brake_s": 0.0, "brake_uses": 0,
			"drift_s": 0.0, "drifts": 0, "water_s": 0.0,   # drift_s/drifts: do detector do monitor (esquema 4)
			"surface_s": {"dirt": 0.0, "grass": 0.0, "rock": 0.0, "mud": 0.0, "water": 0.0, "asphalt": 0.0, "air": 0.0},
			"resets": 0, "rescues": 0, "auto_resets": 0, "collisions": 0, "hardest_collision_kmh": 0.0,
			"stuck_episodes": 0, "overturned_episodes": 0,
		},
		"exploration": {"region_s": {}, "route": [], "max_distance_from_start_m": 0.0},
		# Voltas completas ("*_rotations"), sequências com ao menos uma volta lateral
		# ("rollover_sequences") e como cada sequência terminou ("landings") são coisas diferentes.
		"stunts": {"sequences": 0, "points": 0, "best_points": 0, "jumps": 0, "longest_jump_m": 0.0,
			"longest_air_s": 0.0, "rotations": 0, "roll_rotations": 0, "pitch_rotations": 0, "spin_rotations": 0,
			"rollover_sequences": 0, "landings": {"soft": 0, "firm": 0, "brutal": 0, "rollover": 0},
			"best_combo": 0, "best_level": 0, "trees_broken": 0, "props_moved": {}},
		# Drift (esquema 4): tudo vem dos sinais do monitor de façanhas, sem detector próprio.
		# "points" é a parte dos drifts nos combos (já com o multiplicador); "best_points" e o
		# "points" dos eventos "drift_end" são pontos-base de um drift isolado.
		"drift": {"count": 0, "time_s": 0.0, "longest_s": 0.0, "distance_m": 0.0, "points": 0,
			"best_points": 0, "peak_angle_deg": 0.0, "milestones": 0, "in_combos": 0},
		# Objetos quebrados e atingidos (por tipo) e uso de cada rampa.
		"playground": {"destroyed": {}, "destroyed_airborne": 0, "hits": {}, "ramps": {},
			"recoveries_after_jump": 0, "recoveries_after_impact": 0},
		"results": null, "performance": {}, "errors": {}, "data_issues": {}, "previous_unfinished": [],
	}


# Hardware em termos genéricos (modelo da placa e do processador); nenhum identificador do aparelho.
func _system() -> Dictionary:
	var physical: int = int(OS.get_memory_info().get("physical", -1))
	var engine: Dictionary = Engine.get_version_info()
	var ram: Variant = null
	if physical > 0:
		ram = roundi(physical / 1048576.0)
	return {
		"os": OS.get_name(), "os_version": OS.get_version(),
		"cpu": OS.get_processor_name(), "cpu_threads": OS.get_processor_count(),
		"ram_mb": ram,
		"gpu": RenderingServer.get_video_adapter_name(), "gpu_vendor": RenderingServer.get_video_adapter_vendor(),
		"graphics_api": RenderingServer.get_video_adapter_api_version(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"godot": engine.string, "gamepads": Input.get_connected_joypads().size(),
	}


func _display() -> Dictionary:
	var settings: Dictionary = DisplaySettings.current
	var window: Window = get_tree().root
	var screen: int = DisplayServer.window_get_current_screen()
	var chosen: Variant = null
	var wanted: Variant = settings.get("resolution")
	if wanted is Vector2i:
		chosen = [wanted.x, wanted.y]
	return {
		"mode": settings.get("mode"), "vsync": settings.get("vsync"), "fps_limit": settings.get("fps"),
		"chosen_resolution": chosen,
		"window": [window.size.x, window.size.y], "scale_3d": snappedf(window.scaling_3d_scale, 0.001),
		"render_3d": [roundi(window.size.x * window.scaling_3d_scale), roundi(window.size.y * window.scaling_3d_scale)],
		"screen": [DisplayServer.screen_get_size(screen).x, DisplayServer.screen_get_size(screen).y],
		"refresh_hz": snappedf(DisplayServer.screen_get_refresh_rate(screen), 0.01),
	}


func _connect() -> void:
	_mission.logged.connect(_on_mission)
	var monitor: Node = get_node_or_null("../StuntRewards/StuntMonitor")
	if monitor != null:
		monitor.stunt_landed.connect(_on_stunt)
		monitor.drift_started.connect(_on_drift_started)
		monitor.drift_ended.connect(_on_drift_ended)
		monitor.level_reached.connect(_on_combo_level)
	for source: Node in get_parent().find_children("*", "Node3D", true, false):
		if source.has_signal("tree_broken"):
			source.tree_broken.connect(_on_tree)
	_play = get_node_or_null("../Playground") as Playground
	if _play != null:
		_play.destroyed.connect(_on_destroyed)
		_play.ramp_jumped.connect(_on_ramp_jumped)
		_play.ramp_landed.connect(_on_ramp_landed)
	var tracker: Node = get_node_or_null("../PropImpactTracker")
	if tracker != null:
		tracker.prop_hit.connect(_on_prop_hit)
	var warmup: Node = get_node_or_null("../VisualWarmup")
	if warmup != null and not warmup.is_prepared:
		warmup.prepared.connect(_on_prepared, CONNECT_ONE_SHOT)


func _find_world() -> void:
	if not is_inside_tree():
		return
	_limits = get_node_or_null("../MapLimits")
	_rescues = _limits.rescue_count if _limits != null else 0
	for body: Node in get_parent().find_children("*", "RigidBody3D", true, false):
		var category: String = PROPS.get(body.scene_file_path.get_file().get_basename(), "")
		if not category.is_empty():
			_props.append({"body": body, "category": category, "home": (body as Node3D).global_position})


func _on_prepared() -> void:
	var now: int = Time.get_ticks_msec()
	summary.loading.graphics_prep_ms = now - _opened_msec
	# Só vale como carga quando houve uma troca pela tela de preparo.
	if LoadingScreen.requested_msec > 0 and LoadingScreen.requested_msec <= _opened_msec:
		summary.loading.load_ms = now - LoadingScreen.requested_msec
		LoadingScreen.requested_msec = 0
	summary.display = _display()
	_event("graphics_ready", {"prep_ms": summary.loading.graphics_prep_ms, "load_ms": summary.loading.load_ms})


# ---------------------------------------------------------------- relógio e arquivos
func _process(delta: float) -> void:
	if not _healthy():
		return
	_watch_state()
	_watch_pause()
	_measure_frame()
	if not recording:
		return
	_flush_left -= delta
	_summary_left -= delta
	if _summary_left <= 0.0:
		_summary_left = SUMMARY_INTERVAL
		for entry: Dictionary in _errors.take_fresh():
			_event("engine_" + String(entry.kind), entry)
		_update_summary()
		if log_files.write_summary(summary):
			_storage_failures = 0
		else:
			_storage_failed()
			if not recording:
				return
	if _flush_left <= 0.0:
		_flush_left = FLUSH_INTERVAL
		if not log_files.flush():
			_storage_failed()
			if not recording:
				return
		# Desligado no meio da partida (menu de pausa): para aqui.
		if not _paused and not Settings.is_enabled():
			_finish("disabled")
			_shut()


## Gravando, sem erro interno e com os nós observados ainda de pé.
func _counting() -> bool:
	return recording and not _errors.fault and is_instance_valid(_controller) and is_instance_valid(_van) and is_instance_valid(_mission)


# Como _counting(), mas encerra o registro quando algo está errado.
func _healthy() -> bool:
	if not recording:
		return false
	if _errors.fault:
		_abort("telemetry_error", "erro interno da telemetria")
	elif not _counting():
		_abort("telemetry_error", "um nó observado deixou de existir")
	return recording


func _storage_failed() -> void:
	_storage_failures += 1
	if _storage_failures >= STORAGE_LIMIT:
		_abort("storage_error", "não foi possível gravar no disco")


# Desiste do registro sem tocar na partida. Desliga antes de tudo, para nada ser tentado de novo no
# quadro seguinte; depois salva o que der.
func _abort(status: String, reason: String) -> void:
	if not recording:
		return
	recording = false
	set_process(false)
	set_physics_process(false)
	push_warning("PlaytestProbe: registro de playtest encerrado (%s). A partida continua." % reason)
	if not _finalized:
		_finalized = true
		summary.status = status
	summary.errors = _errors.report()
	summary.end_utc = Time.get_datetime_string_from_system(true)
	log_files.write_summary(summary)
	log_files.close()
	OS.remove_logger(_errors)


func _watch_state() -> void:
	var state: int = _controller.state
	if state == _state:
		return
	_state = state
	match state:
		SessionController.State.COUNTDOWN:
			_intro_started = _clock()
			_event("intro_start")
		SessionController.State.RUNNING:
			if _intro_started >= 0.0:
				summary.loading.intro_s = snappedf(_clock() - _intro_started, 0.01)
			_event("run_start", {"intro_s": summary.loading.intro_s})
			_settle = SETTLE_TIME
		SessionController.State.FINISHED:
			_event("run_finish")
		SessionController.State.RESULTS:
			summary.results = _controller.get_results().duplicate(true)
			_event("results_shown")
			_finish("completed")


func _watch_pause() -> void:
	var paused: bool = get_tree().paused
	if paused == _paused:
		return
	_paused = paused
	if paused:
		_pause_started = Time.get_ticks_msec()
		summary.time.pauses += 1
		_event("pause_open")
		# A pausa é um bom momento para garantir o que já foi coletado.
		log_files.flush()
	else:
		var seconds: float = (Time.get_ticks_msec() - _pause_started) / 1000.0
		summary.time.paused_s = snappedf(summary.time.paused_s + seconds, 0.01)
		_settle = SETTLE_TIME
		_event("pause_close", {"seconds": snappedf(seconds, 0.01)})


# Tempo de quadro real; só a condução em foco e sem pausa entra nas estatísticas.
func _measure_frame() -> void:
	var now: int = Time.get_ticks_usec()
	var frame_ms: float = (now - _last_frame_usec) / 1000.0
	var first: bool = _last_frame_usec == 0
	_last_frame_usec = now
	if first or _paused or not _focused or _controller.state != SessionController.State.RUNNING:
		return
	var seconds: float = frame_ms / 1000.0
	_spike_quiet = maxf(0.0, _spike_quiet - seconds)
	if _settle > 0.0:
		_settle -= seconds
		return
	var bin: int = mini(int(frame_ms / BIN_MS), BINS)
	_window[bin] += 1
	_total[bin] += 1
	_window_time += seconds
	_total_time += seconds
	_window_max = maxf(_window_max, frame_ms)
	_total_max = maxf(_total_max, frame_ms)
	if frame_ms > maxf(SPIKE_MS, _median * SPIKE_FACTOR) and _spike_quiet <= 0.0:
		_spike_quiet = SPIKE_GAP
		_spikes += 1
		if _spikes <= SPIKE_LIMIT:
			log_files.push("performance", {"type": "spike", "t": _clock(), "g": _game_time(),
				"frame_ms": snappedf(frame_ms, 0.1), "stage": summary.mission.current_stage,
				"pos": _round_vector(_van.global_position)})
	if _window_time >= PERF_WINDOW:
		_close_window()


func _close_window() -> void:
	var stats: Dictionary = _frame_stats(_window, _window_time, _window_max)
	if stats.frames == 0:
		return
	_median = stats.frame_ms_p50
	stats.merge({
		"type": "window", "t": _clock(), "g": _game_time(), "stage": summary.mission.current_stage,
		# Monitores do motor: o de física é o maior passo do último segundo.
		"process_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
		"physics_ms_max": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"memory_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"video_memory_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
	})
	log_files.push("performance", stats)
	_window.fill(0)
	_window_time = 0.0
	_window_max = 0.0


# Percentis pelo histograma (precisão de meio milissegundo).
func _frame_stats(bins: PackedInt32Array, seconds: float, longest: float) -> Dictionary:
	var frames: int = 0
	for count: int in bins:
		frames += count
	var out := {"frames": frames, "seconds": snappedf(seconds, 0.01),
		"fps": snappedf(frames / seconds, 0.1) if seconds > 0.0 else 0.0}
	for pair: Array in [["frame_ms_p50", 0.5], ["frame_ms_p95", 0.95], ["frame_ms_p99", 0.99]]:
		var wanted: int = ceili(frames * float(pair[1]))
		var seen: int = 0
		var value: float = 0.0
		for i in bins.size():
			seen += bins[i]
			if seen >= wanted and frames > 0:
				value = minf((i + 1) * BIN_MS, longest)
				break
		out[pair[0]] = snappedf(value, 0.1)
	out["frame_ms_max"] = snappedf(longest, 0.1)
	return out


# ---------------------------------------------------------------- condução, caminho e situações
func _physics_process(delta: float) -> void:
	if not _counting() or _controller.state != SessionController.State.RUNNING or get_tree().paused:
		_have_motion = false
		return
	var position_now: Vector3 = _van.global_position
	var velocity: Vector3 = _van.linear_velocity
	var pending: bool = _van.is_reset_pending()
	var budget: float = maxf(velocity.length(), _last_velocity.length()) * delta * 2.0 + VanController.WHEEL_RADIUS
	var moved: float = position_now.distance_to(_last_position)
	var jumped: bool = pending or (_have_motion and moved > budget)
	_count_resets(position_now, pending)
	if jumped:
		_grace = RESET_GRACE
		_jumped_since_sample = true
	_grace = maxf(0.0, _grace - delta)
	if _have_motion and not jumped:
		_drive(delta, position_now, velocity, moved)
	_interactions()
	_props_left -= delta
	if _props_left <= 0.0:
		_props_left = PROP_INTERVAL
		_watch_props()
	_explore(delta, position_now)
	_sample_left -= delta
	if _sample_left <= 0.0:
		_sample_left += SAMPLE_INTERVAL
		_sample(position_now, velocity)
		_watch_ramps(position_now)
	_last_position = position_now
	_last_velocity = velocity
	_have_motion = true


func _drive(delta: float, position_now: Vector3, velocity: Vector3, moved: float) -> void:
	var data: Dictionary = summary.driving
	var flat := Vector2(velocity.x, velocity.z)
	var speed: float = flat.length()
	var forward: float = velocity.dot(-_van.global_basis.z)
	var live: bool = _van.player_input_enabled
	var throttle: float = Input.get_axis("reverse", "accelerate") if live else 0.0
	var handbrake: bool = live and Input.is_action_pressed("handbrake")
	_collision_quiet = maxf(0.0, _collision_quiet - delta)
	if _grace > 0.0:
		return
	data.distance_m += Vector2(position_now.x - _last_position.x, position_now.z - _last_position.z).length() if moved > 0.002 else 0.0
	data.max_speed_kmh = maxf(data.max_speed_kmh, minf(speed, moved / delta + 1.0) * 3.6)
	if speed > 1.0:
		data.moving_s += delta
	elif speed < 0.5:
		data.stopped_s += delta
	if forward < -0.8:
		data.reverse_s += delta
	if _van.turbo_active:
		data.turbo_s += delta
		if _van.turbo_airborne:
			data.turbo_air_s += delta
		if not _turbo_on:
			data.turbo_uses += 1
			data.turbo_air_uses += int(_van.turbo_airborne)
			_event("turbo_start", {"pos": _round_vector(position_now), "air": _van.turbo_airborne})
	_turbo_on = _van.turbo_active
	if handbrake:
		data.handbrake_s += delta
	var braking: bool = speed > 3.0 and (handbrake or throttle * forward < -0.6)
	if braking:
		data.brake_s += delta
		if not _braking_on:
			data.brake_uses += 1
	_braking_on = braking
	var surface: String = _surface()
	data.surface_s[surface] += delta
	if _van.in_water:
		data.water_s += delta
	_collide(position_now, velocity)
	# Comando sem sair do lugar (fora da bomba, onde isso é o jogo).
	if absf(throttle) > 0.5 and speed < 0.4 and not _van.drive_locked:
		var waited: float = _stuck
		_stuck += delta
		if waited < STUCK_TIME and _stuck >= STUCK_TIME:
			data.stuck_episodes += 1
			_event("stuck", {"pos": _round_vector(position_now), "surface": surface, "up": snappedf(_van.global_basis.y.y, 0.01)})
	elif speed > 1.5:
		_stuck = 0.0
	if _van.global_basis.y.y < 0.2 and velocity.length() < 2.0:
		var waited: float = _turned
		_turned += delta
		if waited < TURNED_TIME and _turned >= TURNED_TIME:
			data.overturned_episodes += 1
			_event("overturned", {"pos": _round_vector(position_now)})
	else:
		_turned = 0.0


func _collide(position_now: Vector3, velocity: Vector3) -> void:
	var lost: float = Vector2(_last_velocity.x - velocity.x, _last_velocity.z - velocity.z).length()
	if lost < COLLISION_DV or _collision_quiet > 0.0:
		return
	_collision_quiet = COLLISION_GAP
	var data: Dictionary = summary.driving
	data.collisions += 1
	data.hardest_collision_kmh = maxf(data.hardest_collision_kmh, snappedf(lost * 3.6, 0.1))
	var other: String = "unknown"
	var state := PhysicsServer3D.body_get_direct_state(_van.get_rid())
	if state != null:
		for i in state.get_contact_count():
			var found: Node = state.get_contact_collider_object(i) as Node
			if found != null:
				other = _kind_of(found)
				# Chão só vale se não houver nada mais específico encostado.
				if other != "terrain":
					break
	_event("collision", {"pos": _round_vector(position_now), "lost_kmh": snappedf(lost * 3.6, 0.1),
		"before_kmh": roundi(Vector2(_last_velocity.x, _last_velocity.z).length() * 3.6), "with": other})


func _kind_of(node: Node) -> String:
	if not node.is_inside_tree():
		return "unknown"
	if node.is_in_group(&"tow_load"):
		return "tow_load"
	if node is RigidBody3D:
		return PROPS.get(node.scene_file_path.get_file().get_basename(), "object")
	if String(node.name).begins_with("Sector_") or node.name == "Ground":
		return "terrain"
	var path: String = String(node.get_path())
	if path.contains("Tree") or path.contains("Forest"):
		return "tree"
	if path.contains("MapLimits"):
		return "map_limit"
	return "structure"


func _surface() -> String:
	if _van.in_water:
		return "water"
	if _van.ground_contacts == 0:
		return "air"
	if _van.in_mud:
		return "mud"
	if _particles == null:
		return "dirt"
	# O piso da maioria das rodas apoiadas.
	var votes := PackedInt32Array([0, 0, 0, 0, 0, 0])
	for ground: int in _particles.wheel_ground:
		if ground >= 0 and ground < votes.size():
			votes[ground] += 1
	var best: int = 0
	for i in votes.size():
		if votes[i] > votes[best]:
			best = i
	return GROUNDS[best]


# R, resgate dos limites e reposicionamento automático por queda, contados à parte.
func _count_resets(position_now: Vector3, pending: bool) -> void:
	var rescues: int = _rescues
	if is_instance_valid(_limits):
		rescues = _limits.rescue_count
	var pressed: bool = _van.player_input_enabled and Input.is_action_just_pressed("reset_vehicle")
	if rescues > _rescues:
		summary.driving.rescues += rescues - _rescues
		_event("rescue", _recovery_context({"pos": _round_vector(position_now)}))
	elif pressed:
		summary.driving.resets += 1
		_event("reset", _recovery_context({"pos": _round_vector(position_now), "up": snappedf(_van.global_basis.y.y, 0.01),
			"speed_kmh": roundi(_van.linear_velocity.length() * 3.6)}))
	elif pending and not _was_pending and not Input.is_action_pressed("reset_vehicle"):
		summary.driving.auto_resets += 1
		_event("auto_reset", _recovery_context({"pos": _round_vector(position_now)}))
	_rescues = rescues
	_was_pending = pending


func _interactions() -> void:
	var reach: bool = _mission.cable.can_attach()
	if reach != _reach:
		_reach = reach
		if reach:
			summary.mission.tow.reach_entries += 1
		_event("tow_reach_enter" if reach else "tow_reach_exit")
	# O botão de interagir do jogo apertado sem haver ação disponível.
	if _van.player_input_enabled and Input.is_action_just_pressed("interact") and _mission.get_prompt().is_empty():
		summary.mission.interactions.idle_presses += 1
		_event("interact_idle", {"pos": _round_vector(_van.global_position)})


## Cada caixa, barril ou cone tirado do lugar conta uma vez, tenha sido como for.
func _watch_props() -> void:
	for i in range(_props.size() - 1, -1, -1):
		var entry: Dictionary = _props[i]
		# Conferir antes de tipar: atribuir um objeto já liberado a uma variável tipada é erro.
		if not is_instance_valid(entry.body):
			_props.remove_at(i)
			continue
		var body: Node3D = entry.body
		if body.is_inside_tree() and body.global_position.distance_to(entry.home) > PROP_MOVED:
			_tally(summary.stunts.props_moved, entry.category)
			_event("prop_moved", {"pos": _round_vector(entry.home), "category": entry.category})
			_props.remove_at(i)


func _explore(delta: float, position_now: Vector3) -> void:
	var data: Dictionary = summary.exploration
	var region: String = "campo"
	for id: String in _sites:
		var flat: Vector3 = position_now - (_sites[id] as Vector3)
		if Vector2(flat.x, flat.z).length() < SITE_RADIUS:
			region = id
	if region == "campo" and Vector2(position_now.x - RESERVOIR.x, position_now.z - RESERVOIR.z).length() < RESERVOIR_RADIUS:
		region = "represa"
	data.region_s[region] = data.region_s.get(region, 0.0) + delta
	data.max_distance_from_start_m = maxf(data.max_distance_from_start_m,
		Vector2(position_now.x - _start_position.x, position_now.z - _start_position.z).length())
	if region != _region:
		_region = region
		if data.route.size() < ROUTE_LIMIT:
			data.route.append({"g": _game_time(), "region": region})
		_event("region_enter", {"region": region, "pos": _round_vector(position_now)})


func _sample(position_now: Vector3, velocity: Vector3) -> void:
	var live: bool = _van.player_input_enabled
	var forward: Vector3 = -_van.global_basis.z
	var target: float = -1.0
	var point: Node3D = _mission.get_current_point()
	if point != null:
		target = Vector2(point.global_position.x - position_now.x, point.global_position.z - position_now.z).length()
	log_files.push("samples", {
		"g": _game_time(), "x": snappedf(position_now.x, 0.01), "y": snappedf(position_now.y, 0.01),
		"z": snappedf(position_now.z, 0.01), "speed_kmh": snappedf(Vector2(velocity.x, velocity.z).length() * 3.6, 0.1),
		"heading_deg": roundi(fposmod(rad_to_deg(atan2(forward.x, -forward.z)), 360.0)),
		"throttle": snappedf(Input.get_axis("reverse", "accelerate") if live else 0.0, 0.01),
		"steer": snappedf(Input.get_axis("steer_left", "steer_right") if live else 0.0, 0.01),
		"turbo": int(_van.turbo_active), "handbrake": int(live and Input.is_action_pressed("handbrake")),
		"surface": _surface(), "wheels": _van.ground_contacts, "up": snappedf(_van.global_basis.y.y, 0.01),
		"stage": summary.mission.current_stage, "target_m": snappedf(target, 0.1),
		"tow": int(_mission.cable.is_attached()), "pump": snappedf(_mission.pump.pressure, 0.01) if _mission.pump.running else -1.0,
		"moved_by_game": int(_jumped_since_sample),
	})
	_jumped_since_sample = false


# ---------------------------------------------------------------- sinais do jogo
func _on_mission(kind: Variant, data: Variant) -> void:
	if not _counting():
		return
	if not kind is String or not data is Dictionary:
		_data_issue("mission", "event", data)
		return
	var record: Dictionary = (data as Dictionary).duplicate()
	record["pos"] = _round_vector(_van.global_position)
	_event(kind, record)
	var mission: Dictionary = summary.mission
	match kind:
		"stage_start":
			var stage: String = _text(data, "stage", kind)
			if not stage.is_empty():
				mission.current_stage = stage
				mission.stages[stage] = {"start_s": _game_time(), "seconds": null, "done": false}
		"stage_done":
			var stage: String = _text(data, "stage", kind)
			var seconds: Variant = _number(data, "seconds", kind)
			mission.stages_done += 1
			if mission.stages.has(stage):
				mission.stages[stage].seconds = seconds
				mission.stages[stage].done = true
		"zone_enter":
			var id: String = _text(data, "zone", kind)
			if not id.is_empty():
				var zone: Dictionary = mission.zones.get(id, {"entries": 0, "seconds": 0.0})
				zone.entries += 1
				mission.zones[id] = zone
				_zone_since[id] = _game_time()
		"zone_exit":
			var id: String = _text(data, "zone", kind)
			if mission.zones.has(id) and _zone_since.has(id):
				mission.zones[id].seconds = snappedf(mission.zones[id].seconds + _game_time() - _zone_since[id], 0.01)
				_zone_since.erase(id)
		"interaction_start":
			mission.interactions.started += 1
		"interaction_interrupted":
			mission.interactions.interrupted += 1
			_tally(mission.interactions.interrupt_reasons, _text(data, "reason", kind))
		"tow_attach":
			mission.tow.attaches += 1
		"tow_release":
			_tally(mission.tow.releases, _text(data, "reason", kind))
			mission.tow.attached_s = snappedf(mission.tow.attached_s + _amount(data, "seconds", kind), 0.01)
			mission.tow.moved_m = snappedf(mission.tow.moved_m + _amount(data, "moved_m", kind), 0.01)
		"tow_yank":
			mission.tow.yanks += 1
		"tow_jam":
			mission.tow.jams += 1
		"load_returned":
			mission.tow.load_returns += 1
		"path_clear":
			var since: Variant = _number(data, "since_stage_s", kind)
			var attaches: Variant = _number(data, "attaches", kind)
			if mission.tow.first_clear_s == null and mission.current_stage == "patio":
				mission.tow.first_clear_s = since
				mission.tow.attaches_to_clear = attaches
		"pump_engage":
			mission.pump.engages += 1
		"pump_release":
			_tally(mission.pump.releases, _text(data, "reason", kind))
		"pump_burst":
			mission.pump.bursts += 1
		"pump_done":
			mission.pump.solved = true
			mission.pump.engaged_s = _number(data, "seconds", kind)
		"hint":
			var id: String = _text(data, "id", kind)
			if not id.is_empty():
				mission.hints.append(id)


func _tally(counts: Dictionary, key: String) -> void:
	if not key.is_empty():
		counts[key] = int(counts.get(key, 0)) + 1


## Resultado emitido por stunt_monitor.gd: pontos e voltas são inteiros, medidas são float,
## "landing_type" é o enum LandingType e "end_reason" é texto.
func _on_stunt(result: Variant) -> void:
	if not _counting() or _controller.state != SessionController.State.RUNNING:
		return
	if not result is Dictionary:
		_data_issue("stunt", "result", result)
		return
	var values: Dictionary = {}
	for key: String in ["points", "feats", "jumps", "rotations", "roll_rotations", "pitch_rotations",
			"spin_rotations", "longest_jump", "longest_air_time", "air_time", "stars"]:
		values[key] = _number(result, key, "stunt")
	var landing: Variant = null
	var kind: Variant = (result as Dictionary).get("landing_type")
	var found: Variant = StuntMonitor.LandingType.find_key(kind) if kind is int else null
	if found is String:
		landing = (found as String).to_lower()
	else:
		_data_issue("stunt", "landing_type", kind)
	var data: Dictionary = summary.stunts
	var points: int = _whole(values.points)
	var rolls: int = _whole(values.roll_rotations)
	data.sequences += 1
	data.points += points
	data.best_points = maxi(data.best_points, points)
	data.jumps += _whole(values.jumps)
	data.longest_jump_m = snappedf(maxf(data.longest_jump_m, _real(values.longest_jump)), 0.1)
	data.longest_air_s = snappedf(maxf(data.longest_air_s, _real(values.longest_air_time)), 0.01)
	data.rotations += _whole(values.rotations)
	data.roll_rotations += rolls
	data.pitch_rotations += _whole(values.pitch_rotations)
	data.spin_rotations += _whole(values.spin_rotations)
	data.rollover_sequences += int(rolls > 0)
	if landing != null:
		data.landings[landing] += 1
	data.best_combo = maxi(data.best_combo, _whole(values.feats))
	# Drifts do combo (campos adicionais do esquema 4; resultados antigos não os trazem).
	var drift_count: int = _whole(_number(result, "drifts", "stunt")) if (result as Dictionary).has("drifts") else 0
	var drift_share: int = _whole(_number(result, "drift_points", "stunt")) if (result as Dictionary).has("drift_points") else 0
	summary.drift.points += drift_share
	summary.drift.in_combos += int(drift_count > 0)
	_event("stunt", {"pos": _round_vector(_van.global_position), "points": values.points, "feats": values.feats,
		"jumps": values.jumps, "longest_jump_m": snappedf(_real(values.longest_jump), 0.1),
		"air_s": snappedf(_real(values.air_time), 0.01), "pitch": values.pitch_rotations, "roll": values.roll_rotations,
		"spin": values.spin_rotations, "landing": landing, "end_reason": _text(result, "end_reason", "stunt"),
		"stars": values.stars, "drifts": drift_count, "drift_points": drift_share,
		"level": _whole(_number(result, "level", "stunt")) if (result as Dictionary).has("level") else 0})


## Drift confirmado pelo monitor de façanhas (o mesmo que pontua): início do drift.
func _on_drift_started() -> void:
	if not _counting() or _controller.state != SessionController.State.RUNNING:
		return
	summary.driving.drifts += 1
	summary.drift.count += 1
	var speed: float = Vector2(_van.linear_velocity.x, _van.linear_velocity.z).length()
	_event("drift", {"pos": _round_vector(_van.global_position), "speed_kmh": roundi(speed * 3.6)})


## Fim do drift: duração, distância, ângulo máximo e pontos-base. Uma linha por drift, nunca por quadro.
func _on_drift_ended(result: Variant) -> void:
	if not _counting() or _controller.state != SessionController.State.RUNNING:
		return
	if not result is Dictionary:
		_data_issue("drift", "result", result)
		return
	var duration: float = _real(_number(result, "duration", "drift"))
	var distance: float = _real(_number(result, "distance", "drift"))
	var points: int = _whole(_number(result, "points", "drift"))
	var angle: float = _real(_number(result, "peak_angle", "drift"))
	var data: Dictionary = summary.drift
	data.time_s += duration
	summary.driving.drift_s += duration
	data.longest_s = maxf(data.longest_s, duration)
	data.distance_m += distance
	data.best_points = maxi(data.best_points, points)
	data.peak_angle_deg = maxf(data.peak_angle_deg, angle)
	data.milestones += _whole(_number(result, "milestones", "drift"))
	_event("drift_end", {"pos": _round_vector(_van.global_position), "duration_s": snappedf(duration, 0.01),
		"points": points, "distance_m": snappedf(distance, 0.1), "peak_angle_deg": snappedf(angle, 0.1),
		"avg_kmh": roundi(_real(_number(result, "average_speed", "drift")))})


## O combo atual cruzou um limite de intensidade (1, 2 ou 3).
func _on_combo_level(level: Variant) -> void:
	if not _counting() or _controller.state != SessionController.State.RUNNING:
		return
	if not level is int:
		_data_issue("combo", "level", level)
		return
	summary.stunts.best_level = maxi(summary.stunts.best_level, level)
	_event("combo_level", {"level": level})


## Sinal tree_broken(index, impact_speed) das interações com a mata.
func _on_tree(_index: Variant, impact_speed: Variant) -> void:
	if not _counting() or _controller.state != SessionController.State.RUNNING:
		return
	var speed: Variant = _number({"impact_speed": impact_speed}, "impact_speed", "tree_broken")
	summary.stunts.trees_broken += 1
	_event("tree_broken", {"pos": _round_vector(_van.global_position), "speed_kmh": roundi(_real(speed) * 3.6)})


# ---------------------------------------------------------------- rampas e objetos
# Chegar perto de uma rampa conta uma aproximação; só afastar-se libera a contagem seguinte.
func _watch_ramps(position_now: Vector3) -> void:
	if not is_instance_valid(_play):
		return
	for ramp: Dictionary in _play.ramps:
		var offset: Vector3 = position_now - (ramp.lip as Vector3)
		var away: float = Vector2(offset.x, offset.z).length()
		var id: String = ramp.id
		if away < RAMP_NEAR and not _near_ramps.has(id):
			_near_ramps[id] = true
			_ramp_entry(id).approaches += 1
			_event("ramp_near", {"id": id, "pos": _round_vector(position_now),
				"speed_kmh": roundi(_van.linear_velocity.length() * 3.6)})
		elif away > RAMP_FAR:
			_near_ramps.erase(id)


func _ramp_entry(id: String) -> Dictionary:
	var ramps: Dictionary = summary.playground.ramps
	if not ramps.has(id):
		ramps[id] = {"approaches": 0, "jumps": 0, "turbo_jumps": 0, "longest_air_s": 0.0, "longest_m": 0.0, "bad_landings": 0}
	return ramps[id]


## serra_playground.gd: ramp_jumped(id: String, speed: float, turbo: bool).
func _on_ramp_jumped(id: Variant, speed: Variant, turbo: Variant) -> void:
	if not _counting() or _controller.state != SessionController.State.RUNNING:
		return
	var data := {"id": id, "speed": speed, "turbo": turbo}
	var ramp: String = _text(data, "id", "ramp_jumped")
	var fast: float = _amount(data, "speed", "ramp_jumped")
	var boosted: bool = _flag(data, "turbo", "ramp_jumped")
	if ramp.is_empty():
		return
	var entry: Dictionary = _ramp_entry(ramp)
	entry.jumps += 1
	entry.turbo_jumps += int(boosted)
	_jump_id = ramp
	_jump_at = _game_time()
	_event("ramp_jump", {"id": ramp, "pos": _round_vector(_van.global_position), "speed_kmh": roundi(fast * 3.6),
		"turbo": boosted})


## serra_playground.gd: ramp_landed(id: String, air_time: float, distance: float, upright: bool).
func _on_ramp_landed(id: Variant, air_time: Variant, distance: Variant, upright: Variant) -> void:
	if not _counting() or _controller.state != SessionController.State.RUNNING:
		return
	var data := {"id": id, "air_time": air_time, "distance": distance, "upright": upright}
	var ramp: String = _text(data, "id", "ramp_landed")
	var air: float = _amount(data, "air_time", "ramp_landed")
	var far: float = _amount(data, "distance", "ramp_landed")
	var standing: bool = _flag(data, "upright", "ramp_landed")
	if ramp.is_empty():
		return
	var entry: Dictionary = _ramp_entry(ramp)
	entry.longest_air_s = snappedf(maxf(entry.longest_air_s, air), 0.01)
	entry.longest_m = snappedf(maxf(entry.longest_m, far), 0.1)
	entry.bad_landings += int(not standing)
	_jump_id = ramp
	_jump_at = _game_time()
	_event("ramp_land", {"id": ramp, "pos": _round_vector(_van.global_position), "air_s": snappedf(air, 0.01),
		"distance_m": snappedf(far, 0.1), "upright": standing})


## serra_playground.gd: destroyed(instance_id: int, category: String, speed: float, airborne: bool).
func _on_destroyed(_id: Variant, category: Variant, speed: Variant, airborne: Variant) -> void:
	if not _counting() or _controller.state != SessionController.State.RUNNING:
		return
	var data := {"category": category, "speed": speed, "airborne": airborne}
	var kind: String = _text(data, "category", "destroyed")
	var fast: float = _amount(data, "speed", "destroyed")
	var air: bool = _flag(data, "airborne", "destroyed")
	if kind.is_empty():
		return
	_tally(summary.playground.destroyed, kind)
	summary.playground.destroyed_airborne += int(air)
	_impact_kind = kind
	_impact_at = _game_time()
	_event("destroyed", {"category": kind, "pos": _round_vector(_van.global_position), "speed_kmh": roundi(fast * 3.6),
		"air": air})


## prop_impact_tracker.gd: prop_hit(instance_id: int, category: String, approach_speed: float).
func _on_prop_hit(_id: Variant, category: Variant, speed: Variant) -> void:
	if not _counting() or _controller.state != SessionController.State.RUNNING:
		return
	var data := {"category": category, "approach_speed": speed}
	var kind: String = _text(data, "category", "prop_hit")
	var fast: float = _amount(data, "approach_speed", "prop_hit")
	if kind.is_empty():
		return
	_tally(summary.playground.hits, kind)
	_impact_kind = kind
	_impact_at = _game_time()
	_event("prop_hit", {"category": kind, "pos": _round_vector(_van.global_position), "speed_kmh": roundi(fast * 3.6)})


# O que aconteceu pouco antes de a van precisar voltar: salto de rampa ou batida num objeto.
func _recovery_context(record: Dictionary) -> Dictionary:
	if _game_time() - _jump_at <= AFTER_WINDOW:
		record["after_ramp"] = _jump_id
		summary.playground.recoveries_after_jump += 1
	if _game_time() - _impact_at <= AFTER_WINDOW:
		record["after_object"] = _impact_kind
		summary.playground.recoveries_after_impact += 1
	return record


# ---------------------------------------------------------------- leitura de dados de fora
# Número vindo de outro sistema. Ausente, de outro tipo ou não finito: anota e devolve null.
func _number(data: Dictionary, key: String, source: String) -> Variant:
	var value: Variant = data.get(key)
	if (value is int or value is float) and is_finite(value):
		return value
	_data_issue(source, key, value)
	return null


# Para somas: o que veio inválido (null) vale zero.
func _amount(data: Dictionary, key: String, source: String) -> float:
	return _real(_number(data, key, source))


func _real(value: Variant) -> float:
	if value == null:
		return 0.0
	return float(value)


func _whole(value: Variant) -> int:
	return roundi(_real(value))


# Texto vindo de outro sistema; inválido vira vazio.
func _text(data: Dictionary, key: String, source: String) -> String:
	var value: Variant = data.get(key)
	if value is String or value is StringName:
		return String(value)
	_data_issue(source, key, value)
	return ""


# Sim ou não vindo de outro sistema; inválido vale não.
func _flag(data: Dictionary, key: String, source: String) -> bool:
	var value: Variant = data.get(key)
	if value is bool:
		return value
	_data_issue(source, key, value)
	return false


# Conta cada campo recusado; o acontecimento é registrado só na primeira vez.
func _data_issue(source: String, key: String, value: Variant) -> void:
	var id: String = "%s.%s" % [source, key]
	var count: int = summary.data_issues.get(id, 0)
	summary.data_issues[id] = count + 1
	if count == 0:
		_event("data_issue", {"source": source, "field": key, "got": type_string(typeof(value))})


# ---------------------------------------------------------------- encerramento
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			if recording and _errors.fault:
				_abort("telemetry_error", "erro interno da telemetria")
			elif recording:
				# Fechada no resultado, a partida continua "completed"; só o destino é anotado.
				if _finalized:
					summary.after_results = "quit"
					_event("session_close", {"after_results": "quit"})
					_update_summary()
					log_files.write_summary(summary)
				else:
					_finish("quit")
				_shut()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if recording:
				_focused = false
				summary.time.unfocused += 1
				_event("focus_lost")
		NOTIFICATION_APPLICATION_FOCUS_IN:
			if recording and not _focused:
				_focused = true
				_settle = SETTLE_TIME
				_event("focus_back")


func _exit_tree() -> void:
	if not recording:
		return
	if _errors.fault:
		_abort("telemetry_error", "erro interno da telemetria")
		return
	# Dentro do jogo só se sai da partida reiniciando (tela de preparo) ou voltando ao menu, pela
	# pausa ou pelo resultado; fechar a janela chega antes, por notificação. A troca de cena acontece
	# ainda dentro do clique, então o destino se descobre aqui.
	var reason: String = "restarted" if LoadingScreen.is_active() and LoadingScreen.restarted else "menu"
	if _finalized:
		if summary.after_results == null:
			summary.after_results = reason
		_event("session_close", {"after_results": summary.after_results})
		_update_summary()
		log_files.write_summary(summary)
	else:
		_finish(reason)
	_shut()


# Fecha as contas da sessão e grava o resumo e a linha do CSV (uma única vez).
func _finish(status: String) -> void:
	if _finalized:
		return
	_finalized = true
	summary.status = status
	_event("session_end", {"status": status})
	_close_window()
	_update_summary()
	for entry: Dictionary in _errors.take_fresh():
		_event("engine_" + String(entry.kind), entry)
	log_files.flush()
	log_files.write_summary(summary)
	_append_csv()


func _shut() -> void:
	if not recording:
		return
	recording = false
	OS.remove_logger(_errors)
	log_files.close()
	set_process(false)
	set_physics_process(false)


func _update_summary() -> void:
	summary.end_utc = Time.get_datetime_string_from_system(true)
	summary.time.wall_s = _clock()
	if not _finalized or summary.status != "completed":
		summary.time.effective_s = snappedf(_controller.elapsed_time, 0.01) if is_instance_valid(_controller) else summary.time.effective_s
	else:
		summary.time.effective_s = snappedf(summary.results.elapsed_time, 0.01)
	var driving: Dictionary = summary.driving
	driving.average_moving_kmh = snappedf(driving.distance_m / driving.moving_s * 3.6, 0.1) if driving.moving_s > 1.0 else 0.0
	for key: String in driving:
		if driving[key] is float:
			driving[key] = snappedf(driving[key], 0.01)
	for group: Dictionary in [driving.surface_s, summary.exploration.region_s]:
		for key: String in group:
			group[key] = snappedf(group[key], 0.01)
	summary.exploration.max_distance_from_start_m = snappedf(summary.exploration.max_distance_from_start_m, 0.1)
	for key: String in ["time_s", "longest_s", "peak_angle_deg"]:
		summary.drift[key] = snappedf(summary.drift[key], 0.01)
	summary.drift.distance_m = snappedf(summary.drift.distance_m, 0.1)
	var performance: Dictionary = _frame_stats(_total, _total_time, _total_max)
	performance["spikes"] = _spikes
	summary.performance = performance
	summary.errors = _errors.report()


func _append_csv() -> void:
	var mission: Dictionary = summary.mission
	var driving: Dictionary = summary.driving
	var stunts: Dictionary = summary.stunts
	var play: Dictionary = summary.playground
	var ramp_jumps: int = 0
	for id: String in play.ramps:
		ramp_jumps += int(play.ramps[id].jumps)
	var columns: Array = [
		["schema", SCHEMA], ["build", BUILD], ["session_id", summary.session_id], ["start_utc", summary.start_utc],
		["status", summary.status], ["editor", summary.source.editor], ["effective_s", summary.time.effective_s],
		["wall_s", summary.time.wall_s], ["pauses", summary.time.pauses], ["paused_s", summary.time.paused_s],
		["stages_done", mission.stages_done], ["stage", mission.current_stage],
		# Até o WP-13, "repetidor_s" soma o resgate do gerador e a religação.
		["repetidor_s", _repeater_seconds()], ["patio_s", _stage_seconds("patio")], ["captacao_s", _stage_seconds("captacao")],
		["tow_attaches", mission.tow.attaches], ["tow_moved_m", mission.tow.moved_m], ["path_clear_s", mission.tow.first_clear_s],
		["pump_engages", mission.pump.engages], ["pump_bursts", mission.pump.bursts], ["pump_s", mission.pump.engaged_s],
		["interrupted", mission.interactions.interrupted], ["distance_m", driving.distance_m],
		["max_speed_kmh", driving.max_speed_kmh], ["resets", driving.resets], ["rescues", driving.rescues],
		["collisions", driving.collisions], ["stuck", driving.stuck_episodes], ["overturned", driving.overturned_episodes],
		["turbo_s", driving.turbo_s], ["water_s", driving.water_s], ["jumps", stunts.jumps],
		["longest_jump_m", stunts.longest_jump_m], ["trees", stunts.trees_broken], ["stunt_points", stunts.points],
		["roll_rotations", stunts.roll_rotations], ["rollover_sequences", stunts.rollover_sequences],
		["rollover_landings", stunts.landings.rollover], ["data_issues", summary.data_issues.size()],
		["fps", summary.performance.get("fps")], ["frame_ms_p95", summary.performance.get("frame_ms_p95")],
		["spikes", _spikes], ["load_ms", summary.loading.load_ms], ["graphics_prep_ms", summary.loading.graphics_prep_ms],
		["gpu", summary.system.gpu], ["errors", summary.errors.get("total", 0)],
		["turbo_air_s", driving.turbo_air_s], ["turbo_air_uses", driving.turbo_air_uses], ["ramp_jumps", ramp_jumps],
		["crates_destroyed", play.destroyed.get("crate", 0)], ["barrels_hit", play.hits.get("barrel", 0)],
		["drifts", summary.drift.count], ["drift_s", summary.drift.time_s], ["longest_drift_s", summary.drift.longest_s],
		["drift_m", summary.drift.distance_m], ["drift_points", summary.drift.points],
		["best_combo", stunts.best_combo], ["best_combo_level", stunts.best_level],
	]
	var header := PackedStringArray()
	var row := PackedStringArray()
	for column: Array in columns:
		header.append(column[0])
		row.append("" if column[1] == null else str(column[1]))
	log_files.append_csv(header, row)


func _repeater_seconds() -> Variant:
	var total: Variant = null
	for id: String in ["gerador", "energia"]:
		if _stage_seconds(id) != null:
			total = (0.0 if total == null else float(total)) + float(_stage_seconds(id))
	return total


func _stage_seconds(id: String) -> Variant:
	return summary.mission.stages[id].seconds if summary.mission.stages.has(id) else null


func _event(kind: String, data: Dictionary = {}) -> void:
	if not recording or not log_files.is_open():
		return
	var record := {"t": _clock(), "g": _game_time(), "type": kind}
	record.merge(data)
	log_files.push("events", record)


## Segundos desde a abertura da sessão, com pausas.
func _clock() -> float:
	return snappedf((Time.get_ticks_msec() - _opened_msec) / 1000.0, 0.001)


## Segundos de partida (o relógio do jogo: parado no preparo, na apresentação e na pausa).
func _game_time() -> float:
	return snappedf(_controller.elapsed_time, 0.001) if is_instance_valid(_controller) else 0.0


func _round_vector(value: Vector3) -> Array:
	return [snappedf(value.x, 0.1), snappedf(value.y, 0.1), snappedf(value.z, 0.1)]


func _write_readme(root: String) -> void:
	var path: String = root.path_join("LEIAME.txt")
	if FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string("\n".join([
		"Van 4x4 - registro local de playtest.",
		"Tudo fica neste computador; o jogo nao envia nada. Sem nomes, e-mails ou identificadores.",
		"Para analisar, copie a pasta 'telemetry' inteira.",
		"sessions/<data-UTC>_<id aleatorio>/session.json  resumo (status 'incomplete' = nao encerrada)",
		"sessions/.../events.jsonl       acontecimentos, um JSON por linha",
		"sessions/.../samples.jsonl      posicao e estado da van, 4 por segundo",
		"sessions/.../performance.jsonl  desempenho a cada 10 s e picos",
		"sessions.csv                    uma linha por sessao encerrada",
		"Desligar: menu Exibicao > Registro de playtest.",
	]) + "\n")
	file.close()
