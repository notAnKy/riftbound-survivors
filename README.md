# Riftbound Survivors

A wave-survival arena game built in **Godot 4**. You only move — your weapons
fire themselves. Everything else is decided in the shop between waves.

![Combat](docs/screenshots/combat.png)

---

## The loop

A run is **20 waves**. Each wave is a timed fight; survive it and the shop
opens, which is where the run is actually built. Materials are both the shop
currency and your XP, so every pickup counts twice.

Clear wave 20 and you win, which unlocks the next of **6 danger levels** —
tougher enemies, richer drops.

| | |
| --- | --- |
| **Weapons** | 15 in 5 classes, 4 tiers each: guns, blades, orbiting shards, homing darts, chain lightning, rockets, a flamethrower and a disc that comes back |
| **Items** | 31 — 25 flat stat items, 6 that scale off the rest of your build |
| **Survivors** | 6, several restricting what weapons you can hold |
| **Enemies** | 11 types + 4 bosses, unlocking a few waves at a time |
| **Level-up rewards** | 18, four offered at a time |
| **Achievements** | 10, five of which unlock a survivor |

---

## The shop is the game

![Shop](docs/screenshots/shop.png)

Four offers a wave. You can **pin** anything you cannot afford yet and it
survives every reroll *and* the wave after it, so saving up is a real plan.

Two of the same weapon at the same tier can be **combined** into one a tier
higher — but only when you choose to. Two barrels firing now, or one weapon
that hits far harder, is a decision the game deliberately does not make for you.

Weapons belong to classes (KINETIC, ARCANE, BRUTAL, SWIFT, VOID). Holding
several of a class pays an escalating bonus, and most of those bonuses cost you
something else. The shop biases its rolls toward classes you already hold, so a
run converges into a build instead of handing you twenty unrelated guns.

---

## Bosses

![Boss fight](docs/screenshots/boss.png)

Every fifth wave, and each of the four is its own fight. They cycle through
volleys, spirals, slams and summons, and everything that can hurt you is drawn
on the ground or wound up before it lands.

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

You only lose when **both** of you are down. If one survives the wave, the
other comes back for the next one.

---

## Survivors and progression

![Armory](docs/screenshots/armory.png)

Survivors are **earned, not bought**. Each locked one sits behind an
achievement, so opening one asks you to do something you have not done yet
rather than to grind coins.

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
| Rift Nova | E | Triangle (Y) |
| Pin an offer | L | Square (X) |
| Reroll shop | R | Triangle (Y) |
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

**Download:** grab the latest release, unzip, run `RiftboundSurvivors.exe`.
Windows may show a SmartScreen warning because the build is not code-signed —
click *More info* → *Run anyway*.

**From source:**

```bash
git clone https://github.com/<you>/riftbound-survivors.git
cd riftbound-survivors
godot project.godot          # or open project.godot in the Godot editor
```

Built with **Godot 4.7**. No plugins, no external dependencies.

---

## For developers

```bash
# the integration suite — 445 assertions against the real game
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

**Every image is generated by the repository.** Every actor, prop,
weapon and item icon is drawn as SVG by two scripts in `tests/` —
`draw_actors.gd` and `draw_icons.gd` — and the ground, the sky and the rift
itself are shaders. Nothing is a sourced asset.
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

All artwork is original and generated by this repository, and is covered by the
licence above.

The bundled third-party assets keep their own licences, both compatible with
the GPL: sound effects and music are **CC0** (public domain), and the two fonts,
**Orbitron** and **Rajdhani**, are under the **SIL Open Font License**, whose
notices ship beside them in `assets/fonts/`.

See [`assets/ATTRIBUTION.md`](assets/ATTRIBUTION.md) for the full breakdown of
what is original and what is not.
