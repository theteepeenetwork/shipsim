# Handoff: where things stand

2 January 2027. For ChatGPT, which reviews the design, and Claude, which builds it. Start here, then read [the brief](redesign/redesign-brief.md) and [the plan](redesign/improvement-plan.md) ([with pictures](redesign/improvement-plan.pdf)).

## What is built

- The game: rules, careers, crew, voyages and all, seen at an angle in 3D (Godot 4.8, GDScript, no plugins).
- Three classes of ship, each with her own hull, all about 5:1: small 14 squares across and 70 long, medium 18 by 90, large 22 by 110. They can be built on for 40, 60 and 76 squares from the stern. Forward of that is crew space, never the player's.
- **Every deck is there from the first day**: 3, 4 and 5 of them. The lowest is open. The rest are closed, with blinds down, dust sheets and a rope across the doorways, until the player pays to open them, in port, in order. Opening one changes nothing about her shape.
- Two ways to look at her. On a deck, everything above it is lifted off from bow to stern. From outside (the Ship button, or F) nothing is cut away. A closed deck can be looked at too.
- Rooms of any shape up to 8 by 8, with a door and furniture the player chooses, or a standard room for one click.
- A game opens close in, on the after end of the deck in hand, and goes back there from the outside view.
- **Stairs and lifts have permanent places**: brass-framed plates in the deck, in the same squares on every deck, which nothing can be built over. A click near one means that one. Muster stations are marked along the boat deck, and the ventilators stand on the roof over the stairwells.
- **Milestone 1 of the redesign, the ship: approved by the owner on 31 December 2026.** Pictures in [shots/milestone1](shots/milestone1).
- **Milestone 2, walls and rooms: approved by the owner on 31 December 2026.** Pictures in [shots/milestone2](shots/milestone2).
- **Milestone 3, several decks: nothing left to build.** Checked against the brief below.
- **Milestone 4, cabins: approved by the owner on 31 December 2026.** Pictures in [shots/milestone4](shots/milestone4).
- **Milestone 5, ocean and port: approved by the owner on 31 December 2026.** Pictures in [shots/milestone5](shots/milestone5).
- **Milestone 6, the interface: approved by the owner on 31 December 2026.** It was the last one. Pictures in [shots/milestone6](shots/milestone6). All of this is on `main`, brought up to date with the branch `narrow` on 31 December 2026 at the owner's word. New work goes on `narrow` first. The older 20-wide ship, with the liner as scenery round it, is in [shots/liner](shots/liner).

## Decided

- The look is 3D, made entirely in code. Any outside art must be CC0 and listed in `CREDITS.md`. Never trace or copy the reference pictures.
- Old saves do not have to load in the redesigned game. This replaces what the plan says about saves.
- The ship is 14 squares by 70 (since 2 January 2027 that is the small one: each class has her own hull), with every deck aboard from the start and opened as the player pays. Approved by the owner on 31 December 2026.
- Stop at the end of each milestone for the owner to approve the look, from the running game.

## A hull for each class: stage 3 of the plan, waiting for approval

Pictures in [shots/hulls](shots/hulls).

| Class | Across | Long | Built on, from the stern | Room strips |
|---|---|---|---|---|
| Small | 14 | 70 | 40 | 3 deep |
| Medium | 18 | 90 | 60 (was 50) | 5 deep |
| Large | 22 | 110 | 76 (was 60) | 7 deep |

- The cabins, the passages by the rails, the two-wide way down the middle, the stairwells, the gangways, the name on her side, the ropes and the pier all follow her size. No rule, price or lifeboat cap changed.
- **A ship you already own keeps the hull she was built on**, 14 across, and Cruise > Fleet says "old hull". Only ships bought from now on are wider.
- **Speed**, 200 aboard at 4x: 95 frames a second on the large hull, 135 on the old one.
- **Careers**, six of 45 cruises: the medium ship at cruise 26 to 38 and the large at 41 to 45, as before. Over the last ten cruises the medium earns the same. The captains who reached the large ship earn about a quarter less, because everybody walks further and there is nothing yet to fill the deck with. Six careers is a small sample.
- The 200-bed test ship, built to a plan drawn for the old hull, rates 46 to 50% on her maiden cruise against 55%. She is crammed into the after half of a much bigger deck.

Test ships keep the old hull unless `--hulls` is given, so the seed check is identical. Found on the way: since the fleet, the 200-bed test ship had carried 80, because her lifeboats were counted before her class. That was the test ship, not the game, and it is mended. Test changed: `playtester_ships.gd` (the medium ship's length). New test: FLEET HULLS in `fleet_tests.gd`.

## The fleet: stage 2 of the plan, approved on 2 January 2027

Picture in [shots/fleet](shots/fleet). The owner chose, on 2 January 2027, to sail one ship while captains sail the rest.

- **Buying a ship adds a ship.** Cruise > Fleet lists every ship you own and sells small, medium and large ones for $15,000, $30,000 and $120,000, up to six in all. She comes bare, with one deck open and no crew; fitting her out takes about $15,000 more. Nothing moves across any more, and Dry Dock no longer sells a New Ship.
- **Take command** of any of them, in port. Each has her own decks, rooms, crew, stores, prices, route, refits, follies, stars and reputation. Money, goals, berthing rights, pennants and the people on the quay are the company's. Crew change ships through shore leave: send them ashore from one and call them back on another.
- **The others sail the days you sail.** A captain makes what the game's own forecast says she would, on the rooms, crew, prices and route you left her, give or take a tenth, and keeps a tenth of it. About one cruise in seven something goes wrong and costs her 30%. Her reputation moves, and her route goes stale, as yours does. He will not sail at a loss, or without cabins, a Check-in or a steward: she stays in port and costs nothing. The report has a line for it.
- **Each class has its own lifeboats:** 80 seats on the small ship, 150 on the medium and 200 on the large. Before, the small one could carry 200, so nobody needed another.
- **In port the quay never runs out.** There are always at least three of every job to hire. Before, a second ship could not be crewed: the owner found it 19 stewards short with nobody left to take on.
- **The Purser** advises a second ship when this one is full, and prices her with her fitting out.

Measured with six careers of 45 cruises who follow the Purser: the medium ship came at cruise 18 to 28, and the large one 16 cruises later on average (34 to 45). Under her captain the small ship usually made $6,000 to $10,000 a cruise, where her owner had been making $8,000 to $14,000, and the medium about $20,000.

**Not modelled, on purpose:** what happens aboard a captain's ship. The crew earn service, but no room wears out and no stores leave her hold while you are away; the forecast's running costs stand in for both. A commission you have accepted, and a Season, wait for you on the ship that took them; with a commission waiting she stays in port.

**Not run: the seven mouse playtests**, since before the balconies. The one for ships was rewritten for the fleet and has not been run yet.

New: `fleet.gd`, `fleet_panel.gd`, `fleet_tests.gd`. Tests changed, each because the New Ship refit is gone or a button became narrower for a tenth on the shelf: `decks_tests.gd`, `season_tests.gd`, `selftests.gd` (one caption), `tests/test_refit.gd`, `test_savegame.gd`, `test_guide.gd`, `test_advice.gd`, `playtester_ships.gd`, `playtester_advice.gd`, `playtester_voyage.gd`. The seed check is identical.

## Ports that matter: stage 1 of the plan, approved on 2 January 2027

Picture in [shots/ports](shots/ports).

- **Every kind of passenger loves some ports and would rather not see others.** It moves their mood the morning she calls (5 points up, 6 down), more or fewer of them book a cruise that goes there, and a passenger's card says which.
- **Every port leaves its mark on the ship**, on the day of the call and the day after. Sand from Flip-Flop Cay dirties rooms, Sangria Sands fills the Bar and brings back singers, Crumblios sends them to their cabins footsore, and so on for all eleven. The tannoy says so on arrival and the ship's card keeps it up.
- **A route goes stale.** From the third cruise running to one port, bookings drop 5% a cruise, to 20% at worst. A rest cures it. A port she has never called at brings 10% more.
- **The chart says all this before you choose**: who loves the port and who does not, what it does afterwards, who would book, how many would be pleased to be there, and the profit against the last route.

Measured on ten routes, four seeds of three cruises each, with the effects off and on. A good match gains (Scaffoldia $7,399 to $8,541) and a poor one costs (Longjohn Inlet $8,889 to $7,345, Flip-Flop Cay $5,658 to $3,579). Over all ten it takes about 5% off the profit. Standard errors are $250 to $1,050, so the smaller differences are chance.

The first version (b857647) had a fault: a stale route lowers bookings, the Purser took that to mean there was no custom for more beds, and a captain who did as he was told stopped growing at 28 beds. He now judges beds as if the route were rested, and when it is stale he names a port that is not. Six test careers of 24 cruises climb again: 80 seats at cruise 8 to 14 (9 to 11 without the port effects) and 150 at 17 to 24, one of them not by then (15 to 21).

Off under `--autotest` unless `--ports` is given, so the seed check is identical. New: `port_life.gd`, `port_tests.gd`. No existing test was changed.

## Balconies for couples, and shore leave

From the owner's notes after playing, 2 January 2027. Picture in [shots/leave](shots/leave). The rest of those notes are in [fleet-plan.md](fleet-plan.md), in four stages: ports that matter and the fleet (both built, above), then a hull for each class and rooms with prestige (not built).

- **Couples take the balconies first and pay double for them** (it was 60% more, whoever came). A family only ends up on a balcony when there are no couples left, and still pays 60% more. This settles the question of what makes a Balcony worth its space.
- **Shore leave.** In port, the Purser's Office can send anybody ashore on a quarter of their pay. They stay hired, keep their stripes and wage, earn no service, never walk out, and come back when called. They do not count as hands aboard, so a Skeleton Crew season no longer means dismissing people.
- During that season one button cuts the crew to what the card allows, keeping the longest-serving and some of every job. Another calls everybody back. Once the season is over, the homecoming announcement says who is still ashore.
- **The quay refills.** At least four people turn up each time she comes home (it was three), and one for every 20 seats on a bigger ship: ten at 200 seats. Whichever job is short comes first. A full quay (60, it was 40) used to stop changing; now the newcomer who has waited longest makes way.

Measured on a ship with some of every cabin, 16 seeds of three cruises, standard error in brackets: profit $9,106 (283) before and $9,480 (374) after, rating 67 (2) and 69 (1). No more than chance on a ship with four Balconies. A ship with none plays exactly as before: the seed check is identical.

New: `shore_leave.gd`, `leave_tests.gd`, `--select=office:ashore` for the picture. Tests changed, each because the price of a balcony changed: `decks_tests.gd`, `party_tests.gd`, `row_tests.gd`.

## One party to a cabin

From the design review (issue 2), chosen by the owner on 31 December 2026. Pictures in [shots/parties](shots/parties).

- **Nobody shares a cabin with a stranger.** Families, and stags and hens, come by the cabinful and have the four-berth cabins. Everybody else comes as couples. A couple with a four-berth cabin has it to themselves.
- When she is too full for that, two couples who are friends book a cabin between them, so nobody is turned away for want of one. An odd number makes a family or friends of three, or now and then somebody travelling alone.
- A party boards together. After that each of them goes their own way, as before.
- The cabin's card says who booked it and how many beds they have over. A passenger's card says who they are travelling with.
- **What did not change, on purpose:** how many people come, which kinds of cabin sell first, and a fare for each person, not for each cabin. A couple in a four-berth pays two fares. Selling by the cabin would have cost a full ship of Ocean Views up to half her passengers, and every price in the game is set against them.

Measured on 24 seeds of three cruises for each ship, before and after, with the standard error in brackets:

| Ship | Profit before | After | Rating before | After |
|---|---|---|---|---|
| Starter, 16 beds | $995 (103) | $1,035 (107) | 74.0 (1.3) | 74.6 (1.4) |
| Ordinary, 40 beds | $5,306 (278) | $5,445 (262) | 75.8 (1.1) | 75.2 (1.3) |
| Careful, 72 beds | $9,901 (323) | $9,648 (378) | 69.5 (1.1) | 68.9 (1.1) |

Six careers (seeds 1 to 6) had their 200th lifeboat seat by cruise 22 on average, and by cruise 23 now: no more than chance.

Known limitation: on a small ship the types who come least often (high rollers, culture vultures) come slightly more than they book, and pensioners and pinchers slightly less, by under two passengers in a hundred.

New: `parties.gd`, `party_tests.gd`. No existing test was changed. The three reference runs in `tests/baseline` were saved again, because who is aboard has changed and the dice with it.

## After the redesign: rows of cabins, undo, and an honest forecast

Two points from the design review of `main` at ac3fcb6 (issue 2), chosen by the owner on 31 December 2026. Pictures in [shots/cabin-rows](shots/cabin-rows).

- **A row of cabins in one drag.** With any cabin or Suite in hand, hold Shift and drag along the passage. The row shows as see-through cabins with the count and the bill. It closes up to whatever is in the way and carries on past it, and letting go builds it. A row the player cannot pay for is refused whole. Without Shift, a drag still draws a room of the player's own shape. Every cabin is the standard one, all the same way round: none are mirrored.
- **Undo.** Ctrl+Z, Cmd+Z on a Mac, or the button over the Build shelf. All the money back for any room built since she came home, a row in one go, with the corridor that was under it. It stops working once she sails. It leaves alone a room since rearranged or exchanged, and one that won a goal's bonus. It does not cover walls, corridors, stairs, lifts or bulldozing.
- **The forecast's refunds.** It used to set aside half the ordinary fare for each furious passenger, whatever cabin they were in. It now uses what each cabin's guests pay, and the same for the lurgy. On a ship with only Ocean Views, nothing changes. Only the forecast moved, not what anybody pays or gets back.

New: `cabin_row.gd`, `undo.gd`, `row_tests.gd`, `--row=x,y,x,y` for a picture, and a seventh step in `playtester_rooms.gd`. No existing check was changed.

Raised in the same review and **not decided**: a running cost for open decks.

## Milestone 6: the interface

| The brief | What was done |
|---|---|
| Keep the ship dominant, compact controls | The bottom bar is a fifth shorter. Cabins are named only when one is selected |
| A vertical deck selector, on the right | One column down the right-hand edge: decks, zoom, whole ship. It keeps its place, and cards open beside it |
| Standard room previews, thumbnails and selection | Every tile on the Build shelf is one size, with a photograph of the room as it will stand on the deck. The room's card uses the same picture, furniture tiles the same backdrop, and whatever is in hand is teak everywhere |
| Finances, staffing, satisfaction and alerts without crowding | A log down the left lists up to four things that want seeing to and the two goals nearest done. A click goes to whatever settles it, and it folds away. It hides while anything is being built |
| Less glossy blue, the plan's palette | Hull white, navy, teak, steel, and one orange for the main button and for alerts, on every screen |

No rule changed. New: `notices.gd`, `interface_tests.gd`. Tests changed, each because it had the old layout written into it: `advice_tests.gd` (where the Cruise shelf sits), `playtester_voyage.gd` (where the info card starts and the bottom bar begins) and `playtester_ships.gd` (its words only).

Known limitations:

- The plan suggests a cast of advisers. The Purser is still the only one: more would be a new feature.
- The voyage map keeps its own chart colours.

## Milestone 5: ocean and port

| The brief | What was done |
|---|---|
| Subtle waves, not blurry turquoise patches | Two layers of short crests over a long, faint swell. They move, and the smaller layer fades out before it turns to noise from far away |
| Hull foam, restrained reflections, depth colour | A thin line of foam at the hull, the quay and the beach; her side shows darkly in the water beside her; the water is paler near land |
| A wake that follows her speed | None in port. It grows as she leaves, is full at sea and dies away as she comes in |
| Arrival and departure feel different | She now moves: the quay slides away over the first 20 seconds or so of a sea day, and comes up again over the last ones |
| One reusable port | A quay across her stern and a pier along her far side, with a terminal bearing the port's name, a covered way, bollards, mooring ropes, a coach, lorries, supplies, a luggage train that runs up and down, and passengers waiting to board at home |
| Several environments | Three towns behind the same port, by the region each port already had: Caribbean (tropics), Mediterranean (ruins) and Norwegian (fjords) |

- Where the ship is too big to berth, she lies off an island with a jetty, a ladder goes down at her stern and two tenders run to and fro.
- When one port follows another with no day at sea, she comes in over three seconds instead.
- The deck buttons on the left are solid now: they could not be read over the quay.

No rule changed. The drawing asks `harbour.gd` where she is, and that works it out from the day and the time. New: `harbour.gd`, `test_harbour.gd`, and `--when=<day>:<seconds>` for a picture of any moment. Changed: `sea.gdshader` (written again), `ship3d.gd`, `view_buttons.gd`, `test_hooks.gd`. No existing test was changed.

Known limitations:

- **No British port.** No port in the game is in Britain, and adding one is a new destination, not a drawing.
- She backs into her berth, because the gangway is at her stern.
- The sea is flat: rough weather has bigger, whiter crests, but the ship does not roll.

## Milestone 4: cabins

| | Inside | Ocean View | Balcony | Suite |
|---|---|---|---|---|
| Squares | 2 by 3 | 3 by 2 | 4 by 2 | 6 by 2 |
| Price | $1,000 | $1,500 | $2,400 | $4,000 |
| Running cost a day | $20 | $30 | $40 | $60 |
| Sleeps | 4, in two bunks | 4, a double and a bunk | 2 | 2 |
| Fare | 20% less | ordinary | 60% more | 2.5 times |
| Mood on arrival | 3 points lower | ordinary | 5 points higher | as before: hard to please |
| Where | anywhere indoors | the ship's side | the ship's side | the ship's side |

- Every cabin has a door, a washroom behind a low partition, a wardrobe and beds of its own. The bedding is white and navy, not a different colour for each bed.
- The three with a view must have the sea behind them and the door on the passage side. The build ghost says so in words when they do not.
- A balcony is a strip of the cabin itself, outside a glass door, with chairs. It also shows on the outside of the ship, as glass rails, exactly where the cabin is.
- A cabin of the player's own shape keeps the same rules: at least a washroom, no more sleepers than its kind, and on a balcony nothing but chairs.
- The best berths sell first. The number of passengers is worked out as before, so only what they pay and how they start have changed.
- The Ocean View Cabin is the old Cabin Block with the same size, price, beds and fare. The seed check is identical, and of six careers five are the same to the dollar. The sixth goes its own way from cruise 11 and ended with $88,000 instead of $60,000.

The plan's sizes (3 by 4 up to 6 by 6) do not fit: between the ship's side and the passage there are two squares, so cabins run along the side instead of in from it.

Tests changed, each because this milestone changed what it checks:

- `test_guide.gd`: the wording "Cabins: 2 of 4" and "another cabin".
- `furniture_tests.gd`: a big cabin sleeps four at the most (it used to take as many beds as fitted), and one cabin moved to the ship's side.
- `selftests.gd`, `stars_tests.gd`: Suites at the ship's side, six squares apart.
- `decks_tests.gd`: cabins with a view are refused inland and with the door the wrong way.
- `playtester_advice.gd`, `playtester_lategame.gd`: they look for a place for a cabin along the ship's side.
- `season_tests.gd`: the Purser's swap is a Duty Free for a Bar, because a Suite no longer fits where a Bar was.

New: the cabins test in `decks_tests.gd`, which includes the brief's own check (four cabins in a row and a restaurant: every door reached, one partition between neighbours).

## Milestone 3: several decks

| The brief | Where it stands |
|---|---|
| The whole ship, and one deck at a time | Done in milestone 1 |
| Floors above the one in hand hidden | Done |
| Stairs and lifts in line on every deck | Done: permanent places |
| What is on the screen kept apart from what is happening | Done and tested (`FIDGET=--fidget tests/seed_check.sh`) |
| Service lifts | **Not done.** Crew and passengers share the lifts |

## Milestone 2: walls and rooms

| The brief | What was done |
|---|---|
| Full-height rear walls, foreground walls hidden | A far wall stands full height where a passage, the ship's side or the sea is behind it. Near walls are a low edge |
| Adjoining rooms share partitions | One partition on the line between them, cut down so that it hides nobody's bed. Before, each room had its own |
| Doors in real wall openings | A gap in the wall with a wooden frame let into it and a brass strip across the floor. A full wall carries on over the top |
| No plinths, continuous floors | The thick white lip round each room is gone, and its floor runs level into the passage |
| Grid only while building | The checkerboard is a plain carpet, with a darker runner along the passages. The squares show, and rear walls come down, while anything is in the hand |
| Part of the ship | Her far side stands full height with windows in it, also behind rooms built against it, and a bulkhead with a door closes the forward end |

Whoever is in a passage behind a full wall shows over the top of it, and the rest of them shows through it as a faint shade.

No rule changed: the seed check is identical on all three ships. Changed: `ship3d.gd` (`shell_key`, `wall`, `doorway`, `bulwark`, `hidden`), `deck.gdshader`, `ship_view.gd`, `liner3d.gd` (the white rail that ran across the forward squares). New: `behind.gdshader`, and the partitions test in `decks_tests.gd`. No existing test was changed.

Known limitations:

- A wall with another room behind it is never full height, so a row of cabins has low partitions.
- The cards for standard rooms still show a flat plan. That belongs with the interface.

## Not decided: ask the owner

1. **Whether an open deck should cost something to run.** See below: today opening one is a single payment.

## Answer to the proposal on decks, ship classes and dry dock (31 December)

| Proposal | Answer |
|---|---|
| Complete ships, with decks opened as you pay | **Built.** The rules already kept one number, how many decks there are, with every deck's place fixed. That number now means how many are open |
| Deck existence, visibility and use kept apart | **Built.** `most_decks()` and `on_ship()` say what exists, `decks` and `is_deck()` what is open, `view_deck` and `outside` what is on the screen |
| Whole-ship view, and cutaways that take the forward superstructure too | **Built.** It also did away with the tower that stood alone on the large ship |
| Looking must not change the simulation | **Tested.** `FIDGET=--fidget tests/seed_check.sh` changes the view every step, and the cruises come out identical |
| Ready-made structural modules in dry dock | **Advise against.** With every deck there from the start they would sell the same space twice, and an inserted section would move the squares that rooms, stairs and lifts are kept by |
| Several ship classes, each with its own hull | **Next, as stage 3.** The fleet settled what it was waiting for: ships are now added, not replaced. Before, everything aboard came across because all three share a hull. A class with another footprint needs a rule for what happens to the rooms, or has to be a second ship rather than a replacement |
| Expansion must not pay automatically | **Agreed, not built.** An open deck has no running cost yet. The forecast, the Purser's advice and the career would all have to know of it |
| Small ships worth keeping | **Built, with the fleet.** She goes on earning under a captain |

## Known limitations at the end of milestone 1

- The muster stations and ventilators are scenery: there is no drill and nothing to maintain.
- There are no separate service lifts. Crew and passengers share.
- On the terraces, a stairwell that would come out in a doorway is not usable on that deck.
- Her name is on her side near the bow and on the stern, but only legible close up.
- **The bigger ships were not needed to win.** Settled by the fleet: the small ship stops at 80 seats.

## Prices

The third, fourth and fifth decks went from $8,000, $10,000 and $14,000 to $12,000, $15,000 and $20,000, the medium ship from $10,000 to $16,000 and the large from $24,000 to $34,000. The second deck is still $4,000. Six careers each (seeds 1 to 6), averages:

| | Mood | Money at the 200th seat | Reached on cruise |
|---|---|---|---|
| 20-wide ship | 59.5% | $42,000 | 20 to 25 |
| This ship, old prices | 62.7% | $59,000 | 20 to 25 |
| This ship, new prices | 61.9% | $54,000 | 20 to 25 |

One cruise earns roughly $10,000 to $30,000 by then, so the last two rows differ from the first by less than one cruise.

## What the end of milestone 1 changed

- Stairwells: `ships.gd`, `berths.gd`, `decks.gd`, `game.gd`, `drafting.gd`, `swap.gd`; the plates and the hints `ship3d.gd`, `ship_view.gd`, `details_panel.gd`, `menu_bar.gd`.
- The opening view: `ship_view.gd`, `test_hooks.gd` (`--openin` for a picture of it). Vents, muster boards: `liner3d.gd`. The gilded funnel, moved inside the curve of the stern: `ship3d.gd`, `follies_view.gd`. Prices: `ships.gd`, `refit.gd`.
- Tests moved off squares that are now stairwells: `furniture_tests.gd` (design, rearrange, kept), `selftests.gd` (luxury), `stars_tests.gd`, `decks_tests.gd` (places). `playtester_advice.gd` now clicks a stairwell to build stairs. `test_refit.gd` has the new prices. New: the wells test in `decks_tests.gd`.

## Where things are

| File | What |
|---|---|
| `scripts/game.gd` | The rules. They work on a flat grid of 30-pixel squares and know nothing about the view |
| `scripts/iso.gd` | The only way between that grid and the screen. Everything goes through it, clicks included |
| `scripts/ships.gd`, `scripts/decks.gd` | The ships' sizes and decks; the wall between indoors and out, stairs, lifts, finding the way |
| `scripts/ship3d.gd`, `scripts/liner3d.gd` | Drawing the decks; the hull, superstructure and bow round them |
| `scripts/ui_theme.gd`, `scripts/shelf_button.gd`, `scripts/notices.gd`, `scripts/view_buttons.gd` | The palette, the shelf's tiles, the log on the left and the column of decks on the right |
| `scripts/harbour.gd`, `scripts/sea.gdshader` | How far she is from the quay, the port and its three towns; the water and the wake |
| `scripts/pieces3d.gd`, `scripts/kit3d.gd` | The furniture; the shapes everything is made from |
| `scripts/cabins.gd` | The kinds of cabin: where, how many, how much |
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

- Judge the running game: the newest pictures are in [shots/milestone6](shots/milestone6). Older folders in `shots` show earlier versions.
- Put it in a GitHub issue, one for each round, most important first.
- For each point: which picture and where in it, what is wrong, what it should look like instead, and which line of the brief it serves.
- Say what works too, so that it is not lost.
- Keep to the milestone in hand. Leave ideas for later ones in a list at the end.

For the build:

- Work on a branch, one coherent change to a commit, and answer each point with a new picture from the same camera.
- Say what was tested and what was not. Change a test only when the rule it checks was meant to change, and list each one.
- Update this file when something here stops being true.
