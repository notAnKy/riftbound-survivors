# Assets and licences

The project itself is licensed **GPL-3.0** (see `LICENSE` at the repository
root). Everything below is about the assets specifically: what is original and
therefore covered by that licence, and what came from elsewhere and keeps its
own. What is left of it is CC0, which is GPL-compatible.

Two lists. What ships in the build, and what used to and no longer does — the
second matters because a licence that lapsed by removing the art comes straight
back if the art ever returns.

## Made in this project

All of it original, generated from shapes by scripts checked in beside it. No
licence obligation, no attribution owed, nothing to keep track of.

| What | Generator |
| --- | --- |
| Slimes, enemies, bosses (body and face) | `tests/draw_actors.gd` |
| Trees, rocks, grass, everything that grows | `tests/draw_world.gd` |
| Weapon, item and HUD icons, particle atlas | `tests/draw_icons.gd` |
| The game's own icon | `tests/art/make_icon.py` |
| Lettering: `Slimehand.ttf`, `Slimehand-Marker.ttf` | `tests/art/make_font.py` |
| Ground, screen effects | `shaders/` |
| Fighting music: `combat.mp3`, `boss.mp3` | `tests/art/make_music.py` |

**Every image in the game is in this table.** `assets/sprites/` and
`assets/icons/` contain nothing else.

## Still third-party, and still shipping

**This is what stops the build being entirely original work.** It is all audio;
none of it is art or type.

## Kenney — sound effects

- Packs: Interface Sounds, Impact Sounds, Sci-Fi Sounds
- Source: https://kenney.nl/  (obtained via community mirrors of the same
  CC0 packs: Calinou/kenney-interface-sounds,
  Boyquotes/kenney-impact-sounds-for-godot,
  Boyquotes/kenney-sci-fi-sounds-for-godot)
- License: **CC0 1.0** — attribution not required, retained as a courtesy.

## Menu music

- `menu.mp3` — freesound.org user **benderhover**, "retro game beat" (689169)
- Obtained via the SoundSafari/CC0-1.0-Music aggregation on GitHub, which is
  published under **CC0 1.0**. The track carries its original freesound ID,
  so provenance can be checked at the source.
- Note: that repository is a third-party aggregation. Its CC0 claim is only as
  good as the aggregator's diligence — verify the track at freesound.org
  before any commercial release.


## No longer used

- **"retro-electro"** by freesound.org user theojt (569777, CC0): the fighting
  music until the game got its own.
- **Kenney — Tiny Dungeon** (CC0): every actor, prop and floor tile until they
  were redrawn. Source: https://kenney.nl/assets/tiny-dungeon
- **Kenney — Topdown Shooter** (CC0): the sprites before that.
- **game-icons.net** (CC BY 3.0): the weapon and item icons. This one carried a
  real attribution *requirement*, which no longer applies because none of the
  art remains. If any of it is reintroduced, the credit must come back with it.
- **PixelLab.ai**: the six characters were briefly generated
  (`tests/generate_characters.sh` records the prompts) before being drawn.
  Nothing generated ships, so their vendor terms no longer bear on the build.
