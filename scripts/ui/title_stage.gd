class_name TitleStage
extends Node2D

# The place behind the menus. It is the same world as the game, made of the same
# trees and the same slimes, on the last quiet night anybody gets: a fire with
# everybody round it on the title, the camp you pick from, and the stretch of
# road the market stall is parked on.

const FIRE := Vector2(1370, 790)
const HERO := Vector2(1370, 950)
const HORIZON := 520.0
const SKIES := [Color("52272e"), Color("6b2f27"), Color("2c3448"), Color("3b1518")]
# Round the fire, back to front.
const SEATS := [Vector2(1150, 690), Vector2(1370, 640), Vector2(1590, 690), Vector2(1080, 835), Vector2(1660, 835)]
const FOLK := 236.0
# [prop, foot, size]. One wood for every world; `swap` dresses it.
const PLANTING := [
	["tall", Vector2(-10, 560), 1.5], ["tall", Vector2(150, 540), 1.3], ["tall", Vector2(330, 552), 1.4], ["tall", Vector2(520, 535), 1.25], ["tall", Vector2(690, 548), 1.4],
	["tall", Vector2(870, 536), 1.3], ["tall", Vector2(1040, 556), 1.45], ["tall", Vector2(1230, 536), 1.25], ["tall", Vector2(1400, 546), 1.35], ["tall", Vector2(1570, 538), 1.3],
	["tall", Vector2(1740, 556), 1.45], ["tall", Vector2(1910, 545), 1.4],
	["tall", Vector2(-20, 760), 1.9], ["low", Vector2(130, 690), 1.2], ["low", Vector2(1800, 700), 1.2], ["tall", Vector2(1935, 790), 1.9],
	["loose", Vector2(700, 760), 1.0], ["loose", Vector2(860, 900), 1.1], ["loose", Vector2(960, 700), 0.9], ["loose", Vector2(1780, 960), 1.1], ["loose", Vector2(760, 1010), 1.2],
	["loose", Vector2(1540, 1020), 1.0], ["loose", Vector2(1140, 1030), 1.1], ["loose", Vector2(620, 900), 1.0], ["loose", Vector2(1850, 880), 1.0], ["loose", Vector2(960, 1050), 1.0],
	["low", Vector2(20, 1060), 1.5], ["low", Vector2(1900, 1070), 1.6],
]

var back := Node2D.new()
var folk := Node2D.new()
var litter := Node2D.new()
var fire := Node2D.new()
var planted := Node2D.new()
# The market, behind the shopkeeper and in front of them.
var stall := Node2D.new()
var counter := Node2D.new()
var wide_stall := false
var heroes: Array[ActorRig] = []
var keeper := ActorRig.new()
var weapon := Sprite2D.new()
var weapon_id := ""
var clock := 0.0
var world := -1
var mode := "title"
var chosen := 0
var known: Array = [0]

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	back.draw.connect(draw_back)
	fire.draw.connect(draw_fire)
	fire.position = FIRE
	folk.y_sort_enabled = true
	planted.y_sort_enabled = true
	stall.draw.connect(draw_stall)
	counter.draw.connect(draw_counter)
	for node in [back, litter, folk, stall]: add_child(node)
	folk.add_child(planted)
	folk.add_child(fire)
	for i in range(CharacterCatalog.all().size()):
		var rig := make_rig()
		rig.setup(String(CharacterCatalog.get_character(i).texture), FOLK)
		rig.position = SEATS[mini(i, SEATS.size() - 1)]
		heroes.append(rig)
	keeper = make_rig()
	folk.remove_child(keeper)
	add_child(keeper)
	keeper.setup("e_marauder", 262.0)
	add_child(counter)
	weapon.z_index = 1
	folk.add_child(weapon)

func make_rig() -> ActorRig:
	var rig := ActorRig.new()
	folk.add_child(rig)
	# The arena keeps shadows on a layer of their own; here there is only this.
	rig.shadow_node.z_index = 0
	rig.shadow_node.show_behind_parent = true
	return rig

func plant(index: int) -> void:
	if index == world: return
	world = index
	for old in planted.get_children() + litter.get_children(): old.queue_free()
	var def: Dictionary = Arena.BIOMES[index]
	var rng := RandomNumberGenerator.new()
	rng.seed = 41 + index
	for entry in PLANTING:
		var id: String
		match String(entry[0]):
			"tall": id = def.tall[rng.randi_range(0, def.tall.size() - 1)]
			"low": id = def.low[rng.randi_range(0, def.low.size() - 1)]
			_: id = Arena.pick(def.loose, rng)
		var sprite := Sprite2D.new()
		var tex := Arena.prop_texture(id)
		var pixel := float(entry[2]) * Arena.PROP_CANVAS / float(tex.get_width())
		sprite.texture = tex
		sprite.scale = Vector2.ONE * pixel
		sprite.position = entry[1]
		sprite.offset = Vector2(0, -Arena.PROP_FOOT * float(tex.get_width()))
		sprite.flip_h = rng.randf() < 0.5
		planted.add_child(sprite)
		if not Arena.SHADOWS.has(id): continue
		var shadow := Sprite2D.new()
		shadow.texture = ActorRig.shadow_texture()
		shadow.modulate = def.shade
		shadow.scale = Vector2(float(Arena.SHADOWS[id]) * 2.0, float(Arena.SHADOWS[id]) * 0.6) * float(entry[2]) / 236.0
		shadow.position = Vector2(entry[1]) + Vector2(6, 3)
		litter.add_child(shadow)
	back.queue_redraw()

func dress(state: String, character: int, unlocked: Array, gun: String, biome: int) -> void:
	if mode != state: back.queue_redraw()
	mode = state
	chosen = character
	known = unlocked
	plant(biome)
	ActorRig.shade = Arena.BIOMES[world].shade
	if gun != weapon_id:
		weapon_id = gun
		weapon.texture = Icons.texture(Icons.WEAPON_PATH % gun)

# Where somebody ought to be standing on this screen.
func place_for(index: int) -> Vector2:
	if mode == "armory": return UiLayout.hero_spot(index)
	if index == chosen: return HERO
	return SEATS[index if index < chosen else index - 1]

func _process(delta: float) -> void:
	if not visible: return
	clock += delta
	var out := mode in ["title", "armory"]
	position.y = lerpf(position.y, -UiLayout.CAMP_PAN if mode == "armory" else 0.0, 1.0 - exp(-delta * 7.0))
	stall.visible = mode == "shop"
	counter.visible = stall.visible
	fire.visible = mode == "title"
	fire.queue_redraw()
	var mouse := get_viewport().get_mouse_position() - position
	for i in range(heroes.size()):
		var rig := heroes[i]
		rig.visible = out
		if not out: continue
		var lead := i == chosen
		rig.size = lerpf(rig.size, (300.0 if lead else FOLK) if mode == "title" else (276.0 if lead else 236.0), 1.0 - exp(-delta * 9.0))
		# They walk there. Hopping, naturally.
		var way := place_for(i) - rig.position
		var stride := way.limit_length(720.0)
		if way.length() > 6.0: rig.position += stride * minf(1.0, delta * 5.0) * (rig.drive() if way.length() > 60.0 else 1.0)
		var awake: bool = i in known
		rig.asleep = not awake
		rig.tint = Color.WHITE if awake else Color(0.34, 0.31, 0.37)
		if way.length() > 30.0:
			rig.face_toward(way.x)
			rig.look = Vector2.ZERO
		elif lead or mode == "armory":
			rig.face_toward(mouse.x - rig.position.x if absf(mouse.x - rig.position.x) > 90.0 else 0.0)
			rig.look = ((mouse - rig.position) / 500.0).limit_length(1.0)
		else:
			rig.face_toward(FIRE.x - rig.position.x)
			rig.look = Vector2(0.6 * signf(FIRE.x - rig.position.x), 0.4)
		# The one you picked is pleased about it.
		rig.rate = 2.0
		rig.bounce = 0.16
		var cheer := Vector2(80, 0) if lead and mode == "armory" else Vector2.ZERO
		rig.tick(delta, stride if way.length() > 30.0 else cheer, 160.0)
		if cheer != Vector2.ZERO: rig.lean = 0.0
	keeper.visible = mode == "shop" and not wide_stall
	if keeper.visible:
		keeper.position = UiLayout.KEEPER
		keeper.look = ((mouse - keeper.position) / 600.0).limit_length(1.0)
		keeper.face_toward(1.0)
		keeper.tick(delta, Vector2.ZERO, 100.0)
	weapon.visible = out and weapon.texture != null
	if weapon.visible:
		var rig := heroes[clampi(chosen, 0, heroes.size() - 1)]
		var side := 1.0 if rig.turn >= 0.0 else -1.0
		weapon.scale = Vector2.ONE * rig.size * 0.36 / float(weapon.texture.get_width())
		weapon.position = rig.position + Vector2(rig.size * 0.36 * side, rig.size * 0.08 - rig.height() * 0.8 + sin(clock * 2.6) * 4.0)
		weapon.rotation = -0.18 * side
		weapon.flip_h = side < 0.0

func hill(y: float, tall: float, wide: float, shift: float, fill: Color) -> void:
	var points := PackedVector2Array()
	for i in range(65):
		var x := 1920.0 * float(i) / 64.0
		points.append(Vector2(x, y - tall * (0.5 + 0.5 * sin(x / wide + shift)) - tall * 0.25 * sin(x / wide * 2.3 + shift * 2.0)))
	var ink := points.duplicate()
	points.append(Vector2(1920, 1400))
	points.append(Vector2(0, 1400))
	back.draw_colored_polygon(points, fill)
	back.draw_polyline(ink, Paint.INK, 5.0, true)

func blob(at: Vector2, size: Vector2, fill: Color, ink: float = 0.0) -> void:
	var points := PackedVector2Array()
	for i in range(41):
		var a := TAU * float(i) / 40.0
		points.append(at + Vector2(cos(a) * size.x, sin(a) * size.y) * (1.0 + 0.07 * sin(a * 3.0 + at.x) + 0.04 * sin(a * 7.0)))
	back.draw_colored_polygon(points.slice(0, 40), fill)
	if ink > 0.0: back.draw_polyline(points, Paint.INK, ink, true)

func cloud(at: Vector2, size: float) -> void:
	var smoke: Color = SKIES[world].darkened(0.38)
	for ink in [6.0, 0.0]:
		for puff in [Vector2(-1.1, 0.12), Vector2(-0.35, -0.28), Vector2(0.5, -0.12), Vector2(1.15, 0.16)]:
			back.draw_circle(at + puff * size, size * (0.5 if puff.x > -1.0 and puff.x < 1.0 else 0.34) + ink, Paint.INK if ink > 0.0 else smoke, true, -1.0, true)
		back.draw_rect(Rect2(at.x - size * 1.1, at.y - size * 0.16, size * 2.25, size * 0.62 + ink), Paint.INK if ink > 0.0 else smoke)

func draw_back() -> void:
	if world < 0: return
	var def: Dictionary = Arena.BIOMES[world]
	var sky: Color = SKIES[world]
	back.draw_rect(Rect2(0, -40, 1920, 1200), sky)
	back.draw_circle(Vector2(1500, 150), 82.0, Paint.INK, true, -1.0, true)
	back.draw_circle(Vector2(1500, 150), 77.0, Color("c93f2c"), true, -1.0, true)
	for pit in [[Vector2(-26, -20), 17.0], [Vector2(24, 8), 23.0], [Vector2(-12, 36), 11.0], [Vector2(30, -36), 9.0]]:
		back.draw_circle(Vector2(1500, 150) + pit[0], pit[1], Color("a02f24"), true, -1.0, true)
	cloud(Vector2(1120, 130), 74.0)
	cloud(Vector2(1610, 236), 50.0)
	cloud(Vector2(150, 250), 60.0)
	hill(470.0, 130.0, 310.0, 0.4, sky.lerp(def.patch_a, 0.45))
	hill(500.0, 80.0, 220.0, 2.2, sky.lerp(def.patch_a, 0.75))
	hill(HORIZON, 14.0, 160.0, 1.0, def.base)
	# As far as the fire reaches.
	if mode == "title":
		blob(Vector2(1370, 850), Vector2(470, 190), def.base.lerp(Paint.ORANGE, 0.16))
		blob(Vector2(1370, 850), Vector2(300, 118), def.base.lerp(Paint.ORANGE, 0.30))
	crows()
	blob(Vector2(480, 980), Vector2(420, 90), def.patch_a)
	blob(Vector2(760, 640), Vector2(240, 40), def.patch_a)
	blob(Vector2(1700, 640), Vector2(180, 34), def.patch_a)

# They know how this ends.
func crows() -> void:
	for at in [Vector2(1250, 250), Vector2(1310, 286), Vector2(1180, 300), Vector2(430, 372), Vector2(500, 340)]:
		var s := 15.0 + Cut.noise(int(at.x), 1) * 4.0
		back.draw_polyline(PackedVector2Array([at + Vector2(-s * 1.6, -s * 0.5), at + Vector2(-s * 0.7, -s * 0.75), at, at + Vector2(s * 0.7, -s * 0.8), at + Vector2(s * 1.6, -s * 0.4)]), Paint.INK, 6.0, true)

func draw_fire() -> void:
	fire.draw_set_transform(Vector2(0, 26), 0.0, Vector2(1.0, 0.36))
	fire.draw_circle(Vector2.ZERO, 104.0, ActorRig.shade, true, -1.0, true)
	fire.draw_set_transform(Vector2.ZERO)
	# Stones, back half first.
	for i in range(10):
		var a := PI + TAU * float(i) / 10.0
		if sin(a) < 0.0: stone(a)
	for side in [-1.0, 1.0]:
		var log := [Vector2(-62 * side, 30), Vector2(40 * side, -8)]
		fire.draw_line(log[0], log[1], Paint.INK, 30.0, true)
		for end in log: fire.draw_circle(end, 15.0, Paint.INK, true, -1.0, true)
		fire.draw_line(log[0], log[1], Paint.WOOD, 19.0, true)
		fire.draw_circle(log[0], 10.0, Paint.WOOD_LIGHT, true, -1.0, true)
	# Drawn a dozen times a second rather than sixty, like everything that boils.
	var beat := floorf(clock * 11.0)
	flame(Vector2(0, 14), 60.0, 132.0, beat, Paint.INK, 9.0)
	flame(Vector2(0, 14), 60.0, 132.0, beat, Paint.ORANGE, 0.0)
	flame(Vector2(0, 14), 38.0, 84.0, beat + 3.0, Paint.YELLOW, 0.0)
	flame(Vector2(0, 14), 18.0, 42.0, beat + 7.0, Paint.WHITE, 0.0)
	for i in range(10):
		var a := PI + TAU * float(i) / 10.0
		if sin(a) >= 0.0: stone(a)
	for i in range(5):
		var t := fposmod(clock * 0.35 + float(i) * 0.2, 1.0)
		fire.draw_circle(Vector2(sin(t * 7.0 + float(i) * 2.0) * 34.0, -90.0 - t * 230.0), 6.0 * (1.0 - t), Paint.ORANGE, true, -1.0, true)

func stone(a: float) -> void:
	var at := Vector2(cos(a) * 88.0, 24.0 + sin(a) * 32.0)
	fire.draw_circle(at, 21.0, Paint.INK, true, -1.0, true)
	fire.draw_circle(at, 16.0, Color("6d6670"), true, -1.0, true)
	fire.draw_circle(at + Vector2(-4, -5), 6.0, Color("8d8590"), true, -1.0, true)

func flame(at: Vector2, wide: float, tall: float, beat: float, fill: Color, grow: float) -> void:
	var points := PackedVector2Array()
	var steps := 14
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var x := lerpf(-1.0, 1.0, t)
		var tongue := (0.55 + 0.45 * sin(t * PI)) * (0.72 + 0.28 * sin(float(i) * 2.4 + beat * 1.9))
		var y := -tall * tongue * (1.0 - pow(absf(x), 2.6))
		points.append(at + Vector2(x * (wide + grow) + sin(beat * 1.3 + t * 5.0) * 5.0, y - grow))
	points.append(at + Vector2(wide * 0.6, 14.0 + grow))
	points.append(at + Vector2(-wide * 0.6, 14.0 + grow))
	if Geometry2D.triangulate_polygon(points).size() > 0: fire.draw_colored_polygon(points, fill)

# --- the market --------------------------------------------------------------

func stall_span() -> Vector2:
	return Vector2(16, 1904) if wide_stall else Vector2(16, 1470)

func draw_stall() -> void:
	var span := stall_span()
	var wide := span.y - span.x
	for x in [span.x + 18.0, span.y - 46.0]: Cut.plank(stall, Rect2(x, 40, 28, 1060), Paint.WOOD_DARK, int(x), 0.0, 0.0, false)
	# Boards at the back, so what is for sale has something to hang on.
	for i in range(5):
		Cut.plank(stall, Rect2(span.x + 34.0, 112.0 + float(i) * 104.0, wide - 68.0, 104.0), Color("4a3428") if i % 2 == 0 else Color("443024"), 5 + i, 0.0)

func draw_counter() -> void:
	var span := stall_span()
	var wide := span.y - span.x
	if not wide_stall:
		Cut.plank(counter, Rect2(span.x - 4.0, 640, wide + 8.0, 30), Paint.WOOD_LIGHT, 3, 10.0)
		Cut.plank(counter, Rect2(span.x + 10.0, 684, wide - 20.0, 410), Paint.WOOD, 8, 0.0)
	else: Cut.plank(counter, Rect2(span.x + 10.0, 834, wide - 20.0, 260), Paint.WOOD, 8, 0.0)
	Cut.awning(counter, Rect2(span.x - 12.0, -24, wide + 24.0, 118), Color("8f2424"), Color("b8a888"))
