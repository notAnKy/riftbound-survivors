class_name PostFx
extends CanvasLayer

# The glow and the full screen pass. Sits between the world (layer 0) and the
# UI, so nothing here can ever make a menu harder to read.

var pane := ColorRect.new()
var mat := ShaderMaterial.new()
var env := WorldEnvironment.new()

var hurt := 0.0
var split := 0.0
var low := 0.0
var blur := 0.0
var blur_goal := 0.0
var dim := 0.0
var dim_goal := 0.0
var ripples: Array[Dictionary] = []
var enabled := true

func _ready() -> void:
	layer = 1
	process_mode = Node.PROCESS_MODE_ALWAYS
	mat.shader = load("res://shaders/post.gdshader")
	pane.material = mat
	pane.size = GameUI.SCREEN
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pane)
	var e := Environment.new()
	e.background_mode = Environment.BG_CANVAS
	e.background_canvas_max_layer = 0
	e.glow_enabled = true
	e.glow_normalized = false
	e.glow_intensity = 0.38
	e.glow_strength = 1.05
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.05
	e.glow_hdr_scale = 1.2
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in range(7): e.set_glow_level(i, [0.0, 0.7, 1.0, 0.7, 0.35, 0.0, 0.0][i])
	env.environment = e
	add_child(env)

func set_quality(index: int) -> void:
	env.environment.glow_enabled = index > 0

func bump(amount: float) -> void:
	split = minf(0.011, split + amount)

# `at` in screen pixels.
func ripple(at: Vector2, strength: float, reach: float) -> void:
	if ripples.size() >= 2: ripples.pop_front()
	ripples.append({"at": at / GameUI.SCREEN, "age": 0.0, "strength": strength, "reach": reach / GameUI.SCREEN.y})

func clear() -> void:
	hurt = 0.0
	split = 0.0
	low = 0.0
	ripples.clear()

const RIPPLE_TIME := 0.55

func _process(delta: float) -> void:
	hurt = move_toward(hurt, 0.0, delta * 2.4)
	split = move_toward(split, 0.0, delta * 0.030)
	blur = lerpf(blur, blur_goal, 1.0 - exp(-delta * 14.0))
	dim = lerpf(dim, dim_goal, 1.0 - exp(-delta * 14.0))
	for r in ripples: r.age += delta
	ripples = ripples.filter(func(r: Dictionary) -> bool: return r.age < RIPPLE_TIME)
	mat.set_shader_parameter("hurt", hurt)
	mat.set_shader_parameter("low", low)
	mat.set_shader_parameter("split", split)
	mat.set_shader_parameter("blur", blur)
	mat.set_shader_parameter("dim", dim)
	for i in range(2):
		var packed := Vector4(0.5, 0.5, 9.0, 0.0)
		if i < ripples.size():
			var r := ripples[i]
			var t: float = r.age / RIPPLE_TIME
			packed = Vector4(r.at.x, r.at.y, r.reach * (1.0 - pow(1.0 - t, 2.0)), r.strength * (1.0 - t))
		mat.set_shader_parameter("ripple_a" if i == 0 else "ripple_b", packed)
