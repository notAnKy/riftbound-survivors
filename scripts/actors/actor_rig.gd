class_name ActorRig
extends Node2D

# The puppet every slime is made of: a shadow, a body and a face.
#
# There are no animation frames. A slime gets about by hopping -- it squashes,
# springs, hangs and lands -- and the whole of that is one clock and a bit of
# stretch. The clock is also what moves the enemies: they only cover ground
# while they are off it (see `drive`), which is what makes them look like they
# weigh something instead of sliding about.
#
# The clock starts somewhere random. A crowd hopping in unison reads as one
# machine, which is worse than a crowd not hopping at all.

# From the middle of the slime to the floor, in units of `size`, and where the
# floor is on the canvas the art was drawn on. See FRAME in tests/draw_actors.gd.
const GROUND := 0.217
const ART_GROUND := 260.0 / 300.0 - 0.5
# Half the width of a plain slime, same units.
const HALF_WIDTH := 0.293
# The share of a hop spent on the floor.
const PLANT := 0.30
const SPAWN_TIME := 0.32
# Redrawn a few times a second, never quite the same, like a flip book.
const BOIL_RATE := 7.0

static var _flash: ShaderMaterial = null
static var _shadow: Texture2D = null
static var _hurt: Texture2D = null
static var _sleep: Texture2D = null
# The colour of a shadow in this world. Set by the arena.
static var shade := Color("76ab4e")

var body: Texture2D
var face: Texture2D
# World pixels across the whole canvas.
var size := 108.0
# Hovers instead of hopping.
var floats := false
var tint := Color.WHITE
# Eyes shut, for somebody who cannot be woken yet.
var asleep := false

var facing := 1.0
var turn := 1.0
var look := Vector2.ZERO
var gaze := Vector2.ZERO
var moving := 0.0
var lean := 0.0
# 0..1 through a hop. Below PLANT it is on the floor.
var hop := 0.0
var clock := 0.0
var punch := 0.0
var wince := 0.0
var flash := 0.0
var flash_rest := 0.0
var spawn := 1.0
# Slow uniform pulse, for something visibly about to go off.
var swell := 0.0
# -1 crouched, +1 stretched. Set by whoever is telegraphing.
var stance := 0.0
var stance_now := 0.0
# A lunge: the body thrown somewhere, springing back.
var jab := Vector2.ZERO
# Off the floor for a reason of its own, in world pixels. The stomp uses it.
var lift := 0.0
var blink_in := 2.0
var blink := 0.0
# Hops a second, and how high each one is.
var rate := 2.4
var bounce := 0.16
var boil := Vector3.ZERO
var boil_in := 0.0
var shadow_node := Sprite2D.new()

# Landed from a hop.
signal stepped(at: Vector2)

static func shadow_texture() -> Texture2D:
	if _shadow == null: _shadow = load("res://assets/sprites/shadow.png")
	return _shadow

func _ready() -> void:
	if _flash == null:
		_flash = ShaderMaterial.new()
		_flash.shader = load("res://shaders/flash.gdshader")
		_hurt = load("res://assets/sprites/face_hurt.png")
		_sleep = load("res://assets/sprites/face_sleep.png")
	shadow_node.texture = shadow_texture()
	# Under every slime, not just under this one, or a crowd shades itself.
	shadow_node.z_index = -7
	add_child(shadow_node)
	hop = randf()
	clock = randf() * TAU
	blink_in = randf_range(0.5, 4.0)

func setup(id: String, pixels: float, pops_in: bool = false) -> void:
	body = load("res://assets/sprites/%s.png" % id)
	var face_path := "res://assets/sprites/%s_face.png" % id
	face = load(face_path) if ResourceLoader.exists(face_path) else null
	size = pixels
	spawn = 0.0 if pops_in else 1.0
	queue_redraw()

func hit(power: float = 1.0) -> void:
	punch = maxf(punch, power)
	if power > 0.5: wince = 0.24
	# A blink, then a rest. Six weapons on one boss is a hit every frame, and
	# without the gap it spends the whole fight as a white cut-out.
	if flash_rest > 0.0: return
	flash = 0.06 if power > 0.5 else 0.04
	flash_rest = 0.15 if power > 0.5 else 0.34

func face_toward(x: float) -> void:
	if absf(x) > 0.08: facing = signf(x)

# What to multiply a walk by so that the ground is covered in the air. Averages
# one over a whole hop, so nothing arrives sooner or later than it used to.
func drive() -> float:
	if floats: return 1.0
	return 0.12 if hop < PLANT else (1.0 - 0.12 * PLANT) / (1.0 - PLANT)

func airborne() -> bool:
	return floats or hop >= PLANT

func tick(delta: float, velocity: Vector2, top_speed: float, wants_to_move: bool = true) -> void:
	# How fast it means to go, with the hop taken back out. Judged on the crawl it
	# is reduced to between hops, a slime decides it has stopped and never takes off.
	var want := clampf(velocity.length() / maxf(top_speed * drive(), 1.0), 0.0, 1.3) if wants_to_move else 0.0
	moving = lerpf(moving, want, 1.0 - exp(-delta * 14.0))
	spawn = minf(1.0, spawn + delta / SPAWN_TIME)
	punch = maxf(0.0, punch - delta * 6.5)
	wince = maxf(0.0, wince - delta)
	flash = maxf(0.0, flash - delta)
	flash_rest = maxf(0.0, flash_rest - delta)
	clock += delta
	jab = jab.lerp(Vector2.ZERO, 1.0 - exp(-delta * 11.0))
	stance_now = lerpf(stance_now, stance, 1.0 - exp(-delta * 16.0))
	# Turning squeezes through zero width instead of snapping, like a paper doll.
	turn = move_toward(turn, facing, delta * 13.0)
	lean = lerpf(lean, clampf(velocity.x / maxf(top_speed, 1.0), -1.2, 1.2) * 0.13, 1.0 - exp(-delta * 10.0))
	gaze = gaze.lerp(look, 1.0 - exp(-delta * 9.0))
	# A hop that has begun is always finished; a new one needs a reason.
	if moving > 0.12 or hop >= PLANT:
		hop += delta * rate
		if hop >= 1.0:
			hop = fmod(hop, 1.0)
			stepped.emit(position)
	else: hop = move_toward(hop, 0.0, delta * 2.0)
	boil_in -= delta
	if boil_in <= 0.0:
		boil_in = 1.0 / BOIL_RATE
		boil = Vector3(randf_range(-0.010, 0.010), randf_range(-0.010, 0.010), randf_range(-0.011, 0.011))
	blink_in -= delta
	if blink_in <= 0.0:
		blink = 1.0
		blink_in = randf_range(1.6, 5.0)
	blink = maxf(0.0, blink - delta * 7.5)
	material = _flash if flash > 0.0 else null
	queue_redraw()

func height() -> float:
	if floats: return size * (0.10 + sin(clock * 2.6) * 0.035)
	if hop < PLANT: return lift
	return lift + sin((hop - PLANT) / (1.0 - PLANT) * PI) * size * bounce * clampf(moving * 1.4, 0.35, 1.0)

func _draw() -> void:
	if body == null: return
	var ground := size * GROUND
	var rise := height()
	# Tall leaving the floor and coming back to it, round at the top, flat on it.
	var stretch := 0.0
	if not floats:
		if hop < PLANT: stretch = -0.20 * sin(hop / PLANT * PI) * clampf(moving * 1.3, 0.0, 1.0)
		else: stretch = (0.17 * absf(cos((hop - PLANT) / (1.0 - PLANT) * PI)) - 0.04) * clampf(moving * 1.3, 0.3, 1.0)
	stretch += sin(clock * 3.0) * 0.030 * (1.0 - clampf(moving, 0.0, 1.0)) + stance_now * 0.26
	# Arrival overshoots, so a spawn lands rather than fades up.
	var pop := 1.0
	if spawn < 1.0:
		var t := spawn - 1.0
		pop = 1.0 + 2.7 * t * t * t + 1.7 * t * t
	var beat := 1.0 + sin(clock * 7.0) * swell
	var sx := (1.0 - stretch * 0.85) * (1.0 + punch * 0.26) * beat + boil.x
	var sy := (1.0 + stretch) * (1.0 - punch * 0.22) * beat + boil.y
	# Smaller the higher it goes, but always there: it is what says where it will land.
	var small := maxf(0.02, maxf(0.52, 1.0 - rise / size * 1.1) * pop)
	shadow_node.modulate = shade
	shadow_node.position = Vector2(size * 0.02, ground)
	shadow_node.scale = Vector2(size * HALF_WIDTH * 2.0 * sx, size * 0.17) / 236.0 * small * 1.08
	# Pivoted on the ground, so squash presses into the floor.
	var flip := turn if absf(turn) > 0.18 else 0.18 * (1.0 if facing >= 0.0 else -1.0)
	draw_set_transform(Vector2(0, ground - rise) + jab, lean + boil.z, Vector2(flip * sx, sy) * pop)
	var top := -size * 0.5 - size * ART_GROUND
	draw_texture_rect(body, Rect2(-size * 0.5, top, size, size), false, tint)
	if face == null: return
	# In the flipped space, looking left is still looking forward.
	var slide := Vector2(gaze.x * signf(flip), gaze.y) * size * 0.026
	if wince > 0.0 or asleep:
		draw_texture_rect(_sleep if asleep else _hurt, Rect2(Vector2(-size * 0.5, top) + slide, Vector2(size, size)), false, tint)
	else:
		var shut := 1.0 - sin(blink * PI) * 0.9 if blink > 0.0 else 1.0
		# Eyes sit a fifth of the way up the slime; that is where a blink closes.
		var eye := -size * 0.165
		draw_texture_rect(face, Rect2(-size * 0.5 + slide.x, eye + (top - eye) * shut + slide.y, size, size * shut), false, tint)
	draw_set_transform(Vector2.ZERO)
