# Riftbound Survivors

You are at the bottom of the pit and everything down there wants you dead. A
hand-drawn wave-survival shooter about small, scarred, very angry slimes, built in **Godot 4**.
You only move — your weapons fire themselves. Everything else is decided at the
market stall between waves, and at the forks in the road.

**[Visit the website](https://riftbound-web-iota.vercel.app/)** or
**[download it for Windows](https://github.com/notAnKy/riftbound-survivors/releases/latest)**. It is free.

![Combat](docs/screenshots/combat.png)

---

## The loop

A run is **20 waves** through four places: the Rotwood, the Boneyard,
Dead Winter and the Pit. Each wave is a timed fight; survive it and the market opens, which is
where the run is actually built. Coins are both the currency and your XP, so every pickup counts twice.

Clear wave 20 and you win, which unlocks the next of **6 danger levels** —
tougher enemies, richer drops.

| | |
| --- | --- |
| **Weapons** | 15 in 5 classes, 4 tiers each: guns, a sword, a war hammer, a spike ball on a chain, a wasp nest, a jar of lightning, a bazooka, a flamethrower and a boomerang |
| **Items** | 31, and most of them take something back: more damage for less health, more armor for less speed. 6 of them scale off the rest of your build |
| **Heroes** | 6 slimes, several restricting what weapons you can hold |
| **Enemies** | 11 types + 4 bosses, unlocking a few waves at a time |
| **Level-up rewards** | 18, four offered at a time |
| **Roads** | 5 detours, two on offer at each of 7 forks |
| **Trophies** | 10, five of which wake up a new slime |

---

## The shop is the game

![Shop](docs/screenshots/shop.png)

Four offers a wave. You can **pin** anything you cannot afford yet and it
survives every reroll *and* the wave after it, so saving up is a real plan.

Two of the same weapon at the same tier can be **combined** into one a tier
higher — but only when you choose to. Two barrels firing now, or one weapon
that hits far harder, is a decision the game deliberately does not make for you.

Weapons belong to families (GUNNER, MAGIC, HEAVY, QUICK, BLOODY). Holding
several of a class pays an escalating bonus, and most of those bonuses cost you
something else. The market leans toward what you already hold, so a run converges
into a build instead of handing you twenty unrelated guns.

---

## The fork in the road

![Fork](docs/screenshots/fork.png)

Seven times a run the path splits. The main road is an ordinary wave. The other
two are worse in one way and pay for it in another: the Horde is a third more
bodies and better coins, which is a gift to a hammer and a funeral for a
crossbow. Which road is the good idea depends on what you have built.

---

## Bosses

![Boss fight](docs/screenshots/boss.png)

Every fifth wave, and each of the four is its own fight. They leap on you, rush
you, split the ground open, cage you in and march walls of shots across the
arena, and everything that can hurt you is drawn on the ground or wound up
before it lands.

Each one loses its temper twice on the way down. It gets faster, stops waiting
between attacks and starts doing things it had not shown you yet.

---

## Levelling

![Level up](docs/screenshots/level-up.png)

Four rewards offered, one taken. Pure stat grants, kept in their own ledger so
that buying an item later never erases them.

---

## Local co-op

![Co-op lobby](docs/screenshots/coop-lobby.png)

Two players on one machine, on **any two devices** — two controllers, or a
controller and the keyboard. Hold to join; whoever holds it first is player one.

The arena is **shared**, so you both fight in one space. Only the screens that
ask you to choose something are split:

![Split shop](docs/screenshots/coop-split-shop.png)

Each player gets their own shop board, their own materials and their own
level-up choices. Neither can drag the other out of a screen they are still
using — both have to press NEXT WAVE.

Go down and you are back next wave on half health, and until then you still get
a share of every coin your partner picks up, at no cost to them.

You only lose when **both** of you are down. If one survives the wave, the
other comes back for the next one.

---

## The camp

![Armory](docs/screenshots/armory.png)

Slimes are **earned, not bought**. Each locked one sits behind an
achievement, so opening one asks you to do something you have not done yet
rather than to grind.

![Achievements](docs/screenshots/achievements.png)

---

## Controls

Full **keyboard, mouse and controller** support everywhere, and the on-screen
prompts switch to whichever device is in your hands the moment you touch it.

![Controls](docs/screenshots/controls.png)

| | Keyboard | Controller |
| --- | --- | --- |
| Move | WASD / Arrows | Left stick / D-pad |
| Select | Enter / Click | Cross (A) |
| Back | Esc | Circle (B) |
| Dash | Left Shift / Space | Square (X) |
| Stomp | E | Triangle (Y) |
| Keep an offer | L | Square (X) |
| New stock | R | Triangle (Y) |
| Next wave | Space | R1 |

---

## Settings

![Settings](docs/screenshots/settings.png)

Window mode, resolution, quality preset, frame-rate cap and an FPS readout.
**Quality is a frame-cost dial rather than a prettiness one** — it caps the
things that multiply with the crowd (damage numbers, scatter, screen shake), so
dropping it actually helps a machine that is struggling.

---

## Playing it

**Download:** grab the [latest release](https://github.com/notAnKy/riftbound-survivors/releases/latest),
unzip, run `RiftboundSurvivors.exe`.
Windows may show a SmartScreen warning because the build is not code-signed —
click *More info* → *Run anyway*.

**From source:**

```bash
git clone https://github.com/notAnKy/riftbound-survivors.git
cd riftbound-survivors
godot project.godot          # or open project.godot in the Godot editor
```

Built with **Godot 4.7**. No plugins, no external dependencies.

---

## For developers

```bash
# the integration suite — 511 assertions against the real game
godot --headless --path . --script res://tests/integration_test.gd

# or one slice of it, to run several side by side
godot --headless --path . --script res://tests/integration_test.gd -- 0/4

# capture a frame from every screen
godot --path . --script res://tests/screenshot.gd -- <output_dir>

# model all 20 waves with the real balance formulas
godot --headless --path . --script res://tests/balance_report.gd -- 0
```

`ARCHITECTURE.md` is the map of the code.

A few things worth knowing about how this project is built:

**Every image is generated by the repository.** Every slime, tree, weapon and
item is drawn as SVG by three scripts in `tests/` — `draw_actors.gd`,
`draw_icons.gd` and `draw_world.gd` — and even the lettering is a font written by
`tests/art/make_font.py`. The fighting music is made the same way:
`tests/art/make_music.py` works out every guitar string and drum from nothing.
No image is a sourced asset.
That makes the art free, consistent by construction (every character is the same
body function with different numbers), and resolution independent. Editing a
character means editing a number and re-running the script.

**The tests boot the real game.** `tests/integration_test.gd` loads the actual
`Main.tscn` and drives it — real input actions, real physics frames, real shop
transactions — rather than unit-testing around the edges. It ends by asserting
that the expected *number* of assertions actually ran, because a GDScript
runtime error aborts only the function it happens in and would otherwise leave
a broken test silently passing.

**Every balance number lives in one file.** `scripts/data/balance.gd` holds the
entire difficulty curve, and `tests/balance_report.gd` walks all twenty waves
using those same formulas to report whether the crowd outgrows your damage and
whether your purse outgrows the prices.

---

## Licence

Copyright (C) 2026 Mohamed Ali

Riftbound Survivors is free software: you may redistribute it and modify it
under the terms of the **GNU General Public License v3.0** as published by the
Free Software Foundation. The full text is in [`LICENSE`](LICENSE).

In plain terms: play it, read it, change it and share it freely — but anything
you build out of it has to stay open under this same licence. It cannot be
taken closed-source.

It is distributed in the hope that it will be useful, but **without any
warranty**; without even the implied warranty of merchantability or fitness for
a particular purpose. See the licence for details.

## Credits

All artwork, the fonts and the fighting music are original, generated by this
repository, and covered by the licence above.

The bundled third-party assets keep their own licence, which is compatible with
the GPL: the sound effects and the menu music are **CC0** (public domain).

This game uses Godot Engine, available under the MIT licence at
<https://godotengine.org/license>.

See [`assets/ATTRIBUTION.md`](assets/ATTRIBUTION.md) for the full breakdown of
what is original and what is not.
