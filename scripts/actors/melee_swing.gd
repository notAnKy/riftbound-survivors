class_name MeleeSwing
extends Node2D

# One swing of a sword or a hammer, from wind-up to follow-through.
#
# This is the swing, not a picture of one. The blade the player sees and the
# blade that hurts are the same line: `turn_to` moves it, and whatever it passes
# over between one tick and the next is what it hits. The weapon is drawn along
# that line with its tip at `reach`, so nothing is hit that it does not touch.

const STEPS := 14
# The part of the swing before the blade starts to move, and after it stops.
const WIND := 0.16
const REST := 0.20

var owner_seat: Survivor = null
var weapon: Weapon = null
var facing := 0.0
var arc := 2.0
var reach := 150.0
var tint := Color.WHITE
var span := 0.26
var age := 0.0
# Which way round it goes. Alternates, like an arm does.
var side := 1.0
var struck: Array[Node] = []

func setup(who: Survivor, from: Weapon, angle: float, spread: float, distance: float, seconds: float, colour: Color, way: float) -> void:
	owner_seat = who
	weapon = from
	facing = angle
	arc = spread
	reach = distance
	span = seconds
	tint = colour
	side = way

# How far round the blade is, 0..1, at a moment of the swing.
static func sweep(t: float) -> float:
	var k := clampf((t - WIND) / (1.0 - WIND - REST), 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)

func angle_at(moment: float) -> float:
	return facing + (sweep(moment / span) - 0.5) * arc * side

func angle_now() -> float:
	return angle_at(age)

func done() -> bool:
	return age >= span

# Moves the blade on and returns everything it went through on the way.
func turn_to(delta: float, enemies: Array, from: Vector2) -> Array[Enemy]:
	var before := sweep(age / span)
	age += delta
	var after := sweep(age / span)
	position = from
	queue_redraw()
	var hit: Array[Enemy] = []
	if after <= before: return hit
	for node in enemies:
		var enemy := node as Enemy
		if enemy == null or not enemy.alive or enemy in struck: continue
		var offset := enemy.position - from
		var far := offset.length()
		if far > reach + enemy.radius: continue
		# Where this body sits along the arc, and how much of the arc it fills.
		var at := angle_difference(facing, offset.angle()) * side / arc + 0.5
		var wide := (asin(clampf(enemy.radius / maxf(far, enemy.radius), 0.0, 1.0)) if far > enemy.radius else PI) / arc
		if at + wide < before or at - wide > after: continue
		struck.append(enemy)
		hit.append(enemy)
	return hit

# The mark the blade leaves in the air: a flat inked crescent with the tip of
# the weapon at its front.
func _draw() -> void:
	var t := age / span
	var lead := sweep(t)
	var trail := sweep(t - 0.26)
	if lead - trail > 0.02:
		crescent(trail, lead, 5.0, Paint.INK)
		crescent(trail + (lead - trail) * 0.06, lead, 0.0, Paint.WHITE)
	draw_weapon(t)

# Out of the hand, round, and back.
func draw_weapon(t: float) -> void:
	var player := owner_seat.player
	var home := WeaponRack.slot_offset(maxi(0, owner_seat.weapons.find(weapon)), owner_seat.weapons.size()) + Vector2(0, -player.rig.height() * 0.8)
	var out := smoothstep(0.0, WIND, t) * (1.0 - smoothstep(1.0 - REST, 1.0, t))
	var angle := angle_now()
	var half := lerpf(WeaponRack.SIZE, clampf(reach * 0.34, WeaponRack.SIZE, 74.0), out)
	var at := home.lerp(Vector2.from_angle(angle) * (reach - half * WeaponRack.TIP), out)
	draw_set_transform(at, angle, Vector2(1.0, side))
	Icons.weapon(self, weapon.id, Vector2.ZERO, half, tint)
	draw_set_transform(Vector2.ZERO)

func crescent(from: float, to: float, grow: float, colour: Color, bite: float = 0.0) -> void:
	var points := PackedVector2Array()
	var back := PackedVector2Array()
	for i in range(STEPS + 1):
		var k := float(i) / float(STEPS)
		var out := Vector2.from_angle(facing + (lerpf(from, to, k) - 0.5) * arc * side)
		points.append(out * (reach + grow))
		back.append(out * (reach * (1.0 - 0.40 * sin(k * PI * 0.5) * (1.0 - bite)) - grow))
	back.reverse()
	points.append_array(back)
	if Geometry2D.triangulate_polygon(points).size() > 0: draw_colored_polygon(points, colour)
