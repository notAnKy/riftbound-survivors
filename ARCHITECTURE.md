# Project architecture

The simulation runs on real Godot nodes and the physics server. Everything used
to be dictionaries in arrays moved by hand and painted in one `_draw`; that is
gone. What is left of the old shape is the state machine and the menu drawing.

## Layout

- `main.gd`: application state, input routing, and the tree pause.
- `Main.tscn`: the only autoloaded scene. Session, audio and UI hang off it.
- `scenes/Arena.tscn`: ground, wall bodies, props.
- `scenes/actors/`: `Player`, `Enemy`, `Projectile`, `Pickup`.
- `scripts/game/game_session.gd`: wave clock, spawning, weapons, camera, wiring.
- `scripts/game/weapon.gd`: one equipped weapon; every number comes from Stats.
- `scripts/game/shop.gd`: the between-wave board, pure data and testable alone.
- `scripts/game/arena.gd`: bounds, walls, biomes and scatter.
- `scripts/game/survivor.gd`: one player's half of a run; a session holds one or two.
- `scripts/game/lobby.gd`: the co-op join screen: who is in, and what they picked.
- `scripts/actors/`: one script per actor scene, plus `actor_rig.gd` (how a body
  moves) and `weapon_rack.gd` (the guns floating round the player).
- `scripts/fx/`: `fx.gd` (every burst, by name), `particle_field.gd` (one batch of
  particles), `field_marks.gd` (warnings on the ground), `post_fx.gd` (screen).
- `scripts/ui/`: see Interface below.
- `scripts/data/`: gun, character, upgrade, enemy, weapon, item and road catalogs,
  plus `stats.gd` (the character sheet) and `balance.gd` (the curve).
- `scripts/lib/`: physics layer bits, pad bindings and glyphs, per-device
  movement for two on one machine, fonts.
- `scripts/save/profile_manager.gd`: persistent coins and unlocks.
- `shaders/`: ground, particles, hit flash, grass sway, post.
- `assets/`: art written by `tests/draw_actors.gd`, `draw_icons.gd` and
  `draw_world.gd`, and the font by `tests/art/make_font.py`.
  Edit the script and re-run it; never the PNG.
- `tests/`: headless harnesses, see below.

## How the pieces move

`GameSession` no longer simulates anything. It owns the wave clock, decides what
to spawn and where, fires the equipped weapon, and connects the signals. Each
actor drives itself from its own `_physics_process`.

That split is why **pausing is `get_tree().paused`**, set from `main.gd` off the
application state. `GameController`, `GameUI` and `AudioSfx` are
`PROCESS_MODE_ALWAYS` so the menus still draw, input still routes and the audio
generator keeps its buffer fed while everything else is frozen.

**`GameSession` must then be set back to `PROCESS_MODE_PAUSABLE` by hand.** A
node defaults to `PROCESS_MODE_INHERIT`, which takes the *parent effective*
mode, so marking the controller `ALWAYS` quietly made every descendant
unpausable too. The symptom is subtle: the menus look right, but enemies keep
walking and killing behind the pause and level-up overlays.

The UI still reads the player vitals as `session.player_hp` and friends, but
those are now **property getters that forward to the player node** rather than
copies that could drift out of sync.

## Screen and arena

The game is designed at **1920x1080** and `stretch/mode = canvas_items` with
`aspect = keep` scales that whole area into whatever the window happens to be,
letterboxing rather than distorting or cropping.

**The design size and the window size are separate settings, and the window
must be smaller.** `window_*_override` opened the window at exactly 1920x1080
once, which on a 1080p desktop meant the title bar pushed the bottom of the UI
-- the HP and XP bars -- off the screen. It now opens at 1600x900 and scales
up. `tests/screenshot.gd` prints window size, design size and whether anything
is cropped on every run.

**F11 (or Alt+Enter) toggles borderless fullscreen**, handled in `main.gd`
before any per-state key mapping so it works from every screen. It is *also* a
row in Settings, because F11 sits on the Fn layer of many laptop keyboards and
simply never arrives -- a single key is not a reliable way to offer fullscreen.

## Menus

The list screens (title, settings, pause) are driven by `menu_items()` in
`main.gd`: one array per screen, in the order they are drawn. `menu_index` is
the keyboard cursor, `menu_hover` the mouse, and **`sync_hover` pulls the
cursor onto whatever the mouse is over** so the two can never disagree about
which row Enter would activate. Assigning `state` resets the cursor to the
first row, via the setter rather than at every call site.

`GameUI.is_focused(action)` is what lights a row, and it answers for both input
methods. The tests assert that every row hit-tests to its own action, so a
layout edit cannot silently make a click land on the wrong setting.

**`GameUI.SCREEN` is the one source of screen size** and every menu rectangle
comes from a helper (`menu_button_rect`, `card_rect`, `slot_rect`, ...) that
`menu_action_at` hit-tests against the same helper. Nothing in the UI should
carry a raw 1920 or 1080.

### Interface

The UI is immediate-mode: one node, redrawn every frame. Everything in it is a
thing that could exist in the world: a plank, a sheet of paper, a ribbon, an
awning. `cut.gd` draws those shapes, each slightly crooked in its own way and
the same way every frame. There are no rounded rectangles, gradients or glows,
and adding one will look like it came from a different game.

On top of `cut.gd` it is four scripts in an inheritance chain, each knowing only
about the ones before it:

- `ui_canvas.gd`: palette, type, easing, paper, meters. Knows nothing of the game.
- `ui_layout.gd`: every rectangle, and `menu_action_at`, which hit-tests them.
- `hud.gd`: what is on screen during a fight.
- `game_ui.gd`: every other screen.

`title_stage.gd` is the scene behind the menus: the clearing, the campfire and
the market stall. The menus are places in one camp rather than separate screens,
which is why the heroes you pick from are the ones sitting round the fire.

**`Arena.BOUNDS` is the one source of arena size.** The arena is bigger
than the screen and a camera follows whoever is alive. Bodies are also clamped
to it after `move_and_slide`: two of them resolving an overlap in a corner will
push each other clean through a wall.

## The run loop

A run is `Balance.FINAL_WAVE` waves long. Clearing the last one sets
`round_phase = "won"` and emits `run_won`, which is a different signal from
`wave_cleared` precisely so the shop is not opened on the final wave. Both the
victory and death screens draw the same `draw_run_summary`, because a bare
number says nothing about the build that produced it.

**Danger levels are applied after `configure`, not inside it** — `apply_danger`
scales whatever the round curve and the elite roll already produced, rather
than being a fourth thing fighting over the same numbers. Beating a level
unlocks the next and only ever moves upward.

**`ProfileManager.persist` must be false in any harness.** A run that ends
awards coins and saves; the suite drives real runs, so with it left on every
test pass quietly topped up the player's real profile.

A wave ends into the **shop**, not a timer. `finish_wave()` sets
`round_phase = "shop"` and emits `wave_cleared`; `main.gd` puts the app in the
`shop` state, which pauses the tree like any other menu. `begin_round()` only
runs when the player leaves. That is the whole Brotato shape: fight, spend,
fight.

**Materials are both the currency and the level track.** One pickup pays into
each, so choosing to chase a drop is simultaneously an XP and a shopping
decision.

Healing comes from two places on purpose: a **bandage** that rolls on some
kills (nudged by Luck, so the stat pays off outside the shop too) and a flat
heal **every `HEAL_EVERY_KILLS` kills**, so a long clean wave still repays the
player when no bandage happens to drop.

**Some waves have a fork in front of them** (`Balance.FORKS`). Leaving the
market goes to the `fork` state, which offers the ordinary road and two from
`RoadCatalog`: worse in one way, better in another. `session.road` holds the one
taken; `road_factor()` applies it as the wave runs and `pay_road()` settles up at
the end. Never in front of a boss.

**The stomp** (`rift_nova`) damages and knocks back everything within
`NOVA_RADIUS`, with falloff by distance. Pressing it only jumps; the damage is
in `stomp_lands`, when the feet do. The ring is a separate `NovaBlast` node rather than
something drawn inside the session, so the visual can outlive the single frame
the damage lands on -- which is the whole difference between reading as an
attack and reading as a silent stat tick.

**Nothing appears without warning.** `spawn_enemies` only queues a mark on the
ground; `tick_arrivals` turns it into a body `SPAWN_TELEGRAPH` later. A queued
mark holds the wave open just as a live enemy does.

**When the clock runs out, stragglers do not get to stall the shop.** After
`COLLAPSE_AFTER` seconds the closing rift takes a share of their full health on
every tick. Bosses are exempt. Then `outro` holds for a beat while the loot
flies in, and only after that does the shop open.

### Economy and healing

**Healing must not scale with the kill count.** It did, and the kill count
explodes: by round 7 the passive drip out-healed a whole crowd, so standing
still was the strongest play. All three sources are now scarce (a 1.5% bandage
roll, a trickle every 65 kills), and **lifesteal is a chance, not a share**: each
hit may win back one point, and then nothing for `LIFESTEAL_WAIT`. As a share of
the damage it paid out on every hit, and a rack of fast guns lands thirty a
second. `test_nobody_is_immortal` replays the build that stood still through
wave 11 because of it.

**Coins thin out as the waves go on** (`Balance.coin_rate`). Kills grow far faster
than prices do, and coins are the level track as well, so this one number holds
back the shop and the level-ups together.

**Shop prices climb per wave** (`SHOP_INFLATION_PER_WAVE`). Material income
grows much faster than a shallow curve, so without this the shop stops
mattering by the midgame.

**Nothing in the curve is a step.** The crowd used to double on wave 6 because
the batch size was a whole number, and wave 6 is where every run ended.
`spawn_crowd` is a fraction now, rolled per arrival.

### Stats

`Stats` is a flat dictionary of named modifiers plus the helpers that read it.
Percent stats are stored as whole points (`damage = 25` means +25%), and
nothing outside `stats.gd` should be dividing by 100.

Two shapes are deliberate:

- **Armor uses `1 - armor / (armor + ARMOR_SOFTNESS)`.** Flat reduction goes negative and
  percentage reduction reaches immunity; this approaches 100% without ever
  arriving, and is floored at `ARMOR_MIN_TAKEN` on top.
- **Dodge is capped at 30%**, because it is a reroll on every hit and an
  uncapped version makes a run unloseable rather than merely strong.

Everything downstream reads the sheet, so one item bought in the shop changes
health, movement, all six weapons and survivability at once.

### Weapon classes

Every weapon belongs to one or two **classes**, and holding several of a class
pays an escalating bonus: one step per weapon past the first, capped at five.
Most bonuses carry a cost -- BRUTAL trades speed for damage, VOID trades armor
for lifesteal -- so stacking a class is a decision rather than free value. A
weapon in two classes counts for both, which is what makes those weapons worth
more than their raw numbers.

The bonuses are folded into `rebuild_stats()` after the items, so a class bonus
and a per-item bonus can both land on the same stat.

**The shop leans toward classes already held** (`CLASS_MATCH_CHANCE`). Without
it a run never converges on a strategy; with it too high the shop stops
surprising. On top of that, `SAME_WEAPON_CHANCE` of weapon offers are simply
another of something already held, at the tier it is held: merging cannot be the
heart of a build if a second copy turns up once in fifteen.

### Item synergies

An item may carry a `per` block -- `+3% damage per weapon held`, `+10% damage
per empty slot`. Because the count changes whenever the inventory does, **the
stat sheet is rebuilt from scratch** in `rebuild_stats()` rather than added to
once at purchase: character base, then accumulated level-up grants
(`upgrade_totals`, kept separately precisely so they survive the rebuild), then
every item. Selling a weapon therefore takes an Arsenal Link bonus with it.

Anything that changes the inventory must call it: `add_item`, `add_weapon`,
`sell_weapon` and `choose_upgrade` all do.

### Weapon archetypes

`kind` on a weapon definition is the verb, and it is what stops every weapon
being the same thing with different numbers:

| kind | behaviour |
| --- | --- |
| `ranged` | fires a projectile at the nearest target in reach |
| `homing` | same, but the shot steers after the target it was fired at |
| `melee` | no projectile: a `MeleeSwing` carries the weapon through an arc, and cuts each body as the blade reaches it |
| `orbital` | a shard circling the player, grinding whatever it passes over |
| `chain` | no projectile: lightning that jumps from body to body |

`fire()` dispatches on it. An **orbital never waits for a target** -- it is
handled before the cooldown check in `fire_weapons`, because it is always out
there rather than firing when something comes into range. A **homing shot does
not re-acquire**: a dart that loses its target flies straight, which keeps a
miss possible.

### Characters

`slots` and `kinds` on a character are what make it a strategy rather than a
stat block. `kinds` restricts which verbs it may carry (empty means all), and
it is enforced in three places that must agree: the starting weapon falls back
to the character's own if the armory pick is not allowed, `Shop` only rolls
weapons of those kinds, and `buy()` refuses one anyway.

### Weapons

Up to `GameSession.MAX_WEAPONS` (6). **Each has its own cooldown and picks its
own target inside its own reach**, so a short-range shotgun and a long rifle
behave differently on the same frame instead of sharing one timer.

Weapons are authored once at tier 1 and scaled: tier multiplies damage by
`TIER_DAMAGE` and shortens the cooldown by `TIER_COOLDOWN`. **Two of the same
weapon at the same tier combine into one of the next**, and only when the player
asks for it.

A ranged weapon can also carry `blast` (it explodes), `burn` (a share of the
shot's damage, over time) or `returns` (it comes back). Burn from items is
separate and absolute, so an ember heart does not multiply with a flamethrower.

Projectile lifetime is derived from reach rather than authored, so the range
printed on a shop card is the range actually fired, Range stat included.

## Icons

Weapon and item icons are PNGs drawn by `tests/draw_icons.gd` and loaded through
`scripts/ui/icons.gd`. **Weapons point +X**, because the rack turns each one to
`weapon.aim`; an icon drawn any other way fires backwards.

## Audio

`AudioSfx` holds a pool of `AudioStreamPlayer` voices and round-robins
through them, so a shotgun volley, a kill and a pickup can ring at once. The
previous version was a single generated sine: every sound cut off the one
before it, which in a busy wave is one voice fighting itself.

`BANKS` maps a name to how many numbered variations exist on disk, and `play`
picks one at random and detunes it slightly. That is what stops a fast weapon
sounding like a stuck loop. Weapons name their bank (`light`/`medium`/`heavy`)
in the catalog, and fast weapons are mixed quieter or an SMG drowns the rest.

Music is one looping `AudioStreamPlayer` alongside the voice pool, with its
own volume. `main.gd` calls `play_music(music_for_state())` every frame and
`play_music` is a no-op when the track has not changed, so the state machine
does not have to remember what is playing. Combat gets one track, bosses another (both written by
`tests/art/make_music.py`, both looped by beat rather than by file length), every menu
and the shop share another, which is what makes leaving the shop feel like
going back in.

## Type

Slimehand Marker for headings, Slimehand for everything else. Both are written
by `tests/art/make_font.py`, which strokes each letter with a marker rather than
outlining it. They are capitals only.

## Feel

Three things sell a hit, and each is deliberately cheap:

- **Damage numbers** are one `Node2D` per hit that draws a string and frees
  itself. They are added with a plain `add_child`, *not* deferred: a
  `DamageNumber` carries no collision shape so the physics server has no
  objection, and deferring made the `MAX_NUMBERS` cap read a stale child count
  and let every hit through.
- **Screen shake** moves the camera, never the world, so physics and the HUD do
  not know it happened. It decays in `_process`, between wave ticks.
- **Hit stop** drops `Engine.time_scale` for a few tens of milliseconds on a
  boss death or a nova. **It is restored in `main.gd`, not the session**,
  because the controller keeps processing while the tree is paused: pausing
  mid hit-stop would otherwise strand the whole game at 6% speed with nothing
  left running to undo it. The deadline is real time (`Time.get_ticks_msec`),
  since scaled delta would stretch with the effect.

**`ActorRig` animates everything without animation frames.** A body is a sprite,
and a face that slides toward what it is looking at and blinks. Slimes do not
walk, they hop: `drive()` is how much of the top speed this moment of the hop is
worth, and the actor multiplies its velocity by it, so **a body only travels
while it is off the ground**. That is what keeps it from sliding over the map.
Squash, lean and recoil are springs on top.

**What you see is what hits.** A swing damages a body on the frame the blade
passes it, a stomp when it lands, and an enemy is drawn from the same `radius`
it collides with.

**Particles are not nodes.** `Fx` writes into three `ParticleField` multimeshes
(decals, chunks, sparks), so a death costs array writes rather than a scene. All
of it goes through `many()`, which is what the quality setting turns down.

**No glow.** Everything is a flat colour from `Paint` with an ink line round it,
effects included. Small scenery is outlined in a dark shade of its own ground
instead, so the ink belongs to whatever can hurt you.

**Elites** are any enemy with every dimension scaled at once -- health, size,
speed, material value -- and a gold ring drawn round them. No separate art, no
separate catalog entry, and the chance ramps by round to a cap.

## Physics

Layer bits live in `scripts/lib/layers.gd` and are mirrored by name in
`project.godot`:

| Bit | Layer | Who is on it | What it collides with |
| --- | --- | --- | --- |
| 1 | World | arena walls | nothing (static) |
| 2 | Player | the player body | walls |
| 4 | Enemy | enemy bodies | walls, **and each other** |
| 8 | PlayerShot | player projectiles | walls, enemies |
| 16 | Pickup | dropped materials | nothing; the player magnet reads it |
| 32 | EnemyShot | gunner projectiles | walls, the player |
| 64 | Scenery | trees, rocks, cacti | nothing (static); shots pass over, bosses walk through |

**Enemies collide with each other on purpose.** That mutual pressure is what
makes a crowd spread out instead of stacking into a single sprite, and it costs
nothing beyond putting them on each other's mask.

**Enemies spawn just inside the arena, never outside it.** The old sim had no
walls and started them 20px beyond the border; with real wall bodies that would
seal them out permanently. `spawn_point()` picks along an inner band and retries
if the roll lands too near the player.

**A pickup is added with `add_child.call_deferred`.** It is spawned from the
enemy death signal, which fires inside the projectile collision callback, and
the physics server refuses to have an `Area2D` added while it is flushing
queries. It reports this as an error and skips the node.

**Collision shapes are duplicated before they are resized.** A `.tscn`
sub-resource is shared by every instance of that scene, so setting a radius on
the shape straight out of `Enemy.tscn` would resize every other enemy too.

## Sprites

Everything stands upright and faces the viewer; a body flips rather than turns.
The ground is one quad with a shader, coloured per biome, and what dies leaves a
splat on it for a while. Grass bends round whoever is walking through it.

## Tests

Run from the project root:

- `tests/integration_test.gd` boots the real scene and asserts against it:
  spawning inside the walls, crowd separation, walls containing the player
  (driven with real `Input.action_press`), projectile damage, pickup collection,
  single `run_ended` on death, the pause actually pausing, boss rounds, shop
  transactions, weapon combining and rack limits, multi-weapon output, the stat
  formulas, and profile sanitizing.

  It ends by asserting `EXPECTED_CHECKS` assertions ran. **A GDScript runtime
  error aborts only the function it happens in**, so a broken test simply stops
  asserting and the suite still reads as green -- which it did, for three tests
  at once, until this was added. Update the constant when adding assertions.
- `tests/screenshot.gd` plays a short run and writes frames to a directory, so a
  visual change can be checked without sitting at the game. Needs a real
  (non-headless) run because it reads the viewport texture.

```
godot --headless --script res://tests/integration_test.gd
godot --headless --script res://tests/integration_test.gd -- 0/4      # a quarter of it
godot --headless --script res://tests/integration_test.gd -- test_nova  # one test
godot --script res://tests/screenshot.gd -- <output_dir>
```

Next additions belong in focused modules: new mechanics in `scripts/game`,
definitions in `scripts/data`, screens and widgets in `scripts/ui`.
