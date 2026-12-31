class_name Pickup
extends Area2D

signal collected(value: int, kind: String)

const KIND_MATERIAL := "material"
const KIND_HEALTH := "health"

const SCATTER_MIN := 90.0
const SCATTER_MAX := 230.0
const SCATTER_DRAG := 460.0
const PULL_ACCEL := 3600.0
const PULL_SPEED := 1150.0
const REACHED := 24.0
const HOP_TIME := 0.42

var value := 1
var kind := KIND_MATERIAL
var target: Node2D = null
var velocity := Vector2.ZERO
var age := 0.0
var spin := 0.0
var gem := Sprite2D.new()

func setup(at: Vector2, amount: int, pickup_kind: String = KIND_MATERIAL) -> void:
	# Set before the node enters the tree, so use the local transform.
	position = at
	value = amount
	kind = pickup_kind
	spin = randf() * TAU
	# A short outward scatter, so several kills in one spot do not pile every
	# drop onto a single pixel.
	velocity = Vector2.RIGHT.rotated(randf() * TAU) * randf_range(SCATTER_MIN, SCATTER_MAX)
	gem.texture = Icons.texture(Icons.HUD_PATH % ("heart" if kind == KIND_HEALTH else "shard"))
	queue_redraw()

func _ready() -> void:
	gem.texture = Icons.texture(Icons.HUD_PATH % ("heart" if kind == KIND_HEALTH else "shard"))
	add_child(gem)

func size() -> float:
	return 0.46 if kind == KIND_HEALTH else 0.27 + minf(0.34, sqrt(float(value)) * 0.055)

func attract(to: Node2D) -> void:
	target = to
	z_index = 9

func _physics_process(delta: float) -> void:
	age += delta
	if target != null and is_instance_valid(target):
		var to_target := target.global_position - global_position
		if to_target.length() < REACHED:
			collected.emit(value, kind)
			queue_free()
			return
		# Accelerating rather than moving at a fixed speed is what makes a
		# pickup visibly snap to the player once it enters the magnet.
		velocity = velocity.move_toward(to_target.normalized() * PULL_SPEED, PULL_ACCEL * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, SCATTER_DRAG * delta)
	position += velocity * delta

func _process(_delta: float) -> void:
	# Tossed out of the body, two bounces, then hovering and turning in place.
	var hop := 0.0
	if age < HOP_TIME: hop = sin(age / HOP_TIME * PI) * 34.0
	elif age < HOP_TIME * 1.6: hop = sin((age - HOP_TIME) / (HOP_TIME * 0.6) * PI) * 10.0
	else: hop = 5.0 + sin(age * 4.0 + spin) * 4.0
	gem.position = Vector2(0, -8.0 - hop)
	var s := size()
	if kind == KIND_HEALTH: gem.scale = Vector2.ONE * s * (1.0 + 0.09 * absf(sin(age * 4.5)))
	else: gem.scale = Vector2(s * (0.55 + 0.45 * absf(cos(age * 3.4 + spin))), s)
	# A glint as each face comes round.
	var glint := 1.0 + 0.8 * pow(absf(cos(age * 3.4 + spin)), 10.0)
	gem.self_modulate = Color(glint, glint, glint)
	if target != null:
		var fast := clampf(velocity.length() / PULL_SPEED, 0.0, 1.0)
		gem.position = Vector2(0, -8)
		gem.rotation = velocity.angle() + PI * 0.5
		gem.scale = Vector2(s * (1.0 - fast * 0.3), s * (1.0 + fast * 0.9))

func _draw() -> void:
	var reach := 100.0 * size()
	draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, reach * 0.55, Color(0.03, 0.01, 0.06, 0.35))
	draw_circle(Vector2.ZERO, reach * 0.95, Color(0.9, 0.2, 0.3, 0.10) if kind == KIND_HEALTH else Color(0.2, 0.9, 0.6, 0.07))
	draw_set_transform(Vector2.ZERO)
