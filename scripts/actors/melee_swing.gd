class_name MeleeSwing
extends Node2D

# Purely the visual. A melee weapon applies its damage the instant it swings,
# so this never has to agree with the simulation about who was in the arc.
const DURATION := 0.20
const STEPS := 26

var angle := 0.0
var arc := 2.0
var reach := 150.0
var tint := Color.WHITE
var age := 0.0
var side := 1.0

func setup(facing: float, spread: float, distance: float, color: Color) -> void:
	angle = facing
	arc = spread
	reach = distance
	tint = color

func _process(delta: float) -> void:
	age += delta
	queue_redraw()
	if age >= DURATION: queue_free()

# A crescent: a leading edge sweeping round, thickest at the blade and tapering
# to nothing behind it.
func _draw() -> void:
	var t := clampf(age / DURATION, 0.0, 1.0)
	var lead := 1.0 - pow(1.0 - minf(1.0, t * 1.5), 3.0)
	var trail := maxf(0.0, t * 1.5 - 0.5)
	crescent(trail, lead, 0.52, 1.02, Color(tint.r * 1.2, tint.g * 1.2, tint.b * 1.2), 0.42)
	crescent(trail + (lead - trail) * 0.25, lead, 0.74, 1.0, Color(tint.r * 1.9, tint.g * 1.9, tint.b * 1.9), 0.75)
	crescent(trail + (lead - trail) * 0.5, lead, 0.88, 0.99, Color(2.2, 2.2, 2.2), 0.95)

func crescent(from: float, to: float, inner: float, outer: float, colour: Color, alpha: float) -> void:
	if to - from < 0.02: return
	var points := PackedVector2Array()
	var shades := PackedColorArray()
	var back := PackedVector2Array()
	var back_shades := PackedColorArray()
	for i in range(STEPS + 1):
		var k := float(i) / float(STEPS)
		var a := angle + (lerpf(from, to, k) - 0.5) * arc * side
		var thick := sin(k * PI * 0.5)
		var shade := Color(colour.r, colour.g, colour.b, alpha * k * k)
		points.append(Vector2.from_angle(a) * reach * outer)
		shades.append(shade)
		back.append(Vector2.from_angle(a) * reach * lerpf(outer - 0.01, inner, thick))
		back_shades.append(Color(shade.r, shade.g, shade.b, shade.a * 0.2))
	back.reverse()
	back_shades.reverse()
	points.append_array(back)
	shades.append_array(back_shades)
	draw_polygon(points, shades)
