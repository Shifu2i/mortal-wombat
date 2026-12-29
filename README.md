# Mortal Wombat

A 2D fighting game with Australian animals, a tradie and Doug, made in Godot 4.

![Gameplay](web/preview.gif)

**[Play in your browser](https://mortal-wombat-git-main-shifu2is-projects.vercel.app/play/)**

## Fighters

| Fighter   | Style                  | Special |
|-----------|------------------------|---------|
| Wombat    | All-rounder            | Barrel Roll: charges along the ground |
| Kangaroo  | Fast and floaty        | Boomer Leap: rising kick |
| Saltie    | Slow heavyweight       | Death Roll: hits several times |
| Drop Bear | Ambusher               | Sky Drop: climbs out of sight, lands on you |
| Platypus  | Hit and run            | Venom Spur: poisons on hit |
| Tradie    | Keeps his distance     | Boomerang: hits on the way out and back |
| Doug      | In your face           | Discombobulate: swaps your left and right |

Each has a home habitat. Fight an Easy, Medium or Hard bot, or
a friend on a second gamepad.

## Default controls

| Action                   | Keyboard    | Gamepad     |
|--------------------------|-------------|-------------|
| Move, aim attacks       | WASD/arrows | Stick/D-pad |
| Jump (twice)             | Space       | A           |
| Light, heavy, special    | J, I, U     | X, Y, LB    |
| Block                    | K           | RB          |
| Restart, pause           | R, Esc      | Start, Back |

All but pause can be changed in the game.

## Running it

Open the folder in Godot 4.2 or newer and press F5. Linux and Windows
(x86_64) work as is; macOS needs the physics add-on built from source, see
`TODO_HUMAN.md`.

Tests: `godot --headless -s res://tests/run_tests.gd`

The simulation is deterministic and integer-only, ready for rollback
netcode. Rules and numbers are in `docs/design.md`.

## Licence

Closed source, see `LICENSE`. Third-party parts keep their own licences: SG
Physics 2D (MIT) and the fonts in `assets/fonts/` (SIL Open Font License).
