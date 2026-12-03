# GREENWORKS VALLEY — MAP-01 / concept draft v0.1
Status: DRAFT (layout proposal, not a playable or approved map). Theme accepted by owner 2026-12-03. Source: docs/MAYHEM_DESIGN.md (MAP-001..006, BLD-001..010, RES-001..009, PRD-001..011, ENM-001..009); historical 2D implementation is not a 3D implementation claim. Current engine Godot 4.3 Compatibility; PIP baseline/camera remain unchanged.

![Top-down map draft](GREENWORKS_VALLEY_MAP.svg)

## Art direction
Toy-diorama / soft sculpted chibi nature: rounded hills, broad readable tree crowns, warm grassy meadows, smooth layered sandstone, turquoise river, orange-brown dirt paths. Industrial development is player-built, not a pre-existing fully equipped factory. No magic, mana or fantasy crystals; use identifiable geological ore. Stone-age facilities must be visually primitive; later modules introduce metals, machinery, belts and power. No fixed mandatory building pads or enclosing build radius. No range/damage elevation bonus.
Primary material palette: grass #81B96A, moss #527F53, water #63C5C9, sand #E8C989, stone #A89D83, dirt #C59A64, ore #64777A, wood #9A6747. Soft diffuse lighting; preserve the approved PIP light/color identity.
Raw resource wording: **odun**, taş, cevher. Ahşap/kereste is a proposed processed product, not another raw resource. Water is currently terrain; a production use is optional and not established.

## Scale and coordinate conventions
World x east, z south; 128 × 128 units initial envelope, 8 × 8 spatial chunks of 16 × 16 units. Design resolution independent of Smart Snap or placement; no mandatory grid. The map uses top-left/northwest origin (0,0), and Godot X/Z follow the same direction. Initial PIP normal full-stick target speed 1.0 unit/s is a prototype assumption. Design target 60–90 seconds from each chosen core to farthest reachable position, measured along actual paths; 128 is not an acceptance result. Cliff/bank/forest collision and routes require runtime validation and adjustment. Outer ornamental mountains may be non-walkable.
Terrain heights (draft): meadow h=0, shelves h=2, upper shelves h=4; river bed lower than surrounding land. Walkable ramps at marked crossings; exact slopes and collider sizes to be tuned. No artificial height-based weapon buff.

## Geography / initial hand-authored map
| Zone | Approximate bounds or anchor (x,z) | Function |
| --- | --- | --- |
| Central meadow | (36..76, 45..85) | Broad open build space, multiple route choices; no free facilities |
| Mosswood | (8..48, 83..120) | Renewable low-rate odun nodes, denser grove choices, open clearings |
| Stone terraces | (12..69, 4..33) | Renewable stone nodes, cliff edges, two ramps with alternate approach |
| East ore shelf | (101..124, 18..43) | Renewable ore; optional finite rich deposits on side shelf |
| River | x~78..94, z=0..128 | Physical obstacle; B1 (86,53), B2 (91,93) crossing options |
| West saddle | (4..30, 47..71) | Narrow natural approach plus wider alternate shoulder |
| South/east meadow | (100..125, 74..115) | Expansion, future production and an alternate route |
| Core candidates | C1 (58,66); C2 (44,48); C3 (71,90) | Select ONE per session; target only, no built-in heal/production |
| Attack entries | A west (2,60); B south (42,125); C east (126,93) | Normal main-target attacks; separate scouts/saboteurs may flank exposed facilities |
| Stone ramps | R1 (45,34); R2 (66,28) | Terrain connections, no combat-stat advantage |

All positions are concept anchors, not fixed build sites. Core location must not change mid-session. Resource nodes are proposed anchors in eligible zones; low-yield renewable odun/stone/ore must remain accessible for all variants. Keep at least one reachable crossing and viable resource paths; candidate initial routes should be tested across all combinations. Two river crossings in reference variant; one may be blocked in controlled variants, never both if mandatory resources lie across the river. No fog-of-war assumed.

## Gameplay
- First ten waves: manually gather small materials into limited inventory, transfer to physical depots and deliver to construction/machines. Example: odun -> processed wood -> arrow/defense component, stone -> wall/repair, ore -> later metal products (recipes are proposed, not approved balance). No free starter factory or passive material income from core.
- Wave 11+: initial belt logistics. Preserve physical transport, local buffers, throughput, damage and repair. Later technologies add cables, pipes, carriers and robots as appropriate; no global teleport of stocks.
- The riverside corridor is a tempting short route for supply and a vulnerable single crossing; player can choose redundancy via second bridge or local production. Normal enemies head mainly toward selected core; scouts/saboteurs may attack discovered logistics/depots. Full enclosure remains allowed; enemy responses vary by type. No scripted forced build sites.
- High terrain constrains path length, ramps, construction and line routing. At least one usable approach to each required resource in every approved variant. Defense positions must derive from terrain, not preplaced mandatory towers.
- Wave 5 strong attack, wave 10 boss, per design; not implemented in this draft. Mobile minimap eventually shows player/core/alarm direction and zoom.
- Distinct session variation: same river/mountains/main geography; select core C1/C2/C3, resource socket positions, bridge availability and attack entrances from validated alternatives. Save seed and chosen variant. Do not alter terrain during checkpoint retry.

## Reusable environment kit (proposed)
Terrain: meadow surface, slope/ramp, straight/inside/outside cliff, rock shelf, path straight/curve/junction. Water: straight/curve riverbank, pool, shore transition, two bridge lengths. Vegetation: 3 tree silhouettes × 2 sizes, stump, sapling, shrub, grass clump, flower; tree placement in clusters with clear sightlines and collision only as needed. Resources: renewable log/stone/ore nodes with readable silhouettes and finite-rich deposit variant. Build visuals (later): open saw/workbench, storage, stone workshop, wall segment, corner, gate, tower, belts and connections. Building placements are player controlled.

Godot layout candidate: separate world scene and reusable PackedScenes, data-driven resource/terrain sockets, shared materials, MeshInstance3D for landmarks, chunked MultiMesh for repeated non-interactive decoration, separate collision for traversable terrain and interactive nodes. Test ortho gameplay camera visibility and touch controls before investing in detail. No runtime/CI modifications in this design commit.

## Acceptance before playable alpha
1. Import standalone terrain preview on Godot 4.3; PIP static/rig baseline unaffected.
2. Validate navigation from all core candidates to renewable nodes, both banks and spawn paths. Check ramps, bridge collision, camera visibility, build-validity masks and alternative routes.
3. Measure normal walk times against 60–90s target; tune route lengths and map size rather than silently changing locomotion.
4. Validate manual supply, optional belt path and threat topology in a vertical slice. Full gameplay, networking, performance and art approval are separate gates.
5. User review: top-down composition, terrain height, color/style, PIP scale and mobile readability.
