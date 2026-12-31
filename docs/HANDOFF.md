# Handoff: where things stand

31 December 2026. For ChatGPT, which reviews the design, and Claude, which builds it. Start here, then read [the brief](redesign/redesign-brief.md) and [the plan](redesign/improvement-plan.md) ([with pictures](redesign/improvement-plan.pdf)).

## What is built

- The game: rules, careers, crew, voyages and all, seen at an angle in 3D (Godot 4.8, GDScript, no plugins).
- Three ships that share one hull, 70 squares long and 14 across (5:1). The small one can be built on for 40 squares from the stern, the medium for 50 and the large for 60. Forward of that is crew space, never the player's.
- **Every deck is there from the first day**: 3, 4 and 5 of them. The lowest is open. The rest are closed, with blinds down, dust sheets and a rope across the doorways, until the player pays to open them, in port, in order. Opening one changes nothing about her shape.
- Two ways to look at her. On a deck, everything above it is lifted off from bow to stern. From outside (the Ship button, or F) nothing is cut away. A closed deck can be looked at too.
- Rooms of any shape up to 8 by 8, with a door and furniture the player chooses, or a standard room for one click.
- **Milestone 1 of the redesign, the ship approved, the rest still to do:** she is on the branch `narrow`, which the owner has yet to merge. Pictures are in [shots/decks](shots/decks). The branch `main` still has the 20-wide ship with the liner as scenery round it, in [shots/liner](shots/liner).

## Decided

- The look is 3D, made entirely in code. Any outside art must be CC0 and listed in `CREDITS.md`. Never trace or copy the reference pictures.
- Old saves do not have to load in the redesigned game. This replaces what the plan says about saves.
- The ship is 14 squares by 70, one hull for all three sizes, with every deck aboard from the start and opened as the player pays. Approved by the owner on 31 December 2026.
- Stop at the end of each milestone for the owner to approve the look, from the running game.

## Not decided: ask the owner

1. **Whether an open deck should cost something to run.** See below: today opening one is a single payment.

## Answer to the proposal on decks, ship classes and dry dock (31 December)

| Proposal | Answer |
|---|---|
| Complete ships, with decks opened as you pay | **Built.** The rules already kept one number, how many decks there are, with every deck's place fixed. That number now means how many are open. Prices are the same, and a seeded career ends on the same dollar |
| Deck existence, visibility and use kept apart | **Built.** `most_decks()` and `on_ship()` say what exists, `decks` and `is_deck()` what is open, `view_deck` and `outside` what is on the screen |
| Whole-ship view, and cutaways that take the forward superstructure too | **Built.** It also did away with the tower that stood alone on the large ship |
| Looking must not change the simulation | **Tested.** `FIDGET=--fidget tests/seed_check.sh` changes the view every step, and the cruises come out identical |
| Ready-made structural modules in dry dock | **Advise against.** With every deck there from the start they would sell the same space twice, and an inserted section would move the squares that rooms, stairs and lifts are kept by |
| Several ship classes, each with its own hull | **Later.** Everything aboard comes across to a bigger ship because all three share a hull. A class with another footprint needs a rule for what happens to the rooms, or has to be a second ship rather than a replacement |
| Expansion must not pay automatically | **Agreed, not built.** An open deck has no running cost yet. It belongs with the price tuning below, because the forecast, the Purser's advice and the career all have to know of it |
| Small ships worth keeping | **Not true yet.** The Purser always leads on to the next ship |

## Left in milestone 1

- Start play closer in: rooms are still small with the whole ship in view.
- Permanent places for stairs, lifts, vents and muster stations. Shafts already line up from deck to deck, but the player chooses where they go.
- Look at the helipad, barge, orchestra and pennants on the new shape. They have been moved but not judged.
- Her name is on her side near the bow, but only legible close up.
- Tune prices: a captain who follows the Purser's advice ends 35 cruises with about twice the money he had on the 20-wide ship, and puts off buying the next ship.

## Where things are

| File | What |
|---|---|
| `scripts/game.gd` | The rules. They work on a flat grid of 30-pixel squares and know nothing about the view |
| `scripts/iso.gd` | The only way between that grid and the screen. Everything goes through it, clicks included |
| `scripts/ships.gd`, `scripts/decks.gd` | The ships' sizes and decks; the wall between indoors and out, stairs, lifts, finding the way |
| `scripts/ship3d.gd`, `scripts/liner3d.gd` | Drawing the decks; the hull, superstructure and bow round them |
| `scripts/pieces3d.gd`, `scripts/kit3d.gd` | The furniture; the shapes everything is made from |
| `scripts/furniture.gd`, `scripts/drafting.gd` | Rules and controls for rooms of the player's own |

The [README](../README.md) lists every file. [decks-plan.md](decks-plan.md) is the log of the decks, ships and rooms work.

## Running it

    godot --path .
    godot --headless --path . --import            (once, after a fresh download)

## Testing it

    godot --headless --path . -- --autotest --savetest
    godot --headless --path . -s tests/test_career.gd             (and each other tests/test_*.gd)
    GODOT=/path/to/godot tests/seed_check.sh                      (IDENTICAL means no rule changed; FIDGET=--fidget as well keeps the view moving)
    godot --path . -- --playtest=rooms --career --silent          (a real window and real mouse clicks)
    godot --path . -- --shot=play --hull=2              (add --outside, --deck=1 for the second, --open=3 for three open; saves a screenshot, shot_play.png)

- This ship keeps its saves in files of its own (`liner_1.json` and so on), so saves from the 20-wide ships are neither loaded nor overwritten.
- Playing and playtests overwrite the autosave. Back up the game's user folder first.
- Playtests move the real mouse pointer, so run them one at a time.
- A script that does not parse can make `--autotest` hang. Check it first with `--check-only -s scripts/name.gd`.

## Working together

**ChatGPT critiques the design and changes no code. Claude builds. The owner decides what is taken up, and merges.**

For a critique:

- Judge the running game: the newest pictures are in [shots/decks](shots/decks). Older folders in `shots` show earlier versions.
- Put it in a GitHub issue, one for each round, most important first.
- For each point: which picture and where in it, what is wrong, what it should look like instead, and which line of the brief it serves.
- Say what works too, so that it is not lost.
- Keep to the milestone in hand. Leave ideas for later ones in a list at the end.

For the build:

- Work on a branch, one coherent change to a commit, and answer each point with a new picture from the same camera.
- Say what was tested and what was not. Change a test only when the rule it checks was meant to change, and list each one.
- Update this file when something here stops being true.
