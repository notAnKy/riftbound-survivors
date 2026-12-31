class_name DamageNumber
extends Node2D

# Drawn once and then only moved, scaled and faded, because sixty of these
# re-shaping their text every frame is most of a frame.
const LIFETIME := 0.62
const GRAVITY := 420.0

var amount := 0
var crit := false
var label := ""
var shade := Color.WHITE
var size := 30
var age := 0.0
var drift := Vector2.ZERO

func setup(at: Vector2, value: float, is_crit: bool) -> void:
	amount = int(round(value))
	crit = is_crit
	label = str(maxi(1, amount))
	shade = Color("ffd83d") if crit else Color.WHITE
	size = 46 if crit else 29
	toss(at)

# A word or a signed number that is not damage dealt: a dodge, a heal, a wound.
func announce(at: Vector2, text: String, colour: Color, pixels: int = 28) -> void:
	label = text
	shade = colour
	size = pixels
	toss(at)
	drift = Vector2(0, -96)

# A little sideways spread and an upward toss, so numbers from a burst of hits
# fan out instead of stacking into an unreadable column.
func toss(at: Vector2) -> void:
	position = at + Vector2(randf_range(-26, 26), randf_range(-52, -24))
	drift = Vector2(randf_range(-70.0, 70.0), -randf_range(150.0, 210.0))
	rotation = randf_range(-0.08, 0.08)

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pose()

func _process(delta: float) -> void:
	age += delta
	position += drift * delta
	drift.y += GRAVITY * delta
	pose()
	if age >= LIFETIME: queue_free()

func pose() -> void:
	var t := clampf(age / LIFETIME, 0.0, 1.0)
	# In from oversize, settle, hold, then shrink away rather than ghost out.
	var pop := lerpf(1.75 if crit else 1.4, 1.0, 1.0 - pow(1.0 - minf(1.0, t * 6.0), 2.0))
	if t > 0.65: pop *= 1.0 - (t - 0.65) / 0.35 * 0.75
	scale = Vector2.ONE * pop
	modulate.a = 1.0 if t < 0.7 else 1.0 - (t - 0.7) / 0.3

func _draw() -> void:
	var font := Fonts.body()
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2(-width * 0.5, float(size) * 0.33)
	draw_string_outline(font, at + Vector2(0, 2), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 11 if crit else 9, Color("170d24"))
	draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, shade)
