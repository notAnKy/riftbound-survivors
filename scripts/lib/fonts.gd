class_name Fonts
extends RefCounted

# The two faces the whole game is set in, built once and shared.
#
# Orbitron ships as one variable file whose default weight is the thinnest. The
# weight axis has to be named by its OpenType tag, as a number: passing the
# string "wght" is accepted and silently does nothing, which is how every title
# in the game spent its life in Regular.
static var _display: Font = null
static var _body: Font = null
static var _light: Font = null

static func display() -> Font:
	if _display == null:
		var heavy := FontVariation.new()
		heavy.base_font = load("res://assets/fonts/Orbitron.ttf")
		heavy.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
		_display = heavy
	return _display

static func body() -> Font:
	if _body == null: _body = load("res://assets/fonts/Rajdhani-Bold.ttf")
	return _body

static func light() -> Font:
	if _light == null: _light = load("res://assets/fonts/Rajdhani-SemiBold.ttf")
	return _light
