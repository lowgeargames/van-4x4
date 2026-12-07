extends Node3D
## Carretinha do gerador (WP-12A): põe o gerador atolado no pântano e, na exploração, o cabo e o
## aviso de engatar e soltar (E / X). No plantão (WP-12B), o cabo e o aviso são os da missão.

const Trailer = preload("res://scripts/tow/trailer.gd")
const Cable = preload("res://scripts/tow/tow_cable.gd")
const Swamp = preload("res://scripts/serra_swamp.gd")
const Parts = preload("res://scripts/mission_parts.gd")
const ArcadeUi = preload("res://scripts/arcade_ui.gd")
const InteractionPrompt = preload("res://scripts/ui/interaction_prompt.gd")
const InputDevice = preload("res://scripts/ui/input_device.gd")
const VanController = preload("res://scripts/van_controller.gd")

var trailer: Trailer
var cable: Cable

var _van: VanController
var _surfaces: RefCounted
var _limits: Node
var _warmup: Node
var _standalone: bool = true
var _prompt: InteractionPrompt


## Chamar antes de entrar na árvore.
func setup(van: VanController, surfaces: RefCounted, limits: Node, warmup: Node, standalone: bool = true) -> void:
	_standalone = standalone
	_van = van
	_surfaces = surfaces
	_limits = limits
	_warmup = warmup


func _ready() -> void:
	var spot: Vector2 = Swamp.TRAILER_SPOT
	var facing := Vector3(Swamp.TRAILER_FACING.x, 0.0, Swamp.TRAILER_FACING.y).normalized()
	var ground: float = _limits.ground_height(spot.x, spot.y)
	trailer = Trailer.new()
	trailer.name = "Gerador"
	trailer.surfaces = _surfaces
	trailer.limits = _limits
	trailer.setup()
	trailer.transform = Transform3D(Basis.looking_at(facing) * Basis(Vector3.FORWARD, 0.07), Vector3(spot.x, ground + 0.78, spot.y))
	add_child(trailer)
	_build_mud(spot, ground, facing)
	if not _standalone:
		set_process(false)
		if _warmup != null:
			_warmup.preview_paths.append(_warmup.get_path_to(trailer.get_warmup_node()))
		return
	cable = Cable.new()
	cable.name = "Cabo"
	cable.van_path = NodePath("../../" + String(_van.name))
	add_child(cable)
	cable.attached.connect(func(_load: Node, _front: bool) -> void: trailer.towing = true)
	cable.released.connect(func(_reason: String, _seconds: float, _moved: float) -> void: trailer.towing = false)
	_build_prompt()
	if _warmup != null:
		for node: GeometryInstance3D in [trailer.get_warmup_node(), cable.get_warmup_node()]:
			_warmup.preview_paths.append(_warmup.get_path_to(node))
	cable.enabled = true


func _process(_delta: float) -> void:
	if not _van.player_input_enabled or not (cable.is_attached() or cable.can_attach()):
		_prompt.dismiss()
		return
	_prompt.present("Soltar cabo" if cable.is_attached() else "Engatar cabo", &"interact", InputDevice.gamepad, 0.0)


func _build_prompt() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_prompt = InteractionPrompt.new()
	_prompt.theme = ArcadeUi.build_theme()
	layer.add_child(_prompt)


# Barro amontoado em volta das rodas (fica ali depois que ela sai, marcando onde atolou).
func _build_mud(spot: Vector2, ground: float, facing: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "Atoleiro"
	holder.position = Vector3(spot.x, ground, spot.y)
	add_child(holder)
	var side: Vector3 = facing.cross(Vector3.UP).normalized()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for lateral: float in [-0.9, 0.9]:
		for along: float in [-0.46, 0.42]:
			for i in 5:
				var at: Vector3 = side * (lateral + rng.randf_range(-0.28, 0.28)) + facing * (along + rng.randf_range(-0.35, 0.35))
				at.y = _limits.ground_height(spot.x + at.x, spot.y + at.z) - ground - 0.02
				var lump := SphereMesh.new()
				lump.radius = 0.5
				lump.height = 1.0
				lump.radial_segments = 7
				lump.rings = 3
				var clod: MeshInstance3D = Parts.visual(Parts._painted(lump, Color(0.2, 0.13, 0.07) * rng.randf_range(0.85, 1.25), 0.0), at, Vector3(0.0, rng.randf_range(-PI, PI), 0.0))
				clod.scale = Vector3(rng.randf_range(0.3, 0.65), rng.randf_range(0.12, 0.24), rng.randf_range(0.3, 0.65))
				holder.add_child(clod)
	Parts.bake(holder)
