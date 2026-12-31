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
	heading(x, 48, "WAVE %d" % s.round_number, 24, WHITE, 11)
	if s.round_phase == "cleanup":
		var rest := s.actors.get_child_count() + s.pending_spawns.size()
		heading(x, 104, "FINISH THEM", 38, Color("ffc24a").lerp(WHITE, pulse(9.0)))
		heading(x, 138, "%d LEFT" % rest, 22, WHITE, 10)
	elif s.round_phase == "outro": heading(x, 104, "ALL DEAD", 38, Color("c5ec84"))
	else:
		# The last five seconds beat, on the second.
		var urgent := left <= 5 and left > 0
		var kick := pow(s.round_time_left - floor(s.round_time_left), 3.0) if urgent else 0.0
		heading(x, 110 + kick * 8.0, str(left), 58 + int(kick * 26.0), Color("ff8a6b") if urgent else WHITE, 18)

func draw_vitals(who: Survivor, index: int) -> void:
	if not is_instance_valid(who.player): return
	var right_side := index == 1
	var wide := 380.0
	var x: float = SCREEN.x - 36.0 - wide if right_side else 36.0
	var hp: float = maxf(who.player.hp, 0.0)
	var top: float = maxf(who.player.max_hp, 1.0)
	var ratio := clampf(hp / top, 0.0, 1.0)
	var low := ratio < 0.3 and not who.downed
	var y := 38.0
	if game.coop:
		heading(x + 96.0, y + 4.0, "P%d" % (index + 1), 20, TEAL.lerp(WHITE, 0.4) if index == 0 else GOLD, 9)
		y += 16.0
	var bar := Rect2(x + 38.0, y, wide - 38.0, 32.0)
	meter(bar, 0.0 if who.downed else ratio, Paint.RED.lerp(Color("ff9d8f"), pulse(12.0) if low else 0.0), ghost("hp%d" % index))
	var beat := 1.0 + (pulse(12.0) * 0.16 if low else 0.0)
	Icons.hud(self, "heart", Vector2(x + 26.0, y + 17.0), 37.0 * beat)
	var words := "BACK NEXT WAVE" if who.downed else "%d/%d" % [int(ceil(hp)), int(top)]
	inked(Vector2(bar.get_center().x - text_width(words, 22) * 0.5, y + 24.0), words, 22, WHITE, 8)
	# Level, and how close the next one is.
	meter(Rect2(x + 38.0, y + 49.0, (wide - 38.0) * 0.72, 13.0), rolling("xp%d" % index, 0.0), Paint.GREEN)
	Icons.hud(self, "star", Vector2(x + 26.0, y + 57.0), 27.0)
	heading(x + 26.0, y + 65.0, str(who.level), 17 if who.level < 10 else 14, INK, 0)
	# Money jumps when it lands.
	var hop := clampf(who.pocket_flash, 0.0, 1.0)
	Icons.hud(self, "coin", Vector2(x + 26.0, y + 104.0 - hop * 5.0), 25.0 + hop * 5.0)
	title_at(Vector2(x + 58.0, y + 115.0), str(int(round(rolling("mat%d" % index, float(who.materials))))), 30 + int(hop * 5.0), Color("ffe27a").lerp(WHITE, hop), 13)
	var dials := Vector2(SCREEN.x - 82.0, SCREEN.y - 96.0)
	if game.coop: dials = Vector2(x + wide - 40.0, y + 114.0)
	draw_abilities(who, index, dials, 26.0 if game.coop else 40.0)

func draw_abilities(who: Survivor, index: int, at: Vector2, radius: float) -> void:
	var step := Vector2(radius * 2.0 + 30.0, 0.0)
	var haste := who.stats.cooldown_multiplier()
	var dash := 1.0 - who.player.dash_cooldown / (Player.DASH_COOLDOWN * haste)
	var nova := 1.0 - who.nova_cooldown / (Balance.NOVA_COOLDOWN * haste)
	dial(at - step, radius, dash, "dash", Color("5f9db3"), float(flares.get("dash%d" % index, 0.0)))
	dial(at, radius, nova, "nova", Color("d68a32"), float(flares.get("nova%d" % index, 0.0)))
	if game.coop: return
	draw_badge(at - step + Vector2(0, radius + 24.0), "alt", "SHIFT")
	draw_badge(at + Vector2(0, radius + 24.0), "special", "E")

func draw_tally(s: GameSession) -> void:
	var right := SCREEN.x - 40.0
	var y := 40.0
	if game.coop: heading(SCREEN.x * 0.5, 172, "%d KILLS" % s.kills, 18, WHITE, 9)
	else:
		var count := str(s.kills)
		title_at(Vector2(right - display_width(count, 28), y + 24.0), count, 28, WHITE, 12)
		Icons.hud(self, "skull", Vector2(right - display_width(count, 28) - 32.0, y + 13.0), 24.0)
	if game.profile.setting("show_fps"):
		var fps := int(Engine.get_frames_per_second())
		var words := "%d FPS" % fps
		inked(Vector2(40.0, SCREEN.y - 28.0) if not game.coop else Vector2(SCREEN.x * 0.5 - text_width(words, 18) * 0.5, 198), words, 18,
			Color("c5ec84") if fps >= 55 else (GOLD if fps >= 30 else Color("ff8a6b")), 7)

# A boss carries its bar along the bottom, with its name on a ribbon.
func draw_boss_bar(boss: Enemy) -> void:
	var bar := Rect2(SCREEN.x * 0.5 - 440.0, SCREEN.y - 58.0, 880.0, 26.0)
	var ratio := clampf(boss.hp / maxf(boss.max_hp, 1.0), 0.0, 1.0)
	meter(bar, ratio, Paint.RED.lerp(Paint.ORANGE, pulse(5.0 + 4.0 * float(boss.phase)) if boss.phase > 0 else 0.0), ghost("boss"))
	# A notch where each rage starts, so it can be seen coming.
	for at in Balance.BOSS_RAGE_AT: draw_line(bar.position + Vector2(bar.size.x * float(at), 0), bar.position + Vector2(bar.size.x * float(at) + 2.0, bar.size.y), INK, 6.0)
	Icons.hud(self, "skull", Vector2(bar.position.x - 10.0, bar.get_center().y), 34.0)
	var name := String(boss.definition.get("name", "BOSS"))
	var wide := display_width(name, 27) + 70.0
	var tag := Rect2(SCREEN.x * 0.5 - wide * 0.5, bar.position.y - 62.0, wide, 46.0)
	Cut.ribbon(self, tag, Paint.RED)
	heading(SCREEN.x * 0.5, tag.position.y + 33.0, name, 27, WHITE, 9)

# Where the boss is, when it is not in view.
func draw_boss_pointer(s: GameSession) -> void:
	var at := s.on_screen(s.boss.global_position)
	var frame := Rect2(Vector2(90, 170), SCREEN - Vector2(180, 330))
	if Rect2(Vector2(-60, -60), SCREEN + Vector2(120, 120)).has_point(at): return
	var middle := SCREEN * 0.5
	var way := (at - middle).normalized()
	var reach := minf(frame.size.x * 0.5 / maxf(absf(way.x), 0.001), frame.size.y * 0.5 / maxf(absf(way.y), 0.001))
	var tip := middle + way * reach + way * pulse(7.0) * 10.0
	var side := way.orthogonal()
	Cut.lay(self, PackedVector2Array([tip + way * 66.0, tip + way * 22.0 + side * 28.0, tip - way * 30.0 + side * 24.0, tip - way * 30.0 - side * 24.0, tip + way * 22.0 - side * 28.0]), Paint.RED, 5.0)
	Icons.hud(self, "skull", tip, 26.0)

const BANNER_TIME := 2.4

# The wave, the boss, the clear: big letters dropped on the screen one at a
# time, and a ribbon under them if there is anything to add.
func draw_banner(s: GameSession) -> void:
	if s.banner == "" or s.banner_age >= BANNER_TIME: return
	var t := s.banner_age
	var go := out_cubic((t - BANNER_TIME + 0.25) / 0.25) if t > BANNER_TIME - 0.25 else 0.0
	var size := 84
	var x := SCREEN.x * 0.5 - display_width(s.banner, size) * 0.5
	for i in range(s.banner.length()):
		var come := out_back((t - float(i) * 0.028) / 0.26)
		if t > float(i) * 0.028:
			var scale_by := maxf(0.01, (2.0 - come) * (1.0 - go))
			var wide := display_width(s.banner[i], size)
			draw_set_transform(Vector2(x + wide * 0.5, 292.0 - (1.0 - come) * 60.0 + (6.0 if i % 2 == 0 else -5.0)), (0.035 if i % 2 == 0 else -0.04), Vector2(scale_by, scale_by))
			title_at(Vector2(-wide * 0.5, 30.0), s.banner[i], size, WHITE, 24)
		x += display_width(s.banner[i], size)
	flat()
	if s.banner_note == "" or t < 0.35 or go > 0.0: return
	var open := out_back((t - 0.35) / 0.25)
	var wide := (text_width(s.banner_note, 27) + 60.0) * open
	var tag := Rect2(SCREEN.x * 0.5 - wide * 0.5, 352, wide, 48)
	Cut.ribbon(self, tag, Paint.RED if s.boss_alive() else Paint.GREEN.darkened(0.08))
	if open > 0.85: inked(Vector2(SCREEN.x * 0.5 - text_width(s.banner_note, 27) * 0.5, 385), s.banner_note, 27, WHITE, 8)
