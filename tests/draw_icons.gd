extends SceneTree

# Weapons, items, interface marks and the shapes effects are made of.
#
#   godot --headless --path . --script res://tests/draw_icons.gd
#
# Weapons POINT +X. The rack turns each one to weapon.aim, so an icon drawn any
# other way fires backwards. Items never rotate.

const Pen := preload("res://tests/art/pen.gd")
const INK := Pen.INK
# Icons are seen smaller than slimes, so they are inked heavier: at the size
# each is used, both outlines come out the same width on screen.
const W := 16.0

const STEEL := ["#dfe3ee", "#a9afc4"]
const DARK := ["#6b6879", "#4b4857"]
const WOOD := ["#c98a4e", "#9b6233"]
const RED := ["#e8604f", "#bb4038"]
const GOLD := ["#f9cb4d", "#d59a2a"]
const BLUE := ["#77b8e8", "#4b8cc0"]
const GREEN := ["#94c95a", "#6b9b3c"]
const PURPLE := ["#ab82d8", "#8059b0"]
const CREAM := ["#fff3d6", "#e0c795"]
const PINK := ["#f7a8bd", "#d67a95"]
const ORANGE := ["#f59b43", "#cc7128"]
const BROWN := ["#a5714a", "#7a4e30"]

static func s(d: String, c: Array, inside: String = "", w: float = W, shift: Vector2 = Vector2(-8, -11)) -> String:
	return Pen.solid(d, c[0], c[1], inside, w, shift)

static func box(x: float, y: float, w: float, h: float, r: float = 8.0) -> String:
	return "M%.1f,%.1f h%.1f q%.1f,0 %.1f,%.1f v%.1f q0,%.1f %.1f,%.1f h%.1f q%.1f,0 %.1f,%.1f v%.1f q0,%.1f %.1f,%.1f Z" % [
		x + r, y, w - r * 2, r, r, r, h - r * 2, r, -r, r, -(w - r * 2), -r, -r, -r, -(h - r * 2), -r, r, -r]

static func round_at(x: float, y: float, r: float) -> String:
	return "M%.1f,%.1f a%.1f,%.1f 0 1,0 %.1f,0 a%.1f,%.1f 0 1,0 %.1f,0 Z" % [x - r, y, r, r, r * 2, r, r, -r * 2]

static func glint(x: float, y: float, w: float = 13.0, h: float = 7.0, turn: float = -40.0) -> String:
	return Pen.dot(x, y, w, h, "#ffffff", 0.0, turn)

static func icon(content: String, turn: float = 0.0, scale: float = 1.0) -> String:
	return Pen.doc(Pen.group(content, Vector2.ZERO, turn, scale))

# --- weapons -----------------------------------------------------------------

static func weapons() -> Dictionary:
	var out := {}
	out["pistol"] = icon(s("M-62,-4 L-84,74 C-70,88 -46,88 -36,76 L-16,16 Z", WOOD)
		+ Pen.line("M-30,20 C-22,46 6,44 12,18", 12.0) + s(box(-88, -44, 176, 60, 12), STEEL, Pen.line("M-70,-44 V20 M-56,-44 V20", 7.0))
		+ s(box(78, -36, 26, 40, 6), RED), 0.0, 1.0)
	out["wand"] = icon(s(box(-112, -13, 140, 26, 10), BROWN) + s(box(-112, -15, 34, 30, 8), GOLD)
		+ s(Pen.star(60, 0, 62, 28, 5, PI * 0.5), GOLD, glint(48, -16)))
	out["shotgun"] = icon(s("M-50,-26 L-118,6 C-126,30 -116,48 -98,48 L-40,20 Z", WOOD) + s(box(-58, -30, 178, 26, 6), DARK) + s(box(-58, -8, 178, 26, 6), DARK)
		+ s(box(4, -2, 62, 36, 10), WOOD, Pen.line("M22,2 V30 M38,2 V30 M52,2 V30", 5.0)) + s(box(-66, -34, 40, 56, 8), STEEL))
	out["smg"] = icon(s("M-58,8 L-74,66 C-62,78 -46,76 -38,66 L-24,12 Z", WOOD) + s(round_at(26, 46, 36), DARK, Pen.dot(26, 46, 10, 10, "#a9afc4", 7.0))
		+ s(box(-78, -34, 124, 54, 10), DARK, Pen.line("M-50,-14 H16", 8.0, "#8d8a9b")) + s(box(40, -24, 78, 30, 6), STEEL, Pen.line("M62,-24 V8 M80,-24 V8 M98,-24 V8", 6.0)) + s("M-70,-20 L-116,-10 V34 H-98 L-92,12 L-70,8 Z", WOOD))
	out["rifle"] = icon(s("M-40,-14 L-116,2 C-124,26 -118,44 -102,46 L-66,24 L-30,18 Z", GREEN) + s(box(-46, -20, 92, 38, 8), GREEN) + s(box(40, -12, 84, 20, 5), STEEL)
		+ s(box(-34, -58, 84, 28, 10), DARK, Pen.dot(46, -44, 9, 11, "#77b8e8")) + Pen.line("M-14,-28 V-20 M28,-28 V-20", 12.0) + s("M-6,18 H24 L18,52 H-2 Z", DARK))
	out["lance"] = icon(Pen.tube("M40,-92 C74,-50 74,50 40,92", "#c98a4e", 13.0, 14.0) + Pen.line("M36,-90 L-54,0 L36,90", 6.0) + s(box(-112, -18, 168, 36, 8), WOOD, Pen.line("M-90,2 H40", 5.0, "#9b6233"))
		+ s("M-60,-10 H70 V-28 L122,0 L70,28 V10 H-60 Z", STEEL))
	out["scatter"] = icon(s("M-60,10 L-80,70 C-68,84 -48,82 -40,70 L-22,14 Z", WOOD) + s("M-86,-36 H30 L64,-52 V44 L30,28 H-86 C-98,10 -98,-20 -86,-36 Z", ORANGE, Pen.line("M-50,-40 V32", 7.0))
		+ s(box(58, -58, 24, 108, 8), DARK) + Pen.line("M96,-30 L118,-30 M96,-4 L122,-4 M96,22 L118,22", 13.0) + Pen.line("M96,-30 L118,-30 M96,-4 L122,-4 M96,22 L118,22", 4.0, "#dfe3ee"))
	out["blade"] = icon(s("M-40,-22 H70 L120,0 L70,22 H-40 Z", STEEL, Pen.line("M-30,0 H72", 6.0, "#a9afc4"), W, Vector2(0, -12)) + s(box(-58, -52, 26, 104, 10), GOLD) + s(box(-108, -14, 54, 28, 8), RED, Pen.line("M-92,-14 V14 M-76,-14 V14", 6.0)) + s(round_at(-110, 0, 15), GOLD))
	out["hammer"] = icon(s(box(-116, -13, 150, 26, 8), WOOD, Pen.line("M-100,2 H20", 5.0, "#9b6233")) + s(box(20, -74, 84, 148, 14), STEEL, Pen.line("M20,-44 H110 M20,44 H110", 8.0)))
	out["seeker"] = icon(s("M-70,-10 C-72,-54 -34,-76 6,-74 C50,-74 78,-46 76,-4 C78,42 44,72 2,72 C-42,72 -70,44 -70,-10 Z", GOLD, Pen.line("M-80,-34 C-30,-24 40,-24 84,-38 M-80,4 C-30,16 40,16 84,2 M-70,40 C-30,52 40,52 76,38", 8.0, "#b87a1e"))
		+ Pen.dot(48, 2, 18, 20, INK) + s("M88,-46 C76,-62 98,-74 104,-54 C116,-70 128,-54 112,-42 Z", ["#ffffff", "#dfe3ee"], "", 8.0) + s("M80,-44 C84,-26 116,-22 122,-40 C116,-54 88,-56 80,-44 Z", GOLD, Pen.line("M96,-54 V-24 M108,-54 V-24", 6.0), 9.0))
	out["orb"] = icon(s(Pen.star(0, 0, 112, 66, 9, 0.2), STEEL, "", W, Vector2(-5, -8)) + s(round_at(0, 0, 62), DARK, glint(-24, -26, 16, 9)))
	out["tesla"] = icon(s("M-86,-44 C-90,-60 -78,-62 -66,-62 H58 C76,-62 84,-54 82,-42 V42 C84,54 76,62 58,62 H-66 C-78,62 -90,60 -86,44 Z", ["#cdeefa", "#96cbe4"], glint(-56, -40, 18, 7, 0.0)) + s("M-30,-14 L22,-46 L10,-10 L52,-14 L-6,46 L6,8 Z", GOLD, "", 11.0, Vector2(-4, -5)) + s(box(78, -46, 34, 92, 10), WOOD))
	out["launcher"] = icon(s("M-30,24 L-40,74 C-28,84 -12,82 -4,72 L10,24 Z", WOOD) + s(box(-116, -36, 180, 72, 14), BLUE, Pen.line("M-84,-40 V40", 8.0) + Pen.flat("M-60,-36 h22 l-20,72 h-22 z M-6,-36 h22 l-20,72 h-22 z", "#fff3d6"))
		+ s("M60,-26 L118,0 L60,26 Z", RED) + s(box(48, -44, 20, 88, 6), CREAM))
	out["flamer"] = icon(s("M-112,-34 C-112,-48 -104,-52 -90,-52 H4 C20,-52 26,-42 26,-28 V28 C26,42 20,52 4,52 H-90 C-104,52 -112,48 -112,34 Z", RED, Pen.flat("M-80,-30 h72 v60 h-72 z", "#fff3d6") + Pen.flat("M-58,16 C-68,-6 -50,-10 -46,-26 C-30,-14 -20,0 -30,16 Z", "#f59b43"))
		+ s("M26,-26 L64,-16 V16 L26,26 Z", CREAM) + s("M64,-14 H98 L118,0 L98,14 H64 Z", GREEN))
	out["disc"] = icon(s("M-92,-66 C-100,-98 -64,-112 -44,-92 L92,-22 C112,-10 112,10 92,22 L-44,92 C-64,112 -100,98 -92,66 L-8,0 Z", ORANGE, Pen.line("M-84,-44 L-46,-108 M-84,44 L-46,108 M52,-60 V60", 10.0, "#fff3d6")))
	return out

# --- items -------------------------------------------------------------------

static func items() -> Dictionary:
	var out := {}
	out["scrap_plate"] = icon(s("M-92,30 C-88,-44 -40,-66 0,-66 C40,-66 88,-44 92,30 Z", STEEL, glint(-46, -16, 20, 9)) + s(box(-108, 22, 216, 32, 14), STEEL) + s(box(-24, -98, 48, 34, 12), DARK))
	out["focus_lens"] = icon(s(box(-60, -16, 120, 32, 6), STEEL) + s(box(-108, -56, 46, 112, 14), DARK, glint(-92, -36, 7, 13, 0.0)) + s(box(62, -56, 46, 112, 14), DARK), -28.0)
	out["coil_spring"] = icon(s("M-92,-34 C-70,-26 -50,-34 -40,-56 L6,-54 C16,-22 50,-6 86,2 C108,10 112,30 106,48 H-96 C-104,20 -100,-10 -92,-34 Z", RED, Pen.line("M-100,16 C-50,4 0,30 60,14", 9.0, "#ffffff")) + s("M-102,44 H112 C114,62 106,72 92,72 H-84 C-98,72 -104,60 -102,44 Z", ["#ffffff", "#cfd3e6"]) + Pen.line("M-10,-40 L-26,-26 M12,-26 L-4,-12", 8.0))
	out["hair_trigger"] = icon(Pen.line("M-36,-74 q-12,-14 0,-28 M4,-74 q-12,-14 0,-28 M42,-74 q-12,-14 0,-28", 9.0) + Pen.tube("M60,-26 C108,-34 108,36 56,30", "#fff3d6", 12.0, 13.0)
		+ s("M-82,-50 H70 C74,10 58,66 28,78 H-40 C-72,66 -86,10 -82,-50 Z", CREAM, Pen.flat("M-90,-60 H80 V-28 H-90 Z", "#7a4e30") + Pen.flat("M-20,14 c-14,-18 -36,2 -20,20 l20,18 l20,-18 c16,-18 -6,-38 -20,-20 z", "#e8604f")))
	out["ration_pack"] = icon(s("M0,-46 C-30,-72 -92,-58 -92,4 C-92,58 -52,98 -24,92 C-10,88 10,88 24,92 C54,98 94,58 92,2 C90,-60 32,-72 0,-46 Z", RED, glint(-54, -18, 11, 20, 20.0)) + Pen.line("M0,-44 C-2,-64 4,-80 14,-94", 14.0) + s("M10,-66 C20,-100 58,-104 78,-94 C70,-66 40,-52 10,-66 Z", GREEN, "", 11.0))
	out["magnet_core"] = icon(s("M-84,-84 H-34 V8 C-34,54 34,54 34,8 V-84 H84 V8 C84,118 -84,118 -84,8 Z", RED, Pen.p("M-100,-100 H100 V-42 H-100 Z", "#dfe3ee", 11.0)), 24.0, 0.95)
	out["honed_edge"] = icon(s(round_at(-8, 10, 92), RED, Pen.dot(-8, 10, 62, 62, "#fff3d6") + Pen.dot(-8, 10, 33, 33, "#e8604f")) + Pen.line("M-4,6 L58,-56", 13.0) + s("M46,-50 L54,-92 L82,-112 L84,-84 L112,-80 L92,-54 Z", GOLD, "", 11.0))
	out["long_barrel"] = icon(s("M-110,-22 H-44 V22 H-110 Z", BROWN) + s("M-48,-32 H26 V32 H-48 Z", GOLD) + s("M20,-44 H96 C106,-20 106,20 96,44 H20 Z", BROWN) + Pen.dot(98, 0, 11, 34, "#77b8e8", 11.0), -30.0)
	out["ghost_step"] = icon(s("M-84,92 C-70,20 -40,-60 74,-104 C98,-40 70,24 -8,44 C-36,52 -56,66 -66,96 Z", ["#ffffff", "#c9d3ea"], Pen.line("M-70,90 C-48,28 -4,-26 56,-78", 7.0, "#8d93ad") + Pen.line("M-20,8 L-34,-12 M4,-18 L-8,-40 M-10,14 L26,16 M22,-20 L58,-18", 6.0, "#8d93ad")))
	out["leech_rune"] = icon(s("M-94,-40 C-60,-68 60,-68 94,-40 C98,-6 84,12 62,14 H-62 C-84,12 -98,-6 -94,-40 Z", RED) + s("M-60,-14 H-24 C-24,30 -34,60 -44,78 C-54,58 -62,30 -60,-14 Z", ["#ffffff", "#d5d8e8"], "", 12.0) + s("M60,-14 H24 C24,30 34,60 44,78 C54,58 62,30 60,-14 Z", ["#ffffff", "#d5d8e8"], "", 12.0) + s(box(-20, -14, 40, 34, 6), ["#ffffff", "#d5d8e8"], Pen.line("M0,-16 V20", 7.0), 12.0))
	out["salvage_rig"] = icon(s(box(-62, 48, 30, 40, 6), PINK) + s(box(26, 48, 30, 40, 6), PINK) + Pen.line("M-88,0 q-22,-2 -20,-22", 10.0) + s("M-90,14 C-90,-36 -44,-60 4,-58 C24,-58 40,-54 52,-46 L82,-62 L78,-28 C88,-18 92,-8 94,2 H110 V38 H88 C70,64 38,70 2,70 C-52,70 -90,54 -90,14 Z", PINK, Pen.line("M-26,-42 C-6,-48 12,-46 24,-42", 10.0) + Pen.dot(58, -2, 7, 9, INK)) + s(round_at(0, -86, 24), GOLD, "", 11.0))
	out["repair_field"] = icon(s(box(-108, -38, 216, 76, 34), ["#f3c9a2", "#d39f72"], Pen.flat("M-38,-60 H38 V60 H-38 Z", "#fff3d6") + Pen.line("M-40,-46 V46 M40,-46 V46", 7.0)) + Pen.dot(-14, -12, 5, 5, INK) + Pen.dot(14, -12, 5, 5, INK) + Pen.dot(-14, 12, 5, 5, INK) + Pen.dot(14, 12, 5, 5, INK), -35.0)
	out["vital_spring"] = icon(s("M-74,-50 C-96,-26 -96,62 -70,84 C-40,94 40,94 70,84 C96,62 96,-26 74,-50 Z", GOLD, glint(-60, 10, 8, 24, 0.0) + Pen.flat("M-100,-60 H100 V-20 C80,-20 80,8 62,8 C46,8 50,-18 30,-18 C8,-18 14,26 -8,26 C-28,26 -22,-16 -44,-16 C-62,-16 -60,0 -78,-8 L-100,-20 Z", "#f7a92c")) + s(box(-80, -82, 160, 34, 10), WOOD))
	out["impact_core"] = icon(s(box(-108, -30, 48, 64, 8), CREAM) + s("M-66,-38 C-50,-84 20,-88 62,-74 C104,-58 110,-6 92,28 C76,58 34,62 -10,58 C-42,56 -62,50 -66,38 Z", RED, glint(14, -56, 24, 9, 8.0)) + s("M-44,-20 C-24,-48 14,-34 34,-20 C46,-6 34,14 12,12 C-12,8 -28,12 -42,16 Z", RED, "", 12.0))
	out["cryo_round"] = icon(s("M-86,-40 L-4,-86 L86,-46 V46 L4,92 L-86,50 Z", ["#c9ecfb", "#93cbe8"], Pen.flat("M-86,-40 L-4,-86 L86,-46 L4,-2 Z", "#eefaff") + Pen.line("M-86,-40 L4,-2 L86,-46 M4,-2 V92", 9.0) + Pen.line("M-60,2 V34 M-42,30 V44", 8.0, "#ffffff")))
	var leaf := "M0,-4 C-30,-22 -44,-62 -22,-80 C-10,-88 0,-78 0,-70 C0,-78 10,-88 22,-80 C44,-62 30,-22 0,-4 Z"
	out["lucky_coin"] = icon(Pen.line("M4,8 C10,50 24,76 48,98", 26.0) + Pen.line("M4,8 C10,50 24,76 48,98", 6.0, "#6b9b3c") + Pen.group(s(leaf, GREEN), Vector2(0, 4), 0) + Pen.group(s(leaf, GREEN), Vector2(4, 0), 90) + Pen.group(s(leaf, GREEN), Vector2(0, 0), 180) + Pen.group(s(leaf, GREEN), Vector2(-4, 0), 270), 12.0, 1.05)
	out["war_drum"] = icon(Pen.tube("M-96,-104 L-30,-52", "#c98a4e", 10.0, 11.0) + Pen.tube("M96,-104 L30,-52", "#c98a4e", 10.0, 11.0) + s("M-86,-30 L-74,74 C-40,98 40,98 74,74 L86,-30 Z", RED, Pen.line("M-84,-10 L-50,84 L-16,0 L18,88 L50,0 L78,70", 9.0, "#f9cb4d")) + Pen.dot(0, -32, 88, 28, "#fff3d6", W))
	out["bulwark"] = icon(s("M60,40 C96,30 116,40 112,62 C106,78 78,78 60,70 Z", GREEN) + s(box(-74, 48, 42, 38, 12), GREEN) + s(box(16, 48, 42, 38, 12), GREEN) + s("M-98,58 C-104,-16 -56,-70 -4,-70 C50,-70 90,-20 86,58 C40,72 -50,72 -98,58 Z", BROWN, Pen.line("M-40,-62 L-24,-16 L-58,24 M22,-64 L16,-16 L48,22 M-24,-16 H16 M-58,24 L-46,66 M48,22 L42,66 M-96,20 H-58 M48,22 H92", 8.0)) + Pen.dot(94, 52, 5, 6, INK))
	out["overclock"] = icon(s("M-52,-80 L-42,-98 H42 L52,-80 V78 L42,96 H-42 L-52,78 Z", BLUE, Pen.flat("M-70,-84 H70 V-66 H-70 Z M-70,66 H70 V82 H-70 Z", "#dfe3ee") + Pen.line("M-54,-64 H54 M-54,64 H54", 7.0)) + s("M14,-50 L-30,8 H-4 L-14,50 L32,-10 H6 Z", GOLD, "", 11.0, Vector2(-3, -4)), 10.0, 1.05)
	out["spike_shell"] = icon(s("M-26,60 V26 C-84,30 -92,-10 -86,-46 C-80,-62 -58,-60 -54,-46 C-54,-20 -48,-8 -26,-8 V-66 C-26,-104 30,-104 30,-66 V10 C52,10 58,-4 58,-24 C62,-40 84,-40 88,-24 C90,18 78,46 30,44 V60 Z", GREEN, Pen.line("M-8,-70 V-54 M10,-40 V-24 M-8,-6 V10 M12,26 V38 M-70,-34 V-20 M72,-14 V0", 7.0, "#fff3d6")) + s("M-60,54 H64 L52,102 H-48 Z", ORANGE))
	out["jet_boots"] = icon(s("M-56,70 L-70,112 L-34,96 L-16,118 L4,94 L30,108 L26,70 Z", GOLD, Pen.flat("M-40,70 L-32,90 L-14,86 L-4,70 Z", "#f0604d"), 12.0) + s("M-62,-92 H8 V-22 C40,-14 80,-10 92,16 C98,36 94,52 88,62 H-62 Z", BLUE, Pen.flat("M-80,34 H110 V80 H-80 Z", "#4b4857")) + s(box(-76, -100, 96, 34, 10), CREAM) + Pen.line("M-10,-50 H14 M-10,-28 H18", 8.0))
	out["ember_heart"] = icon(s("M-50,-60 C-4,-72 34,-44 48,-8 C64,34 88,62 112,76 C60,100 -4,86 -40,40 C-66,4 -72,-34 -50,-60 Z", RED, glint(-34, -18, 9, 24, -20.0)) + s("M-74,-48 C-68,-70 -44,-80 -20,-70 C-22,-50 -44,-38 -54,-44 C-60,-36 -70,-40 -74,-48 Z", GREEN, "", 12.0) + Pen.line("M-52,-70 C-58,-88 -74,-98 -88,-98", 15.0))
	out["rift_battery"] = icon(s(round_at(-50, -68, 28), GOLD) + s(round_at(50, -68, 28), GOLD) + Pen.line("M-52,72 L-68,98 M52,72 L68,98", 18.0) + s(round_at(0, 10, 84), RED, Pen.dot(0, 10, 60, 60, "#fff3d6", 8.0)) + Pen.line("M0,-30 V12 L26,28", 11.0))
	out["glass_heart"] = icon(s("M0,-46 C-26,-92 -104,-78 -104,-14 C-104,38 -44,74 0,104 C44,74 104,38 104,-14 C104,-78 26,-92 0,-46 Z", ["#fbd3e0", "#ec9db7"], glint(-62, -26, 12, 20, 30.0) + Pen.line("M8,-40 L-16,-6 L16,16 L-6,50 L8,96", 9.0)))
	out["twin_chamber"] = icon(Pen.line("M-44,24 C-34,-30 0,-70 44,-94 C46,-40 46,-10 44,30", 15.0) + Pen.line("M-44,24 C-34,-30 0,-70 44,-94 C46,-40 46,-10 44,30", 4.0, "#94c95a") + s("M44,-90 C64,-112 98,-106 112,-88 C96,-66 64,-66 44,-90 Z", GREEN, "", 12.0) + s(round_at(-48, 52, 42), RED, glint(-62, 36, 10, 7)) + s(round_at(52, 58, 42), RED, glint(38, 42, 10, 7)))
	out["arsenal_link"] = icon(Pen.tube("M-36,-34 V-62 C-36,-78 36,-78 36,-62 V-34", "#6b6879", 9.0, 12.0) + s(box(-104, -36, 208, 116, 14), RED, Pen.flat("M-110,6 H110 V18 H-110 Z", INK)) + s(box(-20, -8, 40, 44, 8), GOLD, "", 12.0))
	out["lone_wolf"] = icon(s("M-50,-100 H24 V0 C24,20 50,30 78,38 C108,50 100,92 66,92 C20,92 -30,80 -48,40 Z", GREEN, Pen.flat("M-70,-74 H50 V-54 H-70 Z M-70,-36 H50 V-16 H-70 Z", "#fff3d6") + Pen.flat("M72,20 L112,34 V110 H62 C80,86 84,56 72,20 Z", "#e8604f") + Pen.flat("M-60,24 C-30,30 -22,60 -34,96 H-80 Z", "#e8604f")) + s(box(-60, -108, 94, 30, 10), RED))
	out["hoarder"] = icon(Pen.tube("M-30,-78 C-30,-108 30,-108 30,-78", "#7a4e30", 9.0, 11.0) + s("M-78,-30 C-78,-74 -44,-86 0,-86 C44,-86 78,-74 78,-30 V74 C78,90 68,96 52,96 H-52 C-68,96 -78,90 -78,74 Z", GREEN) + s(box(-96, 14, 34, 64, 12), GREEN) + s(box(62, 14, 34, 64, 12), GREEN) + s(box(-48, 14, 96, 62, 12), ORANGE, Pen.line("M-50,34 H50", 7.0)) + Pen.line("M-40,-34 H40", 11.0) + Pen.dot(0, -34, 9, 9, "#f9cb4d", 7.0))
	out["duelist"] = icon(s("M-108,40 L-70,-6 H108 L82,40 Z", ["#c3c7d6", "#8f94aa"]) + s("M-108,40 H82 L108,-6 V34 L82,80 H-108 Z", ["#8f94aa", "#6d728a"]) + s("M-40,-14 L64,-104 L88,-82 L-4,-6 Z", STEEL, "", 13.0) + Pen.line("M-78,-40 L-94,-56 M-54,-56 L-60,-80 M-90,-14 L-114,-18", 9.0))
	out["quartermaster"] = icon(Pen.tube("M-30,-52 V-74 C-30,-88 30,-88 30,-74 V-52", "#6b6879", 9.0, 11.0) + s(box(-100, -54, 200, 134, 22), BLUE, Pen.flat("M-110,-4 H110 V8 H-110 Z", INK)) + s(box(-18, -16, 36, 36, 8), GOLD, "", 11.0) + s("M-62,44 c-10,-14 -28,2 -14,16 l14,12 l14,-12 c14,-14 -4,-30 -14,-16 z", RED, "", 8.0, Vector2(-3, -3)))
	out["field_medic"] = icon(Pen.tube("M-32,-54 V-76 C-32,-90 32,-90 32,-76 V-54", "#6b6879", 9.0, 11.0) + s(box(-102, -56, 204, 140, 20), ["#ffffff", "#cfd3e6"]) + s("M-18,-34 H18 V-4 H48 V32 H18 V62 H-18 V32 H-48 V-4 H-18 Z", RED, "", 11.0))
	return out

# --- interface ---------------------------------------------------------------

static func glyphs() -> Dictionary:
	var out := {}
	out["g_heart"] = icon(s("M0,-46 C-26,-92 -104,-78 -104,-14 C-104,38 -44,74 0,104 C44,74 104,38 104,-14 C104,-78 26,-92 0,-46 Z", RED, glint(-62, -26, 13, 22, 30.0), 20.0))
	out["g_coin"] = icon(s(round_at(0, 0, 94), GOLD, Pen.dot(-4, -4, 62, 62, "#e5ab35") + Pen.dot(2, 2, 56, 56, "#f9cb4d"), 20.0) + Pen.line("M0,-30 V30", 20.0, "#b87a1e"))
	out["g_gem"] = icon(s("M-58,-74 H58 L106,-20 L0,98 L-106,-20 Z", ["#7fd0e6", "#4a9dbd"], Pen.flat("M-58,-74 H58 L34,-20 H-34 Z", "#c4eefa") + Pen.line("M-106,-20 H106 M-34,-20 L0,98 L34,-20 L58,-74 M-34,-20 L-58,-74", 9.0), 19.0))
	out["g_skull"] = icon(s("M-92,-10 C-92,-66 -50,-96 0,-96 C50,-96 92,-66 92,-10 C92,22 76,38 58,44 V82 C40,96 -40,96 -58,82 V44 C-76,38 -92,22 -92,-10 Z", ["#fff8ea", "#d8cdb8"], "", 19.0) + Pen.dot(-38, -4, 21, 25, INK) + Pen.dot(38, -4, 21, 25, INK) + Pen.line("M-20,66 V92 M20,66 V92", 11.0) + Pen.flat("M0,20 L-12,42 H12 Z", INK))
	out["g_lock"] = icon(Pen.tube("M-42,-10 V-48 C-42,-100 42,-100 42,-48 V-10", "#a9afc4", 14.0, 16.0) + s(box(-76, -20, 152, 112, 18), GOLD, "", 19.0) + Pen.dot(0, 24, 15, 15, INK) + Pen.line("M0,24 V58", 15.0))
	out["g_unlock"] = icon(Pen.tube("M-42,-10 V-58 C-42,-110 42,-110 42,-66", "#a9afc4", 14.0, 16.0) + s(box(-76, -20, 152, 112, 18), GOLD, "", 19.0) + Pen.dot(0, 24, 15, 15, INK) + Pen.line("M0,24 V58", 15.0))
	out["g_dash"] = icon(Pen.line("M-112,-40 H-62 M-120,4 H-70 M-104,48 H-60", 18.0) + s("M-46,-66 C2,-76 60,-54 92,-8 C112,28 100,62 70,64 H-26 C-52,64 -50,30 -42,0 C-36,-24 -58,-44 -46,-66 Z", ["#ffffff", "#cfd3e6"], "", 19.0) + Pen.dot(38, 10, 9, 14, INK) + Pen.dot(70, 12, 8, 13, INK))
	out["g_nova"] = icon(Pen.line("M-104,72 L-84,30 M104,72 L84,30 M-116,20 L-88,4 M116,20 L88,4", 16.0) + s("M-84,68 C-90,30 -46,10 0,10 C46,10 90,30 84,68 C70,92 -70,92 -84,68 Z", ["#ffffff", "#cfd3e6"], "", 19.0) + Pen.line("M-34,42 l18,10 l-18,8 M34,42 l-18,10 l18,8", 8.0) + s("M-22,-108 H22 V-58 H48 L0,-6 L-48,-58 H-22 Z", RED, "", 17.0))
	out["g_dice"] = icon(s(box(-82, -82, 164, 164, 28), CREAM, "", 19.0) + Pen.dot(-40, -40, 16, 16, INK) + Pen.dot(40, -40, 16, 16, INK) + Pen.dot(0, 0, 16, 16, INK) + Pen.dot(-40, 40, 16, 16, INK) + Pen.dot(40, 40, 16, 16, INK), 12.0)
	out["g_pin"] = icon(Pen.line("M0,30 L0,112", 16.0) + s("M-40,-96 H40 L30,-34 C64,-22 74,6 74,30 H-74 C-74,6 -64,-22 -30,-34 Z", RED, "", 19.0), 22.0)
	out["g_trophy"] = icon(Pen.tube("M-60,-66 C-120,-70 -110,10 -46,8 M60,-66 C120,-70 110,10 46,8", "#f9cb4d", 10.0, 14.0) + s("M-64,-92 H64 C66,-20 40,28 0,30 C-40,28 -66,-20 -64,-92 Z", GOLD, glint(-34, -56, 9, 20, 0.0), 18.0) + s("M-14,28 H14 V60 H46 V94 H-46 V60 H-14 Z", WOOD, "", 18.0))
	out["g_star"] = icon(s(Pen.star(0, 6, 112, 54, 5), GOLD, "", 19.0))
	out["g_clock"] = icon(s(round_at(0, 0, 94), CREAM, "", 19.0) + Pen.line("M0,-52 V4 L34,28", 17.0))
	out["g_arrow"] = icon(s("M-86,-28 H10 V-72 L100,0 L10,72 V28 H-86 Z", GREEN, "", 19.0))
	out["g_gear"] = icon(s(Pen.star(0, 0, 108, 78, 8), STEEL, "", 19.0) + Pen.dot(0, 0, 32, 32, "#6b6879", 17.0))
	out["g_door"] = icon(s(box(-70, -100, 140, 200, 12), WOOD, Pen.line("M-36,-70 H36 M-36,-20 H36 M-36,30 H36", 8.0, "#9b6233"), 19.0) + Pen.dot(38, 4, 11, 11, "#f9cb4d", 9.0))
	out["g_two"] = icon(s("M-110,70 C-118,0 -84,-40 -46,-40 C-8,-40 22,0 16,70 Z", ["#ffffff", "#cfd3e6"], "", 18.0) + s("M-12,76 C-20,0 14,-34 50,-34 C88,-34 120,6 112,76 Z", ORANGE, "", 18.0) + Pen.dot(-60, 18, 8, 13, INK) + Pen.dot(-28, 18, 8, 13, INK) + Pen.dot(42, 24, 8, 13, INK) + Pen.dot(74, 24, 8, 13, INK))
	out["g_hat"] = icon(s("M-46,34 C-44,-30 -36,-70 -12,-104 C10,-112 34,-98 42,-86 C24,-84 26,-62 32,-40 C38,-10 44,16 50,34 Z", PURPLE, Pen.flat(Pen.star(-2, -34, 20, 9, 5), "#f9cb4d"), 18.0) + s("M-112,50 C-90,14 90,14 112,50 C108,84 -108,84 -112,50 Z", PURPLE, "", 18.0))
	out["g_sword"] = icon(s("M-30,-22 H62 L112,0 L62,22 H-30 Z", STEEL, "", 18.0, Vector2(0, -12)) + s(box(-52, -58, 28, 116, 10), GOLD, "", 18.0) + s(box(-104, -15, 54, 30, 8), RED, "", 18.0), -45.0)
	out["g_sack"] = icon(s("M-36,-60 C-100,-20 -104,40 -86,80 C-50,100 50,100 86,80 C104,40 100,-20 36,-60 Z", WOOD, "", 19.0) + s("M-52,-104 C-20,-88 20,-88 52,-104 L38,-54 H-38 Z", WOOD, "", 18.0) + Pen.dot(0, 24, 34, 34, "#f9cb4d", 13.0))
	out["g_check"] = icon(s("M-96,2 L-58,-34 L-24,4 L62,-86 L100,-50 L-22,82 Z", GREEN, "", 19.0))
	out["g_cross"] = icon(s("M-80,-46 L-46,-80 L0,-34 L46,-80 L80,-46 L34,0 L80,46 L46,80 L0,34 L-46,80 L-80,46 L-34,0 Z", RED, "", 19.0))
	out["g_merge"] = icon(s("M0,-106 L74,-28 H34 V14 H-34 V-28 H-74 Z", GOLD, "", 18.0) + s(box(-70, 40, 140, 46, 12), GOLD, "", 18.0))
	return out

# --- effects -----------------------------------------------------------------
#
# White with the same ink, so a tint colours the fill and leaves the line alone.
# The order is ParticleField's enum.
static func atlas_cells() -> Array[String]:
	var puff := "M-66,56 C-110,52 -112,4 -76,-6 C-82,-50 -32,-70 -10,-44 C10,-82 74,-66 70,-22 C112,-18 112,42 70,50 C54,80 6,80 -6,60 C-24,82 -58,78 -66,56 Z"
	var cells: Array[String] = [
		Pen.dot(0, 0, 118, 118, "#ffffff"),
		Pen.dot(0, 0, 96, 96, "#ffffff", 22.0),
		s("M-104,0 C-80,-14 -40,-60 20,-62 C74,-62 104,-34 104,2 C104,38 74,62 20,60 C-40,58 -80,14 -104,0 Z", ["#ffffff", "#c9c4cc"], "", 20.0),
		Pen.flat("M-120,0 L20,-26 C60,-32 118,-20 118,0 C118,20 60,32 20,26 Z", "#ffffff"),
		s(puff, ["#ffffff", "#d3cedb"], "", 18.0),
		s("M-70,30 L-30,-76 L64,-50 L80,40 L-6,82 Z", ["#ffffff", "#c9c4cc"], "", 20.0),
		"<circle cx='0' cy='0' r='100' fill='none' stroke='#ffffff' stroke-width='20'/>",
		s("M0,-112 C10,-30 30,-10 112,0 C30,10 10,30 0,112 C-10,30 -30,10 -112,0 C-30,-10 -10,-30 0,-112 Z", ["#ffffff", "#ffffff"], "", 18.0),
		s("M-96,60 C-90,-30 -20,-90 96,-84 C98,20 40,86 -58,76 Z", ["#ffffff", "#c9c4cc"], Pen.line("M-90,70 C-40,20 10,-20 60,-50", 10.0), 18.0),
		Pen.line("M0,-100 V100 M-87,-50 L87,50 M-87,50 L87,-50", 30.0, "#ffffff"),
		s(Pen.star(0, 0, 118, 62, 9, 0.2), ["#ffffff", "#ffffff"], "", 20.0),
		Pen.line("M0,-70 V70 M-70,0 H70", 66.0) + Pen.line("M0,-70 V70 M-70,0 H70", 30.0, "#ffffff"),
		s(round_at(0, 0, 92), ["#ffffff", "#e6e2ec"], glint(-34, -36, 20, 12), 18.0),
		s(box(-70, -34, 140, 68, 12), ["#ffffff", "#d3cedb"], Pen.line("M36,-40 V40", 12.0), 20.0),
		s("M0,-46 C-26,-92 -104,-78 -104,-14 C-104,38 -44,74 0,104 C44,74 104,38 104,-14 C104,-78 26,-92 0,-46 Z", ["#ffffff", "#e6e2ec"], "", 20.0),
		Pen.flat("M-20,112 C-60,60 -40,20 -14,-10 C0,-40 -8,-70 -20,-104 C40,-70 70,-10 50,50 C44,80 20,100 -20,112 Z", "#ffffff"),
	]
	return cells

# Goo left on the grass. Flat, no outline: it is on the ground, not above it.
static func splat(seed_value: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + seed_value
	var d := ""
	var points: Array[Vector2] = []
	var arms := 9
	for i in range(arms * 2):
		var a := TAU * float(i) / float(arms * 2)
		points.append(Vector2.from_angle(a) * (rng.randf_range(66, 104) if i % 2 == 0 else rng.randf_range(44, 60)))
	for i in range(points.size()):
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var mid := (a + b) * 0.5
		if i == 0: d += "M%.1f,%.1f " % [(points[-1].x + a.x) * 0.5, (points[-1].y + a.y) * 0.5]
		d += "Q%.1f,%.1f %.1f,%.1f " % [a.x, a.y, mid.x, mid.y]
	var out := Pen.flat(d + "Z", "#ffffff")
	for i in range(4):
		var at := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(92, 112)
		out += Pen.dot(at.x, at.y, rng.randf_range(5, 11), rng.randf_range(5, 9), "#ffffff")
	return out

func sheet(cells: Array[String], columns: int, cell: int, path: String) -> void:
	var out := Image.create(columns * cell, int(ceil(float(cells.size()) / columns)) * cell, false, Image.FORMAT_RGBA8)
	for i in range(cells.size()):
		# A margin round each cell, or a neighbour bleeds in through the mipmaps.
		var img := Pen.raster(Pen.framed(cells[i], -140, -140, 280, 280), cell, 280.0)
		out.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i((i % columns) * cell, (i / columns) * cell))
	out.save_png(ProjectSettings.globalize_path(path))

func _init() -> void:
	for id in weapons():
		Pen.save("icons/w_" + id, weapons()[id].replace("viewBox='-128 -128 256 256'", "viewBox='-136 -136 272 272'"), 256)
	for id in items(): Pen.save("icons/i_" + id, items()[id], 192)
	for id in glyphs(): Pen.save("icons/" + id, glyphs()[id], 192)
	sheet(atlas_cells(), 4, 128, "res://assets/sprites/particles.png")
	var splats: Array[String] = []
	for i in range(4): splats.append(splat(i))
	sheet(splats, 4, 128, "res://assets/sprites/splats.png")
	print("drew %d weapons, %d items, %d marks" % [weapons().size(), items().size(), glyphs().size()])
	quit()
