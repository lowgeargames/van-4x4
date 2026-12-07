extends SceneTree
## WP-03D · Gera as três instalações da Serra: captação, repetidor e pátio industrial.
## Cada cena sai com poucas malhas fundidas (kit City, kit Factory e estruturas próprias), colisões
## simples, placas, pontos de serviço e a lista de áreas onde a vegetação em execução não nasce.
## Confere distância às estradas, relevo sob as peças, sobreposições, árvores do mundo e o acesso aos
## pontos de serviço; sai com código 1 se algo falhar. Edite as composições aqui, não nas cenas.
##
## Na raiz do repositório:
##   godot --headless --path game --script "$(pwd)/tools/art/build_serra_installations.gd"
##
## Coordenadas em metros, relativas ao marcador Sites/<local>: x para leste, z para sul, y acima do
## pátio. Os modelos Kenney têm a frente em -Z: giro 0 olha para o norte, 90 para oeste, -90 para
## leste e 180 para o sul.

const KITS := "res://assets/environment/serra/workshop/"
const WORLD := "res://assets/environment/serra/serra_world.scn"
const SCENES := "res://scenes/world/"
const MESHES := "res://assets/environment/serra/installations/"
const SHADER := "res://assets/environment/serra/shaders/serra_installation.gdshader"
const FONT := "res://assets/ui/fonts/BarlowCondensed-Bold.ttf"
const BARREL := "res://scenes/physics_barrel.tscn"
const CONE := "res://scenes/physics_cone.tscn"

const HALF_WIDTH := {"Circuito": 3.5, "Vale": 3.0, "Vau": 2.4, "Contorno": 3.0, "CortaSerra": 2.1}
# Folga mínima entre a borda da estrada e qualquer peça sólida; props soltos podem chegar mais perto.
const ROAD_MARGIN := 1.0
const PROP_MARGIN := 0.6
# Peça menor que isto some à distância e não projeta sombra (mesma regra da oficina).
const SMALL_PIECE := 3.2
const SMALL_RANGE := 220.0
# Fundo máximo que uma peça pode ficar encravada na encosta.
const MAX_BURIED := 1.9
const WATER := 35.0

const CONCRETE := Color(0.56, 0.54, 0.49)
const STEEL := Color(0.27, 0.28, 0.30)
const GALVANIZED := Color(0.55, 0.57, 0.56)
const YELLOW := Color(0.86, 0.62, 0.13)
const RUST := Color(0.50, 0.27, 0.16)
const TOWER_RED := Color(0.70, 0.20, 0.13)
const TOWER_WHITE := Color(0.86, 0.84, 0.78)
const PIPE_BLUE := Color(0.23, 0.43, 0.49)
const POST := Color(0.38, 0.39, 0.39)
const SOLAR := Color(0.09, 0.15, 0.29)
const PANEL_CREAM := Color(0.93, 0.86, 0.66)

# Paleta por local: reboco, telhado, fundo da placa.
const PALETTES := {
	"Captacao": {"plaster": Color(0.68, 0.66, 0.58), "roof": Color(0.27, 0.37, 0.38), "board": Color(0.11, 0.26, 0.32)},
	"Repetidor": {"plaster": Color(0.72, 0.69, 0.61), "roof": Color(0.31, 0.31, 0.32), "board": Color(0.36, 0.10, 0.08)},
	"PatioIndustrial": {"plaster": Color(0.62, 0.56, 0.45), "roof": Color(0.37, 0.28, 0.24), "board": Color(0.17, 0.15, 0.13)},
	# Contêineres do pátio: contraste azulado contra a ferrugem dos prédios.
	"carga": {"plaster": Color(0.66, 0.60, 0.49), "roof": Color(0.24, 0.37, 0.43)},
	# Equipamento de serviço: o mesmo amarelo nos três locais.
	"servico": {"plaster": Color(0.80, 0.72, 0.52), "roof": Color(0.80, 0.56, 0.13)},
}
# Peças que serão alvo do futuro serviço de reparo.
const SERVICE_EQUIPMENT := ["BombaPrincipal", "QuadroTransmissao", "GeradorPatio"]


## Acumulador de uma malha fundida.
class Buffer:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()


## Uma instalação em montagem.
class Site:
	var id: String
	var pad: Vector3
	var root: Node3D
	var visual: Node3D
	var solid: StaticBody3D
	var thin: StaticBody3D
	var buffers := {}
	var materials := {}
	var footprints: Array = []
	var keep_out: Array[Rect2] = []
	var services: Array = []
	var problems: Array[String] = []
	var notes: Array[String] = []


var _world: Node3D
var _heights := PackedFloat32Array()
var _roads: Array = []
var _font: Font
var _shader: Shader


func _initialize() -> void:
	_world = (load(WORLD) as PackedScene).instantiate()
	_font = load(FONT)
	_shader = load(SHADER)
	_load_ground()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MESHES))
	var failed := false
	for entry: Array in [
		["Captacao", "CaptacaoSerra", "captacao_serra", _captacao],
		["Repetidor", "RepetidorSerra", "repetidor_serra", _repetidor],
		["PatioIndustrial", "PatioIndustrialSerra", "patio_industrial_serra", _patio],
	]:
		var site: Site = _begin(entry[0], entry[1])
		(entry[3] as Callable).call(site)
		failed = not _finish(site, entry[2]) or failed
	_world.free()
	quit(1 if failed else 0)


# ---------------------------------------------------------------------------------------------
# Composições
# ---------------------------------------------------------------------------------------------

# Captação: casa de bombas, reservatórios, conjunto de bombeamento (serviço) e a tomada d'água na
# margem nordeste, ligada por uma adutora. Estradas: Vale (oeste), Vau (leste) e Contorno (sul).
func _captacao(s: Site) -> void:
	_kit(s, "CasaDeBombas", "city/building-p", Vector2(-9.5, -12.4), 180.0, 6.2)
	_kit(s, "ReservatorioTratado", "city/detail-tank-large", Vector2(10.0, -12.2), 0.0, 4.1)
	_kit(s, "CaixaElevada", "city/water-tower", Vector2(-1.0, -15.3), 0.0, 4.4)
	# Conjunto de bombeamento sobre base de concreto: é o equipamento do futuro serviço.
	_slab(s, Rect2(-3.9, -12.4, 9.4, 4.2), CONCRETE, 0.06)
	_kit(s, "BombaPrincipal", "factory/machine", Vector2(-1.7, -10.4), 90.0, 1.5)
	_kit(s, "BombaReserva", "factory/machine-window", Vector2(1.8, -10.4), 90.0, 1.5)
	_kit(s, "PainelBombas", "factory/screen-panel-wide", Vector2(4.5, -9.6), 180.0, 1.35)
	_kit(s, "ValvulaRecalque", "factory/pipe-large-valve", Vector2(5.0, -11.4), 0.0, 0.7, 0.55, false)
	for x: float in [-3.6, 3.4]:
		_kit(s, "Guarda%d" % int(x + 4.0), "factory/structure-yellow-medium", Vector2(x, -8.9), 0.0, 0.9)
	# Tubulações: adutora da represa, barrilete das bombas, recalque e distribuição.
	var water: float = WATER - s.pad.y
	var deck: float = water + 1.1
	_pipe(s, [Vector3(48.6, water - 1.8, -33.0), Vector3(48.6, deck + 0.75, -33.0), Vector3(41.5, deck + 0.75, -32.6),
		Vector3(30.0, _ground(s, Vector2(30.0, -27.0)) + 0.75, -27.0), Vector3(17.5, _ground(s, Vector2(17.5, -17.3)) + 0.75, -17.3),
		Vector3(4.6, 0.75, -16.9), Vector3(4.6, 0.75, -12.6), Vector3(1.8, 0.75, -12.6), Vector3(1.8, 0.75, -11.2)], 0.32, PIPE_BLUE)
	_pipe(s, [Vector3(1.8, 0.75, -12.6), Vector3(-1.7, 0.75, -12.6), Vector3(-1.7, 0.75, -11.2)], 0.26, PIPE_BLUE)
	_pipe(s, [Vector3(2.8, 1.35, -10.4), Vector3(5.0, 1.35, -10.4), Vector3(5.0, 1.0, -11.4), Vector3(7.4, 1.0, -11.6)], 0.24, PIPE_BLUE)
	_pipe(s, [Vector3(-3.0, 1.2, -10.8), Vector3(-5.0, 1.2, -10.8), Vector3(-5.2, 1.2, -11.2)], 0.2, PIPE_BLUE)
	_pipe(s, [Vector3(11.6, 0.7, -14.6), Vector3(11.6, 0.7, -16.0), Vector3(11.6, -1.4, -16.6)], 0.24, PIPE_BLUE)
	# Tomada d'água: passarela na margem, válvula, guarda-corpo e crivo submerso.
	_deck(s, Rect2(40.6, -34.6, 7.2, 3.6), deck, water - 3.0)
	_kit(s, "ValvulaTomada", "factory/pipe-large-valve", Vector2(43.4, -32.7), 90.0, 0.85, deck + 0.35, false)
	_rail(s, [Vector2(40.8, -34.5), Vector2(47.7, -34.5), Vector2(47.7, -31.1), Vector2(40.8, -31.1)], deck)
	_cylinder(s, Vector3(48.6, water - 2.3, -33.0), Vector3(48.6, water - 1.5, -33.0), 0.55, STEEL, 10)
	_cylinder(s, Vector3(46.6, deck, -34.1), Vector3(46.6, deck + 2.2, -34.1), 0.07, GALVANIZED)
	_box(s, Vector3(46.6, deck + 2.3, -34.1), Vector3(0.28, 0.28, 0.28), YELLOW, 0.0, 0.8)
	# Cercado: fundos e laterais fechados, frente aberta diante das bombas.
	_fence(s, [Vector2(-3.9, -7.3), Vector2(-16.0, -7.3), Vector2(-16.0, -17.9), Vector2(15.0, -17.9)])
	_fence(s, [Vector2(15.0, -15.4), Vector2(15.0, -7.3), Vector2(5.8, -7.3)])
	for x: float in [-4.3, 6.2]:
		_kit(s, "Sinaleiro%d" % int(x + 5.0), "factory/warning-orange", Vector2(x, -7.3), 0.0, 1.45, _ground(s, Vector2(x, -7.3)))
	# Apoio entre o Vale e o Contorno: contêiner de manutenção e tubos de reposição.
	_kit(s, "ContainerManutencao", "city/shipping-container-a", Vector2(-11.2, 10.6), 90.0, 7.4)
	_pipe_stack(s, Vector2(-4.6, 11.2), 90.0, 4.2, 0.34, RUST)
	_kit(s, "CaixasPecas", "factory/box-large", Vector2(-15.4, 12.6), 20.0, 1.5)
	for p: Vector2 in [Vector2(-16.4, 8.6), Vector2(-15.4, 8.2), Vector2(-5.6, 8.0)]:
		_prop(s, BARREL, p, 0.61)
	_sign(s, Vector2(-24.0, -4.4), -68.0, "CAPTAÇÃO DE ÁGUA", 5.2, 1.35)
	_bay(s, Vector2(0.6, -5.6), 0.0, 3.0)
	_service(s, "captacao", "BombaPrincipal", Vector2(0.6, -5.6), 0.0, Vector2(0.05, -11.6))
	_clear_ground(s, Rect2(-16.5, -18.4, 32.0, 11.6))
	_clear_ground(s, Rect2(-17.0, 7.2, 15.5, 6.8))
	_clear_ground(s, Rect2(39.0, -36.5, 12.0, 8.0))
	_clear_ground(s, Rect2(16.0, -30.0, 24.0, 12.0))


# Repetidor: torre treliçada de 34 m como marco, abrigo técnico, quadro de transmissão (serviço),
# gerador com tanque e painéis solares. A estrada cruza o pátio de oeste-noroeste a leste.
func _repetidor(s: Site) -> void:
	_tower(s, Vector2(9.6, -11.2), 34.0, 2.5, 0.65)
	_slab(s, Rect2(-4.4, -15.6, 7.0, 5.2), CONCRETE, 0.07)
	_kit(s, "AbrigoTecnico", "city/building-k", Vector2(-1.2, -13.0), 180.0, 4.6)
	_slab(s, Rect2(3.0, -11.5, 3.2, 1.9), CONCRETE, 0.07)
	_kit(s, "QuadroTransmissao", "factory/screen-panel-wide", Vector2(4.5, -10.8), 180.0, 1.55)
	# Eletrocalha entre o abrigo e a torre.
	_box(s, Vector3(4.6, 3.1, -12.5), Vector3(5.2, 0.12, 0.45), GALVANIZED)
	for x: float in [2.7, 4.7, 6.6]:
		_post(s, Vector2(x, -12.5), -0.05, 3.1, 0.12, GALVANIZED)
	_slab(s, Rect2(13.2, -15.4, 3.9, 8.8), CONCRETE, 0.07)
	_kit(s, "Gerador", "factory/machine-fortified", Vector2(15.1, -8.4), 90.0, 1.4)
	_kit(s, "TanqueDiesel", "city/detail-tank", Vector2(15.2, -13.5), 90.0, 3.2)
	# Do cotovelo do tanque até dentro da boca do gerador.
	_pipe(s, [Vector3(15.2, 0.65, -12.35), Vector3(15.2, 0.65, -8.8)], 0.09, STEEL)
	_fence(s, [Vector2(-1.6, -7.4), Vector2(-7.0, -8.9), Vector2(-7.0, -18.0), Vector2(18.0, -18.0), Vector2(18.0, -2.4), Vector2(9.6, -4.3)])
	for p: Vector2 in [Vector2(-1.1, -7.2), Vector2(9.1, -4.2)]:
		_kit(s, "Sinaleiro%d" % int(p.x), "factory/warning-orange", p, 0.0, 1.45, _ground(s, p))
	# Energia auxiliar voltada para o sul, sem tapar a vista do vale.
	_solar(s, Vector2(-12.0, 8.8))
	_solar(s, Vector2(-5.0, 10.2))
	_kit(s, "BateriasSolar", "factory/machine", Vector2(0.9, 11.0), 90.0, 1.0)
	_pipe_stack(s, Vector2(7.6, 12.0), 90.0, 3.2, 0.2, GALVANIZED.darkened(0.2))
	_sign(s, Vector2(-12.8, -15.4), -112.0, "REPETIDOR DA SERRA", 5.0, 1.35)
	_bay(s, Vector2(3.9, -7.1), -15.0, 2.8)
	_service(s, "repetidor", "QuadroTransmissao", Vector2(3.9, -7.1), 0.0, Vector2(6.1, -10.8))
	_clear_ground(s, Rect2(-7.4, -18.4, 25.8, 12.0))
	_clear_ground(s, Rect2(4.0, -8.0, 14.4, 4.6))
	_clear_ground(s, Rect2(-15.5, 6.0, 25.0, 7.6))


# Pátio industrial: beneficiamento a leste (usina, silo, chaminé e galpão), gerador (serviço) de
# frente para a estrada, depósito de contêineres com guindaste a noroeste e área livre para
# obstáculos. O circuito corta o pátio de norte a sul e o Vau chega do oeste.
func _patio(s: Site) -> void:
	_kit(s, "Usina", "city/building-m", Vector2(16.8, -7.0), 90.0, 7.5)
	_kit(s, "Galpao", "city/building-s", Vector2(15.8, 9.6), 90.0, 7.0)
	_kit(s, "Chamine", "city/chimney-medium", Vector2(25.0, -16.6), 0.0, 8.4, 1.1)
	# Silo elevado alimentado por correia.
	_silo(s, Vector2(19.2, -17.0), 3.0)
	_conveyor(s, Vector3(11.0, 0.45, -17.0), Vector3(17.8, 7.6, -17.0))
	_pipe(s, [Vector3(18.6, 3.4, -11.0), Vector3(18.6, 3.4, -14.4), Vector3(19.0, 3.4, -15.6)], 0.3, RUST)
	for z: float in [-0.8, 0.3]:
		_pipe(s, [Vector3(19.4, 2.7, -2.4), Vector3(19.4, 2.7, z + 1.2), Vector3(18.4, 2.7, z + 2.9)], 0.22, RUST if z < 0.0 else STEEL)
	_slab(s, Rect2(20.6, 2.6, 6.2, 7.2), CONCRETE, 0.1, 1.0)
	_kit(s, "TanqueProcesso", "city/detail-tank-large", Vector2(23.8, 6.2), 0.0, 3.4, 1.0)
	_pipe(s, [Vector3(21.4, 2.0, 6.2), Vector3(19.0, 2.0, 6.2)], 0.28, RUST)
	# Gerador do pátio: o equipamento do futuro serviço, com combustível ao lado.
	_slab(s, Rect2(7.4, -2.2, 3.0, 6.4), CONCRETE, 0.06)
	_kit(s, "GeradorPatio", "factory/machine-connection-pipe", Vector2(9.0, -0.6), 90.0, 1.65)
	_kit(s, "TanqueGerador", "city/detail-tank", Vector2(9.0, 2.8), 0.0, 3.0)
	_pipe(s, [Vector3(9.0, 0.55, 2.0), Vector3(9.0, 0.55, 0.5)], 0.12, STEEL)
	# Carga e descarga diante do galpão.
	_kit(s, "CargaA", "factory/box-large", Vector2(10.9, 13.4), 8.0, 1.7)
	_kit(s, "CargaB", "factory/box-wide", Vector2(10.9, 13.4), -12.0, 1.5, 0.94, false)
	_kit(s, "CargaC", "factory/box-long", Vector2(10.7, 15.7), 82.0, 1.7)
	_kit(s, "CargaD", "factory/box-small", Vector2(11.2, 4.2), 30.0, 1.7)
	# Depósito de contêineres e guindaste.
	_kit(s, "ContainerA", "city/shipping-container-a", Vector2(-15.2, -12.4), 0.0, 7.4)
	_kit(s, "ContainerB", "city/shipping-container-b", Vector2(-15.1, -12.1), 4.0, 7.4, 2.58, false)
	_kit(s, "ContainerC", "city/shipping-container-c", Vector2(-15.2, -4.9), 0.0, 7.0)
	_kit(s, "ContainerD", "city/shipping-container-b", Vector2(-8.6, -17.0), 90.0, 7.4)
	_kit(s, "ContainerE", "city/shipping-container-c", Vector2(-8.9, -16.9), 86.0, 7.0, 2.58, false)
	# Só a base do guindaste colide: o braço passa por cima da van.
	_kit(s, "Guindaste", "factory/crane", Vector2(-9.2, -12.6), 38.0, 2.5, 0.0, true, Vector3(2.4, 3.2, 2.4), true)
	# Área livre para futuras interações e obstáculos, demarcada no chão.
	for p: Vector2 in [Vector2(-10.6, -8.4), Vector2(-6.4, -8.4), Vector2(-10.6, -3.2), Vector2(-6.4, -3.2)]:
		_kit(s, "Faixa%d_%d" % [int(p.x), int(p.y)], "factory/indicator-special-lines", p, 0.0, 2.2, 0.04, false)
	_marker(s, "AreaObstaculos", Vector2(-8.5, -6.0), 0.0, {"tamanho": Vector2(8.0, 10.0)})
	for p: Vector2 in [Vector2(-11.6, -9.8), Vector2(-9.4, -5.8), Vector2(-5.6, -10.2), Vector2(-11.8, -1.9)]:
		_prop(s, CONE, p, 0.46)
	for p: Vector2 in [Vector2(-12.0, -17.9), Vector2(-17.2, -8.4), Vector2(-16.3, -8.9), Vector2(-17.0, -9.5), Vector2(11.0, 6.4), Vector2(10.4, 7.3), Vector2(11.4, 7.8)]:
		_prop(s, BARREL, p, 0.61)
	# Tanques do sudoeste, entre o Vau e o circuito sul.
	# O terreno desce ali: cada tanque assenta na própria cota.
	var south_a: float = _ground(s, Vector2(-15.0, 15.8))
	var south_b: float = _ground(s, Vector2(-10.6, 16.0))
	_kit(s, "TanqueSulA", "city/detail-tank", Vector2(-15.0, 15.8), 90.0, 4.0, south_a)
	_kit(s, "TanqueSulB", "city/detail-tank", Vector2(-10.6, 16.0), 90.0, 4.0, south_b)
	# As pontas entram nos cotovelos dos tanques (que vão até z 17,4 e 17,6).
	_pipe(s, [Vector3(-15.0, south_a + 0.5, 17.3), Vector3(-15.0, south_a + 0.5, 18.9),
		Vector3(-10.6, south_b + 0.5, 18.9), Vector3(-10.6, south_b + 0.5, 17.5)], 0.16, STEEL)
	# Perímetro: aberto onde passam as estradas.
	_fence(s, [Vector2(-1.8, -20.4), Vector2(-19.6, -20.4), Vector2(-19.6, -0.8)])
	_fence(s, [Vector2(11.4, -20.8), Vector2(28.4, -20.8), Vector2(28.4, 19.4), Vector2(8.0, 19.4)])
	for p: Vector2 in [Vector2(-1.4, -20.4), Vector2(11.0, -20.8), Vector2(7.6, 19.4)]:
		_kit(s, "Sinaleiro%d_%d" % [int(p.x), int(p.y)], "factory/warning-orange", p, 0.0, 1.8, _ground(s, p))
	_sign(s, Vector2(-0.6, -27.0), 168.0, "PÁTIO INDUSTRIAL", 5.2, 1.35)
	_bay(s, Vector2(5.0, -0.6), 90.0, 2.7)
	_service(s, "patio", "GeradorPatio", Vector2(5.0, -0.6), -90.0, Vector2(7.9, -1.9))
	_clear_ground(s, Rect2(7.0, -20.6, 21.2, 39.6))
	_clear_ground(s, Rect2(-19.2, -20.0, 15.0, 19.0))
	_clear_ground(s, Rect2(-17.4, 13.0, 9.2, 6.6))


# ---------------------------------------------------------------------------------------------
# Peças
# ---------------------------------------------------------------------------------------------

## Modelo de um kit. "y" é a cota da base acima do pátio. "collision" troca a caixa automática;
## com "at_pivot" ela fica centrada no eixo do modelo (guindaste).
func _kit(s: Site, label: String, model: String, pos: Vector2, yaw: float, size: float, y: float = 0.0,
		solid: bool = true, collision: Vector3 = Vector3.ZERO, at_pivot: bool = false) -> void:
	var node: Node3D = (load(KITS + model + ".glb") as PackedScene).instantiate()
	var box: AABB = _bounds(node)
	var basis := Basis(Vector3.UP, deg_to_rad(yaw))
	var middle := Vector3.ZERO if at_pivot else Vector3(box.get_center().x, 0.0, box.get_center().z) * size
	var placed := Transform3D(basis.scaled(Vector3.ONE * size), Vector3(pos.x, y - box.position.y * size, pos.y) - basis * middle)
	var largest: float = maxf(box.size.x, maxf(box.size.y, box.size.z)) * size
	var kit: String = model.get_slice("/", 0)
	if s.id == "PatioIndustrial" and model.begins_with("city/shipping-container"):
		kit = "carga"
	elif SERVICE_EQUIPMENT.has(label):
		kit = "servico"
	var group: String = kit + ("_menor" if largest < SMALL_PIECE else "")
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := child as MeshInstance3D
		var local: Transform3D = placed * _relative(mesh_node, node)
		for surface in mesh_node.mesh.get_surface_count():
			var source := mesh_node.mesh.surface_get_material(surface) as BaseMaterial3D
			if source != null and not s.materials.has(kit):
				s.materials[kit] = _material(s, source.albedo_texture, PALETTES.get(kit, PALETTES[s.id]))
			_append(s, group, mesh_node.mesh.surface_get_arrays(surface), local, y, Color.WHITE, 0.0, false)
	node.free()
	var extent: Vector3 = box.size * size if collision == Vector3.ZERO else collision
	var center := Vector3(pos.x, y + extent.y * 0.5, pos.y)
	var shape_points: PackedVector2Array = _outline(pos, Vector2(extent.x, extent.z), yaw)
	# Marcação pintada no chão: não colide nem entra nas conferências.
	if box.size.y * size < 0.1:
		_keep(s, _bounds_of(shape_points), 0.2)
		return
	var stacked: bool = y > _highest(s, shape_points) + 1.2
	if solid:
		if not stacked:
			_ground_fit(s, label, shape_points, y)
			# A caixa desce junto com a base de concreto: nada atravessa o pedestal.
			var low: float = _lowest(s, shape_points)
			if y - low > 0.12:
				extent.y += y - low
				center.y = low + extent.y * 0.5
		_collider(s.solid, "Col_" + label, extent, Transform3D(basis, center))
	s.footprints.append({"name": label, "points": shape_points, "solid": solid, "stacked": stacked or y > 0.3 and not solid, "prop": false})
	_keep(s, _bounds_of(shape_points), 0.7)


# Base de concreto sob a peça onde o terreno desce; avisa se ela ficar encravada demais.
func _ground_fit(s: Site, label: String, points: PackedVector2Array, y: float) -> void:
	var low: float = _lowest(s, points)
	var high: float = _highest(s, points)
	if high - y > MAX_BURIED:
		s.problems.append("%s: %.1f m encravada no terreno" % [label, high - y])
	if high - y > 0.4 or y - low > 0.4:
		s.notes.append("%s: encravada %.1f m, pedestal %.1f m" % [label, maxf(high - y, 0.0), maxf(y - low, 0.0)])
	if y - low > 0.12:
		var area: Rect2 = _bounds_of(points)
		var bottom: float = low - 0.3
		_box(s, Vector3(area.get_center().x, (y + bottom) * 0.5, area.get_center().y), Vector3(area.size.x + 0.25, y - bottom, area.size.y + 0.25), CONCRETE)


func _slab(s: Site, area: Rect2, color: Color, thickness: float, y: float = 0.0) -> void:
	var points: PackedVector2Array = _outline(area.get_center(), area.size, 0.0)
	var bottom: float = minf(_lowest(s, points) - 0.2, y - 0.2)
	var top: float = y + thickness
	_box(s, Vector3(area.get_center().x, (top + bottom) * 0.5, area.get_center().y), Vector3(area.size.x, top - bottom, area.size.y), color)
	# Laje saliente em algum lado vira obstáculo; ao nível do chão a van passa por cima sem colisão.
	if top - _lowest(s, points) > 0.35:
		_collider(s.solid, "Col_Base%d" % s.solid.get_child_count(), Vector3(area.size.x, top - bottom, area.size.y),
			Transform3D(Basis.IDENTITY, Vector3(area.get_center().x, (top + bottom) * 0.5, area.get_center().y)))
		s.footprints.append({"name": "base elevada", "points": points, "solid": true, "stacked": true, "prop": false})
	_keep(s, area, 0.3)


func _box(s: Site, center: Vector3, size: Vector3, color: Color, yaw: float = 0.0, glow: float = 0.0, group: String = "estrutura") -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_append(s, group, mesh.get_mesh_arrays(), Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), center), NAN, color, glow, true)


## Barra quadrada entre dois pontos.
func _beam(s: Site, a: Vector3, b: Vector3, thickness: float, color: Color, group: String = "estrutura") -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(thickness, a.distance_to(b), thickness)
	_append(s, group, mesh.get_mesh_arrays(), Transform3D(_towards(b - a), (a + b) * 0.5), NAN, color, 0.0, true)


func _cylinder(s: Site, a: Vector3, b: Vector3, radius: float, color: Color, sides: int = 8, group: String = "estrutura") -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)
	mesh.radial_segments = sides
	mesh.rings = 0
	_append(s, group, mesh.get_mesh_arrays(), Transform3D(_towards(b - a), (a + b) * 0.5), NAN, color, 0.0, true)


## Tubulação pelos pontos dados: juntas nos cotovelos, flanges e apoios onde fica acima do chão.
func _pipe(s: Site, points: Array, radius: float, color: Color) -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var length: float = a.distance_to(b)
		var axis: Vector3 = (b - a) / maxf(length, 0.001)
		_cylinder(s, a, b, radius, color)
		var flanges: int = maxi(int(length / 3.6), 1)
		for f in flanges:
			var at: Vector3 = a.lerp(b, (f + 0.5) / flanges)
			_cylinder(s, at - axis * 0.06, at + axis * 0.06, radius * 1.35, color.darkened(0.35))
		# Trechos horizontais longos e altos ganham cavaletes.
		if absf(axis.y) < 0.6:
			var supports: int = int(length / 3.2)
			for k in supports:
				var at: Vector3 = a.lerp(b, (k + 1.0) / (supports + 1.0))
				var floor_y: float = _ground(s, Vector2(at.x, at.z))
				var top: float = at.y - radius * 0.8
				if top - floor_y > 0.12:
					_post(s, Vector2(at.x, at.z), floor_y - 0.3, top, 0.18, STEEL)
					_box(s, Vector3(at.x, top, at.z), Vector3(0.45, 0.12, 0.45), CONCRETE)
		# Trecho baixo e comprido no chão aberto é obstáculo, em caixas curtas que acompanham o
		# terreno. Altas o bastante para as rodas não subirem: a van para no tubo em vez de enroscar.
		if length > 1.5 and absf(axis.y) < 0.6 and a.y - _ground(s, Vector2(a.x, a.z)) < 1.8:
			var pieces: int = ceili(length / 2.5)
			var heading: float = atan2(b.x - a.x, b.z - a.z)
			for k in pieces:
				var p: Vector3 = a.lerp(b, float(k) / pieces)
				var q: Vector3 = a.lerp(b, float(k + 1) / pieces)
				var floor_y: float = minf(_ground(s, Vector2(p.x, p.z)), _ground(s, Vector2(q.x, q.z)))
				var top: float = maxf(maxf(p.y, q.y) + radius + 0.2, floor_y + 1.6)
				var run: float = Vector2(q.x - p.x, q.z - p.z).length()
				_collider(s.thin, "Col_Tubo%d" % s.thin.get_child_count(), Vector3(radius * 2.0, top - floor_y + 0.1, run + 0.1),
					Transform3D(Basis(Vector3.UP, heading), Vector3((p.x + q.x) * 0.5, (top + floor_y - 0.1) * 0.5, (p.z + q.z) * 0.5)))
			var line := PackedVector2Array()
			for k in 9:
				var at: Vector3 = a.lerp(b, k / 8.0)
				line.append(Vector2(at.x, at.z))
				_keep(s, Rect2(Vector2(at.x, at.z), Vector2.ZERO), 1.0)
			s.footprints.append({"name": "tubulacao", "points": line, "solid": true, "stacked": true, "prop": false})
	for i in range(1, points.size() - 1):
		var joint := SphereMesh.new()
		joint.radius = radius * 1.12
		joint.height = radius * 2.24
		joint.radial_segments = 8
		joint.rings = 4
		_append(s, "estrutura", joint.get_mesh_arrays(), Transform3D(Basis.IDENTITY, points[i]), NAN, color.darkened(0.15), 0.0, true)


## Tubos de reposição empilhados sobre calços (3 + 2).
func _pipe_stack(s: Site, pos: Vector2, yaw: float, length: float, radius: float, color: Color) -> void:
	var along: Vector3 = Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0.0, 0.0, 1.0)
	var across: Vector3 = Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(1.0, 0.0, 0.0)
	var base: float = _ground(s, pos) + radius + 0.15
	for row: Array in [[-2.1, 0.0], [0.0, 0.0], [2.1, 0.0], [-1.05, 1.8], [1.05, 1.8]]:
		var center: Vector3 = Vector3(pos.x, base + row[1] * radius, pos.y) + across * float(row[0]) * radius
		_cylinder(s, center - along * length * 0.5, center + along * length * 0.5, radius, color)
		for end: float in [-0.5, 0.5]:
			_cylinder(s, center + along * (length * end - 0.05), center + along * (length * end + 0.05), radius * 1.18, color.darkened(0.3))
	for offset: float in [-0.35, 0.35]:
		var at: Vector3 = Vector3(pos.x, base - radius - 0.07, pos.y) + along * length * offset
		_box(s, at, Vector3(radius * 7.0, 0.16, 0.25), RUST.darkened(0.3), yaw)
	var size := Vector3(radius * 6.6, radius * 3.9, length)
	_collider(s.solid, "Col_Tubos%d" % s.solid.get_child_count(), size, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(pos.x, base - radius + size.y * 0.5, pos.y)))
	var points: PackedVector2Array = _outline(pos, Vector2(size.x, size.z), yaw)
	s.footprints.append({"name": "pilha de tubos", "points": points, "solid": true, "stacked": false, "prop": false})
	_keep(s, _bounds_of(points), 0.6)


## Cerca de mourões e três réguas, acompanhando o terreno. A colisão não empurra a câmera.
func _fence(s: Site, line: Array, height: float = 1.8) -> void:
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var pieces: int = maxi(ceili(a.distance_to(b) / 2.6), 1)
		var points := PackedVector2Array()
		for k in pieces + 1:
			var p: Vector2 = a.lerp(b, float(k) / pieces)
			var y: float = _ground(s, p)
			_box(s, Vector3(p.x, y + height * 0.5 - 0.1, p.y), Vector3(0.14, height + 0.2, 0.14), POST, 0.0, 0.0, "estrutura_menor")
			if k < pieces:
				var q: Vector2 = a.lerp(b, float(k + 1) / pieces)
				var qy: float = _ground(s, q)
				for level: float in [0.35, 0.58, 0.96]:
					_beam(s, Vector3(p.x, y + height * level, p.y), Vector3(q.x, qy + height * level, q.y), 0.07, GALVANIZED, "estrutura_menor")
				var mid: Vector2 = (p + q) * 0.5
				var bottom: float = minf(y, qy) - 0.1
				var top: float = maxf(y, qy) + height
				_collider(s.thin, "Col_Cerca%d" % s.thin.get_child_count(), Vector3(0.18, top - bottom, p.distance_to(q) + 0.14),
					Transform3D(Basis(Vector3.UP, atan2(q.x - p.x, q.y - p.y)), Vector3(mid.x, (top + bottom) * 0.5, mid.y)))
				for step in 4:
					var at: Vector2 = p.lerp(q, step / 4.0)
					points.append(at)
					_keep(s, Rect2(at, Vector2.ZERO), 0.7)
		points.append(b)
		s.footprints.append({"name": "cerca", "points": points, "solid": true, "stacked": true, "prop": false})


## Poste fino com colisão própria, para a van não atravessá-lo.
func _post(s: Site, pos: Vector2, bottom: float, top: float, thickness: float, color: Color) -> void:
	var center := Vector3(pos.x, (top + bottom) * 0.5, pos.y)
	_box(s, center, Vector3(thickness, top - bottom, thickness), color)
	_collider(s.thin, "Col_Poste%d" % s.thin.get_child_count(), Vector3(thickness + 0.06, top - bottom, thickness + 0.06),
		Transform3D(Basis.IDENTITY, center))


## Guarda-corpo da passarela.
func _rail(s: Site, line: Array, y: float) -> void:
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var pieces: int = maxi(ceili(a.distance_to(b) / 1.8), 1)
		for k in pieces + 1:
			var p: Vector2 = a.lerp(b, float(k) / pieces)
			_box(s, Vector3(p.x, y + 0.5, p.y), Vector3(0.09, 1.0, 0.09), YELLOW)
		_beam(s, Vector3(a.x, y + 1.0, a.y), Vector3(b.x, y + 1.0, b.y), 0.08, YELLOW)
		# Alto o bastante para as rodas não subirem na passarela.
		var mid: Vector2 = (a + b) * 0.5
		_collider(s.thin, "Col_Guarda%d" % s.thin.get_child_count(), Vector3(0.16, 2.2, a.distance_to(b) + 0.1),
			Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.y - a.y)), Vector3(mid.x, y + 0.5, mid.y)))


## Passarela de concreto sobre estacas, com colisão no tabuleiro.
func _deck(s: Site, area: Rect2, top: float, bottom: float) -> void:
	_box(s, Vector3(area.get_center().x, top - 0.15, area.get_center().y), Vector3(area.size.x, 0.3, area.size.y), CONCRETE)
	for x: float in [area.position.x + 0.3, area.get_center().x, area.end.x - 0.3]:
		for z: float in [area.position.y + 0.3, area.end.y - 0.3]:
			_cylinder(s, Vector3(x, bottom, z), Vector3(x, top - 0.2, z), 0.18, STEEL)
	var low: float = maxf(bottom, _lowest(s, _outline(area.get_center(), area.size, 0.0)) - 0.2)
	_collider(s.solid, "Col_Passarela", Vector3(area.size.x, top - low, area.size.y), Transform3D(Basis.IDENTITY, Vector3(area.get_center().x, (top + low) * 0.5, area.get_center().y)))
	s.footprints.append({"name": "passarela", "points": _outline(area.get_center(), area.size, 0.0), "solid": true, "stacked": true, "prop": false})
	_keep(s, area, 0.8)


## Torre treliçada com faixas, antenas setoriais, parabólicas, escada e balizamento. Há uma segunda
## malha, de barras grossas, para longe: barras finas cintilariam a centenas de metros.
func _tower(s: Site, pos: Vector2, height: float, base_half: float, top_half: float) -> void:
	var base: float = _ground(s, pos)
	var levels := 9
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var at := func(corner: int, t: float) -> Vector3:
		var half: float = lerpf(base_half, top_half, t)
		var c: Vector2 = corners[corner]
		return Vector3(pos.x + c.x * half, base + height * t, pos.y + c.y * half)
	# Faixas alternadas, sete ao todo.
	var paint := func(t: float) -> Color:
		return TOWER_RED if int(t * 6.999) % 2 == 0 else TOWER_WHITE
	for level in levels:
		var t0: float = float(level) / levels
		var t1: float = float(level + 1) / levels
		var tint: Color = paint.call((t0 + t1) * 0.5)
		for c in 4:
			var next: int = (c + 1) % 4
			_beam(s, at.call(c, t0), at.call(c, t1), 0.24, tint, "torre")
			_beam(s, at.call(c, t0), at.call(next, t1), 0.08, tint, "torre")
			_beam(s, at.call(next, t0), at.call(c, t1), 0.08, tint, "torre")
			_beam(s, at.call(c, t1), at.call(next, t1), 0.11, tint, "torre")
	for segment in 7:
		var t0: float = segment / 7.0
		var t1: float = (segment + 1) / 7.0
		var tint: Color = paint.call((t0 + t1) * 0.5)
		for c in 4:
			var next: int = (c + 1) % 4
			_beam(s, at.call(c, t0), at.call(c, t1), 0.46, tint, "torre_longe")
			_beam(s, at.call(c, t1), at.call(next, t1), 0.26, tint, "torre_longe")
			_beam(s, at.call(c, t0), at.call(next, t1), 0.18, tint, "torre_longe")
	# Topo: mastro, plataforma, antenas e luz, nas duas versões.
	for group: String in ["torre", "torre_longe"]:
		var head: float = base + height
		_cylinder(s, Vector3(pos.x, head, pos.y), Vector3(pos.x, head + 3.4, pos.y), 0.12 if group == "torre" else 0.24, GALVANIZED, 6, group)
		_box(s, Vector3(pos.x, head - 0.1, pos.y), Vector3(top_half * 3.4, 0.18, top_half * 3.4), STEEL, 0.0, 0.0, group)
		for k in 3:
			var angle: float = TAU * k / 3.0 + 0.5
			var out := Vector3(sin(angle), 0.0, cos(angle))
			var panel: Vector3 = Vector3(pos.x, head - 1.7, pos.y) + out * (top_half + 1.0)
			_beam(s, Vector3(pos.x, head - 1.1, pos.y), panel + Vector3.UP * 0.6, 0.1, STEEL, group)
			_box(s, panel, Vector3(0.55, 2.5, 0.2), TOWER_WHITE, rad_to_deg(angle), 0.0, group)
		for dish: Array in [[0.56, 25.0, 1.15], [0.70, -80.0, 0.8], [0.42, 150.0, 0.65]]:
			var out: Vector3 = Basis(Vector3.UP, deg_to_rad(dish[1])) * Vector3(0.0, 0.0, 1.0)
			var half: float = lerpf(base_half, top_half, dish[0])
			var center: Vector3 = Vector3(pos.x, base + height * float(dish[0]), pos.y) + out * (half + 0.45)
			_cylinder(s, center - out * 0.16, center + out * 0.16, dish[2], TOWER_WHITE, 14, group)
			_cylinder(s, center + out * 0.16, center + out * 0.42, float(dish[2]) * 0.2, STEEL, 8, group)
			_beam(s, center - out * (half * 0.7 + 0.45), center, 0.12, STEEL, group)
		var beacon: float = 0.22 if group == "torre" else 0.45
		_box(s, Vector3(pos.x, head + 3.5, pos.y), Vector3.ONE * beacon * 2.0, Color(0.95, 0.12, 0.06), 45.0, 1.6, group)
	# Escada na face sul.
	for rung in int(height / 0.55):
		var t: float = rung * 0.55 / height
		var z: float = pos.y + lerpf(base_half, top_half, t) + 0.06
		_box(s, Vector3(pos.x, base + height * t + 0.3, z), Vector3(0.5, 0.05, 0.05), GALVANIZED, 0.0, 0.0, "torre")
	for x: float in [-0.27, 0.27]:
		_beam(s, Vector3(pos.x + x, base, pos.y + base_half + 0.06), Vector3(pos.x + x, base + height, pos.y + top_half + 0.06), 0.07, GALVANIZED, "torre")
	for c in 4:
		var foot: Vector3 = at.call(c, 0.0)
		_box(s, foot + Vector3.UP * 0.05, Vector3(1.05, 0.7, 1.05), CONCRETE)
	var size := Vector3(base_half * 2.0 + 0.7, 5.0, base_half * 2.0 + 0.7)
	_collider(s.solid, "Col_Torre", size, Transform3D(Basis.IDENTITY, Vector3(pos.x, base + 2.5, pos.y)))
	var points: PackedVector2Array = _outline(pos, Vector2(size.x, size.z), 0.0)
	s.footprints.append({"name": "torre", "points": points, "solid": true, "stacked": false, "prop": false})
	_keep(s, _bounds_of(points), 0.8)


## Silo: funil do kit Factory sobre quatro pernas contraventadas.
func _silo(s: Site, pos: Vector2, legs: float) -> void:
	var base: float = _ground(s, pos)
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var foot := Vector3(pos.x + c.x * 1.55, base - 0.2, pos.y + c.y * 1.55)
		_beam(s, foot, foot + Vector3.UP * (legs + 2.2), 0.26, STEEL)
		_box(s, foot + Vector3.UP * 0.25, Vector3(0.7, 0.45, 0.7), CONCRETE)
	for z: float in [-1.55, 1.55]:
		_beam(s, Vector3(pos.x - 1.55, base + 0.4, pos.y + z), Vector3(pos.x + 1.55, base + legs, pos.y + z), 0.12, STEEL)
		_beam(s, Vector3(pos.x - 1.55, base + legs, pos.y + z), Vector3(pos.x + 1.55, base + legs, pos.y + z), 0.16, YELLOW)
	_kit(s, "Silo", "factory/hopper-high-round", pos, 0.0, 3.2, base + legs, false)
	var size := Vector3(3.6, legs + 4.8, 3.6)
	var points: PackedVector2Array = _outline(pos, Vector2(size.x, size.z), 0.0)
	var low: float = _lowest(s, points) - 0.1
	size.y += base - low
	_collider(s.solid, "Col_Silo", size, Transform3D(Basis.IDENTITY, Vector3(pos.x, low + size.y * 0.5, pos.y)))
	s.footprints.append({"name": "silo (pernas)", "points": points, "solid": true, "stacked": true, "prop": false})
	_keep(s, _bounds_of(points), 0.8)


## Correia transportadora inclinada, do chão ao topo do silo.
func _conveyor(s: Site, from: Vector3, to: Vector3) -> void:
	var side := Vector3(0.0, 0.0, 0.55)
	_beam(s, from, to, 0.3, STEEL.darkened(0.2))
	for edge: float in [-1.0, 1.0]:
		_beam(s, from + side * edge + Vector3.UP * 0.12, to + side * edge + Vector3.UP * 0.12, 0.22, YELLOW)
	var steps := 12
	for i in steps + 1:
		var at: Vector3 = from.lerp(to, float(i) / steps)
		_box(s, at + Vector3.UP * 0.08, Vector3(0.18, 0.12, 1.1), GALVANIZED)
		if i % 4 == 2:
			var floor_y: float = _ground(s, Vector2(at.x, at.z))
			_post(s, Vector2(at.x, at.z), floor_y - 0.2, at.y, 0.2, STEEL)
	_box(s, from + Vector3(-0.4, 0.1, 0.0), Vector3(1.4, 0.9, 1.5), RUST)
	# Só o trecho baixo alcança a van.
	var low: Vector3 = from.lerp(to, 0.42)
	_collider(s.solid, "Col_Correia", Vector3(low.x - from.x + 1.4, 2.6, 1.5), Transform3D(Basis.IDENTITY, Vector3((from.x + low.x) * 0.5 - 0.5, 1.2, from.z)))
	var points: PackedVector2Array = _outline(Vector2((from.x + low.x) * 0.5 - 0.5, from.z), Vector2(low.x - from.x + 1.4, 1.5), 0.0)
	s.footprints.append({"name": "correia", "points": points, "solid": true, "stacked": true, "prop": false})
	_keep(s, _bounds_of(points), 0.8)


## Painéis solares: duas fileiras de dois, inclinados para o sul, sobre cavaletes.
func _solar(s: Site, pos: Vector2) -> void:
	var base: float = _ground(s, pos)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(32.0))
	for x: float in [-1.35, 1.35]:
		for z: float in [-1.0, 1.0]:
			var center := Vector3(pos.x + x, base + 0.95, pos.y + z)
			var parts := [
				[Vector3.ZERO, Vector3(2.5, 0.1, 1.5), GALVANIZED],
				[Vector3(0.0, 0.06, 0.0), Vector3(2.34, 0.04, 1.34), SOLAR],
			]
			for line: float in [-0.6, 0.0, 0.6]:
				parts.append([Vector3(line, 0.09, 0.0), Vector3(0.04, 0.02, 1.34), GALVANIZED.darkened(0.2)])
			parts.append([Vector3(0.0, 0.09, 0.0), Vector3(2.34, 0.02, 0.04), GALVANIZED.darkened(0.2)])
			for part: Array in parts:
				var mesh := BoxMesh.new()
				mesh.size = part[1]
				_append(s, "estrutura_menor", mesh.get_mesh_arrays(), Transform3D(tilt, center + tilt * (part[0] as Vector3)), NAN, part[2], 0.0, true)
			for side: float in [-0.9, 0.9]:
				_box(s, Vector3(center.x + side, base + 0.4, center.z - 0.25), Vector3(0.1, 1.1, 0.1), STEEL, 0.0, 0.0, "estrutura_menor")
	var size := Vector3(5.3, 1.5, 3.4)
	_collider(s.solid, "Col_Paineis%d" % s.solid.get_child_count(), size, Transform3D(Basis.IDENTITY, Vector3(pos.x, base + size.y * 0.5, pos.y)))
	var points: PackedVector2Array = _outline(pos, Vector2(size.x, size.z), 0.0)
	s.footprints.append({"name": "painéis solares", "points": points, "solid": true, "stacked": false, "prop": false})
	_keep(s, _bounds_of(points), 0.6)


## Placa pintada em dois postes, com o texto dos dois lados. Giro 0 olha para o sul.
func _sign(s: Site, pos: Vector2, yaw: float, text: String, width: float, height: float) -> void:
	var basis := Basis(Vector3.UP, deg_to_rad(yaw))
	var right: Vector3 = basis * Vector3.RIGHT
	var front: Vector3 = basis * Vector3(0.0, 0.0, 1.0)
	var ground: float = _ground(s, pos)
	var center := Vector3(pos.x, ground + height, pos.y)
	var plate_height := 0.9
	for edge: float in [-1.0, 1.0]:
		# Postes fora das bordas: não cobrem o texto de nenhum lado.
		var post: Vector3 = Vector3(pos.x, ground, pos.y) + right * edge * (width * 0.5 + 0.06)
		_box(s, post + Vector3.UP * (height * 0.5 - 0.15), Vector3(0.16, height + 0.5, 0.16), STEEL, yaw)
		_collider(s.thin, "Col_Placa%d" % s.thin.get_child_count(), Vector3(0.2, height, 0.2), Transform3D(Basis.IDENTITY, post + Vector3.UP * height * 0.5))
	_box(s, center, Vector3(width, plate_height, 0.1), PALETTES[s.id].board, yaw)
	_box(s, center - Vector3.UP * (plate_height * 0.5 + 0.06), Vector3(width, 0.12, 0.12), YELLOW, yaw)
	for face: float in [0.0, PI]:
		var label := Label3D.new()
		label.name = "Letreiro%d" % s.root.get_child_count()
		label.text = text
		label.font = _font
		label.font_size = 96
		label.outline_size = 0
		label.double_sided = false
		label.modulate = PANEL_CREAM
		var natural: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
		label.pixel_size = minf(0.0078, (width - 0.4) / natural)
		label.visibility_range_end = 160.0
		var turned: Basis = basis * Basis(Vector3.UP, face)
		label.transform = Transform3D(turned, center + turned * Vector3(0.0, 0.0, 0.065))
		s.root.add_child(label)
		label.owner = s.root
	var points := PackedVector2Array()
	for k in 7:
		var at: Vector3 = center + right * width * (k / 6.0 - 0.5)
		points.append(Vector2(at.x, at.z))
		_keep(s, Rect2(Vector2(at.x, at.z), Vector2.ZERO), 0.8)
	s.footprints.append({"name": "placa " + text, "points": points, "solid": true, "stacked": true, "prop": false})


## Vaga pintada no chão onde a van para para o serviço.
func _bay(s: Site, pos: Vector2, yaw: float, size: float) -> void:
	_kit(s, "VagaServico", "factory/indicator-special-area", pos, yaw, size, 0.05, false)


## Ponto de parada do futuro serviço. O poste de luz âmbar em "beacon" aparece por cima da van.
func _service(s: Site, id: String, equipment: String, pos: Vector2, yaw: float, beacon: Vector2) -> void:
	var base: float = _ground(s, beacon)
	_post(s, beacon, base - 0.1, base + 3.7, 0.14, YELLOW)
	_box(s, Vector3(beacon.x, base + 3.9, beacon.y), Vector3(0.42, 0.42, 0.42), Color(1.0, 0.66, 0.1), 45.0, 1.1)
	_marker(s, "PontoServico", pos, yaw, {"servico": id, "equipamento": equipment})
	s.root.get_node("PontoServico").add_to_group(&"serra_service_point", true)
	s.services.append(pos)


func _marker(s: Site, label: String, pos: Vector2, yaw: float, meta: Dictionary) -> void:
	var marker := Marker3D.new()
	marker.name = label
	marker.position = Vector3(pos.x, _ground(s, pos), pos.y)
	marker.rotation.y = deg_to_rad(yaw)
	for key: String in meta:
		marker.set_meta(key, meta[key])
	s.root.add_child(marker)
	marker.owner = s.root


## Objeto solto do projeto (barril ou cone), dormindo até a van encostar.
func _prop(s: Site, path: String, pos: Vector2, half_height: float) -> void:
	var prop := (load(path) as PackedScene).instantiate() as RigidBody3D
	prop.name = "%s%d" % ["Barril" if path == BARREL else "Cone", s.root.get_child_count()]
	prop.position = Vector3(pos.x, _ground(s, pos) + half_height, pos.y)
	prop.sleeping = true
	s.root.add_child(prop)
	prop.owner = s.root
	s.footprints.append({"name": String(prop.name), "points": _outline(pos, Vector2(0.84, 0.84), 0.0), "solid": false, "stacked": false, "prop": true})
	_keep(s, Rect2(pos, Vector2.ZERO), 0.7)


# Área onde a vegetação criada em execução não nasce.
func _clear_ground(s: Site, area: Rect2) -> void:
	_keep(s, area, 0.0)


func _keep(s: Site, area: Rect2, margin: float) -> void:
	s.keep_out.append(area.grow(margin))


# ---------------------------------------------------------------------------------------------
# Montagem, conferências e gravação
# ---------------------------------------------------------------------------------------------

func _begin(id: String, label: String) -> Site:
	var s := Site.new()
	s.id = id
	s.pad = (_world.get_node("Sites/" + id) as Node3D).position
	s.root = Node3D.new()
	s.root.name = label
	s.visual = Node3D.new()
	s.visual.name = "Visual"
	s.root.add_child(s.visual)
	s.visual.owner = s.root
	s.solid = StaticBody3D.new()
	s.solid.name = "Colisoes"
	s.thin = StaticBody3D.new()
	s.thin.name = "Cercas"
	# Cercas, postes e tubos baixos não empurram a câmera.
	s.thin.add_to_group(&"camera_ignore", true)
	for body: StaticBody3D in [s.solid, s.thin]:
		s.root.add_child(body)
		body.owner = s.root
	s.materials["estrutura"] = _material(s, null)
	return s


func _finish(s: Site, file: String) -> bool:
	_verify(s)
	var triangles := 0
	var names: Array = s.buffers.keys()
	names.sort()
	for group: String in names:
		var buffer: Buffer = s.buffers[group]
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = buffer.vertices
		arrays[Mesh.ARRAY_NORMAL] = buffer.normals
		arrays[Mesh.ARRAY_TEX_UV] = buffer.uvs
		arrays[Mesh.ARRAY_TEX_UV2] = buffer.uv2s
		arrays[Mesh.ARRAY_COLOR] = buffer.colors
		arrays[Mesh.ARRAY_INDEX] = buffer.indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var path: String = MESHES + file + "_" + group + ".res"
		var error: Error = ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		# A cena referencia o arquivo em vez de embutir a malha.
		mesh.take_over_path(path)
		if error != OK:
			s.problems.append("malha %s: %s" % [path, error_string(error)])
		var visual := MeshInstance3D.new()
		visual.name = group.to_pascal_case()
		visual.mesh = mesh
		var kind: String = group.get_slice("_", 0)
		visual.material_override = s.materials["estrutura" if kind == "torre" else kind]
		if group.ends_with("_menor"):
			visual.visibility_range_end = SMALL_RANGE
			visual.visibility_range_end_margin = 15.0
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif group == "torre":
			visual.visibility_range_end = 170.0
		elif group == "torre_longe":
			visual.visibility_range_begin = 170.0
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			visual.visibility_range_end = 700.0
		s.visual.add_child(visual)
		visual.owner = s.root
		triangles += buffer.indices.size() / 3
	s.root.set_meta("keep_out", s.keep_out)
	for body: StaticBody3D in [s.solid, s.thin]:
		for shape: Node in body.get_children():
			shape.owner = s.root
	var shapes: int = s.solid.get_child_count() + s.thin.get_child_count()
	var packed := PackedScene.new()
	var error: Error = packed.pack(s.root)
	if error == OK:
		error = ResourceSaver.save(packed, SCENES + file + ".tscn")
	print("%s: %s | %d malhas, %d triângulos, %d formas de colisão, %d props" % [
		s.id, error_string(error), names.size(), triangles, shapes,
		s.footprints.filter(func(f: Dictionary) -> bool: return f.prop).size()])
	for note in s.notes:
		print("  relevo: ", note)
	for problem in s.problems:
		print("  PROBLEMA: ", problem)
	var ok: bool = error == OK and s.problems.is_empty()
	s.root.free()
	return ok


func _verify(s: Site) -> void:
	var road: Array = []
	for item: Array in _roads:
		var local := Vector2(item[0].x - s.pad.x, item[0].z - s.pad.z)
		if local.length() < 90.0:
			road.append([local, item[1]])
	for f: Dictionary in s.footprints:
		var need: float = PROP_MARGIN if f.prop else ROAD_MARGIN
		var nearest := INF
		for p: Vector2 in f.points:
			for q: Array in road:
				nearest = minf(nearest, p.distance_to(q[0]) - q[1])
		if nearest < need:
			s.problems.append("%s: %.1f m da borda da estrada (mínimo %.1f)" % [f.name, nearest, need])
	# Peças sólidas do kit não se atravessam.
	var pieces: Array = s.footprints.filter(func(f: Dictionary) -> bool: return f.solid and not f.stacked)
	for i in pieces.size():
		for j in range(i + 1, pieces.size()):
			if _bounds_of(pieces[i].points).grow(-0.05).intersects(_bounds_of(pieces[j].points).grow(-0.05)):
				s.problems.append("sobreposição: %s x %s" % [pieces[i].name, pieces[j].name])
	# Árvores e rochas do mundo dentro de uma peça.
	for cell: Node in _world.get_node("Forest").get_children():
		for child: Node in cell.get_children():
			var multi := child as MultiMeshInstance3D
			var model: String = String(child.name)
			if multi == null or not (model.begins_with("Pine") or model.begins_with("CommonTree") or model.begins_with("Rock")):
				continue
			var origin: Vector3 = (cell as Node3D).position + multi.position
			for i in multi.multimesh.instance_count:
				var p: Vector3 = origin + multi.multimesh.get_instance_transform(i).origin - s.pad
				for f: Dictionary in s.footprints:
					if _bounds_of(f.points).grow(0.5).has_point(Vector2(p.x, p.z)):
						s.problems.append("%s do mundo em (%.1f, %.1f) dentro de %s" % [model, p.x, p.z, f.name])
						break
	# Ponto de serviço livre e com chegada reta desde a estrada.
	for spot: Vector2 in s.services:
		var entry := Vector2.INF
		for q: Array in road:
			if entry == Vector2.INF or spot.distance_to(q[0]) < spot.distance_to(entry):
				entry = q[0]
		for f: Dictionary in s.footprints:
			if f.name == "VagaServico":
				continue
			for p: Vector2 in f.points:
				if p.distance_to(spot) < 1.9:
					s.problems.append("ponto de serviço: %s a %.1f m" % [f.name, p.distance_to(spot)])
					break
				if Geometry2D.get_closest_point_to_segment(p, entry, spot).distance_to(p) < 1.6:
					s.problems.append("acesso ao serviço obstruído por %s" % f.name)
					break


func _material(s: Site, texture: Texture2D, palette: Dictionary = {}) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = _shader
	material.set_shader_parameter("use_texture", texture != null)
	if texture != null:
		material.set_shader_parameter("tex", texture)
		material.set_shader_parameter("plaster", palette.plaster)
		material.set_shader_parameter("roof", palette.roof)
	return material


# Junta uma superfície à malha do grupo. Sem "base" (NAN), a poeira é medida a partir do terreno.
func _append(s: Site, group: String, arrays: Array, xform: Transform3D, base: float, color: Color, glow: float, procedural: bool) -> void:
	if not s.buffers.has(group):
		s.buffers[group] = Buffer.new()
	var buffer: Buffer = s.buffers[group]
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: Variant = arrays[Mesh.ARRAY_TEX_UV]
	var first: int = buffer.vertices.size()
	var turn: Basis = xform.basis.inverse().transposed()
	for i in vertices.size():
		var p: Vector3 = xform * vertices[i]
		var above: float = p.y - (_ground(s, Vector2(p.x, p.z)) if is_nan(base) else base)
		buffer.vertices.append(p)
		buffer.normals.append((turn * normals[i]).normalized())
		buffer.uvs.append(Vector2.ZERO if procedural or uvs == null else uvs[i])
		buffer.uv2s.append(Vector2(above, glow))
		buffer.colors.append(color)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# Peça espelhada no kit (o city/detail-tank tem escala X -1): fundida, o sentido dos triângulos
	# precisa ser invertido, senão o jogo desenha as faces de dentro.
	var mirrored: bool = xform.basis.determinant() < 0.0
	for i in range(0, indices.size(), 3):
		for corner: int in ([0, 2, 1] if mirrored else [0, 1, 2]):
			buffer.indices.append(first + indices[i + corner])


func _collider(body: StaticBody3D, label: String, size: Vector3, xform: Transform3D) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.name = label.validate_node_name()
	collider.shape = shape
	collider.transform = xform
	body.add_child(collider)


func _towards(direction: Vector3) -> Basis:
	var axis: Vector3 = direction.normalized()
	if axis.dot(Vector3.UP) < -0.999:
		return Basis(Vector3.RIGHT, PI)
	return Basis(Quaternion(Vector3.UP, axis))


func _relative(node: Node3D, ancestor: Node) -> Transform3D:
	var local := Transform3D.IDENTITY
	var walk: Node = node
	while walk != ancestor:
		local = (walk as Node3D).transform * local
		walk = walk.get_parent()
	return local


func _bounds(model: Node3D) -> AABB:
	var total := AABB()
	var first := true
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		var box: AABB = _relative(mesh_node, model) * mesh_node.get_aabb()
		total = box if first else total.merge(box)
		first = false
	return total


# Pontos do contorno e do miolo de um retângulo girado.
func _outline(center: Vector2, size: Vector2, yaw: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var basis := Basis(Vector3.UP, deg_to_rad(yaw))
	for ix in 7:
		for iz in 7:
			var q: Vector3 = basis * Vector3(size.x * (ix / 6.0 - 0.5), 0.0, size.y * (iz / 6.0 - 0.5))
			points.append(center + Vector2(q.x, q.z))
	return points


func _bounds_of(points: PackedVector2Array) -> Rect2:
	var area := Rect2(points[0], Vector2.ZERO)
	for p in points:
		area = area.expand(p)
	return area


func _lowest(s: Site, points: PackedVector2Array) -> float:
	var low := INF
	for p in points:
		low = minf(low, _ground(s, p))
	return low


func _highest(s: Site, points: PackedVector2Array) -> float:
	var high := -INF
	for p in points:
		high = maxf(high, _ground(s, p))
	return high


func _load_ground() -> void:
	_heights.resize(501 * 501)
	for sz in 5:
		for sx in 5:
			var mesh: Mesh = (_world.get_node("Sector_%d_%d/Ground" % [sx, sz]) as MeshInstance3D).mesh
			var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for z in 101:
				for x in 101:
					_heights[(sz * 100 + z) * 501 + sx * 100 + x] = v[z * 101 + x].y
	for path: Node in _world.get_node("Routes").get_children():
		for p: Vector3 in (path as Path3D).curve.get_baked_points():
			_roads.append([p, HALF_WIDTH[String(path.name)]])


# Cota do terreno num ponto local, relativa ao pátio (mesma interpolação por triângulo do gerador).
func _ground(s: Site, p: Vector2) -> float:
	var g := Vector2((s.pad.x + p.x + 500.0) / 2.0, (s.pad.z + p.y + 500.0) / 2.0).clampf(0.0, 499.999)
	var c := Vector2i(g.floor())
	var uv: Vector2 = g - Vector2(c)
	var k: int = c.y * 501 + c.x
	var h: float
	if uv.x + uv.y <= 1.0:
		h = _heights[k] + uv.x * (_heights[k + 1] - _heights[k]) + uv.y * (_heights[k + 501] - _heights[k])
	else:
		h = _heights[k + 502] + (1.0 - uv.x) * (_heights[k + 501] - _heights[k + 502]) + (1.0 - uv.y) * (_heights[k + 1] - _heights[k + 502])
	return h - s.pad.y
