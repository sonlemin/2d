---
baseline_commit: 8a58c25
---

# Story 1.27: Alert frame, off-screen stirring and flare cost

Status: done

**Type:** dev, with two human gates: the art sheet (Task 3: the glow, the eye art, the hatch) and the laptop look (Task 13). Q1 and Q2 (end of this file) were answered by sonlm on 2026-12-10: the 0.35 s wait, and the eye on the side edge. · **Epic:** 1, Kit v2: Fair Deaths, Full Move Set · **Checkpoint:** CP2 Kit (1.16–1.30) · **Branch:** `feat/m2-e1`

## Story

As a player,
I want the gutters to warn me when a lurker stirs or telegraphs,
so that I hear and see it before it can reach me.

(The sound is E3's. This story draws the warning: the alert frame and eye, the eye at the play-area edge, and what a Flare Toss would cost.)

## Acceptance Criteria

All coordinates are screen pixels of the 480 × 270 view unless a line says "world". "Role" means `Game.palette.color(Palettes.Role.X)`. A tick is one physics tick, 1 / 60 s, counted as differences of `Engine.get_physics_frames()` handed in by `Gutters`. "On screen" is `World.play_rect().has_point(pos)` (AR20).

1. **A predator says what the HUD may draw of it.** (`scripts/actors/lurker.gd`; D1)
   - Three new public readers on `Lurker`, each one line: `telegraphing() -> bool` (`state == State.TELEGRAPH`), `hunting() -> bool` (`state == State.HUNT`, whatever the target) and `stir_level() -> int` (returns `stir`).
   - The HUD reads a node of group `predator` only through these, each guarded on its own by `has_method()`: no method, nothing drawn for it. A predator without them (E2's Weaver, until E2 answers UX O10) raises no frame, no cue and no hatch, and no error.
   - `state`, `stir` and `stirring` stay public as they are (tests and overlay 2 read them). Nothing under `ui/` reads `state` or `stirring`.
   - The class comment says the three are the HUD's contract and that the stirring sound (E3) reads `stir_level()` too.

2. **A telegraph that was cut short waits before the next one.** (Q1, sonlm 2026-12-10.) (`scripts/actors/lurker.gd`; D2; the ledger item "A lurker on the notice edge flips between TELEGRAPH and rest with no rate limit")
   - GDD first: Predators: Lurker, the Telegraph line gains "A lurker whose warning was cut short waits 0.35 s before it can start another." Then `tests/spec.gd`: `RETELEGRAPH_HOLD := 0.35`, with its `## GDD` citation of that line. Then the code.
   - `Lurker.RETELEGRAPH_HOLD := STIR_STEP_TIME` (game seconds). A private clock counts the game time since this lurker last left TELEGRAPH for rest (rows T1 and T2). It starts full, so a first telegraph is never delayed.
   - Row I1 (`_rest()` entering TELEGRAPH from IDLE or RETURN) fires only once the clock has reached the hold. While it waits, the lurker rests as if nothing were noticed: no target, no telegraph. `stirring` is worked out as today (false while a light is noticed).
   - Rows T3 and H3 (onto the player from a telegraph or a hunt) are not held: they are full telegraphs from an engaged state.
   - A telegraph that ran its full time and a hunt that ended do not start the clock: only a telegraph left for rest does.
   - `tests/fixtures/lurker_trace_m1.json` is not regenerated. If `smoke_lurker` `test_trace` changes by one tick, HALT and report: the fixture pins M1's behaviour.

3. **`Fx` holds the two pulses and declares five effects.** (`scripts/core/fx.gd`; D5, D6)
   - `ALERT_PULSE_HZ := 2.0`, `ALERT_DIM := 0.4`, `EDGE_GLOW_HZ := 2.0`, each with a `##` comment: unit, intent, source (GDD Lurker "pulsing red frame (≤ 2 Hz)"; EXPERIENCE A12 for the glow). `ALERT_DIM` is tagged "default, reviewed at 1.30".
   - `alert_alpha(ticks: int) -> float`: the alert frame's alpha `ticks` after it appeared. Under reduce flashing 1.0. Else `ALERT_DIM + (1.0 - ALERT_DIM) * pulse(ticks / 60.0 + 0.25 / ALERT_PULSE_HZ, ALERT_PULSE_HZ)`, so tick 0 is 1.0 (the frame appears at full strength) and it never leaves `[ALERT_DIM, 1.0]`. The 60 is `Engine.physics_ticks_per_second`.
   - `glow_mix(now: int) -> float`: how far the edge cue's glow is from its floor (0.0) toward full red (1.0) on physics frame `now`. Under reduce flashing 1.0. Else `pulse(now / 60.0, EDGE_GLOW_HZ)`.
   - `EFFECTS` rows, each with a `why`:
     - `alert_frame`: `PULSE`, `hz = ALERT_PULSE_HZ`, `fn = "alert_alpha"`, `reduced = "reduce flashing: solid, no pulse"` (UX-DR126).
     - `alert_eye`: `ONCE`, `fn = ""`, `reduced = ""`. Why: solid, it shows and hides with the frame, and the frame's 24-tick minimum holds it to 3 appearances a second at most.
     - `edge_glow`: `PULSE`, `hz = EDGE_GLOW_HZ`, `fn = "glow_mix"`, `reduced = "reduce flashing: steady at full strength"`.
     - `edge_cue`: `ONCE`, `fn = ""`, `reduced = ""`. Why: the eye's picture (none, half, open) changes at most once per 21 ticks (`HudEdgeCue.STEP_TICKS`), under 3 changes a second; its height follows the lurker, which is motion.
     - `cost_hatch`: `ONCE`, `fn = ""`, `reduced = ""`. Why: a pattern in the gutter colour over lit segments, a change of shape; it follows the frame's hold, `stir`'s step and a hunt, and the player's own hits and tosses.
   - `pulse()`'s comment already names the alert frame: keep it true.
   - `warm_up()` is unchanged: the new parts draw plain rects with no material.

4. **One predator red, held by a test.** (`scripts/core/palettes.gd`, `scripts/actors/lurker.gd`, `scenes/actors/lurker.tscn`, `tests/test_palettes.gd`; D7, D8)
   - `Palettes` gains the instance reader `glow() -> Color`, which returns `glow_floor(_zone)`: the HUD reads the floor through `Game.palette`, never by zone id (E4's cross-fade will blend it).
   - The lurker's wall glow is predator red: `Lurker._ready()` sets `_glow.color = Palettes.RED`, and the `color = Color(1, 0.25, 0.2, 1)` line leaves `lurker.tscn`. A demoted glow's fallback sprite takes the same red (`BudgetLight._sync_sprite()` copies `color` on every sync); a `smoke_lurker` check holds both: the light's colour is `d9473f`, and so is the sprite's once the budget has demoted it.
   - The epic's clause "no `Color(1, 0.35, 0.3)` or `#ff594d` remains in the code" is already true at the baseline (Story 1.26 deleted the loss popup; `shaft.gd` went in 1.7). This story holds it: `test_palettes` gains a pure `m1_red_hits(text: String) -> Array` and a case that walks every `.gd` and `.tscn` under `res://scripts` and `res://scenes` and finds none of: `ff594d` in any case; `Color(1, 0.35, 0.3` and `Color(1, 0.25, 0.2` with `1` or `1.0`, `0.35` or `.35`, any spacing. Each pattern has a firing sample and a near-miss (`Color(1, 0.36, 0.3)`; `ff594e`).

5. **`HudArt` tokens and the eye grids.** (`scripts/ui/hud/hud_art.gd`)
   - Tokens, each with its DESIGN citation: `ALERT_FRAME := 1`, `ALERT_EYE_TOP := 68`, `EYE_W := 7`, `EYE_H := 5`, `EDGE_CUE_INSET := 2`, `EDGE_CUE_MARGIN := 8`, `HATCH_PITCH := 3`, `PLAY_X := GUTTER_W` (60) and `PLAY_END := VIEW_W - GUTTER_W` (420).
   - The two gutter rects the frame outlines: `GUTTER_RECTS: Array[Rect2] = [Rect2(0, 0, 60, 270), Rect2(420, 0, 60, 270)]`, built from the tokens.
   - Grids copied from DESIGN Shapes: `EYE_OPEN` (7 × 5: `..XXX..`, `.X...X.`, `X..X..X`, `.X...X.`, `..XXX..`) and `EYE_HALF` (7 × 3: `.XXXXX.`, `X..X..X`, `.XXXXX.`). The 7 × 1 closed eye is not added (D10).
   - `HATCH` (12 × 6), the cells a hatched segment draws in the gutter colour: a cell (dx, dy) is `X` when `(dx - dy) % 3 == 0`: rows `X..X..X..X..`, `.X..X..X..X.`, `..X..X..X..X`, then the same three again. 24 of the 72 cells.
   - The glow's tokens after the art sheet (Task 3). The default drawn until then is variant A: `GLOW_W := 2`, `GLOW_CORE := 9`, `GLOW_TAIL := 2`, `GLOW_TAIL_ALPHA := 0.5`, and `CUE_SPACE := GLOW_CORE + 2 * GLOW_TAIL + 1` (14).
   - The header comment's list of parts names the two new ones.

6. **`HudAlert` draws the frame and the eye.** (new `scripts/ui/hud/hud_alert.gd`, `HudAlert`; D3, D5)
   - `MIN_TICKS := 24` (EXPERIENCE State Patterns, Alert: "at least 400 ms"; D8 of the UX defaults, reviewed at 1.30).
   - `show_alert(on: bool, now: int)`, once per tick from `Gutters`; `on` = some predator is telegraphing this tick.
     - Hidden and `on`: it appears on this tick.
     - Shown: it stays while `on`, and after `on` ends until `now - appeared >= MIN_TICKS`. So a telegraph of one tick shows it for 24 ticks, and a full 0.9 s telegraph for its 54.
     - A telegraph that starts while it shows changes nothing: one frame, and the pulse runs on from the tick it appeared (overlapping telegraphs merge; UX-DR39).
   - `shown() -> bool`. `reset()` hides it at once, with no hold left.
   - `shapes()` while shown: `HudArt.outline()` of each of `HudArt.GUTTER_RECTS` (eight rects: rows y 0 and y 269 across x 0–59 and x 420–479, columns x 0, 59, 420 and 479 from y 1 to y 268, each corner once) in `Color(Palettes.RED, Fx.alert_alpha(now - appeared))`, and `HudArt.EYE_OPEN` at x 447–453, y 68–72 (`RIGHT_ICON_X`, `ALERT_EYE_TOP`) in solid `Palettes.RED`. Hidden: nothing.
   - The eye never pulses. It clears the chain number (the 32 px digits end on y 47, 23 with the pop) and the meter (segment 20's top is y 87).
   - It redraws when it appears, when it hides, and on a tick whose alpha differs from the last drawn; under reduce flashing that is twice per alert.
   - Nothing here is read from game time: the pulse and the hold count HUD ticks, so they run through a hitstop and a pause (the lurker's telegraph stands still there and the frame stays).

7. **`HudEdgeCue` draws the eye at the play-area edge, with its glow.** (new `scripts/ui/hud/hud_edge_cue.gd`, `HudEdgeCue`; D4, D9, D10, D11, D12; FR18, UX-DR43, UX-DR9; the ledger item "The edge cue draws only for a lurker off screen")
   - Pure static `cue_for(play: Rect2, pos: Vector2, stir: int) -> Dictionary`, world values in: `{want, side, row}`.
     - `want` = 0 when `play.has_point(pos)`, else `stir`. A lurker on screen never has a cue, whatever its `stir` (the 8 px band stirs; a telegraphing lurker's `stir` is still falling).
     - `side` = -1 (left) when `pos.x < play.get_center().x`, else 1 (right). (Q2, sonlm 2026-12-10: the side edge.) In a 22-column room every lurker is level with the view sideways, so this is the rule the shipped shaft uses.
     - `row` = `clampi(floori(pos.y - play.position.y), 10, 259)`: the eye's centre row, level with the lurker and clamped so the open eye keeps 8 px to the top and the bottom of the play area.
   - `STEP_TICKS := 21` (0.35 s; `Lurker.STIR_STEP_TIME` in ticks, the test's copy comes from `Spec.STIR_STEP`). Per lurker (keyed by instance id) the part keeps `shown` (0, 1 or 2) and the tick it last changed. `shown` takes `want`'s value only when they differ and at least `STEP_TICKS` have passed since the last change; a lurker first seen changes at once. So one cue's picture changes at most 3 times in any 60 ticks, however the lurker flips across the play rect's edge.
   - `show_cues(seen: Array[Dictionary], now: int)`, once per tick from `Gutters`: one entry per predator with `stir_level()`, `{id, want, side, row}`. A lurker that is no longer listed loses its entry at once (a freed room). `reset()` forgets every entry.
   - What is drawn for a lurker with `shown` 1 or 2:
     - The eye in solid `Palettes.RED`: `EYE_HALF` on rows `row - 1` to `row + 1` at `shown` 1, `EYE_OPEN` on rows `row - 2` to `row + 2` at `shown` 2. Left: x 62–68. Right: x 411–417.
     - The glow, variant A until Task 3 picks (D11): a strip on the two play-area columns between the gutter and the eye, x 60–61 on the left and x 418–419 on the right. Core: rows `row - 4` to `row + 4`, opaque, in `Game.palette.glow().lerp(Palettes.RED, Fx.glow_mix(now))`. Tails: rows `row - 6` to `row - 5` and `row + 5` to `row + 6` in `Color(Palettes.RED, GLOW_TAIL_ALPHA)`.
     - The glow shares no pixel with the eye's 7 × 5 box, so the eye always stands on the play area and reads at the glow's weakest.
   - The core is never weaker than the floor: on every tick its colour is between `Game.palette.glow()` and `Palettes.RED`, and its contrast against the zone's index 0 is at least 3.0 (UX-DR9).
   - The glow is never drawn alone, and the eye is never drawn without it (UX-DR129).
   - Two cues on one side whose rows are less than `CUE_SPACE` (14) apart: one is drawn, the one with the higher `shown`; on a tie the one with the lower `row`, then the lower instance id. The other keeps its pacing and is drawn again when it has room. The 21-tick rule is per lurker: which of two cues on one spot is drawn can change faster, when a bobbing view moves one of them in and out of the clamp. No shipped room has two lurkers that close (ledger, AC14).
   - While a cue is shown its row follows the lurker every tick (the view scrolls): a new place, the same picture.
   - It redraws when any cue's picture, side or row changes and, while a cue is shown and reduce flashing is off, on every tick the core's colour changes.
   - Not here: no cue for a lurker that hunts off screen (it is not stirring, and its telegraph was seen; ledger, AC13).

8. **`HudMeter` hatches what a toss would take.** (`scripts/ui/hud/hud_meter.gd`; D3; UX-DR38)
   - `show_cost(on: bool)`, once per tick from `Gutters`; `hatched() -> int` returns how many segments are hatched now: `ChainState.flare_cost(lit())` while `on`, else 0. So 0 at 0 and 1 links.
   - The hatched segments are the top `hatched()` lit ones:

     | Links | Cost | Hatched segments | Left after a toss |
     |---|---|---|---|
     | 2 | 1 | 2 | 1 |
     | 3 | 2 | 2–3 | 1 |
     | 5 | 3 | 3–5 | 2 |
     | 8 | 4 | 5–8 | 4 |
     | 20 | 10 | 11–20 | 10 |

   - A hatched segment draws its `HudArt.HATCH` cells in the GUTTER role and its other 48 cells in `Palettes.AMBER`, at `segment(n)`'s place: no pixel is drawn twice. An unhatched lit segment is the one amber rect it is today.
   - It hides on the tick `on` turns false or the count falls under 2, and follows the count on the tick it changes (a toss from 8 leaves 4 lit, of which 3–4 are hatched while `on`).
   - The falling segments of a broken chain are never hatched.
   - It redraws only when the hatched set changes.

9. **`Gutters` reads the predators and routes.** (`scripts/ui/gutters.gd`; D1, D3, D13)
   - Two new parts, added after `_meter` in this order: `HudAlert`, `HudEdgeCue`. Both get `refresh()` from `_apply_palette()`.
   - `_ready()` keeps `owner as World` in `_world` (null when built alone) and connects `world.room_entered` once, as a method: it calls `_alert.reset()` and `_cue.reset()`. `room_entered` fires on every build (a room exit, a respawn, a rest), so no warning from a freed room is left on screen; `bind_player()` needs no new line.
   - `_physics_process`, after the existing ticks: one pass over `get_tree().get_nodes_in_group(&"predator")` (skipped while `_world` is null) collects `alert` (any `telegraphing()`), `hunt` (any `hunting()`), `stir` (any `stir_level() > 0`) and the cue entries (`HudEdgeCue.cue_for(_world.play_rect(), n.global_position, n.stir_level())`). Then `_alert.show_alert(alert, now)`, `_cue.show_cues(entries, now)`, `_meter.show_cost(_alert.shown() or stir or hunt)`.
   - No signal on the lurker, no connection to it, and no `Lurker` type name in `gutters.gd`: the pass is duck-typed (AC1).
   - The header comment lists eight parts and the new session-long connection.

10. **HUD values are never recoloured.** (UX-DR29, FR19)
    - With the alert shown, `HudPips`, `HudEmbers`, `HudChainNumber`, `HudFrame` and `HudSaveIcon` draw the same shapes in the same colours as without it, and `HudMeter` differs only by the hatch cells.
    - Red appears in no part but `HudAlert` and `HudEdgeCue`, and in no `Label`.

11. **The stand-in goes.** (`scripts/dev/overlays.gd`; D14)
    - `stir_marker_at()` and `_draw_stir_markers()` are deleted, with their call and the two header lines that name them. Overlay 2 still labels each predator `stir N` on its own mark.

12. **Tests.** (new `tests/smoke_hud_alert.gd`; changes in Dev Notes, "Tests that change")
    - `smoke_hud_alert.gd` runs on the real `World` (`RoomHarness` has no `Gutters`), on `t_sensing` (one in-wall lurker at world (8, 200)), with the Player's physics off. A case places the player, then calls `snap()` on `World`'s `Camera` node, so the play rect is exact. Every size, coordinate, colour and tick is the test's own copy with its DESIGN, GDD or `Spec` citation, never read back from `HudArt`, `Fx` or the parts. Cases:
      - **art:** the two eye grids against DESIGN's rows; the frame's eight rects; the alert eye on x 447–453, y 68–72.
      - **alert:** a forced TELEGRAPH shows the frame and the eye on the same tick; alpha 1.0 on the first tick, inside `[0.4, 1.0]` after, and its turns at most `Spec.PULSE_HZ_MAX` a second over 600 ticks; a telegraph of one tick is drawn for exactly 24; a second lurker (spawned with `room.spawn()`) telegraphing inside the first one's leaves the alpha series unbroken and the frame up until the last one ends; with a telegraph flipped on and off every tick for 3 s the frame appears at most `Spec.FLASH_HZ_MAX` times in any 60 ticks; under reduce flashing the alpha is 1.0 on every tick and the part draws twice.
      - **never recoloured:** AC10, pixel for pixel, at chain 12 with HP 3 and embers held.
      - **cue:** the lurker 40 px above the play rect with a chain of 20: the half eye on the first tick, the open eye 21 ticks later, on the left at rows 8–12, with its glow; mirrored for a stand-in lurker in the right half; a lurker below the view sits at rows 257–261; a lurker level with the view sideways and 30 px outside it sits at its own row.
      - **cue only off screen:** in the 8 px band (on screen, `stir` 2) no cue; a telegraphing lurker on screen with `stir` still above 0 has no cue from 21 ticks after it came on screen at the latest, and never again while it stays.
      - **cue pacing:** the lurker moved across the play rect's top edge every tick for 3 s: the cue's picture changes at most `Spec.FLASH_HZ_MAX` times in any 60 ticks.
      - **glow:** in each zone over 120 ticks the core's colour stays between DESIGN's floor hex (`bb4038`, `b23d36`, `a63834`) and `d9473f`, with contrast at least 3.0 against the zone's index 0 (`2b1d14`, `1e1714`, `0d0b14`); its turns are at most `Spec.PULSE_HZ_MAX` a second; steady `d9473f` under reduce flashing; on every tick of every case, glow rects exist exactly when eye rects do.
      - **two cues:** two lurkers under the view on the left: one eye; the more open one; after it closes, the other.
      - **hatch:** the table of AC8 at 2, 3, 5, 8 and 20 links, pixel for pixel (24 gutter-role and 48 amber cells per hatched segment, none drawn twice); none at 0 and 1; shown while the lurker stirs in the band (on screen), through a telegraph and through a hunt of a flare stand-in; gone on the tick `stir` reaches 0 with nothing else left; a toss from 8 shows segments 3–4 hatched on the same tick; with the light flipped every tick and with the lurker flipped across the notice edge every two ticks, at a still chain, the hatch appears at most `Spec.FLASH_HZ_MAX` times in any 60 ticks.
      - **stir to hunt, drawn (AR50):** `smoke_lurker`'s `test_stir_to_hunt` scroll on the real World: while the lurker is off screen with `stir` above 0 the edge eye is drawn; on every TELEGRAPH tick the lurker is inside `play_rect()` and the frame and the alert eye are drawn; the HUNT comes after at least `Spec.TELEGRAPH_MIN` of such ticks; no tick has a hunting lurker that was not drawn telegraphing first.
      - **lifetimes:** a room swap, a respawn and a rest each leave no frame and no cue on the first tick of the new room; a pause keeps the frame up and pulsing; a new zone redraws both parts and the glow takes the new floor.
      - **binding and contract:** a node in group `predator` with none of the three methods changes nothing and logs no error; one with only `telegraphing()` raises the frame and no cue; `Gutters` is connected to `World.room_entered` exactly once, by a method; built alone (no owner) it reads no predator.
      - **redraws:** with no predator near, 60 ticks draw neither new part; under reduce flashing a shown frame draws nothing for 60 ticks.
    - In `smoke_lurker.gd` (AC2): the lurker flipped across the notice edge every two ticks for 3 s enters TELEGRAPH at most `Spec.FLASH_HZ_MAX` times in any 60 ticks; a first telegraph is not delayed; a re-notice 10 ticks after a cut telegraph starts its telegraph `Spec.RETELEGRAPH_HOLD` after the cut, and one 30 ticks after starts at once; T3 and H3 are not held; `test_trace` passes with the fixture untouched.
    - `test_fx`: the five rows hold the row rules; `alert_alpha` and `glow_mix` are named in `PULSE_MEASURED` with a case each (tick 0, the range, the measured rate against `Spec.PULSE_HZ_MAX`, the reduced value).
    - `test_palettes`: `glow()` follows `set_zone()`; the M1-red walk of AC4.
    - Red-checks in a scratch copy, each recorded with its mutant and the checks that failed: `MIN_TICKS` 23; the pulse restarts on a second telegraph; `cue_for()` ignores `has_point()`; `STEP_TICKS` 1; the core drawn at 70% red; the eye drawn without the glow; `hatched()` uses a floored half; the hatch reads `stirring`; `room_entered` not connected; the lurker's glow left white (no `color` line and no code), which must fail for the light and for its demoted sprite.

13. **Shots and the two gates.** (`tests/deck_mock.gd`, `tests/screenshot.gd`)
    - `alert_sheet` (Task 2), ×2 and ×3 with nearest, one page per zone: the half and the open eye with glow variants A, B and C on the 4 px gutter-coloured band and the wall beside it, on both sides; the right gutter at 12 and at 20 links with the frame at alpha 1.0 and at `ALERT_DIM` and the alert eye; the meter hatched at 2, 5, 8 and 20 links.
    - `hud_alert_<zone>_x2.png` and `_x3.png` from the real World: the whole view with a telegraphing lurker on screen (frame, eye, hatch), and with a lurker stirring under the view (edge eye, glow, hatch). The tool spawns a `Lurker` with `room.spawn()` and stops its tick to hold a state.
    - The shots of Stories 1.25 and 1.26 are shot again and compared by eye: none shows a frame, a cue or a hatch (their rooms hold no stirring lurker).
    - **Art sheet (Task 3) and laptop look (Task 13): HALT and ask at each. The agent never fills in a verdict.**

14. **Docs, ledger, green, build.**
    - The order in Dev Notes, "Docs to change". GDD and DESIGN before the code they describe.
    - `deferred-work.md`: the three items this story owns are closed with what was built and sonlm's words: the notice-edge flip (Q1's answer and AC2), the off-screen rule (AC7 and its test), and the popups item (this story adds no popup; the edge cue is the one thing it adds over the play area, paced and declared in `EFFECTS`). New, each with its owner line: "A lurker that hunts off screen has no edge cue" (→ **Owner: Story 1.30**, the kit playtest judges whether it is ever missed); "Two edge cues on one spot can swap faster than the cue step" (→ **Owner: E4**, the first rooms that place lurkers in pairs: a room rule or a paced slot); and anything Tasks 3 and 13 defer.
    - `cd game && ./run_tests.sh` → `== ALL GREEN`; `tools/export.sh` → `BUILD OK`.

## Tasks / Subtasks

- [x] Task 0: **Q1 and Q2 are answered (sonlm, 2026-12-10).** Q1: the 0.35 s wait, so AC2 and Task 9 stand. Q2: the side edge, so AC7's `side` and `row` rules stand as written.
- [x] Task 1: the predator contract and one red (AC1, AC4)
  - [x] `lurker.gd`: the three readers, `_glow.color`; `lurker.tscn`: the colour line out (that one line; the server is headless, nothing is re-saved)
  - [x] `palettes.gd`: `glow()`; `test_palettes`: `glow()` and the M1-red walk
  - [x] run the suite: green before anything else is touched
- [x] Task 2: `HudArt` tokens and grids; the `alert_sheet` shots into `builds/shots-1.27/` (AC5, AC13)
- [x] Task 3: **art sheet (sonlm). HALT and ask, with the shots and the laptop copy line.** One list, lettered keys:
  - [x] the glow: A, B or C, or name what to change (redraw, show again)
  - [x] the eye art, open and half: approve, or name what to change
  - [x] the hatch (gutter colour, every 3 px): approve, or name what to change
  - [x] the edge eye's place (2 px inside the edge, 8 px from the top and the bottom): approve, or name what to change
  - [x] record sonlm's words in the Debug Log with the date; apply them (DESIGN first: the `[ASSUMPTION — default, review]` tags on these four are settled or reworded)
- [x] Task 4: `Fx`: the constants, `alert_alpha()`, `glow_mix()`, the five rows; `test_fx` (AC3)
- [x] Task 5: `HudAlert` (AC6)
- [x] Task 6: `HudEdgeCue` (AC7)
- [x] Task 7: `HudMeter.show_cost()` and `hatched()` (AC8)
- [x] Task 8: `Gutters`: the two parts, `room_entered`, the predator pass (AC9, AC10)
- [x] Task 9: GDD first, `Spec.RETELEGRAPH_HOLD`, the restart hold in `lurker.gd`, the `smoke_lurker` cases (AC2)
- [x] Task 10: `overlays.gd`: the stand-in out (AC11)
- [x] Task 11: tests (AC12)
  - [x] `tests/smoke_hud_alert.gd`
  - [x] the edits to existing tests (Dev Notes, "Tests that change")
  - [x] the red-checks and the probes of "Risks and traps", recorded
- [x] Task 12: shots, docs, ledger, green, export (AC13, AC14)
  - [x] before the hand-over, a scripted run in `m1_shaft` on the real World (a scratch script, not a test) that gets the edge eye, the frame and the hatch from play alone: a chain held in the air near a lurker, and a flare tossed near one. Write Task 13's steps from what worked, with the place in the shaft; if nothing in the shipped room shows the edge eye in normal play, say so in the hand-over and give sonlm the `hud_alert` shots for it
- [x] Task 13: **laptop look (sonlm). HALT and ask; never fill in a verdict.** Recorded in the Debug Log with the date and the build.
  - [x] hand over `builds/shots-1.27/` and the build with the exact laptop lines (the jump-server form)
  - [x] what to do in the build, with the keys written out (`--room=m1_shaft --chain=20`; backquote twice for overlay 2, which names each lurker's state), written from Task 12's scripted run. A landing banks the chain and the light falls to 40 px, so nothing stirs for a player who stands: the eye at the edge needs a chain held in the air near a lurker that is just off screen (pogo in place over crawlers), or a burning flare or an Ember Cache near one. Then: watch the eye open; bring the lurker on screen and watch the frame through the telegraph; Snuff during a telegraph (the frame stays its 0.4 s); toss a flare while the meter is hatched; let it hunt the flare
  - [x] the same with `--set=reduce_flashing:true` (a solid frame, a steady glow)
  - [x] verdicts, one list with lettered keys, each keep or change: the frame's pulse (how deep, how fast); the eye in the gutter; the 0.4 s minimum; the edge eye and its glow in play; where the eye stands for a lurker under the view; the hatch (when it shows, how it reads at Deck size in `hud_alert_<zone>_x2.png`); the lurker's wall glow in the one red; the reduce-flashing run
  - [x] apply what sonlm changes (DESIGN first, then code and tests), run the suite again

### Review Findings

Code review 2026-12-22 of `8a58c25..0008f82` (43 paths, 5,155 diff lines; the tree was clean, and the palette merge that follows the range was left out as this file asks). **All three layers ran as independent reviewers and all three reported** (the Edge Case Hunter and the Acceptance Auditor stopped once when the session's login ran out and were resumed from where they stood). The Blind Hunter read the `game/` half alone (3,589 lines, no project access): 20 findings and 12 things it could not settle from the diff. The Edge Case Hunter traced the same half against a snapshot of the tree at `0008f82`, then checked the commit messages' claims: 9 findings. The Acceptance Auditor walked AC1 to AC14 as amended by sonlm's "Remove it" against the whole diff, the document hunks included, and read the brightness commit (`23b5645`) under its own heading: 15 findings on this story and 3 on that commit, and no acceptance criterion broken in the game code. 47 raw findings, 37 after merging. Every finding below was checked against the code or the document at the current commit by the reviewing session before it was sorted. Outcome: 1 decision (sonlm, 2026-12-22), 25 patches applied (sonlm: "Apply every fix", asked of the first 24; the 25th is one dead test line found while the review's open points were closed), 4 deferred with their owners, 8 dismissed. The suite before any patch, on `a8f0c6e`: `== ALL GREEN (44 tests)`, 4,107 `ok`; after: `== ALL GREEN (44 tests)`, 4,130 `ok` (`smoke_hud_alert` 149 checks, 126 before). `tools/export.sh` on the patched tree, before any commit: `BUILD OK builds/20261222-a8f0c6e-dirty` (web download 11.1 MB gzip, the web smoke 7 passed).

Measured by the reviewing session on scratch copies of `game/` (4.7.2, the working tree never touched):

- **The hatch's gap (the decision below), before the fix.** On the real World in `t_sensing`, a chain of 20, the lurker stirring at `stir` 2, then on screen and telegraphing, then off screen again: cut after 22, 25 or 30 ticks of telegraph the hatch never left (`stir` was still 1); cut after 40, 45 and 50 ticks it was off for 14, 9 and 4 ticks and came back when `stir` stepped up. A hunt of a flare stand-in that ended (the flare freed) while the player's light still stirred the lurker: off for 1 tick.
- **Two red-checks of lines the layers said no test holds, before any patch.** `_meter.show_cost(false)` taken out of `Gutters._on_room_entered()`: 1 `FAIL`, the room swap's ("hatched: 4" inside `room_entered`); the rest's and the respawn's checks passed without the line. The loop in `HudEdgeCue.show_cues()` that drops a cue whose predator is no longer listed, taken out: 0 `FAIL`.
- **The story's ten red-checks of AC12, run again on the committed tree** (`3e8ea53`; its tests were edited after they were first run: the eye's removal, the palette merge, this review): all ten caught. `MIN_TICKS` 23: 2 `FAIL`; the pulse restarts when a second predator starts to telegraph: 2 ("a second lurker telegraphing inside the first one's leaves one frame and the alpha series unbroken", and the flash cap's premise); `cue_for()` ignores `has_point()`: 8; `STEP_TICKS` 1: 2; the core from 70% red: 17; the eye without its glow: 25; a floored half: 1; `room_entered` not connected: 7; the lurker's glow left white (`smoke_lurker`): 3. **The hatch also reads `stirring`: 1, and only the source scan** ("gutters.gd … reads no `stirring`"). The two rate checks that caught it when the story ran it (30 and 10 appearances a second) pass now: with the hatch's own hold the raw flag can no longer make it flicker. What is left to hold there is the contract (AC1, AC9: nothing under `ui/` reads `stirring`), and the scan holds it.
- **The review's own changes, each red-checked on the patched tree** (`smoke_hud_alert`, 149 checks):

  | Mutant | Checks that failed |
  |---|---|
  | `HudMeter.COST_HOLD` 1 (no hold) | 10, among them "after a telegraph cut at 40, 45 and 50 ticks the hatch never leaves … (ticks without it: { 40: 14, 45: 9, 50: 4 })" and the hunt's "(ticks without it: 1)": the measured gap, as a test |
  | `COST_HOLD` 23 | 5: "the other 23 ticks of its hold (got 22)", the telegraph of one tick ("got 22 and 23"), out of reach, "one hunting tick in every 24: the hatch never leaves (off on 7 ticks)", and the one-tick gaps (14, 7 wanted) |
  | `COST_HOLD` 25 | 5: "got 24", "got 24 and 23", out of reach, and one hunting tick in every 25 never left (the premise: 1 appearance) |
  | `Gutters._on_room_entered()` without `clear_cost()` | 2: the swap with its chain still held, inside `room_entered` and on the new room's first ticks |
  | `stir_level()` read only for a `Node2D` again | 1: "one with only stir_level() that is no Node2D raises the hatch" |
  | the cue's pruning loop taken out | 2: the predator freed, and the predator taken out of the tree ("12 shapes left") |
  | the alert frame drawn in amber | 9, among them the two checks of patch 5 ("with the alert frame drawn", "raises the frame, in predator red") |
  | a falling segment drawn hatched | 1: "every falling pixel amber" |
  | a lurker harmful through its telegraph | 1: "it could not hurt on any tick before the hunt" |
  | the hatch reads `HudAlert.shown()` again | 1: after a telegraph of one tick, "got 40 and 23" |

**Decision (sonlm, 2026-12-22)**

- [x] [Review][Decision] The flare cost hatch dropped out and came back while a lurker was still a threat — the hatch showed while a lurker stirred, telegraphed or hunted (D3), read as `stir_level() > 0`, `HudAlert.shown()` and `hunting()`. `stir` falls to 0 through a telegraph or a hunt and can step up again only 21 ticks after its last step, so on the tick a telegraph was cut after its frame's minimum, or a hunt ended, all three were false for a moment though the lurker was at rest and stirring again: measured, the hatch was off for 4 to 14 ticks after a cut telegraph (up to 21 by the arithmetic) and for 1 tick after a hunt of a flare, then it was back. No breach of NFR8 (each term stayed on for 21 ticks or more); the stripes blinked out once and came back, on a meter sonlm had already called unclear. Also true, from the same cause: `hunting()` was read raw, so "Nothing unpaced is read, so the hatch can't flicker" held for a `Lurker` only because a hunt follows a full telegraph. [`game/scripts/ui/gutters.gd`, `game/scripts/ui/hud/hud_meter.gd`] — **sonlm: "Keep them 0.4 s longer".** The hatch has a hold of its own: `HudMeter.COST_HOLD` 24 ticks from the last tick a lurker was a threat, that tick included (`show_cost(on, now)`), as the frame has its minimum and the cue its step. `Gutters` hands it the readers as they are (`alert or stir or hunt`, no longer `HudAlert.shown()`), so after a telegraph of one tick the hatch and the frame end on the same tick, and two appearances of the hatch are at least 25 ticks apart whatever a predator's readers do. It still goes at once when the chain falls under 2 and on a new room (`clear_cost()`, no hold left). GDD first (Lurker, Telegraph), then DESIGN (front matter and Components), EXPERIENCE (Component Patterns), `epics.md` (UX-DR38 and this story's as-built line), the decision log; then the tests red (8 `FAIL`), then the code. New in `smoke_hud_alert`: `test_hatch_hold` (a `hunting()` flipped every tick never drops the hatch; one threat tick in every 25 gives 3 appearances a second and no more; one in every 24 never drops it; the chain's end is not held) and `test_hatch_no_gap` (the measured gap replayed with the real lurker: none left). **This rewrites three clauses of this story:** AC8's "It hides on the tick `on` turns false" (it hides 24 ticks after the last tick `on` was true, or at once with the chain), AC9's `_meter.show_cost(_alert.shown() or stir or hunt)`, and AC12's "gone on the tick `stir` reaches 0 with nothing else left"; D3's "hides at once" now holds for the chain and for a new room only. A hitstop inside the gap can stretch the lurker's 21 game ticks past the hold's 24 real ones; the const's comment says so.

**Patches (all applied)**

- [x] [Review][Patch] 1. Three comments still described the alert eye in the gutter, and the contract comment did not say which reader feeds which warning (`hunting()` stood beside "the edge cue", which it never feeds). [`game/scripts/actors/lurker.gd`, `game/tests/deck_mock.gd`] — fixed: `telegraphing()` is the alert frame, `stir_level()` the edge cue for a lurker off screen, and each of the three also raises the hatch; the mock's header says the gutter eye was on the sheet until the look that removed it.
- [x] [Review][Patch] 2. Two comments in `gutters.gd` were false as written: "Last, so the alert frame is drawn over HudFrame's rules" over `_alert` while `_cue` is added after it, and "the UI layer is World's last child" (DevTools and the light budget come after it). [`game/scripts/ui/gutters.gd`] — fixed: "after HudFrame … the edge cue is last"; the tick order as this story probed it. With the decision, "Nothing unpaced is read, so the hatch can't flicker" became the hold's own sentence.
- [x] [Review][Patch] 3. `stir_level()` was not read "on its own by `has_method()`" (AC1, AC9): it shared its `if` with `node is Node2D`, so a predator with the method that is no `Node2D` got no cue (right) and no hatch either (wrong). [`game/scripts/ui/gutters.gd`] — fixed: the level is read under `has_method()` alone, and only the cue's entry asks for a `Node2D`. `test_contract` holds it with a plain `Node` that stirs: the hatch, no cue, no frame (red-checked).
- [x] [Review][Patch] 4. `hud_edge_cue.gd`'s header said nothing is drawn for a lurker on screen and named neither price of the 21-tick step. [`game/scripts/ui/hud/hud_edge_cue.gd`] — fixed: "no cue is wanted" at `stir` 0 or on screen, and both prices are written (a cue can stay beside a lurker that has just come on screen; a cue can come back late for one that was on screen only for a moment), with the ledger's owner.
- [x] [Review][Patch] 5. `_alert_is(_alert_read().alpha)` compared the frame's alpha with itself, and `_alert_read()` answers -1 for a frame that is not predator red, so two checks passed for a frame in any colour. [`game/tests/smoke_hud_alert.gd`] — fixed: `_alert_drawn()` reads once and holds the alpha inside `[ALERT_DIM, 1.0]`; an amber frame now fails both (red-checked).
- [x] [Review][Patch] 6. The last check of `test_stir_to_hunt_drawn` could not fail: the loop stops at the first HUNT. [`game/tests/smoke_hud_alert.gd`] — fixed: it now holds that the lurker was harmless (`monitorable` false) on every tick before the hunt, through its stirring and through every tick the frame was drawn (red-checked with a lurker harmful through its telegraph).
- [x] [Review][Patch] 7. A check read its bound back from the part (`HudEdgeCue.STEP_TICKS`). [`game/tests/smoke_hud_alert.gd`] — fixed: the test's own 21, from `Spec.STIR_STEP`.
- [x] [Review][Patch] 8. "8 falling segments, whole and unhatched" never looked at a colour. [`game/tests/smoke_hud_alert.gd`] — fixed: every falling pixel is the amber (red-checked with a fall drawn hatched).
- [x] [Review][Patch] 9. The hatch's two flash-cap premises did not ask that the hatch ever left. [`game/tests/smoke_hud_alert.gd`] — fixed, and changed by the decision: with the hold the hatch no longer leaves in those two runs, which each now say so ("once seen it never leaves while the stir steps down and up again"), and the cap is held by `test_hatch_hold`, whose premise asks that the hatch came and went.
- [x] [Review][Patch] 10. The label "a hunt alone (off screen too: no cue, no frame) shows it" claimed what the case did not do. [`game/tests/smoke_hud_alert.gd`] — fixed: a hunting stand-in off screen at `stir` 0 shows the hatch, with no cue and no frame, all three asserted.
- [x] [Review][Patch] 11. `test_lifetimes` could not tell "the cost was cleared" from "the chain was emptied": a rest banks the chain and a death loses it before `room_entered`. [`game/tests/smoke_hud_alert.gd`] — fixed: the snapshot taken inside `room_entered` records the chain's count; the room swap's check says it is the one that holds the clearing (8 links still held, no hatch, and none on the new room's first ticks), and the rest's and the respawn's say the meter is empty either way. The Debug Log's reason for the line ("on a rest or a respawn") is wrong and is left as written; `gutters.gd`'s comment has the right one: a swap that arrives with its chain still held.
- [x] [Review][Patch] 12. No test freed or removed a predator while its cue showed, so the loop that drops an unlisted predator's cue could be deleted with the suite green. [`game/tests/smoke_hud_alert.gd`] — fixed: `test_cue_freed`, a stand-in freed and another taken out of the tree in a room that stays (red-checked: "12 shapes left").
- [x] [Review][Patch] 13. The M1-red walk's label said "predator red is Palettes.RED alone". [`game/tests/test_palettes.gd`] — fixed: "the three spellings of M1's two reds are gone (AC4)".
- [x] [Review][Patch] 14. The screenshot tool's telegraph view said "eyes open" and drew a slit, and the art sheet's backdrop was the one real-World shot without the `_no_warning()` guard. [`game/tests/screenshot.gd`] — fixed: the eyes' scale is set open after the look is set by hand, and the backdrop fails the tool if the shaft shows a warning of its own. The tool was run with a renderer after the change: `PASS`, 31 pictures (kept in `builds/shots-1.27-review/`, outside git); the reviewing session opened the telegraph view and the eyes are open. No verdict on how any of them look.
- [x] [Review][Patch] 15. `epics.md` still described the alert eye as built in four places. — fixed: FR19, Story 1.27's as-built line, UX-DR19's token list (which also gained the three glow tokens) and the note on what is left for E7.
- [x] [Review][Patch] 16. The UX spines still described it. — fixed: EXPERIENCE's Game Feel row, the Large HUD lines of both spines, the GDD note (marked as history), and the sentence on the HUD mock, which now flags the mock's frame (b) as it flags frame (d). The mock itself is not redrawn.
- [x] [Review][Patch] 17. `docs/project-overview.md` said "a red frame and an eye"; `docs/architecture.md` had the removal note spliced into a clause. — fixed.
- [x] [Review][Patch] 18. Stale "1.27 adds its own" in two places, and `gutters.gd`'s row ended at Story 1.26. [`docs/source-tree-analysis.md`, `_bmad-output/game-architecture.md`] — fixed.
- [x] [Review][Patch] 19. `docs/component-inventory.md` was partly updated (AC14, item 7). — fixed: the `EFFECTS` list has this story's four rows, and the rows of `test_fx`, `test_palettes`, `smoke_hud_alert` and `screenshot.gd` say what this story and its review added; `docs/architecture.md`'s screenshot row likewise.
- [x] [Review][Patch] 20. `ALERT_DIM`'s comment said "the spines give no depth: default". [`game/scripts/core/fx.gd`, `game/tests/deck_mock.gd`] — fixed: both cite DESIGN and say one status: kept at the look ("A. Ok"), reviewed with the frame on screen at Story 1.30.
- [x] [Review][Patch] 21. This file's own notes. — fixed: Completion Notes no longer says `HudAlert` draws the eye, and counts seventeen mutants, sixteen caught, one equivalent.
- [x] [Review][Patch] 22. The ledger named a test that does not exist (`test_settings`). — fixed: `test_state`.
- [x] [Review][Patch] 23. Brightness commit: `smoke_world`'s list started on the default, so its first step was a no-op. [`game/tests/smoke_world.gd`] — fixed: `[0, 2, 1, 3]`, each a real change.
- [x] [Review][Patch] 24. Brightness commit: test messages described what the commit ended or changed. [`game/tests/test_state.gd`] — fixed: the three `from_dict()` messages say they are about `from_dict()` and that a real file that old is version 1 and is replaced whole; the type-mismatch label says 3.0.
- [x] [Review][Patch] 25. `test_palettes` set its `changed` counter back to 2 by hand after the `glow()` loop, and nothing after that line reads the counter (one of the Blind Hunter's open points, opened last). [`game/tests/test_palettes.gd`] — fixed: the dead line is gone (made after the suite's run and the build; `test_palettes` run alone after it: `PASS`).

**Deferred (each with its owner in the ledger)**

- [x] [Review][Defer] The cue's 21-tick step also holds back a cue that is due [`game/scripts/ui/hud/hud_edge_cue.gd:65-67`] — deferred to Story 1.30: a lurker that was on screen for under 21 ticks after its cue hid gets no edge eye for up to 20 ticks once it is off screen again. AC7 and D4 as written; the kit playtest judges the edge eye, by sonlm's choice at the look ("D1").
- [x] [Review][Defer] Which cue is drawn, and on which side, has no hold [`game/scripts/ui/hud/hud_edge_cue.gd:48`, `:68-69`, `:94-110`] — deferred to E4: two cues whose rows cross 14 apart show and hide an eye every tick (not only half-open against open, as the ledger's item says), and a cue jumps from one edge to the other when its lurker stands on the view's centre column in a room that scrolls sideways. Neither can happen in a 22-column room.
- [x] [Review][Defer] A new room drops the frame's minimum and the cue's step, and a rest can be repeated [`game/scripts/ui/hud/hud_alert.gd:63-66`, `game/scripts/ui/hud/hud_edge_cue.gd:84-88`] — deferred to Story 1.32: rests repeated at a station with an Ember Cache a lurker notices show the frame once per rebuild. No shipped room has a lurker in reach of its station.
- [x] [Review][Defer] The dim frame is two colours [`game/scripts/ui/hud/hud_alert.gd:75-77`] — deferred to Story 1.30: at alpha 0.4 its sides lie over the gutter rules and its top and bottom rows over the gutter fill (deep zone: `#603750` and `#592328`, 1.27 : 1 apart), and the rows are 1.59 : 1 against the fill. As specified (an alpha) and kept at the look; it belongs to the review of `Fx.ALERT_DIM`.

**Dismissed (8), with the reason**

- A duck-typed `stir_level()` that returns something that is not a number raises a script error each tick: the contract is `stir_level() -> int` (AC1), and a predator that breaks it is a programmer error, which the project lets fail loudly. The header's "no error" is promised for a predator without the method.
- `HudArt.ALERT_FRAME` and `HATCH_PITCH` are read by nothing but a test: AC5 names both tokens with their DESIGN citation, and `test_art` holds the token, the frame's width and the hatch's cells to DESIGN each, so they cannot drift apart unseen.
- The settings reset is the plain "older version" path and warns like a corrupt file, and nothing forces the next bump to migrate: it is sonlm's word ("Reset old settings once"), the ledger gives the next bump's migration to Story 1.36, and `test_state` fails if the version moves without it (the story's mutant "the version still 1": 24).
- `test_art`'s mirror check loops over the test's own eye grids: the line before it holds `HudArt`'s grids equal to them.
- Four checks only assert that a removed name is absent (`ALERT_EYE_TOP`, `EYE_CLOSED`, the `alert_eye` row, the stir marker's two functions): each stands beside a check of what is drawn (the frame "and nothing else", no cue at `stir` 0, the edge eye for the lurker the marker showed), and each guards a removal made at sonlm's word.
- The `hud_alert` shots do not check the pulse's phase: they are looked at by eye, and the tool's checks hold what each picture must contain.
- The Deck mock keeps its own copies of the grids and numbers: as the 1.26 review ruled, it is DESIGN drawn apart from the code on purpose, the sheet is signed, and `smoke_hud_alert` holds the build's pixels.
- AC11's "two header lines": one named the stand-in and is gone; the other ("every predator's state, target and stir") still describes overlay 2's label truthfully.

**Settled without a finding:** `Rate.hz_band()`'s x is the lowest rate that could have made the samples, and a cap is checked against it by the helper's own rule ("a cap is checked against x, an exact rate against both"); `test_fx` shows a 2.1 Hz pulse fails that check, and holds `alert_alpha()` and `glow_mix()` to both ends. The count Labels take their colour as a theme override, so `test_never_recoloured` sees a recolour; `Game.display.set_process(false)` is every HUD shot's pattern and the next shot's reset ends it; overlay 2 still uses `MAGENTA` and the screen marks; `Lurker.force()` goes round the wait on purpose (the test seam); the Dev Notes' "an eye that just appeared takes 21 ticks to open even if `stir` was already 2" is the note's slip, AC7's "a lurker first seen changes at once" is what is built and tested.

## Dev Notes

### What this story is (and isn't)

It draws three warnings from values the lurker already exposes: the alert frame and eye in the gutters (a telegraph), the eye and glow at the play-area edge (stirring off screen), and the hatch on the chain meter (what a toss would cost while a lurker is a threat). It adds two HUD parts, one method pair on `HudMeter`, two `Fx` functions, one `Palettes` reader and three one-line readers on `Lurker`. It closes three ledger items.

**Not here, each with its owner:** the stirring sound and its pan (E3: it reads `stir_level()`); visual sound cues (E7); the death card's line "Watch the edge for an opening eye" (1.28, 1.29); Large HUD's ×2 alert eye (7.4); whether the Weaver's bite raises the frame (E2, UX O10: it opts in by having `telegraphing()`); teaching the toss in a lurker pocket (E4); `STIR_STEP_TIME`, `ALERT_DIM`, `MIN_TICKS` and the glow's look as feel defaults (1.30 reviews D8 and the HUD defaults). No new mechanic, no new `Tuning` key, no string key, no sprite, no save data.

### What exists today (read before editing)

- **`scripts/actors/lurker.gd`** (277 lines). `enum State { IDLE, TELEGRAPH, HUNT, RETURN }`, public `state`, `target`, `stir` (0, 1, 2) and `stirring`. `_physics_process` reads the lit sources, runs the state's row, then `_step_stir(delta)` and `_update_look()`. `stir` steps toward 2 (stirring) or 0 at most once per `STIR_STEP_TIME` 0.35 s in every state. `stirring` is true only in IDLE or RETURN, when nothing is noticed and some light `stirs_for()` it, and it can flip every tick. `_rest()` holds row I1 (a noticed light: TELEGRAPH), `_telegraph()` rows T1–T5, `_hunt()` rows H1–H5. `_enter(TELEGRAPH)` sets `_timer` and zeroes `_velocity`. `force(state, source)` is the test seam. Preserve: every row, `monitorable` from `_harmful()` alone, and the M1 trace.
- **`scripts/rules/sensing.gd`**: `can_notice()` needs the lurker inside `notice_rect(play)` (the play rect less 8 px); `can_stir()` is sensed, outside the notice rect, inside `play.grow(96)`. So the 8 px band inside the play rect stirs. Not changed.
- **`scripts/ui/gutters.gd`** (170 lines). Six parts after the two strips: `_frame`, `_pips`, `_embers`, `_save_icon`, `_number`, `_meter`. `_ready()` connects the session-long signals once (`Game.palette.changed`, `Game.dive.carried_changed`, `Game.save_succeeded`, `Game.display.scale_changed`, and through `owner as World` `player_spawned` and `embers_banked`). `bind_player()` rebinds the per-life `ChainState` and `Health`. `_physics_process` hands `Engine.get_physics_frames()` to the parts and polls the cling grace. `_apply_palette()` calls each part's `refresh()`. It keeps `_chain` (may be null before the first bind).
- **`scripts/ui/hud/hud_meter.gd`** (158 lines). `lit()`, `show_count()`, `clear_fall()`, `reset()`, `show_cling()`, `tick()`, static `segment(n)`, `shapes()`. A lit segment is one amber rect; an unlit one `HudArt.outline()` in EMPTY; then the notch, the falling segments (`Color(Palettes.AMBER, a)`), the grace bar. The hatch is added where lit segments are built and nowhere else.
- **`scripts/ui/hud/hud_art.gd`** (158 lines): tokens, grids, `runs(grid, at, scale)`, `outline(rect)`, `add()`, `place()`, `play()`. `runs()` returns one rect per run of `X`. For the amber cells of a hatched segment, either a second grid or a `runs()` parameter for the cell to match; no pixel twice.
- **`scripts/ui/hud/hud_frame.gd`**: the four 1 px rules at x 0, 59, 420, 479 and the chain icon at x 447–453, y 10–16. Not changed: the alert frame is a later child, drawn over the rules.
- **`scripts/core/fx.gd`** (433 lines): `pulse(t, hz)` is `0.5 + 0.5 * sin(t * TAU * hz)`; `reduce_flashing()` is the gate; `EFFECTS` is the registry `test_fx` holds.
- **`scripts/core/palettes.gd`** (132 lines): `RED`, static `glow_floor(zone)`, instance `color(role)`, `zone()`, `set_zone()`, `changed`. No instance reader for the glow today.
- **`scripts/world/world.gd`**: `play_rect()` and `view_position()` read the rig's own rect; `room_entered(room_id)` is emitted at the end of every `_swap_room()`, after `player_spawned` on a respawn. `_swap_room()` removes the old room from the tree before it frees it, so its lurkers leave group `predator` at once.
- **`scripts/dev/overlays.gd`**: `stir_marker_at()` (line 438) and `_draw_stir_markers()` (line 499), called at line 470, with header lines 4 and 22: the stand-in this story replaces.
- **`scenes/actors/lurker.tscn`**: `Glow` is a `BudgetLight` (rank GLOW) with `color = Color(1, 0.25, 0.2, 1)`. Its fallback sprite copies the light's colour.
- **`rooms/l1/m1_shaft.txt`**: four lurkers, at columns 0, 21, 0 and 16 of rows 46, 73, 88 and 110. The room is 352 px wide in a 360 px play area, so a lurker is never off screen sideways: every cue the shipped room shows is for a lurker above or below the view.

### Decisions

- **D1. The HUD polls group `predator` each tick, duck-typed.** The architecture says the edge cue "reads `predator` nodes" (Light-as-Signal, Stirring). No signal: `stir` and `state` are values readers poll, as the cling grace is. `Gutters` ticks after the room's lurkers and the `CameraRig` (tree order: `UI` is World's last child), so it reads this tick's values and this tick's play rect. Three methods and no type name, so the Weaver neither errors nor alerts by accident.
- **D2. The telegraph flip is held in time (Q1: sonlm, 2026-12-10).** A telegraph needs the lurker in the notice rect on every tick, so a view that bobs across that edge restarts it, and the on-screen eye snaps between its slit and its fade with nothing holding the rate. The project's answer to this kind of flicker has been a hold in time, 0.35 s, twice: `stir`'s step (1.20 D9) and the light budget's relight hold (1.23 D13: "a hold in time, not a band at the edge: a view that bobs further than a band still swaps at the bob's rate"). A hold only adds warning time; it never shortens one. It is a rule of play, so it was sonlm's call (Q1) and the GDD's line comes first.
- **D3. The hatch shows while a lurker is a threat: stirring, telegraphing or hunting.** UX-DR38 says "stirring or hunting", but EXPERIENCE's J2 flow has the player toss at the end of the telegraph with "the hatched top half" on show, and a hatch that left for the 0.9 s between stirring and the hunt would be gone at the moment the toss is weighed. "Stirring" is `stir_level() > 0`, on screen or off (the 8 px band feeds it; ledger). "Telegraphing" is `HudAlert.shown()`, which carries the 24-tick minimum, so the hatch can outlast a cut telegraph by at most 24 ticks. "Hunting" is any hunt, a decoy's too: another toss costs the same. It never reads `stirring` or `state`, which nothing paces. "Hides at once" (UX-DR38) therefore means: on the tick the last of the three ends or the chain falls under 2.
- **D4. A cue's picture is paced by the part.** `stir` is paced by the lurker, but "off screen" is `play.has_point()`, which a bobbing view can flip every tick. One rule: a cue's picture changes at most once per 21 ticks. In steady play it follows `stir` on the same tick (stir's own steps are 21 ticks apart). The price: a cue can stay up to 20 ticks after its lurker came on screen. The ledger's check ("a telegraphing lurker on screen draws no edge eye") is tested with that allowance.
- **D5. The frame appears at full strength and its pulse never restarts.** The pulse counts from the tick the frame appeared and runs on until it hides, so a second telegraph changes nothing (UX-DR39, D8). Starting at the peak matters: a 24-tick minimum inside a 30-tick period that began at the trough would be mostly dim. `ALERT_DIM` 0.4 is this story's default; the spines give no depth. The alert eye is solid, so the alert never rests on brightness alone (UX-DR129).
- **D6. The pulses run on HUD ticks.** Project rule: nothing in the HUD follows game time. The frame keeps pulsing through a hitstop and a pause while the telegraph it shows stands still. 2 Hz of real time is what NFR8 caps.
- **D7. The floor is read through `Game.palette`.** `Palettes.glow_floor(zone)` is static by zone id, and UI must never cache by zone id (E4's cross-fade). `glow()` is the instance reader; the part reads it inside `shapes()`.
- **D8. The lurker's wall glow becomes the one predator red.** Story 1.18 left `Color(1, 0.25, 0.2)` to this story. The GDD reserves `#d9473f` for "lurker eyes, telegraphs" and the eye sprite already uses it (`palette_edge.txt` `E`). A light multiplies what it lights, so the change on screen is small; it is a verdict at the laptop look.
- **D9. One rule places every cue (Q2: sonlm, 2026-12-10).** DESIGN gives x 62 and x 411 and "level with the lurker, clamped". For a lurker above or below the view that puts the eye in the corner nearest the lurker, on the side of the half it sits in. The centre row is clamped, not the top, so the half and the open eye share a centre and the step does not move it.
- **D10. `stir` 0 draws nothing.** The epic says "closed → half → open"; the GDD says "half-open at once". A lurker with `stir` 0 is not stirring, and a 7 × 1 line would be a cue for a lurker that warns of nothing. The eye appears half-open, opens, and goes back the same way. A verdict at the art sheet (the eye art).
- **D11. The glow is a strip beside the eye, and its look is sonlm's pick.** The HUD mock says "extent and falloff are not specified". The floor forces the shape: a glow at 75–83% red under or around a solid red eye would swallow it (about 1.2 : 1 between them). So the glow stands on the 2 px between the gutter and the eye, where the inset leaves room, and the eye keeps the play area behind it. The core is opaque, so the floor holds over any background; DESIGN asks for the floor "at its peak", and the tails are the falloff. Variants for the sheet: A (9-row core, 2-row tails), B (5-row core, 2-row tails), C (15-row core, 3-row tails).
- **D12. Under reduce flashing the glow is steady at full red.** UX-DR126 lists the frame only. Full red is the strongest steady signal; the floor is the weakest one allowed.
- **D13. `room_entered` clears the warnings.** A frame kept by its minimum would be a false alarm of up to 0.4 s in a room whose lurkers are all at rest. `room_entered` covers a room exit, a respawn and a rest (which keeps its Player and emits no `player_spawned`).
- **D14. The overlay's stand-in is deleted.** Its own comment calls it a stand-in "before 1.27's cue". Left in, a magenta square would sit beside the real eye.
- **D15. Flashes are counted as appearances.** For an on/off picture the cap is 3 appearances in any 60 ticks (`Spec.FLASH_HZ_MAX`). The frame's 24-tick minimum gives at most 3 (ticks 0, 25, 50). The cue is held to the stricter count `smoke_lurker` uses for `stir`: 3 changes.

### Numbers, written once

| What | Where |
|---|---|
| Alert frame | the 1 px outline of x 0–59 and of x 420–479, each y 0–269 |
| Alert eye | open eye, x 447–453, y 68–72 |
| Edge eye, left / right | x 62–68 / x 411–417 |
| Edge eye rows | centre `row` in 10–259; open `row ± 2`; half `row ± 1` |
| Glow A, left / right | x 60–61 / x 418–419; core `row ± 4`; tails 2 rows each end |
| Lurker 40 px above the view | `row` 10: open eye on rows 8–12 |
| Lurker under the view | `row` 259: open eye on rows 257–261 |
| Hatched segment n | x 444–455, y `258 - 9 * (n - 1)` to 5 px lower; 24 cells gutter, 48 amber |
| Times | frame minimum 24 ticks; cue step 21 ticks; pulses 2 Hz (30 ticks a period) |

### What shows, by lurker state

| The lurker | Frame + eye | Edge eye + glow | Hatch (chain ≥ 2) |
|---|---|---|---|
| IDLE or RETURN, `stir` 0 | no | no | no |
| stirring off screen, `stir` 1 / 2 | no | half / open | yes |
| stirring in the 8 px band (on screen) | no | no | yes |
| TELEGRAPH (always on screen) | yes | no (20 ticks' allowance, D4) | yes |
| TELEGRAPH cut after 1 tick | for 24 ticks | no | for those 24 ticks |
| HUNT, any target, on or off screen | no | no | yes |

### What the rules already imply (so the dev doesn't "fix" them)

- **The edge eye is rare in the shipped shaft.** A landing banks the chain (light 40 px, never sensed), so a standing player stirs nothing. While falling, the camera leads 70 px down: the view's bottom is 205 px under the player, and a chain of 10 reaches 175 px, one of 20 reaches 221 px. So the cue shows for a chain held in the air near a lurker just off screen (a pogo in place, a lurker above that was just passed), and for a decoy light near one (a burning flare, the Ember Cache) wherever the player is. That is the kit as designed; whether it warns enough is Story 1.30's question.
- **A lurker that hunts off screen has no cue.** It is not stirring, and its telegraph was seen on screen. The hatch still shows. Ledger line, owner 1.30 (AC14).
- **The frame ends when the hunt starts.** EXPERIENCE: "Lasts the telegraph". The hunt is shown by the lurker itself and the hatch.
- **The frame shows for a telegraph at a flare or the cache.** The epic says "any lurker in TELEGRAPH".
- **A pause keeps the alert up.** The UI layer always ticks; the lurkers do not.
- **Two changes of one cue can be 21 ticks apart, never fewer**, so an eye that just appeared takes 21 ticks to open even if `stir` was already 2.

### Tests that change

- `tests/smoke_hud.gd:490`: the child list gains `HudAlert` and `HudEdgeCue`, eight parts. Lines 575–592 hold every part's shapes inside the gutters: its room (`t_zone_a`) has no lurker, so the new parts draw nothing there; do not loosen that check for the cue. The cue's place is `smoke_hud_alert`'s.
- `tests/smoke_dev_tools.gd:943–944`: the `stir_marker_at()` check goes with the function.
- `tests/test_fx.gd`: `PULSE_MEASURED` (line 39) gains `alert_alpha` and `glow_mix` with their cases; the row table at lines 681–687 is 1.26's, add 1.27's five beside it.
- `tests/test_palettes.gd`: `glow()`; the M1-red walk.
- `tests/smoke_lurker.gd`: AC2's new cases and AC4's glow colour check; check `test_stir_pacing_edge`'s premise ("it flipped between TELEGRAPH and stirring") still holds with the hold, and say so in the Debug Log.
- `tests/test_light_budget.gd` audits the scenes: `lurker.tscn` without its colour line must still pass. Its own test light at line 184 is a test's literal and stays.
- `tests/smoke_hud_chain.gd` compares the meter pixel for pixel, in rooms with no lurker (`t_fast_fall`, `t_zone_a`, `t_zone_b`, `t_swap_a`, `t_swap_b`, `t_anchors`): it must pass untouched. If a case there shows a hatch, the bug is in the new code.
- `tests/screenshot.gd`, `tests/deck_mock.gd`: the new shots and the sheet page.

### Risks and traps

- **Probe, do not assume (4.7.2), and record each:** (a) in one physics frame `Gutters._physics_process` runs after every lurker's and after `CameraRig`'s; (b) a room removed from the tree is out of `get_nodes_in_group(&"predator")` in the same call; (c) `Rect2.has_point()` is half-open (probed in 1.20: left and top count, right and bottom do not), which decides the tick a lurker "comes on screen"; (d) a frame that appears inside `_physics_process` is drawn on that frame's draw.
- **A corner drawn twice is brighter** once the frame has an alpha: use `HudArt.outline()`, which draws each corner once.
- **Never key a cue by array index or group order** (project rule): by instance id, and prune ids that are no longer listed.
- **The amber cells of a hatched segment are not one rect.** The test counts pixels drawn twice.
- **`Color(Palettes.RED, a)` is fine under lint `raw_colour`;** a number literal as the first argument is not.
- **The M1-red walk reads whole files, comments too.** A "was `Color(1, 0.25, 0.2)`" comment in `lurker.gd` would fail it: say "was the M1 glow colour" and leave the literal out.
- **`ui/` may name actor classes, but `gutters.gd` must not name `Lurker`** (AC9): the contract is the three methods.
- **A lurker's `global_position` is fractional while it returns home or hunts;** `floori()` the row, and compare rows, not floats, to decide a redraw.
- **The real World's camera smooths.** A test that needs an exact play rect places the player, zeroes its velocity and calls the rig's `snap()` (the rig's node is `Camera`).
- **`hud_alert` shots need a still lurker:** stop its `_physics_process` after `force()`, or `_step_stir()` walks `stir` back.
- **Do not put the pulse on `modulate`.** Nothing writes `modulate` on a part: the alpha is the shape's own colour.
- **Do not add a `Label`.** `smoke_hud` holds the UI layer to its two count Labels.
- **Perf:** `rooms/dev/perf_worst.txt` holds ten lurkers. The pass is one group read and three method calls each, and the frame redraws eight rects a tick while it pulses. `smoke_perf` must stay green; if it moves, report the numbers.

### Git and build notes

- The last five commits are Story 1.26's review and its docs (`fff85bc` fix, `8a58c25` docs). The pattern to follow: `feat: story 1.27 …` for the implementation, `docs: …` for story-file and ledger updates, `fix: story 1.27 code review, …` after the review. Nothing is committed before Task 3's picks are recorded.
- `tools/export.sh` needs nvm's Node 24 on PATH (`$HOME/.nvm/versions/node/v24.22.3/bin`).
- Commit `.gd.uid` files with their scripts, and `lurker.tscn` with `lurker.gd`.

### From Story 1.26 and its review

- A part's `shapes()` is the test's eyes: every rect, in screen pixels, colours read inside it.
- Session-long connections are made once in `Gutters._ready()`, as methods; `test_binding` counts them.
- The review found pictures left over across a bind and a room cut (a fall, a pop, a flight). Give every new piece of state an explicit end: `reset()` on `room_entered` here.
- A rule that says "at once" was read too literally twice in review; where a hold makes "at once" mean "within N ticks", the AC says N (D3, D4).
- sonlm could not answer a hand-over that had two numbered lists and project words in it. One list, lettered keys, plain words, the keyboard keys written out (Tasks 3 and 13).
- The agent that defers an item writes its owner line itself.

### Docs to change (AC14), in this order

1. **GDD (`gdd.md`), before `tests/spec.gd`:** Predators: Lurker, Stirs (the eye shows only for a lurker off screen; nothing at `stir` 0) and Telegraph (the frame lasts the telegraph and at least 0.4 s; the restart wait of Q1); the reserved-colour table if the wall glow's wording needs it; Flare Toss or HUD if it names when the cost shows. `decision-log.md`: one entry for Q1 and Q2 (sonlm, 2026-12-10) and the hatch's states.
2. **DESIGN.md:** front matter and Components for `alert-frame` (the pulse's depth, appears at full strength), `alert-eye`, `edge-cue` (the glow's shape as picked, the centre-row clamp, the side rule, nothing at `stir` 0, the pacing), `flare-cost-hatch` (the three states, the cell rule); Gutter HUD coordinates and In-world UI positions; Shapes (the closed eye is not drawn); the `[ASSUMPTION — default, review]` tags Task 3 settles; "Don't flash the HUD" stays true as worded.
3. **EXPERIENCE.md:** Component Patterns (Flare cost hatch, Alert frame, Alert eye, Off-screen edge cue); State Patterns (Alert, Stirring); Game Feel's reduce-flashing rows (the glow); A12 and D8 keep their review tags for 1.30.
4. **`epics.md`:** FR18, FR19, UX-DR38, UX-DR39, UX-DR40, UX-DR43, UX-DR126 as built; Story 1.27's own ACs as built (the restart wait, the off-screen rule, the hatch's three states, and what Task 3 and Task 13 change); AR30 (the three readers).
5. **`project-context.md`:** the 1.27 paragraph in Current State; the predator contract in Engine-Specific Rules; the HUD part rule (the two parts that draw over the play area, `room_entered` as the reset); the accessibility rule (the two pulses and their `Fx` functions); the footer.
6. **`game-architecture.md`:** Light-as-Signal, Stirring (the contract, the off-screen rule, the pacing); UI as built; the overlays row; the tree's `ui/hud/`.
7. **`docs/`:** `architecture.md` (the Light key and Lurker warning rows), `component-inventory.md` (`Lurker`, `Fx`, `Palettes`, the HUD parts, overlay 2, the tests), `development-guide.md` (overlay 2's line), `source-tree-analysis.md`.
8. **`deferred-work.md`:** as AC14.

### Project Structure Notes

- New: `game/scripts/ui/hud/hud_alert.gd`, `hud_edge_cue.gd`; `game/tests/smoke_hud_alert.gd` (each with its `.gd.uid`).
- Changed: `actors/lurker.gd`, `scenes/actors/lurker.tscn` (one line out), `core/fx.gd`, `core/palettes.gd`, `ui/gutters.gd`, `ui/hud/hud_art.gd`, `ui/hud/hud_meter.gd`, `dev/overlays.gd`; `tests/spec.gd` (`RETELEGRAPH_HOLD`), `tests/smoke_lurker.gd`; the tests in "Tests that change".
- Not changed: `rules/` (all of it: `sensing.gd`, `chain_state.gd`, `tuning.gd`), `world/world.gd`, `world/camera_rig.gd`, `actors/player.gd`, `ui/hud/hud_frame.gd`, `text/strings.csv`, `tools/sprites/` and `game/art/`, `export_presets.cfg`, the slot format, every room file.
- Dependencies point one way: `ui/hud/` uses `core/` (`Fx`, `Palettes` through `Game.palette`) and `rules/` (`ChainState.flare_cost()`); `gutters.gd` reaches World through `owner` and predators through their group; `lurker.gd` names nothing under `ui/`.
- No new library, addon or engine feature: Godot 4.7.2 `Control` drawing only, as Stories 1.25 and 1.26 used. No web research was needed; every engine claim above is marked as a probe.

### Project Context Rules

- A HUD part is a full-rect `Control` in `scripts/ui/hud/` whose `shapes()` returns every rect; positions come from named `HudArt` tokens; icons are grids, no PNG, no `.tscn`; nothing in the HUD moves a node or writes `modulate`; time is physics ticks handed in by `Gutters`; a part redraws only when its picture changes.
- `Gutters` routes every signal: session-long ones once in `_ready()`, per-life ones in `bind_player()`, as methods; it reaches World through `owner`, never the `world` group.
- UI colours come only from `Palettes`: roles through `Game.palette`, re-read on `changed`, never cached by zone id; red is `Palettes.RED`, on shapes only, never text; no colour literal under `ui/` (lint `raw_colour`).
- Colour is never the only signal; HUD values are never recoloured for an alert.
- Every new effect adds an `Fx.EFFECTS` row; pulses are at most 2 Hz and nothing passes 3 flashes a second; flashing and pulsing ask `Fx`'s gate (lint `a11y_gate`): the parts call `Fx.alert_alpha()` and `Fx.glow_mix()` and never read `Settings`.
- "On screen" is `World.play_rect()`, never the viewport.
- Predators sense light only through `LightSource` + `Sensing`; a predator damages only while `monitorable`; every hunt of the player is telegraphed. Nothing in this story touches a damage path.
- FSMs: `enum State` + `match` + one `_enter(state)`; `state` is public for tests.
- No randomness; no new autoload; no `.tres`; no `print()`; no logging in a per-tick path unless inside `if Log.enabled(...)`.
- Design guarantees compare against `tests/spec.gd`; a threshold is never loosened to pass; a rule of play changes in the GDD first, with sonlm.
- Tests: `test_*` / `smoke_*` names, `ok` / `FAIL` lines, no `ERROR:` line; targets picked by position; "tests green; needs a laptop look", never "looks right".
- Every deferred item gets an owner line from the agent that defers it. A human gate is never filled in by the agent.
- Godot 4.7.2, GDScript, GL Compatibility; for an API in doubt use Context7 or a probe, not memory.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.27] (FR18, FR19, AR50; UX-DR2, UX-DR9, UX-DR29, UX-DR38, UX-DR39, UX-DR40, UX-DR43, UX-DR129); AR20, AR30, AR39; NFR8, NFR9, NFR12; UX-DR125, UX-DR126, UX-DR127; neighbours 1.20, 1.23, 1.26, 1.28, 1.29, 1.30
- [Source: _bmad-output/planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/gdd.md#Predators: Lurker] (Stirs, Telegraph); #Art Style (reserved colours); decision-log.md, 2026-11-11 "UX decisions carried back" and the Story 1.20 entries (Q1, Q3, the three calls)
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/DESIGN.md] front matter (`alert-frame`, `alert-eye`, `edge-cue`, `flare-cost-hatch`, spacing tokens); Colors (contrast floors, the glow floor); Gutter HUD coordinates; In-world UI positions; Shapes; Components; Do's and Don'ts
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/EXPERIENCE.md] Component Patterns; State Patterns (Alert, Stirring); Game Feel & Juice; Accessibility Floor; J2; D8, A12, O10, O16
- [Source: _bmad-output/game-architecture.md#Light-as-Signal] (Stirring); UI as built; Overlays
- [Source: _bmad-output/implementation-artifacts/deferred-work.md] "A lurker on the notice edge flips between TELEGRAPH and rest with no rate limit"; "The edge cue draws only for a lurker off screen"; "The bank and loss popups are outside the burst's gate"
- [Source: _bmad-output/implementation-artifacts/1-20-light-sensing-for-predators.md] D3, D6, D9, Q1, Q3; [1-26-gutter-hud-v2-chain-number-meter-and-cling-cues.md] the HUD part pattern, Review Findings; [1-18-palette-tokens-contrast-and-the-deck-size-check.md] the glow floor, the reds left for this story
- [Source: _bmad-output/implementation-artifacts/m1-playtest-findings.md] "lurker eyes are big, open with an animation and cast red light, and the HUD turns red on alert" (the M1 alert this story replaces with the frame and the eye)

## Questions for sonlm (answered 2026-12-10)

1. **A lurker sits right at the edge of the screen and the view bobs. Its warning starts, stops and starts again, as fast as the view moves. What should hold that?**
   - a. The lurker waits 0.35 seconds after a warning that was cut short before it can start another. It only ever adds warning time. A small rule of play, so the GDD gets a line.
   - b. Leave the lurker as it is; look at it again at the kit playtest (1.30).

   **sonlm 2026-12-10: a, the 0.35 s wait** (D2 stands; AC2 and Task 9 are in).

2. **In the shaft, a stirring lurker is always above or below the screen, never off to the side. Where should its warning eye stand?**
   - a. On the left or right edge of the play area, at the bottom (lurker below) or the top (lurker above), on the side the lurker is on.
   - b. On the bottom or top edge of the play area, directly above or below the lurker.

   **sonlm 2026-12-10: a, the side edge** (D9 stands; AC7 as written).

**Still sonlm's, later, with pictures and a build:** the art sheet (Task 3: the glow's shape, the eye art, the hatch, the edge eye's place) and the laptop look (Task 13).

## Dev Agent Record

### Agent Model Used

Claude Fable 5.2 (`claude-fable-5-2`), gds-dev-story, started 2026-12-10.

### Debug Log References

**2026-12-10, session 1: Tasks 1 and 2, then the halt at Task 3.**

- **Start.** `baseline_commit` was already `8a58c25`; sprint status `ready-for-dev` → `in-progress`. Nothing is committed (the story: no commit before Task 3's picks are recorded).
- **Task 1, the baseline.** A grep of `game/scripts` and `game/scenes` for the three M1-red patterns found one line, `lurker.tscn:31` (`color = Color(1, 0.25, 0.2, 1)`), and nothing else.
- **Task 1, red first.** `test_palettes`: `glow()` follows `set_zone()`; the pure `m1_red_hits()` with six firing samples and eight near-misses (the AC's two, plus a longer third number, another first number, `0.03`, `2`); the walk over the 56 `.gd` and `.tscn` files under `res://scripts` and `res://scenes`. `smoke_lurker`: `test_glow_red` (the light at rest and through a telegraph, and its `Fallback` sprite after `set_demoted(true)`). Run before the code: `SCRIPT ERROR … Nonexistent function 'glow'`, the walk's `FAIL` on `lurker.tscn`, and three `FAIL`s in `smoke_lurker` (`#ff4033` on the light and on the sprite).
- **Task 1, the code.** `lurker.gd`: `telegraphing()`, `hunting()`, `stir_level()`, the class comment's contract paragraph, `_glow.color = Palettes.RED` in `_ready()`; no M1 colour literal in any comment. `lurker.tscn`: the one `color` line out, nothing re-saved. `palettes.gd`: `glow()`. Read `budget_light.gd` first: `_sync_sprite()` copies `color` on every sync (and `Glow._ready()` runs before `Lurker._ready()`, so the copy at a later sync is what makes the sprite red), which the sprite check confirms.
- **Task 1, the suite.** `./run_tests.sh` → `== ALL GREEN (43 tests)`, 3,922 `ok`. `test_light_budget`'s scene audit passes with the colour line gone.
- **Task 2, red first.** New `tests/smoke_hud_alert.gd` with `test_art` (the seven DESIGN tokens, `PLAY_X` / `PLAY_END`, `GUTTER_RECTS`, both eye grids against DESIGN's rows, no `EYE_CLOSED`, the hatch by rule with `posmod`, the glow's variant-A tokens, the glow fitting in the inset). Run before the code: parse errors on every missing member.
- **Task 2, the code.** `hud_art.gd`: the tokens, `GUTTER_RECTS`, `EYE_OPEN`, `EYE_HALF`, `HATCH`, the glow's tokens (variant A), `CUE_SPACE`, the header's list of parts.
- **Task 2, the sheet.** `deck_mock.gd`: `cue_shapes()`, `cue_cells()`, `cue_page()`, `alert_page()`, with the sheet's own copies of the grids, 0.4 and the three glow sizes (the parts and `Fx` do not exist yet). `screenshot.gd`: `_shoot_shaft_backdrop()`, `_flat_backdrop()`, `_paint()`, `_shoot_alert_sheet()`. One sheet per zone, two 480 × 270 pages stacked, saved ×2 and ×3: `builds/shots-1.27/alert_sheet_<zone>_x2.png` and `_x3.png`. Top page: the half and the open eye with glow A, B and C, in four rows (left edge on a dark wall with the glow at its weakest, the same at its strongest, left edge on a lit wall, right edge on a dark wall). Bottom page: the right gutter at 12 and 20 links with the frame at alpha 1.0 and 0.4, the alert eye and the hatch, then the hatch alone at 2, 5 and 8 links.
- **Task 2, the backdrop.** In violet each cell is a 48 × 36 px piece of a real render of `m1_shaft` (the player at the spawn with a chain of 20): the dark piece from the bottom of the view, the lit piece level with the player. Dusk and umber have no wall art before E4 (their test rooms are 10 columns wide and their tiles are violet), so their cells are flat: zone index 0, and index 2 for the lit wall; the page says so.
- **Task 2, the suite.** `./run_tests.sh` → `== ALL GREEN (44 tests)`, 3,931 `ok`. The screenshot tool prints `PASS` (25 files in `builds/shots-1.27/`).
- **Halt at Task 3 (the art sheet).** Tasks 4 to 13 are not started: the glow's tokens, which Tasks 6 and 11 copy, are sonlm's pick.

**2026-12-16, session 2: the picks, Tasks 4 to 12, then the halt at Task 13.**

- **Task 3, sonlm's answer to the art sheet (2026-12-16), word for word:** "a.A / b. keep / c. Keep / d. What is the gutter, keep / Also will the art change in the future, it looks very basic now". Read as: (a) the glow is variant A (a 9-row core, 2-row tails); (b) the eye drawings, half-open and open, are kept; (c) the hatch is kept; (d) the 2 px inset is kept. The hand-over asked (d) about the inset only ("2 px inside the play area's edge, with the glow filling those 2 px") and said the eye's height on screen is judged in the build, so the 8 px clamp from the top and the bottom is not settled by this answer: it stays a default, and Task 13 asks it. (d) came with a question about the word "gutter": the keep is recorded, the word is explained in the next hand-over, and the eye's place is asked again there in plain words. The art question is answered in the same hand-over (the world's art is Epic 4's, Stories 4.5 and 4.6; Epic 7's art pass names "HUD polish", FR80) and is added to the ledger's "very basic UI" item of the 1.26 look, owner Story 1.30.
- **Task 3, applied, DESIGN first.** DESIGN: the tags on `eye-width`, `eye-height`, `edge-cue-inset`, `hatch-pitch`, the hatch's colour and pitch, the alert eye's size and art and the edge cue's inset now name the pick; `edge-cue-margin` keeps `[ASSUMPTION — default, review]` with the reason; new tokens `edge-glow-width` 2, `edge-glow-core` 9, `edge-glow-tail` 2; Shapes gains the hatch grid and the glow's drawing and says the closed eye is not drawn; the Components rows, the two coordinate tables and the front matter say what is built (the pulse's depth and its start, the 24 ticks, the cue's side, clamp, pacing and two-cue rule, the hatch's three states). GDD: Stirs, Telegraph (the 0.35 s wait, the frame's 0.4 s, the hatch), the reserved-colour row. `decision-log.md`: one entry (Q1, Q2, the hatch's states, the sheet). EXPERIENCE: the four Component Patterns rows, Alert and Stirring in State Patterns, the glow's reduce-flashing row. `hud_art.gd` and `smoke_hud_alert.gd` say "sonlm's pick" where they said "the default until the pick".
- **Task 4 (`Fx`), red first.** `test_fx` gained `_test_alert_alpha`, `_test_glow_mix`, `_test_alert_rows` and the two names in `PULSE_MEASURED`. Run before the code: `Parse Error: Static function "alert_alpha()" not found in base "Fx"` (and the same for `glow_mix()`). Then the three constants, the two functions and the five rows: `PASS`.
- **Task 4, a check of mine that was wrong, and what it showed.** I had added "a frame of the 24-tick minimum is above the middle of its range for at least half of it". It failed with 9 ticks of 24. The arithmetic: from the peak a 30-tick sine is above its middle for ticks 0 to 7 and again from tick 23, so 9 of the first 24; its mean alpha over those 24 ticks is about 0.64. From the trough it would be 15 ticks and about 0.76. So D5's reason ("a 24-tick minimum inside a 30-tick period that began at the trough would be mostly dim") is the wrong way round. The AC is kept as written (alpha 1.0 on tick 0: the onset is the frame's strongest moment), the check was replaced by "it only dims from the tick it appears", and the finding is in the ledger (owner Story 1.30) and in Task 13's hand-over under the pulse verdict.
- **Tasks 5 to 8, the order was not red-green.** `hud_alert.gd`, `hud_edge_cue.gd`, `HudMeter.show_cost()` / `hatched()`, `HudArt.runs()`'s `cell` parameter and `Gutters._read_predators()` / `_on_room_entered()` were written first; the only red seen before them was the existing `smoke_hud` child-list check failing on the two new parts. The full `smoke_hud_alert.gd` was written after the code and passed on its second run (the first stopped on a wrong cause id in the test, `crawler` for `crawler_walker`): 125 `ok`. So for these four tasks the proof that the tests can fail is the red-checks below, not a red run before the code.
- **Task 8, one line beyond AC9's wording.** `_on_room_entered()` also calls `_meter.show_cost(false)`. Without it a hatch of the freed room's lurker would be drawn for the frames between the deferred room build and the HUD's next tick, on a rest or a respawn (an exit banks the chain, so nothing is lit). It is D13's rule ("no warning from a freed room is left on screen") applied to the third warning; `test_lifetimes` reads the hatch inside `room_entered`.
- **The probes of "Risks and traps", on 4.7.2 (a scratch script on the real World in `t_sensing`, deleted after):**
  - Tree order under World and the tick priorities: `Darkness(0), RoomHolder(0), Player(0), Camera(0), UI(0), DevTools(100), LightBudget(50)`.
  - (a) The HUD reads this tick's lurker values: the player made bright and placed before a tick, the lurker's `stir` 0 and no cue shapes before it; after that one tick `stir` 1 and 8 cue shapes. So `Gutters` ticked after the lurker in that tick.
  - (a), the camera: a watcher at the end of the room and one at the end of the UI layer read `play_rect().position.y` in the same frames while the camera eased: 240 / 230, 230 / 221.3, 221.3 / 213.8, 213.8 / 207.3. The rig ticks between them, so a lurker reads the play rect of the tick before and the HUD this tick's. True since Story 1.6; the 8 px notice margin covers it while the view moves under 8 px a tick. In the ledger, owner Story 1.30. The tests here snap the camera before the tick they read.
  - (b) A room removed from the tree is out of group `predator` inside `room_entered`: 1 old predator, 0 of them still in the group in the handler.
  - (c) `Rect2(0, 0, 10, 10).has_point()`: (0, 0) true, (9.999, 9.999) true, (10, 0) false, (0, 10) false. `test_cue_rule` holds the cue to it.
  - (d) A frame that appears inside `_physics_process` is drawn before the next tick: forced on frame 19, the part's `draw` signal came between tick 19 and tick 20, and again after each tick while it pulsed.
- **Task 9 (the wait), GDD first, then `Spec`, then red, then the code.** GDD Telegraph line; `Spec.RETELEGRAPH_HOLD := 0.35` with its citation; three new cases in `smoke_lurker`. Run before the code: `FAIL across the notice edge it enters TELEGRAPH at most Spec.FLASH_HZ_MAX 3 times in any 60 ticks (got 15; starts at [0, 4, 8, 12, 16, 20])` and `FAIL noticed again 10 ticks after the cut, the telegraph starts 21 ticks after it (… got 10)`. (A premise of mine also failed, "IDLE, no target" on the cut tick: the target is cleared by the next rest tick, as before this story; the premise now reads "IDLE, harmless".) With the code: starts at `[0, 24, 48, 72, 96, 120]`, 3 in any 60 ticks; 21 ticks after a cut, and 30 when the light comes back 30 ticks later; T3 and H3 inside the wait are not held; a telegraph after a hunt that ended starts at once. The clock uses `STIR_CLOCK_SLACK`, as the stir clock does: 21 ticks of 1/60 s sum to a hair under 0.35.
- **Task 9, the fixture.** `test_trace` passes with `tests/fixtures/lurker_trace_m1.json` untouched ("a lone player light matches the M1 trace tick for tick over 180 ticks"). `test_stir_pacing_edge`'s premise still holds with the wait: "it flipped between TELEGRAPH and stirring (states TELEGRAPH, RETURN, stir changes 3 in the busiest second)".
- **Task 10.** `overlays.gd`: `stir_marker_at()`, `_draw_stir_markers()`, its call and the header line are gone; overlay 2's label still says `stir N`. `smoke_dev_tools`: the pure check went with the function, and the mode-2 check now holds that the open-eyed lurker off screen is shown by the HUD's edge eye and that the two functions are gone.
- **Task 11, tests that changed.** `smoke_hud` and `smoke_world` list eight parts (`smoke_world`'s list was not in the story's "Tests that change"; it failed the first full run and was the only failure, 4,105 `ok`). `smoke_hud_chain`, `test_light_budget` and `smoke_perf` pass untouched. `smoke_hud`'s check that every shape is inside the gutters passes untouched: its room holds no lurker.
- **Task 12, the shots.** `screenshot.gd`: `_shoot_alert()` saves `hud_alert_<zone>_x2.png` and `_x3.png`, two whole views one above the other at 12 links: a lurker telegraphing on screen (the frame at alpha 1.0, the alert eye, segments 7 to 12 hatched) and a lurker stirring under the view (the open edge eye in the bottom-left corner, the glow at its weakest, the hatch). The lurker is spawned with `room.spawn()` and its tick stopped; the HUD's own tick is stopped on the tick the picture wants. The 1.25 and 1.26 shots (`hud_<zone>`, `hud_chain_<zone>`) are shot again, and each now fails the tool if the HUD draws a frame, a cue or a hatch there: none does. The tool printed `PASS`; 31 files in `builds/shots-1.27/`. I opened `hud_alert_violet_x2.png`, `hud_alert_dusk_x2.png` and `shaft_chain10_telegraph.png` (a real telegraph in the shaft at 10 links: the frame, the eye, 5 segments hatched): each shows what its name says. No verdict on how they look.
- **Task 12, the scripted run in `m1_shaft`** (a scratch script on the real World with the real Player, driven by `Input.action_press`, a chain of 20 paid on the first airborne tick as `--chain=20` does; deleted after). Walk right off the start ledge, then hold Left and fall down the left side to the floor at row 41:

  | Tick | Player y | What the HUD shows | Lurker 1 (row 28, left wall) |
  |---|---|---|---|
  | 38 | 85 | chain 20 | IDLE, off screen |
  | 93 | 247 | the half-open edge eye, bottom-left corner (row 259); 10 segments hatched | stir 1, off screen |
  | 101 | 275 | the same | stir 1, on screen |
  | 105 to 113 | 289 to 317 | the frame; the half eye still up, riding up beside the lurker (rows 255 to 227) | TELEGRAPH, on screen |
  | 114 | 320 | the frame, the hatch; the edge eye gone | TELEGRAPH, stir 0 |
  | 159 | 478 | the frame gone; the hatch | HUNT, on screen |
  | 182 | 558 | the hatch | HUNT, off screen (no cue: ledger) |
  | 207 | 644 | landed: chain 0, no hatch | HUNT, then RETURN at 243 |

  Totals: the edge eye 21 ticks (0.35 s), never open; the frame 54 ticks; the hatch 114 ticks. Two more runs tossed a flare (a Light tap for 3 ticks) below the lurker (tick 187: 20 links to 10, the hatch 10 to 5 in that tick) and above it (tick 113): the same eye and frame, and the lurker hunted on. **So in the shipped shaft, from play alone, the edge eye is a half-open eye for 0.35 s in the bottom corner, 13 of its 21 ticks beside a lurker that is already on screen and telegraphing (D4's allowance, as built), and the open eye was not seen.** The lurker stirs only while it is within 96 px of the view's edge and within the light's reach, a window of about 16 px of fall at a chain of 20. The dev room `perf_worst` was read for a better place and has none at its spawn (its lurkers there are on screen or more than 96 px off it). Task 13's steps are written from this, and the open eye is handed over as the `hud_alert` shots, as the task says.
- **Task 11, the red-checks** (a script that copies `game/` to a scratch folder, applies one mutant, runs the named test and counts `FAIL` lines; the working tree is never touched). The ten of AC12, then six of mine:

  | Mutant | Test | Checks that failed |
  |---|---|---|
  | `HudAlert.MIN_TICKS` 23 | `smoke_hud_alert` | 2: "a telegraph of one tick is drawn for exactly 24 ticks (got 23)"; the hatch "stays with the frame, the minimum's other 23 ticks (got 22)" |
  | the pulse and the hold restart when a telegraph starts inside the hold | `smoke_hud_alert` | 3: the alpha series over 600 ticks; the merged telegraphs' series; the flash cap's premise (1 appearance: the frame never left) |
  | the pulse restarts when a second predator starts to telegraph | `smoke_hud_alert` | first run 1 (the flash cap's premise only), **a hole**: the merge case started its second telegraph at tick 30, one whole pulse in, where a restarted pulse and an unbroken one are the same. The case now starts it at tick 20; second run 2: "a second lurker telegraphing inside the first one's leaves … the alpha series unbroken", and the premise |
  | `cue_for()` ignores `has_point()` | `smoke_hud_alert` | 8: the pure rule (2), no cue in the band, the telegraphing lurker on screen (cue up 40 ticks after), its premise, the pacing premise, the two "no cue" hatch checks |
  | `HudEdgeCue.STEP_TICKS` 1 | `smoke_hud_alert` | 2: "STEP_TICKS is Spec.STIR_STEP in ticks (got 1)"; "the cue's picture changes at most 3 times in any 60 ticks (got 60)" |
  | the glow's core drawn from 70% red, under the floor | `smoke_hud_alert` | 17: every picture check that reads the core's colour, and in each zone "never under 3.0 : 1" (weakest 2.52 dusk, 2.65 umber, 2.76 violet) |
  | the eye drawn without the glow | `smoke_hud_alert` | 25: every cue picture, the glow cases, and "the edge eye and its glow were drawn together or not at all (… 1203 with a cue, 1203 with one alone)" |
  | `hatched()` uses a floored half | `smoke_hud_alert` | 1: the table, "wrong at [3, 5]" (2 and 8 and 20 are even: the same either way) |
  | the hatch reads `stirring` | `smoke_hud_alert` | 8: among them "by the light: the hatch appears at most 3 times in any 60 ticks (got 30)", "across the edge (got 10)", and "gutters.gd … reads no `stirring`" |
  | `room_entered` not connected | `smoke_hud_alert` | 6: the swap, the respawn and the rest (inside `room_entered`: alert true, 17 frame shapes, 12 cue shapes), the first ticks after, and the binding count |
  | the lurker's glow left white (no colour line, no code) | `smoke_lurker` | 3: the light at rest (`#ffffff`), through a telegraph, and the demoted glow's sprite |
  | no wait after a cut telegraph | `smoke_lurker` | 2: 15 telegraph starts a second; "starts 21 ticks after it (got 10)". `smoke_hud_alert`: 0, as it should be: the frame's minimum and the cue's step hold the HUD's rates by themselves |
  | the wait also holds T3 | `smoke_lurker` | first run 0, **a hole**: held, T3 falls through to the row that keeps the timer, and with a telegraph forced one tick before, the kept timer was still full. The case now sets the flare's telegraph to its last 0.2 s first; second run 1: "the hunt comes 12 ticks after the switch (Spec.TELEGRAPH_MIN is 45)" |
  | the wait counted without the clock slack | `smoke_lurker` | 0, and it stays 0: from 0.0, 21 ticks of 1/60 s sum to exactly 0.35 in double precision, so on this build the slack changes nothing for this clock. Kept, as the stir clock keeps it (a tick's delta is not always 1/60: a hitstop scales it). Equivalent mutant, recorded as such |
  | a hatched segment's amber drawn as one rect under the lines | `smoke_hud_alert` | 7: the pictures, and "no pixel was drawn twice by a part (0 bad, 912 twice)" |
  | the frame's corners drawn twice | `smoke_hud_alert` | 2: the eight rects, and "16296 twice" |
  | `Gutters` reads a predator when built alone | `smoke_hud_alert` | 1: "Gutters built alone (no owner) reads no predator" |
- **The suite, after the last test change.** `cd game && ./run_tests.sh` -> `== ALL GREEN (44 tests)`, 4,108 `ok`. `smoke_perf` green with ten lurkers read each tick. The first full run of the session had one failure, `smoke_world`'s list of HUD parts (six, now eight).
- **Task 12, the commits and the build.** `e1d53d3` (feat: the game folder) and `f11b087` (docs), local, not pushed. `tools/export.sh` on the clean tree at `f11b087` (nvm's Node 24 on PATH) -> `== BUILD OK builds/20261216-f11b087, web download 11.1 MB (gzip; raw 40.9 MB), licences in 4 folders, PCK files windows 142 / linux 142 / web 142 / web_debug 151, 103 s`; the web smoke: 7 passed.
- **Task 13 (laptop look, sonlm): handed over 2026-12-16** with build `20261216-f11b087` and `builds/shots-1.27/` (31 PNGs): the web debug page with `?chain=20`, and again with `&set=reduce_flashing:true`; one list, keys a to h, written from the scripted run (walk right off the start ledge, hold Left, fall down the left side). The hand-over says what the gutters are, answers the art question, says that the shaft shows the edge eye half-open for about a third of a second and never open (the open eye is in `hud_alert_violet_x2.png`), asks the eye's place again in plain words, and names the frame's start at its peak under the pulse and the 0.4 s verdicts. **No verdict is recorded here until sonlm gives one.** The three boxes still open under Task 13 (the reduce-flashing run, the verdicts, applying what changes) are sonlm's look and what follows it.
- **Task 13, sonlm's first answers (2026-12-17, build `20261216-f11b087`, the web debug page).** Before them sonlm asked "What does this story even do"; the agent answered in plain words (three warnings, the one red, the 0.35 s wait) and gave the list again. sonlm's words, whole: "A. Ok. I thin the whole screen should be a bit brigter as well / B. I don't think normal players notice it / C. What / G. Ok / H. Ok".
  - **A (the frame's pulse): "Ok"**, kept. The second sentence, "the whole screen should be a bit brighter as well", is not yet understood (the game's darkness in general, or the play area lighting up with the warning, or the frame itself): asked, not guessed.
  - **B (the eye in the right gutter): "I don't think normal players notice it"**. A finding, with no change named yet: asked.
  - **C (the hatch): "What"**. No verdict. The agent's reading, its own: the question was not understood, or the hatch was not noticed in play; asked again with the picture named.
  - **D, E, F (the edge eye in play, where it stands, the 0.4 s minimum): no answer given.** No verdict is recorded.
  - **G (the wall glow in the one red): "Ok"**, kept. **H (the reduce-flashing run): "Ok"**, kept.
- **Task 13, the four open answers asked again as option questions (2026-12-17, the same build).** Each line is the question as asked and the option sonlm chose, in its words.
  - "Under A you wrote 'the whole screen should be a bit brighter as well'. Which one do you mean?" -> **"Game too dark always"** (the option's text: "The play area is too dark the whole time, lurker or not. I give you a link to try the brighter levels and you pick one."). Not this story's: it is `Settings.brightness` and `World.AMBIENT_LEVELS`, a GDD value. The links were given on the same build (`&set=brightness:2`, `:3`); the pick is sonlm's.
  - "B, the small red eye under the chain number in the right side bar: you said normal players won't notice it. What should I do with it?" -> **"Remove it"** ("The red border alone is the warning. The side bar stays cleaner."). A change: applied below, DESIGN first.
  - "C, the stripes ... Did you see them while playing?" -> **"Saw them, unclear"** ("I noticed the blocks change but did not know what it meant."). A finding, no change named: not a verdict yet.
  - "D, the eye at the edge ... Did you see it while playing?" -> **"Did not notice"** ("I did not see an eye at the edge at all."). It matches the scripted run (21 ticks, half-open, in a corner): this room cannot judge the cue. Unjudged in play, no change named: not a verdict yet.
  - E and F: still no answer. Asked again with C and D in one lettered list (C1/C2/C3, D1/D2/D3, "F: leave" or try it).
  - **The look so far, plainly: of the three warnings only the alert frame landed.** The gutter eye was not noticed, the hatch was seen and not understood, the edge eye was not seen.
- **Task 13, B applied: the alert eye in the gutter is removed (2026-12-17).** Docs first, then the tests red, then the code.
  - **Docs:** GDD (Lurker, Telegraph; the reserved-colour row), the GDD's epics summary, DESIGN (front matter: `alert-eye-top` and the `alert-eye` component out; the coordinates table's row, the Large HUD's row and the Components row out; the frame's row now says what carries shape and motion; Shapes; Do's and Don'ts), EXPERIENCE (the HUD table, Component Patterns, State Patterns, the accessibility floor's colour row, J2's step 4, A14), `epics.md` (FR36, UX-DR2, UX-DR29, UX-DR40 marked removed, the Large HUD list, UX-DR129, AC text of this story, UX O10's two lines), the decision log (a 2026-12-17 entry). Said to sonlm with the change: without the eye the gutter alert is the border and its pulse, and for a player who cannot tell red what is left is the lurker's own eyes opening and two thin lines at the top and the bottom of each gutter.
  - **Red first:** `test_fx` 1 FAIL ("EFFECTS has no alert_eye row"); `smoke_hud_alert` 8 FAIL, among them "...and nothing else: no eye under the chain number, on x 447-453, y 68-72 (... 13 px there, 17 shapes in all)" and "...and none for an alert eye: DESIGN has no alert-eye-top".
  - **Code:** `hud_alert.gd` (`shapes()` is the eight frame rects; the header says why there is no eye), `hud_art.gd` (`ALERT_EYE_TOP` out; `EYE_OPEN` stays, the edge cue draws it), `fx.gd` (the `alert_eye` row out: four rows are this story's), `gutters.gd` (a comment). Tests: `smoke_hud_alert` (the frame "and nothing else" on every tick; 126 checks), `test_fx` (four rows, and no `alert_eye`), `deck_mock.gd` and `screenshot.gd` (the sheet and the shots draw no gutter eye).
  - **Green:** `test_fx`, `smoke_hud_alert`, `smoke_hud`, `test_lint` each PASS alone; then `cd game && ./run_tests.sh` -> `== ALL GREEN (44 tests)`, 4,104 `ok` (4,108 before: the eye's checks are fewer). The shots were taken again into `builds/shots-1.27/` (31 PNGs, the tool's own checks PASS): `hud_alert_<zone>` and `alert_sheet_<zone>` show the frame with no eye under the chain number.
  - **As-built docs:** `project-context.md`, `game-architecture.md`, `docs/architecture.md`, `component-inventory.md`, `source-tree-analysis.md`, `development-guide.md`.
  - **Ledger, two new items, each with its owner:** "The game is too dark the whole time" (-> Story 1.30, or a commit of its own when sonlm names a level) and "With the alert eye gone, the gutter alert is a red border and nothing else" (-> E7, Story 7.14's accessibility pass).
  - **Commits and build:** `65b44ee` (fix: the game folder) and `e2f83a4` (docs), local, not pushed. `tools/export.sh` on the clean tree at `e2f83a4` -> `== BUILD OK builds/20261217-e2f83a4, web download 11.1 MB (gzip; raw 40.9 MB), licences in 4 folders, PCK files windows 142 / linux 142 / web 142 / web_debug 151, 110 s`; the web smoke: 7 passed. This is the build for what is still open under Task 13 (the hatch, the edge eye, where it stands, the 0.4 s minimum, and the brightness links).
- **Task 13, the rest of the verdicts (2026-12-17; the list was sent with build `20261217-e2f83a4`, the one without the gutter eye).** sonlm's words, whole: "A2. 3 is good / C1 / D1 / I still don't understand F".
  - **A2 (brightness): "3 is good".** Level 3 of `Settings.brightness` (ambient 0.45). Not this story's: the default changes on a commit of its own, GDD first (the ledger item and the decision log say so).
  - **C (the hatch): "C1"**, the option as it was written to sonlm: "leave them. The room that teaches the flare (Scaffold Drop, story 4.10) teaches the stripes too". **Kept as drawn.** Ledger -> Story 4.10; `epics.md` Story 4.10's AC line names the hatch.
  - **D (the edge eye in play): "D1"**: "leave it until the kit playtest (story 1.30), where I set up a spot in which it stays longer". **Not judged at this look, by sonlm's choice; nothing changes.** E (where it stands) goes with it: the list said "Where the edge eye stands (E) rides on D: if you pick D1 it is judged at the playtest too". Ledger -> Story 1.30.
  - **F (the 0.4 s minimum): "I still don't understand F".** Explained in one option question (the border would blink on and off when a warning ends almost at once; once it appears it stays at least 0.4 s); sonlm chose **"Fine, leave it (Recommended)"** ("Keep the 0.4 second minimum. The tests check it on every run; you do not need to try it by hand."). **Left as is, not looked at by hand; the tests hold it, and Story 1.30's review of the cut-short frame still covers it.**
  - **All eight keys now have sonlm's word:** A kept, B removed (applied), C kept and taught in 4.10, D and E left to Story 1.30, F left as is (not looked at), G kept, H kept. DESIGN's tags follow (the pulse and the 400 ms are sonlm's; `edge-cue-margin` stays a default for 1.30); the decision log's 2026-12-17 entry has the list.
- **After the last verdict (2026-12-17).** Docs only for this story: DESIGN's tags (the pulse sonlm's; the 400 ms left as is; `edge-cue-margin` still a default), `epics.md` Story 4.10's AC line, the decision log, two ledger items (the hatch -> Story 4.10; the edge eye -> Story 1.30). `test_deferred_owners`: 124 items, 0 unowned.
- **The brightness default, outside this story (its own game commit).** GDD and EXPERIENCE first; `Settings.SCHEMA` default 3; `SaveStore.SETTINGS_VERSION` 2, so a version-1 file (every install wrote one at its first run, holding "brightness 1") is replaced with the defaults. Red first: `test_state` 39 FAIL, `smoke_dev_tools` 5, `test_saves` 2. In the settings tests levels 1 and 3 changed places, so every "value that is not the default" still is one. Five mutants on a scratch copy, all caught: the default back to 1 (34 + 5 + 3), an older version read (4), a bad value keeping what was in memory (44), `reset()` leaving brightness (4), the version still 1 (24).
- **The suite with both changes:** `cd game && ./run_tests.sh` -> `== ALL GREEN (44 tests)`, 4,107 `ok`. The shots were taken again at the new default (31 PNGs, the tool's checks PASS; its one `ERROR:` line is ALSA finding no sound device under xvfb).
- **The commits and the build for review.** `23b5645` (feat: the brightness default, the game folder) and `5e3ca28` (docs: this story's closing docs and the brightness docs), local, not pushed. `tools/export.sh` on the clean tree at `5e3ca28` -> `== BUILD OK builds/20261217-5e3ca28, web download 11.1 MB (gzip; raw 40.9 MB), licences in 4 folders, PCK files windows 142 / linux 142 / web 142 / web_debug 151, 102 s`; the web smoke: 7 passed. It holds the eye's removal and the brightness default. sonlm has not been shown to have opened a build without the gutter eye: tests green; needs a laptop look. All tasks are ticked; Status -> review.
- **The build without the gutter eye, seen by sonlm (2026-12-22).** Asked with the palette build `20261221-15de276` (branch `exp/palette-sea`, which holds `5e3ca28`'s code unchanged but for the colours): "is the small eye under the big chain number gone, and does the game open bright by itself? 1: yes to both. 2: no." sonlm: "Yes". Which target was opened is not known. The palette branch was merged after this story's last commit (`0008f82`), so a review of this story reads `8a58c25..0008f82`, never `..HEAD`.

### Completion Notes List

- **The last open look is closed (sonlm, 2026-12-22, build `20261221-15de276`):** the small eye under the chain number is gone and the game opens bright by itself ("Yes"). The notes below that say the removed eye "has not been seen by sonlm in a build" were true when written. **Review range: `8a58c25..0008f82`**; the commits after it are the Layer 1 palette change (its own decision-log entries, 2026-12-21 and 2026-12-22), not this story's.
- Tasks 0 to 13 are done. The laptop look (Task 13) was closed by sonlm on 2026-12-17, in three rounds of answers; the first list was sent with build `20261216-f11b087` and the second with `20261217-e2f83a4`, and which build was open for each answer is not known; every verdict in the Debug Log is sonlm's word, quoted.
- **The laptop look, in one line each:** A the frame's pulse kept; B the eye in the right gutter removed; C the hatch kept as drawn, seen and not understood, taught in Story 4.10; D and E the edge eye not noticed in play, left to Story 1.30 by sonlm's choice; F the 0.4 s minimum left as is, not looked at by hand; G the wall glow in the one red kept; H the reduce-flashing run kept. **Of the three warnings only the alert frame landed at this look.**
- **Where the code now differs from the ACs as written, by sonlm's "Remove it" (2026-12-17):** AC3's `alert_eye` row is gone (four rows, not five); AC5's `ALERT_EYE_TOP` token is gone; AC6's `shapes()` is the eight frame rects with no eye (its title says "the frame and the eye"); AC12's "art" and "alert" cases check that nothing is drawn on x 447-453, y 68-72; AC13's shots show no gutter eye; the table "Numbers, written once" still lists the alert eye. The ACs can't be edited by the dev agent: `epics.md` (UX-DR40 marked removed, this story's AC line), DESIGN and the decision log's 2026-12-17 entry carry the change. The removed eye has not been seen by sonlm in a build: tests green; needs a laptop look.
- **Not this story's, done on its own commit the same day at sonlm's word ("3 is good"; "Reset old settings once"):** the default brightness is level 3 and the settings file is version 2. The build named for this story's review includes it. Its files (`game/scripts/rules/settings.gd`, `game/scripts/core/save_store.gd`, `game/tests/test_state.gd`, `smoke_dev_tools.gd`, `test_saves.gd`, commit `23b5645`) are left out of this story's File List on purpose: a review of the range `baseline_commit..HEAD` will see them and they are not this story's.
- **The art sheet (Task 3, sonlm, 2026-12-16):** glow A; the eye drawings, the hatch and the 2 px inset kept. The eye's 8 px clamp from the top and the bottom was not shown on the sheet and is asked at the laptop look.
- **What was built.** A predator says three things to the HUD (`telegraphing()`, `hunting()`, `stir_level()`), and `Gutters` reads them once a tick from group `predator`. `HudAlert` draws the red frame around both gutters for a telegraph, at least 0.4 s (the eye under the chain number went at the laptop look; corrected at the code review). `HudEdgeCue` draws the half-open, then open eye with its glow strip at the play area's edge for a lurker stirring off screen. `HudMeter` hatches the lit segments a toss would spend while a lurker stirs, telegraphs or hunts. A lurker whose telegraph was cut short waits 0.35 s before the next one from rest. The lurker's wall glow is the one predator red. Overlay 2's stand-in marker is gone.
- **What the shaft shows of the edge eye, measured:** with a chain of 20, a fall down the left side shows the half-open eye for 0.35 s in the bottom-left corner, 13 of its 21 ticks beside a lurker that is already on screen and telegraphing, then the frame for the 0.9 s telegraph, with the hatch throughout. The open eye was not seen from play in `m1_shaft`; it is in the `hud_alert_<zone>` shots. This is what the Dev Notes expected ("the edge eye is rare in the shipped shaft"); whether it warns enough is Story 1.30's question.
- **Not red-green for Tasks 5 to 8:** their test was written after the code. The red-checks are the proof it can fail: seventeen mutants, sixteen caught (two only after a hole each showed in the tests was closed), one equivalent (the clock slack, with the arithmetic in the Debug Log). (The count was written as sixteen and fifteen; the table has seventeen rows, since AC12's "the pulse restarts" was run as two. Corrected at the code review.)
- **A finding against the story's own reasoning (D5):** a frame that starts at its peak is dimmer over a cut-short alert's 24 ticks (mean alpha about 0.64) than one that started at its trough (0.76). The AC is built as written; the ledger and the hand-over carry it.
- **Deferred at the laptop look, each with its owner in the ledger:** the hatch is seen and not understood (Story 4.10); the edge eye was not noticed in play and its place is unjudged (Story 1.30); with the eye gone the gutter alert is a red border and nothing else (E7, Story 7.14); the game's darkness with the whole kit (Story 1.30); the top of the brightness range and the next settings migration (Story 1.36).
- **Deferred, each with its owner in the ledger:** a lurker that hunts off screen has no edge cue (Story 1.30); two edge cues on one spot can swap faster than the cue step (E4); a lurker reads the play rect one tick late while the camera moves, which can raise a 0.4 s alert after a camera snap (Story 1.30); the frame's start at its peak (Story 1.30); sonlm's "it looks very basic now", added to the 1.26 look's item (Story 1.30, with FR80's art pass in Epic 7).
- **Closed in the ledger:** the notice-edge flip (the wait), the off-screen rule for the edge cue, and the popups item (this story adds no popup).

### File List

New:
- `game/scripts/ui/hud/hud_alert.gd` (+ `.gd.uid`)
- `game/scripts/ui/hud/hud_edge_cue.gd` (+ `.gd.uid`)
- `game/tests/smoke_hud_alert.gd` (+ `.gd.uid`)

Changed, game code:
- `game/scripts/actors/lurker.gd`
- `game/scenes/actors/lurker.tscn`
- `game/scripts/core/fx.gd`
- `game/scripts/core/palettes.gd`
- `game/scripts/ui/gutters.gd`
- `game/scripts/ui/hud/hud_art.gd`
- `game/scripts/ui/hud/hud_meter.gd`
- `game/scripts/dev/overlays.gd`

Changed, tests and tools:
- `game/tests/spec.gd`
- `game/tests/test_fx.gd`
- `game/tests/test_palettes.gd`
- `game/tests/smoke_lurker.gd`
- `game/tests/smoke_hud.gd`
- `game/tests/smoke_world.gd`
- `game/tests/smoke_dev_tools.gd`
- `game/tests/deck_mock.gd`
- `game/tests/screenshot.gd`

Changed, design and docs:
- `_bmad-output/planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/gdd.md`
- `_bmad-output/planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/decision-log.md`
- `_bmad-output/planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/epics.md` (the laptop look, 2026-12-17)
- `_bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/DESIGN.md`
- `_bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/EXPERIENCE.md`
- `_bmad-output/planning-artifacts/epics.md`
- `_bmad-output/project-context.md`
- `_bmad-output/game-architecture.md`
- `docs/architecture.md`
- `docs/component-inventory.md`
- `docs/development-guide.md`
- `docs/source-tree-analysis.md`
- `docs/project-overview.md`
- `_bmad-output/implementation-artifacts/deferred-work.md`
- `_bmad-output/implementation-artifacts/sprint-status.yaml`
- `_bmad-output/implementation-artifacts/1-27-alert-frame-off-screen-stirring-and-flare-cost.md`

Changed by the code review (2026-12-22):
- `game/scripts/ui/hud/hud_meter.gd` (`COST_HOLD`, `show_cost(on, now)`, `clear_cost()`)
- `game/scripts/ui/gutters.gd` (the readers handed to the meter as they are, `stir_level()` under `has_method()` alone, `clear_cost()` on a new room, three comments)
- `game/scripts/ui/hud/hud_edge_cue.gd`, `game/scripts/actors/lurker.gd`, `game/scripts/core/fx.gd` (comments, and the `cost_hatch` row's `why`)
- `game/tests/smoke_hud_alert.gd` (149 checks, 126 before: `test_hatch_hold`, `test_hatch_no_gap`, `test_cue_freed`, the predator that is no `Node2D`, and the checks the review made able to fail)
- `game/tests/smoke_world.gd`, `game/tests/test_state.gd` (the brightness commit's tests), `game/tests/test_palettes.gd` (a label), `game/tests/screenshot.gd`, `game/tests/deck_mock.gd`
- `gdd.md`, `decision-log.md`, `DESIGN.md`, `EXPERIENCE.md`, `epics.md`, `project-context.md`, `game-architecture.md`, `docs/architecture.md`, `docs/component-inventory.md`, `docs/source-tree-analysis.md`, `docs/project-overview.md`, `deferred-work.md`, `sprint-status.yaml`, this file

Not in git (`builds/` is ignored): `builds/shots-1.27-review/` (the 31 pictures taken again after the review's change to the tool), and `builds/shots-1.27/` (31 PNGs: the six `alert_sheet_<zone>` and the six `hud_alert_<zone>` among them).

## Change Log

- 2026-12-22: Code review (`gds-code-review`) of `8a58c25..0008f82`, three independent layers: 47 raw findings, 37 after merging; 1 decision, 25 patches applied, 4 deferred with owners (two to Story 1.30, one to Story 1.32, one to E4), 8 dismissed; no acceptance criterion broken in the game code. sonlm's decision: the flare cost hatch keeps a hold of its own, 24 ticks from the last tick a lurker was a threat (`HudMeter.COST_HOLD`), because it dropped out for up to a third of a second and came back after a cut telegraph or a hunt that ended; GDD and DESIGN first. The brightness commit in the range was reviewed under its own heading (three test and ledger fixes). Suite `ALL GREEN` (44 tests, 4,130 `ok`); build `20261222-a8f0c6e-dirty` `BUILD OK`. Status -> done.
- 2026-12-22: sonlm's look at build `20261221-15de276` confirms the alert without the gutter eye and the brightness default ("Yes"). No code changed. The review range is `8a58c25..0008f82` (the palette merge that follows is not this story's). Status stays review.
- 2026-12-17: Dev session 3 (`gds-dev-story`): the laptop look's first answers on build `20261216-f11b087`. Kept: the frame's pulse, the wall glow in the one red, the reduce-flashing run. Changed: the alert eye in the right gutter is removed ("I don't think normal players notice it"; "Remove it"), DESIGN first: `HudAlert` draws the frame alone, `HudArt.ALERT_EYE_TOP` and the `alert_eye` row are gone. Ledgered: the game's darkness (Story 1.30) and the frame-only alert for a player who cannot tell red (Story 7.14). Then the rest of the verdicts the same day: the hatch kept and taught in Story 4.10, the edge eye and its place left to Story 1.30, the 0.4 s minimum left as is. Task 13 closed; suite `ALL GREEN` (44 tests, 4,107 `ok`); build `20261217-5e3ca28`; Status -> review. (The default brightness, level 3, is a commit of its own and not this story's.)
- 2026-12-16: Dev session 2 (`gds-dev-story`): sonlm's art-sheet picks (glow A; the eye art, the hatch and the 2 px inset kept) and Tasks 4 to 12. `Fx.alert_alpha()` / `glow_mix()` and five `EFFECTS` rows; `HudAlert`, `HudEdgeCue`, `HudMeter.show_cost()` / `hatched()`; `Gutters._read_predators()` and the `room_entered` reset; `Lurker.RETELEGRAPH_HOLD` (GDD and `Spec` first); overlay 2's stand-in removed; `smoke_hud_alert` (125 checks) and the changed tests; sixteen red-checks; the `hud_alert_<zone>` shots; GDD, DESIGN, EXPERIENCE, epics, project context, architecture, `docs/` and the ledger (three items closed, four added with owners). Suite green (44 tests, 4,108 `ok`); build `20261216-f11b087` (`BUILD OK`). Halted at Task 13 for sonlm's laptop look.
- 2026-12-10: Dev session 1 (`gds-dev-story`): Tasks 1 and 2. The predator contract (`telegraphing()`, `hunting()`, `stir_level()`), the lurker's wall glow in `Palettes.RED`, `Palettes.glow()`, the M1-red walk, `HudArt`'s tokens and grids, the art sheet (`alert_sheet_<zone>`). Suite green (44 tests, 3,931 `ok`). Halted at Task 3 for sonlm's picks.
- 2026-12-10: Story file created (`gds-create-story`), ready-for-dev. Q1 and Q2 answered by sonlm the same day: the 0.35 s wait after a cut telegraph, and the edge eye on the side edge.
