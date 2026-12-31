class_name Projectile
extends Area2D

# Reported so the session can pay lifesteal without the projectile needing a
# reference back to the player.
signal dealt_damage(amount: float)
# Purely for show: what was struck, and from which way.
signal struck(at: Vector2, heading: float, colour: Color, crit: bool)
# A rocket reached the end of its flight, by hitting something or by running out.
signal burst(at: Vector2)

const SKIN := Color(0.10, 0.05, 0.16)

var velocity := Vector2.ZERO
var damage := 10.0
var pierce := 0
var life := 1.0
var span := 1.0
var radius := 5.0
var color := Color.WHITE
var hostile := false
var crit := false
var already_hit: Array[Node] = []
var chase_target: Node2D = null
var chase_strength := 0.0
# Crowd control carried by the shot, set from the shooter's sheet. Both are
# no-ops at their defaults, so a build that never buys into them is unchanged.
var knock := 0.0
var chill_factor := 1.0
# What the weapon that fired it adds: its silhouette, a blast, a burn, or a
# return trip to whoever threw it.
var look := "bolt"
var blast := 0.0
var burn := 0.0
# Burn from the survivor's items: damage a second, where the weapon's own burn
# is a share of the hit.
var heat := 0.0
var thrower: Node2D = null
var homebound := false
var age := 0.0

func launch(from: Vector2, direction: Vector2, shot_speed: float, shot_damage: float, shot_life: float, shot_color: Color, shot_pierce: int, is_hostile: bool, is_crit: bool = false) -> void:
	position = from
	velocity = direction.normalized() * shot_speed
	damage = shot_damage
	life = shot_life
	span = maxf(shot_life, 0.01)
	color = shot_color
	pierce = shot_pierce
	hostile = is_hostile
	crit = is_crit
	radius = 8.0 if is_hostile else (7.5 if is_crit else 5.5)
	if is_hostile: look = "orb"
	collision_layer = Layers.ENEMY_SHOT if is_hostile else Layers.PLAYER_SHOT
	collision_mask = Layers.WORLD | (Layers.PLAYER if is_hostile else Layers.ENEMY)
	rotation = velocity.angle()
	if is_inside_tree(): reset_physics_interpolation()
	queue_redraw()

# The parts of a weapon that change what its shot is rather than how hard it hits.
func dress(def: Dictionary, from: Node2D) -> void:
	look = String(def.get("look", "bolt"))
	blast = float(def.get("blast", 0.0))
	burn = float(def.get("burn", 0.0))
	if def.get("returns", false):
		thrower = from
		# Reach is the outward leg, and there is a second one.
		span *= 2.0
		life = span
	if look in ["flame", "disc"]:
		var shape := $Shape as CollisionShape2D
		shape.shape = shape.shape.duplicate()
		shape.shape.radius = 20.0 if look == "disc" else 14.0
	queue_redraw()

func controls(push: float, factor: float) -> void:
	knock = push
	chill_factor = factor

# Homing shots keep steering toward whatever they were fired at. They do not
# re-acquire: a dart that loses its target flies straight, which keeps a miss
# possible and stops them feeling like guaranteed damage.
func chase(target: Node2D, strength: float) -> void:
	chase_target = target
	chase_strength = strength

func _physics_process(delta: float) -> void:
	age += delta
	if chase_strength > 0.0 and is_instance_valid(chase_target):
		var wanted: Vector2 = (chase_target.global_position - global_position).normalized() * velocity.length()
		velocity = velocity.lerp(wanted, clampf(chase_strength * delta, 0.0, 1.0))
	if thrower != null: fly_home(delta)
	position += velocity * delta
	life -= delta
	match look:
		"disc": rotation += delta * 26.0
		"flame":
			rotation = velocity.angle()
			velocity *= maxf(0.0, 1.0 - delta * 1.6)
			queue_redraw()
		_: rotation = velocity.angle()
	if life <= 0.0: finish()

# Out, a beat of hang time, and back to the hand. Everything can be hit once on
# each leg, which is the reason to throw one instead of firing a rifle.
func fly_home(delta: float) -> void:
	if not is_instance_valid(thrower): return
	if not homebound:
		if life < span * 0.5:
			homebound = true
			already_hit.clear()
			life = 2.5
		return
	var back := thrower.position - position
	if back.length() < 34.0:
		queue_free()
		return
	velocity = velocity.move_toward(back.normalized() * 820.0, 3400.0 * delta)

func finish() -> void:
	if blast > 0.0: burst.emit(position)
	queue_free()

func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion(): return
	if body is StaticBody2D:
		if thrower != null:
			life = minf(life, span * 0.49)
			return
		struck.emit(position, velocity.angle(), color, false)
		finish()
		return
	if hostile:
		if body is Player:
			body.hurt(damage)
			struck.emit(position, velocity.angle(), color, false)
			queue_free()
		return
	if body is Enemy and not already_hit.has(body):
		already_hit.append(body)
		# Shoved the way the shot was going, which is the direction that reads.
		if knock > 0.0: body.push(velocity.normalized(), knock)
		if chill_factor < 1.0: body.chill(chill_factor, Balance.SLOW_TIME)
		if burn > 0.0 or heat > 0.0: body.ignite(damage * burn + heat, 2.0)
		body.wound = velocity.angle()
		body.take_damage(damage, crit)
		dealt_damage.emit(damage)
		struck.emit(position, velocity.angle(), color, crit)
		if thrower != null: return
		if pierce > 0: pierce -= 1
		else: finish()

# Everything is drawn pointing along +X and the node does the turning, so a shot
# is drawn once in its life. A flame is the exception: it swells as it dies.
func _draw() -> void:
	var r := radius
	var hot := Color(color.r * 1.9, color.g * 1.9, color.b * 1.9)
	var core := Color(2.0, 2.0, 2.0)
	match look:
		"orb":
			# Theirs. Bigger, slower, inked and one colour, so it is never in
			# doubt which of the bright things on screen are coming for you.
			tail(r * 3.6, r * 1.1, 0.5)
			draw_circle(Vector2.ZERO, r + 5.0, SKIN)
			draw_circle(Vector2.ZERO, r + 2.0, Color(1.25, color.g * 0.8, color.b * 1.1))
			draw_circle(Vector2(1.5, -1.5), r * 0.48, Color(1.3, 1.1, 1.2))
		"star":
			tail(r * 7.0, r * 1.1, 0.55)
			var points := PackedVector2Array()
			for i in range(8): points.append(Vector2.from_angle(TAU * i / 8.0) * (r * 2.3 if i % 2 == 0 else r * 0.95))
			draw_colored_polygon(points, hot)
			draw_circle(Vector2.ZERO, r * 0.8, core)
		"pellet":
			tail(r * 4.0, r * 0.8, 0.6)
			draw_circle(Vector2.ZERO, r * 0.95, hot)
			draw_circle(Vector2.ZERO, r * 0.5, core)
		"needle":
			tail(r * 6.5, r * 0.5, 0.7)
			draw_line(Vector2(-r * 1.6, 0), Vector2(r * 1.4, 0), hot, r * 0.8)
			draw_line(Vector2(-r * 0.6, 0), Vector2(r * 1.4, 0), core, r * 0.4)
		"tracer":
			tail(r * 17.0, r * 0.95, 0.75)
			draw_line(Vector2(-r * 6.0, 0), Vector2(r * 2.6, 0), hot, r * 1.15)
			draw_line(Vector2(-r * 4.0, 0), Vector2(r * 2.6, 0), core, r * 0.5)
		"spear":
			tail(r * 15.0, r * 1.9, 0.6)
			draw_colored_polygon(PackedVector2Array([Vector2(r * 5.0, 0), Vector2(-r * 0.5, r * 2.3), Vector2(-r * 1.8, 0), Vector2(-r * 0.5, -r * 2.3)]), hot)
			draw_colored_polygon(PackedVector2Array([Vector2(r * 4.0, 0), Vector2(0, r * 0.9), Vector2(-r * 1.0, 0), Vector2(0, -r * 0.9)]), core)
		"slug":
			tail(r * 5.0, r * 1.2, 0.45)
			draw_circle(Vector2.ZERO, r * 1.75, SKIN)
			draw_circle(Vector2.ZERO, r * 1.3, color)
			draw_circle(Vector2(r * 0.3, -r * 0.4), r * 0.5, core)
		"dart":
			tail(r * 6.0, r * 0.8, 0.6)
			draw_colored_polygon(PackedVector2Array([Vector2(r * 2.6, 0), Vector2(-r * 1.5, r * 1.4), Vector2(-r * 0.7, 0), Vector2(-r * 1.5, -r * 1.4)]), hot)
			draw_circle(Vector2(r * 0.3, 0), r * 0.5, core)
		"rocket":
			tail(r * 7.0, r * 1.5, 0.8, Color(2.0, 1.1, 0.3))
			draw_rect(Rect2(-r * 2.3, -r * 1.35, r * 4.0, r * 2.7), SKIN)
			draw_circle(Vector2(r * 1.7, 0), r * 1.35, SKIN)
			draw_rect(Rect2(-r * 1.9, -r * 0.9, r * 3.4, r * 1.8), color)
			draw_circle(Vector2(r * 1.7, 0), r * 0.9, Color("ff5064"))
		"flame":
			var t := clampf(1.0 - life / span, 0.0, 1.0)
			var size := lerpf(7.0, 30.0, t)
			var fade := 1.0 - t * t
			draw_circle(Vector2.ZERO, size, Color(1.6, 0.35 + 0.5 * (1.0 - t), 0.12, 0.38 * fade))
			draw_circle(Vector2(size * 0.12, 0), size * 0.62, Color(2.1, 1.0 - 0.45 * t, 0.2, 0.55 * fade))
			draw_circle(Vector2(size * 0.2, 0), size * 0.3, Color(2.4, 2.0, 1.1, 0.8 * fade))
		"disc":
			var teeth := PackedVector2Array()
			var inked := PackedVector2Array()
			for i in range(16):
				var out := Vector2.from_angle(TAU * i / 16.0)
				teeth.append(out * (21.0 if i % 2 == 0 else 14.0))
				inked.append(out * (25.0 if i % 2 == 0 else 17.0))
			draw_colored_polygon(inked, SKIN)
			draw_colored_polygon(teeth, Color(0.80, 0.84, 0.95))
			draw_circle(Vector2.ZERO, 10.0, hot)
			draw_circle(Vector2.ZERO, 4.5, SKIN)
			draw_arc(Vector2.ZERO, 23.0, 0.3, 2.4, 14, Color(hot.r, hot.g, hot.b, 0.6), 3.0)
			draw_arc(Vector2.ZERO, 23.0, PI + 0.3, PI + 2.4, 14, Color(hot.r, hot.g, hot.b, 0.6), 3.0)
		_:
			tail(r * 7.5, r * 1.15, 0.6)
			draw_circle(Vector2.ZERO, r * 1.25, hot)
			draw_circle(Vector2(r * 0.3, 0), r * 0.75, core)
	if crit and not hostile: draw_arc(Vector2.ZERO, r * 2.3, 0.0, TAU, 18, Color(2.0, 1.7, 0.6, 0.9), 2.0)

# A tapering streak that fades out behind the shot.
func tail(length: float, half: float, alpha: float, shade: Color = Color(-1, 0, 0)) -> void:
	var c := Color(color.r * 1.3, color.g * 1.3, color.b * 1.3) if shade.r < 0.0 else shade
	draw_polygon(PackedVector2Array([Vector2(0, -half), Vector2(-length, 0), Vector2(0, half)]),
		PackedColorArray([Color(c.r, c.g, c.b, alpha), Color(c.r, c.g, c.b, 0.0), Color(c.r, c.g, c.b, alpha)]))
