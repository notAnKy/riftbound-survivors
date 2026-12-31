class_name Fx
extends Node2D

# Everything the game throws at the screen that has no effect on the
# simulation. One method per event, so what a kill looks like is decided here
# and nowhere else, and the game code reads as what happened rather than how it
# was decorated.
#
# All of it is drawn: flat colour, the same ink as the slimes, hard edges.
# Things shrink away rather than fade, because ink does not fade.

const INK := Paint.INK

var decals := ParticleField.new()
var chunks := ParticleField.new()
var sparks := ParticleField.new()
var overlay := Node2D.new()
# Scales every burst. Set from the quality preset.
var amount := 1.0

# Short-lived shapes that particles cannot be: lightning, and slimes going flat.
var bolts: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var corpses: Array[Dictionary] = []
var dead_face: Texture2D

func _ready() -> void:
	var sheet := load("res://assets/sprites/particles.png") as Texture2D
	var shader := load("res://shaders/particles.gdshader") as Shader
	dead_face = load("res://assets/sprites/face_dead.png")
	decals.setup(520, load("res://assets/sprites/splats.png"), shader, Vector2(4, 1))
	decals.fade = 0.12
	decals.z_index = -9
	chunks.setup(700, sheet, shader)
	chunks.fade = 0.10
	chunks.z_index = 3
	sparks.setup(900, sheet, shader)
	sparks.fade = 0.10
	sparks.z_index = 6
	for field in [decals, chunks, sparks]: add_child(field)
	overlay.z_index = -4
	overlay.draw.connect(draw_overlay)
	add_child(overlay)
	bolt_node.z_index = 6
	bolt_node.draw.connect(draw_bolts)
	add_child(bolt_node)

var bolt_node := Node2D.new()

func clear() -> void:
	for field in [decals, chunks, sparks]: field.clear()
	bolts.clear()
	rings.clear()
	corpses.clear()

func many(base: int) -> int:
	return maxi(1, int(round(float(base) * amount)))

func spray(angle: float, spread: float, low: float, high: float) -> Vector2:
	return Vector2.from_angle(angle + randf_range(-spread, spread)) * randf_range(low, high)

func around(low: float, high: float) -> Vector2:
	return Vector2.from_angle(randf() * TAU) * randf_range(low, high)

# --- the pieces --------------------------------------------------------------

# Smoke and dust, not cotton wool.
const SMOKE := Color("a3968f")
const SOOT := Color("4a4044")

func puff(at: Vector2, velocity: Vector2, size: float, colour: Color = SMOKE, life: float = 0.42) -> void:
	chunks.emit(ParticleField.PUFF, at, velocity, life * randf_range(0.8, 1.2), size, size * 0.25, colour, 3.0, 0.0, randf_range(-0.5, 0.5), randf_range(-1.5, 1.5))

func burst(at: Vector2, size: float, colour: Color = Paint.WHITE, life: float = 0.11) -> void:
	sparks.emit(ParticleField.BURST, at, Vector2.ZERO, life, size, size * 0.55, colour, 0.0, 0.0, randf() * TAU, 3.0)

func goo(at: Vector2, velocity: Vector2, size: float, colour: Color) -> void:
	chunks.emit(ParticleField.GOO, at, velocity, randf_range(0.35, 0.60), size, size * 0.45, colour, 1.0, 780.0)

func ring(at: Vector2, colour: Color, from: float, to: float, life: float) -> void:
	rings.append({"at": at, "colour": colour, "from": from, "to": to, "life": life, "age": 0.0})

# A stain on the floor. Mixed with the floor's own shadow, so it lies in it.
func stain(at: Vector2, colour: Color, size: float, life: float) -> void:
	decals.emit(randi() % 4, at, Vector2.ZERO, life, size, size, ActorRig.shade.lerp(colour.darkened(0.22), 0.72), 0.0, 0.0, randf() * TAU)

# --- shooting and being shot -------------------------------------------------

func muzzle(at: Vector2, facing: float, colour: Color, power: float) -> void:
	burst(at, 40.0 * power, Color("fff0a8"), 0.07)
	for i in range(many(int(1.6 * power))): puff(at, spray(facing, 0.5, 90, 220), 15.0 * power, SMOKE, 0.24)
	if power >= 1.4: puff(at, Vector2.from_angle(facing) * 120.0, 28.0, SMOKE, 0.28)

# A spent case, tossed over the shoulder.
func casing(at: Vector2, facing: float) -> void:
	chunks.emit(ParticleField.CASING, at, Vector2(-signf(cos(facing)) * randf_range(60, 130), randf_range(-210, -140)), 0.55, 13.0, 13.0, Paint.YELLOW, 0.0, 860.0, randf() * TAU, randf_range(-18, 18))

func impact(at: Vector2, facing: float, colour: Color, crit: bool) -> void:
	burst(at, 66.0 if crit else 36.0, Color("ffd94f") if crit else Paint.WHITE, 0.13 if crit else 0.09)
	for i in range(many(5 if crit else 2)):
		sparks.emit(ParticleField.STREAK, at, spray(facing + PI, 1.1, 160, 420 if crit else 300), randf_range(0.10, 0.18), 15.0, 5.0, INK if i % 2 == 0 else colour, 4.0)
	if crit: sparks.emit(ParticleField.STAR, at + around(14, 26), around(40, 90), 0.30, 26.0, 8.0, Color("ffd94f"), 2.0, 0.0, randf(), 5.0)

func death(at: Vector2, facing: float, colour: Color, radius: float, texture: Texture2D, scale_px: float, flipped: bool, tint: Color = Color.WHITE) -> void:
	var k := clampf(radius / 18.0, 0.8, 3.6)
	corpses.append({"at": at + Vector2(0, scale_px * ActorRig.GROUND), "tex": texture, "size": scale_px, "flip": flipped, "tint": tint, "age": 0.0, "dir": facing})
	var gore := colour.lerp(BLOOD, 0.35)
	stain(at + Vector2(0, radius * 0.8) + Vector2.from_angle(facing) * 20.0, gore, 78.0 * k, randf_range(16.0, 24.0))
	# What did not fall straight down.
	for i in range(many(2)): stain(at + Vector2(0, radius * 0.8) + spray(facing, 0.7, 45.0, 100.0) * sqrt(k), gore, randf_range(20.0, 38.0) * k, randf_range(12.0, 18.0))
	for i in range(many(int(8.0 * k))): goo(at, spray(facing, 1.3, 90, 330 * sqrt(k)) + Vector2(0, -150), randf_range(15, 27) * sqrt(k), gore if i % 3 == 0 else colour)
	for i in range(many(int(2.0 * k))): puff(at + around(0, radius), around(30, 90), 24.0 * sqrt(k))

const BLOOD := Color("a81f1f")

# Yours, this time.
func bleed(at: Vector2) -> void:
	for i in range(many(7)): goo(at, around(110, 260) + Vector2(0, -150), randf_range(13, 22), BLOOD if i % 2 == 0 else Paint.RED)
	stain(at + Vector2(randf_range(-14, 14), 20), BLOOD, randf_range(48, 70), 20.0)

func explosion(at: Vector2, colour: Color, radius: float) -> void:
	sparks.emit(ParticleField.BURST, at, Vector2.ZERO, 0.16, radius * 1.5, radius * 2.0, Color("ffb03b"), 0.0, 0.0, randf() * TAU, 1.0)
	sparks.emit(ParticleField.BURST, at, Vector2.ZERO, 0.11, radius * 0.9, radius * 1.2, Color("fff0a8"), 0.0, 0.0, randf() * TAU, -2.0)
	ring(at, Paint.WHITE, radius * 0.5, radius, 0.20)
	var n := many(13)
	for i in range(n):
		var a := TAU * float(i) / float(n) + randf() * 0.4
		puff(at + Vector2.from_angle(a) * radius * randf_range(0.25, 0.75), Vector2.from_angle(a) * radius * randf_range(0.5, 1.3), radius * randf_range(0.34, 0.58), [SOOT, SMOKE.darkened(0.25), Color("d9622a")][i % 3], 0.55)
	for i in range(many(7)): chunks.emit(ParticleField.CHIP, at, around(radius, radius * 3.2) + Vector2(0, -160), randf_range(0.4, 0.7), randf_range(12, 20), 8.0, colour.lerp(Color("5a3c3a"), 0.5), 0.6, 800.0, randf() * TAU, randf_range(-14, 14))
	stain(at, INK, radius * 1.5, 9.0)

# The stomp, where the slime comes down.
func stomp(at: Vector2, reach: float) -> void:
	burst(at, 120.0, Paint.WHITE, 0.10)
	var n := many(22)
	for i in range(n):
		var a := TAU * float(i) / float(n) + randf() * 0.12
		puff(at + Vector2.from_angle(a) * 56.0, Vector2.from_angle(a) * reach * randf_range(2.6, 3.3), randf_range(34, 58), SMOKE.lerp(ActorRig.shade, 0.45 if i % 2 == 0 else 0.0), 0.44)
	for i in range(many(10)): chunks.emit(ParticleField.CHIP, at + around(20, 90), around(80, 300) + Vector2(0, -260), randf_range(0.4, 0.7), randf_range(12, 22), 9.0, ActorRig.shade.lerp(Color("a5714a"), 0.4), 0.4, 900.0, randf() * TAU, randf_range(-14, 14))

# --- getting about -----------------------------------------------------------

func dash_trail(at: Vector2, facing: float, colour: Color) -> void:
	sparks.emit(ParticleField.STREAK, at + Vector2(randf_range(-16, 16), randf_range(-20, 20)), Vector2.from_angle(facing) * randf_range(140, 300), 0.20, 24.0, 8.0, Paint.WHITE, 3.0)
	if randf() < 0.5: puff(at + Vector2(randf_range(-10, 10), 20), Vector2.from_angle(facing) * 90.0, 24.0, colour.lerp(SMOKE, 0.55), 0.32)

func dust(at: Vector2, size: float = 14.0) -> void:
	for side in [-1.0, 1.0]: puff(at + Vector2(side * size * 0.8, 0), Vector2(side * randf_range(24, 52), randf_range(-26, -8)), size, ActorRig.shade.lerp(SMOKE, 0.55), 0.26)

# Where a slime has been.
func track_mark(at: Vector2, size: float) -> void:
	decals.emit(randi() % 4, at, Vector2.ZERO, 2.6, size, size * 0.5, ActorRig.shade, 0.0, 0.0, randf() * TAU)

func arrive(at: Vector2, colour: Color, radius: float) -> void:
	for i in range(many(5)): puff(at + Vector2(randf_range(-radius, radius), radius), Vector2(randf_range(-90, 90), randf_range(-70, -10)), radius * 1.1, ActorRig.shade.lerp(SMOKE, 0.45))
	for i in range(many(3)): goo(at, spray(-PI * 0.5, 0.8, 140, 300), 15.0, colour)

# --- good news ---------------------------------------------------------------

func sparkle(at: Vector2, colour: Color, count: int, reach: float) -> void:
	for i in range(many(count)):
		sparks.emit(ParticleField.STAR, at, around(reach * 0.4, reach), randf_range(0.28, 0.55), randf_range(18, 32), 6.0, colour, 3.0, 0.0, randf() * TAU, randf_range(-4, 4))

func pickup(at: Vector2, colour: Color) -> void:
	sparks.emit(ParticleField.STAR, at + around(10, 26), Vector2(0, -60), 0.24, 22.0, 6.0, colour, 1.0, 0.0, randf(), 4.0)

func heal(at: Vector2) -> void:
	for i in range(many(5)):
		sparks.emit(ParticleField.PLUS, at + Vector2(randf_range(-26, 26), randf_range(-10, 20)), Vector2(0, randf_range(-120, -60)), randf_range(0.45, 0.75), 20.0, 8.0, Color("8fe06a"), 1.0)

func level_up(at: Vector2) -> void:
	sparkle(at, Color("ffd94f"), 16, 520.0)
	ring(at, Color("ffd94f"), 14.0, 110.0, 0.35)

func ember(at: Vector2) -> void:
	for i in range(many(2)):
		sparks.emit(ParticleField.FLAME, at + Vector2(randf_range(-16, 16), randf_range(-14, 12)), Vector2(randf_range(-20, 20), randf_range(-130, -60)), randf_range(0.25, 0.45), randf_range(20, 32), 5.0, [Color("ff8a35"), Color("ffc14a"), Color("f0604d")][randi() % 3], 1.0)

# Something always in the air: leaves, dust, snow, sparks.
func mote(at: Vector2, kind: String, colour: Color) -> void:
	match kind:
		"leaf": sparks.emit(ParticleField.LEAF, at, Vector2(randf_range(-70, -30), randf_range(24, 52)), randf_range(3.0, 5.0), randf_range(11, 17), 9.0, colour, 0.0, 0.0, randf() * TAU, randf_range(-1.6, 1.6))
		"snow": sparks.emit(ParticleField.SPOT, at, Vector2(randf_range(-36, -8), randf_range(50, 90)), randf_range(3.0, 5.0), randf_range(5, 11), 5.0, colour)
		"ember": sparks.emit(ParticleField.SPOT, at, Vector2(randf_range(-20, 24), randf_range(-74, -34)), randf_range(2.0, 3.6), randf_range(5, 10), 2.0, colour)
		_: sparks.emit(ParticleField.STREAK, at, Vector2(randf_range(-190, -130), randf_range(-8, 14)), randf_range(1.4, 2.4), randf_range(12, 20), 8.0, colour)

func lightning(points: PackedVector2Array, colour: Color) -> void:
	bolts.append({"points": points, "colour": colour, "age": 0.0, "seed": randi()})
	for i in range(1, points.size()): burst(points[i], 38.0, Color("fff0a8"), 0.12)

const BOLT_TIME := 0.18
const CORPSE_TIME := 0.42

func _process(delta: float) -> void:
	if not bolts.is_empty() or not rings.is_empty():
		for bolt in bolts: bolt.age += delta
		for wave in rings: wave.age += delta
		bolts = bolts.filter(func(b: Dictionary) -> bool: return b.age < BOLT_TIME)
		rings = rings.filter(func(r: Dictionary) -> bool: return r.age < r.life)
		bolt_node.queue_redraw()
	if not corpses.is_empty():
		for corpse in corpses: corpse.age += delta
		corpses = corpses.filter(func(c: Dictionary) -> bool: return c.age < CORPSE_TIME)
		overlay.queue_redraw()

# Knocked back, up, and down flat with crosses for eyes.
func draw_overlay() -> void:
	for corpse in corpses:
		var t: float = corpse.age / CORPSE_TIME
		var fly := 1.0 - pow(1.0 - minf(1.0, t * 1.9), 2.0)
		var at: Vector2 = corpse.at + Vector2.from_angle(corpse.dir) * Vector2(52.0, 30.0) * fly
		var up := sin(minf(1.0, t * 1.9) * PI) * float(corpse.size) * 0.20
		var flat := clampf((t - 0.42) / 0.22, 0.0, 1.0)
		var gone := clampf((t - 0.82) / 0.18, 0.0, 1.0)
		var size: float = corpse.size
		var squash := Vector2((1.0 + flat * 0.55) * (-1.0 if corpse.flip else 1.0), 1.0 - flat * 0.78) * (1.0 - gone)
		if gone >= 1.0: continue
		overlay.draw_set_transform(at - Vector2(0, up), signf(cos(corpse.dir)) * sin(minf(1.0, t * 1.9) * PI) * 0.35, squash)
		var box := Rect2(-size * 0.5, -size * 0.5 - size * ActorRig.ART_GROUND, size, size)
		overlay.draw_texture_rect(corpse.tex, box, false, corpse.tint)
		overlay.draw_texture_rect(dead_face, box, false)
	overlay.draw_set_transform(Vector2.ZERO)

func draw_bolts() -> void:
	for wave in rings:
		var t: float = wave.age / wave.life
		var reach := lerpf(wave.from, wave.to, 1.0 - pow(1.0 - t, 2.2))
		var line := minf(9.0, reach * 0.3) * (1.0 - t)
		if line < 0.6: continue
		bolt_node.draw_arc(wave.at, reach, 0.0, TAU, 56, INK, line + 6.0 * (1.0 - t * 0.5), true)
		bolt_node.draw_arc(wave.at, reach, 0.0, TAU, 56, wave.colour, line, true)
	for bolt in bolts:
		var rng := RandomNumberGenerator.new()
		# Redrawn a few times in its short life, each time differently.
		rng.seed = bolt.seed + int(bolt.age * 22.0)
		var thin: float = 1.0 - 0.6 * bolt.age / BOLT_TIME
		var jag := PackedVector2Array()
		var points: PackedVector2Array = bolt.points
		for i in range(points.size() - 1):
			jag.append(points[i])
			var steps := maxi(2, int(points[i].distance_to(points[i + 1]) / 34.0))
			var side := (points[i + 1] - points[i]).orthogonal().normalized()
			for k in range(1, steps):
				jag.append(points[i].lerp(points[i + 1], float(k) / float(steps)) + side * rng.randf_range(7, 17) * (1.0 if k % 2 == 0 else -1.0))
		jag.append(points[-1])
		bolt_node.draw_polyline(jag, INK, 15.0 * thin, true)
		bolt_node.draw_polyline(jag, Color("ffd94f"), 8.0 * thin, true)
		bolt_node.draw_polyline(jag, Paint.WHITE, 3.0 * thin, true)
