class_name GameUI
extends Hud

# The screens. The kit is in UiCanvas, the geometry in UiLayout and the fight in
# Hud; what is left here is what each menu says and in what order it arrives.

# Screens with nothing live behind them, which get the title's rift instead.
const STAGED := ["title", "lobby", "armory", "awards", "settings", "controls"]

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
		var crossed: bool = (was in STAGED) != (seen_state in STAGED)
		if was != "" and (crossed or seen_state == "shop" or (was == "shop" and seen_state == "playing")): wipe = 1.0
	age += delta
	notice_age += delta
	wipe = maxf(0.0, wipe - delta * 2.1)
	stage.visible = game.state in STAGED
	stage.focus_goal = 1.0 if game.state == "title" else 0.0
	game.session.visible = not stage.visible
	if stage.visible:
		stage.dress(CharacterCatalog.get_character(game.selected_character), String(GunCatalog.get_gun(game.selected_gun).weapon))
	warm_up(delta)
	tick_hud(delta)
	curtain.visible = wipe > 0.0
	if curtain.visible: curtain.queue_redraw()

# Slanted boards sweeping off to the right, one after another.
func draw_curtain() -> void:
	var boards := 10
	var wide := SCREEN.x / float(boards) + 40.0
	for i in range(boards):
		var t := clampf(wipe * 1.7 - float(boards - 1 - i) * 0.07, 0.0, 1.0)
		if t <= 0.0: continue
		var span := wide * (1.0 - pow(1.0 - t, 2.0))
		var right := float(i + 1) * SCREEN.x / float(boards) + 60.0
		var x := right - span
		curtain.draw_colored_polygon(PackedVector2Array([Vector2(x + 60, 0), Vector2(right + 60, 0), Vector2(right - 60, SCREEN.y), Vector2(x - 60, SCREEN.y)]),
			INK if i % 2 == 0 else Color("170f2c"))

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
		"paused": draw_pause()
		"confirm_quit": draw_confirm_quit()
		"settings_pause": draw_settings("SETTINGS")
		"game_over": draw_game_over()
		"victory": draw_victory()
		_: draw_hud()
	flat()
	if notice_age < 2.2:
		var wide := text_width(notice, 24) + 60.0
		var rise := out_back(notice_age / 0.25) * 70.0
		var bar := Rect2((SCREEN.x - wide) * 0.5, SCREEN.y - 20.0 - rise, wide, 54.0)
		draw_panel(bar, Color("4a1c34"), BAD)
		text_centered(SCREEN.x * 0.5, bar.get_center().y + 8.0, notice, 24, WHITE)

# --- shared pieces -----------------------------------------------------------

# A button: a slab in its own colour, which lifts and lights when it is chosen.
func draw_button(rect: Rect2, label: String, action: String, color: Color, at_seat: int = 0, dead: bool = false, size: int = 24) -> void:
	var h := warmth(action, at_seat)
	var face := Rect2(rect.position - Vector2(0, h * 4.0), rect.size)
	var base := Color("322552") if not dead else Color("231a3a")
	draw_focus_ring(Rect2(face.position, face.size + Vector2(0, 7)), h)
	slab(face, base.lerp(color, h * (0.35 if dead else 1.0)), color.lerp(WHITE, h * 0.5) if not dead else DIM,
		color.darkened(0.55), 7.0 + h * 4.0)
	var fitted := fit_title(label, size, rect.size.x - 36.0)
	var tint := DIM.lerp(WHITE, h) if dead else color.lerp(WHITE, 0.55).lerp(INK, h)
	heading(face.get_center().x, face.get_center().y + fitted * 0.36, label, fitted, tint, 0)

# A character standing still: the body and face are separate art, as in the rig.
func draw_portrait(centre: Vector2, def: Dictionary, height: float, known: bool = true) -> void:
	var tint := Color.WHITE if known else Color(0.10, 0.07, 0.19)
	var box_at := Rect2(centre - Vector2(height, height) * 0.5, Vector2(height, height))
	var id := String(def.texture)
	var foot := Icons.texture("res://assets/sprites/foot.png")
	var half := height * 0.115
	for side in [-1.0, 1.0]:
		var at := centre + Vector2(side * height * 0.115, height * ActorRig.GROUND)
		draw_texture_rect(foot, Rect2(at - Vector2(half, half * 1.2), Vector2(half, half) * 2.0), false, def.get("foot", WHITE) if known else tint)
	draw_texture_rect(Icons.texture("res://assets/sprites/%s.png" % id), box_at, false, tint)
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
	var fill := Color("1e4a4a").lerp(TEAL, h) if can_pay else Color("3a1c33")
	box(rect, fill, TEAL if can_pay else Color("8a3a55"), 2.0, 12.0)
	var words := str(price)
	var wide := display_width(words, 24) + 40.0
	var x := rect.get_center().x - wide * 0.5
	Icons.hud(self, "shard", Vector2(x + 14.0, rect.get_center().y), 15.0)
	title_at(Vector2(x + 38.0, rect.get_center().y + 9.0), words, 24, (WHITE if can_pay else BAD).lerp(INK, h if can_pay else 0.0))

func draw_money(right: float, y: float, amount: float, size: int = 44) -> void:
	var words := str(int(round(amount)))
	title_at(Vector2(right - display_width(words, size), y), words, size, Color("8cffd1"), 14)
	Icons.hud(self, "shard", Vector2(right - display_width(words, size) - size * 0.75, y - size * 0.36), size * 0.62)

const SHEET_STATS := ["max_hp", "hp_regen", "lifesteal", "armor", "dodge", "speed", "damage", "attack_speed",
	"crit_chance", "crit_damage", "attack_range", "knockback", "slow", "pickup_radius", "harvesting", "luck"]
# Only on the sheet once something grants them.
const RARE_STATS := ["cooldowns", "multishot", "burn", "thorns"]

# The character sheet. `preview` is what the offer under the cursor would change,
# shown on the line it changes: reading a card and doing sums is not the game.
func draw_sheet(rect: Rect2, who: Survivor, preview: Dictionary = {}) -> void:
	draw_panel(rect)
	var def := CharacterCatalog.get_character(who.character)
	glow(rect.position + Vector2(74, 78), 62.0, Color(def.color, 0.7))
	draw_portrait(rect.position + Vector2(74, 74), def, 118.0)
	var name := String(def.name)
	title_at(rect.position + Vector2(142, 62), name, fit_title(name, 24, rect.size.x - 162.0), def.color)
	text_at(rect.position + Vector2(142, 92), "Level %d" % who.level, 22, SOFT)
	var hp: float = maxf(who.player.hp, 0.0) if is_instance_valid(who.player) else 0.0
	var top: float = who.player.max_hp if is_instance_valid(who.player) else 1.0
	meter(Rect2(rect.position + Vector2(24, 146), Vector2(rect.size.x - 48, 24)), hp / maxf(top, 1.0), Color("ff4d6d"))
	var words_hp := "%d / %d" % [int(ceil(hp)), int(top)]
	inked(Vector2(rect.get_center().x - text_width(words_hp, 21) * 0.5, rect.position.y + 165.0), words_hp, 21, WHITE, 6)
	var y := rect.position.y + 192.0
	var shown: Array = SHEET_STATS + RARE_STATS.filter(func(id: String) -> bool:
		return not is_zero_approx(who.stats.get_stat(id)) or preview.has(id))
	var tall := (rect.size.y - 212.0) / float(shown.size())
	for i in range(shown.size()):
		var stat: String = shown[i]
		var line := Rect2(rect.position.x + 14.0, y + float(i) * tall, rect.size.x - 28.0, tall - 4.0)
		var change := float(preview.get(stat, 0.0))
		if not is_zero_approx(change): box(line, Color(GOOD if change > 0.0 else BAD, 0.20), Color(GOOD if change > 0.0 else BAD, 0.6), 2.0, 9.0)
		elif i % 2 == 0: box(line, Color(1, 1, 1, 0.035), Color(1, 1, 1, 0.0), 0.0, 9.0)
		var mid := line.get_center().y
		Icons.stat(self, stat, Vector2(line.position.x + 24.0, mid), 17.0, SOFT)
		text_at(Vector2(line.position.x + 52.0, mid + 7.0), String(Stats.LABELS[stat]), 20, SOFT)
		var value := who.stats.get_stat(stat)
		var plain := float(Stats.BASE.get(stat, 0.0))
		var tint := MUTED if is_equal_approx(value, plain) else (GOOD if value > plain else BAD)
		var suffix := "%" if stat in Stats.PERCENT else ""
		var x := line.end.x - 14.0
		if not is_zero_approx(change):
			var words := "%s%s" % ["+" if change > 0.0 else "", ItemCatalog._trim(change)]
			text_right(x, mid + 7.0, words, 21, GOOD if change > 0.0 else BAD)
			x -= text_width(words, 21) + 12.0
		text_right(x, mid + 7.0, ItemCatalog._trim(value) + suffix, 21, tint)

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

# Duplicates stack, so a long run is a wall of icons and not a paragraph.
func draw_items(area: Rect2, who: Survivor, tile: float = 60.0) -> void:
	var order: Array[String] = []
	var counts := {}
	for id in who.items:
		if not counts.has(id): order.append(id)
		counts[id] = int(counts.get(id, 0)) + 1
	if order.is_empty():
		text_at(area.position + Vector2(0, tile * 0.6), "Nothing yet", 20, DIM)
		return
	var step := tile + 9.0
	var across := maxi(1, int((area.size.x + 9.0) / step))
	var tip := ""
	var tip_at := Vector2.ZERO
	var mouse := get_viewport().get_mouse_position()
	for i in range(order.size()):
		var at := area.position + Vector2(float(i % across) * step, float(i / across) * step)
		if at.y + tile > area.end.y + 2.0: break
		var def := ItemCatalog.get_item(order[i])
		var rect := Rect2(at, Vector2(tile, tile))
		var over := game.mouse_active() and rect.has_point(mouse)
		box(rect, Color(def.color, 0.34 if over else 0.16), Color(def.color, 1.0 if over else 0.6), 2.0, 12.0)
		Icons.item(self, order[i], rect.get_center(), tile * 0.40, def.color)
		if int(counts[order[i]]) > 1:
			var words := "x%d" % int(counts[order[i]])
			inked(rect.end - Vector2(text_width(words, 18) + 3.0, 4.0), words, 18, WHITE)
		if over:
			tip = order[i]
			tip_at = Vector2(rect.get_center().x, rect.position.y)
	if tip != "": draw_tip(tip_at, ItemCatalog.get_item(tip))

func draw_tip(at: Vector2, def: Dictionary) -> void:
	var lines := ItemCatalog.describe(def).split(", ", false)
	var wide := display_width(String(def.name), 18)
	for line in lines: wide = maxf(wide, text_width(line, 19))
	var size := Vector2(wide + 40.0, 48.0 + 26.0 * lines.size())
	var rect := Rect2(Vector2(clampf(at.x - size.x * 0.5, 12.0, SCREEN.x - size.x - 12.0), at.y - size.y - 14.0), size)
	draw_panel(rect, RAISED, def.color)
	title_at(rect.position + Vector2(20, 32), String(def.name), 18, def.color)
	draw_perks(rect.position + Vector2(20, 60), ItemCatalog.describe(def), 19, 900.0)

func draw_tier(centre: Vector2, tier: int) -> void:
	for i in range(WeaponCatalog.MAX_TIER):
		var at := centre + Vector2((float(i) - float(WeaponCatalog.MAX_TIER - 1) * 0.5) * 15.0, 0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(6, 0), at + Vector2(0, 7), at + Vector2(-6, 0)]),
			TIERS[tier - 1] if i < tier else Color("3b2c5e"))

# --- title -------------------------------------------------------------------

const TITLE_LABELS := {
	"play": "PLAY", "coop": "CO-OP", "armory": "ARMORY",
	"settings": "SETTINGS", "awards": "ACHIEVEMENTS", "quit": "QUIT",
}
const TITLE_COLORS := {
	"play": TEAL, "coop": GOLD, "armory": VIOLET, "settings": BLUE, "awards": Color("ff9d5c"), "quit": PINK,
}

func draw_title() -> void:
	# Letter by letter, each one dropping in and then riding its own slow wave.
	var x := MENU_LEFT - 8.0
	var word := "RIFTBOUND"
	var clock := Time.get_ticks_msec() * 0.001
	for i in range(word.length()):
		var t := arrived(i, 0.05, 0.45)
		var size := 122
		if t > 0.0:
			var at := Vector2(x, 262.0 - (1.0 - out_back(t)) * 260.0 + sin(clock * 1.6 - float(i) * 0.55) * 6.0)
			draw_string_outline(display, at + Vector2(0, 13), word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, 34, INK)
			draw_string_outline(display, at + Vector2(0, 7), word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, 14, Color("5a2fc2"))
			draw_string(display, at, word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, WHITE.lerp(Color("9ff5ff"), 0.5 + 0.5 * sin(clock * 1.6 - float(i) * 0.55)))
		x += display_width(word[i], size) - 4.0
	var tag := out_cubic((age - 0.45) / 0.35)
	if tag > 0.0:
		var bar := Rect2(MENU_LEFT, 312, 470.0 * tag, 56)
		if bar.size.x > 12.0: draw_colored_polygon(PackedVector2Array([bar.position, Vector2(bar.end.x + 18, bar.position.y), Vector2(bar.end.x - 6, bar.end.y), Vector2(bar.position.x, bar.end.y)]), Color("ff3d7f"))
		if tag > 0.9: title_at(Vector2(MENU_LEFT + 18, 354), "SURVIVORS", 40, WHITE)
	var rows := game.menu_items()
	for i in range(rows.size()):
		var t := out_back(arrived(i + 4))
		var action := rows[i]
		var h := warmth(action)
		slide(Vector2((t - 1.0) * 700.0 + h * 16.0, 0))
		draw_button(menu_button_rect(i), String(TITLE_LABELS.get(action, action)), action, TITLE_COLORS.get(action, SOFT), 0, false, 28)
	flat()
	var corner := SCREEN.x - 60.0
	var coins := str(game.profile.coins())
	title_at(Vector2(corner - display_width(coins, 36), 84), coins, 36, GOLD, 12)
	Icons.hud(self, "coin", Vector2(corner - display_width(coins, 36) - 34.0, 71), 24.0)
	var hero := CharacterCatalog.get_character(game.selected_character)
	heading(TitleStage.HERO.x, 1040, String(hero.name), 26, hero.color, 12)
	draw_hint_row(MENU_LEFT + MENU_BUTTON.x * 0.5, 1034, [["nav", "ARROWS", "MOVE"], ["confirm", "ENTER", "SELECT"]])

# --- lobby -------------------------------------------------------------------

func draw_lobby() -> void:
	var lobby := game.lobby
	heading(SCREEN.x * 0.5, 104, "CO-OP", 56, GOLD, 18)
	text_centered(SCREEN.x * 0.5, 152, "Pick a survivor each" if lobby.stage == "character" else "Pick a starting weapon each", 26, SOFT)
	for i in range(Lobby.SEATS):
		use_pane(i)
		draw_lobby_pane(i)
	use_pane(0)
	var footer := LOBBY_BOX_TOP + LOBBY_BOX_HEIGHT + 82.0
	if not lobby.everyone_in(): heading(SCREEN.x * 0.5, footer, "BOTH PLAYERS HAVE TO JOIN", 24, GOLD)
	elif lobby.all_locked(): heading(SCREEN.x * 0.5, footer, "HERE WE GO", 28, TEAL)
	else: draw_hint_row(SCREEN.x * 0.5, footer, [["nav", "ARROWS", "CHOOSE"], ["confirm", "ENTER", "LOCK IN"], ["back", "ESC", "BACK"]])

func draw_lobby_pane(at_seat: int) -> void:
	var lobby := game.lobby
	var accent := TEAL if at_seat == 0 else GOLD
	var joined := bool(lobby.joined[at_seat])
	var frame := Rect2(pane.position.x + 40.0, LOBBY_BOX_TOP, pane.size.x - 80.0, LOBBY_BOX_HEIGHT)
	var t := out_back(arrived(at_seat * 2))
	pop(frame, maxf(t, 0.01))
	draw_panel(frame, PANEL if joined else Color(PANEL, 0.75), accent if joined else EDGE, 4.0 if joined else 2.0, 26.0)
	var centre := frame.get_center().x
	heading(centre, frame.position.y + 50.0, "PLAYER %d" % (at_seat + 1), 26, accent if joined else MUTED, 0)
	if not joined:
		draw_lobby_join(at_seat, frame, accent)
		flat()
		return
	# Whatever actually took this seat, not what used to be assumed to.
	text_centered(centre, frame.position.y + 78.0, Controls.label(String(lobby.seat_device[at_seat])), 19, MUTED)
	if lobby.stage == "character": draw_lobby_character(at_seat, frame)
	else: draw_lobby_weapon(at_seat, frame)
	var picks := lobby.options()
	for i in range(picks.size()): draw_lobby_chip(i, picks, at_seat, accent)
	if bool(lobby.locked[at_seat]):
		var badge := Rect2(centre - 130.0, frame.end.y - 76.0, 260.0, 52.0)
		slab(badge, accent, WHITE, accent.darkened(0.5), 5.0)
		heading(centre, badge.get_center().y + 9.0, "READY", 26, INK, 0)
	flat()

func draw_lobby_join(at_seat: int, frame: Rect2, accent: Color) -> void:
	var centre := frame.get_center()
	var next_up: bool = at_seat == game.lobby.next_seat()
	heading(centre.x, centre.y - 70.0, "HOLD TO JOIN" if next_up else "WAITING...", 34, WHITE if next_up else DIM, 0)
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
	glow(Vector2(centre, frame.position.y + 186.0), 110.0, Color(def.color, 0.55))
	draw_portrait(Vector2(centre, frame.position.y + 170.0 + sin(age * 2.2) * 5.0), def, 196.0)
	heading(centre, frame.position.y + 304.0, String(def.name), 34, def.color, 0)
	text_centered(centre, frame.position.y + 334.0, String(def.description), 21, SOFT)
	draw_character_facts(Vector2(centre, frame.position.y + 366.0), def)
	draw_perks(Vector2(frame.position.x + 60.0, frame.position.y + 398.0), perks_of(def), 19, frame.size.x - 120.0, true)

func perks_of(def: Dictionary) -> String:
	var perks := ItemCatalog.describe(def)
	return perks if perks != "" else "No strengths or weaknesses"

func draw_character_facts(at: Vector2, def: Dictionary, centred: bool = true) -> void:
	var facts: Array[String] = ["%d HP" % int(def.hp), "%d SPEED" % int(def.speed), "%d WEAPONS" % int(def.get("slots", 6))]
	var kinds: Array = def.get("kinds", [])
	if not kinds.is_empty(): facts.append("%s ONLY" % String(kinds[0]).to_upper())
	var total := -10.0
	for fact in facts: total += text_width(fact, 17) + 28.0
	var x := at.x - (total * 0.5 if centred else 0.0)
	for i in range(facts.size()): x += chip(Vector2(x, at.y - 14.0), facts[i], GOLD if i >= 2 else SOFT, 17) + 10.0

func draw_lobby_weapon(at_seat: int, frame: Rect2) -> void:
	var def := GunCatalog.get_gun(int(game.lobby.gun[at_seat]))
	var id := String(def.weapon)
	var weapon := WeaponCatalog.get_weapon(id)
	var centre := frame.get_center().x
	glow(Vector2(centre, frame.position.y + 186.0), 110.0, Color(def.color, 0.55))
	Icons.weapon(self, id, Vector2(centre, frame.position.y + 186.0 + sin(age * 2.2) * 5.0), 92.0, def.color)
	heading(centre, frame.position.y + 320.0, String(def.name), 34, def.color, 0)
	text_centered(centre, frame.position.y + 352.0, String(def.description), 21, SOFT)
	draw_weapon_facts(Rect2(centre - 190.0, frame.position.y + 392.0, 380.0, 60.0), id, 1)

func draw_lobby_chip(index: int, picks: Array, at_seat: int, accent: Color) -> void:
	var lobby := game.lobby
	var value := int(picks[index])
	var rect := lobby_chip_rect(index, picks.size())
	var chosen := lobby.selection(at_seat) == value
	var people := lobby.stage == "character"
	var tint: Color = CharacterCatalog.get_character(value).color if people else GunCatalog.get_gun(value).color
	if chosen: draw_focus_ring(rect, 1.0, 16.0)
	box(rect, Color(tint, 0.34 if chosen else 0.12), accent if chosen else Color(tint, 0.5), 3.0, 16.0)
	if people: draw_portrait(rect.get_center(), CharacterCatalog.get_character(value), 92.0)
	else: Icons.weapon(self, String(GunCatalog.get_gun(value).weapon), rect.get_center(), 40.0, tint)

# --- armory ------------------------------------------------------------------

func draw_weapon_facts(rect: Rect2, id: String, tier: int, size: int = 26) -> void:
	var def := WeaponCatalog.get_weapon(id)
	var hit := WeaponCatalog.damage_at(id, tier)
	var facts := [["DAMAGE", "%d" % int(round(hit)) if int(def.shots) <= 1 else "%dx%d" % [int(round(hit)), int(def.shots)]],
		["PER SEC", "%d" % int(round(hit * float(def.shots) / WeaponCatalog.cooldown_at(id, tier)))], ["RANGE", str(int(def.range))]]
	for i in range(facts.size()):
		var x := rect.position.x + rect.size.x * (float(i) + 0.5) / 3.0
		text_centered(x, rect.position.y + 15.0, facts[i][0], 15, MUTED)
		heading(x, rect.position.y + 18.0 + size, facts[i][1], size, WHITE, 0)

func draw_armory() -> void:
	draw_button(armory_back_rect(), "BACK", "back", SOFT, 0, false, 20)
	heading(SCREEN.x * 0.5, 104, "ARMORY", 56, WHITE, 18)
	var def := CharacterCatalog.get_character(game.selected_character)
	var panel := character_panel_rect()
	var h := warmth("character")
	draw_focus_ring(panel, h, 26.0)
	draw_panel(panel, PANEL.lerp(RAISED, h * 0.6), def.color, 4.0, 26.0)
	var spot := panel.position + Vector2(235, 178)
	rays(spot, 170.0, Color(def.color, 0.30))
	draw_portrait(spot + Vector2(0, sin(age * 2.2) * 6.0), def, 290.0)
	var x := panel.position.x + 470.0
	title_at(Vector2(x, panel.position.y + 66.0), String(def.name), 42, def.color)
	text_at(Vector2(x, panel.position.y + 104.0), String(def.description), 24, SOFT)
	draw_character_facts(Vector2(x, panel.position.y + 142.0), def, false)
	var perks := perks_of(def).split(", ", false)
	for i in range(perks.size()):
		var tint := GOOD if perks[i].begins_with("+") else (BAD if perks[i].begins_with("-") else MUTED)
		text_at(Vector2(x + float(i % 3) * 250.0, panel.position.y + 190.0 + float(i / 3) * 28.0), perks[i], 21, tint)
	for i in range(CharacterCatalog.all().size()): draw_face(i)
	heading(SCREEN.x * 0.5, 572, "STARTING WEAPON", 20, MUTED, 0)
	var guns := GunCatalog.all()
	for i in range(guns.size()): draw_gun_card(i, guns[i])
	heading(SCREEN.x * 0.5, 862, "DANGER", 20, MUTED, 0)
	for i in range(Balance.DANGER_LEVELS): draw_danger(i)
	draw_hint_row(SCREEN.x * 0.5, 1012, [["nav", "ARROWS", "DANGER / SURVIVOR"], ["alt", "1 - %d" % guns.size(), "WEAPON"], ["back", "ESC", "BACK"]])

func draw_face(index: int) -> void:
	var rect := face_rect(index)
	var def := CharacterCatalog.get_character(index)
	var known := game.profile.is_character_unlocked(index)
	var picked := index == game.selected_character
	var h := warmth("face_%d" % index)
	draw_focus_ring(rect, h, 18.0)
	box(rect.grow(4.0), INK, INK, 0.0, 20.0)
	box(rect, Color(def.color, 0.38).blend(Color(0, 0, 0, 0.0)) if picked else (RAISED if known else Color("160f29")), def.color if picked else (EDGE if known else Color("33264f")), 4.0 if picked else 2.0, 16.0)
	draw_portrait(rect.get_center() + Vector2(0, -h * 5.0), def, 104.0, known)
	if known: return
	Icons.hud(self, "lock", rect.end - Vector2(24, 26), 17.0)
	# What to go and do, rather than a price: characters are earned.
	if h > 0.5:
		var opener := AchievementCatalog.unlocker_for(index)
		var words := "%s:  %s" % [String(def.name), String(opener.description) if not opener.is_empty() else "locked"]
		var wide := text_width(words, 21) + 36.0
		var tip := Rect2(clampf(rect.get_center().x - wide * 0.5, 20.0, SCREEN.x - wide - 20.0), rect.position.y - 58.0, wide, 42.0)
		draw_panel(tip, RAISED, GOLD, 2.0, 12.0)
		text_centered(tip.get_center().x, tip.get_center().y + 7.0, words, 21, GOLD)

func draw_gun_card(index: int, gun: Dictionary) -> void:
	var rect := gun_rect(index)
	var h := warmth("gun_%d" % index)
	var picked := index == game.selected_gun
	var owned := game.profile.is_gun_unlocked(index)
	pop(rect, maxf(out_back(arrived(index)), 0.01))
	draw_focus_ring(rect, h)
	slab(rect, RAISED.lerp(Color(gun.color).darkened(0.62), 1.0 if picked else h * 0.6), gun.color if picked else EDGE.lerp(gun.color, h), Color(gun.color).darkened(0.7), 6.0, 18.0, 4.0 if picked else 2.0)
	var centre := rect.get_center().x
	Icons.weapon(self, String(gun.weapon), Vector2(centre, rect.position.y + 66.0 - h * 6.0), 54.0 + h * 5.0, gun.color)
	heading(centre, rect.position.y + 142.0, String(gun.name), fit_title(String(gun.name), 18, rect.size.x - 28.0), gun.color, 0)
	text_centered(centre, rect.position.y + 166.0, String(gun.description), 17, SOFT)
	if owned: text_centered(centre, rect.position.y + 197.0, "EQUIPPED" if picked else "Press %d" % (index + 1), 18, TEAL if picked else DIM)
	else:
		var words := str(int(gun.cost))
		var can_pay: bool = game.profile.coins() >= int(gun.cost)
		var wide := display_width(words, 20)
		Icons.hud(self, "coin", Vector2(centre - wide * 0.5 - 8.0, rect.position.y + 190.0), 13.0)
		title_at(Vector2(centre - wide * 0.5 + 12.0, rect.position.y + 198.0), words, 20, GOLD if can_pay else BAD)
	flat()

func draw_danger(index: int) -> void:
	var rect := danger_rect(index)
	var open := index <= game.profile.max_danger()
	var picked := index == game.danger
	var h := warmth("danger_%d" % index)
	var tint := GOLD.lerp(Color("ff3d5e"), float(index) / float(Balance.DANGER_LEVELS - 1))
	draw_focus_ring(rect, h, 16.0)
	slab(rect, tint if picked else (RAISED if open else Color("160f29")), tint if open else Color("33264f"), tint.darkened(0.6) if open else INK, 5.0)
	if open: heading(rect.get_center().x, rect.get_center().y + 11.0, str(index), 30, INK if picked else tint, 0)
	else: Icons.hud(self, "lock", rect.get_center(), 18.0)

# --- achievements ------------------------------------------------------------

func draw_awards() -> void:
	var all := AchievementCatalog.all()
	var done := 0
	for def in all:
		if game.profile.has_achievement(String(def.id)): done += 1
	heading(SCREEN.x * 0.5, 104, "ACHIEVEMENTS", 56, GOLD, 18)
	meter(Rect2(SCREEN.x * 0.5 - 260.0, 146, 520, 26), float(done) / float(all.size()), GOLD)
	text_centered(SCREEN.x * 0.5, 166, "%d / %d" % [done, all.size()], 20, WHITE)
	for i in range(all.size()):
		var rect := award_row_rect(i)
		pop(rect, maxf(out_back(arrived(i, 0.03)), 0.01))
		draw_award(rect, all[i])
	flat()
	draw_hint_row(SCREEN.x * 0.5, 1030, [["back", "ESC", "BACK"]])

func draw_award(rect: Rect2, def: Dictionary) -> void:
	var earned: bool = game.profile.has_achievement(String(def.id))
	draw_panel(rect, RAISED if earned else Color("160f29"), GOLD if earned else EDGE, 3.0 if earned else 2.0)
	var spot := rect.position + Vector2(62, rect.size.y * 0.5)
	var opens := int(def.unlocks)
	if earned: glow(spot, 50.0, Color(GOLD, 0.6))
	if opens >= 0: draw_portrait(spot, CharacterCatalog.get_character(opens), 96.0, earned)
	else: Icons.hud(self, "skull" if earned else "lock", spot, 28.0)
	title_at(rect.position + Vector2(126, 48), String(def.name), 24, WHITE if earned else MUTED)
	text_at(rect.position + Vector2(126, 80), String(def.description), 22, SOFT if earned else DIM)
	if opens >= 0:
		text_right(rect.end.x - 26.0, rect.position.y + 48.0, "UNLOCKED" if earned else "UNLOCKS", 17, TEAL if earned else DIM)
		text_right(rect.end.x - 26.0, rect.position.y + 78.0, String(CharacterCatalog.get_character(opens).name), 21, TEAL if earned else MUTED)

# --- shop --------------------------------------------------------------------

func draw_shop() -> void:
	var s := game.session
	for i in range(s.seats()):
		use_pane(i)
		if game.coop: draw_shop_half(s, s.seat(i), i)
		else: draw_shop_board(s, s.seat(i), i)
	use_pane(0)
	if game.coop: draw_rect(Rect2(SCREEN.x * 0.5 - 2.0, 80.0, 4.0, SCREEN.y - 160.0), Color(EDGE, 0.7))

func shop_hints() -> Array:
	return [["confirm", "ENTER", "BUY"], ["alt", "L", "PIN"], ["special", "R", "REROLL"], ["ready", "SPACE", "NEXT WAVE"]]

func draw_shop_board(s: GameSession, who: Survivor, at_seat: int) -> void:
	title_at(Vector2(BOARD.position.x, 96), "WAVE %d CLEARED" % s.round_number, 44, WHITE, 16)
	draw_money(BOARD.end.x, 96, rolling("mat%d" % at_seat, float(who.materials)))
	for i in range(SHOP_CARDS):
		pop(card_rect(i), maxf(out_back(arrived(i + 1, 0.07)), 0.01) * (1.0 + warmth("buy_%d" % i, at_seat) * 0.025))
		draw_offer(i, s, who, at_seat)
	flat()
	draw_shop_buttons(who, at_seat)
	draw_hint_row((reroll_rect().end.x + go_rect().position.x) * 0.5, button_top() + 32.0, shop_hints(), 17)
	draw_bonuses(Vector2(BOARD.position.x, SLOT_TOP - 52.0), s, who)
	for i in range(slot_count()): draw_slot(i, s, who, at_seat)
	title_at(Vector2(BOARD.position.x, 854), "ITEMS", 18, MUTED)
	draw_items(Rect2(BOARD.position.x, 872, BOARD.size.x, 180), who)
	draw_sheet(SHEET, who, offer_preview(who, at_seat))

func draw_shop_half(s: GameSession, who: Survivor, at_seat: int) -> void:
	var accent := TEAL if at_seat == 0 else GOLD
	title_at(Vector2(card_rect(0).position.x, 150), "P%d  WAVE %d" % [at_seat + 1, s.round_number], 30, accent, 12)
	draw_money(card_rect(1).end.x, 152, rolling("mat%d" % at_seat, float(who.materials)), 34)
	for i in range(SHOP_CARDS):
		pop(card_rect(i), maxf(out_back(arrived(i + 1, 0.07)), 0.01))
		draw_offer(i, s, who, at_seat)
	flat()
	draw_shop_buttons(who, at_seat)
	if at_seat == 0: draw_hint_row(SCREEN.x * 0.5, 50.0, shop_hints(), 18)
	draw_bonuses(Vector2(slot_rect(0).position.x, COOP_SLOT_TOP - 34.0), s, who)
	for i in range(slot_count()): draw_slot(i, s, who, at_seat)
	draw_items(Rect2(slot_rect(0).position.x, slots_bottom() + 14.0, 846.0, 44.0), who, 44.0)

func draw_shop_buttons(who: Survivor, at_seat: int) -> void:
	var cost: int = who.shop.reroll_cost()
	draw_button(reroll_rect(), "REROLL  %d" % cost, "reroll", BLUE, at_seat, who.materials < cost)
	# Both seats have to press it, so the button says which of them already has.
	draw_button(go_rect(), "WAITING..." if who.ready else "NEXT WAVE", "go", TEAL, at_seat, who.ready)

func draw_offer(index: int, s: GameSession, who: Survivor, at_seat: int) -> void:
	var rect := card_rect(index)
	var offer: Dictionary = who.shop.offers[index] if index < who.shop.offers.size() else {}
	if offer.is_empty():
		box(rect, Color(PANEL, 0.6), Color(EDGE, 0.5), 2.0, 20.0)
		heading(rect.get_center().x, rect.get_center().y + 8.0, "SOLD", 26, DIM, 0)
		return
	var can_pay: bool = who.materials >= int(offer.price)
	var h := warmth("buy_%d" % index, at_seat)
	var pinned: bool = who.shop.is_locked(index)
	var gun: bool = offer.kind == "weapon"
	var tint: Color = TIERS[int(offer.tier) - 1] if gun else offer.color
	draw_focus_ring(rect, h, 24.0)
	slab(rect, RAISED.lerp(tint.darkened(0.68), 0.45 + h * 0.4), GOLD if pinned else tint.darkened(0.1 if can_pay else 0.45), tint.darkened(0.7), 7.0, 20.0, 5.0 if pinned else 3.0)
	if game.coop: draw_offer_wide(rect, offer, gun, tint, h, s, who, can_pay)
	else: draw_offer_tall(rect, index, offer, gun, tint, h, s, who, can_pay)
	draw_lock(card_lock_rect(index), pinned, warmth("lock_%d" % index, at_seat))

func draw_offer_tall(rect: Rect2, index: int, offer: Dictionary, gun: bool, tint: Color, h: float, s: GameSession, who: Survivor, can_pay: bool) -> void:
	var centre := rect.get_center().x
	var spot := Vector2(centre, rect.position.y + 82.0)
	if h > 0.05: rays(spot, 96.0 * h, Color(tint, 0.35 * h))
	glow(spot, 66.0, Color(tint, 0.55))
	var lift := Vector2(0, sin(age * 5.0) * 5.0 * h)
	if gun: Icons.weapon(self, String(offer.id), spot + lift, 60.0 + h * 6.0, tint)
	else: Icons.item(self, String(offer.id), spot + lift, 48.0 + h * 5.0, tint)
	if not on_pad(): text_at(rect.position + Vector2(18, 34), str(index + 1), 22, MUTED)
	var name := String(offer.name)
	heading(centre, rect.position.y + 170.0, name, fit_title(name, 21, rect.size.x - 32.0), tint.lerp(WHITE, 0.35), 0)
	var inner := Rect2(rect.position + Vector2(20, 0), rect.size - Vector2(40, 0))
	if gun:
		draw_tier(Vector2(centre, rect.position.y + 190.0), int(offer.tier))
		draw_wrapped(Vector2(inner.position.x, rect.position.y + 220.0), String(offer.text), 18, SOFT, inner.size.x, true)
		draw_weapon_facts(Rect2(inner.position.x, rect.position.y + 250.0, inner.size.x, 40.0), String(offer.id), int(offer.tier), 21)
		draw_classes(Vector2(centre, rect.position.y + 302.0), WeaponCatalog.classes_of(String(offer.id)), s, who)
	else: draw_perks(Vector2(inner.position.x, rect.position.y + 208.0), String(offer.text), 22, inner.size.x, true)
	draw_price(Rect2(rect.position + Vector2(16, rect.size.y - 60.0), Vector2(rect.size.x - 32.0, 46.0)), int(offer.price), can_pay, h)

func draw_offer_wide(rect: Rect2, offer: Dictionary, gun: bool, tint: Color, h: float, s: GameSession, who: Survivor, can_pay: bool) -> void:
	var spot := rect.position + Vector2(72, 74)
	glow(spot, 54.0, Color(tint, 0.55))
	if gun: Icons.weapon(self, String(offer.id), spot, 48.0 + h * 4.0, tint)
	else: Icons.item(self, String(offer.id), spot, 40.0 + h * 4.0, tint)
	var x := rect.position.x + 140.0
	var name := String(offer.name)
	title_at(Vector2(x, rect.position.y + 76.0), name, fit_title(name, 19, rect.size.x - 156.0), tint.lerp(WHITE, 0.35))
	if gun:
		draw_tier(Vector2(x + 28.0, rect.position.y + 96.0), int(offer.tier))
		draw_classes(Vector2(x + 160.0, rect.position.y + 86.0), WeaponCatalog.classes_of(String(offer.id)), s, who)
		draw_weapon_facts(Rect2(rect.position + Vector2(16, 128), Vector2(rect.size.x - 32.0, 44.0)), String(offer.id), int(offer.tier), 22)
	else: draw_perks(Vector2(x, rect.position.y + 108.0), String(offer.text), 21, rect.size.x - 156.0)
	draw_price(Rect2(rect.position + Vector2(14, rect.size.y - 56.0), Vector2(rect.size.x - 28.0, 44.0)), int(offer.price), can_pay, h)

# A chip per weapon class, lit when that class is already paying a set bonus.
func draw_classes(centre: Vector2, classes: Array, s: GameSession, who: Survivor) -> void:
	var counts := s.class_counts(who)
	var labels: Array[String] = []
	var total := -8.0
	for id in classes:
		var held := int(counts.get(id, 0))
		labels.append("%s %d" % [WeaponCatalog.CLASSES[id].name, held] if held > 0 else String(WeaponCatalog.CLASSES[id].name))
		total += text_width(labels[-1], 14) + 26.0
	var x := centre.x - total * 0.5
	for i in range(classes.size()):
		x += chip(Vector2(x, centre.y), labels[i], WeaponCatalog.CLASSES[classes[i]].color, 14, int(counts.get(classes[i], 0)) > 0) + 8.0

func draw_bonuses(at: Vector2, s: GameSession, who: Survivor) -> void:
	var size := 18 if game.coop else 19
	var x := at.x
	if not game.coop:
		title_at(Vector2(x, at.y + 34.0), "WEAPONS  %d/%d" % [who.weapons.size(), slot_count()], 18, MUTED)
		x += 230.0
	var counts := s.class_counts(who)
	var any := false
	for id in counts:
		var steps := s.class_steps(int(counts[id]))
		if steps <= 0: continue
		any = true
		var spec: Dictionary = WeaponCatalog.CLASSES[id]
		x += chip(Vector2(x, at.y + (0.0 if game.coop else 14.0)), "%s x%d   %s" % [spec.name, int(counts[id]), scaled_bonus(spec, steps)], spec.color, size) + 10.0
	if not any: text_at(Vector2(x, at.y + (20.0 if game.coop else 34.0)), "Hold two weapons of the same class for a set bonus", size, DIM)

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
		box(rect, Color(PANEL, 0.55), Color(EDGE, 0.45), 2.0, 14.0)
		text_centered(rect.get_center().x, rect.get_center().y + 7.0, "EMPTY", 18, DIM)
		return
	var weapon: Weapon = who.weapons[index]
	var sell := warmth("sell_%d" % index, at_seat)
	var merge := warmth("combine_%d" % index, at_seat)
	var tint: Color = TIERS[weapon.tier - 1]
	draw_focus_ring(rect, maxf(sell, merge), 16.0)
	slab(rect, RAISED.lerp(tint.darkened(0.7), 0.5).lerp(Color("5a1f38"), sell * 0.8), tint, tint.darkened(0.7), 5.0)
	var tight := game.coop
	Icons.weapon(self, weapon.id, rect.position + Vector2(38, rect.size.y * 0.5), 32.0 if not tight else 26.0, tint)
	var x := rect.position.x + 76.0
	var name := weapon.display_name()
	title_at(Vector2(x, rect.position.y + 28.0), name, fit_title(name, 14, rect.size.x - 88.0), tint.lerp(WHITE, 0.4))
	# The line under the name says what the focused action would actually do.
	var note := "%d dmg" % int(round(WeaponCatalog.damage_at(weapon.id, weapon.tier)))
	var color := SOFT
	if merge > 0.5:
		note = "Tier %s" % WeaponCatalog.tier_label(weapon.tier + 1)
		color = GOLD
	elif sell > 0.5 and who.weapons.size() > 1:
		note = "Sell +%d" % weapon.sell_value()
		color = BAD
	text_at(Vector2(x, rect.position.y + (50.0 if tight else 56.0)), note, 18, color)
	if s.can_combine(index, at_seat):
		# Shown without having to go looking: a duplicate is an opportunity.
		var chip_at := slot_combine_rect(index)
		var beat := pulse(5.0)
		box(chip_at, GOLD.darkened(0.18 - beat * 0.18).lerp(WHITE, merge * 0.5), GOLD, 2.0, 9.0)
		text_centered(chip_at.get_center().x, chip_at.get_center().y + 6.0, "COMBINE", 16, INK)

func draw_lock(rect: Rect2, pinned: bool, h: float) -> void:
	box(rect, GOLD if pinned else Color(INK, 0.55).lerp(EDGE, h), GOLD if pinned else MUTED.lerp(WHITE, h), 2.0, 10.0)
	draw_padlock(Vector2(rect.position.x + 19.0, rect.get_center().y + 2.0), 16.0, pinned, INK if pinned else SOFT)
	text_at(Vector2(rect.position.x + 34.0, rect.get_center().y + 6.0), "KEPT" if pinned else "PIN", 16, INK if pinned else SOFT)

# Shut, it sits closed on the body; open, it is lifted and tilted off it.
func draw_padlock(centre: Vector2, size: float, shut: bool, tint: Color) -> void:
	var body := Rect2(centre.x - size * 0.42, centre.y - size * 0.08, size * 0.84, size * 0.56)
	draw_rect(body, tint, true)
	var shackle := Vector2(centre.x + (0.0 if shut else size * 0.22), body.position.y - (0.0 if shut else size * 0.14))
	draw_arc(shackle, size * 0.27, PI, TAU, 12, tint, 2.0, true)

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
	var t := out_back(age / 0.30)
	rays(Vector2(centre, y - 20.0), 520.0 * t if not game.coop else 380.0 * t, Color(GOLD, 0.16), 18)
	draw_set_transform(Vector2(centre, y), 0.0, Vector2(t, t) if t > 0.01 else Vector2(0.01, 0.01))
	heading(0, 0, "LEVEL %d!" % who.level, 54 if game.coop else 84, GOLD, 22)
	flat()
	var choices: Array[Dictionary] = who.upgrades
	if choices.is_empty():
		# The overlay stays up while the other player is still choosing, so this
		# side has to say why it is waiting rather than sit empty.
		text_centered(centre, y + 50.0, "Waiting for the other player", 24, SOFT)
		return
	text_centered(centre, y + 48.0, "Pick one" + ("" if game.coop else "  -  wave %d" % game.session.round_number), 26, SOFT)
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
	draw_focus_ring(rect, h, 26.0)
	slab(rect, RAISED.lerp(tint.darkened(0.62), 0.45 + h * 0.4), tint.lerp(WHITE, h * 0.4), tint.darkened(0.65), 8.0, 22.0, 4.0)
	var centre := rect.get_center().x
	var icon: String = String((choice.stats as Dictionary).keys()[0]) if not (choice.stats as Dictionary).is_empty() else "damage"
	if game.coop:
		var at := rect.position + Vector2(78, 100)
		if grand: rays(at, 84.0, Color(tint, 0.4))
		glow(at, 58.0, Color(tint, 0.6))
		Icons.stat(self, icon, at, 44.0 + h * 4.0, tint)
		text_at(rect.position + Vector2(150, 48), String(choice.rarity), 17, tint)
		title_at(rect.position + Vector2(150, 84), String(choice.title), fit_title(String(choice.title), 21, rect.size.x - 166.0), WHITE)
		draw_perks(rect.position + Vector2(150, 124), UpgradeCatalog.describe(choice), 23, rect.size.x - 166.0)
		return
	var spot := Vector2(centre, rect.position.y + 134.0)
	if grand or h > 0.05: rays(spot, 120.0 * maxf(h, 0.8 if grand else 0.0), Color(tint, 0.38))
	glow(spot, 84.0, Color(tint, 0.6))
	Icons.stat(self, icon, spot + Vector2(0, sin(age * 5.0) * 6.0 * h), 64.0 + h * 6.0, tint)
	if not on_pad(): text_at(rect.position + Vector2(20, 38), str(index + 1), 24, MUTED)
	text_right(rect.end.x - 20.0, rect.position.y + 36.0, String(choice.rarity), 17, tint)
	heading(centre, rect.position.y + 262.0, String(choice.title), fit_title(String(choice.title), 25, rect.size.x - 36.0), WHITE, 0)
	draw_perks(Vector2(rect.position.x + 20.0, rect.position.y + 306.0), UpgradeCatalog.describe(choice), 26, rect.size.x - 40.0, true)
	if h > 0.5: heading(centre, rect.end.y - 24.0, "TAKE", 20, tint, 0)

# What you are carrying, for the screens where the fight is stopped.
func draw_build(rect: Rect2, who: Survivor) -> void:
	draw_panel(rect)
	title_at(rect.position + Vector2(24, 40), "WEAPONS", 18, MUTED)
	var across := 3
	var tile := (rect.size.x - 48.0 - 24.0) / float(across)
	for i in range(who.weapons.size()):
		var weapon: Weapon = who.weapons[i]
		var tint: Color = TIERS[weapon.tier - 1]
		var slot := Rect2(rect.position + Vector2(24.0 + float(i % across) * (tile + 12.0), 58.0 + float(i / across) * 116.0), Vector2(tile, 104.0))
		box(slot, tint.darkened(0.7), tint, 2.0, 14.0)
		Icons.weapon(self, weapon.id, slot.get_center() - Vector2(0, 10), minf(40.0, tile * 0.42), tint)
		draw_tier(Vector2(slot.get_center().x, slot.end.y - 14.0), weapon.tier)
	var top := 58.0 + 116.0 * ceilf(maxf(float(who.weapons.size()), 1.0) / float(across)) + 34.0
	title_at(rect.position + Vector2(24, top), "ITEMS", 18, MUTED)
	draw_items(Rect2(rect.position + Vector2(24, top + 18.0), Vector2(rect.size.x - 48.0, rect.size.y - top - 36.0)), who, 56.0)

func draw_pause() -> void:
	var s := game.session
	var slam := out_back(age / 0.25)
	draw_set_transform(Vector2(SCREEN.x * 0.5, 320), 0.0, Vector2(slam, slam) if slam > 0.01 else Vector2(0.01, 0.01))
	heading(0, 0, "PAUSED", 84, WHITE, 22)
	flat()
	text_centered(SCREEN.x * 0.5, 372, "Wave %d   -   %d kills   -   danger %d" % [s.round_number, s.kills, s.danger], 26, SOFT)
	var rows := [["CONTINUE", "resume", TEAL], ["SETTINGS", "settings", BLUE], ["LEAVE RUN", "menu", PINK]]
	for i in range(rows.size()): draw_button(pause_row_rect(i), rows[i][0], rows[i][1], rows[i][2])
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

# Leaving mid-run throws the run away: unlike dying, an abandoned run pays no
# coins at all, so it is worth one question.
func draw_confirm_quit() -> void:
	var s := game.session
	var panel := Rect2(SCREEN.x * 0.5 - 440.0, 280, 880, 470)
	pop(panel, maxf(out_back(age / 0.25), 0.01))
	draw_panel(panel, PANEL, PINK, 4.0, 28.0)
	heading(SCREEN.x * 0.5, 368, "LEAVE THIS RUN?", 46, WHITE, 0)
	text_centered(SCREEN.x * 0.5, 420, "Wave %d   -   level %d   -   %d kills" % [s.round_number, s.level, s.kills], 25, SOFT)
	text_centered(SCREEN.x * 0.5, 460, "It ends here and pays no coins.", 25, BAD)
	var rows := [["LEAVE RUN", "quit_run", PINK], ["KEEP PLAYING", "keep_playing", TEAL]]
	for i in range(rows.size()): draw_button(confirm_row_rect(i), rows[i][0], rows[i][1], rows[i][2])
	flat()

func draw_settings(title: String) -> void:
	heading(SCREEN.x * 0.5, 128, title, 56, WHITE, 18)
	var rows := [
		{"action": "sfx", "label": "Sound", "level": game.audio.volume},
		{"action": "music", "label": "Music", "level": game.audio.music_volume},
		{"action": "window", "label": "Window mode", "value": DisplaySettings.WINDOW_MODES[game.profile.choice("window_mode")]},
		# Only a window has a size worth setting. Greyed rather than hidden, so
		# the rows do not move about.
		{"action": "resolution", "label": "Resolution", "value": DisplaySettings.resolution_label(game.profile.choice("resolution")),
			"dim": game.profile.choice("window_mode") != 0},
		{"action": "quality", "label": "Effects quality", "value": DisplaySettings.QUALITY[game.profile.choice("quality")]},
		{"action": "fps", "label": "Frame rate cap", "value": DisplaySettings.fps_label(game.profile.choice("fps_cap"))},
		{"action": "showfps", "label": "Show FPS", "on": game.profile.setting("show_fps")},
		{"action": "rift", "label": "Screen shake and warping", "on": game.rift_effects_enabled},
		{"action": "controls", "label": "Controls", "go": true},
		{"action": "back", "label": "Back", "go": true},
	]
	draw_panel(Rect2(settings_row_rect(0).position - Vector2(26, 26), Vector2(SETTINGS_ROW.x + 52.0, settings_row_rect(rows.size() - 1).end.y - SETTINGS_TOP + 52.0)), Color(PANEL, 0.94), EDGE, 3.0, 28.0)
	for i in range(rows.size()): draw_setting(i, rows[i])
	draw_hint_row(SCREEN.x * 0.5, settings_row_rect(rows.size() - 1).end.y + 76.0, [["nav", "ARROWS", "PICK / ADJUST"], ["confirm", "ENTER", "CHANGE"], ["back", "ESC", "BACK"]])

func draw_setting(index: int, row: Dictionary) -> void:
	var rect := settings_row_rect(index)
	var h := warmth(String(row.action))
	var dim := bool(row.get("dim", false))
	var mid := rect.get_center().y
	box(rect, Color(1, 1, 1, 0.04).lerp(Color("4a3780"), h), Color(EDGE, 0.0).lerp(Color("fff2bf"), h), 3.0, 14.0)
	text_at(Vector2(rect.position.x + 26.0 + h * 8.0, mid + 8.0), String(row.label), 25, DIM if dim else SOFT.lerp(WHITE, h))
	var right := rect.end.x - 26.0
	if row.has("level"):
		var level: float = row.level
		var bar := settings_bar_rect(index)
		meter(bar, level, TEAL, 0.0, 9.0)
		var grip := Vector2(bar.position.x + bar.size.x * level, bar.get_center().y)
		draw_circle(grip, 17.0 + h * 3.0, INK, true, -1.0, true)
		draw_circle(grip, 13.0 + h * 3.0, WHITE, true, -1.0, true)
		text_right(right, mid + 8.0, "OFF" if level <= 0.0 else "%d%%" % int(round(level * 100.0)), 23, BAD if level <= 0.0 else WHITE)
	elif row.has("value"):
		var tint := DIM if dim else BLUE.lerp(WHITE, h)
		text_centered(right - 140.0, mid + 8.0, String(row.value), 24, tint)
		for side in [-1.0, 1.0]:
			var tip := Vector2(right - 140.0 + side * (138.0 + h * 5.0), mid)
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-side * 13.0, -9.0), tip + Vector2(-side * 13.0, 9.0)]), tint)
	elif row.has("on"):
		var on := bool(row.on)
		var track := Rect2(right - 74.0, mid - 17.0, 74.0, 34.0)
		box(track, Color("1f8f7e") if on else Color("33264f"), TEAL if on else MUTED, 3.0, 17.0)
		draw_circle(Vector2(track.end.x - 17.0 if on else track.position.x + 17.0, mid), 11.0, WHITE, true, -1.0, true)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(right, mid), Vector2(right - 13.0, mid - 9.0), Vector2(right - 13.0, mid + 9.0)]), SOFT.lerp(WHITE, h))

# Every binding, both devices side by side. The pad column comes from asking
# pad_verb about each button, so it cannot claim a binding that does not exist.
func draw_controls() -> void:
	heading(SCREEN.x * 0.5, 112, "CONTROLS", 56, WHITE, 18)
	var rows: Array = game.CONTROL_ROWS
	var left := SCREEN.x * 0.5 - 620.0
	draw_panel(Rect2(left - 20.0, 146, 1280, 72.0 + float(rows.size()) * 52.0), Color(PANEL, 0.94), EDGE, 3.0, 28.0)
	title_at(Vector2(left + 540.0, 182), "KEYBOARD", 17, MUTED)
	title_at(Vector2(left + 880.0, 182), "%s PAD" % Gamepad.brand().to_upper(), 17, MUTED)
	for i in range(rows.size()):
		var row: Dictionary = rows[i]
		var line := Rect2(left, 196.0 + float(i) * 52.0, 1240, 48)
		if i % 2 == 0: box(line, Color(1, 1, 1, 0.045), Color(1, 1, 1, 0), 0.0, 12.0)
		var y := line.get_center().y + 8.0
		text_at(Vector2(left + 26.0, y), String(row.label), 24, WHITE)
		text_at(Vector2(left + 540.0, y), String(row.key), 23, TEAL)
		var pad: String = String(row.pad) if row.has("pad") else game.pad_button_for(String(row.verb))
		text_at(Vector2(left + 880.0, y), pad if pad != "" and pad != "—" else "-", 23, GOLD)
	draw_button(controls_back_rect(), "BACK", "back", SOFT)

# --- the end -----------------------------------------------------------------

func draw_game_over() -> void:
	var drop := out_back(age / 0.45)
	draw_set_transform(Vector2(SCREEN.x * 0.5, 40.0 + 100.0 * drop), 0.0, Vector2.ONE)
	heading(0, 0, "THE RIFT WINS", 84, Color("ff4d6d"), 24)
	flat()
	draw_run_summary()
	draw_hint_row(SCREEN.x * 0.5, 1030, [["confirm", "SPACE", "RUN IT BACK"], ["back", "ESC", "MAIN MENU"]], 24)

func draw_victory() -> void:
	rays(Vector2(SCREEN.x * 0.5, 110), 1100.0, Color(GOLD, 0.14), 20, 0.08)
	var drop := out_back(age / 0.45)
	draw_set_transform(Vector2(SCREEN.x * 0.5, 40.0 + 100.0 * drop), 0.0, Vector2.ONE)
	heading(0, 0, "THE RIFT IS SEALED", 84, TEAL.lerp(GOLD, pulse(3.0)), 24)
	flat()
	draw_run_summary()
	draw_hint_row(SCREEN.x * 0.5, 1030, [["confirm", "SPACE", "BACK TO TITLE"]], 24)

# Shared by the death and victory screens: what the run actually was, counted up
# one line at a time, beside the build that did it.
func draw_run_summary() -> void:
	var s := game.session
	var panel := Rect2(48, 200, 460, 780)
	draw_panel(panel)
	var lines := [["Wave", "%d / %d" % [s.round_number, Balance.FINAL_WAVE], WHITE], ["Danger", str(s.danger), Color("ff9d5c")],
		["Time", "%d:%02d" % [int(s.run_time) / 60, int(s.run_time) % 60], WHITE], ["Level", str(s.level), VIOLET]]
	var y := panel.position.y + 66.0
	for i in range(lines.size()):
		if arrived(i + 3, 0.10) <= 0.0: continue
		text_at(Vector2(panel.position.x + 32.0, y + float(i) * 62.0), lines[i][0], 28, SOFT)
		heading_right(panel.end.x - 32.0, y + float(i) * 62.0, lines[i][1], 32, lines[i][2], 0)
	var tally := out_cubic((age - 0.7) / 0.8)
	Icons.hud(self, "skull", Vector2(panel.position.x + 58.0, y + 290.0), 32.0)
	heading_right(panel.end.x - 32.0, y + 306.0, str(int(round(float(s.kills) * tally))), 50, WHITE, 0)
	Icons.hud(self, "coin", Vector2(panel.position.x + 58.0, y + 374.0), 30.0)
	heading_right(panel.end.x - 32.0, y + 390.0, "+%d" % int(round(float(game.last_reward) * tally)), 50, GOLD, 0)
	draw_unlocks(Rect2(panel.position.x + 24.0, y + 440.0, panel.size.x - 48.0, 250.0))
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
		box(Rect2(rect.position.x, y, rect.size.x, 52.0), Color(PINK, 0.22), PINK, 2.0, 12.0)
		text_centered(rect.get_center().x, y + 34.0, "DANGER %d UNLOCKED" % next_danger, 23, WHITE)
		y += 62.0
	for id in game.last_earned:
		if y + 58.0 > rect.end.y: return
		var def := AchievementCatalog.get_achievement(String(id))
		var line := Rect2(rect.position.x, y, rect.size.x, 56.0)
		box(line, Color(GOLD, 0.14 + pulse(4.0) * 0.12), GOLD, 2.0, 12.0)
		var opens := int(def.unlocks)
		if opens >= 0: draw_portrait(Vector2(line.position.x + 34.0, line.get_center().y), CharacterCatalog.get_character(opens), 58.0)
		else: Icons.hud(self, "skull", Vector2(line.position.x + 34.0, line.get_center().y), 18.0)
		title_at(Vector2(line.position.x + 72.0, line.get_center().y + 7.0), String(def.name), fit_title(String(def.name), 19, line.size.x - 90.0), GOLD)
		y += 66.0
