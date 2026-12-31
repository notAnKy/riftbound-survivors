class_name ActorRig
extends Node2D

# The puppet every creature is made of: a shadow, two feet, a body and a face.
#
# There are no animation frames anywhere in this game. Life comes from moving
# those four pieces against each other -- the feet step, the body hops between
# them and leans into its run, the face slides toward whatever it is looking at
# and blinks. Each piece is one texture and a sine or two.
#
# The phase is seeded per actor. A crowd bobbing in unison reads as one machine,
# which is worse than a crowd not bobbing at all.

const GROUND := 84.0 / 256.0
const WALK_RATE := 13.0
const IDLE_RATE := 3.0
const SPAWN_TIME := 0.28

static var _flash: ShaderMaterial = null
static var _foot: Texture2D = null
static var _shadow: Texture2D = null

var body: Texture2D
var face: Texture2D
# World pixels across the whole 256px canvas.
var size := 108.0
var foot_tint := Color.WHITE
# No feet: hovers instead of walking.
var floats := false
var tint := Color.WHITE
# Drives the eyes of the things that glow. Above 1 it blooms.
var face_power := 1.0

var facing := 1.0
var turn := 1.0
var look := Vector2.ZERO
var gaze := Vector2.ZERO
var moving := 0.0
var lean := 0.0
var phase := 0.0
var punch := 0.0
var flash := 0.0
var flash_rest := 0.0
var spawn := 1.0
# Slow uniform pulse, for something visibly about to go off.
var swell := 0.0
# -1 crouched, +1 stretched. Set by whoever is telegraphing.
var stance := 0.0
var stance_now := 0.0
# A lunge: the body thrown somewhere the feet are not, springing back.
var jab := Vector2.ZERO
var blink_in := 2.0
var blink := 0.0
var rate := 1.0
var landed := false
var shadow_node := Sprite2D.new()

signal stepped(at: Vector2)

func _ready() -> void:
	if _flash == null:
		_flash = ShaderMaterial.new()
		_flash.shader = load("res://shaders/flash.gdshader")
		_foot = load("res://assets/sprites/foot.png")
		_shadow = load("res://assets/sprites/shadow.png")
	shadow_node.texture = _shadow
	# Under every actor, not just under this one, or a crowd shades itself.
	shadow_node.z_index = -7
	add_child(shadow_node)
	phase = randf() * TAU
	blink_in = randf_range(0.5, 4.0)

func setup(id: String, pixels: float, foot: Color, pops_in: bool = false) -> void:
	body = load("res://assets/sprites/%s.png" % id)
	var face_path := "res://assets/sprites/%s_face.png" % id
	face = load(face_path) if ResourceLoader.exists(face_path) else null
	size = pixels
	foot_tint = foot
	spawn = 0.0 if pops_in else 1.0
	queue_redraw()

func hit(power: float = 1.0) -> void:
	punch = maxf(punch, power)
	# A blink, then a rest. Six weapons on one boss is a hit every frame, and
	# without the gap it spends the whole fight as a white cut-out.
	if flash_rest > 0.0: return
	flash = 0.07 if power > 0.5 else 0.045
	flash_rest = 0.16 if power > 0.5 else 0.34

func face_toward(x: float) -> void:
	if absf(x) > 0.08: facing = signf(x)

func tick(delta: float, velocity: Vector2, top_speed: float) -> void:
	var want := clampf(velocity.length() / maxf(top_speed, 1.0), 0.0, 1.4)
	moving = lerpf(moving, want, 1.0 - exp(-delta * 14.0))
	spawn = minf(1.0, spawn + delta / SPAWN_TIME)
	punch = maxf(0.0, punch - delta * 6.5)
	flash = maxf(0.0, flash - delta)
	flash_rest = maxf(0.0, flash_rest - delta)
	jab = jab.lerp(Vector2.ZERO, 1.0 - exp(-delta * 11.0))
	stance_now = lerpf(stance_now, stance, 1.0 - exp(-delta * 16.0))
	# Turning squeezes through zero width instead of snapping, like a paper doll.
	turn = move_toward(turn, facing, delta * 13.0)
	lean = lerpf(lean, clampf(velocity.x / maxf(top_speed, 1.0), -1.2, 1.2) * 0.17, 1.0 - exp(-delta * 10.0))
	gaze = gaze.lerp(look, 1.0 - exp(-delta * 9.0))
	var before := sin(phase)
	phase += delta * lerpf(IDLE_RATE, WALK_RATE * rate, clampf(moving, 0.0, 1.0))
	if moving > 0.5 and signf(before) != signf(sin(phase)): stepped.emit(position)
	blink_in -= delta
	if blink_in <= 0.0:
		blink = 1.0
		blink_in = randf_range(1.6, 5.0)
	blink = maxf(0.0, blink - delta * 7.5)
	material = _flash if flash > 0.0 else null
	queue_redraw()

func _draw() -> void:
	if body == null: return
	var walk := clampf(moving, 0.0, 1.0)
	var ground := size * GROUND
	var hop := absf(sin(phase)) * walk
	var breath := sin(phase) * (1.0 - walk)
	var rise := hop * size * 0.075
	if floats: rise = size * 0.09 + sin(phase * 0.8) * size * 0.035
	# Arrival overshoots, so a spawn lands rather than fades up.
	var pop := 1.0
	if spawn < 1.0:
		var t := spawn - 1.0
		pop = 1.0 + 2.7 * t * t * t + 1.7 * t * t
	var stretch := (hop - 0.45) * 0.13 * walk + breath * 0.028 + stance_now * 0.24
	var beat := 1.0 + sin(phase * 0.9) * swell
	var sx := (1.0 - stretch) * (1.0 + punch * 0.26) * beat
	var sy := (1.0 + stretch) * (1.0 - punch * 0.20) * beat
	var shade := (1.0 - rise / size * 2.2) * pop
	shadow_node.position = Vector2(0, ground + size * 0.02)
	shadow_node.scale = Vector2(size / 256.0 * 0.86, size / 256.0 * 0.34) * maxf(shade, 0.01)
	if not floats:
		for side in [-1.0, 1.0]:
			var swing := phase + (0.0 if side > 0.0 else PI)
			var step := Vector2(cos(swing) * size * 0.085 * signf(turn + 0.001), -maxf(0.0, sin(swing)) * size * 0.10) * walk
			var half := size * 0.115
			draw_set_transform(Vector2(side * size * 0.115, ground - size * 0.012) * pop + step, step.y * 0.02 * side, Vector2(pop * (1.0 if turn >= 0.0 else -1.0), pop))
			draw_texture_rect(_foot, Rect2(-half, -half * 1.1, half * 2.0, half * 2.0), false, foot_tint)
	# Pivoted on the ground, so squash presses into the floor.
	var flip := turn if absf(turn) > 0.18 else 0.18 * (1.0 if facing >= 0.0 else -1.0)
	draw_set_transform(Vector2(0, ground - rise) + jab, lean + sin(phase) * 0.045 * walk, Vector2(flip * sx, sy) * pop)
	var box := Rect2(-size * 0.5, -size * 0.5 - ground, size, size)
	draw_texture_rect(body, box, false, tint)
	if face != null:
		# In the flipped space, looking left is still looking forward.
		var slide := Vector2(gaze.x * signf(flip), gaze.y) * size * 0.034
		var shut := 1.0 - sin(blink * PI) * 0.92 if blink > 0.0 else 1.0
		var middle := -ground + size * 0.05
		var tall := size * shut
		draw_texture_rect(face, Rect2(-size * 0.5 + slide.x, middle - tall * (0.5 + 0.05) + slide.y, size, tall), false,
			Color(tint.r * face_power, tint.g * face_power, tint.b * face_power, tint.a))
	draw_set_transform(Vector2.ZERO)
