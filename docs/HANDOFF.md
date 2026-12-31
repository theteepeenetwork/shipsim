# Handoff: where things stand

31 December 2026. For ChatGPT, which reviews the design, and Claude, which builds it. Start here, then read [the brief](redesign/redesign-brief.md) and [the plan](redesign/improvement-plan.md) ([with pictures](redesign/improvement-plan.pdf)).

## What is built

- The game: rules, careers, crew, voyages and all, seen at an angle in 3D (Godot 4.8, GDScript, no plugins).
- Three ships of 28, 35 and 42 squares by 20, with up to 3, 4 and 5 decks.
- Rooms of any shape up to 8 by 8, with a door and furniture the player chooses, or a standard room for one click.
- **Milestone 1 of the redesign, started:** a prototype cruise liner round the playable decks. It only shows with `--liner=5` (or 6, or 7), the length for each 1 of width. Pictures are in [shots/liner](shots/liner).

## Decided

- The look is 3D, made entirely in code. Any outside art must be CC0 and listed in `CREDITS.md`. Never trace or copy the reference pictures.
- Old saves do not have to load in the redesigned game. This replaces what the plan says about saves.
- Stop at the end of each milestone for the owner to approve the look, from the running game.

## Not decided: ask the owner

1. **How much of the liner can be built on.** Today it is only the after part, 28 to 42 squares of a ship 100 long. Either each bigger ship opens more of her (recommended; prices and progression then need tuning again), or the forward part stays scenery.
2. **How long she is.** 5:1 is recommended, because rooms appear largest with the whole ship in view. The owner has not confirmed it.

## Left in milestone 1

- Start play closer in: rooms look small with the whole liner in view.
- Put the ship's name back on her side.
- Fix permanent places for stairs, lifts, vents and muster stations.
- Check the helipad, the other follies, the pennants and simple detail against the new shape.
- The sea runs out in the top corner of the longest ships.
- Make the liner the ship, and take the `--liner` switch away.

## Where things are

| File | What |
|---|---|
| `scripts/game.gd` | The rules. They work on a flat grid of 30-pixel squares and know nothing about the view |
| `scripts/iso.gd` | The only way between that grid and the screen. Everything goes through it, clicks included |
| `scripts/ships.gd`, `scripts/decks.gd` | The ships' sizes and decks; the wall between indoors and out, stairs, lifts, finding the way |
| `scripts/ship3d.gd`, `scripts/liner3d.gd` | Drawing the ship; the liner prototype |
| `scripts/pieces3d.gd`, `scripts/kit3d.gd` | The furniture; the shapes everything is made from |
| `scripts/furniture.gd`, `scripts/drafting.gd` | Rules and controls for rooms of the player's own |

The [README](../README.md) lists every file. [decks-plan.md](decks-plan.md) is the log of the decks, ships and rooms work.

## Running it

    godot --path . -- --liner=5
    godot --headless --path . --import            (once, after a fresh download)

## Testing it

    godot --headless --path . -- --autotest --savetest            (add --liner=6 to test with the liner)
    godot --headless --path . -s tests/test_career.gd             (and each other tests/test_*.gd)
    GODOT=/path/to/godot tests/seed_check.sh                      (IDENTICAL means no rule changed)
    godot --path . -- --playtest=rooms --career --silent          (a real window and real mouse clicks)
    godot --path . -- --shot=play --hull=2 --liner=5              (saves a screenshot, shot_play.png)

- Playing and playtests overwrite the autosave. Back up the game's user folder first.
- Playtests move the real mouse pointer, so run them one at a time.
- A script that does not parse can make `--autotest` hang. Check it first with `--check-only -s scripts/name.gd`.

## Working together

**ChatGPT critiques the design and changes no code. Claude builds. The owner decides what is taken up, and merges.**

For a critique:

- Judge the running game: the newest pictures are in [shots/liner](shots/liner). Older folders in `shots` show earlier versions.
- Put it in a GitHub issue, one for each round, most important first.
- For each point: which picture and where in it, what is wrong, what it should look like instead, and which line of the brief it serves.
- Say what works too, so that it is not lost.
- Keep to the milestone in hand. Leave ideas for later ones in a list at the end.

For the build:

- Work on a branch, one coherent change to a commit, and answer each point with a new picture from the same camera.
- Say what was tested and what was not. Change a test only when the rule it checks was meant to change, and list each one.
- Update this file when something here stops being true.
