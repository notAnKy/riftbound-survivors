class_name WeaponRack
extends Node2D

# The weapons a survivor is carrying, floating round the body.
#
# Two of these per player, one behind the body and one in front of it, so the
# rack wraps around the character instead of lying on top of it.
const REACH := Vector2(50.0, 32.0)
const CENTRE := Vector2(0, 8)
const SIZE := 25.0

@export var front := false
var age := 0.0

static func slot_offset(index: int, count: int) -> Vector2:
	# One weapon sits in the right hand. More of them fan out evenly from there.
	var angle := TAU * float(index) / float(maxi(1, count)) + (0.45 if count > 1 else 0.2)
	return CENTRE + Vector2(cos(angle) * REACH.x, sin(angle) * REACH.y)

func _process(delta: float) -> void:
	age += delta
	queue_redraw()

func _draw() -> void:
	var player := get_parent() as Player
	if player == null or player.downed: return
	var count := player.weapons.size()
	for i in range(count):
		var weapon: Weapon = player.weapons[i]
		if weapon.kind() == "orbital":
			if front == (sin(weapon.orbit) >= 0.0): draw_orbital(weapon)
			continue
		var slot := slot_offset(i, count)
		if front != (slot.y >= CENTRE.y): continue
		var heading := Vector2.from_angle(weapon.aim)
		var at := slot + Vector2(0, sin(age * 3.2 + float(i) * 1.7) * 2.2)
		var turn := weapon.aim
		var left := heading.x < 0.0
		if weapon.swing > 0.0:
			# The weapon itself is thrown out along the sweep it is making.
			var t := 1.0 - weapon.swing
			var out := sin(t * PI)
			turn = weapon.aim + lerpf(-0.5, 0.5, t * t * (3.0 - 2.0 * t)) * weapon.swing_arc
			at = at.lerp(Vector2.from_angle(turn) * weapon.swing_reach * 0.62, out)
		else:
			at -= heading * weapon.recoil * 11.0
			turn -= weapon.recoil * 0.22 * (-1.0 if left else 1.0)
		var grow := SIZE * (1.0 + 0.05 * float(weapon.tier - 1)) * (1.0 + (0.5 * sin((1.0 - weapon.swing) * PI) if weapon.swing > 0.0 else 0.0))
		draw_set_transform(at, turn, Vector2(1.0, -1.0 if left else 1.0))
		Icons.weapon(self, weapon.id, Vector2.ZERO, grow, weapon.def().color)
	draw_set_transform(Vector2.ZERO)

func draw_orbital(weapon: Weapon) -> void:
	var spot := Vector2.from_angle(weapon.orbit) * weapon.orbit_radius
	var glow: Color = weapon.def().color
	for i in range(1, 9):
		var back := Vector2.from_angle(weapon.orbit - float(i) * 0.09) * weapon.orbit_radius
		draw_circle(back, 15.0 - float(i) * 1.5, Color(glow.r * 1.4, glow.g * 1.4, glow.b * 1.4, 0.24 * (1.0 - float(i) / 9.0)))
	draw_circle(spot, 25.0, Color(glow.r * 1.3, glow.g * 1.3, glow.b * 1.3, 0.22 + weapon.recoil * 0.4))
	draw_set_transform(spot, weapon.orbit * 1.5, Vector2.ONE * (1.0 + weapon.recoil * 0.25))
	Icons.weapon(self, weapon.id, Vector2.ZERO, 27.0, glow)
	draw_set_transform(Vector2.ZERO)
