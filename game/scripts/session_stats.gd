extends RefCounted
## Coletor de uma sessão; não detecta manobras nem aplica forças.
const StuntMonitor = preload("res://scripts/stunt_monitor.gd")
const TREE_POINTS: int = 100
const PROP_POINTS: int = 25
## Depois de um reposicionamento, a van assenta: nada disso vira estatística.
const RESET_GRACE: float = 1.0
## Fora da água por menos que isto, a volta ainda é o mesmo mergulho (a beira oscila).
const WATER_DRY_TIME: float = 1.5
## Caixas quebradas com este intervalo ou menos formam uma sequência; da terceira em diante, e
## quando quebradas no ar, rendem um pouco mais.
const CHAIN_GAP: float = 1.5
const CHAIN_BONUS_FROM: int = 3
const CHAIN_BONUS: int = 25
const AIR_BONUS: int = 25
var _active: bool = false
var _data: Dictionary = {
	"elapsed_time": 0.0, "distance": 0.0, "jumps": 0,
	"longest_jump": 0.0, "longest_air_time": 0.0, "total_air_time": 0.0,
	"pitch_rotations": 0, "roll_rotations": 0, "spin_rotations": 0, "rotations": 0,
	"sequences": 0, "best_combo": 0, "clean_landings": 0, "brutal_landings": 0, "rollovers": 0,
	"trees_broken": 0, "points": 0, "stars": 0,
	"crates_hit": 0, "barrels_hit": 0, "cones_hit": 0, "props_hit": 0,
	"tree_points": 0, "prop_points": 0, "total_points": 0,
	"max_speed": 0.0, "water_entries": 0, "water_time": 0.0, "mud_time": 0.0,
	"turbo_time": 0.0, "recoveries": 0, "best_sequence_points": 0, "best_sequence_feats": 0,
	"tow_connections": 0, "tow_distance": 0.0, "relief_bursts": 0,
	"crates_destroyed": 0, "best_destruction_chain": 0,
	# Drifts (WP-10): vêm dos resultados do monitor, sem contagem própria.
	"drifts": 0, "drift_time": 0.0, "longest_drift": 0.0, "drift_distance": 0.0, "drift_points": 0,
}
var _destroyed: Dictionary = {}
var _chain: int = 0
var _chain_time: float = -INF
var _result: Dictionary = {}
var _trees: Dictionary = {}
var _props: Dictionary = {}
var _baseline_points: int = 0
var _baseline_stars: int = 0
var _last_stars: int = 0
var _previous_position: Vector3
var _previous_speed: float = 0.0
var _skip_next_sample: bool = false
var _resetting: bool = false
var _grace: float = 0.0
var _dry: float = WATER_DRY_TIME


func start(van: RigidBody3D, points: int, stars: int) -> void:
	_baseline_points = points
	_baseline_stars = stars
	_last_stars = stars
	_previous_position = van.global_position
	_previous_speed = van.linear_velocity.length()
	_active = true


func sample_motion(van: RigidBody3D, delta: float, reset_requested: bool) -> void:
	if not _active:
		return
	var position_now: Vector3 = van.global_position
	var speed: float = van.linear_velocity.length()
	var displacement: float = position_now.distance_to(_previous_position)
	# Margem ligada ao raio da roda, não à velocidade máxima de direção.
	# O envelope acompanha velocidades reais, inclusive em saltos/turbo rápidos.
	var motion_budget: float = maxf(speed, _previous_speed) * delta * 2.0 + van.WHEEL_RADIUS
	var driven: bool = not reset_requested and not _skip_next_sample and displacement <= motion_budget
	if driven:
		_data.distance += displacement
	# R e resgate contam uma vez cada, mesmo que o pedido dure mais de um passo.
	if reset_requested and not _resetting:
		_data.recoveries += 1
	if reset_requested or displacement > motion_budget:
		_grace = RESET_GRACE
	_resetting = reset_requested
	_sample_feel(van, delta, driven, displacement)
	# R pode ser aplicado na integração seguinte: descarta também essa amostra.
	_skip_next_sample = reset_requested
	_previous_position = position_now
	_previous_speed = speed


# Velocidade, água, lama e turbo: só o que a van viveu dirigindo, nunca reposicionada.
func _sample_feel(van: RigidBody3D, delta: float, driven: bool, displacement: float) -> void:
	var wet: bool = van.get("in_water") == true
	if _grace > 0.0 or not driven:
		_grace = maxf(0.0, _grace - delta)
		# Reaparecer dentro d'água não é um mergulho.
		_dry = 0.0 if wet else _dry + delta
		return
	var flat: float = Vector2(van.linear_velocity.x, van.linear_velocity.z).length()
	# O deslocamento real limita picos de velocidade de um solavanco do solver.
	var real: float = minf(flat, displacement / maxf(delta, 0.0001) + 1.0)
	_data.max_speed = maxf(_data.max_speed, real * 3.6)
	if wet:
		if _dry >= WATER_DRY_TIME:
			_data.water_entries += 1
		_dry = 0.0
		_data.water_time += delta
	else:
		_dry += delta
	if van.get("in_mud") == true:
		_data.mud_time += delta
	if van.get("turbo_active") == true:
		_data.turbo_time += delta


func record_stunt(result: Dictionary) -> void:
	if not _active or int(result.session_stars) <= _last_stars:
		return
	# session_stars cresce em toda façanha válida (ao menos uma estrela).
	# Serve como sequência do monitor único, sem criar outro contador nele.
	_last_stars = int(result.session_stars)
	# Uma sequência pode ter vários voos (ou nenhum, num capotamento em terra).
	_data.sequences += 1
	_data.best_combo = maxi(_data.best_combo, result.feats)
	if int(result.points) > _data.best_sequence_points:
		_data.best_sequence_points = int(result.points)
		_data.best_sequence_feats = result.feats
	_data.jumps += result.jumps
	_data.longest_jump = maxf(_data.longest_jump, result.longest_jump)
	_data.longest_air_time = maxf(_data.longest_air_time, result.longest_air_time)
	_data.total_air_time += result.air_time
	_data.pitch_rotations += result.pitch_rotations
	_data.roll_rotations += result.roll_rotations
	_data.spin_rotations += result.spin_rotations
	_data.rotations += result.rotations
	# Resultados sem campos de drift (testes antigos, outras fontes) simplesmente não somam nada.
	_data.drifts += int(result.get("drifts", 0))
	_data.drift_time += float(result.get("drift_time", 0.0))
	_data.longest_drift = maxf(_data.longest_drift, float(result.get("longest_drift", 0.0)))
	_data.drift_distance += float(result.get("drift_distance", 0.0))
	_data.drift_points += int(result.get("drift_points", 0))
	match result.landing:
		StuntMonitor.Landing.CLEAN: _data.clean_landings += 1
		StuntMonitor.Landing.BRUTAL: _data.brutal_landings += 1
		StuntMonitor.Landing.ROLLOVER: _data.rollovers += 1
	# Usa o acumulado real, sem somar novamente os pontos individuais.
	_data.points = int(result.session_points) - _baseline_points
	_data.stars = int(result.session_stars) - _baseline_stars
	_update_total()


## Contadores das mecânicas da missão (só as chaves já previstas).
func record_extra(key: String, amount: float) -> void:
	if _active and key in ["tow_connections", "tow_distance", "relief_bursts"]:
		if _data[key] is int:
			_data[key] += roundi(amount)
		else:
			_data[key] += amount


func record_tree(source_id: int, index: int) -> void:
	if not _active:
		return
	var key: String = "%d:%d" % [source_id, index]
	if not _trees.has(key):
		_trees[key] = true
		_data.trees_broken += 1
		_data.tree_points += TREE_POINTS
		_update_total()


func record_prop(instance_id: int, category: String) -> void:
	if not _active or _props.has(instance_id):
		return
	var field: String = {"crate": "crates_hit", "barrel": "barrels_hit", "cone": "cones_hit"}.get(category, "")
	if field.is_empty():
		return
	_props[instance_id] = true
	_data[field] += 1
	_data.props_hit += 1
	_data.prop_points += PROP_POINTS
	_update_total()


## Cada caixa quebrada conta uma vez; "time" é o relógio da partida.
func record_destroyed(instance_id: int, category: String, airborne: bool, time: float) -> void:
	if not _active or category != "crate" or _destroyed.has(instance_id):
		return
	_destroyed[instance_id] = true
	# Quebrar também é atingir: os pontos do objeto entram uma vez só, tenha ela sido empurrada antes ou não.
	record_prop(instance_id, category)
	_data.crates_destroyed += 1
	_chain = _chain + 1 if time - _chain_time <= CHAIN_GAP else 1
	_chain_time = time
	_data.best_destruction_chain = maxi(_data.best_destruction_chain, _chain)
	_data.prop_points += (CHAIN_BONUS if _chain >= CHAIN_BONUS_FROM else 0) + (AIR_BONUS if airborne else 0)
	_update_total()


func _update_total() -> void:
	# points mantém o significado anterior: somente façanhas do monitor.
	_data.total_points = _data.points + _data.tree_points + _data.prop_points


func finish(elapsed_time: float) -> void:
	if not _active:
		return
	_active = false
	_data.elapsed_time = elapsed_time
	_result = _data.duplicate(true)
	_result.make_read_only()


func get_snapshot() -> Dictionary:
	if not _active and not _result.is_empty():
		return _result
	var snapshot: Dictionary = _data.duplicate(true)
	snapshot.make_read_only()
	return snapshot
