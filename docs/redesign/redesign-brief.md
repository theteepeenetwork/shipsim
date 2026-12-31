# Cruise Shipulator — Visual redesign brief

## Objective
Transform the existing Godot prototype from a floating construction platform into a visually convincing, charming isometric cruise ship management game, inspired by Theme Hospital, RollerCoaster Tycoon 2 and Two Point Hospital. Retain existing functional gameplay mechanics. This is an architectural and visual redesign, not a rewrite of the simulation.

## 1. Ship geometry and silhouette — highest priority
- Replace the rounded rectangular silhouette with a believable cruise liner: tapered bow, shaped stern, curved hull and stepped superstructure.
- Establish believable length-to-width proportions and a consistent tile scale.
- Replace flat white sides and repetitive blue windows with recessed windows, balcony cabins and architectural depth.
- Integrate bridge structures, funnels, lifeboat recesses and launching equipment, railings and ventilation structures.
- Improve the gangway and embarkation area. Replace thick board-like perimeter edges with maritime architecture.
- Ensure the empty ship is recognisable as a cruise liner and maintain alignment with the construction grid.

## 2. Deck architecture and camera
- Use one coherent ship model, not separate miniature deck illustrations. Selecting a deck hides the floors above it.
- Every playable deck must fit the corresponding exterior footprint; align lift shafts, stairs and service routes vertically.
- Replace the permanent beige checkerboard with appropriate flooring. Show the grid during construction only.
- Include functional corridors, permanent structural features and room entrances.
- Maintain consistent isometric projection, character scale and furniture proportions. Allow seamless zoom between whole-ship and room-level views.

## 3. Room rendering — highest priority alongside hull
- Remove isolated presentation plinths and integrate rooms into continuous deck flooring.
- Replace low perimeter walls with full-height rear walls and dynamically hidden foreground walls.
- Allow adjoining rooms to share partitions; integrate doors into real wall openings.
- Retain the recognisable buffet furniture, food, tables, chairs and plants while improving their architectural context.
- Preserve room placement, furnishing and editing mechanics.

## 4. Accommodation
- Replace communal rainbow-coloured bed blocks with recognisable individual cruise cabins.
- Introduce inside, ocean-view, balcony and suite accommodation, with appropriate partitions, bathrooms, doors and furniture.
- Differentiate cabin footprints, running costs, revenue and passenger appeal.
- Ensure external windows and balconies correspond to cabin placement where possible.

## 5. Environment and art direction
- Use subtle animated ocean waves, consistent colours and hull reflections rather than blurry turquoise patches.
- Improve the port with bollards, terminals, luggage trolleys and supply vehicles.
- Retain charming environmental details such as seagulls.
- Use carpeted interiors, tiled service spaces and timber outdoor decks; arrange loungers naturally.
- Establish consistent directional lighting, contact shadows and restrained textures.
- Avoid excessive gloss, gradients, neon signage and plastic-looking surfaces. Use a restrained nautical palette with colourful accents.
- Aim for charming, slightly exaggerated characters and readable furniture sprites.

## 6. Interface
- Keep the ship dominant; use compact management controls and a vertical deck selector.
- Standardise room previews, furniture thumbnails and selection states.
- Present finances, staffing, passenger satisfaction and alerts without overwhelming the gameplay area.

## 7. Prototype review notes from the preceding assessment
| Approximate timestamp | Reported observation | Recommendation |
|---|---|---|
| 00:00–00:08 | Floating platform appearance | Rebuild hull silhouette |
| 00:10–00:16 | Large beige checkerboard | Contextual construction grid |
| 00:15–00:18 | Four brightly coloured beds without partitions | Individual cabins |
| 00:20–00:28 | Buffet resembles a miniature model | Continuous flooring and shared walls |
| 00:27–00:33 | Inconsistent room previews | Standardise previews |
| 00:38–00:45 | Floating doorframe and coloured tile | Actual wall openings |
| 00:49–00:55 | Utilitarian furnishing interface | Improve thumbnails and hierarchy |

## 8. Preserve existing mechanics
- Custom room dimensions and standard pre-furnished rooms.
- Door movement, furniture rearrangement and automatic furnishing.
- Green/red placement feedback.
- Room capacity, staffing and running costs.
- Unlockable facilities and port/boarding distinction.

## 9. Recommended implementation order
1. Ship geometry and silhouette.
2. Walls, rooms and architectural rendering.
3. Multi-deck system.
4. Cabin redesign.
5. Ocean and port environment.
6. Interface polish.

## 10. Acceptance criteria
- An empty ship is immediately recognisable as a cruise liner.
- Rooms look like part of the ship rather than objects placed on a platform.
- Exterior and interior views share geometry, scale and art direction.
- Vertical infrastructure aligns between decks.
- The ship remains visually appealing at maximum and minimum gameplay zoom.
- Existing construction and furnishing functionality remains operational.
- Produce screenshots of the actual running Godot game at each major milestone, including exterior and individual playable deck views, rather than promotional infographics.

Do not attempt to resolve the visual problems solely by adding decorations or replacing furniture sprites. Address underlying geometry and architectural rendering first.

## Scope and limitations
This document consolidates the preceding design recommendations. The timestamped observations are carried over from that assessment and have not been independently re-verified for this export. The Godot source code, passenger simulation, character movement and pathfinding have not been assessed. Implementation choices should be validated against the existing project architecture before changes are made.
