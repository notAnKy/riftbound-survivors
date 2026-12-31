class_name Arena
extends Node2D

# The island the run is fought on: a lit slab of ground hanging in the void.
#
# The ground is one shader over one quad, so it costs the same whatever size it
# is. The playfield is bigger than the screen and the camera follows the player
# across it -- it used to be squeezed down to fit, which is why everybody was
# the size of a postage stamp.
const BOUNDS := Rect2(0, 0, 2400, 1440)
const WALL_THICKNESS := 60.0
# How far past the walls the ground, its rim and its cliff are drawn.
const APRON := 420.0

# One look per five waves, so a run is a journey and a glance says how deep it
# has gone. `tall` stands up and sorts against the actors; `low` is ground cover.
const BIOMES := [
	{"name": "RIFT HOLLOW",
		"deep": Color("2a2145"), "mid": Color("372c5a"), "high": Color("31506a"), "lip": Color("5fc7bd"),
		"crack": Color("b14dff"), "cliff": Color("2a1a45"), "haze": Color("4d1f86"), "glow": Color("1a6b9e"),
		"tall": ["prop_shard", "prop_shroom", "prop_rock"], "low": ["prop_grass"], "leaf": Color.WHITE, "mote": Color("9ffcf0")},
	{"name": "EMBER WASTES",
		"deep": Color("3a1c2c"), "mid": Color("4f2734"), "high": Color("6b3a37"), "lip": Color("f0914f"),
		"crack": Color("ff6a1f"), "cliff": Color("33121f"), "haze": Color("7a1f35"), "glow": Color("a34a1c"),
		"tall": ["prop_ember", "prop_rock", "prop_bones"], "low": ["prop_grass", "prop_bones"], "leaf": Color("ff9a5c"), "mote": Color("ffb35c")},
	{"name": "FROZEN DEEP",
		"deep": Color("1c2c4f"), "mid": Color("274069"), "high": Color("3f6690"), "lip": Color("c6f1ff"),
		"crack": Color("3fb8ff"), "cliff": Color("14234a"), "haze": Color("1d3f8f"), "glow": Color("2a8fb0"),
		"tall": ["prop_ice", "prop_rock", "prop_ice"], "low": ["prop_grass"], "leaf": Color("a8e6ff"), "mote": Color("e4fbff")},
	{"name": "THE THRONE",
		"deep": Color("240f2c"), "mid": Color("36163d"), "high": Color("521d4c"), "lip": Color("ff5fa2"),
		"crack": Color("ff2e78"), "cliff": Color("1f0a26"), "haze": Color("7c1450"), "glow": Color("5a1a9c"),
		"tall": ["prop_bones", "prop_shard", "prop_ember"], "low": ["prop_bones", "prop_grass"], "leaf": Color("ff7ab8"), "mote": Color("ff8fc4")},
]

const PROP_SEED := 20260906
# Overridden by the quality preset. Nothing plays off the scatter -- props have
# no collision -- so a machine that struggles can drop it entirely.
static var prop_budget := 22

static var _noise: Texture2D = null
static var _cells: Texture2D = null
static var _sway: ShaderMaterial = null

var ground := Polygon2D.new()
var ground_mat := ShaderMaterial.new()
var sky := ColorRect.new()
var sky_mat := ShaderMaterial.new()
var sky_layer := CanvasLayer.new()
var props := Node2D.new()
var biome := -1
var built_for := -1
# Kicked up by a nova or a boss, and settles back to 1.
var energy := 1.0

# Shared by every shader that needs clouds or cracks, the title screen included.
static func noise_texture() -> Texture2D:
	if _noise == null: _noise = bake(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.012, 7, 4)
	return _noise

static func cell_texture() -> Texture2D:
	if _cells == null: _cells = bake(FastNoiseLite.TYPE_CELLULAR, 0.016, 21, 1)
	return _cells

static func bake(kind: int, frequency: float, noise_seed: int, octaves: int) -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = kind
	noise.frequency = frequency
	noise.seed = noise_seed
	noise.fractal_octaves = octaves
	if kind == FastNoiseLite.TYPE_CELLULAR:
		noise.fractal_type = FastNoiseLite.FRACTAL_NONE
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var image := noise.get_seamless_image(512, 512, false, false, 0.15, true)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _ready() -> void:
	z_index = -10
	sky_layer.layer = -10
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("noise_tex", noise_texture())
	sky.material = sky_mat
	sky.size = GameUI.SCREEN
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_layer.add_child(sky)
	add_child(sky_layer)
	var box := BOUNDS.grow(APRON)
	ground.polygon = PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	ground_mat.shader = load("res://shaders/ground.gdshader")
	ground_mat.set_shader_parameter("noise_tex", noise_texture())
	ground_mat.set_shader_parameter("cell_tex", cell_texture())
	ground_mat.set_shader_parameter("bounds", Vector4(BOUNDS.position.x, BOUNDS.position.y, BOUNDS.size.x, BOUNDS.size.y))
	ground.material = ground_mat
	add_child(ground)
	build_walls()
	# Sorted with the actors, not under them, so you can walk behind a crystal.
	props.name = "Props"
	props.y_sort_enabled = true
	get_parent().add_child.call_deferred(props)
	set_biome(0)

static func biome_for(round_number: int) -> int:
	return clampi(int((round_number - 1) / 5.0), 0, BIOMES.size() - 1)

func look() -> Dictionary:
	return BIOMES[maxi(0, biome)]

func set_biome(index: int) -> void:
	if index == biome and built_for == prop_budget: return
	biome = index
	built_for = prop_budget
	var def: Dictionary = BIOMES[biome]
	for key in ["deep", "mid", "high", "lip", "crack", "cliff"]: ground_mat.set_shader_parameter(key, def[key])
	for key in ["haze", "glow"]: sky_mat.set_shader_parameter(key, def[key])
	scatter_props()

func _process(delta: float) -> void:
	energy = lerpf(energy, 1.0, 1.0 - exp(-delta * 2.2))
	ground_mat.set_shader_parameter("energy", energy)

# Where the camera is, so the void can slide behind the island.
func track(at: Vector2) -> void:
	sky_mat.set_shader_parameter("cam", at)

func build_walls() -> void:
	var walls := StaticBody2D.new()
	walls.name = "Walls"
	walls.collision_layer = Layers.WORLD
	walls.collision_mask = 0
	add_child(walls)
	var t := WALL_THICKNESS
	for side in [
		Rect2(BOUNDS.position.x - t, BOUNDS.position.y - t, BOUNDS.size.x + t * 2.0, t),
		Rect2(BOUNDS.position.x - t, BOUNDS.end.y, BOUNDS.size.x + t * 2.0, t),
		Rect2(BOUNDS.position.x - t, BOUNDS.position.y, t, BOUNDS.size.y),
		Rect2(BOUNDS.end.x, BOUNDS.position.y, t, BOUNDS.size.y),
	]:
		var rect := RectangleShape2D.new()
		rect.size = side.size
		var shape := CollisionShape2D.new()
		shape.shape = rect
		shape.position = side.get_center()
		walls.add_child(shape)

# Seeded, so a biome looks the same every run. Clumped rather than sprinkled:
# ground cover gathers round the tall things, which is what stops a random
# scatter reading as a random scatter.
func scatter_props() -> void:
	for old in props.get_children(): old.queue_free()
	if prop_budget <= 0: return
	if _sway == null:
		_sway = ShaderMaterial.new()
		_sway.shader = load("res://shaders/sway.gdshader")
	var def: Dictionary = BIOMES[biome]
	var rng := RandomNumberGenerator.new()
	rng.seed = PROP_SEED + biome * 77
	var field := BOUNDS.grow(-40.0)
	var centre := BOUNDS.get_center()
	var taken: Array[Vector2] = []
	var guard := 0
	while taken.size() < prop_budget and guard < 600:
		guard += 1
		var spot := Vector2(rng.randf_range(field.position.x, field.end.x), rng.randf_range(field.position.y, field.end.y))
		if spot.distance_to(centre) < 240.0: continue
		if taken.any(func(other: Vector2) -> bool: return other.distance_to(spot) < 210.0): continue
		taken.append(spot)
		var tall: Array = def.tall
		add_prop(String(tall[rng.randi_range(0, tall.size() - 1)]), spot, rng.randf_range(0.32, 0.52), rng, def)
		for i in range(rng.randi_range(1, 4)):
			var low: Array = def.low
			add_prop(String(low[rng.randi_range(0, low.size() - 1)]), spot + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(34, 72), rng.randf_range(0.22, 0.36), rng, def)

func add_prop(id: String, at: Vector2, size: float, rng: RandomNumberGenerator, def: Dictionary) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/sprites/%s.png" % id)
	# Anchored at its foot, so it sorts by where it stands.
	sprite.offset = Vector2(0, -84)
	sprite.position = at
	sprite.flip_h = rng.randf() < 0.5
	sprite.scale = Vector2.ONE * size
	if id == "prop_grass": sprite.modulate = def.leaf
	# Knocked back towards the ground, so scenery never competes with a threat.
	sprite.self_modulate = Color(0.78, 0.76, 0.84)
	if id in ["prop_grass", "prop_shroom"]: sprite.material = _sway
	else:
		var shade := Sprite2D.new()
		shade.texture = load("res://assets/sprites/shadow.png")
		shade.scale = Vector2(0.75, 0.26)
		shade.show_behind_parent = true
		sprite.add_child(shade)
	props.add_child(sprite)
