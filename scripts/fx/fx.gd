class_name Fx
extends Node2D

# Everything the game throws at the screen that has no effect on the
# simulation. One method per event, so what a kill looks like is decided here
# and nowhere else, and the game code reads as what happened rather than how it
# was decorated.

const INK := Color("1b1029")

var decals := ParticleField.new()
var floor_light := ParticleField.new()
var chunks := ParticleField.new()
var sparks := ParticleField.new()
var overlay := Node2D.new()
# Scales every burst. Set from the quality preset.
var amount := 1.0

# Short-lived shapes that particles cannot be: lightning, and bodies popping.
var bolts: Array[Dictionary] = []
var corpses: Array[Dictionary] = []

func _ready() -> void:
	var sheet := load("res://assets/sprites/particles.png") as Texture2D
	var mix := load("res://shaders/particles.gdshader") as Shader
	var add := load("res://shaders/particles_add.gdshader") as Shader
	decals.setup(240, load("res://assets/sprites/splats.png"), mix, Vector2(4, 1))
	decals.fade = 0.35
	decals.z_index = -9
	floor_light.setup(160, sheet, add)
	floor_light.fade = 1.0
	floor_light.z_index = -8
	chunks.setup(700, sheet, mix)
	chunks.fade = 0.35
	chunks.z_index = 3
	sparks.setup(1100, sheet, add)
	sparks.z_index = 6
	for field in [decals, floor_light, chunks, sparks]: add_child(field)
	overlay.z_index = 5
	overlay.draw.connect(draw_overlay)
	add_child(overlay)

func clear() -> void:
	for field in [decals, floor_light, chunks, sparks]: field.clear()
	bolts.clear()
	corpses.clear()

static func hot(colour: Color, power: float = 1.6, alpha: float = 1.0) -> Color:
	return Color(colour.r * power, colour.g * power, colour.b * power, alpha)

func many(base: int) -> int:
	return maxi(1, int(round(float(base) * amount)))

func spray(angle: float, spread: float, low: float, high: float) -> Vector2:
	return Vector2.from_angle(angle + randf_range(-spread, spread)) * randf_range(low, high)

func light(at: Vector2, colour: Color, size: float, life: float = 0.22, alpha: float = 0.5) -> void:
	floor_light.emit(ParticleField.GLOW, at, Vector2.ZERO, life, size, size * 0.7, hot(colour, 1.0, alpha))

func ring(at: Vector2, colour: Color, from: float, to: float, life: float, power: float = 1.6) -> void:
	sparks.emit(ParticleField.RING, at, Vector2.ZERO, life, from * 2.4, to * 2.4, hot(colour, power))

func muzzle(at: Vector2, facing: float, colour: Color, power: float) -> void:
	sparks.emit(ParticleField.GLOW, at, Vector2.ZERO, 0.09, 66.0 * power, 20.0, hot(colour, 1.4, 0.45))
	sparks.emit(ParticleField.STAR, at, Vector2.from_angle(facing) * 40.0, 0.08, 52.0 * power, 18.0, Color(2.0, 1.9, 1.6), 0.0, 0.0, facing)
	for i in range(many(int(3.0 * power))):
		sparks.emit(ParticleField.STREAK, at, spray(facing, 0.5, 180, 420), randf_range(0.08, 0.18), 13.0, 3.0, hot(colour, 1.8), 6.0)
	light(at, colour, 190.0 * power, 0.12, 0.30)

# A spent case, tossed over the shoulder.
func casing(at: Vector2, facing: float) -> void:
	chunks.emit(ParticleField.SHARD, at, Vector2(-signf(cos(facing)) * randf_range(60, 130), randf_range(-190, -120)), 0.55, 7.0, 7.0, Color("ffd34d"), 0.0, 760.0, randf() * TAU, randf_range(-18, 18))

func impact(at: Vector2, facing: float, colour: Color, crit: bool) -> void:
	sparks.emit(ParticleField.GLOW, at, Vector2.ZERO, 0.12, 74.0 if crit else 44.0, 12.0, hot(colour, 1.5, 0.30))
	for i in range(many(9 if crit else 4)):
		sparks.emit(ParticleField.STREAK, at, spray(facing + PI, 1.0, 120, 420 if crit else 300), randf_range(0.10, 0.24), 13.0, 2.0, hot(colour, 1.7), 5.0)
	if crit:
		sparks.emit(ParticleField.STAR, at, Vector2.ZERO, 0.16, 110.0, 30.0, Color(2.2, 1.8, 0.8), 0.0, 0.0, randf() * TAU)
		ring(at, Color(1.0, 0.85, 0.4), 6.0, 34.0, 0.18)

# What comes off a body while it is still standing.
func bleed(at: Vector2, facing: float, colour: Color) -> void:
	for i in range(many(2)):
		chunks.emit(ParticleField.GOO, at, spray(facing, 0.7, 90, 240) + Vector2(0, -70), randf_range(0.25, 0.42), randf_range(8, 13), 3.0, colour, 1.0, 620.0)

func death(at: Vector2, facing: float, colour: Color, radius: float, texture: Texture2D, scale_px: float, flipped: bool) -> void:
	var k := clampf(radius / 15.0, 0.8, 3.2)
	corpses.append({"at": at, "tex": texture, "size": scale_px, "flip": flipped, "age": 0.0, "dir": facing})
	decals.emit(randi() % 4, at + Vector2(0, radius * 0.9), Vector2.ZERO, randf_range(9.0, 14.0), 74.0 * k, 84.0 * k, Color(colour.r * 0.42, colour.g * 0.38, colour.b * 0.48, 0.55), 0.0, 0.0, randf() * TAU)
	for i in range(many(int(8.0 * k))):
		chunks.emit(ParticleField.GOO, at, spray(facing, 1.5, 70, 330 * sqrt(k)) + Vector2(0, -110), randf_range(0.35, 0.7), randf_range(11, 22) * sqrt(k), 3.0, colour.lightened(randf() * 0.25), 1.2, 700.0)
	for i in range(many(int(3.0 * k))):
		chunks.emit(ParticleField.SMOKE, at, spray(randf() * TAU, 0.0, 20, 80), randf_range(0.3, 0.5), 20.0 * k, 46.0 * k, Color(colour.r, colour.g, colour.b, 0.20), 2.0)
	for i in range(many(int(5.0 * k))):
		sparks.emit(ParticleField.STREAK, at, spray(facing, 1.2, 160, 480), randf_range(0.12, 0.28), 15.0, 2.0, hot(colour, 1.7), 4.0)
	ring(at, colour, radius * 0.5, radius * 2.8, 0.22, 1.1)
	light(at, colour, 230.0 * k, 0.25, 0.32)

func explosion(at: Vector2, colour: Color, radius: float) -> void:
	sparks.emit(ParticleField.GLOW, at, Vector2.ZERO, 0.26, radius * 2.4, radius * 1.2, hot(colour, 1.1, 0.20))
	sparks.emit(ParticleField.DISC, at, Vector2.ZERO, 0.06, radius * 0.7, radius * 1.1, Color(colour.r * 0.5 + 0.5, colour.g * 0.5 + 0.45, colour.b * 0.5 + 0.35, 0.35))
	ring(at, colour, radius * 0.45, radius, 0.32, 1.3)
	for i in range(many(16)):
		chunks.emit(ParticleField.SMOKE, at + Vector2.from_angle(randf() * TAU) * radius * 0.3, spray(randf() * TAU, 0.0, 60, radius * 1.7), randf_range(0.35, 0.75), radius * 0.35, radius * 0.75, Color(0.20, 0.13, 0.26, 0.55).lerp(Color(colour.r, colour.g, colour.b, 0.65), randf() * 0.7), 3.2)
	for i in range(many(20)):
		sparks.emit(ParticleField.STREAK, at, spray(randf() * TAU, 0.0, 240, 720), randf_range(0.18, 0.42), 22.0, 3.0, hot(colour, 2.0), 3.4)
	decals.emit(randi() % 4, at, Vector2.ZERO, 8.0, radius * 1.5, radius * 1.6, Color(0.05, 0.03, 0.08, 0.55), 0.0, 0.0, randf() * TAU)
	light(at, colour, radius * 4.0, 0.35, 0.35)

func nova(at: Vector2, colour: Color, radius: float) -> void:
	sparks.emit(ParticleField.GLOW, at, Vector2.ZERO, 0.45, radius * 1.8, radius * 3.0, hot(colour, 0.5, 0.10))
	for i in range(3): ring(at, colour.lerp(Color("38e8ff"), float(i) * 0.4), 90.0, radius * (1.0 - float(i) * 0.18), 0.42 + float(i) * 0.09, 0.9)
	for i in range(many(30)):
		var a := TAU * float(i) / 30.0
		sparks.emit(ParticleField.STREAK, at + Vector2.from_angle(a) * 90.0, Vector2.from_angle(a) * randf_range(620, 1050), randf_range(0.25, 0.45), 18.0, 4.0, hot(colour, 1.1), 2.4)
	light(at, colour, radius * 4.0, 0.6, 0.35)

func dash_trail(at: Vector2, facing: float, colour: Color) -> void:
	sparks.emit(ParticleField.STREAK, at + Vector2(randf_range(-16, 16), randf_range(-24, 18)), Vector2.from_angle(facing) * randf_range(140, 300), 0.22, 30.0, 6.0, hot(colour, 1.3, 0.8), 3.0)

func dust(at: Vector2) -> void:
	chunks.emit(ParticleField.SMOKE, at, Vector2(randf_range(-26, 26), randf_range(-34, -12)), 0.34, 9.0, 22.0, Color(0.80, 0.75, 0.95, 0.20), 1.5)

func sparkle(at: Vector2, colour: Color, count: int, reach: float) -> void:
	for i in range(many(count)):
		sparks.emit(ParticleField.STAR, at, spray(randf() * TAU, 0.0, reach * 0.4, reach), randf_range(0.25, 0.5), randf_range(16, 30), 3.0, hot(colour, 1.6), 3.0, 0.0, randf() * TAU, randf_range(-4, 4))

func pickup(at: Vector2, colour: Color) -> void:
	sparks.emit(ParticleField.GLOW, at, Vector2.ZERO, 0.14, 46.0, 14.0, hot(colour, 1.3, 0.30))
	sparkle(at, colour, 3, 150.0)

func heal(at: Vector2) -> void:
	for i in range(many(7)):
		sparks.emit(ParticleField.STAR, at + Vector2(randf_range(-24, 24), randf_range(-10, 24)), Vector2(0, randf_range(-120, -50)), randf_range(0.4, 0.7), 18.0, 5.0, Color(0.5, 2.0, 0.9), 1.0)
	ring(at, Color(0.3, 1.0, 0.55), 12.0, 46.0, 0.3, 1.2)

func level_up(at: Vector2) -> void:
	for i in range(many(30)):
		sparks.emit(ParticleField.STREAK, at + Vector2(randf_range(-34, 34), 26), Vector2(randf_range(-20, 20), randf_range(-620, -260)), randf_range(0.35, 0.7), 24.0, 4.0, Color(2.2, 1.7, 0.6), 2.0)
	ring(at, Color(1.0, 0.82, 0.3), 10.0, 120.0, 0.5, 2.0)
	light(at, Color(1.0, 0.8, 0.35), 520.0, 0.7, 0.6)

func arrive(at: Vector2, colour: Color, radius: float) -> void:
	ring(at, colour, radius * 2.4, radius * 0.6, 0.18, 1.6)
	for i in range(many(6)):
		sparks.emit(ParticleField.STREAK, at + Vector2(0, radius), spray(-PI * 0.5, 0.7, 120, 320), randf_range(0.15, 0.3), 16.0, 3.0, hot(colour, 1.5), 3.0)
	for i in range(many(3)): dust(at + Vector2(randf_range(-radius, radius), radius))

func ember(at: Vector2) -> void:
	for i in range(many(3)):
		sparks.emit(ParticleField.GLOW, at + Vector2(randf_range(-16, 16), randf_range(-20, 14)), Vector2(randf_range(-30, 30), randf_range(-150, -60)), randf_range(0.3, 0.55), randf_range(18, 34), 4.0, Color(2.0, 0.8, 0.2), 1.0)

# Something drifting past the camera, so the air is never empty.
func mote(at: Vector2, colour: Color) -> void:
	sparks.emit(ParticleField.GLOW, at, Vector2(randf_range(-14, 14), randf_range(-30, -8)), randf_range(2.5, 5.0), randf_range(5, 14), 3.0, hot(colour, 1.1, 0.55))

func lightning(points: PackedVector2Array, colour: Color) -> void:
	bolts.append({"points": points, "colour": colour, "age": 0.0, "seed": randi()})
	for at in points:
		sparks.emit(ParticleField.GLOW, at, Vector2.ZERO, 0.16, 84.0, 20.0, hot(colour, 1.5, 0.30))
		for i in range(many(3)): sparks.emit(ParticleField.STREAK, at, spray(randf() * TAU, 0.0, 120, 340), 0.16, 14.0, 2.0, hot(colour, 2.0), 4.0)

const BOLT_TIME := 0.16
const CORPSE_TIME := 0.20

func _process(delta: float) -> void:
	if bolts.is_empty() and corpses.is_empty(): return
	for bolt in bolts: bolt.age += delta
	for corpse in corpses: corpse.age += delta
	bolts = bolts.filter(func(b: Dictionary) -> bool: return b.age < BOLT_TIME)
	corpses = corpses.filter(func(c: Dictionary) -> bool: return c.age < CORPSE_TIME)
	overlay.queue_redraw()

func draw_overlay() -> void:
	for corpse in corpses:
		# Overbright, flung and flattened: the frame that sells the kill.
		var t: float = corpse.age / CORPSE_TIME
		var at: Vector2 = corpse.at + Vector2.from_angle(corpse.dir) * 46.0 * (1.0 - pow(1.0 - t, 2.0))
		var half: float = corpse.size * 0.5
		var squash := Vector2((1.0 + t * 0.7) * (-1.0 if corpse.flip else 1.0), 1.0 - t * 0.75)
		overlay.draw_set_transform(at + Vector2(0, half * 0.6 * t), corpse.dir * 0.0 + signf(cos(corpse.dir)) * t * 0.5, squash)
		overlay.draw_texture_rect(corpse.tex, Rect2(-half, -half, half * 2.0, half * 2.0), false, Color(1.5, 1.45, 1.6, 1.0 - t))
	overlay.draw_set_transform(Vector2.ZERO)
	for bolt in bolts:
		var fade: float = 1.0 - bolt.age / BOLT_TIME
		var rng := RandomNumberGenerator.new()
		rng.seed = bolt.seed + int(bolt.age * 40.0)
		var points: PackedVector2Array = bolt.points
		for i in range(points.size() - 1):
			var jag := PackedVector2Array([points[i]])
			var steps := maxi(3, int(points[i].distance_to(points[i + 1]) / 22.0))
			var side := (points[i + 1] - points[i]).orthogonal().normalized()
			for k in range(1, steps):
				jag.append(points[i].lerp(points[i + 1], float(k) / float(steps)) + side * rng.randf_range(-13, 13))
			jag.append(points[i + 1])
			var c: Color = bolt.colour
			overlay.draw_polyline(jag, Color(c.r, c.g, c.b, 0.22 * fade), 12.0)
			overlay.draw_polyline(jag, hot(c, 1.6, fade), 4.5)
			overlay.draw_polyline(jag, Color(1.7, 1.8, 1.9, fade), 2.0)
