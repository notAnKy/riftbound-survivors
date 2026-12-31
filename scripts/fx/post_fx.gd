class_name PostFx
extends CanvasLayer

# One flat sheet between the world (layer 0) and the menus: it darkens the game
# when something is laid over it, and draws the red frame when it hurts.

var pane := ColorRect.new()
var mat := ShaderMaterial.new()

var hurt := 0.0
var low := 0.0
var dim := 0.0
# How far the dark has come in from the corners.
var murk := 0.0
var dim_goal := 0.0

func _ready() -> void:
	layer = 1
	process_mode = Node.PROCESS_MODE_ALWAYS
	mat.shader = load("res://shaders/post.gdshader")
	mat.set_shader_parameter("noise_tex", Arena.noise_texture())
	pane.material = mat
	pane.size = GameUI.SCREEN
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pane)

func clear() -> void:
	hurt = 0.0
	low = 0.0

func _process(delta: float) -> void:
	hurt = move_toward(hurt, 0.0, delta * 2.6)
	dim = lerpf(dim, dim_goal, 1.0 - exp(-delta * 14.0))
	pane.visible = hurt > 0.0 or low > 0.0 or dim > 0.004 or murk > 0.0
	mat.set_shader_parameter("hurt", hurt)
	mat.set_shader_parameter("low", low)
	mat.set_shader_parameter("dim", dim)
	mat.set_shader_parameter("murk", murk)
