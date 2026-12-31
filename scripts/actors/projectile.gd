class_name Projectile
extends Area2D

# Reported so the session can pay lifesteal without the projectile needing a
# reference back to the player.
signal dealt_damage(amount: float)
# Purely for show: what was struck, and from which way.
signal struck(at: Vector2, heading: float, colour: Color, crit: bool)
# A rocket reached the end of its flight, by hitting something or by running out.
signal burst(at: Vector2)

# How big each shot is to the things it can hit. The drawings below are made to
# these sizes: what looks like a hit is one, and what looks like a miss is too.
const HIT := {"orb": 9.0, "bolt": 9.0, "star": 14.0, "pellet": 8.0, "needle": 8.0, "tracer": 9.0, "spear": 12.0, "slug": 9.0,
	"dart": 11.0, "rocket": 13.0, "flame": 17.0, "disc": 24.0}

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
var wobble := randf() * TAU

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
	if is_hostile: look = "orb"
	resize()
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
	resize()
	queue_redraw()

func resize() -> void:
	radius = float(HIT.get(look, 9.0))
	var body := get_node_or_null("Shape") as CollisionShape2D
	if body == null: return
	var circle := CircleShape2D.new()
	circle.radius = radius
	body.shape = circle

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
		"disc": rotation += delta * 22.0
		"star": rotation += delta * 9.0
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
# is drawn once in its life. Fire is the exception: it grows as it goes.
func _draw() -> void:
	var ink := Paint.INK
	var white := Paint.WHITE
	match look:
		"orb":
			# Theirs. One colour, bigger and slower than anything of yours.
			ball(Vector2.ZERO, 9.0, Paint.RED)
			tail(26.0, 8.0, Paint.RED)
		"star": shape(star_points(4, 19.0, 7.0), Color("8ff07a"))
		"pellet": ball(Vector2.ZERO, 5.5, Paint.ORANGE)
		"needle": bar(-11.0, 9.0, 3.0, Paint.YELLOW)
		"tracer":
			tail(64.0, 5.0, white)
			bar(-13.0, 12.0, 4.5, color)
		"spear":
			tail(40.0, 5.0, white)
			bar(-26.0, 14.0, 2.6, Paint.WOOD_LIGHT)
			shape(PackedVector2Array([Vector2(28, 0), Vector2(8, 11), Vector2(12, 0), Vector2(8, -11)]), Paint.GREY.lightened(0.4))
			shape(PackedVector2Array([Vector2(-20, 0), Vector2(-32, 9), Vector2(-26, 0), Vector2(-32, -9)]), Paint.RED)
		"slug":
			tail(24.0, 5.0, white)
			bar(-14.0, 12.0, 3.0, Paint.GREY.lightened(0.45))
			bar(-15.0, -12.0, 8.0, Paint.GREY.lightened(0.45))
		"dart":
			# A wasp, from above.
			for side in [-1.0, 1.0]:
				draw_set_transform(Vector2(-2, side * 8.0), side * 0.5)
				draw_circle(Vector2(0, side * 3.0), 8.5, ink, true, -1.0, true)
				draw_circle(Vector2(0, side * 3.0), 5.0, white, true, -1.0, true)
			draw_set_transform(Vector2.ZERO)
			bar(-9.0, 8.0, 7.5, Paint.YELLOW)
			for x in [-6.0, 1.0]: draw_line(Vector2(x, -6), Vector2(x, 6), ink, 3.4)
			draw_circle(Vector2(12, -2.6), 1.7, ink)
			draw_circle(Vector2(12, 2.6), 1.7, ink)
		"rocket":
			tail(38.0, 8.0, Paint.YELLOW)
			tail(24.0, 5.0, Paint.RED)
			bar(-15.0, 10.0, 7.0, Color("66743f"))
			draw_line(Vector2(-4, -7), Vector2(-4, 7), white, 6.0)
			shape(PackedVector2Array([Vector2(28, 0), Vector2(10, 11), Vector2(10, -11)]), Paint.RED)
		"flame":
			var t := clampf(1.0 - life / span, 0.0, 1.0)
			# Swells out of the nozzle, then burns down to nothing.
			var size := flame_size(t)
			var lick := sin(age * 40.0 + wobble) * size * 0.16
			shape(PackedVector2Array([Vector2(size * 1.0, 0), Vector2(size * 0.45, size * 0.75), Vector2(-size * 0.4, size * 0.62 + lick), Vector2(-size * 1.35, lick), Vector2(-size * 0.4, -size * 0.62 + lick), Vector2(size * 0.45, -size * 0.75)]), Paint.RED if t > 0.6 else Paint.ORANGE, 3.0)
			if t < 0.75: draw_circle(Vector2(size * 0.30, 0), size * 0.42, Paint.YELLOW, true, -1.0, true)
		"disc":
			var art := Icons.texture(Icons.WEAPON_PATH % "disc")
			draw_texture_rect(art, Rect2(-29, -29, 58, 58), false)
		_:
			# A plain brass round.
			tail(30.0, 4.0, Paint.YELLOW)
			bar(-8.0, 8.0, 4.5, Color("ffe08a"))
	if crit and not hostile: draw_arc(Vector2.ZERO, 18.0, 0.0, TAU, 20, Paint.YELLOW, 3.0, true)

static func flame_size(t: float) -> float:
	return lerpf(9.0, 25.0, minf(1.0, t * 1.7)) * (1.0 - maxf(0.0, t - 0.72) / 0.28 * 0.75)

static func star_points(points: int, outer: float, inner: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(points * 2): out.append(Vector2.from_angle(PI * i / float(points)) * (outer if i % 2 == 0 else inner))
	return out

func shape(points: PackedVector2Array, fill: Color, ink: float = 4.0) -> void:
	var loop := points.duplicate()
	loop.append(points[0])
	loop.append(points[1])
	draw_polyline(loop, Paint.INK, ink * 2.0, true)
	draw_colored_polygon(points, fill)

func ball(at: Vector2, r: float, fill: Color) -> void:
	draw_circle(at, r + 4.0, Paint.INK, true, -1.0, true)
	draw_circle(at, r, fill, true, -1.0, true)
	draw_circle(at + Vector2(-r, -r) * 0.32, r * 0.28, Paint.WHITE, true, -1.0, true)

# A rounded bar from x to x, `half` thick each side.
func bar(from: float, to: float, half: float, fill: Color) -> void:
	for pass_at in [[4.0, Paint.INK], [0.0, fill]]:
		var h: float = half + pass_at[0]
		draw_line(Vector2(from, 0), Vector2(to, 0), pass_at[1], h * 2.0)
		draw_circle(Vector2(from, 0), h, pass_at[1], true, -1.0, true)
		draw_circle(Vector2(to, 0), h, pass_at[1], true, -1.0, true)

# A flat streak behind the shot, tapering to a point.
func tail(length: float, half: float, fill: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(0, -half), Vector2(-length, 0), Vector2(0, half)]), fill)
