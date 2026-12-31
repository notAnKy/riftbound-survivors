class_name NovaBlast
extends Node2D

# Pure visual. The damage and knockback are applied by GameSession the instant
# the nova is cast, so this never has to agree with the simulation about who
# was inside the ring. The sparks come from Fx; this is the wavefront.
const DURATION := 0.5

var radius := 300.0
var age := 0.0
var tint := Color(0.80, 0.62, 1.0)

func _process(delta: float) -> void:
	age += delta
	queue_redraw()
	if age >= DURATION: queue_free()

func _draw() -> void:
	var t := clampf(age / DURATION, 0.0, 1.0)
	# Ease out, so the ring leaves fast and settles at the real radius rather
	# than crawling out at a constant rate.
	# It starts wide of the caster, who has to stay visible while the hit stop
	# holds this very frame.
	var r := radius * lerpf(0.34, 1.0, 1.0 - pow(1.0 - t, 3.0))
	var fade := 1.0 - t
	draw_circle(Vector2.ZERO, r, Color(tint.r, tint.g, tint.b, 0.12 * fade))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 72, Color(tint.r, tint.g, tint.b, fade * 0.45), 20.0 * fade + 2.0)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 72, Color(1.25, 1.2, 1.4, fade), 6.0 * fade + 1.0)
	draw_arc(Vector2.ZERO, r * 0.78, age * 3.0, age * 3.0 + TAU * 0.8, 56, Color(0.4, 1.2, 1.5, 0.7 * fade), 6.0 * fade + 1.0)
