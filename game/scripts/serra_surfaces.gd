extends RefCounted
## Tipo de piso seco sob um ponto da Serra (WP-04A): terra batida, pasto ou rocha, pela mesma conta
## que pinta o terreno (shader serra_terrain), para a van sentir o que o jogador vê. A lama da margem
## e do vau sai de mud_at() (WP-11A); a água continua vindo da zona do lago.

const Surface = preload("res://scripts/van_controller.gd").Surface
const Drift = preload("res://scripts/serra_drift.gd")
const Swamp = preload("res://scripts/serra_swamp.gd")

# Mesmas constantes do shader; se o gerador mudar as fórmulas, atualizar aqui também.
const LAKE := Vector2(130.0, 8.0)
const RADII := Vector2(94.0, 152.0)
const MUD_CENTER := Vector2(211.0, 99.0)
const MUD_HALF := Vector2(8.5, 4.5)
const WATER: float = 35.0
# Peso de lama a partir do qual o piso é lama: o meio da transição do shader (smoothstep 0,30 a 0,62).
const MUD_EDGE: float = 0.46
# Pesos a partir dos quais o vértice conta como estrada e a inclinação (1 - normal.y) como rocha.
const DIRT_WEIGHT: float = 0.45
const ROCK_SLOPE: float = 0.24
const ROCK_HEIGHT: float = 165.0
# Acima disto a van está sobre uma estrutura, não sobre o terreno.
const ABOVE_GROUND: float = 2.5

# Por setor: [vértices, normais, cores] da malha pronta (grade de 2 m, 101 x 101).
var _sectors: Array = []
## Cenário do pântano (WP-12A), dono do piso a oeste de x = -500.
var swamp: Node3D


func _init(world: Node3D) -> void:
	for z in 5:
		for x in 5:
			var ground := world.get_node("Sector_%d_%d/Ground" % [x, z]) as MeshInstance3D
			var arrays: Array = ground.mesh.surface_get_arrays(0)
			_sectors.append([arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL], arrays[Mesh.ARRAY_COLOR]])


## Consulta o vértice mais próximo: custo fixo, sem física nem busca na árvore.
func surface_at(point: Vector3) -> int:
	if point.x < -500.0 and swamp != null:
		return swamp.surface_at(point)
	# A passagem para o pântano é terra batida (o shader do terreno a pinta).
	if Swamp.approach_distance(Vector2(point.x, point.z)) < 3.4:
		return Surface.DIRT
	var gx: int = clampi(roundi((point.x + 500.0) / 2.0), 0, 500)
	var gz: int = clampi(roundi((point.z + 500.0) / 2.0), 0, 500)
	var sx: int = mini(floori(gx / 100.0), 4)
	var sz: int = mini(floori(gz / 100.0), 4)
	var sector: Array = _sectors[sz * 5 + sx]
	var k: int = (gz - sz * 100) * 101 + (gx - sx * 100)
	var height: float = sector[0][k].y
	if point.y - height > ABOVE_GROUND:
		return Surface.DIRT
	# O asfalto do complexo de drift (WP-11B) sai da mesma máscara que o desenha, no ponto exato.
	if Drift.sdf(Vector2(point.x, point.z)) < 0.0:
		return Surface.ASPHALT
	if 1.0 - sector[1][k].y >= ROCK_SLOPE:
		return Surface.ROCK
	var flat := Vector2(gx * 2.0 - 500.0, gz * 2.0 - 500.0)
	if _dirt_weight(flat, height, sector[2][k]) >= DIRT_WEIGHT:
		return Surface.DIRT
	return Surface.ROCK if height > ROCK_HEIGHT else Surface.GRASS


# Quanto da cor do vértice é terra batida, desfazendo a lama e a cor natural do gerador.
func _dirt_weight(p: Vector2, height: float, color: Color) -> float:
	var patch: float = 0.5 + 0.5 * sin(p.x / 48.0 + p.y / 72.0) * cos(p.y / 58.0)
	var bank: Vector2 = (p - MUD_CENTER).abs() - MUD_HALF
	var mud: float = 1.0 - smoothstep(-1.5, 2.0, maxf(bank.x, bank.y))
	if mud > 0.9:
		return 0.0
	var natural := Vector3(0.28, 0.365, 0.20).lerp(Vector3(0.49, 0.49, 0.28), patch)
	natural = natural.lerp(Vector3(0.235, 0.31, 0.21), _forest(p) * 0.78)
	natural = natural.lerp(Vector3(0.49, 0.48, 0.42), smoothstep(87.0, 144.0, height) * (0.5 + 0.5 * patch))
	var uv: Vector2 = (p - LAKE) / RADII
	var radius: float = maxf(uv.length(), maxf(uv.dot(Vector2(-0.82, -0.57)) / 0.77, uv.dot(Vector2(0.82, -0.58)) / 0.85))
	natural = natural.lerp(Vector3(0.42, 0.36, 0.255), 1.0 - smoothstep(1.0, 1.13, radius))
	var painted := (Vector3(color.r, color.g, color.b) - mud * Vector3(0.31, 0.22, 0.15)) / maxf(1.0 - mud, 0.05)
	var toward: Vector3 = Vector3(0.55, 0.39, 0.245) - natural
	return clampf((painted - natural).dot(toward) / maxf(toward.length_squared(), 0.004), 0.0, 1.0)


func _forest(p: Vector2) -> float:
	var west: float = absf(p.x + 310.0 - 44.0 * sin(p.y / 74.0))
	var woods: float = (1.0 - smoothstep(55.0, 168.0, west)) * (1.0 - smoothstep(205.0, 355.0, absf(p.y - 23.0)))
	var north: float = (1.0 - smoothstep(35.0, 98.0, absf(p.y + 206.0 - 31.0 * sin(p.x / 77.0)))) * (1.0 - smoothstep(200.0, 390.0, absf(p.x)))
	var shore: float = (1.0 - smoothstep(27.0, 85.0, absf(p.x - 249.0 - 14.0 * sin(p.y / 46.0)))) * (1.0 - smoothstep(122.0, 224.0, absf(p.y)))
	return maxf(woods, maxf(north, shore)) * (0.65 + 0.35 * sin(p.x / 39.0 + p.y / 52.0) * cos(p.y / 61.0))


## Lama sob o ponto (WP-11A): o banco do vau e a faixa da margem da represa, pela mesma conta do shader
## do terreno (shore_mud em serra_terrain.gdshader), lida no vértice mais próximo. Só conta com a van
## rente ao chão; a água é decidida pela zona do lago, não aqui.
func mud_at(point: Vector3) -> bool:
	if point.x < -500.0 and swamp != null:
		return swamp.mud_at(point)
	var gx: int = clampi(roundi((point.x + 500.0) / 2.0), 0, 500)
	var gz: int = clampi(roundi((point.z + 500.0) / 2.0), 0, 500)
	var sx: int = mini(floori(gx / 100.0), 4)
	var sz: int = mini(floori(gz / 100.0), 4)
	var sector: Array = _sectors[sz * 5 + sx]
	var k: int = (gz - sz * 100) * 101 + (gx - sx * 100)
	var height: float = sector[0][k].y
	if point.y - height > ABOVE_GROUND:
		return false
	var flat := Vector2(gx * 2.0 - 500.0, gz * 2.0 - 500.0)
	var bank: Vector2 = (flat - MUD_CENTER).abs() - MUD_HALF
	var wet: float = 1.0 - smoothstep(-1.5, 2.0, maxf(bank.x, bank.y))
	return maxf(wet, _shore_mud(flat, height, 1.0 - sector[1][k].y)) >= MUD_EDGE


# Faixa de lama ao redor da represa: 1 na beira da água, some com a altura acima dela (alcance que varia
# ao longo da margem), nas encostas íngremes e longe do lago. Igual a shore_mud() do shader.
func _shore_mud(p: Vector2, height: float, slope: float) -> float:
	var wave: float = clampf(0.7 * (0.5 + 0.5 * sin(p.x / 27.0 + p.y / 19.0 + 1.7)) + 0.3 * (0.5 + 0.5 * sin(p.x / 11.0 - p.y / 14.0 + 0.4)), 0.0, 1.0)
	var reach: float = lerpf(0.7, 3.0, wave)
	var mud: float = 1.0 - smoothstep(reach * 0.45, reach, height - WATER)
	mud *= 1.0 - smoothstep(0.09, 0.2, slope)
	var uv: Vector2 = (p - LAKE) / RADII
	var radius: float = maxf(uv.length(), maxf(uv.dot(Vector2(-0.82, -0.57)) / 0.77, uv.dot(Vector2(0.82, -0.58)) / 0.85))
	return mud * (1.0 - smoothstep(1.35, 1.6, radius))


## Água fora da zona do lago: as poças do pântano.
func water_at(point: Vector3) -> bool:
	return point.x < -500.0 and swamp != null and swamp.water_at(point)
