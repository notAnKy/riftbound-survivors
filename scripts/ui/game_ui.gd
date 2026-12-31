class_name GameUI
extends Hud

# The screens. The kit is in UiCanvas, the geometry in UiLayout and the fight in
# Hud; what is left here is what each menu says and in what order it arrives.

# Screens that happen somewhere other than the fight.
const STAGED := ["title", "lobby", "armory", "awards", "settings", "controls", "shop"]

var stage := TitleStage.new()
var curtain := Node2D.new()
var wipe := 0.0
var seen_state := ""
var notice := ""
var notice_age := 99.0

func _ready() -> void:
	game = get_node("../..") as GameController
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	font = Fonts.body()
	display = Fonts.display()
	stage.show_behind_parent = true
	add_child(stage)
	curtain.draw.connect(draw_curtain)
	add_child(curtain)

# One line at the foot of the screen, for a press that could not do what it says.
func toast(text: String) -> void:
	notice = text
	notice_age = 0.0

func _process(delta: float) -> void:
	if game == null: return
	# The hit-stop slows the world, not the menus.
	delta = minf(delta / maxf(Engine.time_scale, 0.05), 0.05)
	if game.state != seen_state:
		var was := seen_state
		seen_state = game.state
		age = 0.0
		if was != "" and (was in STAGED) != (seen_state in STAGED): wipe = 1.0
	age += delta
	notice_age += delta
	wipe = maxf(0.0, wipe - delta * 1.7)
	stage.visible = game.state in STAGED
	game.session.visible = not stage.visible
	if stage.visible:
		stage.wide_stall = game.coop
		stage.dress(game.state, game.selected_character, game.profile.unlocked_guns_or_characters("characters"),
			String(GunCatalog.get_gun(game.selected_gun).weapon), maxi(0, game.session.arena.biome) if game.state == "shop" else 0)
	elif game.session.arena.biome >= 0: ActorRig.shade = game.session.arena.look().shade
	warm_up(delta)
	tick_hud(delta)
	curtain.visible = wipe > 0.0
	if curtain.visible: curtain.queue_redraw()

# A wall of blood sliding down off the screen.
func draw_curtain() -> void:
	var t := 1.0 - wipe
	var top := lerpf(-120.0, SCREEN.y + 260.0, t * t * (3.0 - 2.0 * t))
	var goo := Color("8f1f22")
	var edge := PackedVector2Array()
	for i in range(49):
		var x := SCREEN.x * float(i) / 48.0
		edge.append(Vector2(x, top - 90.0 * absf(sin(x * 0.0105 + 0.6)) - 40.0 * sin(x * 0.023 + 2.0) * t))
	var body := edge.duplicate()
	body.append(Vector2(SCREEN.x, SCREEN.y + 400.0))
	body.append(Vector2(0, SCREEN.y + 400.0))
	curtain.draw_colored_polygon(body, goo)
	curtain.draw_polyline(edge, INK, 9.0, true)
	curtain.draw_polyline(Transform2D(0.0, Vector2(0, 26)) * edge, goo.lightened(0.18), 12.0, true)

func _draw() -> void:
	if game == null: return
	match game.state:
		"title": draw_title()
		"lobby": draw_lobby()
		"armory": draw_armory()
		"awards": draw_awards()
		"controls": draw_controls()
		"settings": draw_settings("SETTINGS")
		"level_up": draw_upgrades()
		"shop": draw_shop()
		"fork": draw_fork()
		"paused": draw_pause()
		"confirm_quit": draw_confirm_quit()
		"settings_pause": draw_settings("SETTINGS")
		"game_over": draw_game_over()
		"victory": draw_victory()
		_: draw_hud()
	flat()
	if notice_age < 2.2:
		var wide := text_width(notice, 24) + 60.0
		var rise := out_back(notice_age / 0.25) * 76.0
		var bar := Rect2((SCREEN.x - wide) * 0.5, SCREEN.y - 14.0 - rise, wide, 52.0)
		Cut.ribbon(self, bar, PINK)
		inked(Vector2(SCREEN.x * 0.5 - text_width(notice, 24) * 0.5, bar.get_center().y + 9.0), notice, 24, WHITE, 8)

# --- shared pieces -----------------------------------------------------------

# A button is a plank. The one you are on is painted, and sits up.
func draw_button(rect: Rect2, label: String, action: String, color: Color, at_seat: int = 0, dead: bool = false, size: int = 24) -> void:
	var h := warmth(action, at_seat)
	var tilt := Cut.noise(Cut.seed_of(rect, action.length()), 5) * 0.010
	var face := Rect2(rect.position - Vector2(0, h * 5.0), rect.size)
	var wood := (Color("4c403e") if dead else Paint.WOOD_LIGHT).lerp(color, h * (0.35 if dead else 1.0))
	Cut.plank(self, face, wood, Cut.seed_of(rect, action.length()), 7.0 + h * 5.0, tilt)
	var fitted := fit_title(label, size, rect.size.x - 60.0)
	heading(face.get_center().x, face.get_center().y + fitted * 0.36, label, fitted, Color("9c8c82") if dead else WHITE, int(fitted * 0.42))

# A slime standing still: body and face are separate art, as in the rig.
func draw_portrait(centre: Vector2, def: Dictionary, height: float, known: bool = true) -> void:
	var box_at := Rect2(centre - Vector2(height, height) * 0.5, Vector2(height, height))
	var id := String(def.texture)
	draw_texture_rect(Icons.texture("res://assets/sprites/%s.png" % id), box_at, false, Color.WHITE if known else Color(0.10, 0.07, 0.08))
	var face := Icons.texture("res://assets/sprites/%s_face.png" % id)
	if known and face != null: draw_texture_rect(face, box_at, false)

# "+8% Damage, -10 Max HP" as a list, good news green and bad news red.
func draw_perks(at: Vector2, text: String, size: int, width: float, centred: bool = false) -> float:
	var y := at.y
	for part in text.split(", ", false):
		var color := GOOD if part.begins_with("+") else (BAD if part.begins_with("-") else SOFT)
		y = draw_wrapped(Vector2(at.x, y), part, size, color, width, centred) + 2.0
	return y

func draw_price(rect: Rect2, price: int, can_pay: bool, h: float) -> void:
	scrap(rect, (GOOD_PATCH.lerp(Paint.YELLOW, h)) if can_pay else BAD_PATCH)
	var words := str(price)
	var wide := display_width(words, 25) + 40.0
	var x := rect.get_center().x - wide * 0.5
	Icons.hud(self, "coin", Vector2(x + 14.0, rect.get_center().y), 19.0)
	title_at(Vector2(x + 40.0, rect.get_center().y + 10.0), words, 25, TEXT.lerp(INK, h) if can_pay else BAD)

func draw_money(right: float, y: float, amount: float, size: int = 44) -> void:
	var words := str(int(round(amount)))
	var wide := display_width(words, size)
	title_at(Vector2(right - wide, y), words, size, Color("ffe27a"), 18)
	Icons.hud(self, "coin", Vector2(right - wide - size * 0.80, y - size * 0.36), size * 0.72)

const SHEET_STATS := ["max_hp", "hp_regen", "lifesteal", "armor", "dodge", "speed", "damage", "attack_speed",
	"crit_chance", "crit_damage", "attack_range", "knockback", "slow", "pickup_radius", "harvesting", "luck"]
# Only on the sheet once something grants them.
const RARE_STATS := ["cooldowns", "multishot", "burn", "thorns"]

# The character sheet. `preview` is what the offer under the cursor would change,
# shown on the line it changes: reading a card and doing sums is not the game.
func draw_sheet(rect: Rect2, who: Survivor, preview: Dictionary = {}) -> void:
	draw_paper(rect)
	var def := CharacterCatalog.get_character(who.character)
	blot(rect.position + Vector2(76, 78), 56.0, Color(def.color).lerp(PANEL, 0.45))
	draw_portrait(rect.position + Vector2(76, 70), def, 142.0)
	var name := String(def.name)
	title_at(rect.position + Vector2(148, 66), name, fit_title(name, 30, rect.size.x - 168.0), TEXT)
	text_at(rect.position + Vector2(148, 98), "Level %d" % who.level, 22, SOFT)
	var hp: float = maxf(who.player.hp, 0.0) if is_instance_valid(who.player) else 0.0
	var top: float = who.player.max_hp if is_instance_valid(who.player) else 1.0
	meter(Rect2(rect.position + Vector2(26, 144), Vector2(rect.size.x - 52, 24)), hp / maxf(top, 1.0), Paint.RED)
	var words_hp := "%d/%d" % [int(ceil(hp)), int(top)]
	inked(Vector2(rect.get_center().x - text_width(words_hp, 20) * 0.5, rect.position.y + 163.0), words_hp, 20, WHITE, 7)
	var y := rect.position.y + 190.0
	var shown: Array = SHEET_STATS + RARE_STATS.filter(func(id: String) -> bool:
		return not is_zero_approx(who.stats.get_stat(id)) or preview.has(id))
	var tall := (rect.size.y - 206.0) / float(shown.size())
	for i in range(shown.size()):
		var stat: String = shown[i]
		var line := Rect2(rect.position.x + 14.0, y + float(i) * tall, rect.size.x - 28.0, tall)
		var change := float(preview.get(stat, 0.0))
		var mid := line.get_center().y
		if not is_zero_approx(change): scrap(line.grow_individual(0, -2, 0, -2), GOOD_PATCH if change > 0.0 else BAD_PATCH, INK, 2.5)
		else: draw_line(Vector2(line.position.x + 8.0, line.end.y), Vector2(line.end.x - 8.0, line.end.y + Cut.noise(i, 3) * 1.5), EDGE, 2.0, true)
		Icons.stat(self, stat, Vector2(line.position.x + 24.0, mid), minf(18.0, tall * 0.42), SOFT)
		var label := String(Stats.LABELS[stat])
		text_at(Vector2(line.position.x + 50.0, mid + 6.0), label, fit_text(label, 17, line.size.x - 150.0), TEXT)
		var value := who.stats.get_stat(stat)
		var plain := float(Stats.BASE.get(stat, 0.0))
		var tint := MUTED if is_equal_approx(value, plain) else (GOOD if value > plain else BAD)
		var suffix := "%" if stat in Stats.PERCENT else ""
		var x := line.end.x - 12.0
		if not is_zero_approx(change):
			var words := "%s%s" % ["+" if change > 0.0 else "", ItemCatalog._trim(change)]
			text_right(x, mid + 7.0, words, 19, GOOD if change > 0.0 else BAD)
			x -= text_width(words, 19) + 10.0
		text_right(x, mid + 7.0, ItemCatalog._trim(value) + suffix, 19, tint)

# What the offer the cursor is resting on would do to the sheet.
func offer_preview(who: Survivor, at_seat: int) -> Dictionary:
	var index := game.focused_offer(at_seat)
	if index < 0 or index >= who.shop.offers.size(): return {}
	var offer: Dictionary = who.shop.offers[index]
	if offer.is_empty() or offer.kind != "item": return {}
	var def := ItemCatalog.get_item(String(offer.id))
	var out: Dictionary = (def.stats as Dictionary).duplicate()
	if def.has("per"):
		var per: Dictionary = def.per
		var count := game.session.synergy_count(String(per.of), who) + (1 if per.of == "items" else 0)
		out[String(per.stat)] = float(out.get(String(per.stat), 0.0)) + float(per.amount) * float(count)
	return out

# Duplicates stack, so a long run is a pile of things and not a paragraph.
func draw_items(area: Rect2, who: Survivor, tile: float = 60.0, on_wood: bool = false) -> void:
	var order: Array[String] = []
	var counts := {}
	for id in who.items:
		if not counts.has(id): order.append(id)
		counts[id] = int(counts.get(id, 0)) + 1
	if order.is_empty():
		text_at(area.position + Vector2(0, tile * 0.6), "Empty pockets", 20, Color("d3bfa2") if on_wood else MUTED)
		return
	var step := tile + 8.0
	var across := maxi(1, int((area.size.x + 8.0) / step))
	var tip := ""
	var tip_at := Vector2.ZERO
	var mouse := get_viewport().get_mouse_position()
	for i in range(order.size()):
		var at := area.position + Vector2(float(i % across) * step, float(i / across) * step)
		if at.y + tile > area.end.y + 2.0: break
		var rect := Rect2(at, Vector2(tile, tile))
		var over := game.mouse_active() and rect.has_point(mouse)
		Icons.item(self, order[i], rect.get_center() - Vector2(0, 5.0 if over else 0.0), tile * 0.50, WHITE)
		if int(counts[order[i]]) > 1:
			var words := "x%d" % int(counts[order[i]])
			inked(rect.end - Vector2(text_width(words, 18) + 1.0, 3.0), words, 18, WHITE, 8)
		if over:
			tip = order[i]
			tip_at = Vector2(rect.get_center().x, rect.position.y)
	if tip != "": draw_tip(tip_at, ItemCatalog.get_item(tip))

func draw_tip(at: Vector2, def: Dictionary) -> void:
	var lines := ItemCatalog.describe(def).split(", ", false)
	var wide := display_width(String(def.name), 20)
	for line in lines: wide = maxf(wide, text_width(line, 19))
	var size := Vector2(wide + 44.0, 54.0 + 27.0 * lines.size())
	var rect := Rect2(Vector2(clampf(at.x - size.x * 0.5, 12.0, SCREEN.x - size.x - 12.0), at.y - size.y - 18.0), size)
	draw_paper(rect, RAISED)
	title_at(rect.position + Vector2(22, 36), String(def.name), 20, TEXT)
	draw_perks(rect.position + Vector2(22, 66), ItemCatalog.describe(def), 19, 900.0)

# Stars out of four.
func draw_tier(centre: Vector2, tier: int, size: float = 11.0) -> void:
	for i in range(WeaponCatalog.MAX_TIER):
		var at := centre + Vector2((float(i) - float(WeaponCatalog.MAX_TIER - 1) * 0.5) * size * 2.1, 0)
		if i < tier: Icons.hud(self, "star", at, size)
		else: draw_circle(at, 3.0, DIM, true, -1.0, true)

# --- title -------------------------------------------------------------------

const TITLE_LABELS := {
	"play": "PLAY", "coop": "TWO PLAYERS", "armory": "ARMORY",
	"settings": "SETTINGS", "awards": "TROPHIES", "quit": "QUIT",
}
const TITLE_COLORS := {
	"play": Paint.GREEN, "coop": Paint.ORANGE, "armory": Paint.TEAL, "settings": Paint.BLUE, "awards": Paint.YELLOW, "quit": Paint.RED,
}
const LOGO := Vector2(112, 246)

func draw_title() -> void:
	draw_logo()
	# The menu is a signpost somebody has kept adding to.
	var rows := game.menu_items()
	var post := Rect2(MENU_LEFT + 196.0, MENU_TOP - 34.0, 44, SCREEN.y - MENU_TOP + 90.0)
	Cut.plank(self, post, Paint.WOOD_DARK, 4, 0.0, 0.0, false)
	for i in range(rows.size()):
		var t := out_back(arrived(i + 2))
		var action := rows[i]
		var h := warmth(action)
		slide(Vector2((t - 1.0) * 760.0 + h * 14.0, 0))
		draw_sign(menu_button_rect(i), String(TITLE_LABELS.get(action, action)), action, TITLE_COLORS.get(action, SOFT), i)
	flat()
	var words := str(game.profile.coins())
	var wide := display_width(words, 34)
	title_at(Vector2(SCREEN.x - 56.0 - wide, 82), words, 34, WHITE, 15)
	Icons.hud(self, "gem", Vector2(SCREEN.x - 94.0 - wide, 69), 29.0)
	draw_hint_row(SCREEN.x - 270.0, 1034, [["nav", "ARROWS", "MOVE"], ["confirm", "ENTER", "SELECT"]])

# A plank with one end sawn to a point.
func draw_sign(rect: Rect2, label: String, action: String, color: Color, index: int) -> void:
	var h := warmth(action)
	var tilt := (0.014 if index % 2 == 0 else -0.017)
	var y := rect.position.y - h * 4.0
	var tip := rect.size.y * 0.5
	var points := PackedVector2Array([Vector2(rect.position.x + 4, y + 3), Vector2(rect.position.x + rect.size.x * 0.5, y - 2), Vector2(rect.end.x - tip, y + 1),
		Vector2(rect.end.x + 6, y + tip), Vector2(rect.end.x - tip, y + rect.size.y - 2), Vector2(rect.position.x + rect.size.x * 0.4, y + rect.size.y + 2),
		Vector2(rect.position.x, y + rect.size.y - 4), Vector2(rect.position.x + 9, y + rect.size.y * 0.6), Vector2(rect.position.x - 3, y + rect.size.y * 0.34)])
	var c := rect.get_center()
	for i in range(points.size()): points[i] = c + (points[i] - c).rotated(tilt)
	Cut.lay(self, points, Paint.WOOD_LIGHT.lerp(color, h), 7.0 + h * 4.0)
	for i in range(3):
		var from := Vector2(rect.position.x + 30.0 + absf(Cut.noise(index, i)) * 90.0, y + 16.0 + 18.0 * i)
		draw_line(c + (from - c).rotated(tilt), c + (from + Vector2(120.0 + 130.0 * absf(Cut.noise(index, i + 9)), 0) - c).rotated(tilt), Paint.WOOD_LIGHT.lerp(color, h).darkened(0.14), 3.0, true)
	for x in [214.0, 230.0]: draw_circle(c + (Vector2(rect.position.x + x - 6.0, y + (15.0 if x < 220.0 else rect.size.y - 15.0)) - c).rotated(tilt), 4.5, INK, true, -1.0, true)
	title_at(Vector2(rect.position.x + 34.0, y + rect.size.y * 0.5 + 12.0), label, 33, WHITE, 14)

# Painted on, one letter at a time, by somebody who ran out of room.
func draw_logo() -> void:
	var word := "RIFTBOUND"
	var size := 148
	var clock := Time.get_ticks_msec() * 0.001
	var spots: Array = []
	var x := LOGO.x
	for i in range(word.length()):
		var wide := display_width(word[i], size)
		var t := arrived(i, 0.045, 0.40)
		var y: float = LOGO.y + [6.0, -8.0, 4.0, -5.0, 9.0, -4.0, 6.0, -9.0, 3.0][i] - (1.0 - out_back(t)) * 320.0
		spots.append([word[i], Vector2(x + wide * 0.5, y + sin(clock * 1.5 - float(i) * 0.6) * 3.0), [-0.05, 0.03, -0.02, 0.04, -0.04, 0.02, -0.03, 0.05, -0.02][i], wide])
		x += wide + 5.0
	for depth in [[Vector2(0, 16), 44, INK], [Vector2.ZERO, 44, INK], [Vector2(0, 7), 12, Color("6e1719")], [Vector2.ZERO, 0, WHITE]]:
		for i in range(spots.size()):
			draw_set_transform(spots[i][1], spots[i][2])
			var at := Vector2(-float(spots[i][3]) * 0.5, 0) + Vector2(depth[0])
			if int(depth[1]) > 0: draw_string_outline(display, at, spots[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(depth[1]), depth[2])
			else: draw_string(display, at, spots[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("e03a2c"))
	flat()
	# It has not dried yet.
	for run in [[0, -36.0, 64.0], [3, 0.0, 40.0], [4, 6.0, 30.0], [7, 34.0, 56.0], [8, -30.0, 74.0]]:
		var fall := out_cubic((age - 0.6 - float(run[0]) * 0.07) / 1.8)
		if fall <= 0.0: continue
		var from: Vector2 = spots[run[0]][1] + Vector2(run[1], -16.0)
		var to := from + Vector2(0, 16.0 + fall * float(run[2]))
		draw_line(from + Vector2(0, 20), to, INK, 22.0, true)
		draw_circle(to, 14.0, INK, true, -1.0, true)
		draw_line(from, to, Color("e03a2c"), 9.0, true)
		draw_circle(to, 7.5, Color("e03a2c"), true, -1.0, true)
	var open := out_back((age - 0.45) / 0.35)
	if open <= 0.02: return
	var wide := 480.0 * open
	var tag := Rect2(LOGO.x + 250.0 - wide * 0.5 + 60.0, LOGO.y + 40.0, wide, 66)
	Cut.ribbon(self, tag, Color("3a2c30"), 44.0)
	if open > 0.85: heading(tag.get_center().x, tag.position.y + 49.0, "SURVIVORS", 45, WHITE, 16)

# --- lobby -------------------------------------------------------------------

func draw_lobby() -> void:
	var lobby := game.lobby
	heading(SCREEN.x * 0.5, 104, "TWO PLAYERS", 60, WHITE, 22)
	var note := "Pick a fighter each" if lobby.stage == "character" else "Pick a weapon each"
	inked(Vector2(SCREEN.x * 0.5 - text_width(note, 27) * 0.5, 158), note, 27, WHITE)
	for i in range(Lobby.SEATS):
		use_pane(i)
		draw_lobby_pane(i)
	use_pane(0)
	var footer := LOBBY_BOX_TOP + LOBBY_BOX_HEIGHT + 82.0
	if not lobby.everyone_in(): heading(SCREEN.x * 0.5, footer, "BOTH PLAYERS HAVE TO JOIN", 26, WHITE)
	elif lobby.all_locked(): heading(SCREEN.x * 0.5, footer, "NO WAY BACK", 30, WHITE)
	else: draw_hint_row(SCREEN.x * 0.5, footer, [["nav", "ARROWS", "CHOOSE"], ["confirm", "ENTER", "LOCK IN"], ["back", "ESC", "BACK"]])

func draw_lobby_pane(at_seat: int) -> void:
	var lobby := game.lobby
	var accent := TEAL if at_seat == 0 else Paint.ORANGE
	var joined := bool(lobby.joined[at_seat])
	var frame := Rect2(pane.position.x + 40.0, LOBBY_BOX_TOP, pane.size.x - 80.0, LOBBY_BOX_HEIGHT)
	pop(frame, maxf(out_back(arrived(at_seat * 2)), 0.01))
	draw_paper(frame, PANEL if joined else Color("2b2125"))
	var centre := frame.get_center().x
	Cut.ribbon(self, Rect2(centre - 150.0, frame.position.y - 24.0, 300, 54), accent)
	heading(centre, frame.position.y + 14.0, "PLAYER %d" % (at_seat + 1), 28, WHITE, 11)
	if not joined:
		draw_lobby_join(at_seat, frame, accent)
		flat()
		return
	# Whatever actually took this seat, not what used to be assumed to.
	text_centered(centre, frame.position.y + 62.0, Controls.label(String(lobby.seat_device[at_seat])), 19, MUTED)
	if lobby.stage == "character": draw_lobby_character(at_seat, frame)
	else: draw_lobby_weapon(at_seat, frame)
	var picks := lobby.options()
	for i in range(picks.size()): draw_lobby_chip(i, picks, at_seat, accent)
	if bool(lobby.locked[at_seat]):
		var badge := Rect2(centre - 130.0, frame.end.y - 82.0, 260.0, 56.0)
		Cut.lay(self, Cut.shape(badge, 9, 3.0, -0.03), Paint.GREEN)
		heading(centre, badge.get_center().y + 11.0, "READY", 30, WHITE, 12)
	flat()

func draw_lobby_join(at_seat: int, frame: Rect2, accent: Color) -> void:
	var centre := frame.get_center()
	var next_up: bool = at_seat == game.lobby.next_seat()
	heading(centre.x, centre.y - 70.0, "HOLD TO JOIN" if next_up else "WAITING", 38, TEXT if next_up else DIM, 0)
	if not next_up: return
	# Either device can take either seat, so both are offered on whichever seat
	# is next.
	draw_key_cap(Rect2(centre.x - 130.0, centre.y - 34.0, 104.0, 36.0), "SPACE")
	text_centered(centre.x, centre.y - 8.0, "or", 20, MUTED)
	draw_pad_badge(Vector2(centre.x + 60.0, centre.y - 15.0), Gamepad.glyph(Gamepad.CROSS))
	meter(Rect2(centre.x - 190.0, centre.y + 46.0, 380.0, 24.0), game.lobby.hold_ratio(at_seat), accent)

func draw_lobby_character(at_seat: int, frame: Rect2) -> void:
	var def := CharacterCatalog.get_character(int(game.lobby.character[at_seat]))
	var centre := frame.get_center().x
	blot(Vector2(centre, frame.position.y + 180.0), 106.0, Color(def.color).lerp(PANEL, 0.45))
	draw_portrait(Vector2(centre, frame.position.y + 164.0 + sin(age * 3.0) * 4.0), def, 250.0)
	heading(centre, frame.position.y + 316.0, String(def.name), 38, TEXT, 0)
	text_centered(centre, frame.position.y + 348.0, String(def.description), fit_text(String(def.description), 21, frame.size.x - 60.0), SOFT)
	draw_character_facts(Vector2(centre, frame.position.y + 378.0), def)
	# Side by side: a list would run down into the row of faces underneath.
	var perks := perks_of(def).split(", ", false)
	var total := -8.0
	for perk in perks: total += text_width(perk, 16) + 28.0
	var x := centre - total * 0.5
	for perk in perks:
		x += chip(Vector2(x, frame.position.y + 408.0), perk, GOOD_PATCH if perk.begins_with("+") else (BAD_PATCH if perk.begins_with("-") else Color("5a4a46")), 16) + 8.0

func perks_of(def: Dictionary) -> String:
	var perks := ItemCatalog.describe(def)
	return perks if perks != "" else "No strengths or weaknesses"

func draw_character_facts(at: Vector2, def: Dictionary, centred: bool = true, size: int = 17) -> void:
	var facts: Array[String] = ["%d HP" % int(def.hp), "%d SPEED" % int(def.speed), "%d WEAPONS" % int(def.get("slots", 6))]
	var kinds: Array = def.get("kinds", [])
	if not kinds.is_empty(): facts.append("%s ONLY" % String(kinds[0]).to_upper())
	var total := -8.0
	for fact in facts: total += text_width(fact, size) + 28.0
	var x := at.x - (total * 0.5 if centred else 0.0)
	for i in range(facts.size()): x += chip(Vector2(x, at.y - 14.0), facts[i], Paint.ORANGE if i >= 3 else Color("5a4a46"), size) + 8.0

func draw_lobby_weapon(at_seat: int, frame: Rect2) -> void:
	var def := GunCatalog.get_gun(int(game.lobby.gun[at_seat]))
	var id := String(def.weapon)
	var centre := frame.get_center().x
	blot(Vector2(centre, frame.position.y + 186.0), 104.0, Color(def.color).lerp(PANEL, 0.5))
	Icons.weapon(self, id, Vector2(centre, frame.position.y + 186.0 + sin(age * 2.2) * 5.0), 104.0, def.color)
	heading(centre, frame.position.y + 330.0, String(def.name), 36, TEXT, 0)
	text_centered(centre, frame.position.y + 364.0, String(def.description), 21, SOFT)
	draw_weapon_facts(Rect2(centre - 200.0, frame.position.y + 400.0, 400.0, 60.0), id, 1)

func draw_lobby_chip(index: int, picks: Array, at_seat: int, accent: Color) -> void:
	var lobby := game.lobby
	var value := int(picks[index])
	var rect := lobby_chip_rect(index, picks.size())
	var chosen := lobby.selection(at_seat) == value
	var people := lobby.stage == "character"
	scrap(rect, accent.lerp(PANEL, 0.35) if chosen else Color("47393d"), INK if chosen else DIM)
	if chosen: draw_focus_ring(rect, 0.8)
	if people: draw_portrait(rect.get_center(), CharacterCatalog.get_character(value), 112.0)
	else: Icons.weapon(self, String(GunCatalog.get_gun(value).weapon), rect.get_center(), 46.0, WHITE)

# --- the camp ----------------------------------------------------------------

func draw_weapon_facts(rect: Rect2, id: String, tier: int, size: int = 26) -> void:
	var def := WeaponCatalog.get_weapon(id)
	var hit := WeaponCatalog.damage_at(id, tier)
	var facts := [["DAMAGE", "%d" % int(round(hit)) if int(def.shots) <= 1 else "%dx%d" % [int(round(hit)), int(def.shots)]],
		["PER SEC", "%d" % int(round(hit * float(def.shots) / WeaponCatalog.cooldown_at(id, tier)))], ["REACH", str(int(def.range))]]
	for i in range(facts.size()):
		var x := rect.position.x + rect.size.x * (float(i) + 0.5) / 3.0
		text_centered(x, rect.position.y + 15.0, facts[i][0], 13, MUTED)
		heading(x, rect.position.y + 20.0 + size, facts[i][1], fit_title(facts[i][1], size, rect.size.x / 3.0 - 8.0), TEXT, 0)

func draw_armory() -> void:
	draw_button(armory_back_rect(), "BACK", "back", Paint.RED, 0, false, 24)
	heading(660, 104, "WHO DIES NEXT?", 54, WHITE, 22)
	for i in range(CharacterCatalog.all().size()): draw_face(i)
	draw_who(character_panel_rect())
	# The kit laid out on a long table.
	Cut.plank(self, Rect2(40, 622, SCREEN.x - 80, 262), Paint.WOOD, 21, 12.0)
	var guns := GunCatalog.all()
	for i in range(guns.size()): draw_gun_card(i, guns[i])
	heading(danger_rect(0).position.x - 104.0, 958, "DANGER", 26, WHITE, 12)
	for i in range(Balance.DANGER_LEVELS): draw_danger(i)
	draw_hint_row(SCREEN.x * 0.5, 1032, [["nav", "ARROWS", "DANGER / FIGHTER"], ["alt", "1 - %d" % guns.size(), "WEAPON"], ["back", "ESC", "BACK"]])

func draw_who(rect: Rect2) -> void:
	var def := CharacterCatalog.get_character(game.selected_character)
	rect.size.y = 252.0 + 31.0 * float(perks_of(def).split(", ", false).size())
	var h := warmth("character")
	pop(rect, maxf(out_back(age / 0.3), 0.01))
	draw_focus_ring(rect, h)
	draw_paper(rect, PANEL.lerp(RAISED, h), 9.0, 0.008)
	var x := rect.position.x + 34.0
	title_at(Vector2(x, rect.position.y + 66.0), String(def.name), 50, TEXT)
	draw_wrapped(Vector2(x, rect.position.y + 104.0), String(def.description), 22, SOFT, rect.size.x - 60.0)
	draw_character_facts(Vector2(x, rect.position.y + 176.0), def, false, 16)
	var perks := perks_of(def).split(", ", false)
	for i in range(perks.size()):
		var tint := GOOD if perks[i].begins_with("+") else (BAD if perks[i].begins_with("-") else MUTED)
		text_at(Vector2(x, rect.position.y + 236.0 + float(i) * 31.0), perks[i], 23, tint)
	flat()

# The slime itself is standing there, on the stage. This is only its label.
func draw_face(index: int) -> void:
	var rect := face_rect(index)
	var def := CharacterCatalog.get_character(index)
	var known := game.profile.is_character_unlocked(index)
	var picked := index == game.selected_character
	var h := warmth("face_%d" % index)
	var foot := Vector2(hero_spot(index).x, rect.end.y - 14.0)
	var name := String(def.name)
	var size := fit_title(name, 26, rect.size.x - 20.0)
	if picked:
		Cut.ribbon(self, Rect2(foot.x - 74.0, foot.y - 30.0, 148, 44), Paint.GREEN, 18.0)
		heading(foot.x, foot.y + 2.0, name, mini(size, 25), WHITE, 10)
	elif known: heading(foot.x, foot.y + 2.0 - h * 4.0, name, size, WHITE.lerp(Paint.YELLOW, h), 12)
	else: Icons.hud(self, "lock", foot - Vector2(0, 12), 22.0 + h * 3.0)
	if known or h < 0.4: return
	# What to go and do, rather than a price: fighters are earned.
	var opener := AchievementCatalog.unlocker_for(index)
	var words := "%s:  %s" % [name, String(opener.description) if not opener.is_empty() else "locked"]
	var wide := text_width(words, 21) + 40.0
	var tip := Rect2(clampf(rect.get_center().x - wide * 0.5, 20.0, SCREEN.x - wide - 20.0), rect.end.y + 14.0, wide, 44.0)
	draw_paper(tip, RAISED, 5.0)
	text_centered(tip.get_center().x, tip.get_center().y + 8.0, words, 21, TEXT)

func draw_gun_card(index: int, gun: Dictionary) -> void:
	var rect := gun_rect(index)
	var h := warmth("gun_%d" % index)
	var picked := index == game.selected_gun
	var owned := game.profile.is_gun_unlocked(index)
	pop(rect, maxf(out_back(arrived(index)), 0.01))
	Cut.paper(self, rect, PICKED if picked else PANEL.lerp(RAISED, h), 30 + index, 5.0, Cut.noise(index, 2) * 0.012)
	draw_focus_ring(rect, h)
	var centre := rect.get_center().x
	blot(Vector2(centre, rect.position.y + 72.0), 58.0, Color(gun.color).lerp(PANEL, 0.55))
	Icons.weapon(self, String(gun.weapon), Vector2(centre, rect.position.y + 70.0 - h * 6.0), 66.0 + h * 5.0, gun.color)
	heading(centre, rect.position.y + 154.0, String(gun.name), fit_title(String(gun.name), 24, rect.size.x - 28.0), TEXT, 0)
	text_centered(centre, rect.position.y + 177.0, String(gun.description), fit_text(String(gun.description), 17, rect.size.x - 24.0), SOFT)
	if owned: text_centered(centre, rect.position.y + 203.0, "TAKING THIS" if picked else "Press %d" % (index + 1), 17, GOOD if picked else DIM)
	else:
		var words := str(int(gun.cost))
		var can_pay: bool = game.profile.coins() >= int(gun.cost)
		var wide := display_width(words, 20)
		Icons.hud(self, "gem", Vector2(centre - wide * 0.5 - 8.0, rect.position.y + 196.0), 15.0)
		title_at(Vector2(centre - wide * 0.5 + 12.0, rect.position.y + 204.0), words, 20, TEXT if can_pay else BAD)
	flat()

func draw_danger(index: int) -> void:
	var rect := danger_rect(index)
	var open := index <= game.profile.max_danger()
	var picked := index == game.danger
	var h := warmth("danger_%d" % index)
	var tint := Paint.GREEN.lerp(Paint.YELLOW, minf(1.0, index / 2.0)).lerp(Paint.RED, clampf((float(index) - 2.0) / float(Balance.DANGER_LEVELS - 3), 0.0, 1.0))
	Cut.plank(self, rect, tint if picked else (Paint.WOOD_LIGHT.lerp(tint, h) if open else Color("4c403e")), 60 + index, 9.0 if picked else 5.0, 0.0, false)
	draw_focus_ring(rect, h)
	if open: heading(rect.get_center().x, rect.get_center().y + 13.0, str(index), 36, WHITE, 14)
	else: Icons.hud(self, "lock", rect.get_center(), 22.0)

# --- trophies ----------------------------------------------------------------

func draw_awards() -> void:
	var all := AchievementCatalog.all()
	var done := 0
	for def in all:
		if game.profile.has_achievement(String(def.id)): done += 1
	heading(SCREEN.x * 0.5, 96, "TROPHIES", 60, WHITE, 22)
	meter(Rect2(SCREEN.x * 0.5 - 260.0, 140, 520, 26), float(done) / float(all.size()), GOLD)
	var count := "%d / %d" % [done, all.size()]
	inked(Vector2(SCREEN.x * 0.5 - text_width(count, 20) * 0.5, 160), count, 20, WHITE, 7)
	for i in range(all.size()):
		var rect := award_row_rect(i)
		pop(rect, maxf(out_back(arrived(i, 0.03)), 0.01))
		draw_award(rect, all[i])
	flat()
	draw_hint_row(SCREEN.x * 0.5, 1030, [["back", "ESC", "BACK"]])

func draw_award(rect: Rect2, def: Dictionary) -> void:
	var earned: bool = game.profile.has_achievement(String(def.id))
	draw_paper(rect, PICKED if earned else Color("2b2125"), 6.0)
	var spot := rect.position + Vector2(66, rect.size.y * 0.5)
	var opens := int(def.unlocks)
	if opens >= 0: draw_portrait(spot, CharacterCatalog.get_character(opens), 116.0, earned)
	else: Icons.hud(self, "trophy" if earned else "lock", spot, 38.0)
	title_at(rect.position + Vector2(134, 52), String(def.name), 27, TEXT if earned else MUTED)
	text_at(rect.position + Vector2(134, 84), String(def.description), 21, SOFT if earned else MUTED)
	if opens >= 0:
		text_right(rect.end.x - 28.0, rect.position.y + 50.0, "JOINED YOU" if earned else "UNLOCKS", 17, GOOD if earned else MUTED)
		text_right(rect.end.x - 28.0, rect.position.y + 82.0, String(CharacterCatalog.get_character(opens).name), 23, TEXT if earned else MUTED)

# --- the market --------------------------------------------------------------

func draw_shop() -> void:
	var s := game.session
	for i in range(s.seats()):
		use_pane(i)
		if game.coop: draw_shop_half(s, s.seat(i), i)
		else: draw_shop_board(s, s.seat(i), i)
	use_pane(0)
	if game.coop: Cut.plank(self, Rect2(SCREEN.x * 0.5 - 9.0, 130.0, 18.0, SCREEN.y), Paint.WOOD_DARK, 2, 0.0, 0.0, false)

func shop_hints() -> Array:
	return [["confirm", "ENTER", "BUY"], ["alt", "L", "KEEP"], ["special", "R", "NEW STOCK"], ["ready", "SPACE", "NEXT WAVE"]]

const PATTER := ["No refunds. Dead men never ask.", "Last owner did not need it any more.", "Best price in hell. Only price in hell.", "You bleed on it, you bought it.", "For you? Same price.",
	"I used to rob people. Now I do this. Same job.", "Wiped most of the blood off.", "Nobody comes back twice. Prove me wrong.", "Buy something. It might hurt less."]

func draw_shop_board(s: GameSession, who: Survivor, at_seat: int) -> void:
	# The awning is a good place to hang a sign.
	var words := "WAVE %d CLEARED" % s.round_number
	Cut.plank(self, Rect2(BOARD.position.x + 14.0, 22, display_width(words, 34) + 60.0, 66), Paint.WOOD_LIGHT, 14, 6.0, -0.012)
	title_at(Vector2(BOARD.position.x + 44.0, 68), words, 34, WHITE, 14)
	draw_money(BOARD.end.x - 6.0, 78, rolling("mat%d" % at_seat, float(who.materials)), 46)
	for i in range(SHOP_CARDS):
		pop(card_rect(i), maxf(out_back(arrived(i + 1, 0.07)), 0.01) * (1.0 + warmth("buy_%d" % i, at_seat) * 0.025))
		draw_offer(i, s, who, at_seat)
	flat()
	draw_shop_buttons(who, at_seat)
	draw_patter(s.round_number + who.items.size() + who.weapons.size())
	draw_bonuses(Vector2(BOARD.position.x + 8.0, SLOT_TOP - 40.0), s, who)
	for i in range(slot_count()): draw_slot(i, s, who, at_seat)
	draw_items(Rect2(BOARD.position.x + 6.0, 838, BOARD.size.x - 12.0, 170), who, 78.0, true)
	draw_hint_row(BOARD.get_center().x, 1046, shop_hints(), 18)
	draw_sheet(SHEET, who, offer_preview(who, at_seat))

# The shopkeeper has something to say about everything you do.
func draw_patter(turn: int) -> void:
	var words: String = PATTER[posmod(turn, PATTER.size())]
	var lines := 1 if text_width(words, 18) < 230.0 else 2
	if lines == 1 and text_width(words, 18) > 230.0: lines = 2
	var wide := minf(300.0, text_width(words, 18) + 40.0)
	var rows := ceili(text_width(words, 18) / (wide - 36.0))
	var box_at := Rect2(KEEPER.x + 98.0, 562.0, wide, 24.0 + 24.0 * rows)
	var points := Cut.shape(box_at, 17, 3.0)
	# The tail goes in on the way up the left-hand side.
	for at in [Vector2(1, -28), Vector2(-26, -10), Vector2(1, -14)]:
		points.insert(points.size() - 1 if at.y == -28.0 else points.size() - 2, Vector2(box_at.position.x, box_at.end.y) + at)
	Cut.lay(self, points, WHITE, 4.0, 4.0)
	draw_wrapped(Vector2(box_at.position.x + 18.0, box_at.position.y + 27.0), words, 18, INK, wide - 34.0, true)

func draw_shop_half(s: GameSession, who: Survivor, at_seat: int) -> void:
	title_at(Vector2(card_rect(0).position.x, 172), "PLAYER %d" % (at_seat + 1), 30, WHITE, 13)
	draw_money(card_rect(1).end.x, 174, rolling("mat%d" % at_seat, float(who.materials)), 36)
	for i in range(SHOP_CARDS):
		pop(card_rect(i), maxf(out_back(arrived(i + 1, 0.07)), 0.01))
		draw_offer(i, s, who, at_seat)
	flat()
	draw_shop_buttons(who, at_seat)
	if at_seat == 0: draw_hint_row(SCREEN.x * 0.5, 48.0, shop_hints(), 18)
	draw_bonuses(Vector2(slot_rect(0).position.x, COOP_SLOT_TOP - 36.0), s, who)
	for i in range(slot_count()): draw_slot(i, s, who, at_seat)
	draw_items(Rect2(slot_rect(0).position.x, slots_bottom() + 12.0, 846.0, 50.0), who, 48.0, true)

func draw_shop_buttons(who: Survivor, at_seat: int) -> void:
	var cost: int = who.shop.reroll_cost()
	draw_button(reroll_rect(), "NEW STOCK  %d" % cost, "reroll", BLUE, at_seat, who.materials < cost)
	# Both seats have to press it, so the button says which of them already has.
	draw_button(go_rect(), "WAITING" if who.ready else "NEXT WAVE", "go", Paint.GREEN, at_seat, who.ready)

func draw_offer(index: int, s: GameSession, who: Survivor, at_seat: int) -> void:
	var rect := card_rect(index)
	var offer: Dictionary = who.shop.offers[index] if index < who.shop.offers.size() else {}
	if offer.is_empty():
		Cut.outline(self, Cut.shape(rect.grow(-14.0), index, 4.0), 4.0, Color(INK, 0.35))
		heading(rect.get_center().x, rect.get_center().y + 10.0, "SOLD", 34, Color(TEXT, 0.45), 0)
		return
	var can_pay: bool = who.materials >= int(offer.price)
	var h := warmth("buy_%d" % index, at_seat)
	var pinned: bool = who.shop.is_locked(index)
	var gun: bool = offer.kind == "weapon"
	var tint: Color = TIERS[int(offer.tier) - 1] if gun else RARITY[ItemCatalog.rarity(ItemCatalog.get_item(String(offer.id)))]
	Cut.paper(self, rect, PANEL.lerp(RAISED, h), 3 + index, 7.0 + h * 4.0, Cut.noise(index, 8) * 0.012)
	draw_focus_ring(rect, h)
	if game.coop: draw_offer_wide(rect, offer, gun, tint, h, s, who, can_pay)
	else: draw_offer_tall(rect, index, offer, gun, tint, h, s, who, can_pay)
	draw_lock(card_lock_rect(index), pinned, warmth("lock_%d" % index, at_seat))

func draw_offer_tall(rect: Rect2, index: int, offer: Dictionary, gun: bool, tint: Color, h: float, s: GameSession, who: Survivor, can_pay: bool) -> void:
	var centre := rect.get_center().x
	# Pinned up by a nail.
	draw_circle(Vector2(centre, rect.position.y + 12.0), 6.0, INK, true, -1.0, true)
	var spot := Vector2(centre, rect.position.y + 92.0)
	blot(spot, 66.0, tint.lerp(PANEL, 0.35))
	var lift := Vector2(0, -absf(sin(age * 6.0)) * 9.0 * h)
	if gun: Icons.weapon(self, String(offer.id), spot + lift, 72.0 + h * 5.0, tint)
	else: Icons.item(self, String(offer.id), spot + lift, 60.0 + h * 5.0, tint)
	if not on_pad(): text_at(rect.position + Vector2(18, 36), str(index + 1), 22, MUTED)
	var name := String(offer.name)
	heading(centre, rect.position.y + 188.0, name, fit_title(name, 26, rect.size.x - 32.0), TEXT, 0)
	var inner := Rect2(rect.position + Vector2(20, 0), rect.size - Vector2(40, 0))
	if gun:
		draw_tier(Vector2(centre, rect.position.y + 208.0), int(offer.tier))
		text_centered(centre, rect.position.y + 240.0, String(offer.text), fit_text(String(offer.text), 18, inner.size.x), SOFT)
		draw_weapon_facts(Rect2(inner.position.x, rect.position.y + 252.0, inner.size.x, 40.0), String(offer.id), int(offer.tier), 22)
		draw_classes(Vector2(centre, rect.position.y + 303.0), WeaponCatalog.classes_of(String(offer.id)), s, who)
	else: draw_perks(Vector2(inner.position.x, rect.position.y + 224.0), String(offer.text), 21, inner.size.x, true)
	draw_price(Rect2(rect.position + Vector2(18, rect.size.y - 60.0), Vector2(rect.size.x - 36.0, 44.0)), int(offer.price), can_pay, h)

func draw_offer_wide(rect: Rect2, offer: Dictionary, gun: bool, tint: Color, h: float, s: GameSession, who: Survivor, can_pay: bool) -> void:
	var spot := rect.position + Vector2(74, 78)
	blot(spot, 52.0, tint.lerp(PANEL, 0.35))
	if gun: Icons.weapon(self, String(offer.id), spot, 58.0 + h * 4.0, tint)
	else: Icons.item(self, String(offer.id), spot, 50.0 + h * 4.0, tint)
	var x := rect.position.x + 142.0
	var name := String(offer.name)
	title_at(Vector2(x, rect.position.y + 78.0), name, fit_title(name, 23, rect.size.x - 158.0), TEXT)
	if gun:
		draw_tier(Vector2(x + 34.0, rect.position.y + 98.0), int(offer.tier), 9.0)
		draw_classes(Vector2(x + 168.0, rect.position.y + 88.0), WeaponCatalog.classes_of(String(offer.id)), s, who)
		draw_weapon_facts(Rect2(rect.position + Vector2(16, 132), Vector2(rect.size.x - 32.0, 44.0)), String(offer.id), int(offer.tier), 22)
	else: draw_perks(Vector2(x, rect.position.y + 108.0), String(offer.text), 19, rect.size.x - 158.0)
	draw_price(Rect2(rect.position + Vector2(16, rect.size.y - 56.0), Vector2(rect.size.x - 32.0, 42.0)), int(offer.price), can_pay, h)

# A tag per weapon class, coloured in when that class is already paying a bonus.
func draw_classes(centre: Vector2, classes: Array, s: GameSession, who: Survivor) -> void:
	var counts := s.class_counts(who)
	var labels: Array[String] = []
	var total := -8.0
	for id in classes:
		var held := int(counts.get(id, 0))
		labels.append("%s %d" % [WeaponCatalog.CLASSES[id].name, held] if held > 0 else String(WeaponCatalog.CLASSES[id].name))
		total += text_width(labels[-1], 14) + 28.0
	var x := centre.x - total * 0.5
	for i in range(classes.size()):
		x += chip(Vector2(x, centre.y), labels[i], WeaponCatalog.CLASSES[classes[i]].color, 14, int(counts.get(classes[i], 0)) > 0) + 8.0

func draw_bonuses(at: Vector2, s: GameSession, who: Survivor) -> void:
	var x := at.x
	var counts := s.class_counts(who)
	var any := false
	for id in counts:
		var steps := s.class_steps(int(counts[id]))
		if steps <= 0: continue
		any = true
		var spec: Dictionary = WeaponCatalog.CLASSES[id]
		x += chip(Vector2(x, at.y), "%s x%d  %s" % [spec.name, int(counts[id]), scaled_bonus(spec, steps)], spec.color, 16) + 9.0
	if not any: text_at(Vector2(x, at.y + 20.0), "Two weapons of the same family make each other stronger", 18, Color("d3bfa2"))

# The class text is written per step, so it is multiplied out for display.
func scaled_bonus(spec: Dictionary, steps: int) -> String:
	var parts: Array[String] = []
	for stat in spec.per_step:
		var amount: float = float(spec.per_step[stat]) * float(steps)
		var suffix := "%" if String(stat) in Stats.PERCENT else ""
		parts.append("%s%s%s %s" % ["+" if amount > 0.0 else "", ItemCatalog._trim(amount), suffix, Stats.LABELS.get(String(stat), stat)])
	return ", ".join(parts)

func draw_slot(index: int, s: GameSession, who: Survivor, at_seat: int) -> void:
	var rect := slot_rect(index)
	if index >= who.weapons.size():
		Cut.lay(self, Cut.shape(rect, 40 + index, 3.0), Paint.WOOD_DARK, 0.0, 4.0)
		text_centered(rect.get_center().x, rect.get_center().y + 7.0, "EMPTY", 18, Color("94745a"))
		return
	var weapon: Weapon = who.weapons[index]
	var sell := warmth("sell_%d" % index, at_seat)
	var merge := warmth("combine_%d" % index, at_seat)
	var tint: Color = TIERS[weapon.tier - 1]
	Cut.paper(self, rect, tint.lerp(PANEL, 0.62).lerp(BAD_PATCH, sell * 0.8), 40 + index, 5.0)
	draw_focus_ring(rect, maxf(sell, merge))
	var tight := game.coop
	Icons.weapon(self, weapon.id, rect.position + Vector2(42, rect.size.y * 0.5), 40.0 if not tight else 31.0, tint)
	var x := rect.position.x + 86.0
	var name := String(weapon.def().name)
	# The merge tag covers the bottom line, so here the price goes up top.
	var selling := sell > 0.5 and merge <= 0.5 and who.weapons.size() > 1 and s.can_combine(index, at_seat)
	if selling: name = "Sell +%d" % weapon.sell_value()
	title_at(Vector2(x, rect.position.y + 29.0), name, fit_title(name, 17, rect.size.x - 98.0), BAD if selling else TEXT)
	draw_tier(Vector2(x + 33.0, rect.position.y + (44.0 if tight else 45.0)), weapon.tier, 8.0)
	# The line at the bottom says what the focused action would actually do.
	var note := "%d dmg" % int(round(WeaponCatalog.damage_at(weapon.id, weapon.tier)))
	var color := SOFT
	if merge > 0.5:
		note = "%d dmg" % int(round(WeaponCatalog.damage_at(weapon.id, weapon.tier + 1)))
		color = GOOD
	elif sell > 0.5 and who.weapons.size() > 1 and not selling:
		note = "Sell +%d" % weapon.sell_value()
		color = BAD
	if tight: text_right(rect.end.x - 12.0, rect.position.y + 50.0, note, 15, color)
	else: text_at(Vector2(x, rect.position.y + 73.0), note, 15, color)
	if s.can_combine(index, at_seat):
		# Shown without having to go looking: a duplicate is an opportunity.
		var chip_at := slot_combine_rect(index)
		scrap(chip_at, Paint.YELLOW.lerp(WHITE, maxf(merge, pulse(5.0) * 0.45)))
		text_centered(chip_at.get_center().x, chip_at.get_center().y + 6.0, "MERGE", 16, INK)

func draw_lock(rect: Rect2, pinned: bool, h: float) -> void:
	scrap(rect, Paint.YELLOW if pinned else RAISED.lerp(PICKED, h), INK)
	Icons.hud(self, "pin", Vector2(rect.position.x + 17.0, rect.get_center().y), 13.0)
	text_at(Vector2(rect.position.x + 32.0, rect.get_center().y + 5.0), "KEPT" if pinned else "KEEP", 14, INK if pinned else SOFT)

# --- the fork in the road ----------------------------------------------------

func draw_fork() -> void:
	var s := game.session
	heading(SCREEN.x * 0.5, 176, "THE ROAD SPLITS", 78, WHITE, 26)
	var note := "Wave %d is that way. So is something else." % (s.round_number + 1)
	inked(Vector2(SCREEN.x * 0.5 - text_width(note, 28) * 0.5, 240), note, 28, WHITE)
	for i in range(s.roads.size()):
		var rect := road_rect(i)
		var road: Dictionary = s.roads[i]
		var h := warmth("road_%d" % i)
		var tint: Color = road.color
		pop(rect, maxf(out_back(arrived(i + 1, 0.08)), 0.01) * (1.0 + h * 0.03))
		Cut.plank(self, Rect2(rect.get_center().x - 20.0, rect.end.y - 20.0, 40, SCREEN.y - rect.end.y + 60.0), Paint.WOOD_DARK, i, 0.0, 0.0, false)
		Cut.plank(self, rect, Paint.WOOD_LIGHT.lerp(tint, 0.18 + h * 0.5), 70 + i, 9.0 + h * 5.0, [-0.012, 0.010, -0.008][i % 3])
		draw_focus_ring(rect, h)
		var x := rect.get_center().x
		Cut.lay(self, Cut.shape(Rect2(x - 62.0, rect.position.y + 32.0, 124, 112), i + 3, 5.0), tint, 5.0)
		Icons.hud(self, String(road.icon), Vector2(x, rect.position.y + 88.0), 48.0)
		heading(x, rect.position.y + 204.0, String(road.name), fit_title(String(road.name), 33, rect.size.x - 48.0), WHITE, 14)
		var note_at := Rect2(rect.position.x + 26.0, rect.position.y + 226.0, rect.size.x - 52.0, 96)
		var safe: bool = String(road.id) == "main"
		scrap(note_at, RAISED if safe else BAD_PATCH)
		draw_wrapped(note_at.position + Vector2(12, 42 if text_width(String(road.bad), 23) > note_at.size.x - 24.0 else 56), String(road.bad), 23, SOFT if safe else BAD, note_at.size.x - 24.0, true)
		note_at.position.y += 110.0
		scrap(note_at, RAISED if safe else GOOD_PATCH)
		draw_wrapped(note_at.position + Vector2(12, 42 if text_width(String(road.good), 23) > note_at.size.x - 24.0 else 56), String(road.good), 23, SOFT if safe else GOOD, note_at.size.x - 24.0, true)
	flat()
	draw_hint_row(SCREEN.x * 0.5, 1040, [["nav", "ARROWS", "LOOK"], ["confirm", "ENTER", "GO THIS WAY"]])

# --- overlays ----------------------------------------------------------------

func draw_upgrades() -> void:
	var s := game.session
	for i in range(s.seats()):
		use_pane(i)
		draw_upgrade_pane(s.seat(i), i)
	use_pane(0)

func draw_upgrade_pane(who: Survivor, at_seat: int) -> void:
	var centre := pane.get_center().x
	var y := 206.0 if game.coop else 230.0
	var t := maxf(out_back(age / 0.30), 0.01)
	draw_set_transform(Vector2(centre, y), -0.02, Vector2(t, t))
	heading(0, 0, "LEVEL %d!" % who.level, 60 if game.coop else 92, GOLD, 28)
	flat()
	var choices: Array[Dictionary] = who.upgrades
	var note := "Pick one" if not choices.is_empty() else "Waiting for the other player"
	inked(Vector2(centre - text_width(note, 28) * 0.5, y + 54.0), note, 28, WHITE)
	# The overlay stays up while the other player is still choosing, so this
	# side has to say why it is waiting rather than sit empty.
	if choices.is_empty(): return
	for i in range(choices.size()):
		var rect := upgrade_rect(i, at_seat)
		var h := warmth("upgrade_%d" % i, at_seat)
		pop(rect, maxf(out_back(arrived(i + 2, 0.07)), 0.01) * (1.0 + h * 0.04))
		draw_upgrade(rect, i, choices[i], h)
	flat()
	draw_hint_row(centre, upgrade_rect(choices.size() - 1, at_seat).end.y + 74.0, [["nav", "ARROWS", "PICK"], ["confirm", "ENTER", "TAKE"]])

func draw_upgrade(rect: Rect2, index: int, choice: Dictionary, h: float) -> void:
	var tint: Color = RARITY[choice.rarity]
	var grand: bool = choice.rarity == "LEGENDARY"
	Cut.paper(self, rect, PANEL.lerp(RAISED, h), 50 + index, 9.0 + h * 5.0, Cut.noise(index, 30) * 0.014)
	draw_focus_ring(rect, h)
	var centre := rect.get_center().x
	var icon: String = String((choice.stats as Dictionary).keys()[0]) if not (choice.stats as Dictionary).is_empty() else "damage"
	if game.coop:
		var at := rect.position + Vector2(80, 112)
		blot(at, 56.0, tint.lerp(PANEL, 0.25))
		Icons.stat(self, icon, at, 50.0 + h * 4.0, tint)
		chip(rect.position + Vector2(150, 24), String(choice.rarity), tint, 15)
		title_at(rect.position + Vector2(150, 88), String(choice.title), fit_title(String(choice.title), 25, rect.size.x - 166.0), TEXT)
		draw_perks(rect.position + Vector2(150, 126), UpgradeCatalog.describe(choice), 22, rect.size.x - 166.0)
		return
	var ribbon := Rect2(centre - 104.0, rect.position.y - 20.0, 208, 44)
	Cut.ribbon(self, ribbon, tint, 24.0)
	heading(centre, ribbon.position.y + 31.0, String(choice.rarity), 21, WHITE, 9)
	var spot := Vector2(centre, rect.position.y + 142.0)
	if grand: rays(spot, 112.0, tint.lerp(PANEL, 0.45), 12, 0.3)
	blot(spot, 78.0, tint.lerp(PANEL, 0.25))
	Icons.stat(self, icon, spot + Vector2(0, -absf(sin(age * 6.0)) * 10.0 * h), 74.0 + h * 6.0, tint)
	if not on_pad(): text_at(rect.position + Vector2(20, 46), str(index + 1), 24, MUTED)
	heading(centre, rect.position.y + 274.0, String(choice.title), fit_title(String(choice.title), 31, rect.size.x - 40.0), TEXT, 0)
	draw_perks(Vector2(rect.position.x + 20.0, rect.position.y + 322.0), UpgradeCatalog.describe(choice), 26, rect.size.x - 40.0, true)

# What you are carrying, for the screens where the fight is stopped.
func draw_build(rect: Rect2, who: Survivor) -> void:
	# The sheet is as long as the list on it.
	var kinds := {}
	for id in who.items: kinds[id] = true
	var fits := maxi(1, int((rect.size.x - 40.0) / 66.0))
	var wanted := 64.0 + 118.0 * ceilf(maxf(float(who.weapons.size()), 1.0) / 3.0) + 60.0 + 68.0 * ceilf(maxf(float(kinds.size()), 1.0) / float(fits)) + 24.0
	rect.size.y = minf(rect.size.y, wanted)
	draw_paper(rect)
	title_at(rect.position + Vector2(26, 46), "WEAPONS", 24, TEXT)
	var across := 3
	var tile := (rect.size.x - 48.0 - 24.0) / float(across)
	for i in range(who.weapons.size()):
		var weapon: Weapon = who.weapons[i]
		var slot := Rect2(rect.position + Vector2(24.0 + float(i % across) * (tile + 12.0), 64.0 + float(i / across) * 118.0), Vector2(tile, 106.0))
		scrap(slot, Color(TIERS[weapon.tier - 1]).lerp(PANEL, 0.5))
		Icons.weapon(self, weapon.id, slot.get_center() - Vector2(0, 11), minf(46.0, tile * 0.46), WHITE)
		draw_tier(Vector2(slot.get_center().x, slot.end.y - 15.0), weapon.tier, 9.0)
	var top := 64.0 + 118.0 * ceilf(maxf(float(who.weapons.size()), 1.0) / float(across)) + 36.0
	title_at(rect.position + Vector2(26, top), "ITEMS", 24, TEXT)
	draw_items(Rect2(rect.position + Vector2(24, top + 16.0), Vector2(rect.size.x - 48.0, rect.size.y - top - 30.0)), who, 58.0)

func draw_pause() -> void:
	var s := game.session
	var slam := maxf(out_back(age / 0.25), 0.01)
	draw_set_transform(Vector2(SCREEN.x * 0.5, 300), -0.02, Vector2(slam, slam))
	heading(0, 0, "PAUSED", 88, WHITE, 28)
	flat()
	var note := "Wave %d   -   %d kills   -   danger %d" % [s.round_number, s.kills, s.danger]
	inked(Vector2(SCREEN.x * 0.5 - text_width(note, 26) * 0.5, 364), note, 26, WHITE)
	var rows := [["KEEP FIGHTING", "resume", Paint.GREEN], ["SETTINGS", "settings", BLUE], ["LEAVE", "menu", PINK]]
	for i in range(rows.size()): draw_button(pause_row_rect(i), rows[i][0], rows[i][1], rows[i][2], 0, false, 34)
	var ease_in := (1.0 - out_cubic(age / 0.28)) * 460.0
	if game.coop:
		for i in range(s.seats()):
			slide(Vector2(ease_in * (-1.0 if i == 0 else 1.0), 0))
			draw_build(Rect2(48.0 if i == 0 else SCREEN.x - 428.0, 40, 380, 1000), s.seat(i))
	else:
		slide(Vector2(-ease_in, 0))
		draw_build(Rect2(48, 40, 380, 1000), s.seat(0))
		slide(Vector2(ease_in, 0))
		draw_sheet(SHEET, s.seat(0))
	flat()
	draw_hint_row(SCREEN.x * 0.5, pause_row_rect(rows.size() - 1).end.y + 80.0, [["nav", "ARROWS", "MOVE"], ["confirm", "ENTER", "SELECT"], ["back", "ESC", "RESUME"]])

# Leaving mid-run throws the run away: unlike dying, an abandoned run pays
# nothing at all, so it is worth one question.
func draw_confirm_quit() -> void:
	var s := game.session
	var panel := Rect2(SCREEN.x * 0.5 - 440.0, 270, 880, 486)
	pop(panel, maxf(out_back(age / 0.25), 0.01))
	draw_paper(panel, PANEL, 10.0)
	heading(SCREEN.x * 0.5, 364, "RUNNING AWAY?", 56, TEXT, 0)
	text_centered(SCREEN.x * 0.5, 418, "Wave %d   -   level %d   -   %d kills" % [s.round_number, s.level, s.kills], 25, SOFT)
	text_centered(SCREEN.x * 0.5, 460, "Leave now and you get no gems for it.", 25, BAD)
	var rows := [["LEAVE", "quit_run", PINK], ["KEEP FIGHTING", "keep_playing", Paint.GREEN]]
	for i in range(rows.size()): draw_button(confirm_row_rect(i), rows[i][0], rows[i][1], rows[i][2], 0, false, 32)
	flat()

func draw_settings(title: String) -> void:
	heading(SCREEN.x * 0.5, 128, title, 64, WHITE, 22)
	var rows := [
		{"action": "sfx", "label": "Sound", "level": game.audio.volume},
		{"action": "music", "label": "Music", "level": game.audio.music_volume},
		{"action": "window", "label": "Window", "value": DisplaySettings.WINDOW_MODES[game.profile.choice("window_mode")]},
		# Only a window has a size worth setting. Greyed rather than hidden, so
		# the rows do not move about.
		{"action": "resolution", "label": "Resolution", "value": DisplaySettings.resolution_label(game.profile.choice("resolution")),
			"dim": game.profile.choice("window_mode") != 0},
		{"action": "quality", "label": "Effects", "value": DisplaySettings.QUALITY[game.profile.choice("quality")]},
		{"action": "fps", "label": "Frame rate cap", "value": DisplaySettings.fps_label(game.profile.choice("fps_cap"))},
		{"action": "showfps", "label": "Show FPS", "on": game.profile.setting("show_fps")},
		{"action": "rift", "label": "Screen shake", "on": game.rift_effects_enabled},
		{"action": "controls", "label": "Controls", "go": true},
		{"action": "back", "label": "Back", "go": true},
	]
	draw_paper(Rect2(settings_row_rect(0).position - Vector2(30, 30), Vector2(SETTINGS_ROW.x + 60.0, settings_row_rect(rows.size() - 1).end.y - SETTINGS_TOP + 60.0)), PANEL, 10.0)
	for i in range(rows.size()): draw_setting(i, rows[i])
	draw_hint_row(SCREEN.x * 0.5, settings_row_rect(rows.size() - 1).end.y + 76.0, [["nav", "ARROWS", "PICK / ADJUST"], ["confirm", "ENTER", "CHANGE"], ["back", "ESC", "BACK"]])

func draw_setting(index: int, row: Dictionary) -> void:
	var rect := settings_row_rect(index)
	var h := warmth(String(row.action))
	var dim := bool(row.get("dim", false))
	var mid := rect.get_center().y
	if h > 0.05: scrap(rect, PANEL.lerp(PICKED, h), Color(INK, h))
	else: draw_line(Vector2(rect.position.x + 16.0, rect.end.y + 5.0), Vector2(rect.end.x - 16.0, rect.end.y + 5.0 + Cut.noise(index, 1) * 2.0), EDGE, 3.0, true)
	title_at(Vector2(rect.position.x + 26.0 + h * 8.0, mid + 10.0), String(row.label), 26, DIM if dim else TEXT)
	var right := rect.end.x - 26.0
	if row.has("level"):
		var level: float = row.level
		var bar := settings_bar_rect(index)
		meter(bar, level, Paint.GREEN)
		# The handle is a slime. Of course it is.
		var grip := Vector2(bar.position.x + bar.size.x * level, bar.get_center().y - 8.0)
		draw_texture_rect(Icons.texture("res://assets/sprites/e_husk.png"), Rect2(grip - Vector2(36, 36) * (1.0 + h * 0.15), Vector2(72, 72) * (1.0 + h * 0.15)), false, Color("b6e36a"))
		draw_texture_rect(Icons.texture("res://assets/sprites/e_husk_face.png"), Rect2(grip - Vector2(36, 36) * (1.0 + h * 0.15), Vector2(72, 72) * (1.0 + h * 0.15)), false)
		text_right(right, mid + 8.0, "OFF" if level <= 0.0 else "%d%%" % int(round(level * 100.0)), 23, BAD if level <= 0.0 else TEXT)
	elif row.has("value"):
		var tint := DIM if dim else TEXT
		text_centered(right - 150.0, mid + 8.0, String(row.value), fit_text(String(row.value), 23, 250.0), tint)
		for side in [-1.0, 1.0]:
			var tip := Vector2(right - 150.0 + side * (148.0 + h * 5.0), mid)
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-side * 15.0, -11.0), tip + Vector2(-side * 15.0, 11.0)]), tint)
	elif row.has("on"):
		var on := bool(row.on)
		var square := Rect2(right - 46.0, mid - 19.0, 38.0, 38.0)
		scrap(square, RAISED, INK, 4.0)
		if on: Icons.hud(self, "check", square.get_center() + Vector2(4, -6), 30.0)
	else: Icons.hud(self, "arrow", Vector2(right - 26.0 + h * 6.0, mid), 21.0)

# Every binding, both devices side by side. The pad column comes from asking
# pad_verb about each button, so it cannot claim a binding that does not exist.
func draw_controls() -> void:
	heading(SCREEN.x * 0.5, 108, "CONTROLS", 60, WHITE, 22)
	var rows: Array = game.CONTROL_ROWS
	var left := SCREEN.x * 0.5 - 620.0
	draw_paper(Rect2(left - 24.0, 138, 1288, 82.0 + float(rows.size()) * 52.0), PANEL, 10.0)
	title_at(Vector2(left + 540.0, 182), "KEYBOARD", 20, MUTED)
	title_at(Vector2(left + 910.0, 182), "%s PAD" % Gamepad.brand().to_upper(), 20, MUTED)
	for i in range(rows.size()):
		var row: Dictionary = rows[i]
		var line := Rect2(left, 196.0 + float(i) * 52.0, 1240, 48)
		draw_line(Vector2(left + 14.0, line.end.y + 2.0), Vector2(line.end.x - 14.0, line.end.y + 2.0 + Cut.noise(i, 4) * 2.0), EDGE, 3.0, true)
		var y := line.get_center().y + 9.0
		title_at(Vector2(left + 26.0, y), String(row.label), 23, TEXT)
		text_at(Vector2(left + 540.0, y), String(row.key), 22, SOFT)
		var pad: String = String(row.pad) if row.has("pad") else game.pad_button_for(String(row.verb))
		text_at(Vector2(left + 910.0, y), pad if pad != "" and pad != "—" else "-", 22, SOFT)
	draw_button(controls_back_rect(), "BACK", "back", PINK, 0, false, 28)

# --- the end -----------------------------------------------------------------

func draw_game_over() -> void:
	var drop := out_back(age / 0.45)
	draw_set_transform(Vector2(SCREEN.x * 0.5, 44.0 + 100.0 * drop), -0.015)
	heading(0, 0, "YOU DIED", 104, Color("e8392c"), 32)
	flat()
	draw_run_summary()
	draw_hint_row(SCREEN.x * 0.5, 1034, [["confirm", "SPACE", "GO AGAIN"], ["back", "ESC", "MAIN MENU"]], 24)

func draw_victory() -> void:
	rays(Vector2(SCREEN.x * 0.5, 110), 1300.0, Color(Paint.YELLOW, 0.22), 20, 0.08)
	var drop := out_back(age / 0.45)
	draw_set_transform(Vector2(SCREEN.x * 0.5, 44.0 + 100.0 * drop), -0.015)
	heading(0, 0, "YOU CLAWED OUT", 92, GOLD, 32)
	flat()
	draw_run_summary()
	draw_hint_row(SCREEN.x * 0.5, 1034, [["confirm", "SPACE", "MAIN MENU"]], 24)

# Shared by the death and victory screens: what the run actually was, counted up
# one line at a time, beside the build that did it.
func draw_run_summary() -> void:
	var s := game.session
	var panel := Rect2(48, 200, 460, 780)
	draw_paper(panel)
	var lines := [["Wave", "%d / %d" % [s.round_number, Balance.FINAL_WAVE]], ["Danger", str(s.danger)],
		["Time", "%d:%02d" % [int(s.run_time) / 60, int(s.run_time) % 60]], ["Level", str(s.level)]]
	var y := panel.position.y + 70.0
	for i in range(lines.size()):
		if arrived(i + 3, 0.10) <= 0.0: continue
		text_at(Vector2(panel.position.x + 34.0, y + float(i) * 60.0), lines[i][0], 28, SOFT)
		heading_right(panel.end.x - 34.0, y + float(i) * 60.0, lines[i][1], 32, TEXT, 0)
		draw_line(Vector2(panel.position.x + 30.0, y + float(i) * 60.0 + 17.0), Vector2(panel.end.x - 30.0, y + float(i) * 60.0 + 17.0 + Cut.noise(i, 2) * 2.0), EDGE, 3.0, true)
	var tally := out_cubic((age - 0.7) / 0.8)
	Icons.hud(self, "skull", Vector2(panel.position.x + 66.0, y + 282.0), 36.0)
	heading_right(panel.end.x - 34.0, y + 300.0, str(int(round(float(s.kills) * tally))), 50, TEXT, 0)
	Icons.hud(self, "gem", Vector2(panel.position.x + 66.0, y + 368.0), 36.0)
	heading_right(panel.end.x - 34.0, y + 386.0, "+%d" % int(round(float(game.last_reward) * tally)), 50, TEXT, 0)
	draw_unlocks(Rect2(panel.position.x + 24.0, y + 434.0, panel.size.x - 48.0, 256.0))
	var middle := Rect2(556, 200, 888, 780)
	for i in range(s.seats()):
		var share := middle.size.x / float(s.seats())
		draw_build(Rect2(middle.position.x + share * float(i) + (12.0 if i > 0 else 0.0), middle.position.y, share - (12.0 if s.seats() > 1 else 0.0), middle.size.y), s.seat(i))
	draw_sheet(Rect2(SHEET.position.x, 200, SHEET.size.x, 780), s.seat(0))

# An achievement nobody is told about is not one.
func draw_unlocks(rect: Rect2) -> void:
	var y := rect.position.y
	var next_danger: int = game.danger + 1
	if game.state == "victory" and next_danger < Balance.DANGER_LEVELS and game.profile.max_danger() >= next_danger:
		scrap(Rect2(rect.position.x, y, rect.size.x, 52.0), BAD_PATCH)
		heading(rect.get_center().x, y + 35.0, "DANGER %d OPEN" % next_danger, 24, TEXT, 0)
		y += 62.0
	for id in game.last_earned:
		if y + 58.0 > rect.end.y: return
		var def := AchievementCatalog.get_achievement(String(id))
		var line := Rect2(rect.position.x, y, rect.size.x, 56.0)
		scrap(line, PICKED.lerp(Paint.YELLOW, pulse(4.0) * 0.25))
		var opens := int(def.unlocks)
		if opens >= 0: draw_portrait(Vector2(line.position.x + 38.0, line.get_center().y), CharacterCatalog.get_character(opens), 68.0)
		else: Icons.hud(self, "trophy", Vector2(line.position.x + 36.0, line.get_center().y), 23.0)
		title_at(Vector2(line.position.x + 78.0, line.get_center().y + 8.0), String(def.name), fit_title(String(def.name), 22, line.size.x - 96.0), TEXT)
		y += 66.0
