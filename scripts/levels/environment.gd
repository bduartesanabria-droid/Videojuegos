extends Node2D

const VISUAL_EFFECTS := preload("res://scripts/managers/visual_effects.gd")
const VIEWPORT_SIZE := Vector2(640, 360)
const TILE_REPEAT_WIDTH := 1280.0
const GROUND_Y := 296.0

const BACKGROUNDS: Array[Texture2D] = [
	preload("res://assets/escenarios/bosque.png"),
	preload("res://assets/escenarios/bosque.png"),
	preload("res://assets/escenarios/cueva.png"),
	preload("res://assets/escenarios/bosque.png"),
	preload("res://assets/escenarios/bosque.png"),
]
const TREES := preload("res://assets/escenarios/arbol.png")
const SHRUB := preload("res://assets/escenarios/decoracion/arbusto.png")
const GRASS := preload("res://assets/escenarios/decoracion/pasto.png")
const FLOWERS := preload("res://assets/escenarios/decoracion/flores.png")
const FENCE := preload("res://assets/escenarios/decoracion/cerca.png")
const SIGN := preload("res://assets/escenarios/decoracion/cartel.png")
const STONE := preload("res://assets/escenarios/decoracion/ruinas_piedra.png")
const TORCH := preload("res://assets/escenarios/decoracion/antorcha.png")
const BRIDGE := preload("res://assets/escenarios/decoracion/puente.png")
const ARCH := preload("res://assets/escenarios/decoracion/arco.png")
const CAVE_ROCK := preload("res://assets/escenarios/tiles/roca.png")
const CAVE_ROCK_TOP := preload("res://assets/escenarios/tiles/roca_superior.png")

const SKY_COLORS: Array[Color] = [
	Color("#8dc9df"),
	Color("#4f705e"),
	Color("#181d38"),
	Color("#536b49"),
	Color("#d99b69"),
]
const FAR_TINTS: Array[Color] = [
	Color("#ffffff"),
	Color("#829278"),
	Color("#8b93c1"),
	Color("#849463"),
	Color("#dfb276"),
]
const TREE_TINTS: Array[Color] = [
	Color("#a7c98a"),
	Color("#607855"),
	Color("#a5a9da"),
	Color("#68754e"),
	Color("#c59b5b"),
]
const PARTICLE_COLORS: Array[Color] = [
	Color("#e8f6a0"),
	Color("#c5d887"),
	Color("#76ddff"),
	Color("#a6db79"),
	Color("#ffd780"),
]

@export_range(1, 5) var level_number := 1

var _parallax: ParallaxBackground
var _time := 0.0
var _sway_sprites: Array[Sprite2D] = []
var _glow_shapes: Array[Polygon2D] = []
var _water_shapes: Array[Polygon2D] = []
var _water_ripples: Array[Line2D] = []


func _ready() -> void:
	level_number = clampi(level_number, 1, 5)
	_add_sky_color()
	_add_parallax()
	match level_number:
		1:
			_add_forest_layers(4, 8)
			_add_forest_props()
		2:
			_add_forest_layers(7, 10)
			_add_deep_forest_props()
		3:
			_add_cave_layers()
		4:
			_add_swamp_water()
			_add_forest_layers(5, 9)
			_add_swamp_dead_trees()
			_add_swamp_reeds()
		5:
			_add_forest_layers(5, 7)
			_add_ancient_grove_props()


func _process(delta: float) -> void:
	_time += delta
	for index in _sway_sprites.size():
		_sway_sprites[index].rotation = sin(_time * 1.7 + index * 0.83) * 0.035
	for index in _glow_shapes.size():
		var glow := _glow_shapes[index]
		glow.color.a = 0.13 + (sin(_time * 2.2 + index) + 1.0) * 0.045
	for index in _water_shapes.size():
		var water := _water_shapes[index]
		water.color.a = 0.92 + sin(_time * 1.5 + index) * 0.02
	for index in _water_ripples.size():
		_water_ripples[index].position.x = sin(_time * 1.2 + index * 1.7) * 7.0


func _add_sky_color() -> void:
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -2
	add_child(sky_layer)
	var sky := ColorRect.new()
	sky.size = VIEWPORT_SIZE
	sky.color = SKY_COLORS[level_number - 1]
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_layer.add_child(sky)

	var background := TextureRect.new()
	background.texture = BACKGROUNDS[level_number - 1]
	background.size = VIEWPORT_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	background.modulate = FAR_TINTS[level_number - 1]
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_layer.add_child(background)


func _add_parallax() -> void:
	_parallax = ParallaxBackground.new()
	_parallax.name = "ParallaxBackground"
	_parallax.layer = -1
	add_child(_parallax)

	if level_number != 3:
		_add_distant_ridges()


func _add_distant_ridges() -> void:
	var far_ridge_layer := _new_parallax_layer(Vector2(0.08, 0.0))
	var far_ridge := Polygon2D.new()
	far_ridge.polygon = PackedVector2Array([
		Vector2(0, 218), Vector2(130, 176), Vector2(260, 204), Vector2(410, 151),
		Vector2(570, 210), Vector2(720, 166), Vector2(865, 205), Vector2(1010, 154),
		Vector2(1150, 198), Vector2(1280, 218), Vector2(1280, 360), Vector2(0, 360),
	])
	far_ridge.color = Color("#47716d", 0.22)
	far_ridge_layer.add_child(far_ridge)

	var near_ridge_layer := _new_parallax_layer(Vector2(0.17, 0.0))
	var near_ridge := Polygon2D.new()
	near_ridge.polygon = PackedVector2Array([
		Vector2(0, 248), Vector2(160, 211), Vector2(310, 239), Vector2(470, 198),
		Vector2(650, 246), Vector2(825, 210), Vector2(980, 242), Vector2(1130, 206),
		Vector2(1280, 248), Vector2(1280, 360), Vector2(0, 360),
	])
	near_ridge.color = Color("#3d6255", 0.18)
	near_ridge_layer.add_child(near_ridge)


func _new_parallax_layer(scroll_scale: Vector2) -> ParallaxLayer:
	var layer := ParallaxLayer.new()
	layer.motion_scale = scroll_scale
	layer.motion_mirroring = Vector2(TILE_REPEAT_WIDTH, 0)
	_parallax.add_child(layer)
	return layer


func _add_forest_layers(tree_count: int, plant_count: int) -> void:
	var tree_layer := _new_parallax_layer(Vector2(0.34, 0.0))
	for index in tree_count:
		var tree := Sprite2D.new()
		tree.texture = TREES
		tree.scale = Vector2(0.58, 0.58)
		tree.position = Vector2(70.0 + index * (1120.0 / maxf(1, tree_count - 1)), GROUND_Y - 58.0)
		tree.modulate = TREE_TINTS[level_number - 1]
		tree.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tree_layer.add_child(tree)

	var plants_layer := _new_parallax_layer(Vector2(0.68, 0.0))
	for index in plant_count:
		var plant := Sprite2D.new()
		var plant_kind := index % 3
		if plant_kind == 0:
			plant.texture = SHRUB
			plant.scale = Vector2(0.62, 0.62)
		elif plant_kind == 1:
			plant.texture = GRASS
			plant.scale = Vector2(0.55, 0.55)
		else:
			plant.texture = FLOWERS
			plant.scale = Vector2(0.38, 0.38)
			_sway_sprites.append(plant)
		var x := 35.0 + index * (1190.0 / maxf(1, plant_count - 1))
		plant.position = Vector2(x, GROUND_Y - plant.texture.get_height() * plant.scale.y * 0.5)
		plant.modulate = _plant_tint()
		plant.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		plants_layer.add_child(plant)


func _plant_tint() -> Color:
	match level_number:
		2:
			return Color("#78906a")
		4:
			return Color("#7d9360")
		5:
			return Color("#c5a366")
		_:
			return Color("#ffffff")


func _add_forest_props() -> void:
	var props_layer := _new_parallax_layer(Vector2(0.78, 0.0))
	_add_prop(props_layer, FENCE, 760.0, 0.55)
	_add_prop(props_layer, SIGN, 1090.0, 0.42)


func _add_deep_forest_props() -> void:
	var props_layer := _new_parallax_layer(Vector2(0.78, 0.0))
	_add_prop(props_layer, FENCE, 300.0, 0.5, Color("#85936a"))
	_add_prop(props_layer, STONE, 920.0, 0.48, Color("#9ba886"))
	_add_prop(props_layer, SIGN, 1120.0, 0.4, Color("#a3ae7d"))


func _add_swamp_water() -> void:
	var water_layer := _new_parallax_layer(Vector2(0.82, 0.0))
	var water := Polygon2D.new()
	water.polygon = PackedVector2Array([
		Vector2(0, 258), Vector2(150, 253), Vector2(310, 259), Vector2(470, 254),
		Vector2(640, 260), Vector2(800, 255), Vector2(960, 260), Vector2(1120, 254),
		Vector2(1280, 259), Vector2(1280, 300), Vector2(0, 300),
	])
	water.color = Color("#23767a", 0.94)
	water_layer.add_child(water)
	_water_shapes.append(water)

	for index in 6:
		var ripple := Line2D.new()
		var x := 45.0 + index * 205.0
		ripple.points = PackedVector2Array([Vector2(x, 267), Vector2(x + 32, 265), Vector2(x + 64, 267)])
		ripple.width = 3.0
		ripple.default_color = Color("#a2c78c", 0.72)
		ripple.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		water_layer.add_child(ripple)
		_water_ripples.append(ripple)


func _add_swamp_dead_trees() -> void:
	var dead_tree_layer := _new_parallax_layer(Vector2(0.42, 0.0))
	for index in 4:
		var tree := Node2D.new()
		tree.position = Vector2(170.0 + index * 340.0, GROUND_Y - 4.0)
		tree.scale = Vector2.ONE * (0.9 + float(index % 2) * 0.16)
		dead_tree_layer.add_child(tree)
		_add_dead_tree_shapes(tree, index)


func _add_swamp_reeds() -> void:
	var reeds_layer := _new_parallax_layer(Vector2(0.74, 0.0))
	for index in 6:
		var reed := Sprite2D.new()
		reed.texture = GRASS
		reed.scale = Vector2(0.75, 0.75)
		reed.position = Vector2(90.0 + index * 205.0, GROUND_Y - 19.0)
		reed.modulate = Color("#8da26a")
		reed.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		reeds_layer.add_child(reed)
		_sway_sprites.append(reed)


func _add_dead_tree_shapes(parent: Node2D, variant: int) -> void:
	var bark := Color("#403a38") if variant % 2 == 0 else Color("#4b4137")
	var trunk := Polygon2D.new()
	trunk.polygon = PackedVector2Array([
		Vector2(-10, 4), Vector2(9, 4), Vector2(7, -34), Vector2(12, -60),
		Vector2(5, -81), Vector2(3, -114), Vector2(-4, -111), Vector2(-5, -83),
		Vector2(-13, -65), Vector2(-6, -40),
	])
	trunk.color = bark
	parent.add_child(trunk)

	var left_branch := Polygon2D.new()
	left_branch.polygon = PackedVector2Array([
		Vector2(-6, -57), Vector2(-22, -75), Vector2(-39, -82), Vector2(-43, -77),
		Vector2(-25, -68), Vector2(-5, -43),
	])
	left_branch.color = bark
	parent.add_child(left_branch)

	var right_branch := Polygon2D.new()
	right_branch.polygon = PackedVector2Array([
		Vector2(3, -76), Vector2(20, -93), Vector2(35, -101), Vector2(39, -96),
		Vector2(22, -84), Vector2(5, -58),
	])
	right_branch.color = bark
	parent.add_child(right_branch)


func _add_cave_layers() -> void:
	var rock_layer := _new_parallax_layer(Vector2(0.28, 0.0))
	for index in 8:
		var stalactite := Polygon2D.new()
		var width := 28.0 + float(index % 3) * 8.0
		var length := 35.0 + float((index * 17) % 42)
		stalactite.polygon = PackedVector2Array([
			Vector2(-width * 0.5, 0), Vector2(width * 0.5, 0),
			Vector2(width * 0.22, length * 0.62), Vector2(0, length),
			Vector2(-width * 0.18, length * 0.55),
		])
		stalactite.position = Vector2(70.0 + index * 165.0, 0)
		stalactite.color = Color("#272a49") if index % 2 == 0 else Color("#373456")
		rock_layer.add_child(stalactite)

	var lower_rocks := _new_parallax_layer(Vector2(0.48, 0.0))
	for index in 7:
		var rock := Sprite2D.new()
		rock.texture = CAVE_ROCK if index % 2 == 0 else CAVE_ROCK_TOP
		rock.position = Vector2(80.0 + index * 185.0, GROUND_Y - 28.0)
		rock.scale = Vector2(0.54, 0.54)
		rock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lower_rocks.add_child(rock)

	var crystal_layer := _new_parallax_layer(Vector2(0.62, 0.0))
	for index in 7:
		var x := 110.0 + index * 180.0
		var hue := Color("#6fe7ff") if index % 2 == 0 else Color("#b17bff")
		_add_crystal(crystal_layer, Vector2(x, 260.0 - float(index % 3) * 8.0), hue, 0.8 + float(index % 2) * 0.25)


func _add_crystal(parent: Node2D, at: Vector2, hue: Color, crystal_scale: float) -> void:
	var crystal_group := Node2D.new()
	crystal_group.position = at
	crystal_group.scale = Vector2.ONE * crystal_scale
	parent.add_child(crystal_group)

	var glow := Polygon2D.new()
	glow.polygon = PackedVector2Array([
		Vector2(0, -35), Vector2(22, -4), Vector2(0, 35), Vector2(-22, -4),
	])
	glow.color = Color(hue, 0.18)
	crystal_group.add_child(glow)
	_glow_shapes.append(glow)

	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([
		Vector2(0, -28), Vector2(11, -7), Vector2(8, 18),
		Vector2(0, 25), Vector2(-9, 17), Vector2(-11, -7),
	])
	body.color = hue
	crystal_group.add_child(body)

	var highlight := Polygon2D.new()
	highlight.polygon = PackedVector2Array([
		Vector2(-2, -21), Vector2(3, -8), Vector2(-2, 2), Vector2(-6, -8),
	])
	highlight.color = Color("#efffff", 0.78)
	crystal_group.add_child(highlight)


func _add_ancient_grove_props() -> void:
	var props_layer := _new_parallax_layer(Vector2(0.78, 0.0))
	_add_prop(props_layer, STONE, 170.0, 0.52, Color("#c3ad80"))
	_add_prop(props_layer, ARCH, 465.0, 0.48, Color("#d3bf91"))
	_add_prop(props_layer, BRIDGE, 740.0, 0.48, Color("#d0ad70"))
	_add_prop(props_layer, TORCH, 1040.0, 0.46, Color("#ffd996"))


func _add_prop(parent: Node2D, texture: Texture2D, x: float, scale: float, tint: Color = Color.WHITE) -> void:
	var prop := Sprite2D.new()
	prop.texture = texture
	prop.scale = Vector2.ONE * scale
	prop.position = Vector2(x, GROUND_Y - texture.get_height() * scale * 0.5)
	prop.modulate = tint
	prop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(prop)


func attach_ambient_particles(camera: Camera2D) -> void:
	var particles := CPUParticles2D.new()
	particles.name = "AmbientParticles"
	particles.amount = 14
	particles.lifetime = 6.0
	particles.preprocess = 2.0
	particles.local_coords = true
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(330, 170)
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.gravity = Vector2(0, -3)
	particles.initial_velocity_min = 2.0
	particles.initial_velocity_max = 10.0
	particles.scale_amount_min = 0.55
	particles.scale_amount_max = 1.1
	particles.color = PARTICLE_COLORS[level_number - 1]
	particles.texture = VISUAL_EFFECTS.make_pixel_sparkle_texture()
	particles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	camera.add_child(particles)
