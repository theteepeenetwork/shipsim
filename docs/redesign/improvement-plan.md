# Cruise Shipulator: visual improvement plan

The wording of [improvement-plan.pdf](improvement-plan.pdf), which also has the pictures.

Visual improvement plan | Development brief Transform the existing Godot prototype into a coherent, attractive isometric cruise ship management game. Preserve the simulation and construction mechanics. The target is Theme Hospital at sea: readable architecture, expressive characters and dry British humour.

Earlier concept: exterior ship direction only. The miniature deck cards are not the target for playable interiors.

### Design principles

- One coherent ship model, not separate floating platforms.
- Stylised geometry, crisp materials, consistent lighting and restrained nautical colours.
- Review actual running gameplay at each milestone before expanding scope.

Scope: this document exports the previous plan. Dimensions, architecture and schedule are proposals, not verified requirements. No source-code inspection has been performed.

## 01 / Ship geometry

Prototype reference: frame extracted from the second supplied recording.

- Compare 5:1, 6:1 and 7:1 length-to-width silhouettes at identical zoom and camera angles. Start with a provisional 120 × 20 tile grid.
- Taper the bow, shape the stern and introduce curved or bevelled hull sides, a navy waterline and visible hull depth.
- Recess windows and lifeboats; add davits, thin railings, stepped superstructure, bridge and branded funnel.
- Reserve permanent stairs, passenger and service lifts, ventilation, muster stations, embarkation doors and engineering areas.

### Acceptance gate

An empty ship must immediately read as a cruise liner. Preserve construction coordinates and existing navigation; compare empty and furnished states at three zoom levels.

## 02 / Multi-deck architecture

Concept reference: a coherent ship cross-section. In gameplay, expose a single full floor rather than a narrow side slice. Use one coordinate system and vertically aligned lift and stair cores. Hide upper decks when a floor is selected; keep simulation state independent of visibility.

### Proposed six-deck starter ship

- 6: outdoor leisure, pools, loungers, bars and bridge.
- 5: entertainment, theatre, lounges, gym and spa.
- 4: balcony and premium cabins.
- 3: inside and ocean-view cabins.
- 2: reception, dining, shops and embarkation.
- 1: engineering, laundry, crew and storage.

Suggested components: ShipGeometry, DeckManager, DeckGrid, VerticalNavigation, StructuralLayer, ConstructionLayer and ExteriorRenderer. Adapt these to the existing code.

Acceptance: passengers travel between floors without resetting when the visible deck changes.

## 03 / Rooms and accommodation

Concept reference: connected dining and service spaces, continuous floors and recognisable equipment.

- Remove isolated room plinths. Use continuous floors, shared partitions and full-height rear walls; hide foreground walls according to camera orientation.
- Embed doors in wall openings. Keep collision and navigation independent of visual wall visibility.
- Show the construction grid only while building. Use facility-specific flooring and consistent furniture clearance.
- Prototype inside cabins (3 × 4 tiles), ocean-view (3 × 5), balcony (4 × 5) and suites (6 × 6). Include private bathrooms, wardrobes and appropriate exterior adjacency.

Acceptance: four adjacent cabins and a restaurant have functional entrances, continuous floors and no duplicated walls. Tile sizes require validation against existing assets.

## 04 / Passengers and crew

Concept reference: visible leisure activities, queues and readable passenger needs.

- Create modular characters with varied clothing, hairstyles, skin tones, body shapes and accessories. Distinguish officers, chefs, waiters, engineers, receptionists, entertainers and housekeepers by uniform.
- Animate boarding with luggage, dining, buffet queues, swimming, sunbathing, applause, cleaning, repairs, seasickness and complaints.
- Use occasional thought bubbles for hunger, thirst, fatigue, boredom, toilet needs, illness and happiness. Avoid permanent icon clutter.

Acceptance: observe two minutes of populated gameplay. Activities and operational problems should be understandable without inspecting individual statistics.

## 05 / Ocean and destinations

Concept reference: ship at sea and exterior lighting. Do not reproduce the infographic interface.

- Replace the water with a stylised shader: two subtle animated wave layers, depth colour, hull foam, restrained reflections and speed-dependent wake.
- Docked: no sailing wake. Departing: increasing wake. Cruising: full wake. Arriving: diminishing wake. Rough seas: stronger waves and passenger discomfort.
- Develop one reusable port first, with terminal, gangway, bollards, luggage, supplies and waiting passengers. Expand to Mediterranean, Caribbean, Norwegian and British environments.

Acceptance: arrival and departure feel distinct rather than merely changing the background.

## 06 / Interface and art direction

Earlier gameplay concept: retain readability and room activity, but reduce the oversized glossy blue interface. Top: finances, time, speed, satisfaction and passenger count. Bottom: construction and management. Right: deck selector and contextual information. Left: expandable objectives and notifications. Centre: unobstructed gameplay.

Retain humorous announcements and consider a cast of advisers: captain, hotel manager, chief engineer and entertainment director.

### Proposed palette

| Hull | Navy | Teak | Ocean | Steel | Accent |
|---|---|---|---|---|---|
| #F3F0E8 | #243E55 | #C5A477 | #488F9E | #8C9EA8 | #D98049 |

## 07 / Delivery and quality assurance

### Indicative eight-sprint roadmap

- Workstream Sprints
- Ship geometry 1–2
- Deck system 2–3
- Room rendering 3–4
- Cabin assets 4–5
- Passengers 5–6
- Ocean and ports 6–7
- Interface 7–8
- Testing 1–8

### Acceptance checklist

- Recognisable empty hull; convincing proportions at all zoom levels.
- Aligned decks, stairs and lifts; correct wall sharing and doors.
- Consistent scale; contextual grid; private cabins; visible passenger activities.
- Appropriate sailing effects; distinct ports; unobtrusive interface.
- Existing construction and simulation work; saves load or have a documented migration path; performance tested with a fully populated ship.

Sprints are sequencing suggestions, not duration estimates.

## 08 / First coding-agent assignment

### Milestone 1: Ship architecture

Inspect the existing Godot project before making changes. Identify dependencies between geometry, camera projection, grid coordinates, room placement and passenger navigation. Create a separate development branch and capture baseline screenshots.

- Prototype three silhouettes at 5:1, 6:1 and 7:1. Compare at identical angles and zoom levels; select the best option for appearance and usability.
- Implement tapered bow, shaped stern, curved hull, waterline, recessed windows, mounted lifeboats, railings, bridge, funnel, permanent stair/lift locations and outdoor materials.
- Do not rewrite simulation, remove construction functionality, introduce unrelated features or disguise architectural problems with decoration. Preserve saves where practical.
- Deliver comparative prototypes, working geometry, screenshots at three zoom levels in empty and furnished states, modified-file summary, regression tests and known limitations.
- Do not proceed to later milestones without visual approval. Review the rendered game, not only the code.

### Definition of success

Building: satisfying and believable architecture. Managing: visible, understandable passenger and crew activity. Sailing: a ship players feel proud to take around the world. Prioritise building first.

The illustrations are earlier generated concepts and a recording still, not verified implementation screenshots of the proposed changes. Online reference images from the chat are not embedded; these available visuals substitute for them.
