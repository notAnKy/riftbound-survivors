class_name WeaponRack
extends Node2D

# The weapons a slime is carrying, held round the body.
#
# Two of these per player, one behind the body and one in front of it, so the
# rack wraps around the slime instead of lying on top of it.
const REACH := Vector2(57.0, 33.0)
const CENTRE := Vector2(0, 5)
# Half the width of a weapon at rest.
const SIZE := 29.0
# How far along its own art the business end is.
const TIP := 0.82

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
	# Carried, so they go up and down with whoever is carrying them.
	var bob := Vector2(0, -player.rig.height() * 0.8) + player.rig.jab * 0.6
	for i in range(count):
		var weapon: Weapon = player.weapons[i]
		if weapon.kind() == "orbital":
			if front == (sin(weapon.orbit) >= 0.0): draw_orbital(weapon)
			continue
		var slot := slot_offset(i, count)
		var swing := is_instance_valid(weapon.swinging)
		# In the middle of a swing the weapon is out there, not in here.
		if swing or front != (slot.y >= CENTRE.y): continue
		var heading := Vector2.from_angle(weapon.aim)
		var left := heading.x < 0.0
		var at := slot + bob + Vector2(0, sin(age * 3.2 + float(i) * 1.7) * 1.6) - heading * weapon.recoil * 10.0
		# A sword at rest is held up, not pointed at people.
		var turn := weapon.aim - weapon.recoil * 0.20 * (-1.0 if left else 1.0)
		if weapon.kind() == "melee": turn = -PI * 0.5 + (0.55 if slot.x >= 0.0 else -0.55)
		draw_weapon(weapon, at, turn, SIZE * (1.0 + 0.05 * float(weapon.tier - 1)), left)
	draw_set_transform(Vector2.ZERO)

func draw_weapon(weapon: Weapon, at: Vector2, turn: float, half: float, left: bool) -> void:
	draw_set_transform(at, turn, Vector2(1.0, -1.0 if left else 1.0))
	Icons.weapon(self, weapon.id, Vector2.ZERO, half, weapon.def().color)

func draw_orbital(weapon: Weapon) -> void:
	var spot := Vector2.from_angle(weapon.orbit) * weapon.orbit_radius
	# On a rope, because it has to be held by somebody.
	draw_line(CENTRE, spot, Paint.INK, 7.0, true)
	draw_line(CENTRE, spot, Color("d9c7a0"), 2.6, true)
	var half := float(weapon.def().get("orbit_hit", 34.0)) * (1.0 + weapon.recoil * 0.18)
	draw_set_transform(spot, weapon.orbit * 2.0)
	Icons.weapon(self, weapon.id, Vector2.ZERO, half * 1.12, weapon.def().color)
	draw_set_transform(Vector2.ZERO)
