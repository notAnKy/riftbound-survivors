class_name NovaBlast
extends Node2D

# The shockwave of a stomp running out along the floor. Pure visual: the damage
# is dealt by GameSession on the frame the slime lands.
const DURATION := 0.34

var radius := 300.0
var age := 0.0

func _process(delta: float) -> void:
	age += delta
	queue_redraw()
	if age >= DURATION: queue_free()

func _draw() -> void:
	var t := clampf(age / DURATION, 0.0, 1.0)
	var r := radius * lerpf(0.25, 1.0, 1.0 - pow(1.0 - t, 2.4))
	var thick := 34.0 * (1.0 - t)
	if thick < 1.0: return
	# Ragged, and never the same rag twice.
	var ring := PackedVector2Array()
	for i in range(49):
		var a := TAU * float(i) / 48.0
		ring.append(Vector2.from_angle(a) * (r + (9.0 if i % 2 == 0 else -5.0) * (1.0 - t)))
	draw_polyline(ring, Paint.INK, thick + 11.0, true)
	draw_polyline(ring, Paint.WHITE, thick, true)
