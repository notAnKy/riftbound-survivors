class_name Enemy
extends CharacterBody2D

signal died(at: Vector2, material_value: int, was_boss: bool, definition: Dictionary)
signal damaged(at: Vector2, amount: float, crit: bool)
signal wants_shot(from: Vector2, direction: Vector2, damage: float, shot_speed: float)
# A blast that lands somewhere after a delay, marked on the ground until it does.
signal wants_blast(at: Vector2, radius: float, damage: float, delay: float, lobbed_from: Vector2)
signal wants_spawn(id: String, count: int)
signal wants_heal(at: Vector2, reach: float, share: float)
# For show: this body is about to stop existing, and here is everything needed
# to make a mess of it.
signal popped(body: Enemy)
signal telegraphed(at: Vector2, boss: bool)
signal burning(at: Vector2)
# A boss that has just lost its temper.
signal raged(body: Enemy)
# Came down from a hop.
signal landed(body: Enemy)

# Canvas pixels per pixel of radius. Set so that the drawing is a hair wider
# than the body: a shot that touches the slime you see touches the slime.
const SIZE := 4.15

var definition: Dictionary = {}
var hp := 10.0
var max_hp := 10.0
var speed := 60.0
var radius := 16.0
var contact_damage := 8.0
var attack_cooldown := 0.9
var attack_timer := 0.0
var material_value := 1
var behaviour := "chase"
var attack_range := 0.0
var bullet_speed := 0.0
var hit_flash := 0.0
var wobble := 0.0
var knockback := Vector2.ZERO
# Chilled by a hit: a factor on speed and the time left of it.
var slow_timer := 0.0
var slow_factor := 1.0
# Alight: damage per second and how long is left of it.
var burn_timer := 0.0
var burn_rate := 0.0
var burn_tick := 0.0
# Going round something solid: how long for, and which way.
var detour := 0.0
var detour_side := 1.0
var is_elite := false
var is_boss := false
# Charger state machine: approach, wind up on the spot, dash, recover.
var charge_state := "ready"
var charge_timer := 0.0
var charge_dir := Vector2.RIGHT
var age := 0.0
# Boss attacks: the clock, which one comes next, the wind-up in front of it, and
# whatever is still left of the one that is running.
var volley_timer := 0.0
var volley_index := 0
var windup := 0.0
var windup_total := 1.0
var pattern := ""
var queue: Array[Dictionary] = []
# How many times it has lost its temper.
var phase := 0
# A rush: how long this one has left, and how many are still to come.
var rush_time := 0.0
var rush_left := 0
# A leap: where from, where to, and how long until it comes down.
var leap_time := 0.0
var leap_left := 0
var leap_from := Vector2.ZERO
var leap_to := Vector2.ZERO
var alive := true
var tint := Color.WHITE
# Which way the last blow was travelling, so the body goes that way when it goes.
var wound := 0.0
# Whoever this enemy is currently going for. In solo that is the only player
# there is; in co-op it is re-picked every frame, so a crowd splits between the
# two survivors and follows whichever one comes closer.
var player: Player = null
var targets: Array = []

@onready var rig: ActorRig = $Rig

# Everything this emits is in *session* space, not global: what these values
# become is another node's local position -- a bullet, a drop, a damage number,
# a blast -- and handing out global_position there transforms it twice.

# Called straight after add_child().
func configure(def: Dictionary, round_number: int, who: Array, boss: bool = false, elite: bool = false) -> void:
	definition = def
	is_boss = boss
	is_elite = elite and not boss
	targets = who
	player = closest_target()
	behaviour = String(def.behaviour)
	tint = def.get("tint", Color.WHITE)
	if is_boss:
		max_hp = Balance.boss_hp(round_number)
		speed = Balance.BOSS_SPEED_BASE + round_number * Balance.BOSS_SPEED_PER_ROUND
	else:
		max_hp = Balance.enemy_hp(round_number, float(def.hp))
		var roll := randf_range(Balance.ENEMY_SPEED_MIN, Balance.ENEMY_SPEED_MAX)
		speed = (roll + round_number * Balance.ENEMY_SPEED_PER_ROUND) * float(def.speed)
	hp = max_hp
	radius = float(def.radius)
	contact_damage = Balance.enemy_damage(round_number, float(def.damage))
	if is_boss: contact_damage *= Balance.BOSS_DAMAGE
	attack_cooldown = float(def.cooldown)
	attack_timer = randf_range(0.0, attack_cooldown)
	# The first attack waits for the entrance to finish.
	volley_timer = Balance.BOSS_VOLLEY_SECONDS * 0.7
	material_value = int(def.material)
	attack_range = float(def.get("range", 0.0))
	bullet_speed = float(def.get("bullet_speed", 0.0))
	wobble = randf() * TAU
	# An elite is any enemy, scaled up in every direction at once, so the
	# threat reads without needing its own art.
	if is_elite:
		max_hp *= Balance.ELITE_HP
		hp = max_hp
		speed *= Balance.ELITE_SPEED
		radius *= Balance.ELITE_SCALE
		material_value *= Balance.ELITE_MATERIALS
	rig.setup(String(def.texture), radius * SIZE, true)
	rig.floats = bool(def.get("floats", false))
	# Little ones patter, big ones wait between bounds.
	rig.rate = clampf(2.5 * sqrt(19.0 / radius) * sqrt(maxf(float(def.speed), 0.3)), 1.05, 3.6)
	rig.bounce = 0.13 if is_boss else 0.21
	rig.stepped.connect(func(_at: Vector2) -> void: landed.emit(self))
	# A bomb breathes visibly, because it is about to be a problem even dead.
	if def.has("explodes"): rig.swell = 0.06
	# Bosses do not go round trees.
	if is_boss: collision_mask &= ~Layers.SCENERY
	var shape := $Body as CollisionShape2D
	shape.shape = shape.shape.duplicate()
	shape.shape.radius = radius
	reset_physics_interpolation()
	queue_redraw()

# Applied after configure, so the danger ladder scales whatever the round curve
# and the elite roll already produced rather than fighting with them.
func apply_danger(danger: int) -> void:
	if danger <= 0: return
	max_hp *= Balance.danger_hp(danger)
	hp = max_hp
	speed *= Balance.danger_speed(danger)
	material_value = int(ceil(float(material_value) * Balance.danger_materials(danger)))

# The nearest one still standing. A downed survivor is not a target -- its body
# stays in the tree so its inventory survives, and enemies would otherwise pile
# onto a corpse while the live player went unbothered.
func closest_target() -> Player:
	var best: Player = null
	var best_distance := INF
	for node in targets:
		var candidate := node as Player
		if candidate == null or not is_instance_valid(candidate): continue
		if not candidate.alive or candidate.downed: continue
		var distance := position.distance_squared_to(candidate.position)
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best

func _physics_process(delta: float) -> void:
	if not alive: return
	player = closest_target()
	if player == null: return
	age += delta
	attack_timer = maxf(0.0, attack_timer - delta)
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - delta)
		if slow_timer <= 0.0: slow_factor = 1.0
	if burn_timer > 0.0: smoulder(delta)
	if not alive: return
	if leap_time > 0.0:
		tick_leap(delta)
		return
	var to_player := player.position - position
	# Ranges in the catalog are in paces, the same unit speeds are in.
	var distance := to_player.length() / Balance.PACE
	var direction := to_player.normalized()
	rig.look = direction
	# A near-vertical approach keeps whichever way it was already facing, so an
	# enemy directly above does not flicker between the two.
	rig.face_toward(direction.x)
	velocity = steer(delta, direction, distance)
	if is_boss: velocity = tick_boss(delta, velocity)
	# Slow scales the steering only. Knockback is added after, so being shoved
	# is not itself slowed down.
	velocity *= slow_factor
	# Ground is covered in the air. A charge is the one thing that slides.
	if charge_state != "dash": velocity *= rig.drive()
	if detour > 0.0:
		detour -= delta
		velocity = velocity.rotated(detour_side * 1.15)
	# Knockback rides on top of the steering and bleeds off, so a nova throws
	# the crowd outward without permanently changing where they are heading.
	velocity = (velocity + knockback * float(definition.get("weight", 1.0))) * Balance.PACE
	knockback = knockback.move_toward(Vector2.ZERO, 1500.0 * delta)
	# Enemies collide with each other, so a crowd spreads out under its own
	# pressure instead of stacking into one sprite.
	move_and_slide()
	# Head on into a tree: pick a side and commit to it for a moment.
	if detour <= 0.0:
		for i in range(get_slide_collision_count()):
			var hit := get_slide_collision(i)
			if not (hit.get_collider() is StaticBody2D) or hit.get_normal().dot(direction) > -0.55: continue
			if (hit.get_collider() as StaticBody2D).collision_layer != Layers.SCENERY: continue
			detour = 0.35
			detour_side = 1.0 if hit.get_normal().cross(direction) < 0.0 else -1.0
			break
	# Two bodies resolving an overlap in a corner will push each other clean
	# through the wall, and out there nothing can reach them.
	var yard := Arena.BOUNDS.grow(-radius)
	if not yard.has_point(position): position = position.clamp(yard.position, yard.end)
	if not (behaviour in ["shooter", "lobber", "healer"]) or is_boss:
		if to_player.length() < radius + Player.BODY_RADIUS + 5.0 and attack_timer <= 0.0:
			attack_timer = attack_cooldown
			rig.jab = direction * 22.0
			player.hurt(contact_damage)

func steer(delta: float, direction: Vector2, distance: float) -> Vector2:
	match behaviour:
		"weave":
			return direction.rotated(sin(age * 5.0 + wobble) * 0.7) * speed
		"charge":
			return tick_charge(delta, direction, distance)
		"shooter":
			# A beat of wind-up before the shot, so there is something to dodge on.
			if attack_timer <= 0.0 and distance <= attack_range * 1.1:
				attack_timer = attack_cooldown
				rig.jab = -direction * 14.0
				wants_shot.emit(position + direction * radius, direction, contact_damage, bullet_speed)
			rig.stance = -0.8 if attack_timer < 0.28 and distance <= attack_range * 1.1 else 0.0
			return keep_away(direction, distance, attack_range)
		"lobber":
			if attack_timer <= 0.0 and distance <= attack_range * 1.15:
				attack_timer = attack_cooldown
				rig.jab = Vector2(0, -20)
				# Aimed a little ahead of the player, so walking in a straight
				# line is the wrong answer.
				var lead := player.position + player.velocity * randf_range(0.0, 0.55)
				wants_blast.emit(lead, float(definition.get("blast", 92.0)), contact_damage, float(definition.get("flight", 1.0)), position)
			rig.stance = -1.0 if attack_timer < 0.4 else 0.0
			return keep_away(direction, distance, attack_range)
		"healer":
			if attack_timer <= 0.0:
				attack_timer = attack_cooldown
				rig.stance = 0.0
				rig.jab = Vector2(0, -12)
				wants_heal.emit(position, float(definition.get("heal_reach", 240.0)), float(definition.get("heal_share", 0.16)))
			return keep_away(direction, distance, attack_range)
	return direction * speed

# Hold the firing line: close in when out of range, back off when the player
# closes, and drift sideways in between so a line of them is not a wall.
func keep_away(direction: Vector2, distance: float, reach: float) -> Vector2:
	if distance > reach: return direction * speed
	if distance < reach * 0.65: return -direction * speed * 0.55
	return direction.orthogonal() * speed * 0.4 * (1.0 if wobble < PI else -1.0)

func _process(delta: float) -> void:
	hit_flash = maxf(0.0, hit_flash - delta)
	var shade := tint
	# A slowed enemy has to look slowed, or the stat is invisible.
	if slow_timer > 0.0: shade = tint * Color(0.80, 0.92, 1.0)
	if charge_state == "windup" or windup > 0.0:
		shade = shade.lerp(Color(1.0, 0.45, 0.40), 0.45 + 0.35 * sin(age * 34.0))
	rig.tint = shade
	rig.tick(delta, velocity, speed * Balance.PACE, charge_state != "windup" and windup <= 0.0)
	if is_elite or charge_state == "windup" or windup > 0.0 or wears_bar(): queue_redraw()

# --- bosses ------------------------------------------------------------------
#
# A boss that only walks at you is a health bar with legs. Every few seconds it
# stops, crouches and flashes, and then does one of the things on its list. The
# crouch is the whole design: it is always long enough to act on.
#
# It gets angry twice on the way down. Each time it learns something new, waits
# less between attacks and walks faster, so the last third is its own fight.
func tick_boss(delta: float, walk: Vector2) -> Vector2:
	for step in queue: step.wait -= delta
	while not queue.is_empty() and float(queue[0].wait) <= 0.0:
		perform(queue.pop_front())
	if windup > 0.0:
		windup -= delta
		rig.stance = -1.0
		# A rush follows the player with its eyes, then commits.
		if pattern.begins_with("rush") and windup > 0.16: charge_dir = walk_line()
		if windup <= 0.0:
			rig.stance = 0.0
			rig.jab = Vector2(0, -34)
			unleash(pattern)
		return Vector2.ZERO
	if rush_time > 0.0:
		rush_time -= delta
		if rush_time <= 0.0:
			charge_state = "ready"
			rig.stance = 0.0
			if rush_left > 0:
				rush_left -= 1
				wind("rush", 0.42)
				pattern = "rush again"
		return charge_dir * Balance.BOSS_RUSH_SPEED
	if not queue.is_empty(): return walk * 0.35
	volley_timer -= delta
	if volley_timer <= 0.0:
		volley_timer = Balance.BOSS_VOLLEY_SECONDS * float(Balance.BOSS_RAGE_PACE[phase])
		var list := repertoire()
		wind(String(list[volley_index % list.size()]))
		volley_index += 1
	return walk

# Everything it knows so far: what it came with, and what each rage taught it.
func repertoire() -> Array:
	var list: Array = (definition.get("patterns", ["cross", "star"]) as Array).duplicate()
	var learns: Array = definition.get("rage", [])
	for i in range(mini(phase, learns.size())): list.append_array(learns[i])
	return list

func walk_line() -> Vector2:
	return (player.position - position).normalized() if player != null else charge_dir

func wind(which: String, seconds: float = 0.0) -> void:
	pattern = which
	windup_total = seconds if seconds > 0.0 else (0.9 if which == "slam" else (0.7 if which in ["rush", "leap"] else 0.5))
	windup = windup_total
	if which == "rush": charge_dir = walk_line()
	telegraphed.emit(position, true)

# Called as its health crosses a line. It drops what it was doing, throws a ring
# of shots off itself and goes straight into the first of its new tricks.
func rage() -> void:
	phase += 1
	speed *= 1.0 + Balance.BOSS_RAGE_SPEED
	queue.clear()
	windup = 0.0
	rush_time = 0.0
	rush_left = 0
	leap_left = 0
	charge_state = "ready"
	rig.stance = 0.0
	fan(14, randf() * TAU, 0.1, contact_damage * Balance.BOSS_VOLLEY_DAMAGE, 0.7)
	volley_index = repertoire().size() - (definition.get("rage", [[], []])[phase - 1] as Array).size()
	volley_timer = 1.0
	raged.emit(self)

func rush() -> void:
	charge_state = "dash"
	rush_time = Balance.BOSS_RUSH_TIME
	rig.stance = 0.8

func leap() -> void:
	leap_from = position
	var ahead := player.position + player.velocity * 0.3 if player != null else position
	var yard := Arena.BOUNDS.grow(-radius)
	leap_to = ahead.clamp(yard.position, yard.end)
	leap_time = Balance.BOSS_LEAP_TIME
	velocity = Vector2.ZERO
	wants_blast.emit(leap_to, Balance.BOSS_LEAP_REACH, contact_damage, Balance.BOSS_LEAP_TIME, leap_to)

# Over everything on the way, so nothing underneath is touched until it lands.
func tick_leap(delta: float) -> void:
	leap_time = maxf(0.0, leap_time - delta)
	var t := 1.0 - leap_time / Balance.BOSS_LEAP_TIME
	position = leap_from.lerp(leap_to, smoothstep(0.0, 1.0, t))
	rig.lift = sin(t * PI) * 230.0
	rig.stance = 0.8
	if leap_time > 0.0: return
	rig.lift = 0.0
	rig.stance = 0.0
	rig.punch = 1.4
	landed.emit(self)
	fan(8, randf() * TAU, 0.0, contact_damage * Balance.BOSS_VOLLEY_DAMAGE, 0.8)
	if leap_left > 0:
		leap_left -= 1
		wind("leap", 0.4)
		# Not "leap", or unleash would start the count over.
		pattern = "leap again"

func unleash(which: String) -> void:
	var bite := contact_damage * Balance.BOSS_VOLLEY_DAMAGE
	var toward := (player.position - position).angle() if player != null else 0.0
	match which:
		"cross":
			for ring in range(3): fan(4, float(ring) * 0.16, float(ring) * 0.12, bite, 1.0)
		"star":
			# Offset by half a step from the cross, so it comes through the gaps.
			fan(Balance.BOSS_VOLLEY_SPOKES, PI / float(Balance.BOSS_VOLLEY_SPOKES), 0.0, bite, 1.0)
			fan(Balance.BOSS_VOLLEY_SPOKES, 0.0, 0.35, bite, 0.8)
		"spiral":
			for i in range(30): queue.append({"wait": float(i) * 0.06, "angle": toward + float(i) * 0.42, "damage": bite, "speed": 0.95})
		"aimed":
			for burst in range(3):
				for i in range(5): queue.append({"wait": float(burst) * 0.32, "lead": (float(i) - 2.0) * 0.17, "damage": bite, "speed": 1.45})
		"slam":
			wants_blast.emit(position, 270.0, contact_damage, 0.12, position)
			fan(12, 0.0, 0.12, bite, 0.85)
		"rain":
			for i in range(9): queue.append({"wait": float(i) * 0.14, "rain": true, "damage": bite * 1.3})
		"summon":
			wants_spawn.emit(String(definition.get("brood", "husk")), 5 + phase * 2)
		"rush":
			# Straight at the player, and again, and again. The lane is painted
			# first every time.
			rush_left = 1 + phase
			rush()
		"rush again":
			rush()
		"leap":
			leap_left = phase
			leap()
		"leap again":
			leap()
		"quake":
			# The ground goes up in a line, or three of them once it is angry.
			for arm in ([0.0] if phase == 0 else [-0.55, 0.0, 0.55]):
				for i in range(8):
					var at := position + Vector2.from_angle(toward + arm) * (radius + 70.0 + float(i) * 118.0)
					if Arena.BOUNDS.has_point(at): wants_blast.emit(at, 82.0, bite * 1.4, 0.5 + float(i) * 0.11, at)
		"cage":
			# A ring of them round the player with one way out, then the middle.
			if player == null: return
			var heart := player.position
			for i in range(10):
				if i == volley_index % 10: continue
				var at := heart + Vector2.from_angle(TAU * float(i) / 10.0) * 262.0
				if Arena.BOUNDS.has_point(at): wants_blast.emit(at, 84.0, bite * 1.4, 0.95, position)
			wants_blast.emit(heart, 170.0, bite * 1.7, 1.65, position)
		"wall":
			# Rows of shots marching across, each with a door in it somewhere else.
			for row in range(2 + phase):
				var door := randi_range(-4, 4)
				for i in range(-9, 10):
					if absi(i - door) <= 1: continue
					queue.append({"wait": float(row) * 0.75, "angle": toward, "aside": float(i) * 62.0, "damage": bite, "speed": 0.9})
		"whirl":
			# Two arms turning against each other.
			for i in range(26):
				for way in [1.0, -1.0]: queue.append({"wait": float(i) * 0.085, "angle": toward + PI * 0.5 + way * float(i) * 0.31, "damage": bite, "speed": 0.8})
		"ring":
			for i in range(18):
				# One gap, somewhere near the player but not on them.
				if absf(angle_difference(TAU * i / 18.0, toward + 0.75)) < 0.4: continue
				queue.append({"wait": 0.0, "angle": TAU * float(i) / 18.0, "damage": bite, "speed": 0.75})
	queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.wait < b.wait)

func fan(spokes: int, twist: float, wait: float, bite: float, pace: float) -> void:
	for i in range(spokes): queue.append({"wait": wait, "angle": TAU * float(i) / float(spokes) + twist, "damage": bite, "speed": pace})

func perform(step: Dictionary) -> void:
	if step.has("rain"):
		if player == null: return
		var at := player.position + player.velocity * 0.35 + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 260.0)
		wants_blast.emit(at, 95.0, step.damage, 0.95, position)
		return
	var angle: float = step.angle if step.has("angle") else (player.position - position).angle() + float(step.lead)
	var from := position + Vector2.from_angle(angle) * radius + Vector2.from_angle(angle + PI * 0.5) * float(step.get("aside", 0.0))
	wants_shot.emit(from, Vector2.from_angle(angle), step.damage, Balance.BOSS_VOLLEY_SPEED * float(step.speed))

func push(direction: Vector2, force: float) -> void:
	knockback = direction.normalized() * force

# Strongest wins rather than stacking. A crowd taking twenty hits a second would
# otherwise freeze solid, and an enemy that cannot reach you is the immortality
# problem again in another costume.
func chill(factor: float, duration: float) -> void:
	if factor >= 1.0: return
	slow_factor = minf(slow_factor, factor) if slow_timer > 0.0 else factor
	slow_timer = maxf(slow_timer, duration)

# Same rule: the hottest fire wins, a second one only keeps it lit.
func ignite(per_second: float, duration: float) -> void:
	burn_rate = maxf(burn_rate, per_second) if burn_timer > 0.0 else per_second
	burn_timer = maxf(burn_timer, duration)

func smoulder(delta: float) -> void:
	burn_timer = maxf(0.0, burn_timer - delta)
	burn_tick -= delta
	if burn_tick > 0.0: return
	burn_tick = 0.4
	burning.emit(position)
	take_damage(burn_rate * 0.4, false, true)

# A smouldering tick is quiet: the flames already say it is on fire, and a number
# for each would bury the ones that belong to an actual hit.
func take_damage(amount: float, crit: bool = false, quiet: bool = false) -> void:
	if not alive: return
	hp -= amount
	if not quiet:
		hit_flash = 0.07
		# Something the size of a house does not flinch from a pistol.
		rig.hit(0.35 if is_boss else (1.0 if crit else 0.75))
		damaged.emit(position, amount, crit)
	if hp <= 0.0:
		alive = false
		popped.emit(self)
		died.emit(position, material_value, is_boss, definition)
		queue_free()
	elif is_boss and phase < Balance.BOSS_RAGE_AT.size() and hp < max_hp * float(Balance.BOSS_RAGE_AT[phase]): rage()

# Winding up is telegraphed by crouching, glowing and laying the lane out on the
# ground, so a charge is something you can react to.
func tick_charge(delta: float, direction: Vector2, distance: float) -> Vector2:
	charge_timer = maxf(0.0, charge_timer - delta)
	var reach := float(definition.get("charge_range", 320.0))
	match charge_state:
		"windup":
			rig.stance = -1.0
			# Tracks, then commits: the last moment is when to step aside.
			if charge_timer > 0.22: charge_dir = direction
			if charge_timer <= 0.0:
				charge_state = "dash"
				charge_timer = float(definition.get("charge_time", 0.5))
				rig.stance = 0.8
				queue_redraw()
			return Vector2.ZERO
		"dash":
			if charge_timer <= 0.0:
				charge_state = "cool"
				charge_timer = 1.1
				rig.stance = 0.0
			return charge_dir * speed * float(definition.get("charge_speed", 5.0))
		"cool":
			if charge_timer <= 0.0: charge_state = "ready"
			return direction * speed * 0.5
		_:
			if distance < reach:
				charge_state = "windup"
				charge_timer = float(definition.get("charge_windup", 0.65))
				charge_dir = direction
				telegraphed.emit(position, false)
				return Vector2.ZERO
			return direction * speed

# Only things that take a while to kill carry a bar. One over every husk was a
# screen full of red dashes.
func wears_bar() -> bool:
	return not is_boss and hp < max_hp and (is_elite or float(definition.get("hp", 1.0)) >= 2.0)

# What the road it is on does to it.
func toughen(health: float, pace: float, bite: float) -> void:
	max_hp *= health
	hp = max_hp
	speed *= pace
	contact_damage *= bite

# The one that takes after the place it lives.
func dye(colour: Color) -> void:
	tint = colour
	rig.tint = colour

func goo() -> Color:
	return tint if tint != Color.WHITE else definition.get("goo", Color.WHITE)

func _draw() -> void:
	var foot := rig.size * ActorRig.GROUND
	if is_elite:
		# A gold ring on the floor.
		draw_set_transform(Vector2(0, foot), 0.0, Vector2(1.0, 0.42))
		draw_arc(Vector2.ZERO, radius * 1.75, 0.0, TAU, 40, Paint.INK, 12.0, true)
		draw_arc(Vector2.ZERO, radius * 1.75, 0.0, TAU, 40, Paint.YELLOW, 6.0, true)
		draw_set_transform(Vector2.ZERO)
	if charge_state == "windup":
		draw_lane(foot, 1.0 - charge_timer / maxf(float(definition.get("charge_windup", 0.65)), 0.01),
			speed * float(definition.get("charge_speed", 5.0)) * float(definition.get("charge_time", 0.5)) * Balance.PACE)
	if windup > 0.0:
		var t := 1.0 - clampf(windup / windup_total, 0.0, 1.0)
		if pattern == "slam": FieldMarks.danger_ring(self, Vector2.ZERO, 270.0, t, age)
		elif pattern.begins_with("rush"): draw_lane(foot, t, Balance.BOSS_RUSH_SPEED * Balance.BOSS_RUSH_TIME * Balance.PACE)
		else:
			draw_set_transform(Vector2(0, foot), 0.0, Vector2(1.0, 0.42))
			draw_arc(Vector2.ZERO, radius * (2.6 - t * 1.0), 0.0, TAU, 40, Paint.INK, 15.0, true)
			draw_arc(Vector2.ZERO, radius * (2.6 - t * 1.0), 0.0, TAU, 40, Paint.RED, 8.0, true)
			draw_set_transform(Vector2.ZERO)
	if not wears_bar(): return
	var width := maxf(44.0, radius * 2.0)
	var top := -rig.size * 0.42 - 10.0
	draw_rect(Rect2(-width * 0.5 - 4.0, top - 4.0, width + 8.0, 15.0), Paint.INK)
	draw_rect(Rect2(-width * 0.5, top, width, 7.0), Color("3a1a1c"))
	draw_rect(Rect2(-width * 0.5, top, width * clampf(hp / max_hp, 0.0, 1.0), 7.0), Paint.YELLOW if is_elite else Paint.RED)

# Where a charge is about to go: arrows painted along the exact strip it covers.
func draw_lane(foot: float, ready: float, length: float) -> void:
	draw_set_transform(Vector2(0, foot * 0.5), charge_dir.angle())
	draw_rect(Rect2(0, -radius, length, radius * 2.0), Color(Paint.RED, 0.22))
	var steps := int(length / 46.0)
	for i in range(steps):
		var x := 34.0 + float(i) * 46.0
		var on := float(i) / float(steps) < ready
		var arrow := PackedVector2Array([Vector2(x - 12, -radius * 0.6), Vector2(x + 12, 0), Vector2(x - 12, radius * 0.6)])
		draw_polyline(arrow, Paint.INK, 14.0, true)
		draw_polyline(arrow, Paint.RED if on else Paint.WHITE, 7.0, true)
	draw_set_transform(Vector2.ZERO)
