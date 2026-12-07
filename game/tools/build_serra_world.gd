extends SceneTree
## Autoria offline do vale. As coordenadas X/Z e as larguras abaixo estão em metros.

const Nature = preload("res://tools/serra_vegetation.gd")
const Ramps = preload("res://scripts/serra_ramps.gd")
const Drift = preload("res://scripts/serra_drift.gd")
const OUT :="res://assets/environment/serra/serra_world.scn"
const SOIL := preload("res://assets/environment/terrain_showcase/ground_surface.tres")
const STEP := 2
const SECTOR := 200
const HALF := 500
const GRID := 501
const EDGE_SAMPLES := GRID - 1
const WATER := 35.0
# Terraplenagem: alcance da mistura entre trechos e distância mínima usada no peso, em metros.
const BLEND_REACH := 56.0
const BLEND_CORE := 0.35
# Suavização dos cortes: tangentes do declive máximo (34°) e do relevo natural a preservar (31°).
const CUT_LIMIT := 0.675
const CUT_NATURAL := 0.6
const CUT_SHOULDER := 1.5
const CUT_PASSES := 60
const LAKE := Vector2(130, 8)
const RADII := Vector2(94, 152)
const MUD_CENTER := Vector2(211, 99)
const MUD_SIZE := Vector3(17, 4, 9)
const SITES := {
	"Oficina": Vector2(-300, 312), "Repetidor": Vector2(-112, -310),
	"PatioIndustrial": Vector2(334, 93), "Captacao": Vector2(16, 103)
}
# Os ramos compartilham nós de entroncamento; o circuito principal fecha na oficina.
const CIRCUIT := [
	Vector2(-300,312), Vector2(-342,261), Vector2(-365,182), Vector2(-326,100),
	Vector2(-314,29), Vector2(-361,-39), Vector2(-381,-113), Vector2(-337,-176),
	Vector2(-248,-187), Vector2(-204,-228), Vector2(-250,-258), Vector2(-285,-304),
	Vector2(-244,-350), Vector2(-173,-347), Vector2(-112,-310), Vector2(-34,-300),
	Vector2(56,-325), Vector2(146,-282), Vector2(244,-263), Vector2(305,-208),
	Vector2(273,-144), Vector2(305,-91), Vector2(360,-38), Vector2(334,93),
	Vector2(312,178), Vector2(236,229), Vector2(144,243), Vector2(50,253),
	Vector2(-50,300), Vector2(-135,344), Vector2(-232,350), Vector2(-300,312)
]
const VALLEY := [Vector2(-326,100), Vector2(-244,90), Vector2(-172,145), Vector2(-91,149), Vector2(-35,111), Vector2(16,103)]
const FORD := [Vector2(16,103), Vector2(61,102), Vector2(121,98), Vector2(184,96), Vector2(230,99), Vector2(282,115), Vector2(334,93)]
const BYPASS := [Vector2(16,103), Vector2(43,155), Vector2(83,192), Vector2(144,243)]
const SPUR := [Vector2(-337,-176), Vector2(-290,-216), Vector2(-268,-239), Vector2(-250,-258)]
# Cotas da estrada projetada. Os extremos dos ramais coincidem nas bifurcações.
const CIRCUIT_Y := [51.4,60,75,70,65,64,59,63,70,79,89,100,112,119,115.8,120,
	131,135,118,98,81,66,55,50.1,44,43,47,46,44,43,47,51.4]

var world := Node3D.new()
var heights := PackedFloat32Array()
## Alturas de antes das rampas: a mata sorteia por elas (ver serra_vegetation.gd).
var unshaped := PackedFloat32Array()
var distances := PackedFloat32Array()
var road_levels := PackedFloat32Array()
var widths := PackedFloat32Array()
# Cota e meia-largura de terraplenagem, ponderadas entre os trechos vizinhos (ver grade_segment).
var blend_weights := PackedFloat32Array()
var blend_levels := PackedFloat32Array()
var blend_widths := PackedFloat32Array()
var colors := PackedColorArray()
var guides := Node3D.new()
var ground_lods: Dictionary = {}


func _initialize() -> void:
	build.call_deferred()


func node(parent: Node, child: Node, label: String) -> void:
	child.name = label
	parent.add_child(child)
	child.owner = world


func lake_radius(p: Vector2) -> float:
	var uv: Vector2 = (p - LAKE) / RADII
	# A cabeceira tem um talude retilíneo e a margem oriental acompanha a encosta.
	return maxf(uv.length(), maxf(uv.dot(Vector2(-0.82,-0.57))/0.77, uv.dot(Vector2(0.82,-0.58))/0.85))


func land(p: Vector2) -> float:
	var ridge_z: float = -337.0 + p.x * 0.13 + 32.0 * sin(p.x / 91.0)
	var west_x: float = -445.0 + 44.0 * sin(p.y / 105.0)
	var crest: float = exp(-pow((p.y - ridge_z) / 116.0, 2))
	var west: float = exp(-pow((p.x - west_x) / 121.0, 2))
	var fold: float = 0.5 + 0.5 * cos(p.x / 57.0 + p.y / 104.0)
	var floor_y: float = 46.0 + 5.0 * sin(p.x / 88.0) + 4.0 * cos(p.y / 64.0)
	var h: float = floor_y + crest * (72.0 + 47.0 * fold) + west * (31.0 + 20.0 * sin(p.y / 81.0))
	h += 36.0 * smoothstep(285.0, 500.0, p.x) + 22.0 * smoothstep(330.0, 500.0, p.y)
	h += (2.0 + 5.0 * crest) * sin(p.x / 35.0 + p.y / 69.0) * cos(p.y / 32.0)
	var r: float = lake_radius(p)
	# O colo submerso no braço sul forma o vau; o fundo principal é mais baixo.
	var depth: float = lerpf(4.6, 0.95, exp(-pow((p.y - 99.0) / 16.0, 2)))
	var basin: float = WATER + (r - 1.0) * 13.0 if r >= 1.0 else WATER - depth * (1.0 - pow(r, 4))
	return lerpf(basin, h, smoothstep(1.10, 1.75, r))


func trace(label: String, points: Array, levels: Array, width: float, closed: bool = false) -> void:
	var path := Path3D.new()
	var curve := Curve3D.new()
	curve.bake_interval = 1.0
	for i in points.size():
		var p: Vector2 = points[i]
		var before: Vector2 = points[i-1] if i > 0 else (points[-2] if closed else p)
		var after: Vector2 = points[i+1] if i+1 < points.size() else (points[1] if closed else p)
		var tangent: Vector2 = (after - before).normalized()
		var previous_y: float = levels[i-1] if i > 0 else (levels[-2] if closed else levels[i])
		var next_y: float = levels[i+1] if i+1 < levels.size() else (levels[1] if closed else levels[i])
		var slope: float = (next_y-previous_y) / (p.distance_to(before)+p.distance_to(after))
		var direction := Vector3(tangent.x, slope, tangent.y)
		curve.add_point(Vector3(p.x,levels[i],p.y), -direction * p.distance_to(before) / 3.0, direction * p.distance_to(after) / 3.0)
	path.curve = curve
	node(guides, path, label)
	var length: float = curve.get_baked_length()
	var a: Vector3 = curve.sample_baked(0)
	for i in range(1, ceili(length / 4.0) + 1):
		var b: Vector3 = curve.sample_baked(minf(i * 4.0,length))
		grade_segment(a,b,width * 0.5)
		a = b
	print(label, " · ", snappedf(length,0.1), " m")


func grade_segment(a: Vector3, b: Vector3, half_width: float) -> void:
	var start := Vector2(a.x,a.z)
	var end := Vector2(b.x,b.z)
	var delta: Vector2 = end - start
	var length_sq: float = delta.length_squared()
	if length_sq < 0.0001:
		return
	var low: Vector2i = Vector2i(((start.min(end) - Vector2.ONE * 56.0 + Vector2.ONE * HALF) / STEP).floor()).clampi(0,GRID-1)
	var high: Vector2i = Vector2i(((start.max(end) + Vector2.ONE * 56.0 + Vector2.ONE * HALF) / STEP).ceil()).clampi(0,GRID-1)
	for z in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			var p := Vector2(x*STEP-HALF,z*STEP-HALF)
			var t: float = clampf((p-start).dot(delta)/length_sq,0,1)
			var d: float = p.distance_to(start+t*delta)
			var k: int = z*GRID+x
			if d < distances[k]:
				distances[k] = d
				road_levels[k] = lerpf(a.y,b.y,t)
				widths[k] = half_width
			# Todos os trechos próximos opinam, com peso que cai com a distância à borda do leito e
			# zera suavemente no alcance. Usar só o mais próximo criava paredes onde ele trocava
			# (entroncamentos e cotovelos com cotas diferentes).
			if d < BLEND_REACH:
				var edge: float = maxf(d - half_width, BLEND_CORE)
				var weight: float = pow(1.0 - d / BLEND_REACH, 2.0) / (edge * edge * edge)
				blend_weights[k] += weight
				blend_levels[k] += weight * lerpf(a.y,b.y,t)
				blend_widths[k] += weight * half_width


func bake_grid() -> void:
	var earth := Color(0.55,0.39,0.245)
	var natural := PackedFloat32Array()
	natural.resize(GRID*GRID)
	var beds := PackedFloat32Array()
	beds.resize(GRID*GRID)
	for z in GRID:
		for x in GRID:
			var k: int = z*GRID+x
			var p := Vector2(x*STEP-HALF,z*STEP-HALF)
			var h: float = land(p)
			natural[k] = h
			var d: float = distances[k]
			var w: float = widths[k]
			var r: float = lake_radius(p)
			var level: float = road_levels[k]
			var bed: float = w
			if blend_weights[k] > 0.0:
				level = blend_levels[k] / blend_weights[k]
				bed = blend_widths[k] / blend_weights[k]
			var shoulder: float = clampf(20.0 + absf(h-level), 20.0, 55.0)
			var grade: float = (1.0-smoothstep(bed,shoulder,d))*smoothstep(1.01,1.30,r)
			h = lerpf(h,level,grade)
			# Lombo de rocha na trilha curta; a estrada em cotovelos contorna esse ressalto.
			if p.distance_squared_to(Vector2(-290,-216)) < 1600.0:
				h += 2.2 * exp(-pow((p.x+290)/10.0,2) - pow((p.y+216)/15.0,2))
			var dirt: float = 1.0-smoothstep(w-0.75,w+0.9,d)
			for site: Vector2 in SITES.values():
				var offset: Vector2 = (p-site).abs()
				var edge: float = maxf(offset.x-17.0,offset.y-13.0)
				if edge < 50.0:
					var pad_y: float = land(site)
					var approach: float = maxf(edge,0.0)*0.16
					h = lerpf(clampf(h,pad_y-approach,pad_y+approach),h,smoothstep(0,50,edge))
					dirt = maxf(dirt,1.0-smoothstep(-1,2,edge))
			beds[k] = bed
			heights[k] = h
			var patch: float = 0.5+0.5*sin(p.x/48.0+p.y/72.0)*cos(p.y/58.0)
			var c: Color = Color(0.28,0.365,0.20).lerp(Color(0.49,0.49,0.28),patch)
			c = c.lerp(Color(0.235,0.31,0.21),Nature.forest(p)*0.78)
			c = c.lerp(Color(0.49,0.48,0.42),smoothstep(87,144,h)*(0.5+0.5*patch))
			c = c.lerp(Color(0.42,0.36,0.255),1.0-smoothstep(1.0,1.13,r))
			var bank: Vector2 = (p-MUD_CENTER).abs()-Vector2(MUD_SIZE.x,MUD_SIZE.z)*0.5
			var mud: float = 1.0-smoothstep(-1.5,2.0,maxf(bank.x,bank.y))
			colors[k] = c.lerp(earth,dirt).lerp(Color(0.31,0.22,0.15),mud)
	soften_cuts(natural, beds)
	unshaped = heights.duplicate()
	shape_ramps(beds)
	shape_drift(beds)


# Complexo de drift (WP-11B, traçado em scripts/serra_drift.gd): dentro do contorno o chão vai à cota de
# projeto e volta ao relevo numa faixa; as entradas sobem em rampa suave desde a estrada, sem tocar o
# leito dela; em volta do asfalto fica um acostamento de terra. Guarda as cotas de antes para a carga.
func shape_drift(beds: PackedFloat32Array) -> void:
	var earth := Color(0.55,0.39,0.245)
	var before: PackedFloat32Array = heights.duplicate()
	var crop: Vector2i = Drift.BASE_TO - Drift.BASE_FROM + Vector2i.ONE
	var base := Image.create_empty(crop.x, crop.y, false, Image.FORMAT_RF)
	var touched: int = 0
	for z in range(Drift.BASE_FROM.y, Drift.BASE_TO.y+1):
		for x in range(Drift.BASE_FROM.x, Drift.BASE_TO.x+1):
			var p := Vector2(x*STEP-HALF,z*STEP-HALF)
			var k: int = z*GRID+x
			base.set_pixel(x-Drift.BASE_FROM.x, z-Drift.BASE_FROM.y, Color(before[k],0,0))
			var h: float = heights[k]
			var target: float = Drift.height(p)
			var blend: float = clampf(absf(target-h)*3.5, 16.0, 42.0)
			# As duas últimas fileiras do mapa não mudam: a serra distante sai delas.
			var weight: float = (1.0-smoothstep(0.0,blend,Drift.area_distance(p))) * (1.0-smoothstep(486.0,498.0,p.y))
			h = lerpf(h,target,weight*smoothstep(beds[k]+1.0,beds[k]+7.0,distances[k]))
			for road: Array in Drift.ACCESS:
				var along: Vector2 = along_road(p,road)
				var side: float = 1.0-smoothstep(Drift.ACCESS_HALF+2.0,Drift.ACCESS_HALF+16.0,along.x)
				if side <= 0.0:
					continue
				# Perto do circuito vale a cota dele: a entrada não pode achatar a pista no encontro.
				side *= smoothstep(0.0,12.0,track_distance(p))
				var level: float = lerpf(ground(road[0],before),Drift.height(road[-1]),lerpf(along.y,smoothstep(0.0,1.0,along.y),0.5))
				h = lerpf(h,level,side*smoothstep(beds[k],beds[k]+3.0,distances[k]))
			if absf(h-heights[k]) > 0.001:
				touched += 1
			heights[k] = h
			colors[k] = colors[k].lerp(earth, 1.0-smoothstep(2.5,4.0,Drift.sdf(p)))
	ResourceSaver.save(base, Drift.BASE_PATH, ResourceSaver.FLAG_COMPRESS)
	print("Complexo de drift: circuito de ",snappedf(Drift.length(),1.0)," m · ",touched," vértices moldados")


# Distância até a borda do circuito (negativa em cima dele).
func track_distance(p: Vector2) -> float:
	var best: float = 1.0e9
	for sample: Dictionary in Drift.centerline():
		best = minf(best, p.distance_to(sample.p)-float(sample.half))
	return best


# Distância até a entrada (x) e a fração percorrida dela (y).
func along_road(p: Vector2, road: Array) -> Vector2:
	var total: float = 0.0
	for i in road.size()-1:
		total += (road[i] as Vector2).distance_to(road[i+1])
	var best := Vector2(1.0e9,0.0)
	var walked: float = 0.0
	for i in road.size()-1:
		var a: Vector2 = road[i]
		var b: Vector2 = road[i+1]
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(p,a,b)
		if p.distance_to(q) < best.x:
			best = Vector2(p.distance_to(q),(walked+a.distance_to(q))/total)
		walked += a.distance_to(b)
	return best


# Rampas naturais (WP-11A e 11A.2, tabela em scripts/serra_ramps.gd): soma o morro (ou nivela o corredor,
# sem tocar o leito das estradas) e deixa a subida em terra à mostra. Vem depois da terraplenagem e da
# suavização, que não a desfazem. A malha, a
# colisão e as normais saem dessas mesmas alturas.
func shape_ramps(beds: PackedFloat32Array) -> void:
	var earth := Color(0.55,0.39,0.245)
	var touched: int = 0
	for z in GRID:
		for x in GRID:
			var p := Vector2(x*STEP-HALF,z*STEP-HALF)
			var lift: float = Ramps.lift(p)
			var grade: Vector2 = Ramps.grade(p)
			var dirt: float = Ramps.dirt(p)
			if lift <= 0.0 and grade.x <= 0.0 and dirt <= 0.0:
				continue
			var k: int = z*GRID+x
			heights[k] += lift
			if grade.x > 0.0:
				var guard: float = smoothstep(beds[k]+1.0,beds[k]+5.0,distances[k])
				heights[k] = lerpf(heights[k],grade.y,grade.x*guard)
			colors[k] = colors[k].lerp(earth,dirt)
			touched += 1
	print("Rampas naturais: ",Ramps.SPECS.size()," · ",touched," vértices")


# Cortes de terraplenagem não podem ficar muito mais íngremes que o morro original: fora do leito,
# onde o relevo natural é suave e o resultado não, a cota relaxa para a média das vizinhas. Leito,
# pátios e encostas naturais íngremes ficam como estão.
func soften_cuts(natural: PackedFloat32Array, beds: PackedFloat32Array) -> void:
	var candidates := PackedInt32Array()
	for z in range(1,GRID-1):
		for x in range(1,GRID-1):
			var k: int = z*GRID+x
			if distances[k] < beds[k]+CUT_SHOULDER or distances[k] > BLEND_REACH or steepness(natural,k) > CUT_NATURAL:
				continue
			var p := Vector2(x*STEP-HALF,z*STEP-HALF)
			var on_pad: bool = false
			for site: Vector2 in SITES.values():
				var offset: Vector2 = (p-site).abs()
				on_pad = on_pad or maxf(offset.x-17.0,offset.y-13.0) < 2.0
			if not on_pad:
				candidates.append(k)
	for pass_index in CUT_PASSES:
		var next: PackedFloat32Array = heights.duplicate()
		for k in candidates:
			if steepness(heights,k) > CUT_LIMIT:
				next[k] = (heights[k-1]+heights[k+1]+heights[k-GRID]+heights[k+GRID])*0.25
		heights = next


# Maior desnível por metro entre o vértice e os quatro vizinhos.
func steepness(map: PackedFloat32Array, k: int) -> float:
	var h: float = map[k]
	return maxf(maxf(absf(map[k-1]-h),absf(map[k+1]-h)),maxf(absf(map[k-GRID]-h),absf(map[k+GRID]-h))) / float(STEP)


func ground(p: Vector2, map: PackedFloat32Array = heights) -> float:
	var g: Vector2 = ((p+Vector2.ONE*HALF)/STEP).clampf(0,GRID-1.001)
	var cell := Vector2i(g.floor())
	var k: int = cell.y*GRID+cell.x
	var uv: Vector2 = g-Vector2(cell)
	if uv.x+uv.y <= 1.0:
		return map[k]+uv.x*(map[k+1]-map[k])+uv.y*(map[k+GRID]-map[k])
	return map[k+GRID+1]+(1.0-uv.x)*(map[k+GRID]-map[k+GRID+1])+(1.0-uv.y)*(map[k+1]-map[k+GRID+1])


func mesh_from(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, idx: PackedInt32Array, mat: Material, lods: Dictionary = {}) -> ArrayMesh:
	var data: Array = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = v
	data[Mesh.ARRAY_NORMAL] = n
	data[Mesh.ARRAY_COLOR] = c
	data[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lods)
	mesh.surface_set_material(0,mat)
	return mesh


func sector_lod(stride: int) -> PackedInt32Array:
	var cells := int(SECTOR / float(STEP))
	var side: int = cells + 1
	var indices := PackedInt32Array()
	for z in range(0, cells, stride):
		for x in range(0, cells, stride):
			var a: int = z * side + x
			var b: int = a + stride
			var c: int = a + stride * side
			var d: int = c + stride
			if x > 0 and x+stride < cells and z > 0 and z+stride < cells:
				indices.append_array(PackedInt32Array([a,b,c,b,d,c]))
				continue
			# Cada LOD mantém os vértices do perímetro mesmo com o vizinho em outra resolução.
			var rim := PackedInt32Array()
			for i in range(0,stride,1 if z==0 else stride): rim.append(a+i)
			for i in range(0,stride,1 if x+stride==cells else stride): rim.append(b+i*side)
			for i in range(0,stride,1 if z+stride==cells else stride): rim.append(d-i)
			for i in range(0,stride,1 if x==0 else stride): rim.append(c-i*side)
			var center: int = a + (stride >> 1) * (side + 1)
			for i in rim.size():
				indices.append_array(PackedInt32Array([center,rim[i],rim[(i+1)%rim.size()]]))
	return indices


func sector_tile(sx: int, sz: int) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(sx*SECTOR-HALF,0,sz*SECTOR-HALF)
	node(world,body,"Sector_%d_%d"%[sx,sz])
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var cells := int(SECTOR/float(STEP))
	var side: int = cells+1
	for z in side:
		for x in side:
			var gx: int = sx*cells+x
			var gz: int = sz*cells+z
			var k: int = gz*GRID+gx
			v.append(Vector3(x*STEP,heights[k],z*STEP))
			var dx: float = heights[gz*GRID+maxi(0,gx-1)]-heights[gz*GRID+mini(GRID-1,gx+1)]
			var dz: float = heights[maxi(0,gz-1)*GRID+gx]-heights[mini(GRID-1,gz+1)*GRID+gx]
			n.append(Vector3(dx,2*STEP,dz).normalized())
			c.append(colors[k])
			if x<cells and z<cells:
				var a: int = z*side+x
				idx.append_array(PackedInt32Array([a,a+1,a+side,a+1,a+side+1,a+side]))
	var visual := MeshInstance3D.new()
	visual.mesh = mesh_from(v,n,c,idx,SOIL,ground_lods)
	node(body,visual,"Ground")
	var collision := CollisionShape3D.new()
	collision.shape = visual.mesh.create_trimesh_shape()
	node(body,collision,"GroundCollision")


func flat_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.metallic_specular = 0.0
	return m


func reservoir() -> void:
	var zone := Area3D.new()
	zone.position = Vector3(LAKE.x,WATER,LAKE.y)
	zone.collision_layer = 0
	zone.set_script(preload("res://scripts/water_zone.gd"))
	zone.set("align_splashes_to_surface",true)
	node(world,zone,"Reservoir")
	var v := PackedVector3Array([Vector3.ZERO])
	var n := PackedVector3Array([Vector3.UP])
	var c := PackedColorArray([Color(0.065,0.215,0.24)])
	var idx := PackedInt32Array()
	var volume := PackedVector3Array()
	for ring: float in [0.76,0.94,1.0]:
		for i in 96:
			var direction: Vector2 = Vector2.from_angle(TAU*i/96.0)*RADII
			var p: Vector2 = direction * ring / lake_radius(LAKE+direction)
			v.append(Vector3(p.x,0,p.y))
			n.append(Vector3.UP)
			c.append(Color(0.09,0.27,0.29).lerp(Color(0.32,0.44,0.36),smoothstep(0.76,1.0,ring)))
			if ring==1.0:
				volume.append(Vector3(p.x,0.85,p.y))
				volume.append(Vector3(p.x,-6,p.y))
	for i in 96:
		var next: int = (i+1)%96
		idx.append_array(PackedInt32Array([0,1+i,1+next]))
		for ring in 2:
			var a: int = 1+i+96*ring
			var b: int = 1+next+96*ring
			idx.append_array(PackedInt32Array([a,a+96,b,b,a+96,b+96]))
	var surface := MeshInstance3D.new()
	surface.mesh = mesh_from(v,n,c,idx,flat_material())
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node(zone,surface,"Surface")
	var shape := ConvexPolygonShape3D.new()
	shape.points = volume
	var col := CollisionShape3D.new()
	col.shape = shape
	node(zone,col,"WaterVolume")
	node(zone,preload("res://scenes/water_impact_splash.tscn").instantiate(),"ImpactSplash")
	# A lama (o banco do vau e a faixa da margem) não é mais uma área de colisão: a van a lê do piso
	# em scripts/serra_surfaces.gd (WP-11A), pela mesma fórmula do shader do terreno.


func horizon() -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var corners := PackedVector2Array([Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)])
	for radius: float in [500.0,570.0,710.0,880.0,1100.0]:
		for side in 4:
			for i in EDGE_SAMPLES:
				var ray: Vector2 = corners[side].lerp(corners[(side+1)%4],float(i)/EDGE_SAMPLES)
				var p: Vector2 = ray*radius
				var sample_cell := Vector2i(((ray*HALF+Vector2.ONE*HALF)/STEP).round())
				var k: int = sample_cell.y*GRID+sample_cell.x
				var edge: float = heights[k]
				var peak: float = 125.0+48.0*sin(p.x/84.0+p.y/157.0)+34.0*cos(p.y/69.0-p.x/103.0)
				peak += 96.0*smoothstep(0.1,1.0,-ray.y)
				var h: float = lerpf(edge,peak,smoothstep(500,790,radius))
				v.append(Vector3(p.x,h,p.y))
				n.append(Vector3.ZERO)
				var stone := Color(0.30,0.36,0.33).lerp(Color(0.43,0.46,0.44),smoothstep(90,235,h))
				c.append(colors[k].lerp(stone,smoothstep(500,800,radius)))
	var perimeter: int = EDGE_SAMPLES*4
	for row in 4:
		for i in perimeter:
			var a: int = row*perimeter+i
			var b: int = row*perimeter+(i+1)%perimeter
			idx.append_array(PackedInt32Array([a,a+perimeter,b,b,a+perimeter,b+perimeter]))
	for i in range(0,idx.size(),3):
		var a: int = idx[i]
		var b: int = idx[i+1]
		var d: int = idx[i+2]
		var normal: Vector3 = (v[d]-v[a]).cross(v[b]-v[a])
		n[a] += normal
		n[b] += normal
		n[d] += normal
	for i in n.size():
		n[i] = n[i].normalized()
	var visual := MeshInstance3D.new()
	visual.mesh = mesh_from(v,n,c,idx,SOIL)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node(world,visual,"Horizon")


func build() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Use Compatibility com janela para serializar os MultiMeshes.")
		world.free()
		quit(1)
		return
	world.name = "Serra"
	node(world,guides,"Routes")
	heights.resize(GRID*GRID)
	colors.resize(GRID*GRID)
	widths.resize(GRID*GRID)
	road_levels.resize(GRID*GRID)
	distances.resize(GRID*GRID)
	distances.fill(10000.0)
	blend_weights.resize(GRID*GRID)
	blend_levels.resize(GRID*GRID)
	blend_widths.resize(GRID*GRID)
	trace("Circuito",CIRCUIT,CIRCUIT_Y,7.0,true)
	trace("Vale",VALLEY,[70,55,45,43,42,41.6],6.0)
	trace("Vau",FORD,[41.6,36,34.1,34.5,38,45,50.1],4.8)
	trace("Contorno",BYPASS,[41.6,41,44,47],6.0)
	trace("CortaSerra",SPUR,[63,71,81,89],4.2)
	var mask: Image = Drift.bake_mask()
	Drift.use_mask(mask)
	ResourceSaver.save(mask, Drift.MASK_PATH, ResourceSaver.FLAG_COMPRESS)
	bake_grid()
	ground_lods = {0.16: sector_lod(2), 0.5: sector_lod(4)}
	# Os guias guardam os centros no piso final para inspeção no editor.
	for path: Path3D in guides.get_children():
		var source: Curve3D = path.curve
		var fitted := Curve3D.new()
		for i in range(ceili(source.get_baked_length()/3.0)+1):
			var p: Vector3 = source.sample_baked(minf(i*3.0, source.get_baked_length()))
			p.y = ground(Vector2(p.x,p.z))
			fitted.add_point(p)
		path.curve = fitted
	for sz in 5:
		for sx in 5:
			sector_tile(sx,sz)
	reservoir()
	horizon()
	var sites := Node3D.new()
	node(world,sites,"Sites")
	for label: String in SITES:
		var p: Vector2 = SITES[label]
		var mark := Marker3D.new()
		mark.position = Vector3(p.x,ground(p),p.y)
		node(sites,mark,label)
		var signpost := Label3D.new()
		signpost.text = {"Oficina":"OFICINA","PatioIndustrial":"PÁTIO INDUSTRIAL","Captacao":"CAPTAÇÃO","Repetidor":"REPETIDOR"}[label]+" · GABARITO"
		signpost.position = Vector3(0,3,-9)
		signpost.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		signpost.font_size = 48
		signpost.pixel_size = 0.012
		signpost.visibility_range_end = 110.0
		node(mark,signpost,"Gabarito")
	Nature.new().populate(self)
	await RenderingServer.frame_post_draw
	var packed := PackedScene.new()
	var error: Error = packed.pack(world)
	if error == OK:
		error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	if error == OK:
		error = ResourceSaver.save(packed,OUT,ResourceSaver.FLAG_COMPRESS)
	print("Serra: ",error_string(error)," | 25 setores | 500000 triângulos de solo | oficina Y=",ground(SITES.Oficina))
	world.free()
	quit(0 if error==OK else 1)
