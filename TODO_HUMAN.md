# Tasks only the human can do

These can't be done from a headless coding session. Tick them off as
you complete them.

## Phase 0 — setup

- [ ] Open Godot 4, open this project once so `.godot/` and import
      metadata get generated. The SG Physics 2D GDExtension should
      load automatically (no plugin-enable step needed for
      GDExtensions). If you see "Could not open library" errors for
      `libsgphysics2d.*`, double-check you opened with Godot 4.1+.
      (Headless import + script parse + 30-tick scene run already
      verified clean in CI; if something breaks in the editor it's
      almost certainly platform-specific.)
- [ ] **Mac / ARM users**: upstream v1.0.0-alpha13 only ships
      Linux + Windows x86_64 binaries. To build the macOS dylib or
      ARM .so, clone https://gitlab.com/snopek-games/sg-physics-2d
      and run `scons platform=macos target=template_debug` (or
      release). Drop the resulting library into
      `addons/sg-physics-2d/lib/` and add a matching line to
      `addons/sg-physics-2d/sg-physics-2d.gdextension` under
      `[libraries]`.
- [ ] Install **Godot Rollback Netcode** (Snopek) via AssetLib →
      `addons/godot-rollback-netcode/`. Enable it. (Wiring waits for
      Phase 5; just having it present catches API drift early.)

## Phase 0 — content

- [ ] Fill in `docs/notes.md` from the reference demo dissection.
      Leave this for yourself, not Claude.

## Playtest

- [ ] Play each fighter against Easy, Medium and Hard. Bots measure
      balance against bots, not whether it is fun or fair for a person.
- [ ] Try parrying a person. 4 frames is tight; the numbers are `PARRY_*` in
      `character_base.gd`. Check that queued presses (`QUEUE_*`) feel helpful
      rather than sluggish.
- [ ] Play with the new stamina rule. Ten attacks to empty, a third of a
      second before it refills (`REGEN_DELAY`), 1.5 seconds to fill.
- [ ] Judge the balance with people. Bots are within 47-53% in every pairing
      (`src/characters/roster.gd`), but they never exploit a trick the way a
      person will.
- [ ] Play two-player with two real gamepads, natively and in a browser.
      Only simulated pads have been tested. Try unplugging one mid-fight.
- [ ] Check that Sky Drop feels dodgeable and poison is not annoying.

## Art

Fighters are animated polygon rigs, one script each in `src/visual/`.

- [ ] For sprite sheets, write a rig that extends `fighter_rig.gd` and
      drives an `AnimatedSprite2D`, then point the fighter's `rig` entry
      in `roster.gd` at it. Nothing else changes.
- [ ] Painted stages: replace any PNG in `assets/stage/` (520x310, top left
      at -20,-20, fighters stand at y = 232 in the image).
- [ ] Listen to the two tunes in `assets/music/`. They were composed in code
      and checked only by measurement, never by ear.
- [ ] Listen to the sound effects in a real fight. They were made in code and
      checked by measurement and tests, never by ear. Tune any that feel wrong
      in `art_src/make_sfx.py`.
