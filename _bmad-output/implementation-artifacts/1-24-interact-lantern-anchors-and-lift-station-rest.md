---
baseline_commit: 421513a
---

# Story 1.24: Interact, lantern anchors and Lift Station rest

Status: done

**Type:** dev, with a laptop look (Task 13): the first story that saves in play, and the first run of a save on Windows and in the browser · **Epic:** 1, Kit v2: Fair Deaths, Full Move Set · **Checkpoint:** CP2 Kit (1.16–1.30) · **Branch:** `feat/m2-e1`

## Story

As a player,
I want to light lanterns that bring me back nearby and rest at a station that heals and banks my embers,
so that deaths cost distance, not the whole descent.

## Acceptance Criteria

1. **The legend gains `A` (lantern anchor) and `S` (Lift Station).** (`scripts/world/room_legend.gd`; `docs/rooms.md` first; AR21, AR26, AR33, D3)
   - `SPAWNS` rows: `"A": {scene = preload("res://scenes/objects/lantern_anchor.tscn"), args = {}, persistent = true, entry = true, kind = "anchor"}` and `"S"` the same with `lift_station.tscn` and `kind = "station"`.
   - `persistent = true`: the cell needs an `obj=` line, and the build gives the node that id. `entry = true`: the object's id is an entry of the room (a respawn point). `kind`: the prefix its id must start with (AR26: `<kind>_<room short>_<n>`).
   - Pure helpers beside `is_in_wall()`: `is_persistent(ch)`, `is_entry(ch)`, `kind_of(ch)` (`""` for a char with none).
   - Neither is `in_wall` or `killable`. `RoomSweep._is_enemy()` already leaves a persistent kind out; a test pins it for both chars.
   - The header comment's "the first is `A` (anchor, 1.24)" becomes what is built.

2. **The validator ties every `obj=` line to a persistent cell and back.** (`RoomLoader.validate()`, pure; each new error has a firing case and a near-miss in `test_room_loader`)
   - Header checks (no rectangle needed): an obj id equal to `spawn`, `up` or `down` → `obj id '<id>' is an entry name` (an object id is an entry name from this story, and those three are taken).
   - Cell checks (only when every row has the same width, like the other cell checks; a line whose cell is outside the grid keeps its one error and takes none of these):
     - the cell holds no persistent char → `obj '<id>' is at (c, r), which holds '<ch>', not a persistent object`, at the header line;
     - two `obj=` lines name one cell → `obj '<id>' shares the cell (c, r) with '<first id>'`;
     - the id does not start with the kind's prefix → `obj id '<id>' does not start with '<kind>_' (its cell holds '<ch>')`;
     - a persistent char with no `obj=` line → `'<ch>' has no obj= line (a persistent object needs an id)`, at the char's grid position;
     - an entry kind's cell is not a standing cell (something solid below it, and the cell above inside the grid and not solid) → `'<ch>' at (c, r) is not a standing cell (it needs a floor below and an open cell above)`. It is `down_entry_cell()`'s stand rule: a respawn puts a 20 px body there.
   - A duplicate id keeps its existing error, and its second line takes no cell check.
   - Messages keep the form `<path>:<row>:<col> <what>` with 1-based file positions.

3. **The build spawns the objects and the room lists them as entries.** (`RoomLoader._build()`, `inspect()`; `scripts/world/room.gd`)
   - `_build()`: a persistent char is spawned through `room.spawn(kind.scene, room.cell_centre(cell), args.merged({id = <its StringName id>}))` (never the shared const dictionary). When the kind is an entry, `room.entry_objects[id] = cell`.
   - No E1 kind is skipped by a slot flag: anchors and stations are always built and read their own lit state. `RoomLoader` still never reads `Game.slot` (rooms load standalone, 1.22 D7). The stale comment `# 1.24: persistent objects (header ids) skip here by their SlotState flag.` goes; a line says E4's hoards add the first skip.
   - `Room.entry_objects := {}` (entry-object id → `Vector2i` cell). `Room.objects` stays every `obj=` id → cell. The name is not `entries` on purpose: `inspect().entries` is every entry name (`spawn`, the sides and these ids), and whether a name is an entry is always asked through `has_entry()`.
   - `Room.entry_cell(entry: StringName) -> Vector2i`: the `P` cell for `&"spawn"`, the exit's `entry_cell` for a side, `entry_objects[entry]` otherwise; asserts on an unknown entry. `entry_position()` and `ground_below()` go through it; `has_entry()` stays a plain membership test (the `P`, an exit side, or `entry_objects.has(entry)`) and never asserts: World, `smoke_rooms` and `test_room_loader` ask it about entries that may not exist. So an anchor id works wherever `&"spawn"` does (the feet formula is unchanged: `(cell.x * 16 + 8, (cell.y + 1) * 16 - 12)`).
   - `RoomLoader.inspect(id).entries` also lists every entry-object id, read from the parsed header and grid without building, sorted as Strings with the rest. `m1_shaft`: `anchor_m1_1, anchor_m1_2, down, spawn, station_m1_top, up`.

4. **`LanternAnchor`: lit by touch, a respawn point, nothing else.** (new `scripts/objects/lantern_anchor.gd`, `scenes/objects/lantern_anchor.tscn`; FR27, D4, D6, D10)
   - `class_name LanternAnchor extends Area2D`. `var id: StringName` is set by `room.spawn()`'s args; `_ready()` asserts it is not empty (a programmer error, as `Flare` asserts its radius).
   - Scene: `collision_layer = 0`, `collision_mask = 2` (the player), `monitorable = false`; `Shape`: a `RectangleShape2D` of 16 × 16 on the cell; `Sprite`: `art/lantern_anchor.png`, `hframes = 2`, frame 0 cold and frame 1 lit, its bottom on the floor (the cell's bottom, y + 8). `_ready()` sets `material = Fx.unshaded()` (an unlit anchor must read in the dark, or nobody finds it).
   - No `PointLight2D` and no `LightSource` (D10, Q2): it lights nothing, costs no slot of the light budget and lures nothing.
   - Lit state is the slot flag whose id is the object's id (D4): `is_lit()` returns `Game.slot.has_flag(id)`. The sprite's frame follows it: set in `_ready()`, and again on `Game.slot.flag_set` (a method, never a lambda), so a load, a reset or a new game turns it cold again with no rebuild.
   - Touch is polled each physics tick, like the Ember Cache (never `body_entered`, AR30): for a body in group `player` with `is_dead == false`:
     - `Game.slot.set_flag(id)` (a no-op once lit);
     - then the world is asked to take it as the respawn point: `get_tree().get_first_node_in_group(&"world")`, and only when that node is not null and `has_method(&"offer_respawn")`, `offer_respawn(id)` (D13: a room with no world node, or `RoomHarness`'s stub, which has no such method, must not error).
   - The offer is made on **every** overlapping tick, lit or not (D6): that is what makes an already-lit anchor the respawn point again after a rest, and it costs nothing (`DiveState.set_respawn()` returns at once on the same point).
   - It never heals, never deposits, never saves (FR27: "respawn only").
   - `Fx.EFFECTS` gains the row `anchor_light` by hand (`Kind.ONCE`, `hz = 0.0`, `fn = ""`, `reduced = ""`, with a `why`: one small sprite turns from cold to amber once per object per slot, steady afterwards; nothing flashes or pulses). `test_fx`'s row checks pass.

5. **`LiftStation`: an anchor you can rest at.** (new `scripts/objects/lift_station.gd`, `scenes/objects/lift_station.tscn`; FR28, D2, D7)
   - `class_name LiftStation extends LanternAnchor`: the touch, the flag and the offer are the anchor's, unchanged (GDD table: both respawn).
   - `_ready()` adds it to group `interactable`.
   - `can_interact(body: Node2D) -> bool`: `overlaps_body(body)`. In range is the touch area: where it lights is where ↓ rests.
   - `interact(_player: Node2D) -> void`: lights itself first (the same `set_flag`), then asks the world to rest: the `world` group's node, only when it is not null and `has_method(&"rest")`, `rest(id)`.
   - Scene: as the anchor's, with `art/lift_station.png` (`hframes = 2`, cold / lit, bottom on the floor). Placeholder art; Story 4.6 draws the real one.

6. **↓ runs the nearest interactable.** (`scripts/actors/player.gd`; FR26, UX-DR118, D2)
   - New `_handle_interact()`, called right after `_tick_timers(delta)` and before `_handle_snuff()`. When `input.interact` is true it looks through `get_tree().get_nodes_in_group(&"interactable")` for nodes with `can_interact(self)` true and calls `interact(self)` on the nearest by `global_position` (a tie goes to the lower x, then the lower y; never group order). None in range: nothing happens. It never calls `input.consume(&"interact")`: the edge clears itself at the next `sample()`, as `light_tap` does for `_handle_flare()`, and `smoke_player_input` counts the edge after each frame (a consume fails four of its checks; probed).
   - `PlayerInput` is not changed: `interact` already fires only on the tick ↓ crosses 0.6 while armed, on the floor, with sideways tilt under 0.2 (Story 1.8). ↓ on a wall still drops, ↑ is never interact; `smoke_player_input` already pins both and stays green.
   - `player.gd` reads no `Input` and names no station: any later interactable (an NPC, a journal object) joins the group with the same two methods.

7. **"Deeper" is one pure rule, and World applies it.** (`scripts/rules/dive_state.gd`, `scripts/world/world.gd`; FR13, FR27, D5)
   - `static func is_deeper(room_id: StringName, row: int, than_room: StringName, than_row: int) -> bool` on `DiveState`:
     - `than_room == &""` (the dive has no point yet) → true;
     - another room → true (rooms have no depth to compare until E4's `map=`: the room the player stands in is the later one; ledger, Story 4.7);
     - the same room → `row > than_row` (an equal row is not deeper).
   - `World.offer_respawn(entry: StringName) -> bool` (a command for the `world` group, duck-typed): false and no change while a swap is pending, the player is dead or the current room has no such entry. Otherwise it compares the entry's row (`_room.entry_cell(entry).y`) with the dive's point (`than_row` from `_room.entry_cell(Game.dive.respawn_entry).y` when that point is in this room and the room lists it) through `is_deeper()`, and on true calls `Game.dive.set_respawn(_room.id, entry)`. A point in this room that the room does not list counts as another room's: it is replaced.
   - So, on the shaft: the station (row 5) is taken when the dive has no point; `anchor_m1_1` (row 23) replaces it; `anchor_m1_2` (row 71) replaces that; walking back onto a higher one changes nothing.

8. **A death respawns at the dive's point, with full HP.** (FR13, AR25)
   - `World._respawn()` is unchanged: it reads `Game.dive`'s point, and AC3 makes an anchor or station id an entry `_swap_room()` accepts. The new `Player` stands on the object's cell with `Spec.MAX_HP`; `_safe_pos` is seeded with `ground_below()` of it; enemies killed this dive stay dead; the rebuilt anchor reads lit from the flag.
   - `World._check_respawn_point()` keeps a loaded anchor or station point (ledger: "A saved anchor or station is not yet an entry World accepts"). Its comment loses "Story 1.24 adds…".

9. **`World.rest(station_id)`: one command, in the architecture's order.** (`scripts/world/world.gd`; FR12, FR22, FR28, AR25, D7, D8)
   - `signal rested(station_id: StringName, deposited: int)`.
   - `rest(station_id: StringName) -> void`: ignored while a swap is pending, the player is dead, or the current room has no such entry. Otherwise it only sets `_swap_pending = true` and defers the whole rest to the end of the frame. It is called from the Player's physics tick, where a room is never built, and the rest of that tick (a swing that kills, a contact hit) must be over before the dive is reset: a kill marked after `dive.reset()` would leave that enemy dead in the rebuilt room.
   - The deferred finish, in this order:
     1. if the player died in the rest of the tick: `_swap_pending = false` and nothing else (no heal, no deposit, no `rested`; the death takes its normal course);
     2. a live chain is banked first, as at an exit (`chain.break_chain()` when `count > 0`; on the floor it is already 0, so this is a backstop);
     3. `_player.health.heal(Health.MAX)`;
     4. `var n := Game.slot.deposit_from(Game.dive)`;
     5. `Game.dive.reset()`, then `Game.dive.set_respawn(_room.id, station_id)`: a rest starts a new dive with this station as the respawn point, whatever the old point was;
     6. `_swap_room(room, station_id, false)`: the living player is carried over and placed on the station's cell, every enemy is back at once, flares are gone with the old room, and a cache in this room is spawned again. If the rebuild fails, `_swap_room()`'s own backstop has killed the player: stop here, with no save and no `rested`;
     7. `Game.save_now()`;
     8. `rested.emit(station_id, n)`, after `room_entered`.
   - `enter_room()` is not changed, and the rest goes through the same `_swap_room()`.
   - A rest with nothing carried still heals, resets the dive, rebuilds and saves; `n` is 0.
   - The `Player` node survives a rest: no `player_spawned`, the same `chain` and `health` objects.
   - **A save that fails changes nothing else** (D8): `Game` warns once and emits `save_failed`; the heal, the deposit and the new dive stay in memory, with no pause and no crash. In a test, or a DevTools session that detached the slot, `save_now()` returns `ERR_UNCONFIGURED` and writes nothing: the rest still works in memory.
   - No `input.lock()` and no screen: the rest is over inside one frame. Story 1.32 puts the sequence and the station menu on `rested` (D7).
   - One log line, `Log.info(Log.SAVE, …)`: the station, the embers deposited, the new total and the save's result (the laptop look reads it with `--log=save`).

10. **A progress save never writes a deposit the last resume save did not hold.** (`scripts/rules/slot_state.gd`; ledger: "A deposit whose resume save fails is written twice by the next progress save"; D8)
    - `"deposited"` joins `SlotState.RESUME_KEYS` (now `resume_room`, `resume_entry`, `cache`, `deposited`), with the reason in its comment: a deposit moves embers out of the dive, so it belongs to the same save as the dive snapshot, exactly like the cache (1.22 D5).
    - No change in `game.gd`: `save_progress()`, `_resume_part()` and `_fresh_resume()` already walk the list.
    - `test_saves` gains the ledger's order as one case: a resume save with 40 carried → `Game.slot.deposit_from(Game.dive)` → a resume save that fails (the missing-folder seam of `_test_failed_resume_then_progress()`) → `Game.set_difficulty(&"hard")` (the progress save) → `Game.load_slot(1)`: 0 deposited and 40 carried, 40 embers in all. A control: when the resume save succeeds, the reload holds 40 deposited and 0 carried.
    - `test_state`'s pin of `RESUME_KEYS` moves with it.

11. **`m1_shaft` has the station and two anchors.** (`game/rooms/l1/m1_shaft.txt`; FR39, D11, Q1)
    - Header: `obj=station_m1_top@5,5`, `obj=anchor_m1_1@20,23`, `obj=anchor_m1_2@20,71`, and a comment line with the story and the date of sonlm's approval (Task 13).
    - Grid: `S` at (5, 5) on the start ledge, two cells right of `P`, on the way to the drop; `A` at (20, 23) and (20, 71), on the two right-hand wall ledges (rows 24 and 72). No enemy and no wall is moved.
    - These three ids are save data from the first build a tester gets: never renamed (Story 4.1 already names `anchor_m1_*` and `station_m1_top` in its migration).
    - `test_room_loader`'s shaft pins gain the three objects, `room.entry_objects`, and the `inspect()` list of AC3.

12. **A respawn never lands beside an enemy.** (`tests/room_sweep.gd`, `tests/smoke_rooms.gd`, `tests/test_room_sweep.gd`; D12)
    - `RoomSweep.record()` gains `entry_cells: Array[Vector2i]`: the cell of each `obj=` line whose grid char is an entry kind, in header order.
    - `static func respawn_errors(id: String, grid: Array[String], entry_cells: Array, clear_cells: int) -> Array[String]`: no enemy spawn within `clear_cells` (Chebyshev) of an entry object's cell: `"<id>: respawning at (c, r), a '<ch>' spawns at (c, r), within <n> cells"`. It is `arrival_errors()`'s rule for a second kind of arrival, with the same `ARRIVAL_CLEAR_CELLS` (3).
    - `smoke_rooms` runs it on every swept room; `test_room_sweep` holds a firing grid and a near-miss (an enemy at 3 cells fires, at 4 does not).
    - `m1_shaft` passes as drafted: the nearest enemy to an anchor is 4 cells away (the hoverer at (16, 21) from (20, 23)).

13. **DevTools shows what this story adds.** (`scripts/dev/overlays.gd`; ledger: "Overlay 3 draws only the `spawn` / `up` / `down` entries"; D15)
    - Overlay 3's `room_items()` lists each `room.entry_objects` id as an `entry` item at `room.entry_position(id)`, sorted with the others; the object stays listed as an `obj` item too.
    - Overlay 2 draws one more line under the HP line, from a pure static `ember_text(carried: int, deposited: int) -> String` beside `hp_text()` (for example `carried 12  deposited 40`), tested in `test_dev_args` like it: until the HUD (1.25) and the Pause tab (1.34) there is no other way to see a rest at the laptop.
    - `--room=` still starts at `spawn`, else `up`, else `down` (`ENTRY_ORDER` picks by name, so the new ids change nothing).
    - `tests/rooms/dev_tools/t_dev_room.txt`: its `obj=lamp_t_dev_room_1@5,7` names a cell with no persistent char and fails AC2. It becomes an anchor (`obj=anchor_t_dev_room_1@…` with an `A` in the grid) on a cell no DevTools case walks over (for example (1, 7), under the ledge); `smoke_dev_tools`' pins (the obj's text and cell, the entry list) follow.

14. **`tests/smoke_anchors.gd`: the story's behaviour in a real `world.tscn`.** A small room of its own (`tests/rooms/anchors/t_anchors.txt`: a station on the top ledge, two anchors at two depths, one walker, a floor hole that loops to its own top; ids `station_t_anchors_top`, `anchor_t_anchors_1`, `anchor_t_anchors_2`), reached through `RoomLoader.add_root()` and `World.start_room`. Real input (`Input.action_press("move_down")`), counted physics frames, two frames after every teleport before an overlap is read. Cases:
    - **touch lights:** walking onto a cold anchor sets its flag (`flag_set` once), its frame goes 0 → 1, and standing on for 30 more ticks emits nothing more; at HP 2 with 30 carried, the touch changes neither (FR27);
    - **the respawn point:** station → `anchor_1` → `anchor_2` each replace the last; back on `anchor_1` or the station it stays `anchor_2`; `respawn_changed` fired exactly three times;
    - **a death:** from `anchor_2` as the point, with one enemy killed: the new player stands on `anchor_2`'s cell (`Room.entry_position()`), HP is `Spec.MAX_HP`, the enemy is still dead, the anchor is lit in the rebuilt room;
    - **interact:** ↓ pressed while standing still inside the station's area rests (one `rested`); ↓ pressed 3 cells away does nothing; ↓ with `move_right` held does nothing; a second ↓ without releasing does nothing (one press, one rest);
    - **the rest:** from HP 2, 30 carried, one enemy killed, a flare burning, the point at `anchor_2`: HP `Spec.MAX_HP`, `Game.slot.deposited` up by 30, `Game.dive.carried` 0, the enemy back, no flare, the point is the station, the room is a new `Room` instance, `room_entered` fired once and before `rested`, `rested` carried `(station id, 30)`, the player is the same node, standing on the station's cell with zero velocity; the order heal → deposit → reset is read from the signals (`Health.changed`, `deposited_changed`, `respawn_changed`);
    - **the rest's own tick:** an enemy marked killed right after `rest()` is called, in the same frame, is back after it; a player that dies right after `rest()` is called gets no rest (no `rested`, nothing deposited, HP not healed) and respawns as after any death;
    - **after the rest:** touching the lit `anchor_1` makes it the point again; a death respawns there;
    - **the cache survives a rest:** a slot cache in the room is there again after the rebuild, same amount;
    - **refused:** `rest()` while dead or with a swap pending does nothing (no signal, no state change); `offer_respawn()` the same;
    - **a real save:** `Game.store.dir` on a temp folder and `Game.load_slot(1)` first: after a rest the file holds `resume_room` / `resume_entry` = the room and the station, the deposit, `"dive"` with 0 carried at the station, and the lit ids under `flags`; a fresh `World` after `Game.load_slot(1)` wakes the player on the station's cell with the anchors lit;
    - **a failed save:** the store pointed at a missing folder for the rest: one `save_failed`, the deposit and the heal stay in memory, play goes on;
    - **a standalone room:** under `RoomHarness` (no World commands), walking onto an anchor lights it and ↓ at the station does nothing, with no script error.
    - Every case that leaves a flag, a point or a deposit resets `Game` before the next (`reset_for_tests()`, then the temp folder again where it saves).

15. **The epic's loop, on the real shaft.** (`smoke_anchors.gd` or `smoke_world.gd`, in a `world.tscn` on `m1_shaft`) The player walks from `P` over the station (lit, the point), is placed on `anchor_m1_1`'s ledge (lit, the point), kills an enemy and banks a chain (carried > 0), falls through the floor hole, arrives at the top, walks to the station and presses ↓: the enemy is back, the carried embers are deposited, the point is `station_m1_top`. Then `anchor_m1_1`, already lit, is touched again and is the point again.

16. **The other tests move with the change, and none is loosened.**
    - `test_room_loader`: AC1–AC3 and AC11, plus its fixtures. `tests/rooms/bad_duplicate_id.txt` must still give **exactly one** message (`_test_bad_fixtures()` compares the whole list): give it one real anchor (an `A` on a standing cell, for example (1, 2)) that both `obj=` lines name with the same id, an id with the kind's prefix (for example `anchor_a`, or the first line also trips the prefix error), and update the pinned message. The inline `obj=a@…` cases use `_has()` (the fault among the errors) and keep passing; check each still names the fault it is about.
    - `test_room_sweep`: AC12; its `record()` case reads `entry_cells`.
    - `test_state`: `is_deeper()` (no point, another room, the same room deeper / equal / higher) and the `RESUME_KEYS` pin.
    - `test_saves`: AC10.
    - `smoke_world`: the control of `test_bad_respawn_point()` also keeps `(&"m1_shaft", &"anchor_m1_2")` with no warning and wakes the player on its cell; the unknown-entry case (`anchor_nowhere`) still clears.
    - `smoke_dev_tools`: AC13 (the entries, the fixture); `test_dev_args`: `ember_text()`.
    - `test_fx`: the `anchor_light` row.
    - `smoke_embers`: its `SPOT_A` is `Vector2(328, 372)`, the cell (20, 23) where `anchor_m1_1` now stands, and a real-World player stands there in `test_epic_smoke` and `test_second_death`. With the anchor lit the respawn lands on the cache and recovers it, and `test_second_death` then reads a freed node (emulated at story creation: a `SCRIPT ERROR … previously freed instance`). Move `SPOT_A` off the anchor's 16 px cell (one column left, `Vector2(312, 372)`, is clean floor on the same ledge) and keep both cases' premises as written.
    - Any World test on `m1_shaft` whose player walks over column 5 of the start ledge now lights the station and sets the dive's point: run the suite, and where a case breaks fix its premise (place the player past the station, or expect the station), never the object.
    - Red-checks are recorded in the Debug Log, each with its mutant and the failing checks: the offer made only on an unlit touch (the "after the rest" case fails); `is_deeper()` with `>=`; the rest without `dive.reset()` (the enemy stays dead); the rest done at once inside `rest()` instead of deferred (the same-frame kill stays dead); the rest without `set_respawn` (the point is empty); `deposited` out of `RESUME_KEYS` (AC10's count is 80).

17. **The ledger is settled in the same change.** (`_bmad-output/implementation-artifacts/deferred-work.md`; `test_deferred_owners` stays green)
    - Closed, each with a `→ Closed (Story 1.24): …` line saying how: overlay 3's entries (AC13); the saved anchor point (AC8, AC16); the double deposit (AC10).
    - "Windows and the browser have never run a save": Task 13 runs it; the item is closed with what the laptop showed, or keeps an owner if it showed a fault. The `.tmp` question is answered no (D9).
    - "`lock()` mid-move…": the rest does not lock (D7). Its owner line becomes `→ **Owner: Story 1.32** — the rest sequence is the first `lock()` caller in gameplay…`, with a note that 1.24's rest is instant.
    - New, each with its owner line: (a) depth across rooms: `DiveState.is_deeper()` takes any point in another room → **Owner: Story 4.7** (it adds `map=`: compare the rooms' map rows there, with a test); (b) `deposited` is a resume key, so the first spend must lower the live value and `Game`'s snapshot together through a `Game` command, and say what happens to a spend of embers no resume save holds yet → **Owner: E5** (the first shop story); (c) no story places the ↓ glyph prompt on the station (UX-DR44; EXPERIENCE J-flow "At a Lift Station the prompt shows ↓") → **Owner: Story 1.32** (it follows 1.31's `GlyphPrompt`).

18. **Docs move with the code.** (D14)
    - `docs/rooms.md`: the legend rows for `A` and `S`, the `obj=` rules, the new validator errors, `entry_objects` / `entry_cell()` in the Room API, the respawn sweep, "Adding a char" step 2.
    - `docs/project-overview.md`: its line "Respawn at the shaft's spawn (`P`) until anchors and stations arrive (Story 1.24)" becomes what is built.
    - `docs/development-guide.md`: overlay 2's ember line and overlay 3's entry objects in the DevTools section.
    - `docs/architecture.md`, `docs/component-inventory.md`, `docs/source-tree-analysis.md`: the two objects, their scenes and art, `World.offer_respawn()` / `rest()` / `rested`, the interact path, `DiveState.is_deeper()`, the new test file and the changed rows and counts.
    - `_bmad-output/game-architecture.md`: the rest flow as built (the deferred rebuild, the save after it, `rested`), entry objects, `deposited` among the resume keys.
    - `_bmad-output/project-context.md`: a "Story 1.24 added …" sentence in Current State, the interact rule ("an interactable is a node in group `interactable` with `can_interact()` / `interact()`"), `deposited` in the `RESUME_KEYS` rule, and the Last Updated line.
    - GDD (`gdd.md`, Respawn and rest points): two sentences: the respawn point is per dive, so a rest makes that station the point and an already-lit deeper anchor takes over again when touched; a lit anchor is a lantern, not a light (Q2). `decision-log.md`: a dated entry with D4, D5, D7, D8 and the answers to Q1–Q2.

19. **Green, built, and looked at.**
    - `cd game && ./run_tests.sh` → `== ALL GREEN` (38 tests: `smoke_anchors` is new), with no `SCRIPT ERROR` / `ERROR:` line.
    - `tools/export.sh` → `BUILD OK` (nvm's Node 24 on PATH); the web smoke passes.
    - Reported as "tests green; needs a laptop look", never as a feel claim.

## Tasks / Subtasks

- [x] Task 1: the legend and `docs/rooms.md` (AC1)
  - [x] `docs/rooms.md` legend rows first, then `RoomLegend.SPAWNS` and the three helpers
- [x] Task 2: the validator (AC2)
  - [x] the six new errors, each with a firing case and a near-miss in `test_room_loader`
  - [x] fix the fixtures the new checks reach (`bad_duplicate_id.txt`, the inline `obj=a@…` cases, `t_dev_room.txt`)
- [x] Task 3: the build, `Room.entry_objects` / `entry_cell()`, `inspect()` (AC3)
- [x] Task 4: art and scenes (AC4, AC5)
  - [x] `tools/sprites/lantern_anchor.txt` and `lift_station.txt` (two frames each, split by one empty line; cold = palette `1`–`3`, lit = the same shape with `L` in the lantern) → `python3 tools/build_sprites.py` → `godot --headless --path game --import`; commit the `.png` and `.import` files
  - [x] `lantern_anchor.tscn`, `lift_station.tscn`
- [x] Task 5: `lantern_anchor.gd`, `lift_station.gd`, the `Fx.EFFECTS` row (AC4, AC5)
- [x] Task 6: `Player._handle_interact()` (AC6)
- [x] Task 7: `DiveState.is_deeper()`, `World.offer_respawn()`, the respawn at an entry object (AC7, AC8)
- [x] Task 8: `World.rest()` and `rested` (AC9)
- [x] Task 9: `deposited` in `RESUME_KEYS` (AC10)
- [x] Task 10: `m1_shaft.txt` and the respawn sweep (AC11, AC12)
- [x] Task 11: DevTools: overlay 3's entries, overlay 2's ember line (AC13)
- [x] Task 12: tests, ledger, docs, green, export (AC14–AC19)
  - [x] `smoke_anchors.gd` + `tests/rooms/anchors/t_anchors.txt`; the loop on `m1_shaft` (AC15)
  - [x] the changed tests of AC16; red-checks in a scratch copy of `game/`, recorded
  - [x] `deferred-work.md` (AC17), the docs of AC18
  - [x] `./run_tests.sh` → `== ALL GREEN`; `tools/export.sh` → `BUILD OK`
- [x] Task 13: **laptop look (sonlm)**, recorded in the Debug Log with the date and the build
  - [x] in a debug run with overlay 2 (backquote) and no `--room` / `--chain` / `--hp` (they detach the slot): walk over the station (cold → amber), bank some embers, land on the first anchor's ledge (right wall, about 1.4 screens down), die: the respawn is at that anchor with full HP; reach the second anchor (about 4.3 screens down) the same way
  - [x] fall through the floor hole, walk to the station, press ↓: `carried` goes to 0 and `deposited` up, HP is full, the enemies are back; touch the first anchor again and die: the respawn is at the anchor
  - [x] quit and start again: the player wakes at the station, `deposited` is kept, the lit lanterns are lit
  - [x] **Windows** (the exported build): rest twice, then look in `%APPDATA%\Godot\app_userdata\The Unbroken Chain (M1 prototype)\`: `slot_1.json` and `slot_1.json.bak` are there and no `.tmp` is left. **Browser** (the web build): rest twice, reload the page, and note whether the player wakes at the station (a look only: web persistence is Story 1.39's)
  - [x] verdicts: the three cells (Q1: keep, or name the cells to move); the look of a lit and an unlit lantern (Q2); whether the small snap onto the station's cell at a rest bothers (a note for 1.32)

### Review Findings

Code review 2026-12-03 of `421513a..b779c5e` (51 paths, 3,331 diff lines without this file and `sprint-status.yaml`): the code half (`game/` + `tools/`, 2,438 lines) went to the Blind Hunter and the Edge Case Hunter, the whole diff with this story to the Acceptance Auditor. The tree was at `b8ef6bc`, three merged pieces of work later (fast fall, the hit burst's cap, two-hit crawlers), so every finding was checked again there: all of the ones below hold at HEAD. Blind Hunter (15 findings and 3 it could not settle from the diff), Edge Case Hunter (3), Acceptance Auditor (7); 28 raw, 23 after merging. Outcome: 2 decisions (sonlm, 2026-12-03: the recommended option each time), 12 patches applied, 0 deferred, 11 dismissed. The suite at HEAD before any patch: `== ALL GREEN (41 tests)`, 3355 `ok`; after: `== ALL GREEN (41 tests)`, 3380 `ok`. `tools/export.sh` on the patched tree, before the commit: `BUILD OK builds/20261203-b8ef6bc-dirty` (web download 11.1 MB gzip, the web smoke 7 passed).

The Acceptance Auditor found no AC built differently from its text and no project-context rule broken; its findings are test gaps, stale text and the record. One deviation is declared in the Completion Notes and accepted here: AC16 lists "`test_fx`: the `anchor_light` row", and `test_fx` was not edited (it holds every row to the caps by rule and names none).

Probe on 4.7.2 (in a scratch copy of `game/`): with `chain.break_chain()` removed from `_finish_rest()`, `smoke_anchors` fails 1 check, so `test_rest_banks_a_live_chain` does hold AC9 step 2 (the Blind Hunter asked whether the Player's own tick banked the chain first). Red-checks of the two decided changes, same way: with `rest()` back on `has_entry()`, `smoke_anchors` fails 4 (`rest('spawn')` rests and reports `rested('spawn', 30)`); with the room check taken out of `_finish_rest()`, it fails 4 and the runner counts 1 engine error (HP 4, 0 carried, 30 deposited, no `rested`: the half-done rest as it was built).

A note on the record, not a finding to fix: Task 13's three verdicts (the cells, the lanterns, the snap) are written from sonlm's one sentence, "Everything in part 1 seems fine", and the two things the Completion Notes asked to be looked at (a cache beside an anchor, the hoverer on `anchor_m1_2`'s row) have no answer of their own. The ids are save data; the cells can still move without renaming them.

- [x] [Review][Decision] A rebuild that fails inside a rest leaves the rest half done — `_finish_rest()` heals, deposits, resets the dive and sets the respawn point, then `_swap_room()` builds the room. If that build fails (the room file no longer validates: an edited file in an editor or debug run, never from an exported PCK), the player is killed by the backstop with the deposit and the emptied dive in memory, no save and no `rested`. AC9 step 6 says exactly this, the Debug Log (item 10) says it is not tested, and the ledger has no item. All three layers raised it. Options: check `RoomLoader.inspect(room_id)` first and refuse the rest with one warning before anything changes, with a test (a room in an added root under `user://`, rewritten between the build and the rest); or keep it as built and add only the test of step 6; or leave it. [`game/scripts/world/world.gd:172`]
  - **sonlm, 2026-12-03: check first, refuse.** `_finish_rest()` asks `RoomLoader.inspect()` after the death check and before anything changes: an unknown room, a room with errors or one that no longer lists the id releases the swap with one `push_warning` and stops. This replaces AC9 step 6's outcome for a room that is already broken; the old branch after `_swap_room()` stays as a backstop that no test reaches. `smoke_anchors`' `test_rest_refused_by_a_broken_room` (a copy of `t_anchors` under `user://`, rewritten without its station's `obj=` line while World stands in it): no signal, HP 2, 30 carried, 0 deposited, the player alive, one warning, and a rest once the file is whole again.
- [x] [Review][Decision] `World.rest()` takes any entry of the room, not only a station — the one id check is `_room.has_entry(station_id)`, which is also true for `spawn`, `up`, `down` and every anchor. `rest(&"up")` would heal, deposit and write a resume point in the top opening, where an arrival is still falling. Only `LiftStation` calls it today, but it is a public command reached through the `world` group. AC9's text is "the current room has no such entry", so this is as specified. Options: require an entry object (`_room.entry_objects.has(id)`: an anchor or a station, both stand on a floor); or require a station; or leave it. [`game/scripts/world/world.gd:164`]
  - **sonlm, 2026-12-03: entry objects only.** `rest()` refuses an id that is not in `_room.entry_objects`; AC9's "the current room has no such entry" now reads "no such entry object". `offer_respawn()` is unchanged (`spawn` is a valid offer). `smoke_anchors`' `test_rest_entry_objects`: `spawn`, `up` and `down` do nothing, and an anchor's id rests (the near-miss).
- [x] [Review][Patch] The rest's event-order check passes when an event is missing: `find()` returns −1, which is less than any index [`game/tests/smoke_anchors.gd:694`] — fixed: the three indices are read first and the first must be ≥ 0
- [x] [Review][Patch] The standalone case compares the room with itself (`h.room == room`) and says "walking onto an anchor" of a player it placed [`game/tests/smoke_anchors.gd:763`] — fixed: the room and its station must still stand in the tree; "an anchor the player stands on lights"
- [x] [Review][Patch] `offer_respawn()`'s `true` ("the point moved") is asserted nowhere; every check is of `false` [`game/tests/smoke_anchors.gd:326`] — fixed: `test_respawn_point` asserts the `true` of a deeper offer, and the `false` of a higher one after it
- [x] [Review][Patch] The comment for `SaveWarnings` sits above `Stub` [`game/tests/smoke_anchors.gd:28`] — fixed; the class is now `Warnings` with a `prefix`, so the broken-room case counts World's warning with it
- [x] [Review][Patch] `respawn_errors()`'s comment says "nothing may walk into a player who has just appeared"; the rule sees spawn cells only, never a walk or a drift [`game/tests/room_sweep.gd:286`] — fixed: the comment says spawn cells only, and that the drift on `anchor_m1_2`'s row was measured by hand
- [x] [Review][Patch] A persistent legend row with no `kind` would demand an id that starts with `_`; no test holds every persistent row to a kind [`game/scripts/world/room_loader.gd:282`] — fixed: `test_room_loader` holds every persistent `SPAWNS` row to a non-empty kind
- [x] [Review][Patch] The reserved entry names are written out again in overlay 3 beside `RoomLoader.ENTRY_NAMES` [`game/scripts/dev/overlays.gd:278`] — fixed: overlay 3 reads `RoomLoader.ENTRY_NAMES`
- [x] [Review][Patch] A room whose only entries are entry objects (no `P`, no exit): `--room=` refuses it ("no P and no exit to start at") and `smoke_rooms` skips its lurker checks with an `ok`. No such room exists yet [`game/scripts/dev/dev_tools.gd:303`, `game/tests/smoke_rooms.gd:171`] — fixed: `DevTools.pick_entry()` falls back to the first entry object, and `smoke_rooms` stands its player through the new pure `RoomSweep.start_entry()` (`record()` gained `entry_ids`), with a firing sample and a near-miss in `test_room_sweep`
- [x] [Review][Patch] Comments that still say the old thing: `enter_room()` "and later a station", `_swap_room()` "otherwise … (an exit)", "a handler may call enter_room() again (… a station)", and `save_now()`'s callers "arrive in Stories 1.24, …" [`game/scripts/world/world.gd:120`, `game/scripts/core/game.gd:209`] — fixed in `world.gd` (three comments) and `game.gd`
- [x] [Review][Patch] The art total still reads "10 PNGs, about 6.0 KB"; there are 12 (6,541 bytes) [`docs/component-inventory.md:359`] — fixed: "12 PNGs, about 6.4 KB"

## Dev Notes

### What this story is (and isn't)

It gives a death somewhere to come back to and a dive somewhere to end. After it, touching a lantern lights it and moves the respawn point down the shaft, ↓ at the station heals, banks the carried embers for good, brings the enemies back and writes the first save made in play, and the loop through the floor hole makes that repeatable.

**Not here, each with its owner:** the rest sequence (embers flying, the count-up) and the station menu (1.32); the ↓ glyph prompt on the station (ledger → 1.32, after 1.31's `GlyphPrompt`); HP pips, ember rows and the autosave icon (1.25); "Not saved" and web persistence (1.39); the save on quitting at a lit anchor (1.34); a death card between the death and the respawn (1.29); sound (E3); the real station, fast travel and the hub (4.8, E5); anchors placed through Layer 1 and Oda's lantern (E4); map icons (4.20); "no enemies within 2 screens of a station" (FR57, an E4 level rule: the placeholder shaft has hoverers 6 rows under the station).

### What exists today (read before editing)

- **`actors/player_input.gd`:** `interact` is an edge, already built and tested (1.8 D6): true on the tick ↓ crosses `INTERACT_FIRE` 0.6 while armed, on the floor, sideways under `MOVE_DEADZONE` 0.2; it re-arms under 0.3; `unlock()` disarms it. `consume(&"interact")` exists. Nothing in game code reads `input.interact` yet. `lock()` has one caller, the perf run (`dev/perf_run.gd`); gameplay has none, and this story adds none.
- **`actors/player.gd`:** tick order: `_tick_flash`, `_recover_squash`, (dead → return), `input.sample()`, `_tick_timers`, `_handle_snuff()`, `_handle_flare()`, `_handle_cling()` / horizontal / vertical / attack, `move_and_slide()`, the floor block (`chain.break_chain()` on every floor tick), `_process_swing()`, `_poll_contacts()`. `health` is per life (`Health.MAX` 4; `heal(n)` clamps and emits `changed` only when HP moved). `place_at(pos)` is the in-room teleport.
- **`world/world.gd`:** one swap path, `_swap_room(room_id, entry, respawn)`: `respawn = false` carries the living player over (position = `entry_position(entry)`, velocity zeroed unless the entry is `up`, interpolation reset); it spawns the slot's cache, seeds `_safe_pos`, snaps the camera, clears `_swap_pending`, then `Game.slot.visit()` and `room_entered`. `enter_room()` defers it. `_respawn_point()` is the dive's point, else `start_room` / `start_entry`. `_check_respawn_point()` clears a loaded point that `RoomLoader.inspect().entries` doesn't list. `_physics_process()` returns while `_swap_pending`. World ticks first, then the room's children, then the Player (it sits after `RoomHolder`).
- **`world/room.gd`:** `objects` (id → cell, already filled from `obj=`), `spawn_cell`, `exits`, `has_entry()` (a membership test), `entry_position()` and `ground_below()` (each with its own `spawn_cell if … else exit(entry).entry_cell`: the two places `entry_cell()` replaces), `spawn(scene, pos, args)` (asserts every arg key is a property of the node).
- **`world/room_loader.gd`:** `validate()` reads `obj=` into `objs` (ids) and `obj_cells` (`{cell, line}`: it will need the id too) and checks only "inside the grid"; `_build()` fills `room.objects` and spawns `SPAWNS` chars in grid order; `inspect()` lists `spawn` and the exit sides; `down_entry_cell()` holds the stand rule; `solid_at()`.
- **`rules/dive_state.gd`:** `set_respawn()` (returns at once on the same point), `reset()` (carried 0, the point empty, killed cleared; emits `carried_changed` and `respawn_changed`), `take_carried()`. **`rules/slot_state.gd`:** `set_flag(id)` / `has_flag(id)` / `flag_set(id, value)` (no caller yet; flags are saved sorted under `"flags"`; a load or reset emits `flag_set` for each flag that changed), `deposit_from(dive)` (no caller yet; returns the amount), `RESUME_KEYS`.
- **`core/game.gd`:** `save_now()` writes the slot with `resume_room` / `resume_entry` taken from the dive's point, beside `dive.to_dict()`; on success it moves the slot's resume point and `_resume`; on failure it warns, emits `save_failed` and leaves `_resume` alone. `save_progress()` lays `_resume` over the live slot for `RESUME_KEYS`. Both return `ERR_UNCONFIGURED` until `boot()`, `load_slot()` or `new_game()` ran. `World._ready()` boots `Game` only when World is the current scene.
- **`objects/ember_cache.gd` + `.tscn`:** the shape to copy for a polled `Area2D` (layer 0, mask 2, not monitorable; the `is_in_group(&"player")` and `is_dead` checks; `Fx.unshaded()` on the sprite; a `Game.slot` signal connected to a method).
- **`tests/room_sweep.gd`:** `record()` (lenient header facts: `objs` are ids only), `arrival_errors()`, `_is_enemy()` (skips persistent kinds), `ARRIVAL_CLEAR_CELLS` 3. **`tests/room_harness.gd`:** `WorldStub` has `play_rect()` and `current_room()` only.
- **`dev/overlays.gd`:** `room_items()` (mode 3, tested in `smoke_dev_tools`); mode 2's HP line is the pure static `hp_text(hp, invuln)`, tested in `test_dev_args`.
- **`rooms/l1/m1_shaft.txt`:** 22 × 105; `P` at (3, 5) on the start ledge (row 6, columns 0–6); wall ledges at rows 24 and 72 (right) and 57 (left); walkers on the row-41 ledges, the row-85 platform and the floor; the floor hole at columns 1–2; `down` arrives at (3, 102).
- **Sprite pipeline:** `tools/sprites/<name>.txt` grids with chars from `palette_edge.txt` (`.` transparent, `0`–`3` the Edge ramp, `L` `#ffd27a`); frames split by exactly one empty line become one horizontal strip (`hframes`); `python3 tools/build_sprites.py`. Never hand-make a PNG.
- **Strings:** this story adds no player-facing text, so no key and no `.translation` change.

### Decisions

Story-author decisions; sonlm can veto any before dev. Q1 and Q2 below were answered by sonlm on 2026-11-27 with the defaults the story uses.

- **D1: Scope.** In: the interact path, the two objects, the legend and validator, entry objects, the respawn rule, the rest, the save fix, the shaft's three objects, DevTools' two lines, tests, docs and the ledger. Out: see "What this story is (and isn't)".
- **D2: the Player runs the interact; objects only answer.** The intent is the Player's and is true for one of its ticks. An object that read `player.input.interact` from its own tick would read it a tick late (room children tick before the Player) and would have to know about `PlayerInput`. So the Player asks group `interactable`, and an interactable is any node with `can_interact(body)` and `interact(player)`: the NPC (E5) and the journal object (E4) join the same way.
- **D3: one char per kind, one flag for "is an entry".** `A` and `S` are legend rows like `c` and `L`; `entry = true` says the id is a respawn point. A gate or a hoard (E4) is persistent without being an entry.
- **D4: the lit flag is the object's id, and lighting does not save.** `Game.slot.set_flag(&"anchor_m1_1")`: Story 4.1 migrates "lit flags for `anchor_m1_*` and `station_m1_top`" and 4.4 keeps world-object flags on `set_flag()`, validated against room-header ids. No progress save on a touch: R14's list of progress moments is sonlm's and does not hold it, a save there would show the autosave icon on every lantern (UX-DR112), and a lit flag lost to a hard quit costs one more touch. The flags are written by the next resume save (a rest; from 1.34, a quit at a lit anchor).
- **D5: "deeper" is the lower row in the same room; another room's point is always replaced.** One room is all E1 has. Rooms get a place in the layer with `map=` (Story 4.7), and the ledger hands the cross-room rule to that story. An empty point (the dive's start) is replaced by the first thing touched.
- **D6: an anchor offers itself on every tick it is touched.** The epic's case, "after a rest at the top station, touching an already-lit deeper anchor makes it the respawn point again", then needs no memory of who was offered what, and a player who respawns on an anchor is handled too.
- **D7: the rest is instant and does not lock input.** Everything it changes is state; the rebuild is one deferred call. The sequence the player watches (1.32) starts from `rested` and is the first thing in gameplay that needs `lock()`, so the ledger's lock item moves there. A chain is banked first as a backstop; on the floor it is already 0.
- **D8: after a failed rest save, memory stays the truth, and `deposited` is a resume key.** Undoing the deposit would mean that in a session where every save fails (site storage blocked in a browser) no rest ever banks anything. So the deposit stays, and the doubling is stopped where it happened: a progress save writes the last resume save's `deposited`, as it already does for the cache. Nothing spends deposited embers in E1; the ledger gives the first spend to E5.
- **D9: `read_slot()` does not learn to read a `.tmp`.** The case is a crash between two system calls on Windows, and its cost is the one save being made. Reading `.tmp` adds a third file to a judgement that already has five outcomes for two files. Task 13 looks at what Windows leaves behind; the item closes on that.
- **D10 (Q2): a lit lantern is a sprite, not a light.** Lights are the cost centre (6 on screen, and the player and five flares already fill it), and a `LightSource` would make every anchor a decoy, which no document asks for. Unshaded art reads in the dark, cold or amber. Story 4.6 draws the real ones and can ask again.
- **D11 (Q1): the station on the start ledge, the anchors on the two right-hand wall ledges.** (5, 5), (20, 23), (20, 71): the station is on the only way off the start ledge, so every dive lights it; the anchors are places a player must choose to land (a landing banks the chain), 1.4 and 4.3 screens down. No enemy moves. The left ledge at row 57 would be more even but has a hoverer 2 cells away. sonlm approves or moves them after playing, as with the shaft itself (1.5 D1).
- **D12: the 3-cell rule covers respawns.** sonlm set it for an arrival from below (1.10 D11): nothing may walk into a player who has just appeared. A respawn on an anchor is the same moment.
- **D13: the objects do nothing without World's commands.** They find the world by group and check `has_method()`. Under `RoomHarness` (the bot, `smoke_moves`, the lurker checks) an anchor still lights, and nothing else happens.
- **D14: docs move with the code** (the 1.19–1.23 practice).
- **D15: overlay 2 shows carried and deposited** (`ember_text()`). Dev-only text; without it Task 13 cannot see a deposit.

### What the rules already imply (so the dev doesn't "fix" them)

- **A rest in the middle of a dive moves the respawn point up.** Rest at the top with the point at the lower anchor, and the point is the station until that anchor is touched again. That is the epic's own sentence.
- **A rest brings the lurkers back to rest too**, and frees every flare: the room is rebuilt.
- **The cache is not touched by a rest** (AR13): it is spawned again by the rebuild, and it is still destroyed by the next death.
- **A death on Normal right after a rest drops nothing:** carried is 0. Deposited embers are never at risk.
- **The player is healed before the deposit**, and neither depends on the other; the order is the architecture's, and 1.32's sequence shows it in that order.
- **`rested` fires after `room_entered`:** a listener sees the new room, the healed HP and the deposited total together.

### Risks and traps

- **`rest()` runs inside the Player's `_physics_process`** (through `interact()`). Building a room there is the one thing `_swap_room()`'s callers must never do: `rest()` only sets `_swap_pending` (so the exit poll, an offer and a second rest are ignored in between) and defers everything else, state changes included (AC9).
- **The station that was pressed is freed by its own rest.** Its `interact()` has returned by then (the rebuild is deferred); nothing may hold it afterwards. A test finds the station again in the new room, by position.
- **`Area2D` overlaps lag a physics step** after a spawn, a move or a teleport: `can_interact()` right after `place_at()` is false. Tests wait two physics frames; the object must not "fix" this with a distance check that disagrees with its shape.
- **Tick order:** World, then the room's objects, then the Player. An object's poll sees the player where the last tick left it; `offer_respawn()` therefore runs from a room child's tick, where `_swap_pending` may already be true (ignore the offer then).
- **Existing fixtures break under AC2** and must be fixed, not exempted: `t_dev_room.txt` (a `lamp_…` object on an empty cell) and `bad_duplicate_id.txt` (its two lines sit on `.` cells, and its test wants exactly one message). `test_room_sweep`'s `record()` case uses `parse()` only and is never validated, so its `obj=a@1,1` stays.
- **Pins that move:** `test_room_loader`'s `inspect(m1_shaft)` "entries exactly down, spawn, up"; `smoke_dev_tools`' `entries == ["down", "spawn", "up"]` and the `lamp_t_dev_room_1` object; `test_state`'s `RESUME_KEYS`.
- **The three objects are live in every build of `m1_shaft`.** A `world.tscn` test whose player stands on one of their cells now sets a flag and the dive's point, and its next death respawns there, not at `P`. One is known: `smoke_embers`' `SPOT_A` is the first anchor's cell (AC16). A position probe at story creation found no real-World case crossing the station's cell; `smoke_bot` crosses it under `RoomHarness` only (a flag, no point). The web smoke's key test (`tools/web_smoke/smoke.spec.js`, on the release web build with no `?room=`, so the slot is attached) only taps each key once per round, ArrowLeft as well as ArrowRight: a few pixels each way from `P`, and the station's cell starts 19 px from the body's edge, so it is not reached and its ArrowDown rests nothing. If a later smoke holds a key there, the station lights and ↓ saves into the smoke's own browser profile, which is harmless. `smoke_dev_tools` asserts "DevTools never writes the respawn point" on `t_swap_a`, which has no object.
- **`t_dev_room`'s anchor must be off every DevTools case's path**, or its "a death respawns at P" premises fail for the same reason.
- **`set_flag()` on an already-set flag emits nothing**, and a load emits `flag_set(id, false)` for every flag the new slot lacks: the sprite follows the signal, never a cached bool.
- **A freed object passed to a typed parameter is a script error on 4.7.2.** `interact()` receives a living player; nothing here stores a node across the rebuild.
- **`Game.slot` in `_ready()` of a room child is fine** (the Ember Cache does it); `RoomLoader` itself must stay slot-free.
- **Lint:** `objects/` may ask `is_in_group(&"player")` (`light_query` covers `actors/` only); `player.gd` must not name a station class or read `Input`; no `print(`, no `free()`, no `PointLight2D.new(`; state only through rule methods (`set_flag`, `set_respawn`, `deposit_from`, `heal`), never a field write on `Game.slot` / `Game.dive`.
- **`save_now()` in a test writes only when the test armed it:** point `Game.store.dir` at a temp folder and call `Game.load_slot(1)` first, and again after every `reset_for_tests()`.
- **`Health.reset()` is not a heal:** it also clears invulnerability and always emits. The rest uses `heal(Health.MAX)`.
- **Probe on 4.7.2, don't assume:** (a) `Area2D.overlaps_body()` for a body that entered on the previous physics step, and for one that was teleported in this tick; (b) that a node freed by the deferred rebuild while its `interact()` call is still on the stack earlier in the same frame raises nothing. Record both in the Debug Log.

### From Story 1.23 and the recent commits

- **The 1.23 review's patches are this story's checklist:** a rule that runs before the state it reads is updated needs the tick order written beside it (the cling-start tick); a test's premise is asserted, not assumed (a `(premise)` check before the real one); a stated behaviour with no assertion is a finding; a value protected in content gets a pure sweep with a firing sample and a near-miss, never a runtime clamp; docs that still say the old thing are a finding (AC18's list).
- **Engine claims are probed in a scratch copy of `game/`** (the 1.20–1.23 reviews); the two in Risks are this story's.
- **Red-checks are recorded** in the Debug Log with the mutant and the failing checks (AC16's six).
- **Where the suite stands:** `== ALL GREEN (37 tests)`, 2,950 `ok`, `BUILD OK` at `421513a`; this story adds one test file (38).
- **Commits on `feat/m2-e1`** follow `feat: story 1.24 …` for the implementation and `fix: story 1.24 code review, …` after the review; the export needs nvm's Node 24 on PATH (`$HOME/.nvm/versions/node/v24.22.3/bin`).

### Project Structure Notes

- New: `game/scripts/objects/lantern_anchor.gd`, `lift_station.gd` (+ `.gd.uid`); `game/scenes/objects/lantern_anchor.tscn`, `lift_station.tscn`; `tools/sprites/lantern_anchor.txt`, `lift_station.txt`; `game/art/lantern_anchor.png`, `lift_station.png` (+ `.import`); `game/tests/smoke_anchors.gd` (+ `.gd.uid`); `game/tests/rooms/anchors/t_anchors.txt`. The architecture's layout already names both object scripts.
- Changed: `world/room_legend.gd`, `world/room_loader.gd`, `world/room.gd`, `world/world.gd`, `actors/player.gd`, `rules/dive_state.gd`, `rules/slot_state.gd`, `core/fx.gd` (one row), `dev/overlays.gd`; `rooms/l1/m1_shaft.txt`; tests `test_room_loader`, `test_room_sweep`, `room_sweep`, `smoke_rooms`, `test_state`, `test_saves`, `smoke_world`, `smoke_dev_tools`, `test_fx` (the row); fixtures `tests/rooms/bad_duplicate_id.txt`, `tests/rooms/dev_tools/t_dev_room.txt`; a comment in `actors/player_input.gd`.
- Not changed: `core/game.gd` (the save commands already do what the rest needs), `core/save_store.gd` (D9), `actors/player_input.gd`'s logic, `rules/health.gd`, `rules/sensing.gd`, the light budget, `strings.csv`, `export_presets.cfg` (new scenes and art are resources; `rooms/*.txt` already covers the shaft; `tests/*` stays out of release), the slot format's version (`Migrations.VERSION` stays 1: no key is added, and the format freezes at 1.41).
- Dependencies point one way: `objects/` uses `rules/` (through `Game.slot`), `core/` (`Fx`) and reaches World only through the `world` group; `rules/dive_state.gd` mentions no `Node`, `Game` or `Engine`; `actors/player.gd` knows the group name `interactable` and two method names, no class from `objects/`.
- Commit `.gd.uid` and `.import` files with their sources.

### Project Context Rules

- State in pure objects; write only through rule methods that emit (lint `state_write`). `Game` keeps the same `slot` and `dive` all session: `dive.reset()` resets in place.
- Gameplay reads `PlayerInput` intents, never `Input`; gameplay movement lives in `_physics_process`; `reset_physics_interpolation()` after every teleport (the swap already does it).
- Room swaps are deferred and go through World's one swap path; the old room leaves the tree before it is freed.
- Runtime and legend spawns go through `room.spawn(scene, pos, args)` (args before `add_child`); the room owns and frees them.
- Actors and objects find each other by group and duck typing, never node paths; contact is polled (`get_overlapping_bodies()`), not `body_entered`.
- Levels are text; the legend lives only in `world/room_legend.gd` and `docs/rooms.md` (docs first); persistent objects carry header ids that are globally unique and never renamed once testers have saves.
- Content errors are a pure validator's error list (`push_error` and a refused build at load); tests inspect the list. A new per-room rule is a pure function in `tests/room_sweep.gd` with a firing sample and a near-miss.
- Only `Game` commands save or load; failures surface as signals, never a crash or a pause. A key a progress save must not move goes in `SlotState.RESUME_KEYS`.
- Things that must read in the dark use `Fx.unshaded()`; no new `Material` per object; every new effect adds an `Fx.EFFECTS` row.
- Every `PointLight2D` is a `BudgetLight`; this story adds none.
- Sprites only through `tools/build_sprites.py`; `L` (`#ffd27a`) is the only amber.
- Tests: `test_*` / `smoke_*` names, `ok` / `FAIL` lines, no `ERROR:` line; guarantees compare with `Spec` (`Spec.MAX_HP`), never the value under test; pick targets by position, not group index; "tests green; needs a laptop look".
- Every deferred item gets an owner line, assigned by the agent that defers it.
- No tool or library is added; Godot 4.7.2 only (for an API in doubt, Context7 or a probe, not memory).

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.24] (FR13, FR26, FR27, FR28, FR39, AR25, AR26, AR33, R16); FR12, FR22, FR29, AR13, AR14, AR24, AR38, UX-DR88, UX-DR112, UX-DR118; neighbours 1.8 (the `interact` intent), 1.21 (the saves), 1.22 (`deposit_from()`), 1.25 (HUD, autosave icon), 1.32 (rest sequence, station menu), 1.34 (quit at a lit anchor), 1.39 (save failure), 4.1 (the `m1_*` migration), 4.7 (`map=`), 4.8 (the final station)
- [Source: _bmad-output/planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/gdd.md#Respawn and rest points, #Lift Station, #Health and damage (M2), #Economy (three risk stages), Platform-Specific Details → Saves]; decision-log.md (2026-11-10 Hub and Lift Station; R14, R16)
- [Source: _bmad-output/game-architecture.md#State Management, #Scene Structure and Rooms, #Level Authoring, #Data Persistence, #3. Safe-Cut Room Flow (the rest flow), #Entity Patterns (the `A` legend sample)]
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/EXPERIENCE.md] Interaction Primitives (Interact, One-press rest), State Patterns (Rest, Autosave, Save failed); DESIGN.md Colors → Reserved ("a lit lantern anchor burns amber (it holds your spark)")
- [Source: _bmad-output/implementation-artifacts/deferred-work.md] "`lock()` mid-move…"; "Overlay 3 draws only the `spawn` / `up` / `down` entries"; "A saved anchor or station is not yet an entry World accepts"; "Windows and the browser have never run a save"; "A deposit whose resume save fails is written twice by the next progress save"
- [Source: _bmad-output/implementation-artifacts/1-21-save-store.md] D5 (the resume point follows the dive's point), D6 (the snapshot), D7 (arming), D13 (a saved point World can't use)
- [Source: _bmad-output/implementation-artifacts/1-22-three-ember-stages-the-ember-cache-and-difficulty-tiers.md] the `EmberCache` shape; D5 (the cache as a resume key); D7 (`RoomLoader` stays slot-free)
- [Source: docs/rooms.md] the file format, the legend, the validator's error list, the room checks

## Questions for sonlm (answered 2026-11-27)

- **Q1: where the station and the two anchors stand in the shaft.** Default (D11): the station at (5, 5) on the start ledge; the anchors at (20, 23) and (20, 71), on the right-hand wall ledges about 1.4 and 4.3 screens down, with no enemy moved; approved or moved at the laptop look (Task 13). Alternative: the second anchor on the left ledge at (2, 56), about 3.3 screens down (more even), moving the hoverer at (4, 56) two cells right.
  **sonlm 2026-11-27: the right ledges** (D11 stands; the cells are approved or moved after playing, Task 13).
- **Q2: does a lit lantern cast light?** Default (D10): no. It is an unshaded sprite that turns from cold to amber; it takes no slot of the 6-light budget and lurkers ignore it. Alternative: a small amber light of the lowest rank (dimmed first when the budget is full), still ignored by lurkers; or a light that lurkers sense, like the Ember Cache.
  **sonlm 2026-11-27: sprite only** (D10 stands).

## Dev Agent Record

### Agent Model Used

Claude Fable 5.2 (claude-fable-5-2), gds-dev-story, 2026-11-27.

### Debug Log References

- **Order of work:** Task 1's `SPAWNS` rows preload the two scenes, so the legend does not compile until Tasks 4 and 5 exist. Tasks 1, 3, 4 and 5 landed together (sprites, scenes, scripts, legend, build), then Task 2's validator with its fixtures, then 6–11; the suite was run whole after that batch and again at the end. The checkboxes follow the story's list, not that order.
- **Probe (a), 4.7.2 (Risks), `Area2D.overlaps_body()`:** in a scratch copy of `game/`, a 16 × 16 area on layer 0 / mask 2 in `m1_shaft` and a harness player. After `place_at()` onto the cell: `overlaps_body()` false and an empty list on the same tick, **false after one `physics_frame`, true after two** (and after three and four). Walking in: the body's rect overlaps the area's from tick 11, `overlaps_body()` is true from tick 12 (a lag of one step). So `can_interact()` is `overlaps_body(body)` with no distance check, and `smoke_anchors` waits `STEP` = 4 physics frames after every teleport (two for the list, one for the object's poll, which runs before the Player's tick, one spare).
- **Probe (b), 4.7.2 (Risks), a node freed by a deferred rebuild while its own method is on the stack:** an `Area2D` whose `interact()` calls `host.rebuild.call_deferred(self)` (which removes it from the tree and `queue_free()`s it) and then goes on: the call returns normally, the node is still valid when it returns, and after the frame the rebuild has run and the node is gone. No error line. `LiftStation.interact()` therefore needs no guard, and nothing holds the station afterwards.
- **Probe (c), 4.7.2, a `_ready()` override:** `class Derived extends Base` with its own `_ready()` and no `super` call: the base's `_ready()` does **not** run (`base_ready=false`); with `super._ready()` both run. `LiftStation._ready()` calls `super._ready()` first, and `test_room_loader` pins that a station's frame follows its flag.
- **The first whole run after the code (before any test was touched)** failed where the story said it would: `test_room_loader` (the `bad_duplicate_id` message, `inspect(m1_shaft)`'s entries), `test_state` (`RESUME_KEYS`), `smoke_dev_tools` (the two `t_dev_room` pins), and `smoke_embers` with `SCRIPT ERROR: Cannot call method 'is_queued_for_deletion' on a previously freed instance` at `test_second_death` (the `SPOT_A` trap of AC16). Nothing else moved: no other World test crosses the station's or an anchor's cell.
- **Red-checks (AC16), each mutant applied to a scratch copy of `game/` and restored; the failing checks:**
  1. *The offer made only on an unlit touch* (`if is_lit(): return` before the `set_flag` in `lantern_anchor.gd`) → `smoke_anchors` fails 3: "touching the lit anchor 1 makes it the point again" (got the station), "a death then respawns at anchor 1" (got (72, 52), the station), and the shaft loop's "anchor_m1_1, already lit, is touched again and is the point again".
  2. *`is_deeper()` with `>=`* → `test_state` fails "the same room, an equal row is not deeper (near-miss)"; `smoke_anchors` fails "offering the point itself again, or P on the same row, is false". The second check was added because of this run: before it `smoke_anchors` passed under the mutant (`set_respawn()` returns at once on the same point, so nothing visible changed in that room).
  3. *The rest without `dive.reset()`* → `smoke_anchors` fails 5: "the killed walker is back", the signal order (no `respawn('', '')`), the nothing-carried rest, "an enemy killed in the same frame … is back", and the shaft loop's "the enemy is back (got 35 hoverers)".
  4. *The rest done at once inside `rest()`* (`_finish_rest(station_id)` with no `call_deferred`) → `smoke_anchors` fails 6: the premise "a kill marked right after rest() is called, before the rest has run" and "an enemy killed in the same frame … is back" (walkers 1 before the kill was made: the rest had already run, so the kill landed in the new dive and stayed), "a player that dies right after rest() is called gets no rest", "nothing deposited and not healed (got 30 deposited, HP 4)", the Hard death's cost (0 lost: the 30 were already deposited), and "a second rest() in the same frame is ignored" (two rests).
  5. *The rest without `set_respawn()`* → `smoke_anchors` fails 9: the signal order (the point arrives after `rested`, from the station's own touch poll on the next tick, which is why the mutant looks harmless in play), the nothing-carried rest, the respawn after a death in the rest's own tick, "rest() while dead … the point unchanged", and five in the real-save case: the file's resume point and dive are empty, so the load wakes the player at `P` in the start room.
  6. *`"deposited"` out of `RESUME_KEYS`* → `test_saves` fails 3: "a progress save after it writes the tier and 40 embers in all, never 80 (got 40.0 deposited + 40.0 carried)", "a load of it holds … 0 deposited and 40 carried (got 40, 40)", "40 embers in all"; `test_state` fails the `RESUME_KEYS` pin.
- **Stated behaviours that had no assertion (found at the dev's own check before hand-off, then tested and red-checked; game code unchanged, so build `20261127-673dc56` stands):**
  7. *AC6, the pick among several interactables:* every room has one station, so "nearest, a tie to the lower x, then the lower y, never group order" was untested. `test_nearest_interactable()` adds shapeless stubs in the order group order gets wrong. Mutant *the first in the group* (`if best == null:`) → 5 fail; mutant *no tie rule* (`d < best_d` only) → 3 fail ("a tie goes to the lower x", "then to the lower y", and the tally). The tie offsets are 8 px, inside one float binade, with the equal distances asserted as a premise.
  8. *AC9 step 2, a live chain banked first:* `test_rest_banks_a_live_chain()` calls `rest()` for a player in the air holding 3 links: the 6 held embers arrive in `deposited` and `rested` carries 6. Mutant *no bank* → "got 0 deposited, 6 carried" (the floor tick after the rebuild banks them into the new dive instead). On the floor the Player's own tick has always banked first, which is why ↓ never shows this.
  9. *AC7, a point that is replaced:* `test_points_that_are_replaced()` sets a point in another room (a far lower row) and a point in this room that the room does not list, each while standing on anchor 1: both are replaced, with no script error, and a listed deeper point is kept (near-miss). Mutant *the unlisted point kept as this room's with a row* → the unlisted case fails.
  10. *AC9 step 6, a failed rebuild inside a rest* is **not tested**: it needs a room that validates at one build and fails at the next. It is `_swap_room()`'s own backstop (the player dies, the swap is released), and `_finish_rest()` only adds "then no save and no `rested`" behind `_player_alive()`.
- **`smoke_anchors` notes:** its `_wipe_tmp()` first ran `DirAccess.get_files_at()` on a folder that did not exist yet, which prints an engine `ERROR:` and fails the runner; it asks `dir_exists_absolute()` first. `_obj()` returns null for an id the current room does not hold, so a case that lands in the wrong room fails its checks instead of raising a script error (seen under mutant 5). It adds only `tests/rooms/anchors` as a root: `tests/rooms/` holds a duplicate id on purpose.
- **The validator's one-fault-one-message cases:** an obj line whose id is an entry name still claims its cell and takes no prefix check, so `obj=spawn@1,2` on an `A` gives exactly the one message; a line that shares a cell takes the prefix check too (two faults, two messages); a line on a non-persistent cell takes neither. `test_room_loader`'s `_test_obj_rules()` compares the whole list for each.
- **`World.offer_respawn()` and a point this room does not list:** the dive's point reaches `DiveState.is_deeper()` with an empty `than_room` (no usable point), never with this room's id and an invented row. `_check_respawn_point()` clears such a point at boot, so in E1 this is a backstop.
- **The rest's log line** goes through `Log.info(Log.SAVE, …)` as AC9 says: `rest at <station>: <n> deposited, <total> in all, save <result>`. `Log.info` prints in every debug build, so the tests' output shows it; `--log=save` adds the save store's own lines.
- **Art:** `lantern_anchor.png` is 20 × 16 (two frames of 10 × 16: a lantern on a post), `lift_station.png` 32 × 24 (two frames of 16 × 24: a frame with a hanging lantern, drawn 4 px up so its bottom is on the floor). Cold uses palette `1`–`3`, lit swaps the lantern's inside for `L`. `build_sprites.py` rewrote no other PNG (`git status` shows only the two new ones).
- **Full run (Task 12):** `./run_tests.sh` → `== ALL GREEN (38 tests)`, 3203 `ok` lines (1.23's review: 37 tests, 2950), plus `test_chain_state`'s `ALL PASS`, which prints no `ok` lines; no `SCRIPT ERROR` / `ERROR:` line. Per changed test: `smoke_anchors` 144 (new; 128 at the export, 16 added after it with no game code changed), `test_room_loader` 188, `test_room_sweep` 88, `test_state` 264, `test_saves` 267, `test_dev_args` 151, `smoke_world` 106, `smoke_dev_tools` 165, `smoke_embers` 66, `smoke_rooms` 103. `tools/export.sh` (Node 24.22.3 from nvm) at commit `673dc56` → `== BUILD OK builds/20261127-673dc56, web download 11.1 MB (gzip; raw 40.8 MB), licences in 4 folders, PCK files windows 120 / linux 120 / web 120 / web_debug 128, 97 s` (1.23: 108 / 108 / 108 / 116: the two scenes, two scripts and two sprites with their imports). The web smoke passed on both web builds: its single key taps beside `P` do not reach the station's cell, as the story's Risks said.
- **Laptop look (Task 13), sonlm, 2026-11-29, build `20261127-673dc56`** (web debug build through the tunnel with overlay 2, then the Windows release build). The guide's six browser steps and three Windows steps were the task's subtasks. sonlm's report: "Everything in part 1 seems fine". Asked which save checks were actually looked at, sonlm chose "Both were as expected": the Windows folder (`%APPDATA%\Godot\app_userdata\The Unbroken Chain (M1 prototype)\`) held `slot_1.json` and `slot_1.json.bak` with no `.tmp` left after two rests, and the browser woke the player at the station after a reload. Verdicts, from "seems fine": the three cells are kept (Q1), the lit and unlit lanterns read (Q2), and the small snap onto the station's cell at a rest does not bother (no note for 1.32). No fault was reported in any step. The server ran nothing new for this: no game code changed since the build.

### Completion Notes List

- **AC1–AC3 (legend, validator, build):** `RoomLegend.SPAWNS` rows `A` and `S` (`persistent`, `entry`, `kind`) with `is_persistent()` / `is_entry()` / `kind_of()`. `RoomLoader.validate()` gained the six errors (an entry-name id; a line on a non-persistent cell; two lines on one cell; a wrong prefix; a persistent char with no line; an entry kind not on a standing cell). `_build()` spawns a persistent char with its header id in a merged copy of the args and fills `Room.entry_objects`; `Room.entry_cell()` is the one place an entry becomes a cell, and `has_entry()` stays a membership test. `inspect().entries` lists entry-object ids without building.
- **AC4–AC6 (objects, interact):** `LanternAnchor` (an `Area2D`, polled touch, lit = the slot flag of its own id, sprite follows `flag_set`, the offer on every touched tick, no light and no `LightSource`) and `LiftStation extends LanternAnchor` (group `interactable`, `can_interact()` = `overlaps_body()`, `interact()` lights itself and asks the world to rest). `Player._handle_interact()` runs right after `_tick_timers()`: the nearest interactable in range, a tie to the lower x then the lower y, no consume. `Fx.EFFECTS` row `anchor_light`.
- **AC7–AC9 (the rules in World):** `DiveState.is_deeper()` (pure, static); `World.offer_respawn(entry) -> bool`; `World.rest(station_id)`, which only claims the swap and defers `_finish_rest()`: a live chain banked, `heal(Health.MAX)`, `deposit_from()`, `dive.reset()` + `set_respawn()`, the one swap path with the living player, `Game.save_now()`, then `rested(station_id, n)` after `room_entered`. A death in the rest of the tick cancels the rest; a failed rebuild stops before the save. `_respawn()` and `enter_room()` are unchanged.
- **AC10:** `"deposited"` joined `SlotState.RESUME_KEYS`; `game.gd` is unchanged.
- **AC11–AC12:** `m1_shaft` holds `station_m1_top@5,5`, `anchor_m1_1@20,23`, `anchor_m1_2@20,71` (Q1, sonlm 2026-11-27: the right ledges). Its comment cites that answer and says the cells are approved or moved at the laptop look: **no approval date is written until Task 13**. `RoomSweep.record()` gained `entry_cells`, `respawn_errors()` runs in `smoke_rooms` on every swept room; `m1_shaft` passes at 3 cells and would fail at 4 (the hoverer at (16, 21)).
- **AC13:** overlay 3 lists entry objects as `entry` items, sorted as Strings with the rest (the three fixed names were in `spawn`, `up`, `down` order before; nothing read that order); overlay 2 draws `Overlays.ember_text()` under the HP line. `t_dev_room`'s object is `anchor_t_dev_room_1@1,7`.
- **AC14–AC16 (tests):** new `tests/smoke_anchors.gd` (144 checks, 16 cases, on `tests/rooms/anchors/t_anchors.txt` and, for the epic's loop, on `m1_shaft`). Changed: `test_room_loader` (the legend, 22 validator cases, the build and the objects' own state on an inline room, the shaft's pins, `inspect()`), `test_room_sweep` (`entry_cells`, `respawn_errors()` with firing samples and near-misses, `_is_enemy()` for `A` and `S`), `test_state` (`is_deeper()`, `RESUME_KEYS`), `test_saves` (the ledger's order and its control), `smoke_world` (a saved anchor point is kept), `smoke_dev_tools` and `test_dev_args` (AC13), `smoke_embers` (`SPOT_A` one column left of the anchor). `test_fx` needed no edit: its row checks read `Fx.EFFECTS` and pass with `anchor_light`. No threshold was loosened.
- **AC17 (ledger):** closed the overlay-3 entries, the saved anchor point and the double deposit. The `lock()` item moved to **Owner: Story 1.32**. Three new items, each with its owner: depth across rooms → **Story 4.7**; the first spend of deposited embers must move the resume snapshot too → **E5** (the first shop story, 5.9); the ↓ glyph prompt on the station → **Story 1.32**. "Windows and the browser have never run a save" **stays open, owner Story 1.24 (Task 13)**: it closes on what the laptop shows; D9's answer (no `.tmp` read) is recorded in it.
- **AC18 (docs):** `docs/rooms.md` (the legend rows, the obj rules, the six errors, the persistent build, the Room API, the respawn sweep, "Adding a char"), `docs/project-overview.md`, `docs/development-guide.md` (overlay 2's ember line, overlay 3's entry objects, the probed frame maths, two Common Tasks rows), `docs/architecture.md` (a new "Anchors, interact and the rest" flow, the state and test rows, the gap rows), `docs/component-inventory.md`, `docs/source-tree-analysis.md`, `_bmad-output/game-architecture.md` (the rest flow as built, entry objects, `deposited` among the resume keys), `_bmad-output/project-context.md` (the "Story 1.24 added …" sentence, the interactable rule, the rest rule, `RESUME_KEYS`, Last Updated), the GDD (two bullets under Respawn and rest points) and its `decision-log.md` (a 2026-11-27 entry: Q1, Q2, D4, D5, D7, D8). Also `game/README.md`'s controls table: the ↓ row said "does nothing yet", and the Light row still said a tap does nothing (a leftover from 1.23), both now say what is built. The docs were written by a forked run of this agent from the finished code; the check counts they quote were read from the final run.
- **Not changed, as the story says:** `core/game.gd`, `core/save_store.gd`, `PlayerInput`'s logic (one comment), `rules/health.gd`, the light budget, `strings.csv`, `export_presets.cfg`, `Migrations.VERSION`.
- **Two things for the laptop look that the tests can't judge (Task 13, Q1's verdict):**
  - *A cache beside the anchor.* A life that respawns on an anchor and dies before it lands anywhere else drops its cache on the anchor's own ledge (the last floor it stood on is the respawn spot), so the next life wakes on it and takes it at once. This is Story 1.22's closed item ("A cache on the respawn spot comes back at once", kept by sonlm as rare and small) with a new place to happen: every anchor, not only `P`. The amount is still the embers of one fall, since a Normal death leaves nothing carried. `smoke_embers`' old `SPOT_A` showed it by accident (AC16). No change made: it is the decided rule; say at the look whether it still reads as rare.
  - *The hoverer on `anchor_m1_2`'s row.* The hoverer at (15, 71) is on the anchor's own row, 5 cells away; the static sweep cannot see drift. Its drift is `crawler_hover_drift` 10 px each side of x 248, and the respawned body's left edge is at x 323: it cannot reach. The nearest to `anchor_m1_1` is (16, 21), two rows up.
- **Status:** Tasks 1–12 done; **Task 13 (the laptop look) is sonlm's**, so the story stays `in-progress` until it is done, on build `20261127-673dc56`: the three cells (Q1), the look of a cold and a lit lantern (Q2), the snap onto the station's cell at a rest (a note for 1.32), and the first save on Windows and in the browser. Tests green; needs a laptop look.
- **Task 13 (2026-11-29):** sonlm's laptop look passed on build `20261127-673dc56`. The room file's comment now carries the approval of the three cells; the ledger item "Windows and the browser have never run a save" is closed on what the laptop showed. Status → `review`.

### File List

- `game/scripts/world/room_legend.gd` (modified: the `A` and `S` rows, `is_persistent()`, `is_entry()`, `kind_of()`)
- `game/scripts/world/room_loader.gd` (modified: `ENTRY_NAMES`, the obj rules in `validate()`, the persistent build, `inspect()`'s entries)
- `game/scripts/world/room.gd` (modified: `entry_objects`, `entry_cell()`, `has_entry()`, `entry_position()`, `ground_below()`)
- `game/scripts/world/world.gd` (modified: `rested`, `offer_respawn()`, `rest()`, `_finish_rest()`, comments)
- `game/scripts/objects/lantern_anchor.gd` (new), `game/scripts/objects/lantern_anchor.gd.uid` (new)
- `game/scripts/objects/lift_station.gd` (new), `game/scripts/objects/lift_station.gd.uid` (new)
- `game/scenes/objects/lantern_anchor.tscn` (new), `game/scenes/objects/lift_station.tscn` (new)
- `game/scripts/actors/player.gd` (modified: `_handle_interact()`)
- `game/scripts/actors/player_input.gd` (a comment)
- `game/scripts/rules/dive_state.gd` (modified: `is_deeper()`)
- `game/scripts/rules/slot_state.gd` (modified: `RESUME_KEYS`)
- `game/scripts/core/fx.gd` (modified: the `anchor_light` row)
- `game/scripts/dev/overlays.gd` (modified: `room_items()`, `ember_text()`, overlay 2's ember line)
- `game/rooms/l1/m1_shaft.txt` (modified: the station and two anchors)
- `tools/sprites/lantern_anchor.txt` (new), `tools/sprites/lift_station.txt` (new)
- `game/art/lantern_anchor.png` (new, built), `game/art/lantern_anchor.png.import` (new), `game/art/lift_station.png` (new, built), `game/art/lift_station.png.import` (new)
- `game/tests/smoke_anchors.gd` (new), `game/tests/smoke_anchors.gd.uid` (new), `game/tests/rooms/anchors/t_anchors.txt` (new)
- `game/tests/room_sweep.gd` (modified: `record()`'s `entry_cells`, `respawn_errors()`), `game/tests/smoke_rooms.gd` (modified: runs it)
- `game/tests/test_room_loader.gd`, `test_room_sweep.gd`, `test_state.gd`, `test_saves.gd`, `test_dev_args.gd` (modified)
- `game/tests/smoke_world.gd`, `smoke_dev_tools.gd`, `smoke_embers.gd` (modified)
- `game/tests/rooms/bad_duplicate_id.txt`, `game/tests/rooms/dev_tools/t_dev_room.txt` (modified)
- `game/README.md` (modified: two rows of the controls table)
- `docs/rooms.md`, `docs/project-overview.md`, `docs/development-guide.md`, `docs/architecture.md`, `docs/component-inventory.md`, `docs/source-tree-analysis.md` (modified)
- `_bmad-output/game-architecture.md` (modified), `_bmad-output/project-context.md` (modified)
- `_bmad-output/planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/gdd.md` (modified), `decision-log.md` beside it (modified)
- `_bmad-output/implementation-artifacts/deferred-work.md` (modified)
- `_bmad-output/implementation-artifacts/sprint-status.yaml` (modified)
- `_bmad-output/implementation-artifacts/1-24-interact-lantern-anchors-and-lift-station-rest.md` (this file)

### Change Log

- 2026-12-03: Code review (Review Findings above): 2 decisions by sonlm and 10 patches, all applied. `World.rest()` takes an entry object only and asks `RoomLoader.inspect()` before the rest changes anything (a room that can't be built again: one warning, no rest); `DevTools.pick_entry()` and `smoke_rooms` (through the new `RoomSweep.start_entry()`, with `record().entry_ids`) start a room that has only anchors or stations at one of them; overlay 3 reads `RoomLoader.ENTRY_NAMES`; `smoke_anchors` gained two cases and three stronger checks (159 checks), `test_room_sweep` 94, `test_dev_args` 153, `test_room_loader` 190; stale comments in `world.gd` and `game.gd`; docs (`docs/architecture.md`, `component-inventory.md`, `development-guide.md`, `game-architecture.md`, `project-context.md`, the decision log). Changed in the review: `game/scripts/world/world.gd`, `game/scripts/core/game.gd`, `game/scripts/dev/dev_tools.gd`, `game/scripts/dev/overlays.gd`, `game/tests/room_sweep.gd`, `game/tests/smoke_anchors.gd`, `game/tests/smoke_rooms.gd`, `game/tests/test_dev_args.gd`, `game/tests/test_room_loader.gd`, `game/tests/test_room_sweep.gd`. `./run_tests.sh`: `== ALL GREEN (41 tests)`, 3380 `ok`; `tools/export.sh`: `BUILD OK builds/20261203-b8ef6bc-dirty`. Nothing a player sees in a shipped build changed, so no laptop look. Status → done.
- 2026-11-29: Task 13 done: sonlm's laptop look passed on build `20261127-673dc56` (cells kept, lanterns read, the rest's snap is fine, the save files on Windows and the reload in the browser as expected). `m1_shaft.txt`'s comment carries the approval; the ledger's Windows-and-browser save item is closed; no game code changed. Status → review.
- 2026-11-27: Tests only, after the export: `smoke_anchors` gained three cases (the Player's pick among several interactables, a live chain banked by a rest, a respawn point in another room or one the room does not list), each red-checked; no game code changed.
- 2026-11-27: Story 1.24 implemented (Tasks 1–12): the legend's `A` and `S` with the validator's obj rules, entry objects in the room build, `LanternAnchor` and `LiftStation` with their placeholder sprites, the interact path (`Player._handle_interact()`, group `interactable`), `DiveState.is_deeper()` with `World.offer_respawn()`, `World.rest()` and `rested` (the first save made in play), `deposited` as a resume key, the station and two anchors in `m1_shaft`, the respawn sweep, DevTools' entry objects and ember line, `smoke_anchors` and the changed tests, the ledger and the docs. Task 13 (the laptop look) is open.
