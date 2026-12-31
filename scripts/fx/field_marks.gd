class_name FieldMarks
extends Node2D

# Everything painted on the ground to say what is about to happen there: where
# an enemy is coming up, and where something is going to land.
#
# One node reading the session's own lists, so a mark cannot outlive the thing
# it warns about or disagree with it about the radius.
@export var airborne := false
var session: GameSession = null

func _process(_delta: float) -> void:
	if session != null: queue_redraw()

func _draw() -> void:
	if session == null: return
	if airborne:
		for blast in session.pending_blasts:
			if blast.has("from"): draw_lob(blast)
		return
	for mark in session.pending_spawns: draw_arrival(mark)
	for blast in session.pending_blasts: draw_warning(blast)

func draw_arrival(mark: Dictionary) -> void:
	var t: float = 1.0 - clampf(mark.timer / mark.total, 0.0, 1.0)
	var at: Vector2 = mark.at
	var reach: float = float(mark.def.radius) * (1.9 if mark.elite else 1.5)
	var shade := Color(1.9, 1.2, 0.3) if mark.elite else Color(1.7, 0.28, 0.42)
	var beat := 0.55 + 0.45 * sin(t * t * 34.0)
	draw_set_transform(at + Vector2(0, 14), 0.0, Vector2(1.0, 0.5) * (0.6 + 0.4 * minf(1.0, t * 5.0)))
	draw_circle(Vector2.ZERO, reach, Color(shade.r * 0.5, shade.g * 0.4, shade.b * 0.5, 0.22 * beat + 0.10))
	draw_arc(Vector2.ZERO, reach * (1.7 - 0.7 * t), 0.0, TAU, 30, Color(shade.r, shade.g, shade.b, 0.35 + t * 0.5), 4.0)
	for turn in [PI * 0.25, -PI * 0.25]:
		var arm := Vector2.from_angle(turn) * reach * 0.62
		draw_line(-arm, arm, Color(0.07, 0.02, 0.10, 0.8), 14.0)
		draw_line(-arm, arm, Color(shade.r, shade.g, shade.b, 0.45 + 0.55 * beat), 7.0)
	draw_set_transform(Vector2.ZERO)

# Drawn at the real radius from the very first frame. A warning ring that grows
# into place understates the danger right up until it is too late to leave it.
func draw_warning(blast: Dictionary) -> void:
	var total := maxf(float(blast.get("total", 1.0)), 0.01)
	var t := clampf(1.0 - blast.timer / total, 0.0, 1.0)
	var reach := float(blast.spec.get("radius", 150.0))
	var c: Color = blast.get("colour", Color(1.0, 0.45, 0.25))
	var beat := 0.5 + 0.5 * sin(t * t * TAU * 5.0)
	draw_set_transform(blast.at)
	draw_circle(Vector2.ZERO, reach, Color(c.r, c.g * 0.6, c.b * 0.6, 0.14 + 0.08 * beat))
	# The fill reaches the edge exactly when it goes off.
	draw_circle(Vector2.ZERO, reach * t, Color(c.r * 1.2, c.g * 0.8, c.b * 0.8, 0.20))
	draw_arc(Vector2.ZERO, reach, 0.0, TAU, 64, Color(c.r * 1.9, c.g * 1.2, c.b * 1.2, 0.65 + 0.35 * beat), 5.0)
	for i in range(12):
		var a := TAU * float(i) / 12.0 + t * 0.9
		draw_line(Vector2.from_angle(a) * (reach - 16.0), Vector2.from_angle(a) * (reach - 5.0), Color(c.r * 1.7, c.g, c.b, 0.8), 5.0)
	draw_set_transform(Vector2.ZERO)

func draw_lob(blast: Dictionary) -> void:
	var t := clampf(1.0 - blast.timer / maxf(float(blast.total), 0.01), 0.0, 1.0)
	var from: Vector2 = blast.from
	var to: Vector2 = blast.at
	if from.distance_to(to) < 12.0: return
	var c: Color = blast.get("colour", Color(1.0, 0.45, 0.25))
	for i in range(6, -1, -1):
		var k := maxf(0.0, t - float(i) * 0.025)
		var at := from.lerp(to, k) + Vector2(0, -sin(k * PI) * (150.0 + from.distance_to(to) * 0.28))
		var fade := 1.0 - float(i) / 7.0
		if i > 0: draw_circle(at, 11.0 * fade, Color(c.r * 1.4, c.g * 1.4, c.b * 1.4, 0.35 * fade))
		else:
			draw_circle(at, 17.0, Color("1b1029"))
			draw_circle(at, 13.0, Color(c.r * 1.3, c.g * 1.3, c.b * 1.3))
			draw_circle(at + Vector2(-4, -4), 4.5, Color(2.0, 2.0, 2.0))
	draw_set_transform(Vector2.ZERO)
