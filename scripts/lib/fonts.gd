class_name Fonts
extends RefCounted

# The game's own handwriting: a fat marker for headings and numbers, a lighter
# pen for sentences. Made by tests/art/make_font.py.
static var _display: Font = null
static var _body: Font = null

static func display() -> Font:
	if _display == null: _display = load("res://assets/fonts/Slimehand-Marker.ttf")
	return _display

static func body() -> Font:
	if _body == null: _body = load("res://assets/fonts/Slimehand.ttf")
	return _body
