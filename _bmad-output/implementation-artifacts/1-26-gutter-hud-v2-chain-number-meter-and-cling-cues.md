---
baseline_commit: 04ec95e
---

# Story 1.26: Gutter HUD v2: chain number, meter and cling cues

Status: done

**Type:** dev, content, with two human gates: the art sheet (Task 3: the digits, the link icon, the chain 0 role) and the laptop look (Task 13) · **Epic:** 1, Kit v2: Fair Deaths, Full Move Set · **Checkpoint:** CP2 Kit (1.16–1.30) · **Branch:** `feat/m2-e1`

## Story

As a player,
I want my chain to grow visibly in the right gutter and my cling time to show beside me,
so that I feel every link and know when a cling will run out.

## Acceptance Criteria

All coordinates are screen pixels of the 480 × 270 view unless a line says "local". "Role" means `Game.palette.color(Palettes.Role.X)`. A tick is one physics tick, 1 / 60 s.

1. **The cling grace is chain state.** (`scripts/rules/chain_state.gd`; D2)
   - New fields `cling_left: float` (s of grace left) and `cling_grace: float` (s it was last refilled to), both 0.0 on a new `ChainState`.
   - `refill_cling(seconds: float)` sets both to `seconds`. `drain_cling(delta: float) -> bool` subtracts `delta` from `cling_left` and returns `cling_left <= 0.0`. `cling_fraction() -> float` returns `clampf(cling_left / cling_grace, 0.0, 1.0)`, and 0.0 while `cling_grace` is 0.
   - No signal: the grace is a timer its readers poll, as `Health.invuln` is. `rules/` purity holds (no `Game`, no `Engine`): the Player passes the seconds in.
   - Nothing else in `ChainState` changes: every existing case of `test_chain_state` passes untouched.

2. **The Player counts the grace through the chain, and the M1 popups are gone.** (`scripts/actors/player.gd`)
   - `_cling_left` is removed. `_ready()`, the landing branch and `_on_pogo_hit()` call `chain.refill_cling(Game.tuning.f(&"cling_grace"))` where they set `_cling_left` today; `_handle_cling()` runs `if chain.drain_cling(delta): chain.break_chain()` where it subtracts today. Same order, same arithmetic: a cling with a chain of 6 still banks 60 ticks in (`smoke_flare`'s premise).
   - New `cling_side() -> int`: `_cling_side` while `_clinging`, else 0.
   - `popup_banked()` and `popup_lost()` are deleted, with `_on_banked()`'s popup. No `Color(1, 0.93, 0.7)` or `Color(1, 0.35, 0.3)` remains in `player.gd`.
   - The per-hit popup over the hit is removed (Q2): `_on_pogo_hit()`'s `if loud` keeps `last_burst_frame`, `light_source.kick()` and `hit_burst.emit()`, and no longer calls `Fx.chain_popup()`.
   - **A safe end shows the bank.** `_on_banked(amount)` only stores the amount. `_on_chain_ended(links, by_hit)` takes it (and zeroes the store), returns on `by_hit or is_dead`, runs the bank-heal as today, and when the amount is above 0:
     - `Fx.bank_popup(_fx_parent(), at, links, amount)` with `at = global_position + Vector2(0, -18)`: 6 px (`popup-lift`) above the sprite's top, which is 12 px above the origin.
     - the sparks, asked at the end of the Player's tick, after `_process_swing()`: this handler only sets a flag, and the tick's end takes it. When `Fx.burst_allowed(last_burst_frame, now)` it sets `last_burst_frame = now` and calls `Fx.bank_burst(_fx_parent(), global_position)`. So a kill on the landing tick asks the gate first and keeps its sparks, and a bank inside the gap is whole and has no sparks (D7). A bank from outside the Player's tick (a room exit, a rest) plays its sparks at the end of the Player's next tick; a dead player plays none.
     - `chain_banked.emit(links, amount, at)`, the new `signal chain_banked(links: int, embers: int, at: Vector2)`.
   - A hit that breaks the chain, a death and a Flare Toss show no popup, no sparks and emit no `chain_banked` (the table in Dev Notes).

3. **`Fx` draws the bank.** (`scripts/core/fx.gd`; D7, D8)
   - `popup(parent, at, text, color)` changes its anchor and its length. `at` is the text's bottom centre: the Label is placed so the text is centred on `at.x` (its width asked of the font, rounded to a whole pixel) and its cap bottom is on `at.y` (`at.y - TextStyle.CAP_TOP - 6`). It rises `POPUP_RISE` over `POPUP_TIME := 0.6` s, holds alpha 1.0 for the first 0.3 s, fades to 0 over the last 0.3 s, and frees itself at 0.6 s. Under reduced motion it does not rise. The `(-10, -30)` offset and the 0.25 s delay are gone.
   - `bank_popup(parent, at, links, embers)` calls `popup()` with `TranslationServer.translate(&"POPUP_BANK") % [links, embers]` in `SPARK`. 8 px at every count.
   - `bank_burst(parent, pos)`: 12 sparks (`BANK_SPARKS`) living 0.3 s (`BANK_BURST_TIME`), shaped as `pop()`'s, plus the bloom: one `Sprite2D` of `art/light.png` with `additive()`, scale `BANK_BLOOM_SCALE := 0.25` (32 px across), amber at alpha `BANK_BLOOM_ALPHA := 0.5`, fading to 0 over the same 0.3 s, then freed. Under reduce flashing: 6 sparks at half alpha, 1 px, no bloom. It never asks the gate itself: the Player does.
   - `chain_popup()` is deleted (Q2).
   - `EFFECTS`: rows `popup` and `pogo_sparks` are reworded for what is true now; `chain_popup` goes; new rows, each with a `why`:
     - `bank_popup`: `ONCE`, `fn = "bank_popup"`, `reduced = "reduced motion: fades in place, no rise"`. Why it has no gate: one per safe end of a chain, outlined 8 px text that appears once and only fades.
     - `bank_burst`: `ONCE`, `fn = "bank_burst"`, `reduced = "reduce flashing: 6 sparks at half alpha, no bloom"`. Why: it shares the hit burst's gate and its `last_burst_frame`.
     - `chain_pop`: `MOTION`. `chain_step`: `MOTION`. `cling_drain`: `MOTION` (the grace bar and the cling cue). `meter_fall`: `ONCE`, `reduced = ""`, why: a fall and a fade that never brighten, once per broken chain. `ember_fly`: `ONCE`, `reduced = "reduced motion: no flight, the count is shown at once"`.
   - `warm_up()` is unchanged (it already draws a spark, a label and an additive sprite).

4. **World relays a bank to the HUD, and nothing calls the old popups.** (`scripts/world/world.gd`, `scripts/objects/ember_cache.gd`; D6)
   - `view_position(world_pos: Vector2) -> Vector2` returns `Vector2(CameraRig.GUTTER_WIDTH, 0) + world_pos - play_rect().position`. It reads the rig's own rect, never the engine camera.
   - `signal embers_banked(amount: int, at_view: Vector2)` and `show_banked(amount: int, at: Vector2)`, which emits it with `view_position(at)`. `_spawn_player()` connects the new player's `chain_banked` to a method that calls `show_banked(embers, at)`.
   - `_on_player_died()` no longer calls `popup_lost()`; the death's cost still goes into `_last_death`.
   - `EmberCache`: on a recovery of `n > 0` it calls `show_banked(n, global_position)` on the `world` group's node when it has the method, in place of `popup_banked`. A cache in a room loaded standalone recovers silently.

5. **The chain digits are grids in code, at four sizes.** (new `scripts/ui/hud/hud_digits.gd`, `HudDigits`, data and pure statics only; D1, D3; Q1)
   - `SIZES := [24, 26, 28, 32]` (DESIGN's type sizes). Each size has ten grids, `0` to `9`, rows of `X` and `.` as `HudArt`'s icons are.
   - One cell per size, the same for its ten digits: 12 × 18, 14 × 20, 14 × 22 and 16 × 24 (width × cap height). Every grid has ink in its first and its last row, and no two grids of a size are equal. A grid is drawn at one pixel per cell: nothing scales a digit at draw time.
   - The 24 and 32 sets are Fusion's own 8 px digits drawn ×3 and ×4 (the shapes in Dev Notes). The 26 and 28 sets are hand-pixelled from the same shapes.
   - `size_for(links: int) -> int`: 24 for 0–2, 26 for 3–5, 28 for 6–9, 32 for 10 and up (`STEP_LINKS := [3, 6, 10]`).
   - `GAP := {24: 3, 26: 3, 28: 4, 32: 4}`: px between two digits of a number.
   - `number(value: int, at: Vector2i, size: int) -> Array[Rect2]`: the rects of `value`'s digits with the first cell's top-left at `at`. `width(value, size) -> int`.
   - **The grids are drafts until sonlm approves them at the art sheet (Task 3), and they are not committed before that.**

6. **The chain number.** (new `scripts/ui/hud/hud_chain_number.gd`, `HudChainNumber`; UX-DR13, UX-DR34, UX-DR135, UX-DR136)
   - A HUD part like the four of Story 1.25: full rect, `shapes()` returns every rect, `_draw()` is `HudArt.play(self, shapes())`, `refresh()` redraws.
   - It shows `count` at `HudDigits.size_for(count)`, cap top on `HudArt.VALUE_TOP` (y 24), with `x0 = HudArt.CHAIN_X - width / 2` (integer division; `CHAIN_X := 450`). So `7` covers x 443–456 and `20` covers x 432–467.
   - Amber (`Palettes.AMBER`) at 1 and up. At 0 it takes `HudArt.CHAIN_ZERO_ROLE`: `Palettes.Role.EMPTY` until sonlm's pick at the art sheet (ledger "the dim chain 0 is hard to see").
   - `show_count(count, now)`: a higher count starts the pop: the number is drawn `HudArt.CHAIN_POP` (1 px) higher for `POP_TICKS := 4` ticks from `now`, then back. A lower count, or the same one, starts no pop and ends none. At a step the new size shows on the pop's first tick.
   - `reset(count)`: the count with no pop (a new life). `tick(now)` redraws only on the tick the pop ends.
   - The pop is the same under reduced motion and under reduce flashing (EXPERIENCE Game Feel: "Same").
   - No alert recolour, ever (UX-DR29).

7. **The meter, the notch and the grace bar.** (new `scripts/ui/hud/hud_meter.gd`, `HudMeter`; UX-DR35, UX-DR36, UX-DR37, UX-DR139)
   - 20 segments of 12 × 6 at `HudArt.METER_X` (x 444–455). Segment `n` (1–20) has its top at `y = 258 - 9 * (n - 1)`: segment 1 covers y 258–263, segment 20 y 87–92. Segments 1 to `count` are filled amber; the others are `HudArt.outline()` in the EMPTY role.
   - The flare notch: a 3 × 6 rect in the LABEL role at x 458–460, y 249–254 (beside segment 2), at every count.
   - `lit() -> int` returns the count shown (Story 1.27's hatch reads it).
   - `show_count(count, now)`:
     - higher: the new segments are lit at once.
     - lower and above 0 (a Flare Toss): the spent segments are outlines at once.
     - 0 from `n > 0`: segments 1 to `n` become outlines at once **and** a fall starts for them.
   - `clear_fall()` ends a fall at once (a safe end: the embers' flight is that moment's feedback). `reset(count)` shows a count with no fall.
   - **The fall** lasts `FALL_TICKS := 18`. At tick `t` (0 on the tick it starts) each fallen segment is drawn again as a filled rect, `t * t / 12` px lower (integer division; 0, 3, 12 and 24 px at t 0, 6, 12, 17), in `Color(Palettes.AMBER, 1.0 - float(t) / FALL_TICKS)`. The alpha only falls. A new chain during a fall lights its segments under the falling ones; a second break restarts the fall with the new segments.
   - **The grace bar:** `show_cling(on, fraction)`. While `on`, a 2 px wide rect in the HP role at x 440–441 whose bottom is y 263 and whose height is `ceili(full * fraction)`, with `full = 9 * count - 3` (the lit stack's height). It drains from the top. Nothing is drawn while `on` is false, at count 0, or at fraction 0.
   - It redraws only when a rect or a colour changes.

8. **The cling cue beside the player.** (new `scripts/actors/cling_cue.gd`, `ClingCue`, a `Node2D` child of `Player` in `scenes/actors/player.tscn`, after `Sprite`; UX-DR42; D5)
   - It reads its parent on its own physics tick (a child ticks after its parent): shown while `player.cling_side() != 0 and player.chain.count > 0 and px > 0`, with `px = ceili(8 * player.chain.cling_fraction())`.
   - Local rects, built by `shapes()` as `{rect, color}`: with the wall on side `s`, the bar's left column is `x = -12` for `s = 1` and `x = 10` for `s = -1` (2 px outside the 16 px sprite, on the side away from the wall), top `y = -12` (the sprite's head).
     - the outline, in the SURFACE role: `Rect2(x - 1, -12, 4, 8)` and `Rect2(x, -13, 2, 10)` (four sides, no corners);
     - the fill, in the HP role, over it: `Rect2(x, -12 + 8 - px, 2, px)`.
   - `material = Fx.unshaded()` (it must read in the dark). Colours are read in `shapes()`. It calls `queue_redraw()` only when its picture changes, and hides with `visible = false`.
   - It is not a light, has no `LightSource`, and names nothing under `ui/`.

9. **Banked embers fly into the carried row, which counts up as they land.** (`scripts/ui/hud/hud_embers.gd`; UX-DR137; D6)
   - `bank(amount: int, from: Vector2, now: int)`: under `Fx.reduced_motion()` it does nothing. Else it launches `k = mini(amount, FLY_MAX)` embers (`FLY_MAX := 5`); ember `i` leaves at `now + FLY_STAGGER * i` (`FLY_STAGGER := 3`) and lands `FLY_TICKS := 18` later; each carries `amount / k` embers and the last one the remainder too. `from` is clamped into the view.
   - While an ember is in the air the carried row shows `maxi(carried - in_flight, 0)`, where `in_flight` is the sum the embers still in the air carry. A landing lowers `in_flight` and shows the row again. When the last one lands the row shows `carried`.
   - A flying ember is the 5 × 5 `HudArt.EMBER` grid, ×1, amber, centred on `from.lerp(target, u * u)` with `u = (now - left) / FLY_TICKS`, rounded to whole pixels. `target` is the centre of the carried icon in the layout in force, read every tick. It is in `shapes()`, so the part redraws every tick while one flies and not otherwise.
   - **Snap rules:**
     - `show_carried(c)` with `c` lower than the last carried value (a death's cost, a rest's deposit, a new dive, a load) cancels every flight and shows `c`.
     - `show_carried(c)` with `c` the same or higher shows `maxi(c - in_flight, 0)`; flights go on.
     - `clear_flights()` (a new life, from `bind_player()`) cancels every flight and shows the true count.
   - The held row is unchanged from Story 1.25: it shows the true `held` in the frame it changes.

10. **`Gutters` binds the new parts.** (`scripts/ui/gutters.gd`)
    - Parts are added in this order: frame, pips, embers, save icon, chain number, meter.
    - Once, in `_ready()`: `world.embers_banked` → `_on_embers_banked(amount, at_view)`, which calls `_embers.bank(amount, at_view, Engine.get_physics_frames())`. With no World as owner nothing is connected and nothing flies.
    - `bind_player()`: disconnects the last life's `chain.changed` and `chain.ended` and connects the new ones; then `_number.reset(count)`, `_meter.reset(count)`, `_embers.clear_flights()`.
    - `chain.changed(count)` → `_number.show_count(count, now)` and `_meter.show_count(count, now)`. `chain.ended(links, by_hit)` → `_meter.clear_fall()` when `by_hit` is false.
    - `_physics_process()` also ticks the number and the meter, and calls `_meter.show_cling(_chain.clinging and _chain.count > 0, _chain.cling_fraction())` when a chain is bound.
    - `_apply_palette()` refreshes the two new parts.
    - Methods only, no lambda; no `Player` is kept (`smoke_hud` `test_sources` still passes).

11. **One string key replaces two.** (`game/text/strings.csv`, `tests/strings_check.gd`)
    - `POPUP_BANKED` and `POPUP_LOST` are removed; `POPUP_BANK,x%d +%d` is added. `FORMATS` becomes `{"POPUP_BANK": ["%d", "%d"]}`.
    - The regenerated `strings.en.translation` is committed with the CSV. The table never goes header-only (Dev Notes: probed).

12. **The chain link icon is settled.** (`HudArt`, `HudFrame`; ledger "The chain link icon reads as the digit 0")
    - Per sonlm's pick at the art sheet, one of: the redrawn 7 × 7 grid replaces `HudArt.LINK` and `HudFrame` draws it in the LABEL role at (`RIGHT_ICON_X`, `ICON_TOP`); or no icon is drawn and `LINK`, `RIGHT_ICON_X`, `ICON_TOP` and `GUTTER_ICON` are deleted where nothing else uses them.
    - Until the pick, nothing is drawn there (as today).

13. **Tests.** (new `tests/smoke_hud_chain.gd`; edits listed in Dev Notes)
    - `test_chain_state`: new cases for the grace (refill, drain to the tick it runs out, the fraction's ends, a refill mid-drain, `cling_grace` 0), added without editing an old case.
    - `smoke_hud_chain`, each expected number written in the test from DESIGN, never read from the part:
      - **art:** `HudDigits` holds AC5's rules; `size_for()` at 0, 2, 3, 5, 6, 9, 10, 20.
      - **number:** for every count 0–20 the rects are the digits' grids at AC6's place, inside x 421–478, amber or the zero role; `20` is 36 px wide.
      - **pop:** tick by tick: 1 px up for 4 ticks on a gain, none on a drop, the new size on the pop's first tick, the same with reduced motion on, and through a pause and a ×0.05 hitstop.
      - **meter:** every segment's rect at counts 0, 1, 2, 12 and 20; the notch at count 0 and 20; no rect outside x 421–478.
      - **fall:** a hit that breaks a chain of 6 and a death each start an 18-tick fall whose alpha never rises; a landing and a Snuff start none (the meter is 20 outlines on that tick); a toss from 8 leaves 4 lit and no fall.
      - **grace:** in a real cling on `tests/rooms/moves/t_fast_fall.txt` (or a room added beside it): the bar's height against `ceili(full * fraction)` every tick, the cue's `px` against `ceili(8 * fraction)` on the same ticks, both gone on the tick the chain banks, nothing at chain 0, a second cling on the same chain starting below full, a pogo hit refilling it, the bar still while the tree is paused.
      - **cue:** the cue's rects for a wall on each side.
      - **bank:** a landing with held embers: one Label reading `x{links} +{embers}` centred 6 px over the sprite's top, gone 0.6 s later; 12 sparks when the gate allows and none inside 20 ticks of a hit's burst; the other way, a kill 10 ticks after a bank's sparks plays none and `hit_burst` stays quiet; a swing that kills on the landing tick plays the kill's sparks and the bank plays none; 6 under reduce flashing and no bloom; the embers' shares sum to the amount; on every tick `shown + in_flight == carried`; for a bank of 5 embers or more the last ember lands 30 ticks after the bank; with reduced motion on nothing flies and the row is right at once.
      - **snap:** a death, a rest and a respawn during a flight each end it with the true count; a room cut with a live chain flies (the popup is freed with the old room); a recovered cache flies from the cache.
      - **no bank for these:** a hit that breaks a chain, a death, a toss: no Label, no sparks, no flight, and the carried row right on that tick.
      - **binding:** after a respawn the old life's `ChainState` moves nothing in the right gutter; one method connection per signal.
      - **zones:** the zero, the empty segments, the notch, the bar and the cue take the new zone's roles on `Game.palette.changed`.
      - **redraws:** with a still chain, 60 ticks draw nothing (the `draw` signal, as `smoke_hud` `test_redraws`).
    - `test_fx`: the new rows hold the row rules; `bank_popup()` and `bank_burst()` have rows; the popup's rise, 0.6 s and reduced-motion case; the burst's counts.
    - Red-checks in a scratch copy, each recorded with its mutant and the checks that failed: the pop lasts 5 ticks; `size_for(3)` returns 24; a safe end leaves the fall running; the grace bar uses `floori`; the cue sits on the wall's side; `bank()` drops the remainder; a death leaves a flight in the air; the bank burst ignores the gate.

14. **Shots and the two gates.** (`tests/deck_mock.gd`, `tests/screenshot.gd`; D10)
    - `deck_mock.gd` draws the chain number from `HudDigits`, never from the font.
    - New shots, saved ×2 and ×3 with nearest: `digits_sheet` (the forty digits by size; the lone `0` at 24 px in the EMPTY role and in the LABEL role, on the gutter fill of each zone; the right gutter three times with the number `12` under icon A, icon B and no icon, and the lantern beside them), and `hud_chain_<zone>` at counts 0, 4, 7 and 12.
    - The six `hud_<zone>_x2.png` / `_x3.png` shots of Story 1.25 now show the right gutter at 20 links.
    - **Art sheet (Task 3) and laptop look (Task 13): HALT and ask at each. The agent never fills in a verdict.**

15. **Docs, ledger, green, build.**
    - DESIGN and EXPERIENCE first, then `epics.md`'s UX-DR lines, then the code docs (the list in Dev Notes).
    - `deferred-work.md`: the three items this story owns are closed with sonlm's words, 1.25's D12 hand-off is answered, the popups item owned by Story 1.27 is updated, and every new item has an owner line.
    - `cd game && ./run_tests.sh` → `== ALL GREEN`; `tools/export.sh` → `BUILD OK`.

## Tasks / Subtasks

- [x] Task 1: the cling grace moves into `ChainState` (AC1, AC2 first three bullets)
  - [x] read `tests/test_chain_state.gd` first; add the fields and the three methods; add the new cases
  - [x] `player.gd`: replace `_cling_left`; add `cling_side()`
  - [x] rename the tests' writes and reads: `smoke_fast_fall.gd` (lines 228, 236), `smoke_moves.gd` (132), `smoke_burst.gd` (209, 222) → `_player.chain.cling_left`
  - [x] run the suite: green before anything else is touched
- [x] Task 2: `HudDigits` drafts and the sheet (AC5, AC14)
  - [x] the 24 and 32 sets from Fusion's shapes (Dev Notes), then the 26 and 28 sets by hand
  - [x] two link candidates as 7 × 7 grids: A two joined links, B a link on its side
  - [x] `deck_mock.gd` and `screenshot.gd`: the `digits_sheet` shots, into `builds/shots-1.26/`
- [x] Task 3: **art sheet (sonlm). HALT and ask, with the shots and the laptop copy line.** Three picks, as option lists:
  - [x] the digits: approve, or name what to change (redraw, show again)
  - [x] the link icon: A, B or none
  - [x] the chain at 0: the EMPTY role or the LABEL role, judged in the ×2 shot at Deck size (the 1.18 procedure: nearest scaling, the image 11.3 cm wide)
  - [x] record sonlm's words in the Debug Log with the date; apply them (DESIGN first)
- [x] Task 4: `Fx`: `popup()`'s anchor and length, `bank_popup()`, `bank_burst()`, the rows; `chain_popup()` out (AC3)
- [x] Task 5: `player.gd`: the bank on a safe end, `chain_banked`, the popups out (AC2)
- [x] Task 6: `world.gd` and `ember_cache.gd`: `view_position()`, `show_banked()`, `embers_banked`, the death popup out (AC4)
- [x] Task 7: strings: the key swap, `FORMATS`, the regenerated `.translation` (AC11)
- [x] Task 8: `HudArt` tokens, `HudChainNumber`, `HudMeter`, the link pick in `HudFrame` (AC6, AC7, AC12)
- [x] Task 9: `ClingCue` and `player.tscn` (AC8)
- [x] Task 10: `HudEmbers.bank()` and the snap rules; `Gutters` (AC9, AC10)
- [x] Task 11: tests (AC13)
  - [x] `tests/smoke_hud_chain.gd`
  - [x] the edits to existing tests (Dev Notes, "Tests that change")
  - [x] the eight red-checks and the probes of "Risks and traps", recorded
- [x] Task 12: shots, docs, ledger, green, export (AC14, AC15)
- [x] Task 13: **laptop look (sonlm). HALT and ask; never fill in a verdict.** Recorded in the Debug Log with the date and the build.
  - [x] hand over `builds/shots-1.26/` and the build with the exact laptop lines (the jump-server form)
  - [x] in the build: pogo a chain to 12 (the number pops and steps at 3, 6 and 10, the meter fills, no popup over the hit); land (the popup, the sparks, the embers flying, the carried row counting up); take a hit mid-chain (the segments fall and dim); toss a flare at 8 (the meter drops to 4); cling with a chain (the cue and the bar drain together; kick, pogo, cling again); cling until the chain banks; pick up an Ember Cache
  - [x] the same with `--set=reduce_flashing:true` (6 dim sparks, no bloom) and `--set=reduced_motion:true` (no rise, no flight)
  - [x] verdicts, each keep or change: the pop and the steps; a hit with no popup over it; the fall; the bank (popup, sparks, flight and when the flight starts); a kill just after a landing, which has no sparks; the cue and the bar; a cling at chain 0, which shows neither; the number at Deck size in `hud_chain_<zone>_x2.png`
  - [x] apply what sonlm changes (DESIGN first, then code and tests), run the suite again

### Review Findings

Code review 2026-12-10 of `04ec95e..30e6c0b` (53 paths, 6,426 diff lines; the tree was clean). **All three layers ran as independent reviewers and all three reported.** The Blind Hunter read the `game/` half alone (5,014 lines, no project access): 19 findings and 13 things it could not settle from the diff. The Edge Case Hunter traced the same half with read access to the code, then checked the commit messages' claims: 11 findings. The Acceptance Auditor walked AC1 to AC15 against the whole diff, the document hunks included: 16 findings, and no acceptance criterion broken in the game code. 46 raw findings, 35 after merging. Every finding below was checked against the code or the document by the reviewing session before it was sorted. The 13 unsettled points were settled by reading the code they depend on or by a probe the project already holds, except one comment, which patch 20 probed. Outcome: 3 decisions (sonlm, 2026-12-10), 20 patches applied (sonlm: apply every patch), 0 deferred, 12 dismissed. The suite before any patch: `== ALL GREEN (43 tests)`, 3,890 `ok`; after: `== ALL GREEN (43 tests)`, 3,915 `ok` (and `test_chain_state` 159 checks, 157 before). `tools/export.sh` on the patched tree, before any commit: `BUILD OK builds/20261210-30e6c0b-dirty` (web download 11.1 MB gzip, the web smoke 7 passed). The review's three red-checks, each written before its fix and failed on the unpatched code: a room exit's bank left `last_burst_frame` at the cut's frame (1314, was -1); a safe end 5 ticks into a hit's fall left nothing falling; a death on the landing tick left the popup `x4 +10` and one `chain_banked`. Two new cases were also checked the other way, by breaking the code on purpose: the cue made to redraw every tick fails `test_cling_redraws` (58 redraws), and the cache without its `has_method()` guard is a script error in `test_standalone_recovery`. The screenshot tool was run on the patched tree, since patches 18 and 19 edit it and the mock it draws: it exits clean with all 19 shots. 13 are byte for byte the laptop look's (`builds/shots-1.26/`, which was not written over). The other 6 differ from run to run, and the unpatched commit's own run differs from the look's in the same way: the held ember's flicker frame (18 px at ×3, 32 px at ×2, 28 px in `shaft_spawn_chain0`) and `shaft_chain10_telegraph` (23,000 to 31,000 px between any two runs, patched or not). No shot holds the three rare cases the decisions and patches 1 and 3 change.

**Decisions (sonlm, 2026-12-10)**

- [x] [Review][Decision] A bank on the tick the player dies still showed its popup and its flight — `_on_chain_ended()` put up `x{n} +{embers}` and emitted `chain_banked` at the landing, before `_poll_contacts()` ran on the same tick, so a lethal contact on that tick left the popup standing over the death for 0.6 s and embers flying. The sparks already waited for the tick's end and a dead player played none (AC2). [`game/scripts/actors/player.gd`] — **sonlm: show nothing.** A safe end made inside the Player's own tick (a landing, a Snuff, a cling timeout) now waits in `_bank_wait` for `_finish_bank()`, the tick's last call, and is not shown if the player died in between: no popup, no `chain_banked`, no flight, no sparks. The embers did bank (Story 1.19 D3), and the death's cost takes them as carried ones; the gutter's rows move at once. A bank from outside the tick (World's exit poll, a rest's deferred finish) is shown at once, as before: nothing of that tick can kill in between, and a rest's deposit must find the flight started to end it. `smoke_hud_chain` `test_bank_on_death_tick` holds it, red-checked. This adds a clause to AC2's "a safe end … also shows the bank": except on a tick the player dies. DESIGN's Bank popup row, EXPERIENCE's Chain bank row, `project-context.md`, `docs/architecture.md` and `docs/component-inventory.md` say so.
- [x] [Review][Decision] Bank popups can come faster than three a second, and the verdict the ledger promised was never asked — the popup has no gate (D7). By reading, not measured: a player who Snuffs after every single pogo hit gets one popup per hit; the only floor is the attack cooldown (0.22 s, 14 ticks), and with the smallest gap measured between two counted hits (18 ticks) that is about 3.3 a second, from play that throws the chain away each hit. [`game/scripts/core/fx.gd:94-95`] — **sonlm: keep it unlimited.** Small text that appears once and only fades is no flash. No code change. The ledger note under "The bank and loss popups are outside the burst's gate" carries the verdict (what stays with Story 1.27 is only what that story adds over the play area); GDD Flash safety, NFR8 and DESIGN's Bank popup row say the popup has no gate.
- [x] [Review][Decision] A room exit with a live chain shows only the flying embers, and the verdict the ledger promised was never asked — the popup and the sparks are the old room's and are freed with it before a frame is drawn (D11). [`game/scripts/world/world.gd`] — **sonlm: keep, the flying embers are the exit's cue.** No change to what is seen (patch 1 is the gate's stamp). The ledger note under "No bank popup at a room cut" is closed; DESIGN's Bank popup row and EXPERIENCE's Chain bank row say so.

**Patches (all applied)**

- [x] [Review][Patch] 1. A room exit's bank stamped the burst gate for sparks nobody saw: World banks the chain in its own tick, the Player's tick of the same frame played the burst into the old room and set `last_burst_frame`, and the deferred swap freed that room before a frame was drawn. A kill inside 20 ticks of arriving was then quiet for no burst the player saw. [`game/scripts/actors/player.gd`, `game/scripts/world/world.gd`] — fixed: `World._on_exit_reached()` calls `Player.drop_bank_burst()` after its `break_chain()`; a rest keeps its sparks, as AC2 says. `test_snap` case 5 (the cut with the Player ticking: no sparks, no bloom, the gate as it was; red-checked) and case 6 (a rest with the Player ticking: 12 sparks and one bloom at the end of the Player's next tick, in the rebuilt room, no popup there). This adds a clause to AC2's "a bank from outside the Player's tick (a room exit, a rest) plays its sparks at the end of the Player's next tick": a room exit's are dropped, since they would go with the old room unseen (D11).
- [x] [Review][Patch] 2. "The landing after a toss shows its own bank, never the toss's share" could not fail: a toss from 8 links banks 18 and leaves 18. [`game/tests/smoke_hud_chain.gd`] — fixed: the toss is from 5 links (it banks 9 and leaves 2 links holding 6, so the popup must read `x2 +6`), and `test_chain_state` `test_links_always_hold_embers` holds the rule `_on_banked()`'s comment rests on: from 1 link to past the cap, tossed down or not, a chain with links holds at least 1 ember, so every break emits `banked` and then `ended`. The Blind Hunter's `_banked = 0` after a toss was not added: the rule makes it dead code.
- [x] [Review][Patch] 3. A safe end inside the 18 ticks after a hit's break cut the hit's fall short: `changed(0)` replaced the running fall with the new chain's segments and `ended(_, false)` cleared it in the same call. [`game/scripts/ui/hud/hud_meter.gd`] — fixed: `show_count(0)` remembers the fall it replaces (`_under`), and `clear_fall()` puts it back; the fall's own end no longer goes through `clear_fall()`. `test_fall` holds it tick by tick (red-checked). DESIGN's Chain meter row says so.
- [x] [Review][Patch] 4. The flight's target in the stacked layout, and a layout change mid-flight, had no assertion. [`game/tests/smoke_hud_chain.gd`] — fixed: `test_flight_stacked` (last in `run()`: it leaves a window size behind): at 960 × 540 a bank of 21 flies to (30, 159) on every tick, the two layouts' lines differing on 27 of the 30; a change to ×3 at tick 6 bends the embers in the air to the side-by-side icon at once.
- [x] [Review][Patch] 5. "A dead player plays none" (AC2) had no assertion. — fixed with the first decision: `test_bank_on_death_tick` kills the player inside the landing's `break_chain()`, after the Player's own handler, and holds no popup, no sparks, no bloom, no `chain_banked`, no `embers_banked`, nothing in the air, the 10 embers in the cache.
- [x] [Review][Patch] 6. "A cache in a room loaded standalone recovers silently" (AC4) had no assertion. [`game/tests/smoke_embers.gd`] — fixed: `test_standalone_recovery` on the room harness, whose `world` node has no `show_banked()`: the 9 are carried again, the node is gone, no text; without the guard it is a script error (checked).
- [x] [Review][Patch] 7. The cue's and the grace bar's "redraws only when its picture changes" (AC7, AC8) had no assertion. [`game/tests/smoke_hud_chain.gd`] — fixed: `test_cling_redraws`: through a 59-tick cling with one link the meter redraws 6 times (the bar's heights and the bank) and the cue 7, and neither while the cling goes on bare.
- [x] [Review][Patch] 8. "No fall left over from the death" read a meter whose fall had ended 18 ticks before the respawn, so `reset()`'s clearing held nothing. [`game/tests/smoke_hud_chain.gd`] — fixed: `test_binding` binds by hand 5 ticks into a hit's fall (nothing falls after) and on the first tick of a pop (the number back on y 24).
- [x] [Review][Patch] 9. Three checks compared the test's constants with themselves. [`game/tests/smoke_hud_chain.gd`] — fixed: the segment places are asked of `HudMeter.segment()`, `notch.size() == 18` is gone, and `test_cue_sides` holds the scene's sprite to 16 × 24 centred on the player before the cue's rects are measured from it.
- [x] [Review][Patch] 10. `test_fx`'s popup and bloom timings lost the line that named a slow frame. [`game/tests/test_fx.gd`] — fixed, more lightly than proposed. The finding was half wrong, and a guard that failed the case on any frame over 0.1 s failed on every run: the first frame of the popup case is 0.14 s each time (it holds the test's own work before the loop), and the checks pass, because the popup's tween and the test's sum count the same frames. So the checks stand, and their messages now print the longest frame after the first, so a failure on a busy server says what it was.
- [x] [Review][Patch] 11. EXPERIENCE's Cling cue row said "Appears full". — fixed: the grace that is left; a landing or a pogo hit refills, a new cling does not; nothing at chain 0.
- [x] [Review][Patch] 12. `epics.md` NFR8 and NFR9 still named the chain popup. — fixed, after the GDD's two lines: the hit burst without the popup, the bank's burst in the same gap, the popup ungated; amber for the chain number and meter and the bank popup.
- [x] [Review][Patch] 13. UX-DR27 and DESIGN's "Do" list left out the banked embers' flight. — fixed: both lists name the banked embers on their way to the left gutter.
- [x] [Review][Patch] 14. DESIGN tagged the fall, the flight and the steps "until Story 1.26's laptop look". — fixed: the fall and the flight are marked kept (sonlm, 2026-12-10); the steps keep their default tag, pointed at Story 1.30's review; the three code comments follow (`hud_chain_number.gd`, `hud_meter.gd`, `hud_embers.gd`).
- [x] [Review][Patch] 15. `docs/component-inventory.md`: the `EFFECTS` list and World's `popup_lost`. — fixed: the list names `bank_popup`, `bank_burst` and the HUD's eight rows and says `chain_popup` is gone; a death shows no text.
- [x] [Review][Patch] 16. `docs/development-guide.md` taught the deleted key. — fixed: `tr("POPUP_BANK") % [links, embers]`.
- [x] [Review][Patch] 17. Smaller stale wording. — fixed: EXPERIENCE D1 and `epics.md` Story 1.26's AC say which two sizes are hand-pixelled; `hud_meter.gd` cites "Chain break".
- [x] [Review][Patch] 18. `deck_mock.gd`'s unused `CHAIN_BASE_SIZE` and `_text()`'s `font_size`. — fixed: both removed, the comment says the number is drawn from `HudDigits`.
- [x] [Review][Patch] 19. `_shoot_sheet()` left the second page unfreed on a wrong render size. — fixed: the pages not yet shown are freed before the return.
- [x] [Review][Patch] 20. Two comments. — fixed: `_flights`' comment says nothing reads their order; `cling_cue.gd` said `_draw()` does not run headless, and the probe on 4.7.2 says it does (a `Node2D`'s `_draw()` ran once on entering the tree and once per `queue_redraw()`, with the `draw` signal each time), so the comment says its pixels can't be read back.

**Dismissed (12), with the reason**

- `ClingCue` holds its parent as a typed `Player` member and `light_query` stays quiet (the story hands this to the review). Kept: the rule is that predators find the player only through lights; the cue is the Player's own child, set by the scene, with no cast and no lookup, and the quiet sample in `test_lint` records that on purpose.
- A flying ember's last drawn tick is 17 / 18 of its path, so it is never drawn on the icon: AC9's formula as written (`u = (now - left) / FLY_TICKS`), one tick's travel at the flight's fastest, kept at the look (verdict D).
- With reduced motion on, a recovered cache shows only the carried number changing: as specified (`ember_fly`'s reduced variant, D12).
- `EmberCache` reads `get_tree()` and `global_position` after the call that frees it: the free is `queue_free()`, deferred, and the lint forbids any other.
- A falling segment and a flight's start can lie partly outside the 480 × 270 view: the viewport clips them; the fall's 24 px is DESIGN's and was kept at the look (verdict C).
- 20 of the 40 digit grids are not reachable with today's steps: AC5 asks for all four sizes whole, sonlm approved all four at the art sheet, and the steps are a default Story 1.30 may move.
- `at_view == (60, 0) + pos - play` restates `World.view_position()`: it is AC4's formula with the test's own literal, read from the public rect.
- `HudEmbers.bank()` trusts its caller that the dive already holds the embers: one seam (`World.show_banked()`), two callers, both after the state moved; `maxi(…, 0)` is the guard.
- The Deck mock keeps its own copies of the HUD's numbers: it is DESIGN drawn apart from the code on purpose, the sheet it made is signed, and `smoke_hud_chain` holds the build's pixels.
- "No popup, no sparks" checks look only under the room: every effect is spawned through `_fx_parent()`, the room (AR23).
- A lone `1` and 10 to 19 sit 1.5 to 2 px right of x 450 by their ink: the number is centred by its cells (AC6), and the digits were approved at the art sheet and read at the look (verdict H).
- The 26 px and 28 px art is held by rule, not pinned pixel by pixel: an edited digit shows in the diff of `hud_digits.gd`; a second copy in the test would only be changed with it.

## Dev Notes

### What this story is (and isn't)

After it the right gutter is the chain: a large number that pops on every link and steps up at 3, 6 and 10, a 20-segment meter with the flare notch, and a bar that drains while you cling. Beside the player a small cue drains with it. A chain that ends safely shows `x12 +78` over the player, a burst of sparks, and embers that fly into the carried row. The three M1 popups (`+N banked`, `-N lost`, the `x5 +5` over each hit) are gone.

**Not here, each with its owner:** the alert frame and eye, the edge cue, the cost hatch (1.27); the death card and the ember rows counting down (1.29); the chord on a bank and the music layer at a size step (E3); the rest sequence (1.32); a cue at the cap (O11, E7: at 20 links a hit emits no `changed`, so nothing pops); Large HUD (7.4).

### What exists today (read before editing)

- **`ui/gutters.gd`, `ui/hud/*.gd`:** as built in Story 1.25. Read `hud_art.gd`'s header and `hud_pips.gd` whole: every new part copies that shape (`HudArt.place(self)`, `shapes()`, `refresh()`, `tick(now)`, `_draw()`). `HudArt.outline()` already exists for the meter.
- **`rules/chain_state.gd`:** signals in order. A break (`break_chain()`, `break_by_hit()`): `banked(amount)` when held > 0, `changed(0)`, `ended(links, by_hit)` when links > 0, `held_changed(0)`. A toss: `banked(share)`, `changed(count)`, `held_changed`. A death (`lose()`): `changed(0)`, `held_changed(0)`, never `ended`. A hit at the cap: `held_changed` only.
- **`actors/player.gd`:** `_cling_left` is refilled in `_ready()`, on the floor (every grounded tick) and in `_on_pogo_hit()`; it is **not** refilled when a cling starts. `_handle_cling()` drains it each clinging tick and calls `chain.break_chain()` on every tick at or under 0 (a no-op once the chain is 0; the cling itself goes on). No swing happens during a cling (`_handle_attack()` is skipped), so a pogo hit can't refill a cling in progress: the refill comes between two clings.
- **`core/fx.gd`:** `popup()` puts the Label at `pos + (-10, -30)`, rises 14 px over 0.6 s and fades over 0.6 s after 0.25 s. `chain_popup()` draws `x%d  +%d` through it. `pop()` is the spark burst; `burst_allowed()` is the gate.
- **`world/world.gd`:** `_spawn_player()` wires each life (`chain.banked` → `Game.dive.add_carried`, `hit_burst` → the camera kick). `_on_player_died()` calls `_player.popup_lost(lost)`. `play_rect()` is the rig's.
- **`objects/ember_cache.gd`:** calls `body.popup_banked(n)` after `Game.slot.recover_cache()`.
- **`scenes/actors/player.tscn`:** `Sprite` is `player.png`, 16 × 24, centred on the origin: x −8 to 7, y −12 to 11.
- **`tests/deck_mock.gd`:** draws the chain number with the font at size 24 and 32, its cap top on y 24. That is the picture sonlm signed off in 1.18, and why the sizes below are type sizes.
- **`text/strings.csv`:** two rows, both removed here.

### Decisions

Story-author decisions; sonlm can veto any before dev. Q1, Q2 and Q3 are in "Questions for sonlm": sonlm answered all three on 2026-12-10 with the defaults below.

- **D1 (Q1): the digits are grids in code, as the icons are.** The epic's AC put them in `tools/sprites/` through `build_sprites.py`. Three things decide against that. The lone `0` takes a zone role, and the sprite palette has no key a role can tint (project rule: stop and ask). A HUD part's `shapes()` is what a headless test reads, and a texture is not in it. And Story 1.25's Q1 (sonlm, 2026-12-03) set grids in code for the icons and left the digits to this story. `HudDigits` is its own file because forty grids would bury `HudArt`'s tokens. sonlm chose this route on 2026-12-10, and the epic's AC was amended the same day.
- **D2: the cling grace lives in `ChainState`.** The gutter keeps no `Player`, only the life's `ChainState`; the bar needs the grace every tick. The grace is already "chain state" in the GDD's table ("paused, 1.0 s per chain") and in `test_chain_state`'s remit. It is polled, not signalled: a timer that moves every tick, like `Health.invuln`. The Player still counts it on game time, so a hitstop and a pause stop it; the HUD shows the value and keeps no clock for it.
- **D3: the four sizes are type sizes, and the ink is the cap.** DESIGN's `chain-number` tokens are `fontSize` 24, 26, 28 and 32; the key mock anchors the text's top at y 24; the Deck mock sonlm signed off put the cap top on y 24. Fusion's cap is 6 of 8, so the ink is 18 and 24 px tall at 24 and 32 (exact ×3 and ×4). At 26 and 28 it would be 19.5 and 21; the grids use 20 and 22, so every step is 2 px and can be seen. Cells: 12 × 18, 14 × 20, 14 × 22, 16 × 24. sonlm sees all four at the art sheet.
- **D4: what the meter does when links go.** A safe end empties it at once (EXPERIENCE "Chain bank: the meter empties"); a toss drops it at once ("the meter drops"); a hit or a death makes the segments fall and dim ("Chain break: chain lost"). The part can tell them apart from the signals alone: only a break reaches 0, a toss never goes under 1, and a safe end's `ended(…, false)` arrives in the same call, right after `changed(0)`.
- **D5: the cling cue is the Player's child, in `actors/`.** It follows the player in world space and must not smear, which a child does for free. A part under `ui/` would need the player's screen position every tick, and nothing under `ui/` keeps a `Player`. It draws no light and reads colours by role from `Game.palette` (`core/`), so no layer rule bends.
- **D6: the flight starts with the popup, and the carried row is the only number that waits.** EXPERIENCE says the popup plays "then" the embers fly, and mock (d) holds the held row at `+24` meanwhile. Built that way the HUD would show a wrong held count for 0.6 s, and a Snuff bank in a fall scrolls the bank point 130 px or more before the embers leave. So: the held row is true at once (Story 1.25, kept), the embers leave on the bank's tick from the bank's place on screen, and the carried row holds back only what is still in the air, for at most 30 ticks. The last ember lands before the popup is gone. **Tune after play (Task 13).** The seam is `Player.chain_banked` → `World.show_banked()` → `World.embers_banked`, so `Gutters` connects once and World does the world-to-view step with its own rect.
- **D7: the bank's sparks share the hit burst's gate, in both directions; its popup has none.** A Snuff can bank 8 ticks after a hit's burst, so sparks of their own would put two bursts inside 20 ticks (NFR8). The gate is one stamp, so it also works the other way: a kill or a counted hit inside 20 ticks after a bank's sparks is quiet, as a kill right after another kill already is (GDD Feel rules). On the one tick where both happen (a pogo swing that kills as the player lands) the kill is asked first, because the kill gets the sparks (sonlm, 2026-12-02). Whether a quiet kill just after a landing is acceptable is a verdict at Task 13. The popup is text that appears once and fades: not a flash, and a bank without it would say nothing. A toss and a hit break show no popup at all, so the case the ledger worried about (a popup on every tap) is gone.
- **D8: the popup's text is a string key.** `x12 +78` has a letter, so it is player-facing text (UX-DR14). It also keeps the table from going empty (probed, below).
- **D9: the bar and the cue show the grace that is left, and only while a chain is at stake.** One rounding rule for both: `ceili(length * fraction)`, so both show something until the tick the chain banks. At chain 0 neither shows: there is nothing to lose. A second cling on the same chain starts below full, because the rule gives 1.0 s per chain. EXPERIENCE's "appears full when a cling starts" is true only for the first cling after a refill; the docs are corrected.
- **D10: two gates.** The art sheet is pictures only, so it comes early and costs sonlm a few minutes. The laptop look needs the build, so it comes last.
- **D11: a room cut flies, and that is its cue** (1.25's D12 hand-off). The popup and the sparks are the room's (AR23) and go with it. The embers are the gutter's, so they fly through the cut from where the exit was on screen.
- **D12: an Ember Cache recovery flies from the cache, with no text.** `+N banked` was English in the play area; the flight and the count-up say the same thing.
- **D13: docs move with the code,** DESIGN before the code that reads it.

### Every chain event, and what shows

| Event | Signals | Number | Meter | Play area | Left gutter |
|---|---|---|---|---|---|
| Counted hit under the cap | `changed(n)`, `held_changed` | `n`, pops; new size at 3, 6, 10 | segment `n` lit | sparks on a kill, light swell, camera kick, when the gate allows (unchanged) | held up |
| Counted hit at the cap | `held_changed` | 20, no pop | full | as above | held up |
| Safe end: landing, Snuff, cling timeout, room exit | `banked`, `changed(0)`, `ended(n, false)`, `held_changed(0)` | 0, zero role, no pop | 20 outlines at once, no fall | `x{n} +{embers}` popup; sparks and bloom when the gate allows | held `+0` at once; embers fly; carried counts up |
| A hit breaks the chain | `banked`, `changed(0)`, `ended(n, true)`, `held_changed(0)` | 0 | outlines, and `n` segments fall and dim | nothing new (the hit flash and the pip crack are the hit's) | held `+0`, carried up, both at once |
| Death | `changed(0)`, `held_changed(0)` | 0 | outlines, and the segments fall and dim | nothing | rows by the tier, at once (1.25) |
| Flare Toss | `banked(share)`, `changed(m)`, `held_changed` | `m`, no pop, smaller size if a step is crossed | `m` lit at once, no fall | the flare | held down, carried up, both at once |
| Cling with a chain | none (polled) | unchanged | lit; the grace bar drains | the cue drains | unchanged |
| Ember Cache recovered | `carried_changed` | unchanged | unchanged | the cache goes out | embers fly from the cache; carried counts up |

### Fusion's digits (the source shapes)

Printed from `game/fonts/` at size 8 with Pillow, no antialiasing. Each is 4 × 6 in a 5 × 8 cell.

```
.XX.  ..X.  .XX.  .XX.  ..X.  XXXX  .XX.  XXXX  .XX.  .XX.
X..X  .XX.  X..X  X..X  .XX.  X...  X...  ...X  X..X  X..X
X.XX  ..X.  ...X  ..X.  X.X.  XXX.  XXX.  ..X.  .XX.  X..X
XX.X  ..X.  .XX.  ...X  X.X.  ...X  X..X  ..X.  X..X  .XXX
X..X  ..X.  X...  X..X  XXXX  ...X  X..X  .X..  X..X  ...X
.XX.  .XXX  XXXX  .XX.  ..X.  XXX.  .XX.  .X..  .XX.  .XX.
```

- 24 px: every cell ×3 (12 × 18). 32 px: every cell ×4 (16 × 24).
- 26 px (14 × 20): a first draft stretches columns to 3, 4, 4, 3 and rows to 3, 3, 4, 4, 3, 3. 28 px (14 × 22): columns 3, 4, 4, 3 and rows 4, 4, 3, 3, 4, 4. Then fix by hand what reads badly (the diagonals of 2, 4 and 7, the slash in 0). These two sets are the hand-pixelled ones; the stretch is only where to start.
- The `0` keeps Fusion's slash: it is what tells it from a ring.

### `HudArt` tokens to add

| Const | Value | DESIGN |
|---|---|---|
| `CHAIN_X` | 450 | Gutter HUD coordinates "Chain number: centred x 450" |
| `CHAIN_POP` | 1 | spacing `chain-pop` |
| `METER_X` | 444 | "Chain meter: x 444" |
| `METER_W`, `METER_H` | 12, 6 | spacing `meter-segment-width` / `-height` |
| `METER_PITCH` | 9 | spacing `meter-pitch` |
| `METER_BASE_Y` | 258 | spacing `meter-base-y` |
| `METER_SEGMENTS` | `ChainState.MAX_CHAIN` | Components, Chain meter "20" |
| `NOTCH_W`, `NOTCH_H` | 3, 6 | spacing `notch-width` / `-height` |
| `NOTCH_OFFSET` | 2 | spacing `notch-offset` (x 458 = 444 + 12 + 2) |
| `NOTCH_SEGMENT` | `ChainState.FLARE_MIN_LINKS` | Components, Flare notch "segment 2" |
| `GRACE_W`, `GRACE_GAP` | 2, 2 | spacing `grace-bar-width` / `-gap` (x 440 = 444 − 2 − 2) |
| `CHAIN_ZERO_ROLE` | `Palettes.Role.EMPTY` | Components, Chain number "the empty colour at 0", until Task 3 |

The cue's 2 × 8, its 2 px gap and the popup's 6 px lift are `ClingCue` and `Player` consts with the same `## DESIGN spacing …` comments (`cling-cue-width`, `cling-cue-height`, `cling-cue-gap`, `popup-lift`).

### What the rules already imply (so the dev doesn't "fix" them)

- **A cling does not start full unless the chain was refilled.** Refills: a landing, a pogo hit, a new life. The bar and the cue show the fraction as it is.
- **After the grace runs out the cling goes on with nothing shown:** the chain is 0.
- **At the cap a hit does not pop the number:** no `changed`. The held row still climbs.
- **A toss can cross a size step downward** (10 → 5 goes from 32 px to 26 px) with no pop.
- **`--chain=<n>` pays n hits on one tick:** n pops restart on the same tick, one pop is seen.
- **The pop, the fall and the flight run through a pause and a hitstop** (the UI layer always processes; ticks are real time). The grace bar does not move in a pause, because the Player's tick is stopped.
- **A bank inside 20 ticks of a hit's burst has a popup and no sparks.** And a kill or a counted hit inside 20 ticks after a bank's sparks is whole and quiet (no sparks, no swell, no camera kick): one gate, one stamp.
- **A kill on the tick the player lands keeps its sparks,** and that tick's bank has none.
- **The carried row can be behind for half a second after a bank.** Any event that lowers carried ends that at once.
- **A rest with a live chain** banks it first: the flight starts, then `deposit_from()` lowers carried and the snap rule ends it.

### Tests that change

| File | Why |
|---|---|
| `smoke_fast_fall.gd`, `smoke_moves.gd`, `smoke_burst.gd` | `_player._cling_left` → `_player.chain.cling_left` |
| `smoke_world.gd` (≈ line 352) | reads the `+1 banked` Label; now the bank popup's text through `POPUP_BANK` |
| `smoke_flare.gd` (≈ 977) | counts a toss's `+N banked` popups; now holds that a toss adds no Label |
| `smoke_embers.gd` (≈ 153–358) | the `-N lost` and `+N banked` popups; now the rows, `last_death_cost()` and the cache's flight |
| `smoke_lurker.gd` (≈ 258) | `POPUP_LOST` text |
| `smoke_burst.gd` (≈ 462) | counts chain popups as part of a burst; the burst is sparks, swell and kick now |
| `smoke_hud.gd` | `test_embers`, `test_room_cut`, `test_rest`, `test_tiers`: "carried rises in the frame of the bank" holds for a hit break, a toss and reduced motion; a safe end now counts up within 30 ticks. `_labels()` still finds exactly two Labels under `UI` |
| `test_fx.gd`, `test_theme.gd` | the popup's anchor, rise and 0.6 s; `chain_popup` cases go; the new rows and functions |
| `strings_check.gd` | `FORMATS` |
| `test_lint.gd` | its samples are text and stay; add nothing unless a rule changes |
| `screenshot.gd` | still expects two Labels in the HUD: the chain number is rects, not a Label |

### Risks and traps

- **`smoke_palettes._gutter_colours()` reads every `ColorRect` child of `Gutters` at x 0 or x 420 as a strip.** Add no `ColorRect`.
- **The header-only string table (probed on 4.7.2 at story creation, 2026-12-10):** with both rows removed and none added, the import prints `WARNING: Locale 'en' does not contain any translation`, drops `files` and `dest_files` from `strings.csv.import`, and leaves the old `strings.en.translation` on disk with both dead keys; `test_strings` then fails its "has a header and rows" check. AC11's new key avoids all of it. Remove and add in one edit.
- **`ended` comes after `changed(0)`,** in the same call. The meter starts the fall on `changed(0)` and a safe end cancels it before anything is drawn. Don't wait a tick to decide.
- **`banked` comes before `ended`, and a toss emits `banked` with no `ended`.** The Player's stored amount must be taken and zeroed at `ended`, and a toss's share must never reach the next bank's popup: the next break's own `banked` overwrites it, which a test holds (toss, then land: the popup shows the landing's amount).
- **`Game.dive.add_carried` runs at `banked`, before `ended`.** So `show_carried(new)` arrives first and `bank()` second, on the same tick: the row is written twice before it is drawn once. That is the design; don't reorder the signals.
- **World frees the old room at a cut after `break_chain()` ran:** the popup and the sparks are added to a room that is about to go. That is expected (D11).
- **A falling segment's alpha is `Color(Palettes.AMBER, a)`,** which `raw_colour` allows (built from a palette colour). Nothing writes `modulate` on a part.
- **`ClingCue` under `--headless`:** `_draw()` does not run, so tests read `shapes()` and `visible`.
- **The cue is under the room's darkness** (`CanvasModulate`): without `Fx.unshaded()` it is too dark to see, since a cling drops the light to 40 px.
- **The bank's sparks now write `last_burst_frame`.** Read `smoke_burst` for a case that lands with held embers between two hits: its expected bursts move if a bank's sparks fall inside its 20 ticks. `smoke_bot` holds two pogo hits at least `Spec.POGO_GAP_MIN` apart and says no hit on its line loses its burst; it does not measure a landing. Measure, in every spine room, the smallest gap from a bank's sparks to the next counted hit on the bot's line, record it, and report any under 20 ticks to sonlm. Never loosen a threshold.
- **`test_fx` reflects over `Fx`'s public statics:** each new function is a row's `fn` or in `NOT_EFFECTS`.
- **`Fx.popup()` is called by `smoke_palettes`, `test_theme` and `test_fx` directly:** they pass a position that is now the text's bottom centre.
- **`m1_shaft`'s station and anchors are live in `world.tscn`:** pick test spots away from (5, 5), (20, 23), (20, 71).
- **The web smoke samples the two outermost columns at mid-height:** nothing of this story draws on x 0 or x 479.
- **Probe on 4.7.2, don't assume; record each in the Debug Log:** (a) a signal emitted by the Player inside its `_physics_process`, relayed by World, reaches `Gutters` before the `UI` layer's tick of the same frame; (b) under a renderer, the cue beside a clinging player is drawn on whole pixels with no smear (one `xvfb` shot); (c) `CPUParticles2D.color` with alpha 0.5 draws half-bright sparks under `Fx.unshaded()`; (d) a `Label` centred by a rounded half-width sits on whole pixels at odd text widths.

### From Story 1.25 and its review

- **A stated behaviour with no assertion is a finding,** and so is a check that cannot fail. The 1.25 review turned up five of the second kind: assert a test's premise, and read both sides of a comparison from the game, not from two test constants.
- **A table indexed by a tunable needs a bound** (`SHAKE_X`). `FALL_TICKS`, `POP_TICKS` and the fly constants may be tuned at Task 13: nothing may index past a table or divide by a constant that tuning can make 0.
- **A value the look may tune is pinned in the test with its DESIGN citation,** and changes in DESIGN, code and test together.
- **sonlm's taste at the 1.25 looks:** HUD values stay constant (nothing disappears, even for a moment), idle motion is small, 8 px can't be read at Deck size, and a lone ring reads as a 0. The slash in the `0` and the link redraw answer the last one.
- **Engine claims are probed in a scratch copy of `game/`** before they are built on.
- **Where the suite stands:** `== ALL GREEN (42 tests)`, 3,629 `ok` at `04ec95e` (run at story creation, 2026-12-10). This story adds one test file.
- **Commits on `feat/m2-e1`:** nothing is committed before Task 3's approval of the digits. Then `feat: story 1.26 …`; `fix: story 1.26 code review, …` after the review. The export needs nvm's Node 24 on PATH (`$HOME/.nvm/versions/node/v24.22.3/bin`).

### Docs to change (AC15), in this order

1. **DESIGN.md:** Typography (the chain number row: type sizes, cap heights 18 / 20 / 22 / 24, the cells, the gap); Gutter HUD coordinates (the chain icon row per Task 3, the number's x rule, the grace bar's bottom and rounding); Shapes (the link); Components (Chain number, Chain meter with the fall, Cling grace bar, Cling cue, Bank popup: 6 px lift, 0.6 s, the key); In-world UI positions; the `[ASSUMPTION — default, review]` tags Task 3 settles; the front-matter comment on `chain-number`.
2. **EXPERIENCE.md:** Component Patterns (grace bar: "1.0 s per chain", not "per link"; "appears with the grace that is left"; chain 0); State Patterns (Chain bank, Chain break, Flare thrown: the meter drops at once); Game Feel (Bank: the flight starts with the popup, none under reduced motion; no popup over a hit); the note that mock (d) holds the held row and the build does not.
3. **`epics.md`:** UX-DR13, UX-DR31, UX-DR34, UX-DR36, UX-DR42, UX-DR45, UX-DR137, UX-DR139 as built. Story 1.26's own ACs were amended when this story was written (the digit route, the popup over a hit); change them again only for what Task 3 or Task 13 changes.
4. **`project-context.md`:** the 1.26 paragraph in Current State; the HUD part rule (a shape's own alpha; the grace bar shows a value counted on game time; `World.embers_banked` is the bank's seam); the accessibility rule (the bank burst is inside the burst's gate); the footer.
5. **`game-architecture.md`:** `ChainState`'s grace; UI as built; the tree's `ui/hud/` and `actors/`.
6. **`docs/`:** `architecture.md` (the pogo and death walk-throughs name the old popups), `component-inventory.md` (`Fx`, `Player`, `World`, `EmberCache`, the HUD parts, the tests), `source-tree-analysis.md`, `development-guide.md`, `project-overview.md` if it names popups.
7. **GDD (`gdd.md`), before `tests/spec.gd`:** the reserved-colour table's "chain popups" (the bank popup now); Feel rules (sparks: a bank's burst is inside the same 1/3 s gap, and a kill on the landing tick comes first); Accessibility, Flash safety (the bank burst is one of the bursts). Then `tests/spec.gd`: `POGO_GAP_MIN`'s comment names the chain popup and quotes the GDD, and the lint checks that citation.
8. **`deferred-work.md`:** as AC15.

### Project Structure Notes

- New: `game/scripts/ui/hud/hud_digits.gd`, `hud_chain_number.gd`, `hud_meter.gd`; `game/scripts/actors/cling_cue.gd`; `game/tests/smoke_hud_chain.gd` (each with its `.gd.uid`).
- Changed: `rules/chain_state.gd`, `actors/player.gd`, `scenes/actors/player.tscn` (one node), `core/fx.gd`, `world/world.gd`, `objects/ember_cache.gd`, `ui/gutters.gd`, `ui/hud/hud_art.gd`, `hud_embers.gd`, `hud_frame.gd` (only if an icon is picked), `text/strings.csv` + `.import` + `.translation`; the tests in "Tests that change"; `tests/deck_mock.gd`, `tests/screenshot.gd`.
- Not changed: `rules/health.gd`, `rules/dive_state.gd`, `core/game.gd`, `core/palettes.gd`, `ui/theme_builder.gd`, `world/camera_rig.gd`, `tools/sprites/` and `game/art/` (no sprite), `export_presets.cfg`, the slot format.
- Dependencies point one way: `ui/hud/` uses `core/` and `rules/` types; `actors/cling_cue.gd` uses `core/` (`Fx`, `Palettes` through `Game.palette`) and its parent; `world.gd` names nothing under `ui/`; `rules/chain_state.gd` names no node and no `Game`.

### Project Context Rules

- State lives in pure objects; `rules/` never mentions `Node`, `Input`, `Engine` or `Game`; `tests/test_chain_state.gd` is the chain's spec, read before `ChainState` is touched.
- A HUD part is a full-rect `Control` in `scripts/ui/hud/` whose `shapes()` returns every rect; positions come from named `HudArt` tokens; icons and digits are grids, no PNG, no `.tscn`; nothing in the HUD moves a node; time is physics ticks handed in by `Gutters`; a part redraws only when its picture changes.
- `Gutters` routes every signal: session-long ones once in `_ready()`, per-life ones in `bind_player()`, as methods; nothing under `ui/` keeps a `Player`; `Gutters` reaches World through `owner`.
- UI colours come only from `Palettes`, by role, re-read on `changed`; amber is `Palettes.AMBER`; no colour literal under `ui/` (lint `raw_colour`).
- Every new effect adds an `Fx.EFFECTS` row; flashing, shaking and easing ask `Fx`'s gate (lint `a11y_gate`); anything that plays at the player on a hit or a bank goes behind `Fx.burst_allowed()` and records `last_burst_frame`.
- Runtime spawns belong to the room (`_fx_parent()`), never to World; code-built FX free themselves; `CPUParticles2D`, shared materials only.
- An object reaches World only through the `world` group and `has_method()`.
- Player-facing text goes through the string table; a formatted key is listed in `FORMATS`; the `.translation` is committed with its CSV.
- Things that must read in the dark use `LIGHT_MODE_UNSHADED` (`Fx.unshaded()`).
- Gameplay nodes move only in `_physics_process`; a teleport calls `reset_physics_interpolation()`.
- Tests: `test_*` / `smoke_*` names, `ok` / `FAIL` lines, no `ERROR:` line; guarantees compare with the test's own cited copy, never the value under test; "tests green; needs a laptop look", never "looks right".
- Every deferred item gets an owner line from the agent that defers it. A human gate is never filled in by the agent.
- Godot 4.7.2, GDScript, GL Compatibility, no addon, no `.tres`; for an API in doubt use Context7 or a probe, not memory.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.26] (UX-DR13, UX-DR34–UX-DR37, UX-DR42, UX-DR45, UX-DR135–UX-DR137, UX-DR139); UX-DR19, UX-DR21, UX-DR24, UX-DR27, UX-DR29, UX-DR125–UX-DR127, UX-DR129, UX-DR140, UX-DR141; neighbours 1.25, 1.27, 1.29, 1.30
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/DESIGN.md#Typography, #Layout & Spacing (Gutter HUD coordinates, In-world UI positions), #Shapes, #Components]; front-matter `typography.chain-number*`, `spacing`, `components.chain-number` to `cling-cue`
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/EXPERIENCE.md#HUD & Diegetic UI, #Component Patterns, #State Patterns, #Game Feel & Juice, #Key Flows (J2, J3)]; `mockups/key-hud.html` frames (c) cling and (d) bank, and its "Not rendered" list
- [Source: _bmad-output/planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/gdd.md] the chain-end table ("Wall cling: paused, 1.0 s per chain"), Flare Toss, Economy (three risk stages), Accessibility (flash safety)
- [Source: _bmad-output/game-architecture.md#UI, #Communication, #Gameplay Rules and Tuning]
- [Source: _bmad-output/implementation-artifacts/1-25-gutter-hud-v2-frame-hp-and-embers.md] D4 and Q1 (the digit route), D5 (parts), D12 (the cut), Review Findings
- [Source: _bmad-output/implementation-artifacts/deferred-work.md] "Bank popup size: 8 px at every count"; "Deck-size check: the dim chain 0 is hard to see"; "The chain link icon reads as the digit 0"; "The bank and loss popups are outside the burst's gate"; "No bank popup at a room cut"
- [Source: game/tests/deck_mock.gd] the signed-off number placement; [Source: game/tests/smoke_hud.gd] the test shape to copy

## Questions for sonlm (answered 2026-12-10)

Each has the default the story is written with. sonlm picked the default in all three.

- **Q1: how the chain digits are stored.** Default (D1): grids in code, in `HudDigits`, drawn as rects in the zone's colours; the epic's AC is amended. Alternative: sprite grids in `tools/sprites/` through `build_sprites.py`, as the epic says, read by the HUD as imported bitmaps so they can still be tinted and tested (needs an engine probe first).
  **sonlm 2026-12-10: grids in code** (D1 stands).
- **Q3: when the banked embers fly.** Default (D6): they leave on the bank's tick, with the popup; the held row is `+0` at once and the carried row is right within half a second. Alternative, as EXPERIENCE and mock (d) have it: the popup plays for 0.6 s with the held row still showing `+N`, then the embers fly; the carried row is right about a second after the bank, and a bank in a fall has scrolled away before the embers leave.
  **sonlm 2026-12-10: fly at once** (D6 stands; when the flight starts is still a verdict at Task 13).
- **Q2: the `x5 +5` popup over each hit.** Default: removed. UX-DR27 lets only the bank popup cover the play area, and the gutter number now pops on every link. Alternative: keep it as it is, behind the burst's gate. It changes how a hit feels, so it is also a verdict at the laptop look.
  **sonlm 2026-12-10: remove it.**

## Dev Agent Record

### Agent Model Used

Claude Fable 5.2 (`claude-fable-5-2`), gds-dev-story, started 2026-12-10.

### Debug Log References

**2026-12-10, session 1: Tasks 1 and 2, then the halt at Task 3.**

- **Start.** `baseline_commit` was already `04ec95e`; sprint status `ready-for-dev` → `in-progress`. Nothing is committed (the story: no commit before the digits are approved).
- **Task 1, red first.** Seven new cases in `test_chain_state` (`test_grace_*`: a new chain holds none; refill; the drain to its tick, at 0.25 s steps and at 1 / 60 s against the plain subtraction the Player did; the fraction's ends; a refill mid-drain; a grace of 0 s; no signal, and no other method moves it). Run before the code: 7 `SCRIPT ERROR` lines ("Nonexistent function 'refill_cling'"). After it: `ALL PASS (157 checks)`, 132 before. No old case was edited; `run()`'s list got seven names.
- **Task 1, the code.** `ChainState`: `cling_left`, `cling_grace`, `refill_cling()`, `drain_cling()` (not clamped: the old subtraction), `cling_fraction()` (0.0 while `cling_grace` is 0 or less, so no division by zero). `player.gd`: `_cling_left` is gone; the three refills and the drain sit where they were, in the same order; `cling_side()` added. `grep -rn "_cling_left" game/` finds only the comment in the new test: the story's five test lines were all of it, and nothing under `scripts/dev/` read the field.
- **Task 1, the suite.** `./run_tests.sh` → `== ALL GREEN (42 tests)`, 3,629 `ok` (the same count: `test_chain_state` prints no `ok` lines).
- **Task 2, the source shapes.** Fusion's digits printed again from `game/fonts/fusion-pixel-8px-proportional-latin.otf` at size 8 with Pillow, no antialiasing: ten 4 × 6 glyphs, equal to the block in Dev Notes, character for character.
- **Task 2, how the four sets were drawn.** A scratch script outside the repo expanded each Fusion digit by a list of four column widths and six row heights, and wrote `hud_digits.gd` with every grid as literal full-size rows (985 lines; hand edits go straight into the rows from here).
  - 24 and 32: every column and row ×3 and ×4.
  - 26 (14 × 20) and 28 (14 × 22): the story's stretch (columns 3, 4, 4, 3; rows 3, 3, 4, 4, 3, 3 and 4, 4, 3, 3, 4, 4) gave mixed stroke weights (side strokes 3 px beside 4 px stems in the 1 and the 4; 4 px bars beside 3 px bars). The hand pass gives each digit its own bands so that **the sides, stems and bars of a size have one weight: 3 px at 26, 4 px at 28**, and the leftover pixels go to the counters. The small joining blocks sit in an inner column and are its width, 4 px at 26 and 3 px at 28: the `0`'s slash, the `3`'s middle, the `4`'s step and, at 28, the `1`'s flag. The blocks stay Fusion's (staircase diagonals, as at ×3 and ×4).
  - 26, columns / rows: `0` 3 4 4 3 / 3 3 4 4 3 3 · `1` 4 3 3 4 / as `0` · `2` and `9` 3 4 4 3 / 3 4 3 3 4 3 · `3`, `5`, `6`, `8` 3 4 4 3 / 3 4 3 4 3 3 · `4` 3 4 3 4 / as `0` · `7` 5 3 3 3 / as `0`.
  - 28, columns / rows: `0` 4 3 3 4 / 4 4 3 3 4 4 · `1` 3 3 4 4 / as `0` · `2`, `3`, `9` 4 3 3 4 / 4 3 4 4 3 4 · `4` 4 3 4 3 / as `0` · `5`, `6`, `8` 4 3 3 4 / 4 3 4 3 4 4 · `7` 2 4 4 4 / as `0`.
  - So the 28 set's side strokes are 4 px (columns 4, 3, 3, 4), where the story's first-draft stretch had 3 px. The `0` keeps Fusion's slash at every size (two blocks: 3 × 3, 4 × 4, 3 × 3, 4 × 4).
- **Task 2, `HudDigits`.** `SIZES`, `STEP_LINKS`, `GAP`, `GRIDS`, `size_for()` (its index is bounded by `SIZES`' length), `cell()`, `width()`, `number()` (rects from `HudArt.runs()`, one screen pixel per cell).
- **Task 2, the test's first case.** `tests/smoke_hud_chain.gd` with `test_art` only (the other cases are Task 11): its own copy of Fusion's shapes, the four cells and gaps, `size_for()` at 0, 2, 3, 5, 6, 9, 10, 20 and the steps up to 40 links, the widths (`20` at 32 is 36), `number()` pixel for pixel, the 24 and 32 sets equal to Fusion ×3 and ×4, ink at the centre of every `0`. 53 `ok`.
- **Task 2, the link candidates,** in `tests/deck_mock.gd` only (`HudArt.LINK` and `HudFrame` are untouched until the pick):
  - A, two joined links: `.XXX...` `X...X..` `X..XXX.` `X.X.X.X` `.XXX..X` `..X...X` `...XXX.` (two 5 × 5 rings, the second two cells right and down).
  - B, a link on its side: `.......` `.XXXXX.` `X.....X` `X.....X` `X.....X` `.XXXXX.` `.......` (the old ring turned a quarter).
- **Task 2, the sheet.** `DeckMock.digits_page()` and `zero_page()`, two 480 × 270 pages that `screenshot.gd` stacks into one 480 × 540 picture and saves as `digits_sheet_x2.png` (960 × 1080) and `digits_sheet_x3.png` (1440 × 1620), nearest. One 480 × 270 page could not hold nine gutter strips.
  - Page 1, on the violet zone (the shipped shaft's): the forty digits by size; 10 to 20 at 32 px with the gap; the lantern beside A and B at 1:1; the right gutter three times at 12 links (number, meter, notch) under A, under B and under no icon.
  - Page 2: for each zone, 40 px of its play surface and the right gutter twice at chain 0 (the `0` at 24 px over 20 empty segments), the `0` in the EMPTY role and in the LABEL role.
  - Captions are test literals in the LABEL role.
- **Task 2, the Deck mock.** `DeckMock.build()` draws the chain number from `HudDigits` (AC14): the `20` in the right gutter, and the play-area counts 0 to 20 each at `HudDigits.size_for()` (3 to 9 were drawn at 24 px before). A number is one `Control` holding its rects, so `test_palettes`' element counts (left 27, right 58, play 25) are unchanged and a redrawn digit will not move them. The mock still shows the old ring icon over the number: it is Story 1.18's picture until the pick.
- **Task 2, runs.** `xvfb-run … tests/screenshot.gd /home/sonlm/project/2d/builds/shots-1.26` → `PASS`. The folder holds `digits_sheet_x2.png`, `digits_sheet_x3.png` and `deck_<zone>_x2.png`; the `hud_*` and `shaft_*` shots of the same run were removed, because they show the right gutter still empty (Task 12 makes them). `./run_tests.sh` → `== ALL GREEN (43 tests)`, 3,682 `ok` (3,629 + the new file's 53).
- **Task 3 (art sheet, sonlm): handed over 2026-12-10** with the shots folder, the two jump-server copy lines and three lettered lists: 1 the digits (a approve all four sizes, b approve some and redo others, c name the digits to change); 2 the link icon (a A, two joined links; b B, a link on its side; c none); 3 the chain number at 0 (a the EMPTY role, b the LABEL role).
- **Task 3, sonlm's answer, 2026-12-10, as typed:** "1a 2a 3What is th the pint"
  - Pick 1, **a**: all four digit sizes are approved as drawn.
  - Pick 2, **a**: icon A, two joined links.
  - Pick 3: **no pick.** sonlm asked what the pick is for. The agent explained it the same day (the brightness of the `0` at chain 0; the ledger note from the 1.18 Deck check; where the two are on the sheet: first the EMPTY `0`, then the LABEL `0`, captioned) and did not choose. `CHAIN_ZERO_ROLE` stays `Palettes.Role.EMPTY`, the story's default "until sonlm's pick"; DESIGN's `color-zero` and its tag are untouched; the ledger item stays open. It is asked again, as its own lettered question on the ×2 sheet, no later than the Task 13 hand-over.

**2026-12-10, session 2: the two picks applied, then Tasks 4 onward.**

- **Picks 1 and 2 applied, DESIGN first.** DESIGN.md: the front-matter comment and `fontFamily` of `chain-number`, the Typography row (type sizes, caps 18 / 20 / 22 / 24, the cells, the gaps, the two Fusion sets and the two hand-pixelled ones with their stroke weights as approved, `20` at 32 px is 36 px wide), `gutter-icon` `set` and `art`, the Chain icon row of Gutter HUD coordinates, the Shapes grid and its paragraph, the Gutter icon row of Components. The tags on the steps, the pop and the chain at 0 stay. Code: `HudArt.LINK` is grid A (`HudFrame` draws it in Task 8); `hud_digits.gd`'s header no longer says "drafts"; `DeckMock.LINK` is grid A, so the Deck mock shows the picked icon, and `test_palettes`' `MOCK_COUNTS` right gutter goes 58 → 60 (the ring was 12 pixel runs, the two links are 14).
- **Order of work.** Tasks 4 to 7 change one call chain (`Fx` loses `chain_popup()`, the Player loses its popups, World and the cache lose their callers, the two string keys go), so no one of them compiles alone: they were written together and the suite run once at their end. Each has its own checks: `test_fx` (Task 4, written first and run red: "Static function bank_popup() not found in base Fx"), `smoke_hud_chain`'s bank cases (Tasks 5 and 6, written with Task 11), `test_strings` (Task 7).
- **Task 4, `Fx`.** `popup()`: `at` is the text's bottom centre, the Label on whole pixels (`roundf(at.x - width / 2)`, `roundf(at.y) - CAP_TOP - 6`), `POPUP_TIME` 0.6 s with `POPUP_HOLD` 0.3 s, the rise over the whole life. `bank_popup()`, `bank_burst()` (`BANK_SPARKS` 12, `BANK_BURST_TIME` 0.3, `BANK_BLOOM_SCALE` 0.25, `BANK_BLOOM_ALPHA` 0.5; `pop()` and it share a private `_sparks()`). `chain_popup()` is deleted. `EFFECTS`: `popup` and `pogo_sparks` reworded, `chain_popup` out, seven new rows. `test_fx`: the popup's place at even and odd text widths and at fractional positions, its 0.6 s timeline (whole, then only fading, freed), the bank popup's text and style, the burst's counts and the bloom's fade, the reduced variants, the seven rows.
- **Task 5, `player.gd`.** `_on_banked()` stores; `_on_chain_ended()` takes the amount, and for a safe end with embers shows `Fx.bank_popup()` at `BANK_POPUP_AT` (0, -18), sets `_bank_burst` and emits `chain_banked`; `_play_bank_burst()` is the tick's last call. `popup_banked()`, `popup_lost()`, the two colour literals and the `Fx.chain_popup()` call are gone.
- **Task 6, `world.gd` and `ember_cache.gd`.** `view_position()`, `show_banked()`, `embers_banked`, `_on_chain_banked()`; `_on_player_died()` shows no popup. The cache calls `show_banked()` through the `world` group.
- **Task 7, strings.** `POPUP_BANK,x%d +%d` replaces both rows in one edit; `FORMATS` is `{"POPUP_BANK": ["%d", "%d"]}`; the import regenerated `strings.en.translation` and left `strings.csv.import` as it was.
- **Task 8.** `HudArt`'s chain tokens (the table in Dev Notes) and `CHAIN_ZERO_ROLE`; `HudChainNumber`; `HudMeter` (`FALL_DIVISOR` names the 12; the alpha divides by `maxi(FALL_TICKS, 1)`); `HudFrame` draws `HudArt.LINK` at (447, 10) in the LABEL role.
- **Task 9.** `ClingCue` and its node in `player.tscn` after `Sprite`. Its parent is held as `var _player: Player = get_parent()`: the lint `light_query` fires on `as Player` under `actors/`, a rule about predators.
- **Task 10.** `HudEmbers.bank()`, `clear_flights()`, `in_flight()` and `flying()` (the embers in the air, which `shapes()` ends with: a test reads the row icons apart from them, because an ember can cross the held row's band); `show_carried()`'s snap rule; `Gutters` as AC10.
- **Task 11, `smoke_hud_chain`** (200 `ok`): `test_art`, `test_number`, `test_pop`, `test_meter`, `test_fall`, `test_grace`, `test_cue_sides`, `test_bank`, `test_bank_gate`, `test_landing_kill`, `test_flight`, `test_snap`, `test_no_bank`, `test_binding`, `test_zones`, `test_redraws`. The role of the `0` is one const, `ZERO_ROLE`.
- **Task 11, existing tests changed.** `test_fx` and `test_theme` (the popup; `chain_popup` cases out). `smoke_burst`: every hit is held to no popup; its bursts did not move (no case there lands with held embers between two hits). `smoke_world`: the bank's Label reads `x1 +1`; Gutters' part list. `smoke_flare`: a toss adds no Label. `smoke_embers`: a death and a recovery add no Label; the cost is `last_death_cost()`'s; `World.embers_banked` fires with the cache's amount and view position. `smoke_lurker`: a death adds no Label. `smoke_hud`: the part list, the chain icon in the frame, the ember rows read through `_row_shapes()`, and in `test_embers` and `test_room_cut` a safe end counts up within 30 ticks while a hit break, a toss and reduced motion move the row in the same frame. `strings_check` (`FORMATS`), `test_palettes` (the mock's count), `test_lint` (a comment), `spec.gd` (`POGO_GAP_MIN`'s comment, after the GDD). A room's Labels are counted by instance in these tests: a new room's warm-up holds a Label for its first frames.
- **Task 11, the eight red-checks,** each in a scratch copy of `game/`, run with `smoke_hud_chain`; every one failed:
  1. the pop lasts 5 ticks (`POP_TICKS := 5`): 6 checks, the pop's tops in all five modes and "a drop during a pop does not end it".
  2. `size_for(3)` returns 24 (`STEP_LINKS` `[4, 6, 10]`): 9 checks, `size_for(3)`, the steps, the number at 3, the cap heights, and the size on the pop's first tick in five modes.
  3. a safe end leaves the fall running (`clear_fall()` not called): 3 checks, the landing, the Snuff and the toss after them.
  4. the grace bar uses `floori`: 3 checks, the rule on 59 ticks, the first and last tick's heights, the second cling's height.
  5. the cue sits on the wall's side: 11 checks, every cue reading in `test_grace` and both sides of `test_cue_sides`.
  6. `bank()` drops the remainder: 3 checks, the flight of 21 and the two cases that start with 21 in the air (`smoke_hud` stays green: its banks have no need of the remainder).
  7. a death leaves a flight in the air (the snap skipped): 2 checks, the death and the rest.
  8. the bank burst ignores the gate: 2 checks, the bank 9 ticks after a hit's burst and the kill on the landing tick.
- **Task 11, the probes on 4.7.2.**
  - (a) A signal the Player emits inside its `_physics_process`, relayed by World, reaches `Gutters` before the `UI` layer's tick of the same frame: `test_bank` records the ember part on every tick after Gutters' own and finds the 10 embers in the air, the first one drawn, on the bank's own frame.
  - (b) Under a renderer (`xvfb`, scratch script) the cue beside a clinging player is drawn on whole pixels with no smear: on four shots with the player's y at fractions 0.0, 0.4, 0.3 and 0.2 the HP-coloured pixels were exactly a 2 px column of the rule's height (6, 5, 5, 4 px) at view x 382 to 383, 12 px left of the player's x 394, and the surface-coloured ones exactly the outline's 36 less the fill.
  - (c) `CPUParticles2D.color` at alpha 0.5 under `Fx.unshaded()` draws half-bright sparks: six pixels of `#836b45` over the dark room, where the full burst's sparks are `#ffe384` and brighter.
  - (d) A Label centred by a rounded half-width sits on whole pixels at odd text widths: `test_fx` `_test_popup_place` (an odd and an even width, whole and fractional `at`).
  - Found on the way: `Input.action_press()` is "just pressed" on the physics tick after the one it is made in (`Input.is_action_just_pressed()` is false right after it, in the same physics frame). `test_landing_kill` presses one tick before the landing.
- **Task 11, the bot's line** (Risks: a bank's sparks now write `last_burst_frame`). An instrumented scratch copy of `smoke_bot`, twice, the same result: `m1_shaft`, the only spine room: 38 counted hits, 38 `hit_burst`s, 2 banks, both with sparks, and 96 ticks from a bank's sparks to the next counted hit. No hit on the bot's line is quiet, and nothing is under 20 ticks.
- **One failure that did not repeat.** In one run of `./run_tests.sh` (the first with the finished `smoke_hud_chain`) `smoke_bot` failed: `FAIL m1_shaft: the bot reaches the down exit (ended: dead, row 89)`. The next run was green, and so were 14 runs of `smoke_bot` alone. The failing run read `closest 0.717 s over 33 hits` where a passing one reads `closest 0.800 s over 38 hits`: the bot had left its usual line before it died. Not reproduced, cause unknown; ledgered with its log lines and an owner (Story 1.30). `smoke_hud_chain` takes 27 s, well under the runner's 120 s watchdog.
- **Task 12, shots.** `screenshot.gd` gained `_shoot_chain()`: `hud_chain_<zone>_x2.png` and `_x3.png`, the right 120 px of the view at 0, 4, 7 and 12 links, four strips side by side (480 x 270, so the x2 file is 960 x 540 and is at Deck size when viewed 11.3 cm wide). The six `hud_<zone>` shots hold 72 hits and so show 20 links. `xvfb-run ... screenshot.gd /home/sonlm/project/2d/builds/shots-1.26` -> `PASS`, 19 files. `hud_chain_violet_x3.png` and `hud_violet_x2.png` were opened to see that they show what their names say; no judgement of the look is recorded.
- **Task 12, docs,** in the story's order: DESIGN (the chain number's x rule, the grace bar's bottom and rounding, Components: Chain number, Chain meter with the fall, Cling grace bar, Cling cue, Bank popup, Ember counter's flight; In-world UI positions; front matter), EXPERIENCE (Component Patterns, State Patterns, Game Feel, the note on mock (d)), `epics.md` (UX-DR13, 31, 34, 36, 42, 45, 137, 139), `project-context.md`, `game-architecture.md`, `docs/` (architecture, component-inventory, source-tree-analysis, development-guide, project-overview), the GDD (the reserved-colour row, Feel rules, Flash safety) and then `tests/spec.gd`. The tags on the steps, the pop, the fall, the flight, the grace bar, the cue and the popup's lift stay: they are Task 13's verdicts.
- **Task 12, ledger.** Closed: "Bank popup size: 8 px at every count", "The chain link icon reads as the digit 0". Not closed: "Deck-size check: the dim chain 0 is hard to see" (no pick yet). Answered: "No bank popup at a room cut" (D11). Updated: "The bank and loss popups are outside the burst's gate" (Story 1.27's), "The bot's HP margin on m1_shaft". New, with its owner: "`smoke_bot` failed once and did not repeat" (Story 1.30). `test_deferred_owners`: 114 items, 0 unowned.
- **Task 12, the suite.** `./run_tests.sh` -> `== ALL GREEN (43 tests)`, 3,889 `ok` (3,682 at the first commit).
- **Task 12, the build.** `tools/export.sh` on the clean tree at `4c8a3c4` (nvm's Node 24 on PATH) -> `== BUILD OK builds/20261210-4c8a3c4, web download 11.1 MB (gzip; raw 40.9 MB), licences in 4 folders, PCK files windows 138 / linux 138 / web 138 / web_debug 147, 102 s`; the web smoke: 7 passed. This is the build for the laptop look.
- **After the build:** `test_lint` gained one quiet `light_query` sample for the cue's parent reference (`@onready var _player: Player = get_parent()`), so the boundary is stated and not an accident of spelling. For the code review to judge.
- **What pick 3 will touch, when sonlm makes it** (grepped, so nothing is missed): `HudArt.CHAIN_ZERO_ROLE`; `smoke_hud_chain`'s `ZERO_ROLE`; `tests/deck_mock.gd` (the play-area `0` and the sheet's captions); DESIGN (`components.chain-number.color-zero`, the Colors table's Empty row and the contrast note under it, Components > Chain number); EXPERIENCE (Component Patterns > Chain number, State Patterns > Chain 0); `epics.md` (UX-DR7's Empty line, the large-text contrast line, UX-DR34, UX-DR139, Story 1.26's AC); `project-context.md` and `docs/component-inventory.md` (the lines that say the pick is open); the ledger item.
- **Task 13 (laptop look, sonlm): handed over 2026-12-10** with build `20261210-4c8a3c4` and `builds/shots-1.26/`. No verdict is recorded here until sonlm gives one.
- **Session 3, 2026-12-10: sonlm's answer to the hand-over** (build `20261210-4c8a3c4`), word for word:
  > 1.Seems ok, it is very basic UI though
  > 2. What is a hit and popup
  > 3. yes
  > 4. How do i toss flare again. Also when is the menu screen
  > 5. What
  > 6. yes
  > 7. what
  > 9b
  - **Read as one pick and no verdict.** The hand-over carried two lists numbered from 1 ("What to do in the build", 1 to 7, and "Your verdicts", 1 to 8, with the open pick as 9), so a bare number does not say which list it answers. "4. How do i toss flare again" is the to-do list's step 4 (verdict 4 was the bank); "2. What is a hit and popup" is verdict 2; "3. yes" and "6. yes" may be "keep" or "yes, I did that step"; "1. Seems ok" may be either; 5 and 7 are questions; 8 has no answer. The agent's reading stops there: none of the eight verdicts is recorded as keep or change. The fault is the hand-over's (two numbered lists, and the words "hit", "popup" and "cling with no chain" unexplained). The eight are asked again in one list lettered A to H, each with the keys to press, what shows, and what the build before did.
  - **Pick 3 = b: the `0` at chain 0 takes the LABEL role** ("9b": item 9 of the hand-over was this pick, a = EMPTY, b = LABEL). Applied, DESIGN first: DESIGN (`components.chain-number.color-zero` is the label colour; the Roles table: "chain number at 0" moved from the Empty row to the Label row; the note under the contrast tables: the `0` meets the text floor in every zone, 5.93 / 5.14, 4.96 / 4.53, 4.71 / 4.55; Components > Chain number), EXPERIENCE (Component Patterns > Chain number, State Patterns > Chain 0), `epics.md` (UX-DR7's Empty line and its large-text line, UX-DR34, UX-DR139, Story 1.26's AC), `HudArt.CHAIN_ZERO_ROLE := Palettes.Role.LABEL`, `smoke_hud_chain`'s `ZERO_ROLE := "label"`, `tests/deck_mock.gd` (the play-area `0`; the sheet's second page stays as the record of the pick, both roles captioned), `project-context.md`, `docs/component-inventory.md`, the ledger item (closed).
  - **Red-check:** with `CHAIN_ZERO_ROLE` put back to EMPTY in a scratch copy, `smoke_hud_chain` fails 5 checks (the number at count 0, the `0` after a chain ends, a new life's `0`, the two zone checks).
  - **Suite:** `./run_tests.sh` -> `== ALL GREEN (43 tests)`, 3,890 `ok`.
  - **Shots:** `builds/shots-1.26/` made again (19 files). Read back from `hud_chain_<zone>_x2.png`, the strip at 0 links: the `0` is `#6e7b8f` (violet), `#b08a5a` (dusk), `#8f7e70` (umber), each zone's LABEL colour.
  - **"it is very basic UI though"** is kept word for word in the ledger, owner Story 1.30 (the CP2 gate reviews the HUD defaults in the kit build). A remark, not a change request: nothing is built from it.
  - **sonlm's two questions, answered from the code:** a Flare Toss is a tap of Light (`V`) with 2 or more links (`Player._handle_flare()`, `ChainState.FLARE_MIN_LINKS`); held past the tap window it is a Snuff. The menu screens are Stories 1.31 to 1.38 (UI kit, station menu, title screen, pause tab, options, slot picker), all in the backlog behind 1.27 to 1.30.
  - **The build with the pick in it:** `tools/export.sh` on the clean tree at `799ef85` -> `== BUILD OK builds/20261210-799ef85, web download 11.1 MB (gzip; raw 40.9 MB), licences in 4 folders, PCK files windows 138 / linux 138 / web 138 / web_debug 147, 100 s`; the web smoke: 7 passed. The eight verdicts are asked on this build.
  - **Task 3 is closed** (all three picks made). **Task 13 stays open:** its first subtask (the hand-over) is done; the eight verdicts are asked again and none is recorded.
- **Session 4, 2026-12-10: sonlm's verdicts**, asked on build `20261210-799ef85` (sonlm did not name the build played) in one list lettered A to H, each k = keep or c = change. Word for word:
  > A. k
  > B. k
  > C. k
  > zD. k
  > E. k
  > F. k
  > G. k
  > H. yes
  - **As asked, against the story's list:** A the pop and the steps: keep. B a hit with no popup over it: keep. C the fall: keep. D the bank (popup, sparks, flight, the flight starting with the popup): keep. E a kill just after a landing, which has no sparks: keep. F the cue and the bar: keep. G a cling at chain 0, which shows neither: keep. H the number at Deck size in `hud_chain_<zone>_x2.png`: keep.
  - **The agent's reading, stated as its own:** "zD. k" is D with a stray key. "H. yes" answers the question H ended on ("Can you read the number?"), so it is a keep.
  - **Nothing to apply:** no DESIGN, code or test change. The default tags on the steps, the pop, the cue and the bar stay: marking them is Story 1.30's review of the HUD defaults.
  - **No verdict of their own in the story's list:** the meter's drop at a Flare Toss and the Ember Cache pickup were steps to do, not verdicts, and sonlm said nothing about either.
  - **Still open, the two settings runs** (`reduce_flashing:true`: 6 dim sparks, no bloom; `reduced_motion:true`: the popup does not rise, no ember flies): the first hand-over gave their URLs; the A to H list left them out, and sonlm has not said they were looked at. That subtask is not ticked. Asked as one lettered question (looked and keep / not looked, check at the kit playtest / change). Task 13 and the status wait on that answer.
- **Session 5, 2026-12-10: the two settings runs, sonlm's answer** to question I (a = looked at both, keep; b = not looked, check at the kit playtest; c = change), asked on build `20261210-799ef85`. Word for word:
  > Ia
  - Looked at both, keep: `reduce_flashing:true` (6 dim sparks, no bloom) and `reduced_motion:true` (the popup does not rise, no ember flies). Nothing to apply.
  - **Task 13 is closed.** All of its verdicts are sonlm's own words (sessions 4 and 5); the agent filled in none.
  - **Completion (step 9):** every task and subtask is ticked; `./run_tests.sh` -> `== ALL GREEN (43 tests)`, 3,890 `ok`, run after the last code change (`799ef85`; only this file, the ledger and sprint-status changed since), and `smoke_bot` passed in it (`closest 0.800 s over 38 hits`); the File List holds all 53 files of `git diff --name-only 04ec95e..HEAD` (the five `.uid` files as "+ `.uid`"); build `20261210-799ef85` `BUILD OK`. Status -> `review`.

### Completion Notes List

- Tasks 1 to 12 are done. Task 3 (sonlm, 2026-12-10): the digits are approved, the link icon is A, and the chain at 0 is in the LABEL role (the third pick came with the answer to the laptop look's hand-over: "9b"). Task 13, the laptop look, is done (sonlm, 2026-12-10).
- The right gutter is the chain: the icon, the number (pop, steps), the meter (notch, fall, grace bar). Beside the player the cue drains with the grace. A safe end shows `x{links} +{embers}`, sparks and a bloom inside the burst's gate, and embers that fly into the carried row. The three M1 popups are gone.
- Tests green; the laptop look is done (sonlm, 2026-12-10: every verdict keep, the `0` at chain 0 in LABEL). The verdicts are sonlm's words in the Debug Log; the agent claims nothing about how it looks or feels.
- Task 13's eight verdicts (sonlm, 2026-12-10, asked on build `20261210-799ef85`): all keep; nothing to apply. The reduce-flashing and reduced-motion runs: looked at, keep (sonlm, "Ia"). Nothing is open for sonlm in this story.
- To report: `smoke_bot` failed once in one full run and passed in every run after it (Debug Log, ledger).
- Build for the laptop look: `20261210-799ef85` (`BUILD OK`, web smoke 7 passed; the `0` in the LABEL role). The first hand-over was `20261210-4c8a3c4`.
- For the code review: the cue holds its parent as a typed member, which the lint `light_query` does not fire on (a quiet sample in `test_lint` states it).
- The cling grace is chain state now (`ChainState.cling_left` / `cling_grace`, `refill_cling()`, `drain_cling()`, `cling_fraction()`), counted by the Player through the chain with the same arithmetic as before; `Player.cling_side()` is new. `Gutters` hands the meter the fraction every tick, and `ClingCue` reads the side and the fraction.
- `HudDigits` holds the forty digit grids sonlm approved. `HudArt.LINK` is the two joined links sonlm picked.
- Code review, 2026-12-10 (Review Findings): 3 decisions by sonlm and 20 patches. What changed in play, all three in rare cases: a bank on the tick the player dies shows nothing; a kill right after a room exit keeps its sparks (the exit's unseen burst no longer stamps the gate); a hit's falling segments go on through a safe end that comes inside their 18 ticks. Tests green; none of the three was looked at on the laptop, and the agent claims nothing about how they look.

### File List

New:
- `game/scripts/ui/hud/hud_digits.gd` (+ `.uid`)
- `game/scripts/ui/hud/hud_chain_number.gd` (+ `.uid`)
- `game/scripts/ui/hud/hud_meter.gd` (+ `.uid`)
- `game/scripts/actors/cling_cue.gd` (+ `.uid`)
- `game/tests/smoke_hud_chain.gd` (+ `.uid`)

Changed:
- `game/scripts/rules/chain_state.gd`
- `game/scripts/actors/player.gd`
- `game/tests/test_chain_state.gd`
- `game/tests/smoke_fast_fall.gd`, `game/tests/smoke_moves.gd`, `game/tests/smoke_burst.gd`
- `game/tests/deck_mock.gd`, `game/tests/screenshot.gd`, `game/tests/test_palettes.gd`
- `game/scripts/ui/hud/hud_art.gd`, `hud_frame.gd`, `hud_embers.gd`; `game/scripts/ui/gutters.gd`
- `game/scripts/core/fx.gd`, `game/scripts/world/world.gd`, `game/scripts/objects/ember_cache.gd`
- `game/scenes/actors/player.tscn`
- `game/text/strings.csv`, `game/text/strings.en.translation`
- `game/tests/test_fx.gd`, `test_theme.gd`, `test_lint.gd`, `strings_check.gd`, `spec.gd`, `smoke_burst.gd`, `smoke_embers.gd`, `smoke_flare.gd`, `smoke_hud.gd`, `smoke_lurker.gd`, `smoke_world.gd`
- `_bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/DESIGN.md`, `EXPERIENCE.md`
- `_bmad-output/planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/gdd.md`
- `_bmad-output/project-context.md`, `_bmad-output/game-architecture.md`, `_bmad-output/implementation-artifacts/deferred-work.md`
- `docs/architecture.md`, `component-inventory.md`, `source-tree-analysis.md`, `development-guide.md`, `project-overview.md`
- `_bmad-output/implementation-artifacts/sprint-status.yaml`
- `_bmad-output/planning-artifacts/epics.md` (amended when the story was written; the UX-DR lines as built in session 2)

Not in git (ignored `builds/`): `builds/shots-1.26/`, 19 files: `digits_sheet_x2.png` / `_x3.png`, `deck_<zone>_x2.png`, `hud_<zone>_x2.png` / `_x3.png`, `hud_chain_<zone>_x2.png` / `_x3.png`, `shaft_spawn_chain0.png`, `shaft_chain10_telegraph.png`.

## Change Log

- 2026-12-10: Task 1: the cling grace moved into `ChainState` (seven new `test_chain_state` cases, 157 checks), `Player.cling_side()`. Task 2: `HudDigits` with the forty digit drafts, `smoke_hud_chain` `test_art`, two link candidates, the `digits_sheet` shots, the Deck mock's chain number drawn from `HudDigits`. 43 tests green, 3,682 `ok`. Halted at Task 3 (art sheet, sonlm). Nothing committed.
- 2026-12-10: Task 3, sonlm at the art sheet ("1a 2a 3What is th the pint"): all four digit sizes approved, link icon A (two joined links); the chain at 0 is not picked (a question, answered; asked again by Task 13). DESIGN, `HudArt.LINK`, the Deck mock and `test_palettes`' count follow the two picks.
- 2026-12-10: Tasks 4 to 11 and Task 12's shots, docs and ledger: `Fx.bank_popup()` / `bank_burst()` and the popup's new anchor and 0.6 s; the Player's bank on a safe end and `chain_banked`; `World.show_banked()` / `embers_banked`; `POPUP_BANK`; `HudChainNumber`, `HudMeter`, the chain icon; `ClingCue`; the embers' flight and the snap rules; `smoke_hud_chain` (200 `ok`), eight red-checks, four probes, the bot's line measured. 43 tests green, 3,889 `ok`. `smoke_bot` failed once in one full run and did not repeat (ledgered).
- 2026-12-10: Task 12 closed: build `20261210-4c8a3c4`, `BUILD OK`. Halted at Task 13 (laptop look, sonlm), with Task 3's third pick still open.
- 2026-12-10: sonlm's answer to the hand-over: the third pick is b, the `0` at chain 0 in the LABEL role ("9b"). DESIGN, EXPERIENCE, `epics.md`, `HudArt.CHAIN_ZERO_ROLE`, `smoke_hud_chain`, the Deck mock, the docs and the ledger follow; Task 3 closed. 43 tests green, 3,890 `ok`; the shots made again. "it is very basic UI though" ledgered (Story 1.30). The rest of the answer is not read as verdicts: Task 13's eight are asked again.
- 2026-12-10: Task 13, sonlm's verdicts A to H: all keep ("H. yes" to "Can you read the number?"). No change to apply. The two settings runs are not confirmed looked at: one question asked, the story stays `in-progress`.
- 2026-12-10: Task 13 closed: sonlm looked at the reduce-flashing and reduced-motion runs, keep ("Ia"). All tasks ticked; 43 tests green, 3,890 `ok`; build `20261210-799ef85`. Status: review.
- 2026-12-10: Code review of `04ec95e..30e6c0b`, all three layers: 3 decisions (sonlm: a bank on a death tick shows nothing; the bank popup stays ungated; a room exit shows only the flying embers) and 20 patches, 12 dismissed, none deferred. `Player._finish_bank()` / `_show_bank()` / `drop_bank_burst()`, `HudMeter._under`, `test_bank_on_death_tick`, `test_cling_redraws`, `test_flight_stacked`, `test_snap` cases 5 and 6, `test_links_always_hold_embers`, `test_standalone_recovery`; DESIGN, EXPERIENCE, `epics.md`, the GDD, `project-context.md`, `docs/` and the ledger follow. 43 tests green, 3,915 `ok`. Build `20261210-30e6c0b-dirty`, `BUILD OK`, web smoke 7 passed. Status: done.
- 2026-12-10: The review is committed as `fff85bc`. The clean build of it: `BUILD OK builds/20261210-fff85bc` (web download 11.1 MB gzip, the web smoke 7 passed).
