# Rooms

Every room is a text file, `game/rooms/<layer>/<room_id>.txt`: a header, a `---` line, then the grid, one char per 16 px tile (Architecture → Level Authoring, AR21). `RoomLoader` (`scripts/world/room_loader.gd`) parses it, checks it with a pure validator and builds a `Room` node (`scripts/world/room.gd`). The chars are defined only in `scripts/world/room_legend.gd` and in this doc.

The first room is `rooms/l1/m1_shaft.txt`, the M1 shaft at spine width (Story 1.5). Since Story 1.24 it holds a Lift Station on the start ledge (`station_m1_top` at (5, 5)) and two lantern anchors on the right-hand wall ledges (`anchor_m1_1` at (20, 23), `anchor_m1_2` at (20, 71)); sonlm approved the cells at the laptop look (2026-11-29).

## File format

```
; m1_shaft: comment lines start with ';'
id=m1_shaft
zone=violet
spine=true
exits=up:m1_shaft@x3, down:m1_shaft@x1
---
###.##################
#....................#
#..P.................#
...
```

- **Header:** `key=value` lines up to a line that is exactly `---`. Blank lines and lines starting with `;` are ignored. `\r` and trailing spaces are stripped from every line, and trailing blank lines after the grid are dropped.
- **Grid:** every line after `---`, at least 3 × 3, all rows the same width. Row 0 is the ceiling.

| Key | Required | Value |
|---|---|---|
| `id` | yes | snake_case, equal to the file's base name. Ids are global and **never renamed once testers have saves**. |
| `zone` | yes | `dusk`, `umber` or `violet` (the GDD's Layer 1 zones: the top, the middle and the deep part of the spine; the names are from the first palettes, the colours are now teal down to blue; the ids are `Palettes.zones()`). World sets `Game.palette` to it on every room build (Story 1.18) |
| `spine` | no (`false`) | `true` / `false`. A spine room must be exactly **22 columns wide, walls included** (352 px in the 360 px play area). |
| `exits` | no | Comma-separated `<side>:<target_id>@x<col>`, side `up` or `down`, `col` in `1..width-2` (never a corner). At most one exit per side. |
| `obj` | no, repeatable | `<id>@<col>,<row>`: a persistent object's id and cell. The cell must hold a persistent char (`A`, `S`), every persistent char needs exactly one line, and the id starts with the kind's prefix: `anchor_` for `A`, `station_` for `S` (AR26: `<kind>_<room short>_<n>`). `spawn`, `up` and `down` are taken: an anchor's or a station's id is also an entry name (Story 1.24). Ids are unique across every room file: the validator checks one file, `smoke_rooms` checks across files (Story 1.10). They are save data (a lit anchor is the slot flag with its id) and are **never renamed once testers have saves**. |
| `cling` | no, repeatable | `<from>-<to>`: a **narrow cling stretch**, 0-based grid rows, inclusive (`from < to`, both inside the grid; stretches may overlap). Every row of it counts as somewhere to land for the spine-fall check, and every open run in those rows must be 6–10 tiles wide (GDD Narrow stretch). The build ignores it; only the room checks read it (Story 1.10). |

Any other key is an error, so a typo can't pass silently. `map=` and left/right exits (`@y<row>`) arrive with E4.

Columns and rows in `@x<col>`, `obj=` and `cling=` are **0-based grid cells**. Validator messages use **1-based file positions** (see below).

### Exits

`@x<col>` names the leftmost column of an opening in the top row (`up`) or the bottom row (`down`). The opening is that cell plus the open cells to its right in that row. `World` polls the player each physics frame (Story 1.7): when the body centre is past the floor (or above the ceiling), it crosses that side's exit. A live chain is banked first, exactly like a landing, then `World.enter_room(target, entry)` swaps rooms at the end of the frame. Crossing a `down` exit arrives at the target's `up` entry: one cell inside the top opening, **still falling**. Crossing an `up` exit arrives at the target's `down` entry: **standing still on the floor beside the bottom opening**, never over it, so the player can't drop straight back out (see the validator rule below). `m1_shaft`'s two exits both target `m1_shaft`: falling out of the floor hole loops back in at the top (R16). Every swap rebuilds the room; enemies killed this dive are skipped.

## Legend

| Char | Meaning | Spawns |
|---|---|---|
| `#` | wall (solid, world layer 1) | — |
| `.` | empty | — |
| `P` | the player's start (`entry_position(&"spawn")`); at most one, with something solid below it | — |
| `c` | walking crawler | `crawler.tscn`, `hover = false` |
| `h` | hovering crawler | `crawler.tscn`, `hover = true` |
| `L` | lurker; may sit in a wall (in-wall rule) | `lurker.tscn` |
| `A` | lantern anchor (Story 1.24): persistent and an entry. Touching it lights it (the slot flag with its id) and offers it as the dive's respawn point; it needs an `obj=anchor_…` line and a standing cell (a floor below, an open cell above). A sprite, not a light | `lantern_anchor.tscn`, `id` = its `obj=` id |
| `S` | Lift Station (Story 1.24): an anchor you can rest at with ↓ (heal, deposit, a new dive, the resume save). It needs an `obj=station_…` line and a standing cell | `lift_station.tscn`, `id` = its `obj=` id |
| `^` | spike (Story 1.19): a hazard, not solid, sitting on a floor (something solid below it). Touching its bottom 8 px (the drawn spikes) costs 1 HP and returns the player to the last safe ground in the room | a `Sprite2D` of `art/spike.png` under `Hazards` |

Entities spawn through `room.spawn(scene, cell_centre, args)` in grid order (row, then column), so a build is deterministic. The room owns them.

- **Persistent kinds** (`persistent = true` in `RoomLegend.SPAWNS`; `A` and `S` today): the build gives the node its header id through a merged copy of the legend's `args` (`{id = …}`, never the shared const). A kind with `entry = true` also goes into `room.entry_objects`, so its id is an entry of the room: a respawn or a rest puts the player on its cell. `kind` is the prefix its id must start with. No E1 kind is skipped by a slot flag: anchors and stations are always built and read their own lit state from `Game.slot`, so `RoomLoader` never reads the slot and a room still loads standalone. E4's ember hoards add the first skip.

- **In-wall rule:** an `L` whose left or right neighbour is a wall **or the room edge** also gets a wall tile, so a lurker hiding in a wall leaves no hole. (M1 checked only the neighbours; with 1-tile walls a lurker sits in the edge column.) Such an `L` counts as solid everywhere below.
- **Solid** means `#`, plus an `L` that the in-wall rule turns solid.
- **Hazards:** `RoomLegend.HAZARDS` lists the tile chars that hurt on contact: today the spike `^` (Story 1.19). A hazard is never a ledge, and neither is a floor cell whose open top is a hazard; the room checks below cover both. The build records each hazard cell in `room.hazards`, and `Room.touches_hazard(rect)` is true when `rect` overlaps the bottom 8 px of one (the drawn spikes, so the head of a player beside a spike run never touches it). `World` polls it each physics tick, like an exit, with the player's `hurt_rect()`: a touch calls `player.hurt(&"spikes")` (1 HP, no knockback) and, if the player lives, returns them to `World.last_safe_position()`, the last floor tick that touched no hazard (seeded at every room build with `Room.ground_below(entry)`). While invulnerable they are still returned, with no damage (sonlm, 2026-11-22). Spikes are drawn unshaded (`Fx.unshaded()`), so they read in the dark like ledge rims: lit like walls they were invisible outside the player's light (sonlm's laptop check, 2026-11-22). E4 decides their final look with real rooms.
- **Ledge rims:** every solid cell whose upper neighbour is in the grid and is neither solid, nor `L`, nor a hazard gets a faint unshaded 16 × 1 line, so places to land read in the dark (M1 finding 7). A spiked floor gets none: it is not a ledge.

### Adding a char

1. Add it to the legend table here first.
2. Add it to `RoomLegend` (`SPAWNS` for an entity, with its scene and its `args`; `in_wall = true` if it hides in walls; `killable = true` if the player can kill it). A persistent kind carries `persistent = true` and `kind = "<id prefix>"`, plus `entry = true` when its id is a respawn point (`A` and `S`, Story 1.24); its scene's script needs an `id` property. The pure helpers `is_persistent(ch)`, `is_entry(ch)` and `kind_of(ch)` sit beside `is_in_wall()`.
3. Add a case to `tests/test_room_loader.gd` (a fixture in `tests/rooms/` or an inline text).

## Validator errors

`RoomLoader.validate(path, parsed)` is pure: it returns an `Array[String]` of every error (not just the first) as `"<path>:<row>:<col> <what>"`, where `row` is the 1-based **file line** and `col` the 1-based char, so an editor jumps straight there. Header errors use column 1. `load_room_from_path()` `push_error`s each one and returns null; nothing builds from a bad file.

- no `---` line (reported alone)
- a missing `id` or `zone`; `id` not snake_case or not the file's base name
- an unknown key; a repeated `id`, `zone`, `spine` or `exits`
- a bad `zone` or `spine` value
- a malformed exit or `obj` (coordinates are at most 4 digits); two exits on one side; a duplicate `obj` id in the file (its second line takes no cell check); an `obj` id that is `spawn`, `up` or `down` ("obj id '…' is an entry name", Story 1.24)
- a malformed `cling` (not `<from>-<to>`, rows at most 4 digits); a `cling` whose `<from>` is not less than its `<to>`; a `cling` whose `<to>` is outside the grid (checked whenever the grid has rows, even if they are unequal)
- an empty first grid row (a blank line right after `---`, reported alone); a grid smaller than 3 × 3; unequal rows (against row 1's width); an unknown char
- a spine room that isn't 22 wide; every `P` after the first
- **(only when every row has the same width)** a `P` with nothing solid below it; a `^` with nothing solid below it ("spike with nothing solid below it"); an `obj` cell outside the grid (that line takes none of the next four); the `obj` rules of Story 1.24: an `obj` whose cell holds no persistent char ("obj '…' is at (c, r), which holds '.', not a persistent object", at the header line), two `obj` lines naming one cell ("obj '…' shares the cell (c, r) with '…'"), an id without the kind's prefix ("obj id '…' does not start with 'anchor_' (its cell holds 'A')"), a persistent char with no line ("'A' has no obj= line (a persistent object needs an id)", at the char's grid position), and an entry kind that is not on a standing cell, with something solid below it and an open cell inside the grid above it ("'A' at (c, r) is not a standing cell (it needs a floor below and an open cell above)": a respawn puts a 20 px body there, the stand rule of `down_entry_cell()`); an exit column on a corner (0 or width−1), outside the grid or on a solid cell; for `up`, a solid **entry cell** (one cell inside the opening, where an arriving player appears), or a hazard there ("entry cell … is a hazard"); for `down`, **no floor beside the opening to arrive on**: neither the column right of the opening nor the one left of it (side-edge columns don't count) has a solid run from the bottom row with two open cells above it (the stand cell and headroom for the body), or a stand cell that is a hazard ("stand cell … is a hazard"). An arrival cell is never a hazard: the return to safe ground would put the player back in the spike on every tick (Story 1.19 review)
- **the edge rule:** every cell in the top and bottom rows and the left and right columns must be solid or part of a declared exit opening, or the player could leave the room through a hole. An opening is the exit cell plus the open cells right of it, stopping before the corner, so an open corner is always a hole

A missing file is `"<path>:0:0 file not found"`.

## The Room API

`Room` (`class_name Room`, `extends Node2D`) builds headless, without `World`, a save or the hub. Its children are `Backdrop` (a `ColorRect` the size of the room, z −10), `Walls` (a `TileMapLayer` with a TileSet built once in code and cached; `Room._ready()` forces its batched collision update, so the room is solid in the call that adds it to the tree, Story 1.30), `Rims`, `Hazards` (one spike `Sprite2D` per `^`), and the spawned entities.

| Member | What it gives |
|---|---|
| `id`, `zone`, `spine`, `exits` (`{side, target, col, entry_cell}`), `objects` (`{id: Vector2i}`, every `obj=` line), `size_cells` | the header and grid size |
| `entry_objects` | the objects that are also entries (anchors and stations, Story 1.24): `{id: Vector2i}`. Not named `entries`: `RoomLoader.inspect().entries` is every entry name, and whether a name is an entry is always asked through `has_entry()` |
| `bounds()` | room-local `Rect2(0, 0, cols × 16, rows × 16)`; `m1_shaft` is 352 × 1680 |
| `entry_position(entry)` | room-local. `&"spawn"`: the `P` cell with feet on the tile below. `&"up"`: one cell inside the top opening's first column (row 1). `&"down"`: the stand cell beside the bottom opening (`RoomLoader.down_entry_cell()`; `m1_shaft`: cell (3, 102)). An anchor's or a station's id: standing on the object's own cell (`m1_shaft`: `station_m1_top` (88, 84), `anchor_m1_1` (328, 372), `anchor_m1_2` (328, 1140)). All with feet on the tile below: `(cell.x * 16 + 8, (cell.y + 1) * 16 - 12)`. Asserts on an unknown entry. |
| `entry_cell(entry)` | the cell an entry puts the player in (Story 1.24): the `P` cell for `&"spawn"`, the exit's arrival cell for a side, the object's cell for an entry object. Asserts on an unknown entry. `entry_position()` and `ground_below()` go through it, and World reads its row for "deeper" |
| `has_entry(entry)` | whether that entry exists: the `P`, an exit side or an entry object's id. A plain membership test that never asserts |
| `ground_below(entry)` | room-local: where a straight fall from the entry cell first stands, on clean floor (the first solid cell below it, when the cell above that is no hazard), with the same feet formula; else `entry_position(entry)` (the column ends on spikes or in an open bottom). `World` seeds its safe ground with it at every build (Story 1.19 D6); `m1_shaft`'s `up` gives `P`'s spot |
| `hazards`, `touches_hazard(rect)` | every hazard cell (`Vector2i` → `true`); whether `rect` overlaps the bottom 8 px of one (Story 1.19) |
| `exit(side)` | the exit dict on that side, or `{}` |
| `spawn(scene, pos, args := {})` | instances `scene`, sets each arg before `add_child` (so `_ready` sees it), and returns the node |
| `is_solid(cell)`, `cell_centre(cell)` | for tests and the room sweep |

`RoomLoader.load_room(id, dive = null)` resolves an id through an index of every `*.txt` under `res://rooms/`, built once (an id in two files is an error naming both). `load_room_from_path(path, dive = null)` loads one file directly. With a `DiveState`, killable spawns (`c`, `h`) whose cell it marked killed are not built; without one (tests, the harness) every enemy is. Killable spawns get `room_id` and `cell`, and a crawler's `take_hit()` marks its cell. `RoomLoader.inspect(id)` returns `{known, entries, errors}` without building or pushing an error: `entries` is `spawn` (with a `P`), each exit side and each entry object's id, sorted as Strings (`m1_shaft`: `anchor_m1_1`, `anchor_m1_2`, `down`, `spawn`, `station_m1_top`, `up`). World checks a loaded respawn point against it, so a point saved at an anchor or a station is kept. Tests index their own rooms with `RoomLoader.add_root(dir)`: the swap rooms live in `tests/rooms/swap/`, the anchor and rest room `t_anchors` in `tests/rooms/anchors/` (Story 1.24) and DevTools' `t_dev_room` in `tests/rooms/dev_tools/`, apart from the validator fixtures in `tests/rooms/` (one of which repeats an id on purpose).

## Room checks

Adding a room file adds its checks, with no edit to any test (Story 1.10, AR50). `smoke_rooms.gd` walks every `res://rooms/**/*.txt` itself, sorted by path (it needs at least one file, and `rooms/l1/m1_shaft.txt` among them). The pure sweeps live in `tests/room_sweep.gd`, unit-tested on inline grids in `test_room_sweep.gd`.

**Every file:** `RoomLoader.parse()` + `validate()`; each error is one `FAIL`, and a file with errors is never built (so it never `push_error`s). Rooms are built by path, never through the id index, so a duplicate id is a named `FAIL` too. Each valid file is also built once to check that the sweeps read the same exits and obj ids the loader builds (the sweeps parse the header themselves).

**Across files (every file, `rooms/dev/` included):**
- room ids (base names) and `obj=` ids are unique;
- every exit target is a room, and has the entry the crossing arrives at: a `down` exit needs the target to have an `up` exit, an `up` exit a `down` one;
- a room outside `rooms/dev/` never exits into one (the release presets exclude it, and it is never swept).

**Every swept room** (outside `rooms/dev/`):
- **spine falls** (`spine=true` only): no fall is over 19 rows, `Spec.LEDGE_FALL_MAX` (315 px: 1.5 s at the 210 px/s max fall, FR57): between consecutive safe rows; from the top (with an `up` exit) to the first safe row; from the last safe row to the floor (with a `down` exit). Safe rows are ledge rows (a solid inner cell, not a hazard, with **two** open, non-hazard cells above, since the body is 20 px tall) plus every row of a `cling=` stretch. A spine room with no safe row fails. The fall out of a `down` exit into a spine target counts as one fall: rows from the last safe row to the floor, plus the target's first safe row;
- **cling stretches:** every open run in each declared row is `Spec.NARROW_MIN`–`NARROW_MAX` (6–10) tiles wide;
- **hazard pits:** every hazard cell that can be fallen onto has a safe row in the 19 rows above it (GDD Sequence Breaking);
- **arrival from below:** no enemy spawn (a `RoomLegend.SPAWNS` char that isn't persistent) within 3 cells (Chebyshev) of the `down` entry's stand cell, about 1.9 s of walker travel (1.7 review, decided by sonlm 2026-11-18). `m1_shaft`'s bottom-left walker starts at column 8 for this;
- **respawn points** (Story 1.24): the same rule for a second kind of arrival. No enemy spawn within 3 cells (Chebyshev) of an anchor's or a station's cell, since a respawn or a rest puts the player there: `RoomSweep.respawn_errors()` over `record().entry_cells` (the cell of each `obj=` line whose grid char is an entry kind, in header order). `m1_shaft` passes with its nearest enemy exactly 4 cells from an anchor (the hoverer at (16, 21) from (20, 23));
- **lurkers**, each sorted by position: base light (40 px) is never noticed point-blank; the largest light under 80 px is never noticed point-blank, while the first light at the lurker's own notice floor is (a control; chain 4 today); the biggest light never wakes a lurker just outside the play rect (the player above, below or beside it), though it is in reach, while the same light at the same distance with the lurker on screen does (a control); the telegraph lasts at least 0.75 s (measured in frames), then it hunts and closes in. For the first lurker in each room, each scenario on a fresh room: an IDLE or a TELEGRAPHING lurker deals no damage on contact and a HUNTING one, `monitorable` at contact, deals exactly 2 HP (Story 1.19); a Snuff (a real mid-air hold of Light), a landing and a cling (at either wall face with two empty columns beside it), each in time against a lurker hunting 48 px away, and a point-blank Snuff 18 px away (M1's case, where the braking lurker does reach the player; a lurker-level check, the player's physics off), make it harmless (`monitorable` off) on the escape frame or the one after, with no damage and HP still full 1.2 s later, and it leaves HUNT within the lose-track time + 0.2 s and within 1 s whatever the tuning; and the tightest in-time escape (the player lands on tick T, the lurker reaches contact on T+1) deals no damage. The room's crawlers are cleared first: their contact is damage too, and these checks are about the lurker. A room with no stand cell or cling wall prints an `ok … skipped` line saying so.

Plus, once per run: the tuned max fall can't stretch `Spec.LEDGE_FALL_MAX` past 1.5 s, and the tuned telegraph and the lurker's notice floor are at least their `Spec` values.

**`smoke_bot.gd`** plays every `spine=true` room outside `rooms/dev/`, sorted by path, from its `up` entry (else `P`) down to its `down` exit: plain movement, Attack, a hop only when blocked, never Dash, all lurkers paused. It aims for the nearest crawler in a row below the last one it swung at, pogoes it, walks off a ledge at the edge nearest its next target, and slashes a walker on its floor within 24 px. Per room it must reach a chain of `Spec.BOT_MIN_CHAIN` (5; `m1_shaft`: 8), have chain 0 whenever its body crosses an exit (the World backstop never fires on its line), reach the `down` exit (or, with none, the bottom ledge), and be alive. A spine room with neither an `up` exit nor `P` is a named `FAIL` (nowhere to start). It prints a `bot <id>: frame …, best …` trace line.

**`rooms/dev/`** holds `perf_worst.txt` (Story 1.12): the Old Mine at its worst for the `--perf` run ([perf.md](./perf.md)), 30 × 68 cells with 10 lurkers in wall stubs inside the play rect, 44 hoverers and 4 walkers, its centre columns 13–16 open top to bottom for the run's path. It is validated and counts for unique ids and links, but is never swept or botted, and it is not a level: the fairness rules don't apply. The release presets exclude `rooms/dev/*`; only the `Web debug` preset keeps it (Story 1.13; `tools/export.sh` checks every PCK, [build.md](./build.md)). It also holds `hit_row.txt` (2026-11-29), a look room for the hit burst's rate cap: four rows of six hoverers two cells apart, the rows seven cells (112 px) apart and every other one a cell to the side (at the first build's four cells a pogo's bounce rose into the row above and hurt; measured 2026-12-02), and a floor with two packs of walkers, opened with `--room=hit_row` (the web debug build: `?room=hit_row`, with `&chain=15` for the grown pogo box); killed enemies stay dead for the dive, so a reload brings them back. Two more look rooms came with the CP2 gate (Story 1.30), for the edge eye, which had gone unseen in play: `cp2_eye.txt` (22 × 23: a start ledge, a floor two rows thick with one lurker in it, a low wall and three spikes) and `cp2_side.txt` (32 × 17: wider than the play area, with three lurkers in a hanging block at its right end). Both are opened with `--chain=9 --hp=1` (the web debug build: `?room=cp2_eye&chain=9&hp=1`): the fall from the start ledge pays the chain and the landing banks it, a jump over the low wall lands in the spikes, and that real death leaves an Ember Cache where the jump began, within a lurker's reach. Waking on the start ledge, the lurker is off screen and its eye stands at the edge for as long as the diver stays there: in the bottom right corner in `cp2_eye` (the lurker is below the view), and level with the lurker at the right edge in `cp2_side`, where the eyes are one, two and three with `--tune=cache_radius:120` and `:160` added (the cache lies 94, 157 and 220 px from the three lurkers, and a lurker senses a light from 1.6 times its radius). What the layouts are built on, measured on a scratch run of the real `World`: the cache drops where the diver last stood on clean floor, so the low wall puts it where the jump began and stops a diver that walks on in the next life (with spikes on the walking floor it lay 5 px from them); a lurker in a room's last 8 px can never notice, since the view stops at the room's edge (hence `cp2_eye`'s second floor row); and `cp2_side` ends right behind its spikes, because in a wider layout a full jump cleared the wall and the spikes together. Test-only rooms live in `game/tests/rooms/` and are never swept or exported.

**Exports.** Every preset takes room files with the include filter `rooms/*.txt`: in Godot's export matcher `*` crosses `/`, so that is every `.txt` under `rooms/` at any depth (`rooms/**/*.txt` would skip a file placed directly in `rooms/`). A new room folder needs no preset edit; a new folder that must stay out of release goes in the release presets' exclude filter and in `tests/test_export_presets.gd`.

```bash
cd game && ./run_tests.sh       # everything
godot --headless --path game res://tests/runner.tscn -- res://tests/test_room_loader.gd   # the validator, the build and m1_shaft's pins
godot --headless --path game res://tests/runner.tscn -- res://tests/test_room_sweep.gd    # the pure sweeps on inline grids
godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_rooms.gd        # every room file: validation, sweeps, lurkers
godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_bot.gd          # the descent bot in every spine room (~28 s on m1_shaft)
godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_moves.gd        # the M1 move checks on m1_shaft
godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_anchors.gd      # anchors, the respawn point, ↓ and the rest on t_anchors and m1_shaft
```

To play a room by hand, start any room with `-- --room=<id>` in a debug build (`godot --path game -- --room=m1_shaft`; `?room=<id>` in a web debug build): it starts at the `P`, else the `up` entry, else `down`, and an unknown or invalid room warns and loads `m1_shaft` ([development guide → DevTools](./development-guide.md#devtools-debug-builds-only)).

To try a room in a test, use `tests/room_harness.gd`: `RoomHarness.build(self, &"m1_shaft")` (or `build_from_path(self, path)` for a file you have validated) returns `{room, player, camera, world}` (the room at the origin, a test player at an entry, `&"spawn"` by default (pass `&"up"` for a room without `P`), a `CameraRig` following it with limits from the room, and a stub in group `world` with `play_rect()` and `current_room()`); free them with `RoomHarness.free_all()`. The stub has no `offer_respawn()` or `rest()`, so under the harness an anchor still lights on a touch and nothing else happens, and ↓ at a station does nothing (Story 1.24 D13).
