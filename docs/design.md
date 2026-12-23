# Mortal Wombat — design

## Loop

Pick a fighter, a rival and a skill level on the start screen. Hits raise
your opponent's percentage, and a higher percentage means they fly
further. Leaving the blast zone is a KO: you respawn at 0% with one second
of invulnerability. Respawns are unlimited. R restarts, Esc goes back to
the start screen.

## Controls

| Action        | Keyboard          | Gamepad           |
|---------------|-------------------|-------------------|
| move / aim    | WASD, arrows      | left stick / dpad |
| jump (double) | Space             | south face button |
| light attack  | J                 | west face button  |
| heavy attack  | I                 | north face button |
| special       | U                 | left shoulder     |
| block         | K (hold, on ground) | right shoulder  |
| restart       | R                 | start             |
| start screen  | Esc               | back              |
| debug view    | F3                | —                 |

These are the defaults, set in `project.godot`. Players can change all of
them except Esc, Back and F3 under "Change controls" on the start screen.
In the air, light and heavy attacks aim
in 8 directions and deal +5 damage.

## Fighters

Numbers live in `src/characters/roster.gd` and are first-pass placeholders.

| Fighter  | Role        | Light   | Heavy      | Special |
|----------|-------------|---------|------------|---------|
| Wombat   | All-rounder | Bite    | Kick       | Barrel Roll: fast ground charge |
| Kangaroo | Fast, light | One-Two | Tail Kick  | Boomer Leap: rising kick, once per airtime, also the recovery |
| Saltie   | Slow, heavy | Snap    | Tail Sweep | Death Roll: ground charge that hits several times |

## Block

Takes a quarter of the damage and a fifth of the knockback. Stamina drains
while held and with each hit absorbed. An empty meter breaks the shield and
locks it for 1.5 seconds.

## Crits

Each hit has a 1 in 20 chance of double damage, rolled from `SeededRng`.

## Bots

Dummy stands still. Easy, Medium and Hard differ only in reaction delay
(24 / 14 / 7 ticks), how often they block and how often they commit. They
use the same moves, stats and inputs as a player.

## Knockback formula

Exactly as specified:

```
launch_speed = (damage_percent * 0.1 + damage_percent * base_damage * 0.05)
               * knockback_scale + base_knockback
launch_angle = hitbox.angle  # degrees, measured from +x axis
hitstun_frames = floor(launch_speed * 0.4)
```

`damage_percent` is the victim's percentage AFTER the hit's damage is
added.

Launch speed in px/tick is `launch_speed / 20`, divided by fighter weight.

## KO

The blast zone extends 80 px past the 480x270 view on every side.
