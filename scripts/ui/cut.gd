class_name Cut
extends RefCounted

# Things cut out by hand: paper, planks, ribbons. Every shape in the menus comes
# from here, and none of them has a straight edge or a rounded corner. A shape's
# wobble depends on its size and `seed`, never on where it is, so it does not
# shiver when it slides.

const INK_WIDTH := 5.0

static func noise(seed: int, i: int) -> float:
	var x := sin(float(seed) * 12.9898 + float(i) * 78.233) * 43758.5453
	return (x - floorf(x)) * 2.0 - 1.0

static func seed_of(rect: Rect2, extra: int = 0) -> int:
	return (int(rect.size.x) * 31 + int(rect.size.y) * 17 + extra * 101) % 9973

# `rect` as somebody with scissors would do it.
static func shape(rect: Rect2, seed: int, rough: float = 3.0, tilt: float = 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	rough = minf(rough, minf(rect.size.x, rect.size.y) * 0.10)
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var n := 0
	for side in range(4):
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		var along := (to - from).normalized()
		var out := Vector2(along.y, -along.x)
		var length := from.distance_to(to)
		var nip := minf(length * 0.2, 5.0 + noise(seed, n) * 2.0)
		var steps := clampi(int(length / 130.0), 1, 9)
		points.append(from + along * nip + out * noise(seed, n + 1) * rough * 0.6)
		for i in range(1, steps):
			points.append(from.lerp(to, float(i) / float(steps)) + along * noise(seed, n + 20 + i) * 14.0 + out * noise(seed, n + 40 + i) * rough)
		points.append(to - along * nip + out * noise(seed, n + 2) * rough * 0.6)
		n += 7
	if tilt != 0.0:
		var c := rect.get_center()
		for i in range(points.size()): points[i] = c + (points[i] - c).rotated(tilt)
	return points

static func outline(canvas: CanvasItem, points: PackedVector2Array, width: float = INK_WIDTH, colour: Color = Paint.INK) -> void:
	var loop := points.duplicate()
	loop.append(points[0])
	loop.append(points[1])
	canvas.draw_polyline(loop, colour, width, true)

static func moved(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * points

# A shape lying on whatever is behind it: solid ink underneath, no blur.
static func lay(canvas: CanvasItem, points: PackedVector2Array, fill: Color, depth: float = 6.0, width: float = INK_WIDTH) -> void:
	if depth > 0.0:
		var under := moved(points, Vector2(0, depth))
		canvas.draw_colored_polygon(under, Paint.INK)
		outline(canvas, under, width)
	canvas.draw_colored_polygon(points, fill)
	if width > 0.0: outline(canvas, points, width)

static func paper(canvas: CanvasItem, rect: Rect2, fill: Color = Paint.PAPER, seed: int = -1, depth: float = 7.0, tilt: float = 0.0) -> void:
	if seed < 0: seed = seed_of(rect)
	lay(canvas, shape(rect, seed, 3.5, tilt), fill, depth)

# Grain runs the long way, and stops short of the ends.
static func plank(canvas: CanvasItem, rect: Rect2, fill: Color = Paint.WOOD, seed: int = -1, depth: float = 7.0, tilt: float = 0.0, nails: bool = true) -> void:
	if seed < 0: seed = seed_of(rect)
	lay(canvas, shape(rect, seed, 3.0, tilt), fill, depth)
	var c := rect.get_center()
	var grain := fill.darkened(0.16)
	var lines := clampi(int(rect.size.y / 22.0), 1, 12)
	for i in range(lines):
		var y := rect.position.y + rect.size.y * (float(i) + 0.5 + noise(seed, 60 + i) * 0.25) / float(lines)
		var from := rect.position.x + 14.0 + absf(noise(seed, 70 + i)) * rect.size.x * 0.35
		var to := minf(rect.end.x - 14.0, from + rect.size.x * (0.25 + absf(noise(seed, 80 + i)) * 0.45))
		var line := PackedVector2Array()
		for k in range(5):
			line.append(c + (Vector2(lerpf(from, to, float(k) / 4.0), y + noise(seed, 90 + i * 5 + k) * 1.6) - c).rotated(tilt))
		canvas.draw_polyline(line, grain, 3.0, true)
	if not nails or rect.size.x < 120.0: return
	for x in [rect.position.x + 13.0, rect.end.x - 13.0]:
		canvas.draw_circle(c + (Vector2(x, c.y) - c).rotated(tilt), 4.5, Paint.INK, true, -1.0, true)

# A strip of cloth with cut ends, folded behind itself.
static func ribbon(canvas: CanvasItem, rect: Rect2, fill: Color, tails: float = 34.0) -> void:
	var dark := fill.darkened(0.28)
	var drop := rect.size.y * 0.24
	if tails > 0.0:
		for side in [-1.0, 1.0]:
			var x := rect.position.x if side < 0.0 else rect.end.x
			var y := rect.position.y + drop
			lay(canvas, PackedVector2Array([Vector2(x - side * tails * 0.4, y), Vector2(x + side * tails, y), Vector2(x + side * tails * 0.55, y + rect.size.y * 0.5),
				Vector2(x + side * tails, y + rect.size.y), Vector2(x - side * tails * 0.4, y + rect.size.y)]), dark, 0.0)
	lay(canvas, shape(rect, seed_of(rect), 2.0), fill, 0.0)

# A striped cloth roof with a scalloped hem.
static func awning(canvas: CanvasItem, rect: Rect2, a: Color, b: Color, stripe: float = 86.0) -> void:
	var count := maxi(2, int(round(rect.size.x / stripe)))
	var wide := rect.size.x / float(count)
	var whole := PackedVector2Array([rect.position + Vector2(18, 0), Vector2(rect.end.x - 18, rect.position.y)])
	var hem: Array[PackedVector2Array] = []
	for i in range(count - 1, -1, -1):
		var from := rect.position.x + wide * float(i)
		for k in range(9):
			var t := 1.0 - float(k) / 8.0
			whole.append(Vector2(from + wide * t, rect.end.y + sin(t * PI) * wide * 0.36))
	for i in range(count):
		var from := rect.position.x + wide * float(i)
		var top := lerpf(rect.position.x + 18.0, rect.end.x - 18.0, float(i) / float(count))
		var top_end := lerpf(rect.position.x + 18.0, rect.end.x - 18.0, float(i + 1) / float(count))
		var flap := PackedVector2Array([Vector2(top, rect.position.y), Vector2(top_end, rect.position.y)])
		for k in range(9):
			var t := 1.0 - float(k) / 8.0
			flap.append(Vector2(from + wide * t, rect.end.y + sin(t * PI) * wide * 0.36))
		hem.append(flap)
	var under := moved(whole, Vector2(0, 10))
	canvas.draw_colored_polygon(under, Color(Paint.INK, 0.35))
	for i in range(count):
		canvas.draw_colored_polygon(hem[i], a if i % 2 == 0 else b)
		outline(canvas, hem[i], 3.0, (a if i % 2 == 0 else b).darkened(0.18))
	outline(canvas, whole, 6.0)
	canvas.draw_polyline(PackedVector2Array([rect.position + Vector2(8, rect.size.y * 0.80), Vector2(rect.end.x - 8, rect.position.y + rect.size.y * 0.80)]), Color(Paint.INK, 0.22), 4.0)
