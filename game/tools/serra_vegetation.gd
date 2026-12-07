extends RefCounted
## Distribuição de autoria. A cena pronta contém instâncias agrupadas por célula de 100 m.

const Ramps = preload("res://scripts/serra_ramps.gd")
const Drift = preload("res://scripts/serra_drift.gd")
const LIB := "res://assets/environment/quaternius_nature/meshes/"
const SEED := 42719
const CELL := 100
const PINE := "Pine_1"
const LEAF := "CommonTree_3"
const ROCK := "Rock_Medium_2"
const GRASS := "Grass_Common_Short"
const FERN := "Fern_1"

var rng := RandomNumberGenerator.new()
var models: Dictionary = {}
var batches: Dictionary = {}
var author: Variant
var nature := Node3D.new()
var interactive := Node3D.new()
var trunks := StaticBody3D.new()
var contacts := Area3D.new()
var bindings: Array[Dictionary] = []
var rock_hull: ConvexPolygonShape3D


static func forest(p: Vector2) -> float:
	# Mata acompanha o sopé oeste e a margem norte; as quebras abrem vistas do vale.
	var west: float = absf(p.x+310.0-44.0*sin(p.y/74.0))
	var woods: float = (1.0-smoothstep(55,168,west))*(1.0-smoothstep(205,355,absf(p.y-23.0)))
	var north: float = (1.0-smoothstep(35,98,absf(p.y+206.0-31.0*sin(p.x/77.0))))*(1.0-smoothstep(200,390,absf(p.x)))
	var shore: float = (1.0-smoothstep(27,85,absf(p.x-249.0-14.0*sin(p.y/46.0))))*(1.0-smoothstep(122,224,absf(p.y)))
	return maxf(woods,maxf(north,shore))*(0.65+0.35*sin(p.x/39.0+p.y/52.0)*cos(p.y/61.0))


func road_clearance(p: Vector2) -> float:
	var x: int = roundi((p.x+author.HALF)/author.STEP)
	var z: int = roundi((p.y+author.HALF)/author.STEP)
	var k: int = z*author.GRID+x
	return author.distances[k]-author.widths[k]


func available(p: Vector2) -> bool:
	if absf(p.x)>494.0 or absf(p.y)>494.0 or author.lake_radius(p)<1.06:
		return false
	for site: Vector2 in author.SITES.values():
		var d: Vector2 = (p-site).abs()
		if d.x<23.0 and d.y<19.0:
			return false
	return true


func place(model: String, p: Vector2, height: float, buried: float = 0.0, reactive: bool = false) -> void:
	# O sorteio da rotação acontece mesmo nas rampas naturais (WP-11A): a sequência do gerador, e com
	# ela o resto da mata, não muda. A rampa só tira o que cairia em cima dela.
	var turn: float = rng.randf_range(-PI,PI)
	if Ramps.reserved(p):
		return
	# No complexo de drift (WP-11B) saem o mato e as árvores com colisor assado. As demais árvores ficam
	# na lista e a decoração da carga as oculta, para os sorteios das espécies do resto do mapa não mudarem.
	if Drift.reserved(p) and (reactive or (model != PINE and model != LEAF)):
		return
	var cell := Vector2i(floori((p.x+500)/CELL),floori((p.y+500)/CELL))
	if not batches.has(cell):
		batches[cell] = {}
	var group: String = model+"_Contact" if reactive else model
	if not batches[cell].has(group):
		batches[cell][group] = []
	var mesh: Mesh = models[model]
	var bounds: AABB = mesh.get_aabb()
	var scale_factor: float = height / bounds.size.y
	var basis := Basis(Vector3.UP,turn).scaled(Vector3.ONE*scale_factor)
	var position := Vector3(p.x,author.ground(p)-bounds.position.y*scale_factor-buried,p.y)
	batches[cell][group].append(Transform3D(basis,position))


func populate(builder: SceneTree) -> void:
	author = builder
	rng.seed = SEED
	for model: String in [PINE,LEAF,ROCK,GRASS,FERN]:
		models[model] = load(LIB+model+".res")
	rock_hull = (models[ROCK] as Mesh).create_convex_shape(true,true)
	author.node(author.world,nature,"Forest")
	interactive.set_script(preload("res://scripts/nature_interactions.gd"))
	interactive.set("van_path",NodePath("../../VanPrototype"))
	author.node(author.world,interactive,"NatureInteractions")
	author.node(interactive,trunks,"StandingTrunks")
	contacts.collision_layer = 0
	author.node(interactive,contacts,"TreeContacts")
	author.node(interactive,preload("res://scenes/tree_break_fragments.tscn").instantiate(),"BreakFragments")
	# Um candidato por quadrícula evita troncos coincidentes; a densidade segue os maciços.
	for gz in 125:
		for gx in 125:
			var p := Vector2(-496+gx*8+rng.randf_range(-2.6,2.6),-496+gz*8+rng.randf_range(-2.6,2.6))
			if not available(p):
				continue
			var clearance: float = road_clearance(p)
			if clearance<2.5:
				continue
			var weight: float = forest(p)
			# Pela altura de antes das rampas: o corte em 133 m consome sorteios diferentes, e um morro que
			# cruzasse essa cota embaralharia a mata do mapa inteiro.
			var h: float = author.ground(p, author.unshaped)
			if rng.randf() < 0.73*weight+0.003 and h<133.0:
				var model: String = PINE if rng.randf()<0.34+0.45*smoothstep(45,108,h) else LEAF
				place(model,p,rng.randf_range(9.0,17.5),0.20,clearance<8.0)
				if rng.randf()<0.5:
					var understory := p+Vector2(1.8,1.3)
					place(FERN,understory,rng.randf_range(0.35,0.85))
			elif clearance<17.0 and rng.randf()<0.48:
				place(GRASS,p,rng.randf_range(0.2,0.46))
	# Afloramentos em alinhamentos de serra e nas cabeceiras do vau.
	for center: Vector2 in [Vector2(-282,-283),Vector2(-140,-338),Vector2(58,-350),Vector2(205,-276),Vector2(233,74),Vector2(24,70),Vector2(-359,144),Vector2(-185,-210)]:
		for j in 19:
			var p: Vector2 = center+Vector2(rng.randf_range(-36,36),rng.randf_range(-12,12))
			if available(p) and road_clearance(p)>5.5:
				var height: float = rng.randf_range(2.3,7.4)
				place(ROCK,p,height,height*0.38)
	for cell: Vector2i in batches:
		bake_cell(cell)
	interactive.set("tree_bindings",bindings)
	print("Natureza: ",batches.size()," células ocupadas, ",bindings.size()," árvores quebráveis")


func bake_cell(cell: Vector2i) -> void:
	var origin := Vector3(cell.x*CELL-450,0,cell.y*CELL-450)
	var region := Node3D.new()
	region.position = origin
	author.node(nature,region,"Cell_%d_%d"%[cell.x,cell.y])
	var stone_body := StaticBody3D.new()
	for group: String in batches[cell]:
		var model: String = group.trim_suffix("_Contact")
		var transforms: Array = batches[cell][group]
		var mesh: Mesh = models[model]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = transforms.size()
		var visual := MultiMeshInstance3D.new()
		visual.multimesh = multi
		var low: bool = model==FERN or model==GRASS
		visual.visibility_range_end = 105.0 if low else (0.0 if model==ROCK else 490.0)
		visual.visibility_range_end_margin = 12.0
		if low:
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		author.node(region,visual,group)
		for i in transforms.size():
			var world_t: Transform3D = transforms[i]
			var local_t: Transform3D = world_t
			local_t.origin -= origin
			multi.set_instance_transform(i,local_t)
			if group.ends_with("_Contact"):
				bind_tree(visual,i,local_t,world_t)
			elif model==ROCK:
				var rock := CollisionShape3D.new()
				rock.shape = rock_hull
				rock.transform = local_t
				if not stone_body.get_parent():
					author.node(region,stone_body,"SolidRocks")
				author.node(stone_body,rock,"Rock_%d"%i)
	if not stone_body.get_parent():
		stone_body.free()


func bind_tree(visual: MultiMeshInstance3D, index: int, local_t: Transform3D, world_t: Transform3D) -> void:
	var id: int = bindings.size()
	var h: float = visual.multimesh.mesh.get_aabb().size.y * world_t.basis.x.length()
	var position: Vector3 = world_t.origin + Vector3.UP * (visual.multimesh.mesh.get_aabb().position.y*world_t.basis.x.length()+h*0.19)
	for group: Node3D in [trunks,contacts]:
		var capsule := CapsuleShape3D.new()
		capsule.radius = h*0.032 + (0.09 if group==contacts else 0.0)
		capsule.height = h*0.38 + (0.18 if group==contacts else 0.0)
		var collider := CollisionShape3D.new()
		collider.shape = capsule
		collider.position = position
		if group==contacts:
			collider.set_meta("tree_index",id)
		author.node(group,collider,"Tree_%d"%id)
	bindings.append({"path":interactive.get_path_to(visual),"instance":index,"transform":local_t})
