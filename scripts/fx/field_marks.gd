class_name FieldMarks
extends Node2D

# Everything painted on the ground to say what is about to happen there: where
# a slime is coming up, and where something is going to land.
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

# A cross somebody has painted on the grass, with the grass starting to move.
func draw_arrival(mark: Dictionary) -> void:
	var t: float = 1.0 - clampf(mark.timer / mark.total, 0.0, 1.0)
	var reach: float = float(mark.def.radius) * (1.45 if mark.elite else 1.05)
	var beat := 1.0 + 0.10 * sin(t * t * 40.0)
	var grow := minf(1.0, t * 6.0)
	draw_set_transform(mark.at + Vector2(sin(t * t * 90.0) * 2.0 * t, 14), 0.0, Vector2(1.0, 0.62) * grow * beat)
	draw_circle(Vector2.ZERO, reach * 1.25, ActorRig.shade)
	var colour := Paint.YELLOW if mark.elite else Paint.RED
	for turn in [0.72, -0.72]:
		var arm := Vector2.from_angle(turn) * reach
		draw_line(-arm, arm, Paint.INK, 15.0)
		draw_circle(-arm, 7.5, Paint.INK)
		draw_circle(arm, 7.5, Paint.INK)
	for turn in [0.72, -0.72]:
		var arm := Vector2.from_angle(turn) * reach
		draw_line(-arm, arm, colour, 7.0)
	draw_set_transform(Vector2.ZERO)

# Drawn at the real radius from the very first frame. A warning ring that grows
# into place understates the danger right up until it is too late to leave it.
func draw_warning(blast: Dictionary) -> void:
	var total := maxf(float(blast.get("total", 1.0)), 0.01)
	var t := clampf(1.0 - blast.timer / total, 0.0, 1.0)
	danger_ring(self, blast.at, float(blast.spec.get("radius", 150.0)), t, float(blast.timer) * 0.6)

# A red ring, dashed by hand, filling from the middle. The fill touches the edge
# at the moment it goes off.
static func danger_ring(canvas: CanvasItem, at: Vector2, reach: float, t: float, turn: float = 0.0) -> void:
	canvas.draw_circle(at, reach, Color(Paint.RED, 0.20))
	canvas.draw_circle(at, reach * t, Color(Paint.RED, 0.30))
	var dashes := maxi(8, int(reach / 9.0))
	for i in range(dashes):
		var a := TAU * float(i) / float(dashes) + turn
		canvas.draw_arc(at, reach - 3.0, a, a + TAU / float(dashes) * 0.62, 5, Paint.INK, 11.0, true)
		canvas.draw_arc(at, reach - 3.0, a + 0.012, a + TAU / float(dashes) * 0.62 - 0.012, 5, Paint.RED, 5.0, true)

func draw_lob(blast: Dictionary) -> void:
	var t := clampf(1.0 - blast.timer / maxf(float(blast.total), 0.01), 0.0, 1.0)
	var from: Vector2 = blast.from
	var to: Vector2 = blast.at
	if from.distance_to(to) < 12.0: return
	var c: Color = blast.get("colour", Paint.PURPLE)
	var over := from.lerp(to, t)
	# Its shadow runs along the floor underneath, which is what gives it height.
	draw_set_transform(over + Vector2(0, 12), 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 15.0, Color(Paint.INK, 0.28))
	draw_set_transform(over + Vector2(0, -sin(t * PI) * (150.0 + from.distance_to(to) * 0.28)), t * 9.0)
	draw_circle(Vector2.ZERO, 18.0, Paint.INK, true, -1.0, true)
	draw_circle(Vector2.ZERO, 13.0, c, true, -1.0, true)
	draw_circle(Vector2(-5, -5), 4.0, Paint.WHITE, true, -1.0, true)
	draw_circle(Vector2(5, 4), 2.6, c.darkened(0.3), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
