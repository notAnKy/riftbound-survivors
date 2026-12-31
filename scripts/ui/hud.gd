class_name Hud
extends UiLayout

# What is on screen during a fight. It lives in the corners and along the
# edges: the middle belongs to the fight.

# Displayed values that chase the real ones: {key: value}.
var rolled: Dictionary = {}
var ghosts: Dictionary = {}
var flares: Dictionary = {}
var was_ready: Dictionary = {}

func rolling(key: String, target: float) -> float:
	return float(rolled.get(key, target))

func tick_hud(delta: float) -> void:
	var s := game.session
	if s.survivors.is_empty(): return
	for i in range(s.seats()):
		var who := s.seat(i)
		if not is_instance_valid(who.player): continue
		chase("mat%d" % i, float(who.materials), delta * 14.0)
		chase("xp%d" % i, float(who.xp) / maxf(1.0, float(who.xp_to_next)), delta * 12.0)
		drain("hp%d" % i, clampf(who.player.hp / maxf(who.player.max_hp, 1.0), 0.0, 1.0), delta * 0.55)
		flare("dash%d" % i, who.player.dash_cooldown <= 0.0, delta)
		flare("nova%d" % i, who.nova_cooldown <= 0.0, delta)
	if s.boss_alive(): drain("boss", clampf(s.boss.hp / maxf(s.boss.max_hp, 1.0), 0.0, 1.0), delta * 0.22)
	else: ghosts.erase("boss")

func chase(key: String, target: float, pull: float) -> void:
	var now := float(rolled.get(key, target))
	now = lerpf(now, target, 1.0 - exp(-pull))
	rolled[key] = target if absf(now - target) < 0.004 else now

# Holds the old value for a beat, then lets it bleed away.
func drain(key: String, ratio: float, fall: float) -> void:
	var held: Dictionary = ghosts.get(key, {"at": ratio, "seen": ratio, "wait": 0.0})
	if ratio < float(held.seen) - 0.0005: held.wait = 0.28
	held.seen = ratio
	held.wait = maxf(0.0, float(held.wait) - get_process_delta_time())
	if ratio >= float(held.at): held.at = ratio
	elif held.wait <= 0.0: held.at = move_toward(float(held.at), ratio, fall)
	ghosts[key] = held

func ghost(key: String) -> float:
	return float((ghosts[key] as Dictionary).at) if ghosts.has(key) else 0.0

# A ring thrown off a dial on the frame it comes back.
func flare(key: String, ready: bool, delta: float) -> void:
	flares[key] = maxf(0.0, float(flares.get(key, 0.0)) - delta * 2.6)
	if ready and not bool(was_ready.get(key, true)): flares[key] = 1.0
	was_ready[key] = ready

func draw_hud() -> void:
	var s := game.session
	if s.seats() == 0: return
	draw_clock(s)
	for i in range(s.seats()): draw_vitals(s.seat(i), i)
	draw_tally(s)
	if s.boss_alive():
		draw_boss_pointer(s)
		draw_boss_bar(s.boss)
	draw_banner(s)

func draw_clock(s: GameSession) -> void:
	var x := SCREEN.x * 0.5
	var left := int(ceil(s.round_time_left))
	heading(x, 46, "WAVE %d" % s.round_number, 22, SOFT, 10)
	if s.round_phase == "cleanup":
		heading(x, 104, "FINISH THEM", 36, PINK.lerp(GOLD, pulse(9.0)))
		var rest := s.actors.get_child_count() + s.pending_spawns.size()
		inked(Vector2(x - text_width("%d LEFT" % rest, 22) * 0.5, 136), "%d LEFT" % rest, 22, WHITE)
	elif s.round_phase == "outro": heading(x, 104, "CLEARED", 36, TEAL)
	else:
		# The last five seconds beat, on the second.
		var urgent := left <= 5 and left > 0
		var kick := pow(s.round_time_left - floor(s.round_time_left), 3.0) if urgent else 0.0
		var size := 62 + int(kick * 26.0)
		heading(x, 112 + kick * 8.0, str(left), size, PINK if urgent else WHITE, 18)

func draw_vitals(who: Survivor, index: int) -> void:
	if not is_instance_valid(who.player): return
	var right_side := index == 1
	var wide := 400.0
	var x: float = SCREEN.x - 40.0 - wide if right_side else 40.0
	var hp: float = maxf(who.player.hp, 0.0)
	var top: float = maxf(who.player.max_hp, 1.0)
	var ratio := clampf(hp / top, 0.0, 1.0)
	var low := ratio < 0.3 and not who.downed
	var y := 40.0
	if game.coop:
		inked(Vector2(x, y + 2.0), "P%d" % (index + 1), 20, TEAL if index == 0 else GOLD)
		y += 14.0
	var bar := Rect2(x + 34.0, y, wide - 34.0, 34.0)
	var tint := Color("ff4d6d").lerp(Color("ffa0a8"), pulse(12.0) if low else 0.0)
	meter(bar, 0.0 if who.downed else ratio, tint, ghost("hp%d" % index), 12.0)
	var beat := 1.0 + (pulse(12.0) * 0.16 if low else 0.0)
	Icons.hud(self, "heart", Vector2(x + 24.0, y + 17.0), 32.0 * beat)
	var words := "DOWN  -  back next wave" if who.downed else "%d / %d" % [int(ceil(hp)), int(top)]
	inked(Vector2(bar.get_center().x - text_width(words, 23) * 0.5, y + 25.0), words, 23, WHITE)
	# Level, and how close the next one is.
	var slim := Rect2(x + 34.0, y + 50.0, wide - 34.0, 15.0)
	meter(slim, rolling("xp%d" % index, 0.0), Color("8b7bff"), 0.0, 7.0)
	draw_circle(Vector2(x + 24.0, y + 58.0), 22.0, INK, true, -1.0, true)
	draw_circle(Vector2(x + 24.0, y + 58.0), 18.0, Color("6b58e0"), true, -1.0, true)
	heading(x + 24.0, y + 65.0, str(who.level), 18 if who.level < 10 else 15, WHITE, 0)
	# Money jumps when it lands.
	var hop := clampf(who.pocket_flash, 0.0, 1.0)
	Icons.hud(self, "shard", Vector2(x + 24.0, y + 104.0), 22.0 + hop * 7.0)
	title_at(Vector2(x + 52.0, y + 116.0), str(int(round(rolling("mat%d" % index, float(who.materials))))), 30 + int(hop * 5.0),
		Color("8cffd1").lerp(WHITE, hop), 12)
	var dials := Vector2(SCREEN.x - 78.0, SCREEN.y - 88.0)
	if game.coop: dials = Vector2(x + wide - 40.0, y + 114.0)
	draw_abilities(who, index, dials, 26.0 if game.coop else 42.0)

func draw_abilities(who: Survivor, index: int, at: Vector2, radius: float) -> void:
	var step := Vector2(radius * 2.0 + 26.0, 0.0)
	var haste := who.stats.cooldown_multiplier()
	var dash := 1.0 - who.player.dash_cooldown / (Player.DASH_COOLDOWN * haste)
	var nova := 1.0 - who.nova_cooldown / (Balance.NOVA_COOLDOWN * haste)
	dial(at - step, radius, dash, "dash", TEAL, float(flares.get("dash%d" % index, 0.0)))
	dial(at, radius, nova, "nova", VIOLET, float(flares.get("nova%d" % index, 0.0)))
	if game.coop: return
	draw_badge(at - step + Vector2(0, radius + 20.0), "alt", "SHIFT")
	draw_badge(at + Vector2(0, radius + 20.0), "special", "E")

func draw_tally(s: GameSession) -> void:
	var right := SCREEN.x - 40.0
	var y := 40.0
	if game.coop:
		inked(Vector2(SCREEN.x * 0.5 - text_width("%d KILLS" % s.kills, 18) * 0.5, 168), "%d KILLS" % s.kills, 18, SOFT)
	else:
		var count := str(s.kills)
		title_at(Vector2(right - display_width(count, 26), y + 24.0), count, 26, WHITE, 10)
		Icons.hud(self, "skull", Vector2(right - display_width(count, 26) - 28.0, y + 14.0), 18.0)
	if game.profile.setting("show_fps"):
		var fps := int(Engine.get_frames_per_second())
		var tint := GOOD if fps >= 55 else (GOLD if fps >= 30 else BAD)
		var words := "%d FPS" % fps
		var at := Vector2(40.0, SCREEN.y - 28.0) if not game.coop else Vector2(SCREEN.x * 0.5 - text_width(words, 18) * 0.5, 192)
		inked(at, words, 18, tint, 6)

# A boss carries its bar along the bottom, the width of the fight.
func draw_boss_bar(boss: Enemy) -> void:
	var bar := Rect2(SCREEN.x * 0.5 - 480.0, SCREEN.y - 62.0, 960.0, 26.0)
	var ratio := clampf(boss.hp / maxf(boss.max_hp, 1.0), 0.0, 1.0)
	var rage := boss.hp < boss.max_hp * 0.5
	meter(bar, ratio, Color("ff3d6e").lerp(Color("ffb13d"), pulse(8.0) * 0.6 if rage else 0.0), ghost("boss"), 10.0)
	for i in range(1, 4):
		var x := bar.position.x + bar.size.x * 0.25 * float(i)
		draw_rect(Rect2(x - 1.5, bar.position.y, 3.0, bar.size.y), Color(INK, 0.55))
	Icons.hud(self, "skull", Vector2(bar.position.x - 10.0, bar.get_center().y), 30.0)
	var name := String(boss.definition.get("name", "BOSS"))
	title_at(Vector2(bar.position.x + 28.0, bar.position.y - 14.0), name, 28, WHITE, 12)
	var note := String(boss.definition.get("title", ""))
	inked(Vector2(bar.end.x - text_width(note, 20), bar.position.y - 14.0), note, 20, Color("ffb3c4"))

# Where the boss is, when it is not in view.
func draw_boss_pointer(s: GameSession) -> void:
	var at := s.on_screen(s.boss.global_position)
	var frame := Rect2(Vector2(90, 170), SCREEN - Vector2(180, 330))
	if Rect2(Vector2(-60, -60), SCREEN + Vector2(120, 120)).has_point(at): return
	var middle := SCREEN * 0.5
	var way := (at - middle).normalized()
	var reach := minf(frame.size.x * 0.5 / maxf(absf(way.x), 0.001), frame.size.y * 0.5 / maxf(absf(way.y), 0.001))
	var tip := middle + way * reach + way * pulse(7.0) * 10.0
	draw_circle(tip, 34.0, INK, true, -1.0, true)
	draw_circle(tip, 29.0, Color("ff3d6e"), true, -1.0, true)
	Icons.hud(self, "skull", tip, 20.0)
	var side := way.orthogonal()
	draw_colored_polygon(PackedVector2Array([tip + way * 58.0, tip + way * 36.0 + side * 16.0, tip + way * 36.0 - side * 16.0]), Color("ff3d6e"))

const BANNER_TIME := 2.4

# The wave, the boss, the clear: one line that slams in and gets out.
func draw_banner(s: GameSession) -> void:
	if s.banner == "" or s.banner_age >= BANNER_TIME: return
	var t := s.banner_age
	var come := out_cubic(t / 0.22)
	var go := out_cubic((t - BANNER_TIME + 0.30) / 0.30) if t > BANNER_TIME - 0.30 else 0.0
	var y := 300.0
	var tall := 66.0 * come * (1.0 - go)
	if tall < 1.0: return
	var lean := 40.0
	draw_colored_polygon(PackedVector2Array([Vector2(0, y - tall + lean), Vector2(SCREEN.x, y - tall - lean * 0.2),
		Vector2(SCREEN.x, y + tall - lean), Vector2(0, y + tall + lean * 0.2)]), Color(INK, 0.80))
	for edge in [-1.0, 1.0]:
		draw_line(Vector2(0, y + tall * edge + (lean if edge < 0.0 else lean * 0.2)),
			Vector2(SCREEN.x, y + tall * edge - (lean * 0.2 if edge < 0.0 else lean)), PINK if s.boss_alive() else VIOLET, 4.0, true)
	if go > 0.4: return
	var slam := 1.0 + (1.0 - come) * 1.6
	draw_set_transform(Vector2(SCREEN.x * 0.5 + (t - 1.2) * 14.0, y + 14.0), 0.0, Vector2(slam, slam))
	heading(0.0, 4.0 if s.banner_note != "" else 16.0, s.banner, 68, WHITE, 18)
	flat()
	if s.banner_note != "" and come >= 1.0:
		var wide := text_width(s.banner_note, 26)
		inked(Vector2(SCREEN.x * 0.5 - wide * 0.5 - (t - 1.2) * 14.0, y + 52.0), s.banner_note, 26, GOLD)
