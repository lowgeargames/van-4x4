extends Node3D
## Som da Serra (WP-05): campo e pássaros, vento que cresce no alto, folhas na mata, a margem da
## represa e a voz de cada instalação. Camas em 2D; lugares em 3D. Atualiza cinco vezes por segundo.

const Kit = preload("res://audio/audio_kit.gd")

## Fonte 3D de cada lugar: marcador em World/Sites, som, nível e altura.
const SITES := {
	"Oficina": {"sound": "ambience/workshop.wav", "db": -9.0},
	"Repetidor": {"sound": "ambience/repeater.wav", "db": -7.0},
	"PatioIndustrial": {"sound": "ambience/yard.wav", "db": -6.0},
	"Captacao": {"sound": "ambience/intake_ok.wav", "db": -5.0},
}
## Campo e pássaros bem ao fundo (WP-12E): quem dá o clima é a rádio; sem ela, não fica mudo.
const NATURE_LEVEL: float = 0.15
const CELL: float = 24.0
const STEP: float = 0.2

@export_range(-30.0, 6.0) var bed_db: float = -7.0
@export_range(-30.0, 6.0) var birds_db: float = -8.0
@export_range(-30.0, 6.0) var wind_db: float = -9.0
@export_range(-30.0, 6.0) var leaves_db: float = -12.0
@export_range(-30.0, 6.0) var shore_db: float = -6.0
## Altura (m) em que o vento começa a crescer e em que chega ao máximo.
@export var wind_heights := Vector2(45.0, 105.0)

var world: Node3D
var listener: Node3D
## Quanto de mata há em volta (0 a 1), para diagnóstico.
var forest: float = 0.0
var _hush_db: float = 0.0

var _beds: Dictionary = {}
var _places: Dictionary = {}
var _shore: AudioStreamPlayer3D
var _polygon := PackedVector2Array()
var _water_height: float = 0.0
var _trees: Dictionary = {}
var _clock: float = 0.0
var _fade: float = 0.0
var _warmup: Node


func setup(serra_world: Node3D, around: Node3D, warmup: Node) -> void:
	world = serra_world
	listener = around
	_warmup = warmup


func _ready() -> void:
	for key: String in ["countryside", "birds", "breeze", "leaves"]:
		_beds[key] = Kit.player(self, Kit.loop("ambience/%s.wav" % key), &"Ambient")
	for site: String in SITES:
		var marker := world.get_node_or_null("Sites/" + site) as Marker3D
		if marker != null:
			_places[site] = _source(SITES[site].sound, SITES[site].db, 7.0, 75.0)
			_places[site].position = marker.global_position + Vector3.UP * 2.0
	_shore = _source("ambience/shore.wav", shore_db, 9.0, 90.0)
	# Os nós da cena ficam prontos depois deste.
	_collect.call_deferred()


## Troca o som de um lugar (a bomba antes e depois do reparo).
func set_place_sound(site: String, path: String) -> void:
	var node: AudioStreamPlayer3D = _places.get(site)
	if node == null:
		return
	var playing: bool = node.playing
	node.stream = Kit.loop(path)
	if playing:
		node.play()


## Liga ou cala a fonte de um lugar (o repetidor sem energia).
func set_place_enabled(site: String, enabled: bool) -> void:
	var node: AudioStreamPlayer3D = _places.get(site)
	if node != null:
		node.volume_db = float(SITES[site].db) if enabled else Kit.SILENT_DB


## Recua tudo (camas, lugares e margem) em "db" abaixo do normal.
func hush(db: float) -> void:
	for node: AudioStreamPlayer3D in _places.values() + [_shore]:
		node.volume_db += db - _hush_db
	_hush_db = db


func get_place_sound(site: String) -> String:
	var node: AudioStreamPlayer3D = _places.get(site)
	return node.stream.resource_path.get_file() if node != null else ""


func _source(path: String, volume: float, unit: float, reach: float) -> AudioStreamPlayer3D:
	var node := AudioStreamPlayer3D.new()
	node.stream = Kit.loop(path)
	node.bus = &"Ambient" if AudioServer.get_bus_index(&"Ambient") >= 0 else &"Master"
	node.volume_db = volume
	node.unit_size = unit
	node.max_distance = reach
	add_child(node)
	return node


# Grade de troncos (para saber se há mata por perto) e contorno da represa.
func _collect() -> void:
	if not is_inside_tree():
		return
	for source: Node in get_parent().find_children("*", "Node3D", true, false):
		if source.has_method("get_tree_shapes"):
			for i in source.tree_bindings.size():
				var at: Vector3 = (source.get_tree_shapes(i)[0] as Node3D).global_position
				var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
				_trees[cell] = int(_trees.get(cell, 0)) + 1
	for splash: Node in get_tree().get_nodes_in_group(&"water_splash"):
		var zone := splash.get_parent() as Node3D
		var volume := zone.get_node_or_null("WaterVolume") as CollisionShape3D
		if volume == null or not volume.shape is ConvexPolygonShape3D:
			continue
		var points: PackedVector3Array = (volume.shape as ConvexPolygonShape3D).points
		for i in range(0, points.size(), 2):
			var p: Vector3 = volume.global_transform * points[i]
			_polygon.append(Vector2(p.x, p.z))
		_water_height = zone.global_position.y
		break


func _process(delta: float) -> void:
	if _warmup != null and not _warmup.is_prepared:
		return
	_clock -= delta
	if _clock > 0.0:
		return
	_clock = STEP
	if _fade < 1.0:
		_fade = minf(1.0, _fade + STEP / 2.5)
		for node: AudioStreamPlayer3D in _places.values():
			if not node.playing:
				node.play(randf() * node.stream.get_length())
	var at: Vector3 = listener.global_position
	var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
	var around: int = 0
	for x in range(-1, 2):
		for z in range(-1, 2):
			around += int(_trees.get(cell + Vector2i(x, z), 0))
	forest = Kit.approach(forest, clampf(around / 38.0, 0.0, 1.0), 2.0, STEP)
	var high: float = smoothstep(wind_heights.x, wind_heights.y, at.y)
	# Depressa, o vento da van e o motor tomam conta: o ambiente recua um pouco.
	var body := listener as RigidBody3D
	var calm: float = 1.0 - 0.45 * smoothstep(8.0, 28.0, body.linear_velocity.length() if body != null else 0.0)
	Kit.drive(_beds.countryside, _fade * calm * (1.0 - 0.35 * high) * NATURE_LEVEL, bed_db + _hush_db)
	Kit.drive(_beds.birds, _fade * calm * (0.35 + 0.65 * forest) * NATURE_LEVEL, birds_db + _hush_db)
	Kit.drive(_beds.breeze, _fade * (0.3 + 0.7 * high), wind_db + _hush_db)
	Kit.drive(_beds.leaves, _fade * calm * forest, leaves_db + _hush_db)
	_move_shore(Vector2(at.x, at.z))


# A fonte da margem acompanha o ponto do contorno mais perto de quem ouve.
func _move_shore(from: Vector2) -> void:
	if _polygon.size() < 3:
		return
	var best := Vector2.ZERO
	var distance: float = INF
	for i in _polygon.size():
		var point: Vector2 = Geometry2D.get_closest_point_to_segment(from, _polygon[i], _polygon[(i + 1) % _polygon.size()])
		var d: float = from.distance_squared_to(point)
		if d < distance:
			distance = d
			best = point
	_shore.global_position = Vector3(best.x, _water_height + 0.4, best.y)
	if _fade > 0.5 and not _shore.playing and distance < 8100.0:
		_shore.play(randf() * _shore.stream.get_length())
	elif _shore.playing and distance > 12100.0:
		_shore.stop()
