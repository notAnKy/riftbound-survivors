class_name UiLayout
extends UiCanvas

# Where everything is. Every clickable thing gets its rectangle from a helper
# below, and menu_action_at hit-tests the same helpers, so a layout change never
# has to be made twice. Entrances and hovers move the *drawing*, never these.

const MARGIN := 48.0

const SHOP_CARDS := 4
# The shop and the pause screen share the display with the character sheet.
const BOARD := Rect2(48, 0, 1392, 1080)
const SHEET := Rect2(1492, 40, 380, 1000)
const SHOP_CARD := Vector2(330, 392)
const SHOP_TOP := 148.0
const CARD_GAP := 24.0
const BUTTON_SIZE := Vector2(300, 62)
const BUTTON_TOP := 566.0
const SLOT_SIZE := Vector2(219, 88)
const SLOT_TOP := 716.0
const SLOT_GAP := 15.0

const UPGRADE_CARD := Vector2(340, 430)
const UPGRADE_TOP := 340.0

const ROW_SIZE := Vector2(560, 74)
const ROW_GAP := 20.0
# Settings has ten rows and they have to fit above MENU_FOOTER, so its rows are
# their own, shorter size rather than the shared menu one.
const SETTINGS_ROW := Vector2(820, 56)
const SETTINGS_GAP := 12.0
const SETTINGS_TOP := 226.0
const PAUSE_TOP := 430.0
const CONFIRM_TOP := 520.0

const MENU_BUTTON := Vector2(460, 68)
const MENU_LEFT := 150.0
const MENU_TOP := 440.0
const MENU_STEP := 82.0
# How much room a menu needs under its last row for the prompts. A test holds
# the whole menu plus this inside the screen, because a list that grows a row is
# exactly what pushes a footer off the bottom, quietly.
const MENU_FOOTER := 126.0

# Co-op gives each player half the display, and the cards wrap into a grid
# rather than shrinking: that is the difference between a readable shop and a
# small one.
const CARD_SIZE := Vector2(412, 250)
const COOP_SLOT := Vector2(278, 62)
const COOP_COLUMNS := 2
const COOP_SLOT_COLUMNS := 3
const COOP_CARD_TOP := 200.0
const COOP_BUTTON_TOP := 744.0
const COOP_SLOT_TOP := 864.0
const COOP_UPGRADE_TOP := 300.0

const LOBBY_BOX_TOP := 200.0
const LOBBY_BOX_HEIGHT := 700.0
const LOBBY_CHIP := Vector2(118, 104)
const LOBBY_CHIP_GAP := 10.0
const LOBBY_CHIP_TOP := 684.0

const GUN_CARD := Vector2(272, 214)
# Room for one slime to stand in.
const FACE_CARD := Vector2(196, 300)
const FACE_TOP := 150.0
# How far the camera looks down when the camp is on screen.
const CAMP_PAN := 250.0
# Whoever is minding the stall, behind the counter.
const KEEPER := Vector2(690, 598)
const ROAD_CARD := Vector2(440, 470)
const ROAD_TOP := 330.0

var game: GameController

# The region the current screen is laid out into. The split screen exists in
# exactly one place: set the pane, draw the screen, and the same code lays out a
# half as readily as the whole display.
var pane := Rect2(Vector2.ZERO, SCREEN)

func use_pane(at_seat: int) -> void:
	if not game.coop:
		pane = Rect2(Vector2.ZERO, SCREEN)
		return
	pane = Rect2(Vector2(SCREEN.x * 0.5 * float(at_seat), 0.0), Vector2(SCREEN.x * 0.5, SCREEN.y))

func row_in(area: Rect2, index: int, count: int, size: Vector2, top: float, gap: float) -> Rect2:
	var total := size.x * count + gap * (count - 1)
	return Rect2(Vector2(area.position.x + (area.size.x - total) * 0.5 + index * (size.x + gap), area.position.y + top), size)

func row_rect(index: int, count: int, size: Vector2, top: float, gap: float) -> Rect2:
	return row_in(pane, index, count, size, top, gap)

func grid_rect(index: int, count: int, columns: int, size: Vector2, top: float, gap: float) -> Rect2:
	var row := index / columns
	var line := row_in(pane, index % columns, mini(columns, maxi(1, count)), size, top, gap)
	line.position.y += float(row) * (size.y + gap)
	return line

# --- shop --------------------------------------------------------------------

func card_rect(index: int) -> Rect2:
	if not game.coop: return row_in(BOARD, index, SHOP_CARDS, SHOP_CARD, SHOP_TOP, CARD_GAP)
	return grid_rect(index, SHOP_CARDS, COOP_COLUMNS, CARD_SIZE, COOP_CARD_TOP, CARD_GAP)

# The pin chip sits in a corner of the card. The rest of the card still buys,
# so the two actions never share a pixel.
func card_lock_rect(index: int) -> Rect2:
	var rect := card_rect(index)
	return Rect2(rect.end.x - 92.0, rect.position.y + 14.0, 78.0, 32.0)

func slot_count() -> int:
	return game.session.weapon_slots

func slot_rect(index: int) -> Rect2:
	if not game.coop:
		# From the left edge however many there are: a three-slot survivor's
		# rack is short, not centred.
		return Rect2(Vector2(BOARD.position.x + float(index) * (SLOT_SIZE.x + SLOT_GAP), SLOT_TOP), SLOT_SIZE)
	return grid_rect(index, slot_count(), COOP_SLOT_COLUMNS, COOP_SLOT, COOP_SLOT_TOP, 12.0)

func slots_bottom() -> float:
	return slot_rect(slot_count() - 1).end.y

func slot_combine_rect(index: int) -> Rect2:
	var rect := slot_rect(index)
	return Rect2(rect.end.x - 84.0, rect.end.y - 35.0, 76.0, 28.0)

func button_top() -> float:
	return COOP_BUTTON_TOP if game.coop else BUTTON_TOP

func reroll_rect() -> Rect2:
	return Rect2(Vector2(card_rect(0).position.x, button_top()), BUTTON_SIZE)

func go_rect() -> Rect2:
	return Rect2(Vector2(card_rect(SHOP_CARDS - 1).end.x - BUTTON_SIZE.x, button_top()), BUTTON_SIZE)

# As many as the roll produced rather than a fixed four.
func upgrade_rect(index: int, at_seat: int = 0) -> Rect2:
	var who := game.session.seat(at_seat)
	var count: int = maxi(1, who.upgrades.size() if who != null else 1)
	if not game.coop: return row_rect(index, count, UPGRADE_CARD, UPGRADE_TOP, 30.0)
	return grid_rect(index, count, COOP_COLUMNS, CARD_SIZE, COOP_UPGRADE_TOP, CARD_GAP)

# --- menus -------------------------------------------------------------------

func menu_button_rect(index: int) -> Rect2:
	return Rect2(Vector2(MENU_LEFT, MENU_TOP + index * MENU_STEP), MENU_BUTTON)

func armory_back_rect() -> Rect2:
	return Rect2(60, 52, 180, 58)

func character_panel_rect() -> Rect2:
	return Rect2(1296, 128, 576, 456)

func face_rect(index: int) -> Rect2:
	return Rect2(Vector2(52.0 + float(index) * (FACE_CARD.x + 8.0), FACE_TOP), FACE_CARD)

# Where that slime stands, in the stage's own space.
static func hero_spot(index: int) -> Vector2:
	return Vector2(52.0 + (float(index) + 0.5) * (FACE_CARD.x + 8.0) - 4.0, FACE_TOP + 158.0 + CAMP_PAN + (12.0 if index % 2 == 0 else -8.0))

func gun_rect(index: int) -> Rect2:
	return row_in(Rect2(Vector2.ZERO, SCREEN), index, GunCatalog.all().size(), GUN_CARD, 648.0, 20.0)

func danger_rect(index: int) -> Rect2:
	return row_in(Rect2(Vector2.ZERO, SCREEN), index, Balance.DANGER_LEVELS, Vector2(92, 66), 912.0, 18.0)

func controls_back_rect() -> Rect2:
	var after := 196.0 + float(game.CONTROL_ROWS.size()) * 52.0 + 40.0
	return Rect2(Vector2((SCREEN.x - BUTTON_SIZE.x) * 0.5, after), BUTTON_SIZE)

func settings_row_rect(index: int) -> Rect2:
	return Rect2(Vector2((SCREEN.x - SETTINGS_ROW.x) * 0.5, SETTINGS_TOP + index * (SETTINGS_ROW.y + SETTINGS_GAP)), SETTINGS_ROW)

# The draggable part of a slider row, and a click along it as a 0..1 ratio.
func settings_bar_rect(index: int) -> Rect2:
	var row := settings_row_rect(index)
	return Rect2(row.position.x + 330.0, row.get_center().y - 9.0, row.size.x - 450.0, 18.0)

func slider_ratio_at(index: int, point: Vector2) -> float:
	var bar := settings_bar_rect(index)
	return clampf((point.x - bar.position.x) / maxf(bar.size.x, 1.0), 0.0, 1.0)

# The signs at a fork in the road.
func road_rect(index: int) -> Rect2:
	return row_in(Rect2(Vector2.ZERO, SCREEN), index, maxi(1, game.session.roads.size()), ROAD_CARD, ROAD_TOP, 44.0)

func pause_row_rect(index: int) -> Rect2:
	return Rect2(Vector2((SCREEN.x - ROW_SIZE.x) * 0.5, PAUSE_TOP + index * (ROW_SIZE.y + ROW_GAP)), ROW_SIZE)

func confirm_row_rect(index: int) -> Rect2:
	return Rect2(Vector2((SCREEN.x - ROW_SIZE.x) * 0.5, CONFIRM_TOP + index * (ROW_SIZE.y + ROW_GAP)), ROW_SIZE)

func lobby_chip_rect(index: int, count: int) -> Rect2:
	return row_rect(index, count, LOBBY_CHIP, LOBBY_CHIP_TOP, LOBBY_CHIP_GAP)

func award_row_rect(index: int) -> Rect2:
	var size := Vector2(860, 112)
	return Rect2(Vector2((SCREEN.x - size.x * 2.0 - 32.0) * 0.5 + float(index % 2) * (size.x + 32.0),
		222.0 + float(index / 2) * (size.y + 22.0)), size)

# --- focus -------------------------------------------------------------------

# A row is lit either because the mouse is over it or because the keyboard
# cursor is on it; the controller keeps those two in step.
func is_focused(action: String, at_seat: int = 0) -> bool:
	# Hover belongs to the mouse, and the mouse is always seat 0's.
	if at_seat == 0 and game.menu_hover == action: return true
	var items := game.menu_items(at_seat)
	var index := game.cursor(at_seat)
	return index >= 0 and index < items.size() and items[index] == action

func warmth(action: String, at_seat: int = 0) -> float:
	return float(heat.get("%d:%s" % [at_seat, action], 0.0))

func warm_up(delta: float) -> void:
	var lit := {}
	for s in range(game.seat_count()):
		var action := game.focused_action(s)
		if action != "": lit["%d:%s" % [s, action]] = true
	if game.menu_hover != "": lit["0:%s" % game.menu_hover] = true
	for key in lit:
		if not heat.has(key): heat[key] = 0.0
	for key in heat.keys():
		heat[key] = move_toward(float(heat[key]), 1.0 if lit.has(key) else 0.0, delta * 9.0)
		if heat[key] <= 0.0 and not lit.has(key): heat.erase(key)

func menu_action_at(point: Vector2) -> String:
	# The mouse is seat 0's, so everything below hit-tests against seat 0's pane.
	use_pane(0)
	if game.state in ["title", "settings", "settings_pause", "paused", "confirm_quit"]:
		# Straight off menu_items: this once carried its own copy of the rows,
		# and adding one sent every click to the wrong entry.
		var rows := game.menu_items()
		for i in range(rows.size()):
			if list_rect(i).has_point(point): return rows[i]
	elif game.state == "armory":
		if armory_back_rect().has_point(point): return "back"
		for i in range(GunCatalog.all().size()):
			if gun_rect(i).has_point(point): return "gun_%d" % i
		for i in range(CharacterCatalog.all().size()):
			if face_rect(i).has_point(point): return "face_%d" % i
		# The rest of the panel steps to the next survivor, which is what C does.
		if character_panel_rect().has_point(point): return "character"
		for i in range(Balance.DANGER_LEVELS):
			if danger_rect(i).has_point(point): return "danger_%d" % i
	elif game.state == "controls":
		if controls_back_rect().has_point(point): return "back"
	elif game.state == "lobby":
		# Only seat 0 has a mouse, so only seat 0's row is clickable.
		if bool(game.lobby.joined[0]):
			var picks := game.lobby.options()
			for i in range(picks.size()):
				if lobby_chip_rect(i, picks.size()).has_point(point): return "pick_%d" % int(picks[i])
	elif game.state == "level_up":
		if game.session.seat(0) == null: return ""
		for i in range(game.session.seat(0).upgrades.size()):
			if upgrade_rect(i, 0).has_point(point): return "upgrade_%d" % i
	elif game.state == "fork":
		for i in range(game.session.roads.size()):
			if road_rect(i).has_point(point): return "road_%d" % i
	elif game.state == "shop":
		var board := game.session.seat(0).shop
		for i in range(SHOP_CARDS):
			# Tested first: the chip sits inside the card, and the card buys.
			if card_lock_rect(i).has_point(point) and i < board.offers.size() and not board.offers[i].is_empty():
				return "lock_%d" % i
			if card_rect(i).has_point(point): return "buy_%d" % i
		for i in range(game.session.seat(0).weapons.size()):
			if game.session.can_combine(i, 0) and slot_combine_rect(i).has_point(point): return "combine_%d" % i
			if slot_rect(i).has_point(point): return "sell_%d" % i
		if reroll_rect().has_point(point): return "reroll"
		if go_rect().has_point(point): return "go"
	return ""

func list_rect(index: int) -> Rect2:
	match game.state:
		"title": return menu_button_rect(index)
		"paused": return pause_row_rect(index)
		"confirm_quit": return confirm_row_rect(index)
	return settings_row_rect(index)

# --- input prompts ------------------------------------------------------------
#
# Every screen names its controls through these, so the labels follow whichever
# device is in the player's hands. `verb` picks the pad button; `key` is what
# the same verb is called on the keyboard, which differs per screen.

const BADGE := 16.0
const HINT_GAP := 28.0

func on_pad() -> bool:
	return game.input_device == "pad"

func pad_button(verb: String) -> int:
	match verb:
		"back": return Gamepad.CIRCLE
		"alt": return Gamepad.SQUARE
		"special": return Gamepad.TRIANGLE
		"pause": return Gamepad.OPTIONS
		"ready": return Gamepad.R1
	return Gamepad.CROSS

# A PlayStation face button is a shape, not a letter, and the font has no glyph
# for one, so they are drawn. An Xbox pad puts its letter in the
# same badge.
func draw_pad_badge(centre: Vector2, glyph: String) -> void:
	var tint := Gamepad.color(glyph)
	draw_circle(centre + Vector2(0, 2), BADGE + 4.0, INK, true, -1.0, true)
	draw_circle(centre, BADGE, Color("4a3a48"), true, -1.0, true)
	var r := BADGE * 0.46
	match glyph:
		"cross":
			draw_line(centre + Vector2(-r, -r), centre + Vector2(r, r), tint, 2.6, true)
			draw_line(centre + Vector2(-r, r), centre + Vector2(r, -r), tint, 2.6, true)
		"circle": draw_arc(centre, r, 0.0, TAU, 20, tint, 2.6, true)
		"square": draw_rect(Rect2(centre - Vector2(r, r), Vector2(r, r) * 2.0), tint, false, 2.6)
		"triangle":
			var top := centre + Vector2(0.0, -r * 1.1)
			draw_polyline(PackedVector2Array([top, centre + Vector2(r, r * 0.7), centre + Vector2(-r, r * 0.7), top]), tint, 2.6, true)
		"dpad":
			# Filled, not outlined: two outlined bars cross into a grid that
			# reads as a crosshair.
			var arm := r * 0.40
			draw_rect(Rect2(centre.x - arm, centre.y - r, arm * 2.0, r * 2.0), tint, true)
			draw_rect(Rect2(centre.x - r, centre.y - arm, r * 2.0, arm * 2.0), tint, true)
		"options":
			for i in range(3):
				var y := centre.y - 4.0 + float(i) * 4.0
				draw_line(Vector2(centre.x - r, y), Vector2(centre.x + r, y), tint, 1.8)
		_: text_centered(centre.x, centre.y + 6.0, glyph, 18 if glyph.length() < 2 else 13, tint)

func draw_key_cap(rect: Rect2, key: String) -> void:
	Cut.lay(self, Cut.shape(rect, Cut.seed_of(rect), 1.6), WHITE, 4.0, 4.0)
	text_centered(rect.get_center().x, rect.get_center().y + 6.0, key, 16, INK)

func badge_width(key: String) -> float:
	if on_pad(): return BADGE * 2.0
	return maxf(BADGE * 2.0, text_width(key, 16) + 18.0)

# Just the badge, vertically centred on `centre`.
func draw_badge(centre: Vector2, verb: String, key: String) -> void:
	# "nav" is the only verb that is a direction rather than a button.
	if on_pad(): draw_pad_badge(centre, "dpad" if verb == "nav" else Gamepad.glyph(pad_button(verb)))
	else:
		var wide := badge_width(key)
		draw_key_cap(Rect2(centre.x - wide * 0.5, centre.y - BADGE + 1.0, wide, BADGE * 2.0 - 4.0), key)

func hint_width(key: String, label: String, size: int) -> float:
	return badge_width(key) + 11.0 + text_width(label, size)

func hints_width(hints: Array, size: int) -> float:
	var total := -HINT_GAP
	for hint in hints: total += hint_width(String(hint[1]), String(hint[2]), size) + HINT_GAP
	return maxf(0.0, total)

# `hints` is a list of [verb, key, label] triples, centred as one row.
func draw_hint_row(centre_x: float, y: float, hints: Array, size: int = 18) -> void:
	var x := centre_x - hints_width(hints, size) * 0.5
	for hint in hints:
		var wide := badge_width(String(hint[1]))
		draw_badge(Vector2(x + wide * 0.5, y), String(hint[0]), String(hint[1]))
		inked(Vector2(x + wide + 11.0, y + size * 0.36), String(hint[2]), size, WHITE, 8)
		x += hint_width(String(hint[1]), String(hint[2]), size) + HINT_GAP
