# Claude Code conventions — Mortal Wombat

## Project at a glance

2D platform fighter, Godot 4, GDScript, SG Physics 2D, rollback-ready
from line one. Solo dev project. See `docs/decisions.md` for the seven
locked decisions and `docs/design.md` for mechanics.

## Hard rules (rollback-readiness)

1. Gameplay advances on a fixed 60Hz simulation tick. **Never** use
   `delta` in gameplay logic. `delta` is for visuals/interpolation only.
2. All gameplay collision and movement uses **SG Physics 2D**, not
   Godot's `CharacterBody2D` / `Area2D`.
3. All gameplay randomness goes through `SeededRng`. Never call
   `randf()`, `randi()`, or Godot's `RandomNumberGenerator` in gameplay.
4. **No** `await`, **no** `call_deferred` / `set_deferred`, **no**
   signals in gameplay code. Signals are allowed only in UI and audio.
5. Inputs are sampled once per tick into `InputBuffer`. Gameplay reads
   from the buffer; never call `Input.is_action_*` mid-simulation.
6. Use SG fixed-point types for gameplay positions/velocities. Floats
   are fine for purely visual interpolation.

## Code style

- Static typing everywhere: `var x: int = 0`, never `var x = 0`.
  Function signatures fully typed including return type.
- snake_case for files, variables, functions. PascalCase for classes
  and `class_name` declarations.
- Gameplay scripts attach to `Node`, `Resource`, or `SG*` nodes
  (`SGFixedNode2D`, `SGCharacterBody2D`, `SGStaticBody2D`,
  `SGArea2D`). Never inherit plain `Node2D` / `Sprite2D` for gameplay
  — the floating-point transform on those is not deterministic.
  Visuals (sprites, labels, particles) live as children of the
  gameplay node; SG nodes update their float transform from the
  fixed transform automatically.
- One class per file. File name matches the class.

## Commits

- One logical change per commit.
- Prefix messages with the phase tag: `[P0]` for foundation,
  `[P1]` for Phase 1 prototype work, etc.
- Example: `[P1] add hitbox resource with damage and angle fields`.

## Workflow

- When something requires a human (addon install via AssetLib, opening
  Godot, drawing art, playtest feel), append it to `TODO_HUMAN.md`
  rather than faking it.
- Update this file when a non-obvious decision is made, with the why.

## Non-obvious choices recorded so far

- **SG Physics 2D** is installed from the upstream GitLab release zip
  (v1.0.0-alpha13 godot4-gdextension), committed into
  `addons/sg-physics-2d/` with Linux + Windows x86_64 binaries.
  macOS / ARM binaries are not shipped by upstream; if a target build
  needs them, compile from source. `addons/godot-rollback-netcode/`
  remains a `.gitkeep` until Phase 5.
- All gameplay collision/movement uses the SG types: `SGFixedNode2D`,
  `SGCharacterBody2D`, `SGStaticBody2D`, `SGArea2D`,
  `SGRectangleShape2D`, with `SGFixedVector2` / `SGFixed` for math.
- **Each human slot has an input source** (`FightManager.sources`): ANY
  for playing alone, or KEYBOARD / a pad's device id in two-player.
  `InputBuffer.sample()` looks up the shared `InputMap` layout on that
  device, because Input actions cannot say which pad was pressed.
- In two-player the restart button pauses instead, and losing a pad pauses.
- Knockback numbers are placeholders for Phase 4+ tuning; the formula
  shape is locked. `Knockback` evaluates it in exact integer 1/1000ths,
  so it equals the spec with no floats. Fighter weight scales launch
  speed afterwards and never touches the formula or hitstun.
- **The sim is all ints and never touches visuals.** `character_base`
  spawns, draws and animates nothing. Rigs, HUD and FX read its state
  each render frame and spot events by comparing counters
  (`hits_taken`, `attacks_started`, `falls`). Keep that one-way, so a
  rollback resim cannot replay effects.
- **Inputs are one packed int per tick** (`InputBits`). Press edges are
  derived from the buffer rather than stored.
- **Bots are just another input source.** `BotBrain.think()` returns
  `InputBits`, sees the opponent through a reaction-delay buffer and has
  its own `SeededRng`, so it never shifts the crit sequence. Difficulty
  must stay in the tables at the top, never in stats.
- **Adding a fighter** = an entry in `roster.gd` plus a rig script in
  `src/visual/`. No scene needed.
- Fighters are on physics layer 2 and collide only with the stage (layer
  1). `FightManager._separate` nudges overlapping grounded fighters
  apart; body-blocking let them wedge or stand on each other.
- **KOs come from health, not ring-outs.** The formula's
  `damage_percent` is now percent of health lost (`hurt_pct()`). Combo
  stun decay in `character_base` exists because walls allow corner
  infinites; the tests mash each fighter in the corner to check.
- Sky drop runs on its own phases (`SkyPhase`), not `startup`/`total`.
  `hittable()` is the single place that says who can be hit.
- Hits for a tick are all decided before any is applied, otherwise slot
  0 wins every trade.
- **Habitats** are backdrops only (`src/visual/habitat.gd`); every place
  shares the same floor and walls, so stage choice never affects a fight.
  Four are painted by `art_src/make_habitats.py` (needs Pillow). The High
  Country one is baked: edit `art_src/stage_source.tscn`, then run
  `art_src/bake_stage.gd`. Collision (floor and two side walls) lives in
  `test_stage.tscn`.
- **Menus**: `game_menu.gd` decides which page shows; each page extends
  `menu_page.gd`, which owns input, mouse and the road-sign drawing. Pausing
  is `get_tree().paused`; the menu runs always. `Settings` is presentation
  only and must never reach the sim.
- **Music** (`src/audio/music.gd`) watches `in_fight` and picks the tune; the
  sim knows nothing of it. Tunes are generated by `art_src/make_music.py`.
  The repo and site are public, so only commit music we own. A player's own
  track stays on their device: browser storage on the web, `user://music`
  natively.
- **Sound effects** (`src/audio/sfx.gd`) watch the fighters after each tick,
  the same one-way way as the rigs. Each attack has a `_miss` and a `_hit`
  sound, chosen from the move's `anim` in `family()`; a new `anim` needs both
  files. They are generated by `art_src/make_sfx.py`.
- **The boomerang** (`src/combat/boomerang.gd`) is sim state owned by its
  thrower, ints only and part of `state_hash()`. `FightManager` moves it and
  lands its hits; `BoomerangView` draws it. `last_hit_move` says what actually
  hit, since a boomerang can land while its owner is mid-kick.
- **Presses go through a queue** in `character_base` (`_queue_press`,
  `_next_press`), so free-state code acts on the queued press, not on
  `pressed`. It is sim state. Sky drop and held block bypass it on purpose.
- **A parry stun is not a hit** (`shoved`): it must not feed the combo
  counter, or combos outlive their limit.
- **Match seeds** are chosen by the menu when a fight starts and handed to
  `start_match`. Tests pass none and get a fixed one.
- Fonts are bitmap-style: use sizes in multiples of 8. Their `.import`
  files are committed because smoothing has to be off.
- **Controls are rebound by editing `InputMap` only** (`KeyBindings`),
  saved to `user://controls.cfg`. Menus read `MenuNav`, whose fixed
  arrows/Enter/Esc keep them usable under any layout. Add new player
  actions to `KeyBindings.ACTIONS`.
- **Tests**: `godot --headless -s res://tests/run_tests.gd`. Run them
  after any sim change; the determinism check compares every tick of
  two runs. `-- --bench` times the sim, `-- --ladder N` (0-24) plays quick
  bot matchups. Judge balance with `-- --balance N` (0-20, one pairing each):
  the ladder's ~80 KOs per pairing cannot tell 45% from 55%.
- **Combos stop at `COMBO_MAX` attacks.** Counted per attack, not per hit,
  and across short recoveries, or mashing would dodge the rule.
- **Web build**: when only game files change, `godot --headless
  --export-pack "Web" web/play/index.pck` is enough and needs no export
  templates. Update the `index.pck` size in `web/play/index.html` too.
- **SG teleport gotcha**: `set_fixed_position` at runtime only marks
  the node's transform dirty; the SG physics server's collision rep
  isn't updated until `move_and_slide` (or similar) touches it
  again. Without an explicit `sync_to_physics_engine()` after the
  teleport, the next `move_and_slide` operates from the *old*
  position and drags the visible position right back to where it
  was. `character_base._respawn()` calls
  `sync_to_physics_engine()` for this reason.
- **Turning round** is per body part (`RigPart.yaw`): head first, tail last,
  and nothing gets narrower than `min_width`. Never flip the whole rig with
  `scale.x`; it collapses to a sliver and flips the lean in one frame.
- **Visual FX** are drawn by one pooled node, `FxLayer`. They use
  `delta` and floats, which is fine because nothing in the sim reads
  them. Variation is index-derived so `SeededRng` stays gameplay-only.
- **Refer to other scripts through `preload()` consts, not bare
  `class_name`s.** On a fresh checkout Godot 4.2 has no global class
  cache yet and bare names fail to parse.
- **Headless screenshot workflow**: attach a throwaway script under
  `tools/` that calls `Input.action_press()` per tick and saves
  `get_viewport().get_texture().get_image()` to `user://shots/`, run
  under `xvfb-run godot --rendering-driver opengl3`. The
  `user://shots/` directory must exist first. Delete `tools/` before
  committing.
