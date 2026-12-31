class_name Arena
extends Node2D

# The clearing a run is fought in. Four worlds, five waves each.
#
# The floor is one shader over one quad. What makes it a place is what stands on
# it: the far side of every wall is packed with trees, cliffs, drifts or lava,
# and the trees and rocks inside it are solid, so they are something to put
# between yourself and a crowd. Shots fly over them; only bodies walk round.
const BOUNDS := Rect2(0, 0, 2400, 1440)
const WALL_THICKNESS := 60.0
# How far past the walls the ground is painted.
const APRON := 640.0

# `floor` colours are flat tones. `shade` is the colour of every shadow in that
# world: an opaque, darker floor, so shadows never pile up into black where a
# crowd stands on top of itself.
#
# solid: id, collision radius, how often. loose: ground cover. rim: what lines
# the walls, tall ones behind, and `low` along the near side where tall things
# would hide the fight.
const BIOMES := [
	{"name": "SUNNY MEADOW", "edge": 0,
		"base": Color("93c866"), "patch_a": Color("8bc15e"), "patch_b": Color("9bce6e"),
		"wall": Color("4a8440"), "rim": Color("6aa84f"), "shade": Color("76ab4e"),
		"solid": [["tree", 20.0, 3], ["tree_b", 18.0, 2], ["rock", 42.0, 2], ["stump", 40.0, 2], ["bush", 0.0, 2]],
		"loose": [["tuft", 7], ["flower", 3], ["flower_b", 2], ["pebble", 2], ["shroom", 1]],
		"tall": ["tree", "tree_b", "tree", "tree_b", "bush"], "low": ["bush", "bush_b", "rock", "bush_b"],
		"slime": Color("b6e36a"), "air": "leaf", "mote": Color("b9e07f"), "ink": Color("4a8440")},
	{"name": "DUSTY CANYON", "edge": 1,
		"base": Color("f3cd80"), "patch_a": Color("eec676"), "patch_b": Color("f7d48b"),
		"wall": Color("c9694a"), "rim": Color("ee9a6b"), "shade": Color("dcab5b"),
		"solid": [["cactus", 20.0, 4], ["cactus_b", 36.0, 2], ["rock_d", 42.0, 3], ["cliff_b", 58.0, 1]],
		"loose": [["tuft_d", 6], ["pebble_d", 4], ["scrub", 3], ["skull", 1], ["bones", 1]],
		"tall": ["cliff", "cliff_b", "cliff", "cliff"], "low": ["rock_d", "cliff_b", "cactus_b", "rock_d"],
		"slime": Color("ff9a62"), "air": "dust", "mote": Color("fff0c8"), "ink": Color("ad5239")},
	{"name": "FROSTY PINES", "edge": 2,
		"base": Color("e3edf9"), "patch_a": Color("dae6f6"), "patch_b": Color("ecf3fd"),
		"wall": Color("b9cce8"), "rim": Color("ffffff"), "shade": Color("bccee8"),
		"solid": [["pine", 20.0, 4], ["pine_b", 18.0, 2], ["ice", 44.0, 2], ["rock_s", 42.0, 2], ["snowman", 34.0, 1]],
		"loose": [["tuft_s", 5], ["pebble_s", 3], ["mound_b", 2]],
		"tall": ["pine", "pine_b", "mound", "pine"], "low": ["mound", "mound_b", "rock_s", "mound"],
		"slime": Color("8ccbff"), "air": "snow", "mote": Color("ffffff"), "ink": Color("8fb0d8")},
	{"name": "MOUNT GRUMBLE", "edge": 3,
		"base": Color("9b7c80"), "patch_a": Color("94757a"), "patch_b": Color("a28286"),
		"wall": Color("fb8140"), "rim": Color("ffb355"), "shade": Color("7c6067"),
		"solid": [["spire_b", 50.0, 3], ["vent", 50.0, 2], ["snag", 18.0, 3], ["rock_v", 42.0, 3]],
		"loose": [["tuft_v", 4], ["pebble_v", 5], ["bones", 1], ["skull", 1]],
		"tall": ["spire", "spire_b", "spire"], "low": ["rock_v", "spire_b", "rock_v"],
		"slime": Color("ff7a6a"), "air": "ember", "mote": Color("ffb347"), "ink": Color("574450")},
]

const PROP_SEED := 20260906
# Prop art: 260 units across, standing on a line 230 down. See tests/draw_world.gd.
const PROP_CANVAS := 260.0
const PROP_FOOT := 230.0 / 260.0 - 0.5
# Slimes are sorted by their middle and props by their feet; this evens it out.
const SORT_LIFT := 22.0
# Set from the quality preset: how much ground cover to grow.
static var prop_budget := 22

static var _noise: Texture2D = null
static var _sway: ShaderMaterial = null

var ground := Polygon2D.new()
var ground_mat := ShaderMaterial.new()
var props := Node2D.new()
# Flat on the floor, under everybody.
var litter := Node2D.new()
var biome := -1
var built_for := -1
# Solid things: {at, radius, node, body, id, tall}
var solids: Array[Dictionary] = []
var tall_props: Array[Sprite2D] = []
# A boss has been through here.
var trampled := false

static func noise_texture() -> Texture2D:
	if _noise == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.010
		noise.seed = 7
		noise.fractal_octaves = 2
		var image := noise.get_seamless_image(512, 512, false, false, 0.15, true)
		image.generate_mipmaps()
		_noise = ImageTexture.create_from_image(image)
	return _noise

static func prop_texture(id: String) -> Texture2D:
	return load("res://assets/props/%s.png" % id) as Texture2D

func _ready() -> void:
	z_index = -10
	var box := BOUNDS.grow(APRON)
	ground.polygon = PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	ground_mat.shader = load("res://shaders/ground.gdshader")
	ground_mat.set_shader_parameter("noise_tex", noise_texture())
	ground_mat.set_shader_parameter("ink", Paint.INK)
	ground_mat.set_shader_parameter("bounds", Vector4(BOUNDS.position.x, BOUNDS.position.y, BOUNDS.size.x, BOUNDS.size.y))
	ground.material = ground_mat
	add_child(ground)
	add_child(litter)
	build_walls()
	# Sorted with the slimes, not under them, so you can walk behind a tree.
	props.name = "Props"
	props.y_sort_enabled = true
	get_parent().add_child.call_deferred(props)
	set_biome(0)

static func biome_for(round_number: int) -> int:
	return clampi(int((round_number - 1) / 5.0), 0, BIOMES.size() - 1)

func look() -> Dictionary:
	return BIOMES[maxi(0, biome)]

static func paint_ground(mat: ShaderMaterial, def: Dictionary) -> void:
	for key in ["base", "patch_a", "patch_b", "wall", "rim", "shade", "edge"]: mat.set_shader_parameter(key, def[key])

func set_biome(index: int) -> void:
	# The menus borrow this, so it is put back every time.
	ActorRig.shade = BIOMES[index].shade
	if index == biome and built_for == prop_budget and not trampled: return
	trampled = false
	biome = index
	built_for = prop_budget
	var def: Dictionary = BIOMES[biome]
	paint_ground(ground_mat, def)
	furnish()

# Everyone walking about: grass bends away from them, and a tree goes thin when
# somebody is behind it.
func track(walkers: Array, delta: float) -> void:
	if _sway != null:
		_sway.set_shader_parameter("walker_a", walkers[0] + Vector2(0, 18) if walkers.size() > 0 else Vector2(-9999, -9999))
		_sway.set_shader_parameter("walker_b", walkers[1] + Vector2(0, 18) if walkers.size() > 1 else Vector2(-9999, -9999))
	for sprite in tall_props:
		if not is_instance_valid(sprite): continue
		var want := 1.0
		for at in walkers:
			var off: Vector2 = at - sprite.position
			if absf(off.x) < 92.0 and off.y < 0.0 and off.y > -215.0: want = 0.42
		if sprite.modulate.a != want: sprite.modulate.a = move_toward(sprite.modulate.a, want, delta * 4.0)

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

# --- furniture ---------------------------------------------------------------

# Seeded, so a world is the same place every run and can be learned.
func furnish() -> void:
	for old in props.get_children() + litter.get_children(): old.queue_free()
	solids.clear()
	tall_props.clear()
	if _sway == null:
		_sway = ShaderMaterial.new()
		_sway.shader = load("res://shaders/sway.gdshader")
	var def: Dictionary = BIOMES[biome]
	var rng := RandomNumberGenerator.new()
	rng.seed = PROP_SEED + biome * 77
	plant_edge(def, rng)
	var bag: Array = []
	for entry in def.solid:
		for i in range(int(entry[2])): bag.append(entry)
	# One of each to begin with, then whatever comes out of the bag.
	var field := BOUNDS.grow(-170.0)
	var centre := BOUNDS.get_center()
	var taken: Array[Vector2] = []
	var guard := 0
	while taken.size() < SOLIDS and guard < 900:
		guard += 1
		var spot := Vector2(rng.randf_range(field.position.x, field.end.x), rng.randf_range(field.position.y, field.end.y))
		if spot.distance_to(centre) < 270.0: continue
		if taken.any(func(other: Vector2) -> bool: return other.distance_to(spot) < 330.0): continue
		var entry: Array = def.solid[taken.size()] if taken.size() < def.solid.size() else bag[rng.randi_range(0, bag.size() - 1)]
		taken.append(spot)
		place(String(entry[0]), spot, rng.randf_range(0.80, 0.92), rng, float(entry[1]))
		# Ground cover gathers round tall things, which is what stops a random
		# scatter reading as a random scatter.
		if prop_budget > 0:
			for i in range(rng.randi_range(2, 4)): place(pick(def.loose, rng), spot + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(62, 118), rng.randf_range(0.56, 0.78), rng)
	for i in range(prop_budget * 3):
		place(pick(def.loose, rng), Vector2(rng.randf_range(BOUNDS.position.x + 30, BOUNDS.end.x - 30), rng.randf_range(BOUNDS.position.y + 40, BOUNDS.end.y - 20)), rng.randf_range(0.50, 0.74), rng)

const SOLIDS := 13

static func pick(list: Array, rng: RandomNumberGenerator) -> String:
	var total := 0
	for entry in list: total += int(entry[1])
	var roll := rng.randi_range(0, total - 1)
	for entry in list:
		roll -= int(entry[1])
		if roll < 0: return String(entry[0])
	return String(list[0][0])

# Three ranks deep, so there is no far side to see.
func plant_edge(def: Dictionary, rng: RandomNumberGenerator) -> void:
	var lava: bool = int(def.edge) == 3
	var tall: Array = def.tall
	var low: Array = def.low
	for rank in range(3):
		if lava and rank == 1: continue
		var gap := (118.0 if not lava else 230.0) + 8.0 * rank
		var out := 14.0 + 92.0 * rank
		var x := BOUNDS.position.x - 260.0 + 50.0 * rank
		while x < BOUNDS.end.x + 260.0:
			place(tall[rng.randi_range(0, tall.size() - 1)], Vector2(x + rng.randf_range(-20, 20), BOUNDS.position.y - out + rng.randf_range(-12, 8)), rng.randf_range(0.86, 1.05), rng)
			# The near side: low things first, tall ones only where their tops
			# stay out of the field.
			if rank == 0: place(low[rng.randi_range(0, low.size() - 1)], Vector2(x + rng.randf_range(-20, 20), BOUNDS.end.y + 62.0 + rng.randf_range(-8, 14)), rng.randf_range(0.80, 0.95), rng)
			else: place(tall[rng.randi_range(0, tall.size() - 1)], Vector2(x + rng.randf_range(-20, 20), BOUNDS.end.y + 120.0 + 95.0 * rank), rng.randf_range(0.86, 1.05), rng)
			x += gap
		var y := BOUNDS.position.y + 60.0 + 40.0 * rank
		while y < BOUNDS.end.y + 30.0:
			for side in [-1.0, 1.0]:
				var edge := BOUNDS.position.x if side < 0.0 else BOUNDS.end.x
				var id: String = tall[rng.randi_range(0, tall.size() - 1)]
				var wide := 104.0 if id.begins_with("cliff") or id == "mound" else 72.0
				place(id, Vector2(edge + side * (out + wide * 0.62) + rng.randf_range(-10, 10), y + rng.randf_range(-16, 16)), rng.randf_range(0.86, 1.05), rng)
			y += gap * 0.86

const TALL := ["tree", "tree_b", "pine", "pine_b", "spire", "cactus", "cliff"]
const SWAYS := ["tuft", "tuft_d", "tuft_s", "tuft_v", "flower", "flower_b"]
const SHADOWS := {"tree": 74.0, "tree_b": 66.0, "pine": 60.0, "pine_b": 48.0, "bush": 66.0, "bush_b": 60.0, "rock": 62.0, "rock_d": 62.0, "rock_s": 62.0,
	"rock_v": 62.0, "stump": 62.0, "cactus": 40.0, "cactus_b": 52.0, "cliff": 110.0, "cliff_b": 82.0, "ice": 62.0, "snowman": 60.0, "mound": 104.0, "mound_b": 64.0,
	"spire": 80.0, "spire_b": 68.0, "vent": 70.0, "snag": 34.0, "skull": 52.0}

func place(id: String, at: Vector2, size: float, rng: RandomNumberGenerator, radius: float = 0.0) -> void:
	var sprite := Sprite2D.new()
	var tex := prop_texture(id)
	sprite.texture = tex
	var pixel := size * PROP_CANVAS / float(tex.get_width())
	sprite.scale = Vector2.ONE * pixel
	# Anchored at its foot, so it sorts by where it stands.
	sprite.position = at - Vector2(0, SORT_LIFT)
	sprite.offset = Vector2(0, -PROP_FOOT * float(tex.get_width()) + SORT_LIFT / pixel)
	sprite.flip_h = rng.randf() < 0.5
	if id in SWAYS: sprite.material = _sway
	if SHADOWS.has(id):
		var shadow := Sprite2D.new()
		shadow.texture = ActorRig.shadow_texture()
		shadow.modulate = BIOMES[biome].shade
		shadow.scale = Vector2(float(SHADOWS[id]) * 2.0, float(SHADOWS[id]) * 0.62) * size / 236.0
		shadow.position = at + Vector2(5, 3)
		litter.add_child(shadow)
	props.add_child(sprite)
	if id in TALL: tall_props.append(sprite)
	if radius <= 0.0: return
	var body := StaticBody2D.new()
	body.collision_layer = Layers.SCENERY
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius * size
	shape.shape = circle
	body.add_child(shape)
	# The slime's middle is above its foot, so the foot of the tree has to be too.
	body.position = at - Vector2(0, SORT_LIFT)
	add_child(body)
	sprite.tree_exiting.connect(body.queue_free)
	solids.append({"at": body.position, "radius": circle.radius, "node": sprite, "id": id})

# Moves a point out of whatever is standing on it.
func clear_of_solids(at: Vector2, room: float) -> Vector2:
	for solid in solids:
		var off: Vector2 = at - solid.at
		var need: float = solid.radius + room
		if off.length() < need: at = solid.at + (off.normalized() if off.length() > 1.0 else Vector2.RIGHT) * need
	return at

# Bosses do not go round. Returns what they walked through.
func trample(at: Vector2, radius: float) -> Array[Dictionary]:
	var broken: Array[Dictionary] = []
	for solid in solids:
		if at.distance_to(solid.at) < radius + solid.radius * 0.6: broken.append(solid)
	for solid in broken:
		trampled = true
		solids.erase(solid)
		tall_props.erase(solid.node)
		if is_instance_valid(solid.node): solid.node.queue_free()
	return broken
