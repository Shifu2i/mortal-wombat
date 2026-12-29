# Mortal Wombat — design

## Loop

From the title screen, pick a fighter, a rival, a skill level and a place. Hits drain
the opponent's health bar. An empty bar is a KO: they are knocked down, then
get up at full health with one second of invulnerability, and you score.
There is no limit on KOs. R restarts and Esc pauses.

The arena is one flat floor with invisible walls at the screen edges.
Nobody can be launched out.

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
| pause / back  | Esc               | back              |
| debug view    | F3                | —                 |

These are the defaults, set in `project.godot`. Players can change all of
them except Esc, Back and F3 on the Controls page.
Light and heavy attacks aim: 8 directions in the air, with +5 damage, and
high, diagonal or low on the ground.

## Fighters

Numbers live in `src/characters/roster.gd` and are first-pass placeholders.

| Fighter  | Role        | Light   | Heavy      | Special |
|----------|-------------|---------|------------|---------|
| Wombat   | All-rounder | Bite    | Kick       | Barrel Roll: fast ground charge |
| Kangaroo | Fast, light | One-Two | Tail Kick  | Boomer Leap: rising kick, once per airtime, also the recovery |
| Saltie   | Slow, heavy | Snap    | Tail Sweep | Death Roll: ground charge that hits several times |
| Drop Bear | Ambusher   | Claw Swipe | Fang Lunge | Sky Drop: climb out of sight, steer, fall on them |
| Platypus | Hit and run | Bill Jab | Tail Slap  | Venom Spur: lunging kick that poisons |
| Tradie   | Keeps range | Elbow   | Steel Cap  | Boomerang: hits going out and again coming back |
| Doug     | In your face | Bite   | Hair Whip  | Discombobulate: a two-handed clap that swaps left and right |

**Sky Drop.** Untouchable while climbing and hanging. Steer with left and
right, press special again to let go early. A red marker shows where it will
land, and landing leaves the bear open for about a third of a second.

**Boomerang.** The one projectile. Aims in 8 directions, slows to a stop at
about 170 px, then chases its owner home. It can hit once each way, turns
early at a wall or when blocked, and there is only one: no second throw until
it is caught.

**Dizzy.** Discombobulate swaps the victim's left and right for 1.5 seconds,
unless blocked. Stars circle their head.

**Poison.** 1 health every 0.4 seconds for 4.8 seconds. Refreshes rather
than stacking, does nothing if the spur is blocked, and stops at 1 health,
so someone still has to land the last hit.

## Menus

Outback road signs: timber planks, yellow for the selected one. Title,
fighter select, settings, controls, how to play and pause. Keyboard, pad and
mouse all work. Bots spar behind the title. Settings cover fullscreen,
screen shake, hit flashes and weather, and are saved.

## Two players

"Two players" on the title screen. Each person presses a button on their own
gamepad to join; one of them may use the keyboard. Both pick a fighter at the
same time and the fight starts when both are ready. Start pauses rather than
restarts, and an unplugged gamepad pauses the fight until it, or another, is
connected. Both players share one button layout.

## Music

One tune for the menus, another for fights. Settings has a volume slider, a
mute switch and "Your own track", which adds a file from the player's device.
"Music track" picks one tune for everywhere, or Auto: the menu tune in menus,
and in fights their own track first, then every other fight.

## Sound effects

Every attack sounds different when it misses and when it lands: teeth clack on
nothing or crunch, claws swish or rip, and so on. A hit cuts the swing sound
short. Blocks, shield breaks, crits, KOs, footsteps, jumps, landings, bodies
hitting the floor and wall slams have their own. Heavier animals sound deeper.

## Habitats

| Place        | Home of   |
|--------------|-----------|
| High Country | Wombat    |
| Outback      | Kangaroo  |
| Billabong    | Saltie    |
| Gum Forest   | Drop Bear |
| Fern Creek   | Platypus  |
| Worksite     | Tradie    |
| Lounge Room  | Doug      |

Fights default to the rival's home; "Place" overrides
it. Scenery only, the arena is identical everywhere.

## Wall bounce

A launched fighter who hits a side wall rebounds at 45% speed with a small
hop. Walking or rolling into a wall just stops.

## Combos

A combo is attacks landed with less than 0.4 seconds between them. It ends
at four: the victim becomes untouchable until they have recovered and had
0.7 seconds to get away. An attack that hits several times, like Death Roll,
counts once. Within a combo each extra hit also stuns for 30% less.

## Balance

Bots of equal skill, seven fighters, about 360 KOs per pairing: every pairing
falls between 47% and 53%. Re-measure with `-- --balance N` after touching
`roster.gd`.

## Stamina

One meter for attacking and blocking. Every attack costs a tenth of it, so ten
in a row empties it and further presses do nothing. It starts refilling a
third of a second after the attack buttons are last pressed and takes 1.5
seconds to fill. Pressing attack, even with nothing left, restarts that wait.

## Block and parry

Up on the tick it is pressed, on the ground, and it interrupts the recovery of
your own attack. Takes a quarter of the damage and a fifth of the knockback;
projectiles do no damage at all. Stamina drains while held and with each hit
absorbed. An empty meter breaks the shield and locks it for 1.5 seconds.

A hit landing in the first 4 frames of a block is parried: no damage, and the
attacker is shoved back with 3 frames of stun. A parried projectile just goes
home. The block has to have been down for a third of a second first, so
tapping it repeatedly does not work.

## Input queue

Attack, jump and block presses made while busy (attacking, stunned, blocking)
wait their turn and come out in order, aimed the way you were holding when you
pressed. The last three are kept, for up to a second. A jump or roll pressed
just before landing waits for the ground.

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

`damage_percent` is the share of their health the victim has lost, AFTER
the hit. So launches grow as a fighter gets hurt, up to 100.

Launch speed in px/tick is `launch_speed / 18`, divided by fighter weight.
