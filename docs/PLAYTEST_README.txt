RIFTBOUND SURVIVORS  -  playtest build
======================================

Run RiftboundSurvivors.exe. Nothing to install, no dependencies.

Windows will probably warn you
------------------------------
The first launch may show "Windows protected your PC" (SmartScreen). That is
because the file is not code-signed, not because anything is wrong with it.
Click "More info" then "Run anyway".

Controls
--------
Everything is listed in-game under Settings > Controls, for whichever device
you are holding. The short version:

  WASD / arrows     move (that is the only thing you control)
  Shift / Space     Dash - nothing can hit you during it
  E                 Stomp - jump, land, throw back everything near you
  1-4               pick a level-up reward, or buy that market offer
  L                 keep the offer you are on (it survives rerolls)
  R                 new stock at the market
  Space             start the next wave
  Escape            pause
  F11 / Alt+Enter   fullscreen
  Mouse             works everywhere; menus also take arrows + Enter

Controller works everywhere too, and the on-screen prompts switch to it the
moment you pick one up. On a PlayStation pad: Cross selects, Circle goes back,
Square dashes (and keeps an offer), Triangle stomps (and gets new stock),
R1 starts the next wave, Options pauses.

Co-op
-----
TWO PLAYERS on the title screen opens a join screen. Hold Space or Cross to join --
whoever holds it first is player one. Any two devices work: two controllers, or
a controller and the keyboard. Each player picks their own survivor and starting
weapon, and gets their own half of the market and level-up screens. The arena is
shared. You only lose when both of you are down; if one survives the wave, the
other comes back for the next one. While you are down you still get a share of
the coins your partner picks up.

Settings
--------
Window mode, resolution, quality, and a frame-rate cap. **If it stutters, try
Effects: Low** -- it cuts the things that pile up with the crowd. Show FPS puts
a counter in the top-left corner.

How it works
------------
Weapons fire themselves at whatever is nearest. You only move. Each wave is a
timed fight; clear it and the shop opens, which is where the run actually gets
built. A run is 20 waves, with a boss every fifth.
Seven times a run the road forks: the main road is an ordinary wave, the other
two are harder in one way and pay better in another. Winning unlocks the next
danger level (there are 6).

Weapons belong to families (GUNNER, MAGIC, HEAVY, QUICK, BLOODY). Holding two
or more of a family pays an escalating bonus - most of them cost you something
too.

Two of the same weapon at the same tier can be merged into one of the next tier
up, using the MERGE button on the weapon slot in the shop. This does not
happen by itself: two barrels firing now, or one weapon that hits much harder,
is a real choice. A full rack refuses a purchase rather than merging for you --
combine a pair to free the slot.

Slimes are earned, not bought. Each locked one is behind an achievement,
and the camp tells you which.

What would help most
--------------------
1. Which wave you died on, and what killed you.
2. Do waves 1-5 feel busy enough, and do waves 8-12 feel like a wall?
3. There are four bosses, on waves 5, 10, 15 and 20. Can you read what each one
   is about to do, or is it just noise?
4. Did you ever feel unkillable? Standing still in a crowd should kill you.
5. If it stutters: turn on Show FPS and say what the number is, and whether
   Effects: Low changes it. Those are two different problems.
6. Anything that looked or sounded wrong.

Your progress (coins, unlocks, settings, volumes) is saved to
  %APPDATA%\Godot\app_userdata\Riftbound Survivors\
Delete that folder to start completely fresh.

Copyright (C) 2026 Mohamed Ali. Free software under the GNU GPL v3; the source
is at https://github.com/notAnKy/riftbound-survivors

Every image and the fighting music were made for the game and are original. The
sound effects and menu music are CC0 - see assets/ATTRIBUTION.md in the source.
This game uses Godot Engine, available under the MIT license at
https://godotengine.org/license
