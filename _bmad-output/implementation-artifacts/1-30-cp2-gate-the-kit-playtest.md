---
baseline_commit: b4b0b39025b99ad30a730cf173de48b6c2d157f1
---

# Story 1.30: CP2 gate: the kit playtest

Status: in-progress

<!-- Created by gds-create-story on 2026-12-23. The 1.15 gate story set the shape: agent gates, then sonlm's gates, then the close-out. -->

**Type:** playtest (sonlm plays; the agent prepares the builds, the play kit and the record), with the small code and document changes the answers call for · **Epic:** 1, Kit v2: Fair Deaths, Full Move Set · **Checkpoint:** CP2 Kit (1.16–1.30); this story closes it · **Branch:** `feat/m2-e1`

## Story

As the designer,
I want to play the full kit build and record whether deaths feel fair,
so that the Weaver prototype is built on a kit I trust.

**Tune after play (sonlm):** the Ember Cache glow radius (start: 80 px, the minimum that can wake a lurker) and the bank-heal threshold (start: chain 10), GDD assumptions A8 and A1.

## Acceptance Criteria

**Agent gates, before the play**

1. **Automated gate.** On the commit build A is exported from, on `feat/m2-e1`: `cd game && ./run_tests.sh` ends `== ALL GREEN`, and `tools/export.sh` ends `== BUILD OK`. The record carries that run's counts, `smoke_bot`'s lines for `m1_shaft` (best chain, HP at the end) and the build version.
2. **A way to try a number from a link.** DevTools takes `--tune=<key>:<value>` (web debug page: `?tune=<key>:<value>`), repeatable, for any key of `Tuning.BASE`. It is applied before the first room is built, the session loads and saves no slot, a bad key or value is one warning and the game still starts, a key given twice keeps the last with one warning, and `test_dev_args` and `smoke_dev_tools` hold it. Nothing under `rules/` changes for it.
3. **A fresh start stands on its floor** (found while trying round 2's first step in the real build, 2026-12-23; Dev Notes → Current state). In the call that puts a room into the tree, its walls are solid: World's first build, a room swap and the test harness alike. A test holds it. In the real web debug build `?room=m1_shaft&chain=10&hp=2` then starts with two hearts and the chain at 0, and a jump on the spot lands a chain of 10.
4. **The spot sonlm asked for** (ledger, "The edge eye was not noticed in play"; sonlm's "D1", 2026-12-17). Two rooms in `rooms/dev/` in which a death drops an Ember Cache within a lurker's reach and, from where the player wakes up, that lurker is off screen and its edge eye shows for as long as the player stands there. Both places of the eye are shown: in a corner (`cp2_eye`, 22 columns, the lurker below the view) and level with the lurker at a side edge (`cp2_side`, wider than the play area). In `cp2_side` the eyes at the edge are one, two and three with `cache_radius` at 80, 120 and 160. `smoke_rooms` validates the files.
5. **Builds and pictures.** Build A (the candidate, from the clean tree) with its `windows/`, `web/` and `web_debug/`; build B's debug page copied beside it as `web_debug_b/` (B differs from A only in the pogo camera kick and the pogo squash, from a scratch branch that is never merged); and a picture page `sheet/index.html` in build A's folder, so one tunnel shows everything.
6. **Every step is tried before it is handed over.** Each step of each round was run in the real web debug build with real key events (Playwright, as at the look after 1.29's review), and the record carries what was measured: how long the edge eye shows in each place, where the cache drops, that each `?tune=` link changes what its line says, that page B differs from page A.
7. **The record exists** at `_bmad-output/implementation-artifacts/playtests/1-30-cp2-gate-the-kit-playtest.md`, from the template in Dev Notes, before the first hand-over.

**sonlm's gates (the play). The agent hands over one round at a time, asks with the option picker, and never fills in an answer.**

8. **The GDD's two watch items** (epics AC1). The record answers: does tap against hold on Light feel overwhelming in the middle of a chain? Does an instant mid-air Snuff become a free bank every time an eye opens? A "yes" on Snuff becomes a fix story before E2 (the GDD Risks fix, for example Snuff banks only half the held embers), with its HUD cue (UX O20).
9. **The defaults** (epics AC2). D1 (chain number steps and pop), D3 (cling cue and grace bar), D4 (icon art), D8 (alert hold on overlap), D11 (autosave icon), the hit flash and the bank burst, and the reduce-flashing variant of each of the last two: each is marked keep or change in the record, with sonlm's words and the date. What sonlm already kept at an earlier look is shown as such and confirmed once, never asked again from nothing (Dev Notes → What sonlm already answered). Each of them is on screen in a step of the round that asks about it.
10. **The two numbers** (epics AC3). `bank_heal_min` (A1) and `cache_radius` (A8) are each confirmed or retuned by sonlm after playing.
11. **The flows and the verdict** (epics AC4). J2 (greedy chain near death) and J3 (death and cache run) play end to end and each has its own question; the answer to "do HP, Flare Toss and lantern anchors keep deaths fair?" is recorded as yes, no or mixed with notes and the evidence (deaths, what killed).
12. **The ledger.** Each of the 21 items that `deferred-work.md` gives to Story 1.30 gets its answer at the play or the agent's finding (Dev Notes → The ledger's 21 items), and sonlm is asked directly whether the dive still feels "a bit boring" (2026-11-14).
13. **The devlog.** The agent drafts `docs/devlog/cp2.md`; sonlm approves it before it is committed.

**Agent gates, after the play**

14. **Decisions applied, the documents first.** A retuned number: the GDD line, then `tests/spec.gd` where a guarantee names it, then the `Tuning` const with its "was X" comment, then the tests. A changed default: `DESIGN.md` / `EXPERIENCE.md` first, then the code and its tests. Every kept or changed default has its `[ASSUMPTION — default, review]` tag replaced by the decision and its date; the GDD's assumption index marks 1 and 8 closed (FR12, FR24); every code comment that says "reviewed at 1.30" says what the gate decided.
15. **A second look for anything that changed on screen.** A change sonlm asked for is shown to sonlm in a build, with a short list, before the story closes.
16. **Close-out.** A "no" or a wanted change that is not small is listed in the record as a follow-up and goes through `gds-correct-course` with sonlm; the agent writes no story into `epics.md` on its own. Every one of the 21 ledger items is closed or has a new owner with a reason; `test_deferred_owners` passes. `./run_tests.sh` is `== ALL GREEN` and `tools/export.sh` is `== BUILD OK` on the final tree. The record is complete (the epics' fields: questions, who played, build, answers, evidence, follow-ups).

## Tasks / Subtasks

**Agent, before the play**

- [x] Task 1: the baseline (AC: 1, 12)
  - [x] `cd game && ./run_tests.sh` on the tree as it stands (this story untracked, `sprint-status.yaml` changed, no code change): the count, and `smoke_bot`'s `m1_shaft` lines. A baseline only: the record's gate is Task 7's run
  - [x] run `smoke_bot` 20 times at once (the way `smoke_death_card` was loaded 24 at once at 1.29: its own `XDG_DATA_HOME` per run) and keep the tally: the evidence for the two bot items of the ledger
- [x] Task 2: a fresh start stands on its floor (AC: 3; Dev Notes → Current state, "The first tick of a fresh start")
  - [x] the failing test first: in the call that puts a room into the tree, a body on its floor is blocked from moving 2 px down (`test_move`), for World's first build and a swap (`smoke_world`) and for a room loaded standalone (`tests/room_harness.gd`'s build, in a test that uses it). Red today: all three say "not blocked" (probed)
  - [x] `Room._ready()` in `scripts/world/room.gd`: `walls.update_internals()`, with the why in its comment (the engine builds a `TileMapLayer`'s collision in a batched update at the end of the frame, and a fresh start's first physics tick comes before it)
  - [x] the full suite, and `smoke_dev_tools`' `--chain` cases, are unchanged by it (probed on a copy: every creature of `m1_shaft` is in the same place after 240 ticks of a real start with and without the fix)
  - [x] `project-context.md`: one Engine-Specific rule (a room is solid in the call that adds it; never remove the forced update; a real start is the one place the engine's order differs from a test's)
- [x] Task 3: `--tune` (AC: 2; Dev Notes D3)
  - [x] a pure parser beside `set_value_of()` in `scripts/dev/dev_tools.gd`, and one `ARGS` row (`repeat = true`, `detach = true`) placed after `set`, before `room`
  - [x] the number check is the parser's own (probed on 4.7.2: `is_valid_float()` says true for `1e999` and for 20 digits, and `to_float("1e999")` prints an engine `WARNING: Exponent too high` and returns `inf`): digits with at most one leading minus and one dot, a digit on both sides of the dot, at most 8 characters
  - [x] apply through `Game.tuning.apply_gear(ids, Gear.TABLE + rows)` with `ids: Array[StringName]` and `rows: Array[Dictionary]` declared as typed arrays (an untyped one is `SCRIPT ERROR: Invalid type in function 'apply_gear'`, probed) and one `set` row per key (a second `set` of one key asserts in `apply_gear()`): a key given twice keeps the last, with one warning
  - [x] `tests/test_dev_args.gd`: the parser (a firing sample and a near-miss per refusal), and its three pins that a new row breaks: the "known:" list (l.70), the order (l.90) and the detach table (l.93)
  - [x] `tests/smoke_dev_tools.gd`: applied before the first room; the slot is detached; a tuned `cache_radius` is the cache's radius; a tuned `bank_heal_min` moves the heal
  - [x] `docs/development-guide.md`: the DevTools table gains the row, and the sentence "Args apply in the order …" (l.56) gains `tune` (it also lacks `difficulty` today)
- [x] Task 4: the spot rooms (AC: 4; Dev Notes D5)
  - [x] `rooms/dev/cp2_eye.txt` and `rooms/dev/cp2_side.txt` from the grids in D5 (proven in a scratch run on 2026-12-23); header comment as `hit_row.txt` has (what it is for, how to open it, "validated only")
  - [x] a scratch script on the real `World` (not a test) plays both lives with the link's own options (`--chain=9 --hp=1`) and prints the cache's place, each lurker's state and `stir_level()`, and the eyes drawn: the eye stays at least 5 s in each place, and `cp2_side` shows one, two and three eyes at 80, 120 and 160
  - [x] the same script: one spike return at 2 HP in `cp2_eye` (ledger: "A lurker reads the play rect one tick late"), and the wait from waking to the eye (ledger: "The edge cue's 21-tick step holds back a cue that is due")
  - [x] `smoke_rooms` passes; `docs/rooms.md`'s `rooms/dev/` paragraph names the new files
- [x] Task 5: the pictures (AC: 5)
  - [x] `tests/screenshot.gd` gains `hud_alert_dim_<zone>_x2.png` / `_x3.png`: the real World's telegraph view on the tick the frame is at its dimmest (step the HUD until the frame's own alpha is `Fx.ALERT_DIM`; the ledger's owner line asks for this shot). The art sheet's "dim" strip (`deck_mock.gd`'s `ALERT_STRIPS`) is a mock of the gutter alone; this one is the game. A tool change, no test
  - [x] run it under `xvfb-run` (project-context → Screenshots) into the scratchpad
- [x] Task 6: a working build, every step tried in it, the record (AC: 6, 7)
  - [x] `./run_tests.sh` green on the working tree; `tools/export.sh` from it (a `-dirty` version: only for the try-out, never handed over)
  - [x] serve it (`tools/web_smoke/serve.js`) and drive each round's steps in headless Chromium with real key events; measure, do not assume (the method of the look after 1.29's review, recorded at `1-29-…md` l.466: an in-page `requestAnimationFrame` wrapper that reads canvas pixels; `page.screenshot` is too slow to time anything; headless Chromium ran at 22 to 26 frames a second there, so time is measured in seconds of wall clock, never in frames)
  - [x] rewrite any step that did not do what its line says; write every condition a step needs; a fault in the game found here is fixed (with its test) before the commit
  - [x] the lurker candidates of the ledger (`lurker_hunt_speed` / `lurker_hunt_accel` 120 / 300 and 150 / 450, and `lurker_lose_track_time`): on a scratch copy with each pair as the `Tuning` consts, `smoke_rooms`' lurker guarantees must pass before a link with it may be handed out
  - [x] the busiest second (round 3's last questions): changes of brightness per effect on the bot's line and in `hit_row`, into the record
  - [x] create the record from the template, with the baseline, the links and what was measured
- [x] Task 7: commit, then the builds that are handed over (AC: 1, 5)
  - [x] ask sonlm with the picker whether to commit and push (story file, the floor fix, `--tune`, the rooms, the tool change, the record)
  - [x] build A: `./run_tests.sh` and `tools/export.sh` from the clean tree (nvm's Node 24 on `PATH`): the record's automated gate
  - [x] build B: branch `exp/cp2-feel-b` from that commit; change only `CameraRig.POGO_SHAKE` (2.5 → 4.5) and the pogo squash in `player.gd` (`Vector2(0.75, 1.3)` easing at 12/s → `Vector2(0.65, 1.45)` easing at 8/s); commit there, export, copy its `web_debug/` to `builds/<A>/web_debug_b/`; switch back to `feat/m2-e1`. The branch is never merged and never pushed
  - [x] `builds/<A>/sheet/`: the pictures round 6 names and an `index.html` (nearest-neighbour scaling; the Deck-size note from Story 1.18's Task 9)
  - [x] run Task 6's step scripts again on build A and page B; the record gets both versions
  - [x] a later fix means a new commit and a new build folder: B's page and the sheet are made and copied again (`export.sh` replaces a folder when the same version is built twice)
  - [x] set this story `in-progress` in `sprint-status.yaml`

**sonlm's play. HALT at each: hand over the round, wait, then ask with the picker. The agent never fills in, assumes or marks one of these done itself.**

- [ ] Task 8 **(sonlm)**: Round 1, just play (AC: 8, 11, 12)
- [ ] Task 9 **(sonlm)**: Round 2, the chain and the heart you earn (AC: 9, 10, 12)
- [ ] Task 10 **(sonlm)**: Round 3, being hit and hitting (AC: 9, 12)
- [ ] Task 11 **(sonlm)**: Round 4, the eye at the edge and the ember pile (AC: 10, 11, 12)
- [ ] Task 12 **(sonlm)**: Round 5, the red frame and the ways out (AC: 9, 11, 12)
- [ ] Task 13 **(sonlm)**: Round 6, the look (AC: 9, 12)
- [ ] Task 14 **(sonlm)**: the verdict (AC: 11)

**Agent, after the play**

- [ ] Task 15: apply what was decided (AC: 14)
  - [ ] the two numbers: GDD l.204 and l.530 and the assumption index (l.818); `Spec.BANK_HEAL_MIN`; the two `Tuning` consts and their comments; the tests that name them (Dev Notes → Current state). A heal threshold over 10 also needs `smoke_flare`'s `test_no_bank_heal` rewritten (l.551 builds `2 × Spec.BANK_HEAL_MIN` links, over the cap of 20 from 11 on)
  - [ ] each default: the spine tags (Dev Notes → What sonlm already answered lists today's lines); a change goes into DESIGN first
  - [ ] the code comments that point at this story (Dev Notes → Current state has the list)
  - [ ] the agent's own findings for the ledger items it closes without sonlm (Dev Notes → The ledger's 21 items)
  - [ ] `project-context.md`, `game-architecture.md`, `docs/component-inventory.md`, `epics.md` (the lines that said "reviewed in Story 1.30") where a decision changes what they say
- [ ] Task 16 **(sonlm)**: the second look, if anything on screen changed (AC: 15)
- [ ] Task 17 **(sonlm)**: the devlog `docs/devlog/cp2.md`, drafted by the agent, approved by sonlm (AC: 13)
- [ ] Task 18: close-out (AC: 16)
  - [ ] the ledger: 21 items closed or re-owned, each with its `→` line; `test_deferred_owners` passes
  - [ ] follow-up stories: listed in the record; ask sonlm with the picker whether to run `gds-correct-course` now
  - [ ] `./run_tests.sh` and `tools/export.sh` on the final tree; the record's last fields; `sprint-status.yaml` (this story goes to `review`: it changed files under `game/`, so `gds-code-review` closes it)
  - [ ] delete the local branch `exp/cp2-feel-b` once its values are either applied on `feat/m2-e1` or dropped

## Dev Notes

### What this story is (and isn't)

- **It is a gate.** Its product is the record: sonlm's answers, in sonlm's words, on a named build. Code changes follow from answers; none is made because the agent thinks a value is better.
- **The agent's part before the play is the play kit:** a debug option to try numbers, two look rooms, two builds, a picture page, steps that were tried first, and the one fault that trying them found (a fresh start's first tick, AC 3).
- **It is not a place for new mechanics.** A Snuff cost, a cache that fades or scales, an edge cue for a hunt, a HUD restyle: each is a story of its own, written through `gds-correct-course` (project-context: "Don't add mechanics from `deferred-work.md` unprompted").
- **It does not review D2, D5–D7, D9, D10, D12–D15.** Those are Story 1.40's, in the CP3 build.
- **No outside players.** The epics bring them in at E2 and E4. sonlm plays, not blind.
- **No sound.** J2's growl and chord are E3's; the build is silent and the sheets must not mention sound.

### Current state (read before changing)

- **Tree:** `b4b0b39` on `feat/m2-e1`, in step with `origin`, plus this story (untracked) and `sprint-status.yaml` (changed); no code change. Last full run: `== ALL GREEN (45 tests)`, 4,425 ok. Last build: `builds/20261223-c0c995c`.
- **The kit build has one real room,** `rooms/l1/m1_shaft.txt` (22 × 105 cells): the Lift Station `station_m1_top` on the start ledge at (5, 5), two lantern anchors on the right-hand ledges at (20, 23) and (20, 71), hoverer pairs every five rows, walkers on the ledges, four lurkers (rows 28, 55, 70 and 92), and a floor hole that loops back to the top. It has no spikes.
- **Look rooms that exist** (`rooms/dev/`, web debug build only, "validated only"): `hit_row` (rows of six hoverers, then a floor with walkers and a landing strip), `spikes` (16 × 14: a start ledge, a walker, an in-wall lurker, four spikes; smaller than the view, so the camera never moves in it), `perf_worst` (30 × 68: ten lurkers inside the play area, 44 hoverers).
- **Only the web debug build has DevTools.** The presets are `Windows`, `Linux`, `Web`, `Web debug`; the release exports leave out `scripts/dev/*` and `rooms/dev/*`. So every link with an option (`?room=`, `?chain=`, `?tune=` …) is a web debug link (`embed.html?build=web` only picks the release page), and the "real game" is the Windows exe and the release web page.
- **DevTools' options** (`scripts/dev/dev_tools.gd`, the `ARGS` table): `log`, `set` (a `Settings` key, session only: `brightness`, `reduce_flashing`, `shake`, `reduced_motion`, `light_tap_window`), `room`, `chain` (paid as n hits on each life's first airborne tick, so it also pays `n(n+1)/2` held embers, and a hop on the spot lands with that chain), `hp`, `difficulty`, `glow`, `perf`. `chain`, `hp` and `difficulty` are applied to every life, the first and each one after a death. `room`, `chain`, `hp`, `difficulty` and `perf` detach the slot. There is no option for a `Tuning` value: Task 3 adds it.
- **The first tick of a fresh start has no floor (the bug Task 2 fixes).** Found on 2026-12-23 by trying round 2's first step in the real web debug build: `?room=m1_shaft&chain=10&hp=2` showed 3 hearts, the chain at 0 and 55 embers on its first picture. Cause (probed on 4.7.2): a `TileMapLayer` builds its collision in a batched update that the engine runs from its message queue, and at a real start the first physics tick comes before that queue is first emptied. So on tick 0 the player has nothing under it (`is_on_floor()` false, it falls 0.25 px), DevTools pays the chain as for a take-off, and tick 1 lands and banks it (a heal at 10 or more). A respawn and a room swap are made inside a deferred call, where the update follows in the same pass, and a test builds its room a frame before its first tick: neither sees it, which is why no test did. It is the same on every commit tried back to Story 1.11's (`6c0daa2`, `9e8051d`, `c73eeda`, `4af6f11`, `e1d53d3`): every `?chain=` link of every earlier look gave its embers, not its chain, to the first life. Without `--chain` the only trace is a 0.25 px drop on the first tick. The fix, tried on a copy: `Room._ready()` calls `walls.update_internals()`; then tick 0 is `floor true, chain 0`, and a real start of `m1_shaft` leaves every creature where it was after 240 ticks.
- **`Tuning`** (`scripts/rules/tuning.gd`): `apply_gear(gear_ids, table)` recomputes every value from `BASE` and the rows whose `id` is in `gear_ids`, in the order set → add → mul; `_check_row()` asserts on an unknown key or op, and a second `set` of one key asserts in `apply_gear()` itself (l.162). Tests inject fixture rows through `table`; DevTools does the same. Outside tests only `Game.reset_for_tests()` calls it today (`core/game.gd:323`), so a row applied at start stays for the session.
- **The two numbers and where they are named:**
  - `bank_heal_min` 10: `Tuning.BANK_HEAL_MIN`, `Spec.BANK_HEAL_MIN` (`tests/spec.gd:29`), read in `scripts/actors/player.gd` (l.593, as `int(…)`), which hands it to `Health.bank_heal()`; tests `test_health`, `smoke_health`, `smoke_flare`, `test_tuning`. A chain ended by a Snuff in mid-air heals as well (`smoke_health` l.492). GDD l.204 ("+1 HP when you bank a chain of 10 or more … [ASSUMPTION: the bank-heal threshold needs a playtest.]").
  - `cache_radius` 80: `Tuning.CACHE_RADIUS`, read in `scripts/objects/ember_cache.gd` (and `dev/perf_run.gd`); tests `smoke_embers`, `smoke_lurker`, `test_tuning`. GDD l.530 ("the CP2 gate (Story 1.30) tunes it"). There is no `Spec` const for it. A lurker senses a light only at radius ≥ 80 (`Sensing.NOTICE_MIN_RADIUS`), so under 80 the cache draws nothing, which contradicts the GDD's "draws nearby lurkers": 80 is the floor of any retune that keeps the rule.
- **The sensing numbers the spot is built on** (`scripts/rules/sensing.gd`): a predator senses a light of radius ≥ 80 from within radius × 1.6 (a cache: 128 px); it notices only inside `play_rect().grow(-8)`; it stirs when it would wake but is outside that rect and inside `play_rect().grow(96)`. The play area is 360 × 270 px. A 22-column room is 352 px wide, so its camera never moves sideways and a lurker can only be off screen above or below; the eye then stands in a corner (row clamped to 10–259, `HudEdgeCue.cue_for()`). In a wider room `CameraRig.apply_limits()` lets the view scroll sideways, until the play area's edge reaches the room's. The eye is drawn only for a lurker outside the play rect itself (`cue_for()`: `want = 0 if play.has_point(pos)`): in the 8 px band inside the edge a lurker stirs and shows no eye. A lurker picks the largest light it senses, so a diver with 4 links or more (84 px) outshines a cache (80 px) and is telegraphed at; a walking diver (40 px) is never sensed.
- **A chain's light:** `ChainState.radius_for(n)` = 40 + 22 × √n: 84 px at 4 links (the first that wakes), 125 at 15, 138 at 20. A cling drops the light to 40 (no lurker senses it). A flare carries the radius of the chain that threw it and burns 4 s.
- **A death on Normal** loses the held embers and leaves the carried ones as an Ember Cache at `Room.floor_spot(World.last_safe_position())`; a second death before it is fetched destroys it, and the card says so. Easy: no cache, held become carried. Hard: both lost. (`SlotState.DEATH_COST`; `?difficulty=easy|hard` on the debug page.)
- **The slot file is written only at a rest** (`World.rest()` → `Game.save_now()`): a death reaches `slot_1.json` at the next rest at the station. `SlotState.death_log` holds `{cause, room}` per death, oldest first.
- **Presentation numbers that the play may change** are local consts, not `Tuning` keys: `CameraRig.POGO_SHAKE` 2.5 (pinned by `test_tuning.gd:59`'s M1 table), the pogo squash `Vector2(0.75, 1.3)` in `player.gd:415` easing at 12/s in `_recover_squash()` (pinned by `smoke_burst.gd:30` and `smoke_health`'s `> 1.15`), `Fx.HIT_FLASH_TICKS` 4 / `HIT_DIM_TICKS` 6 / `HIT_DIM` 0.6 / `HIT_FLASH_GAP_TICKS` 60, `Fx.ALERT_DIM` 0.4, `HudAlert.MIN_TICKS` 24, `Fx.INVULN_BLINK_HZ` 2.5 / `INVULN_LIT` 0.625, `Lurker.STIR_STEP_TIME` 0.35 (`Spec.STIR_STEP`), `HudEdgeCue.STEP_TICKS` 21, `HudSaveIcon.HOLD_MS` 1000.
- **Comments and lines that point at this story** and must say what it decided: `scripts/actors/lurker.gd:42`, `scripts/ui/hud/hud_chain_number.gd:18`, `scripts/core/fx.gd:18` and `:41–48`, `scripts/ui/hud/hud_alert.gd:23`, `scripts/ui/hud/hud_edge_cue.gd:12`, `scripts/rules/tuning.gd` (`BANK_HEAL_MIN`, `CACHE_RADIUS`), `tests/spec.gd:13` and `:29`, `tests/smoke_bot.gd:195`, `tests/deck_mock.gd:41`, `docs/component-inventory.md:192`, GDD l.204, l.210 and l.530, DESIGN l.61, l.141, l.296, l.305 and l.784, `epics.md` l.1816, l.1921 and l.2029.
- **`tools/web_smoke/serve.js`** serves every file under `BUILD_DIR` (`.html`, `.js`, `.wasm`, `.pck`, `.png`) plus `/embed.html`. So a second debug page and a picture page placed inside build A's folder are reachable through the one tunnel sonlm already uses.

### Decisions (the story author's; change one only with a written reason)

- **D1: rounds.** The play is six short rounds and a verdict. Each round is one hand-over: two plain sentences on what it is about, the controls, where to open it, at most five steps, then that round's questions. sonlm may stop after any round; the record keeps what is answered. Round 1 comes first, on the real game, before any look room colours the answer; the verdict comes last.
- **D2: a hand-over ends the turn, the questions use the picker.** sonlm has to play, so the message with the steps ends the agent's turn. When sonlm is back, the round's questions go through `AskUserQuestion` (at most four a call), each standing on its own: sonlm may see only the dialog. An answer typed as free text is recorded as typed. A reading of a short answer is labelled as the agent's.
- **D3: `--tune` is a debug tool, and a tried number is not a decision.** It lets sonlm compare numbers from a link in seconds. It lives in `dev/`, never ships, and detaches the slot like `--chain`. When sonlm picks a number, it is made real the long way (AC 14). The option itself refuses only what is not a `Tuning` key or not a finite number; the sheets never hand out a link that breaks a guarantee (never `lurker_telegraph_time` under `Spec.TELEGRAPH_MIN` 0.75, never a `cache_radius` under 80 as a candidate).
  - Apply as `Game.tuning.apply_gear(ids, Gear.TABLE + rows)` with the tool's id added to `ids`, so the day gear exists (E5) the tool does not silently drop owned gear; `Gear.TABLE` is empty today. Both arrays are typed (`Array[StringName]`, `Array[Dictionary]`; `+` keeps the type, probed). The day a gear row `set`s a key, a tune of that same key asserts in `apply_gear()` (two sets on one stat): the story that adds the first such gear decides which wins.
  - `bank_heal_min` is read as a whole number (`int()` in `player.gd`), so the sheets hand out whole numbers only.
- **D4: presentation alternatives come as build B.** The pogo kick and squash are consts, and sonlm already called both too weak ("barely visible", 2026-11-21; "hard to notice, i don't think i see it", 2026-11-22). One scratch build with a stronger pair lets sonlm compare A and B in the same room. B is never merged: a value sonlm picks is applied on `feat/m2-e1` with its tests and comments ("was 2.5"). `export.sh` runs only `smoke_rooms` and `test_strings`, so B's pinned tests do not block its export.
- **D5: the spot uses real mechanics only.** No option plants a cache. The routine is a real death, and both rooms were laid out and played in a scratch run on a copy of the game (2026-12-23, through the real `World` with `--chain=9 --hp=1`, lurkers live; the run walks right, jumps where a low wall stops it, and in the next life holds Right for 10 s). Task 4 writes these files and runs it again.
  - **The numbers a layout must keep.** While the diver stands where it wakes: the cache within 128 px of the lurker, and the lurker outside the play rect and at most 96 px beyond it. Below the view that is 135 to 231 px under the view's middle; at the side, 180 to 276 px from the view's middle. The view is clamped at the room's edges, so from a start ledge near the top of `cp2_eye` it shows y 0 to 270, and from the left end of `cp2_side` x 0 to 360. A lurker in the last 8 px above a room's bottom edge can never notice (the view stops at the room's edge, and the notice rect is 8 px inside the view): `cp2_eye` has a floor two rows thick for that reason, with the lurker in its upper row.
  - **A low wall stands before the spikes.** The cache drops where the diver last stood on clean floor. With spikes on the walking floor that is the brink: in the first layout the pile lay 5 px from the spikes, and Right held 0.1 s after taking it was a second death. With a wall one tile high before them the diver must jump to reach the spikes, the pile lies where the jump began, and in the next life the wall stops a diver that walks on.
  - **`cp2_eye`** (22 × 23, the eye in a corner; one lurker in the floor under the low wall). `?room=cp2_eye&chain=9&hp=1`:

    ```
    ######################
    #....................#
    #....................#
    #....................#
    #.P..................#
    #####................#
    #....................#
    #....................#
    #....................#
    #....................#
    #....................#
    #....................#
    #....................#
    #....................#
    #....................#
    #....................#
    #....................#
    #....................#
    #....................#
    #....................#
    #................#^^^#
    #################L####
    ######################
    ```

    Right held: the step off the ledge pays the 9 links (45 held). Late in the fall the lurker comes on screen and telegraphs at the diver's lamp (106 px): the red frame shows for 33 ticks, and the landing ends it (45 carried; 9 is under the heal's 10). The low wall stops the diver at x 267; a jump over it (Jump held) lands in the spikes, 3.0 s after the start (1 HP: a death). The cache drops at (267, 324), 24 px from the lurker. Waking on the start ledge, the eye is in the bottom right corner, half-open at once and open 0.35 s later, on every one of 360 ticks stood still.
  - **`cp2_side`** (32 × 17, the eye at a side edge; three lurkers in one hanging block, 94, 157 and 220 px from where the cache drops). `?room=cp2_side&chain=9&hp=1`:

    ```
    ################################
    #........................#L#...#
    #........................###...#
    #........................###...#
    #........................###...#
    #........................##L...#
    #........................###...#
    #........................###...#
    #........................###...#
    #........................L##...#
    #..............................#
    #.P............................#
    #####..........................#
    #..............................#
    #..............................#
    #..........................#^^^#
    ################################
    ```

    No red frame in the first life (a walking diver is never sensed). The low wall stops the diver at x 427; the jump lands in the spikes 4.5 s after the start, and the cache drops at (427, 244). (The room ends right behind the spikes: in a first layout 44 columns wide a full jump cleared wall and spikes together.) Waking at the left end, the eye is at the right edge, level with the lowest lurker (row 150). With `cache_radius` at 120 a second eye stands above it (row 86), at 160 a third (row 22): one, two and three eyes on every one of 360 ticks. On the walk to the pile each lurker that senses it telegraphs (the red frame) and flies to it; they go home when the pile is taken.
  - **`chain` and `hp` come back in every life.** The second life has one heart, and its step off the ledge pays 9 links again. In `cp2_eye` its fall brings the lurker on screen: it telegraphs at the pile, switches to the diver while the lamp is the larger light (a full new telegraph), and is back on the pile from the landing. With Right held the pile is taken 10 ticks after the landing, before the lurker has come out; a diver that waits sees it come. The low wall then stops the diver: after 10 s of Right held both rooms end with one death in all, one heart, and 90 carried (the 45 of that life's landing with the 45 fetched). Only a second jump over the wall kills again; that leaves a new pile and nothing else lost.
  - **What the spot can and cannot show.** A lurker that hunts a cache never hurts, and a walking diver is never sensed, so fetching a pile on foot is free of risk: the lurker comes out, sits on the pile and leaves when it is taken. It turns on the diver only when the diver arrives with 4 links or more. The rooms have no creature to build a chain on, so round 4 shows the pull and the eye, and the question about risk is answered there and in round 1's real shaft. That is J3 and the ledger's "watch lurkers around a cache that lies for a minute" in one place.
  - **Two measurements for the ledger, made in the same runs.** A spike touch at 2 HP on a walking floor returns the diver 1 px away and raises no red frame without a telegraph (0 ticks, on the first layout): the spot does not produce the false alert of "A lurker reads the play rect one tick late". The eye is drawn from the tick the diver wakes (the respawn's circle of light hides the edge for about half a second): a diver that stands still cannot produce the late eye of "The edge cue's 21-tick step", which needs a view that bobs over the lurker.
- **D6: what sonlm already answered is shown, not asked again.** Several defaults were kept at the 1.25, 1.26 and 1.27 looks. The gate confirms them once, with the whole kit and the new colours on screen (every one of those looks was before the palettes changed on 2026-12-21), in one question that lists them. The record gives the earlier words with their date and the gate's answer beside them. Never write an old answer as today's.
- **D7: what "small" means.** Small, done in this story: a number, a tick count, an alpha, a token, a redrawn icon grid (sheet first), a comment. Not small, a follow-up story: a rule or a mechanic, anything that needs a new HUD part, a restyle, a change to which tick something runs on. In doubt it is not small.
- **D8: the documents lead.** A retune changes the GDD line before the const (project-context: "Change a value → update the matching GDD table"). A guarantee is tested against `tests/spec.gd`, and a `Spec` value moves only after the GDD line it cites. Nothing is loosened to pass.
- **D9: the flash caps stand whatever is tuned.** A changed effect keeps its `Fx.EFFECTS` row true: flashes at most 3 a second, pulses at most 2 Hz, blinks 2.5 Hz. The camera kick is a `ONCE` row inside the hit burst's gate (`camera_shake`: at most one per 20 ticks, whatever its size); the squash is a `MOTION` row (`pogo_squash`: declared, not capped). `test_fx` must pass.
- **D10: the record** follows 1.15's (`playtests/1-15-…md`) with a table per round. Quotes are verbatim, typos included.
- **D11: evidence of deaths.** On the Windows exe: sonlm rests at the station before quitting and pastes the save's text (`Get-Content "$env:APPDATA\Godot\app_userdata\The Unbroken Chain (M1 prototype)\slot_1.json"`; the folder is `application/config/name`), once before the session if a file is already there and once after; the agent reads the new `death_log` rows. If the line finds nothing, or sonlm played in the browser, ask for a rough count and what killed most. Never estimate.
- **D12: the devlog is a note in the repo** (`docs/devlog/cp2.md`, as `cp1.md`: first person, what CP2 built, what the gate decided, what is next). No outside service.
- **D13: follow-ups go through `gds-correct-course`.** The record lists them; sonlm decides when to run it.
- **D14: this story ends in `review`.** It changes files under `game/` (`dev_tools.gd`, rooms, tests, perhaps numbers), so `gds-code-review` closes it like any dev story.

### What sonlm already answered (do not ask these from nothing)

Collected on 2026-12-23 from the story files, the ledger and the decision log. S25 / S26 / S27 / S19 / S16 are the stories' files; DL is the decision log; line numbers are today's.

| Default | As built | What sonlm said, and when | At this gate |
|---|---|---|---|
| **D1** chain number steps and pop | `HudDigits.STEP_LINKS` 3 / 6 / 10 → 24 / 26 / 28 / 32 px; pop 1 px for `HudChainNumber.POP_TICKS` 4 | art sheet, 2026-12-10: the four sizes approved ("1a"); laptop list, 2026-12-10: "A. k"; read at Deck size: "H. yes" (S26:467, 528–538) | confirm once |
| **D3** cling cue and grace bar | `ClingCue` 2 × 8 px; the bar at x 440–441; both in the HP role | 2026-12-10: "F. k", "G. k". The colour was never asked alone | confirm once |
| **D4** icon art | heart pips, two joined links, eye 7 × 5, lantern 7 × 7, ember 5 × 5, no heading icon over the embers | heart: changed at sonlm's word, 2026-12-10, then "1. yé" (S25:389–412); link: "2a"; eye: "b. keep" (2026-12-16, S27:468). **Never asked:** the lantern, the ember dot, the missing heading icon | ask the three |
| **D8** alert hold | `HudAlert.MIN_TICKS` 24; overlapping telegraphs are one frame, the pulse never restarts; `Fx.ALERT_DIM` 0.4 | pulse: "A. Ok"; reduce-flashing run: "H. Ok" (2026-12-17, S27:524). The 0.4 s minimum: sonlm picked "Fine, leave it (Recommended)" without having seen it (DL:462). **Never asked:** the overlap rule. The frame at its dimmest was on the art sheet of 2026-12-16 as a mock of one side bar, in the old colours; **never shown** in a picture of the game | ask the short frame, the overlap, the dim picture |
| **D11** autosave icon | `HudSaveIcon`, x 26–32, y 252–258, `HOLD_MS` 1000 | 2026-12-10: "6. yes" to a step that showed it (S25:389). Never put as keep or change | ask |
| **Hit flash** | white for 4 ticks, at most once per 60; reduced: 60% for 6 ticks | 2026-11-22: a crawler hit reads: "yes"; the dim: "I can tell that i got hit" (S19:308–312); the once-a-second cap is sonlm's choice (S19:519–523). The values were never put as keep or change | ask |
| **Bank burst** (with the popup and the flight) | 12 sparks and a 32 px bloom over 0.3 s; reduced: 6 sparks at half alpha, no bloom | 2026-12-10: "zD. k", "B. k", "E. k"; both settings runs: "Ia" (S26:528–544) | confirm once |

Also decided earlier and **not** asked again: the hearts and the pip row that never blinks, the ember rows' two layouts and the two-cell flicker, brightness 3 as the default ("3 is good", 2026-12-17), the meter's fall ("C. k"), the cost hatch ("c. Keep"; teaching it is Story 4.10's), the eye's drawings, glow A and the side edge. The meter's fall still carries a review tag at DESIGN l.269 that sonlm's "C. k" settled: fix that tag in Task 15. The flare notch and the segment count were never asked and are not in this gate's list: leave their tags.

**Today's tag lines** (they move as the files are edited; find them again with `grep -n "default, review"`): D1: DESIGN l.59–62, 135–136, 568; EXPERIENCE l.499. D3: DESIGN l.274, 285, 629, 780, 783; EXPERIENCE l.197, 501. D4: DESIGN l.222–223, 606, 694, 774; EXPERIENCE l.502, 547. D8: DESIGN l.296, 784; EXPERIENCE l.225, 506. D11: DESIGN l.452–455, 613, 809; EXPERIENCE l.111, 218, 509. Edge cue margin: DESIGN l.141, 305, 630; EXPERIENCE l.198, 545. Hit flash: `epics.md` l.1816 and `fx.gd:41–48`. Bank burst: `epics.md` l.2029; DESIGN l.320, 634, 787 carry only the popup's lift.

### The rounds

**For every sheet:** plain words, no token or file names, things named by where they are on screen and what they look like ("the thing in the wall", never "lurker"). "The side bars" are the two dark bars left and right of the play area. Controls at the top: arrows move · Z jump (hold it against a wall to hang on) · X attack (in the air: bounce on what is below) · C dash · V tap = throw a flare (needs 2 links) · V hold = go dark · ↓ on the lift station = rest. `<A>` is `http://localhost:8060`. At most five steps a round.

**For every question:** it stands on its own (sonlm may see only the dialog): it says what it is about, never "the second link" or "page B" alone. At most four questions in one picker call; each round's calls are written below. Options are separated by " / "; "Other" is always there for notes. "(several)" marks a question where more than one option may be picked. The agent may shorten a wording after trying the steps; it may not drop a question or change what it answers.

**Round 1: just play.** The real game: the Windows exe, or `<A>/embed.html?build=web` (the page at the size itch.io shows it). 15 to 20 minutes.

1. Play down the shaft as you like. The hole in the bottom floor brings you out at the top again.
2. When an eye opens in the wall, try each way out at least once: hold V (go dark), tap V (throw a flare; the big number on the right must be 2 or more), land or hang on a wall.
3. Touch both lantern posts (on the small ledges of the right wall) and die once below one.
4. Die once while the lower number on the left is above 0, then go back down for the glowing pile.
5. Rest at the lift station on the start ledge (stand on it, press ↓) and watch the bottom of the left side bar while you do: a small lantern shows for a second. On Windows: then paste the save's text (D11).

| Call | Ask | Options | Answers |
|---|---|---|---|
| 1 | Think of each time you died. Whose fault was it? | Always mine / Mostly mine / Some were unfair / Many were unfair | AC 11 |
| 1 | V does two things: a tap throws a flare, a hold makes you go dark. In the middle of a chain, did you get the wrong one? | Never / Once or twice / Often / I avoided V | AC 8 |
| 1 | When an eye opened in the wall, what did you mostly do? | Held V to go dark / Landed or hung on a wall / Threw a flare / Kept falling past it | AC 8 (what was done) |
| 1 | Going dark in mid-air keeps your embers at once, and with the big number at 10 or more it also gives a heart back. Is it so safe that the other ways out are pointless? | No, each has its use / Yes, it is always the best / Not sure yet | AC 8 (a "yes" is the fix story) |
| 2 | The eyes in the wall: how hard are they to get away from? | Too easy / About right / Too hard | ledger: lurkers "way too easy to dodge" |
| 2 | You died with embers and went back for the glowing pile. Getting it back was… | Easy, nothing in the way / Risky in a good way / Unfair / I never got to it | AC 11 (J3); ledger: a cache is a decoy |
| 2 | With hearts, flares, lantern posts and the ember pile in, how is the dive? | Fun / Fine, but thin / Still a bit boring | sonlm, 2026-11-14 |

**Round 2: the chain and the heart you earn.** Debug page.

1. Open `<A>/web_debug/index.html?room=m1_shaft&chain=10&hp=2`. You start with two hearts and the big number on the right at 0. Press Z once: in the air the number is 10, and when you land one heart comes back and sparks fly at your feet. (This address gives 10 on the first jump of every life.)
2. The same address with `&set=reduce_flashing:true` at its end. Press Z once: the heart comes back, with fewer sparks and no ring of light.
3. Open `<A>/web_debug/index.html?hp=2`: the shaft as it is, except that every life starts with two hearts. Play and build chains by bouncing: every landed chain of 10 or more gives a heart back.

| Call | Ask | Options | Answers |
|---|---|---|---|
| 1 | A landed chain of 10 gives one heart back. Reaching 10 is… | Too easy / About right / Too hard | A1; ledger: the chain economy |
| 1 | Embers: how fast do they pile up? | Too fast / About right / Too slowly / Can't tell, nothing to buy yet | ledger: the chain economy |
| 1 | With "reduce flashing" on, a landing shows fewer sparks and no ring of light. Still clear enough that you banked? | Clear / Too weak / Didn't look | bank burst, reduced |
| 2 (only if reaching 10 was not "about right") | You tried the addresses that give the heart back at 8, at 12 and at 15. Which number should it be? | 8 / 10 / 12 / 15 | A1 |

Before call 2 the agent hands `<A>/web_debug/index.html?hp=2&tune=bank_heal_min:8`, `:12` and `:15`, and says what a number over 10 costs: a flare spends half the chain, so from a full chain of 20 it leaves 10, and at 12 or 15 a flare then always costs the heart.

**Round 3: being hit, and hitting.** Debug page.

1. Open `<A>/web_debug/index.html?room=spikes`. Walk right off the ledge into the spikes on the floor, and walk into the crawler on the ledge below the start: watch the diver each time you are hurt.
2. The same address with `&set=reduce_flashing:true` at its end.
3. Open `<A>/web_debug/index.html?room=hit_row&chain=15` (page A) and bounce along the rows of floating things (X in the air above one). Then `<A>/web_debug_b/index.html?room=hit_row&chain=15` (page B: the same room; the camera kicks harder and the diver stretches more on a bounce).

| Call | Ask | Options | Answers |
|---|---|---|---|
| 1 | When you are hurt, the diver turns white for an instant. Is it clear that you were hit? | Clear / Could be stronger / Easy to miss | hit flash |
| 1 | After a hit the diver blinks for about half a second and cannot be hurt. Did you notice the blinking? | Clearly / Barely / No | ledger: the blink is one short dark run |
| 1 | With "reduce flashing" on, the diver dims for a moment instead of turning white. Clear enough? | Clear / Too weak / Didn't look | hit flash, reduced |
| 1 | Two pages show the same room of floating things. Page A is the game as it is; on page B (the address with web_debug_b) the camera kicks harder on every bounce. Which kick do you want? | A's / B's / Stronger than B's / Can't tell them apart | ledger: the pogo shake |
| 2 | On page B (the address with web_debug_b) the diver also stretches more on every bounce than on page A. Which stretch do you want? | A's / B's / Can't see either | ledger: the pogo squash |
| 2 | With many hits in a row, in the rows of floating things, did the flashing on screen ever bother you? | No / A little / Yes | ledger: the cap is held effect by effect |
| 2 | Each flashing effect is held to 3 a second by itself. Together (sparks, the white flash, the blinking) they reached `<N>` in the busiest second measured. Should they be limited together? | Leave it as it is / Limit them together | same |

`<N>` is Task 6's measurement (changes of brightness per effect in the busiest second, on the bot's line and in `hit_row`); the record carries the numbers.

**Round 4: the eye at the edge, and the ember pile.** Debug page, the two spot rooms (D5). You have one heart in them.

1. Open `<A>/web_debug/index.html?room=cp2_eye&chain=9&hp=1`. Hold →: you walk off the ledge and land (the red frame may flash while you fall), and a low wall stops you. Jump over it (hold Z): you land in spikes and die.
2. When you wake up on the ledge, do not move. Look at the bottom right corner of the play area for a small red eye.
3. Walk off the ledge again and go right. Stop before the glowing pile and watch the floor beside it for a moment; then touch the pile. The low wall keeps you out of the spikes.
4. Open `<A>/web_debug/index.html?room=cp2_side&chain=9&hp=1` and do the same (right to the low wall, jump over it, die). When you wake, stand still: the eye is now at the right edge, half way up. Then walk to the pile.
5. The same address with `&tune=cache_radius:120` at its end, then with `&tune=cache_radius:160`: the pile's glow is wider. Each time, count the eyes at the right edge when you wake up.

| Call | Ask | Options | Answers |
|---|---|---|---|
| 1 | The small red eye at the edge of the play area: did you see it without searching? | Saw it at once / Only after searching / Never saw it | ledger: the edge eye was not noticed |
| 1 | Is the small red eye big and bright enough, also where it stands over the wall's bricks? | Clear / Too small / Too faint / Too small and too faint | same; the eye on the bricks; D4 (the eye's drawing) |
| 1 | The eye at the edge shows half-open at once and fully open a third of a second later. Does that warning come in time? | In time / Too late / Can't say | ledger: the stir step; the cue's 21-tick step |
| 1 | In the first room the eye sat in the bottom corner, because the thing was below you; in the second it sat at the side, level with the thing. Is that the right place for it? | Right / The corner is confusing / It should be elsewhere | ledger: the edge eye; DESIGN `edge-cue-margin` |
| 2 | Did the whole run work: you die, the card says what you lost, you wake up, the pile glows where you died, you touch it and the embers are back? | All worked / Something did not | AC 11 (J3) |
| 2 | When you went for the pile, the thing beside it came out and went to the pile, not to you. That made getting the pile back… | Risky in a good way / Too safe: it never came for me / Unfair / I did not see it come out | J3; ledger: a cache is a decoy that never burns out |
| 2 | How wide should the pile's glow be? A wider glow wakes more of the things in the walls: you counted one, two and three eyes. | As now / Wider (the address with 120) / Much wider (the address with 160) / It should work differently | A8 |

"It should work differently" (a pull that fades, or one that grows with the amount) is a follow-up experiment, GDD first, not a number.

**Round 5: the red frame and the ways out.** Debug page. The steps below are the plan; Task 6 tries them and writes the route as it plays (the fall passes floating things at rows 16 and 26, and a touch breaks the chain: no eye opens then).

1. Open `<A>/web_debug/index.html?room=m1_shaft&chain=15`. Step off the ledge (the big number is 15) and fall to the first eye, in the left wall about a screen and a half down.
2. When the eye opens, hang on a wall (hold Z against it) and watch the small bar beside the diver and the thin bar in the right side bar.
3. Again from the top: when the eye opens, tap V.
4. Again from the top: when the eye opens, land at once.
5. Open `<A>/web_debug/index.html?room=perf_worst&chain=15`: several eyes open at nearly the same time.

| Call | Ask | Options | Answers |
|---|---|---|---|
| 1 | When an eye opened in the wall, a thin red frame showed around both side bars. Did you see it, and was it clear that it warns you? | Saw it, clear / Saw it, unclear / Did not see it | AC 11 (J2); D8 |
| 1 | Which ways out worked for you when an eye opened? (several) | Hanging on a wall hid me / The flare pulled it away / Landing kept my embers / None of them | AC 11 (J2) |
| 1 | When you get away at once, the red frame around the side bars shows only for a moment (0.4 s). Did you notice it then? | Yes / Barely / No | D8; ledger: the frame starts at its peak |
| 1 | With several eyes opening one after another, the red frame stays on as one frame instead of blinking for each. Is that right? | Fine / Change it / Didn't see it | D8 (the overlap) |
| 2 | Did the red frame ever show with nothing coming, or did something reach you from off screen with no warning? | Neither / A false alarm / Reached with no warning / Both | ledger: a hunt off screen has no cue; the play rect one tick late |
| 2 | You kept these in December, before the colours changed. Change any now? (several) | Nothing, keep all / The big number's sizes and its hop / The landing's sparks, text and flying embers / The two bars that show how long you can hang on | D1, bank burst, D3 |
| 3 (only if round 1 said "too easy") | You tried two addresses where the things in the wall are faster. Which speed should they have? | As now / Faster (the first address) / Much faster (the second address) | ledger: lurkers "way too easy to dodge" |

Before call 3 the agent hands `<A>/web_debug/index.html?tune=lurker_hunt_speed:120&tune=lurker_hunt_accel:300` and `…:150…:450`, each only if Task 6's run of the lurker guarantees passed with it.

**Round 6: the look.** The picture page `<A>/sheet/` and the game. The page shows six pictures, numbered: 1 the whole screen at a large size (`hud_violet_x3.png`: both side bars, the lantern at the bottom left); 2 the same at Steam Deck size (`hud_violet_x2.png`), judged the way Story 1.18's Task 9 says: zoomed until it is 11.3 cm wide, from 30 to 40 cm; 3 the red frame at its strongest (`hud_alert_violet_x3.png`); 4 the red frame at its weakest (`hud_alert_dim_violet_x3.png`); 5 the big number at four sizes (`hud_chain_violet_x3.png`); 6 the two other colour zones at Deck size (`hud_dusk_x2.png`, `hud_umber_x2.png`: rooms that do not exist yet).

| Call | Ask | Options | Answers |
|---|---|---|---|
| 1 | You called the side bars "very basic" twice. What is it about? (several) | The small icons / The numbers and the meter / No decoration, only flat lines / Nothing, it is fine for now | ledger: "very basic UI" |
| 1 | The small drawings in the side bars: the hearts, the two joined links over the big number, the ember dots, the lantern. Change any? (several) | Nothing, keep all / The hearts or the joined links / The ember dots / The lantern | D4 (the kept ones confirmed once, the two never asked) |
| 1 | The two ember numbers on the left have no small heading picture above them. Add one? | No, fine as it is / Yes, add one | D4 |
| 1 | The lantern at the bottom left shows for one second each time the game saves. Is that right? | Right / Longer / Somewhere else / I never noticed it | D11 |
| 2 | The darkness of the game, with everything in: | Right / Still too dark / Too bright | ledger: the game is too dark |
| 2 | At Steam Deck size (picture 2, zoomed until it is 11.3 cm wide, from 30 to 40 cm): can you read the small numbers and see the small drawings? | Easily / With effort / No | ledger: the new palettes at Deck size |
| 2 | Picture 4 shows the red frame around the side bars at its weakest moment, picture 3 at its strongest. At its weakest, is it still clearly a red line? | Clear / Weak / Looks like two colours | ledger: the dim alert frame is two colours |

What "basic" should have instead is asked as a follow-up in free text only if a part is named.

**The verdict** (after the last round played; if sonlm stops early, ask it when the play ends):

| Ask | Options | Answers |
|---|---|---|
| After everything: do hearts, the flare and the lantern posts keep deaths fair? | Yes / Mixed / No | the E1 playtest question |

### The ledger's 21 items

Line numbers are `deferred-work.md`'s today. "Asked" names the round; "agent" means the dev agent decides on evidence and writes the `→ **Closed (Story 1.30): …**` or new-owner line itself, with the reason.

| Item (line) | Route | If the answer asks for more |
|---|---|---|
| The pogo shake is barely visible (199) | asked, round 3 (A against B) | a picked value goes onto `feat/m2-e1`: the const with "was 2.5", `test_tuning`'s M1 row; the `camera_shake` row stays `ONCE`, inside the burst's gate |
| The bot's HP margin on `m1_shaft` (268) | agent: report the bot's line today (Task 1); nothing in play moves a crawler unless sonlm calls one unfair in round 1 | re-own to Story 4.24 (the full-layer bot) if the margin is unchanged and the room stays; never raise `Health.MAX` |
| `smoke_bot` failed once (271) | agent: Task 1's 20 loaded runs, and the count of green full runs since 2026-12-10. The bot already counts physics frames; what runs on real time is `PlayerInput`'s buffers and the hitstop, which are design | close if not seen again; if seen, keep the log here and re-own to Story 4.24 |
| Lurkers are "way too easy to dodge" (278) | asked, round 1 | "too easy": hand the two faster pairs in round 5 (speed / accel 120 / 300 and 150 / 450), each only after `smoke_rooms`' lurker guarantees passed with it on a scratch copy (Task 6; the tests read the tuned speed). The owner line also names the lose-track time (0.6 s): a shorter one makes them easier, a longer one is tried only if the faster pairs are not enough. A picked value is a GDD-first retune (GDD Lurker "95 px/s") |
| The pogo squash is hard to notice (281) | asked, round 3 (A against B) | as the shake: `smoke_burst`'s `SQUASH` and `smoke_health`'s floor follow |
| The stir step, 0.35 s (307) | asked, round 4 (clear and in time) | "too late": a new value changes the GDD's Stirs line, `Spec.STIR_STEP` and the const together and stays at or over 1/3 s |
| A cache is a decoy that never burns out (346) | asked, round 4 | a fixed number is this story's; fading or scaling is a follow-up experiment |
| The cap is held effect by effect (391) | asked, round 3, after the agent's measurement | "together": widen `Fx.BURST_GAP_TICKS` or count the burst in `flash_cap_sim()`; small enough for this story only if `smoke_bot`'s gap rule still passes |
| A slash's sparks silencing a pogo's burst is not a test case (393) | agent: add the case to `smoke_burst` if the gate is touched by the item above, else close as covered by the shared gate | none |
| The chain economy was set for one link per crawler (398) | asked, round 2 | GDD numbers first |
| The invulnerability blink is one short dark run (414) | asked, round 3 | "easy to miss": a follow-up (a longer invulnerability is a GDD change, `Spec.INVULN_S`); a changed lit share is small |
| The HUD reads as "very basic UI" (431) | asked, round 6 | a restyle is a DESIGN change first and belongs to Story 7.8 (FR80): record what sonlm names and re-own |
| A lurker that hunts off screen has no edge cue (437) | asked, round 5 | "reached with no warning": a follow-up story (a hunting picture is a new HUD state) |
| A lurker reads the play rect one tick late (441) | agent: Task 4's run makes a spike return at 2 HP in `cp2_eye` and reads the red frame (D5: none, the return moves the diver 1 px). A false alert needs a return that moves the view far while a lurker senses a light, which no room of the kit makes. Round 5 still asks for a false alarm | none seen: re-own to Story 4.13 (the first play of real rooms with spikes) with that reason |
| The alert frame starts at its peak (443) | asked, round 5 | "barely" or "no": raise `ALERT_DIM` or hold the frame solid for its first ticks, DESIGN's alert row first |
| The game is too dark (445) | asked, round 6 | a new default is a GDD-first change on its own commit, with `SaveStore.SETTINGS_VERSION` |
| The edge eye was not noticed in play (452) | asked, round 4 | not noticed in the spot either: a bigger eye or a longer glow, sheet first; small only if it is a grid or a token |
| The new palettes at Deck size (461) | asked, round 6 | "no": the Label role's colour, by the rule in DESIGN, never typed by hand |
| The edge cue's 21-tick step holds back a due cue (470) | asked, round 4 ("in time / too late"), with the agent's measurement: in the spot the eye is drawn from the tick the diver wakes (D5), and the late eye needs a view that bobs over the lurker, which a diver that stands still cannot make | "too late": hold only the hide, DESIGN's edge cue row first. Not seen: close with that finding (by design the wait is under 21 ticks and touches no damage rule) |
| The dim alert frame is two colours (476) | asked, round 6 (the picture) | "weak" or "two colours": raise `ALERT_DIM` or draw the dim frame as one opaque colour, DESIGN first |
| The edge eye is under the shape floor on the bricks (491) | asked, round 4 (second question) | "too small or faint": a dark backing behind the eye, DESIGN's edge cue row first, with a contrast check against the brick |

An item that sonlm's answer settles is closed with sonlm's words. An item not reached because sonlm stopped early keeps Story 1.30 as its owner only while this story is open; at close-out it is re-owned with the reason.

### Commands and links

- **Tunnel and copy lines:** the memory note "Laptop build-look commands" has the working forms (the chained tunnel through the jump server; the Windows copy). `docs/build.md` → "Playing builds on the laptop" has the background. Fill in build A's version; do not retype an address from an old story.
- **Server side, before the hand-over:** `export PATH=$HOME/.nvm/versions/node/v24.22.3/bin:$PATH`, then `tools/export.sh`. To drive the build: `BUILD_DIR=<abs build A> PORT=8062 node tools/web_smoke/serve.js` and Playwright from `tools/web_smoke/node_modules/@playwright/test`.
- **Pictures:** `xvfb-run -a godot --path game --rendering-driver opengl3 res://tests/runner.tscn -- res://tests/screenshot.gd <abs out dir>`.
- **One test:** from `game/`: `godot --headless --path . res://tests/runner.tscn -- res://tests/<name>.gd`.

### Record template (Task 6)

```markdown
# Playtest: CP2 gate, the kit (Story 1.30)

**Build:** A `<version>` (candidate) · B `<version>` (camera kick 4.5 px, squash (0.65, 1.45) at 8/s; scratch, never merged) · **Dates:** <each session> · **Played by:** sonlm (not blind) · **Machines:** <laptop, exe ×3 / browser ×2>

## Questions

1. Do HP, Flare Toss and lantern anchors keep deaths fair?
2. Does tap against hold on Light feel overwhelming mid-chain?
3. Does an instant mid-air Snuff become a free bank every time an eye opens?
4. The defaults D1, D3, D4, D8, D11, the hit flash and the bank burst: keep or change?
5. The bank-heal threshold (A1) and the Ember Cache glow radius (A8): confirm or retune?
6. Do J2 and J3 play end to end?

## Automated gate

## What was tried before the hand-over (measured in the web debug build)

## Found before the play
<a fault the try-out found, what it was, how it was fixed: the first tick's floor>

## Round 1 … Round 6, the verdict
<one table per round: Question | sonlm's answer, verbatim | Notes (the agent's readings are labelled as such)>

## Answers
<the six questions: yes / no / mixed, or keep / change, with the round that answered each>

## Defaults
<Default | Said before (date, words) | At the gate (date, words) | Keep or change | Done in>

## The two numbers
<Key | Was | Tried | sonlm's choice | GDD line changed | Commit>

## Evidence
<deaths by cause from the save, or sonlm's count; anything sonlm named>

## Ledger
<the 21 items: closed (how) or the new owner (why)>

## Decisions and follow-ups
<what changed in this story; what goes to gds-correct-course>

## Devlog / private build
```

### Project Structure Notes

- New: `_bmad-output/implementation-artifacts/playtests/1-30-cp2-gate-the-kit-playtest.md`; `docs/devlog/cp2.md`; `game/rooms/dev/cp2_eye.txt` and `cp2_side.txt`.
- Changed, before the play: `game/scripts/world/room.gd` (the floor fix) with its tests (`game/tests/smoke_world.gd` and one test that uses the room harness), `game/scripts/dev/dev_tools.gd`, `game/tests/test_dev_args.gd`, `game/tests/smoke_dev_tools.gd`, `game/tests/screenshot.gd`, `docs/development-guide.md`, `docs/rooms.md`, `_bmad-output/project-context.md`, `sprint-status.yaml`.
- Changed, after the play, only where a decision says so: `game/scripts/rules/tuning.gd`, `game/tests/spec.gd` and the tests named in Current state; presentation consts in `world/camera_rig.gd`, `actors/player.gd`, `core/fx.gd`, `ui/hud/*`; the GDD, `DESIGN.md`, `EXPERIENCE.md`, `epics.md`, `game-architecture.md`, `project-context.md`, `docs/component-inventory.md`, `deferred-work.md`, the decision log.
- Not committed: `builds/` (git-ignored: build A, B's copy, the picture page), the scratch scripts, the branch `exp/cp2-feel-b`.
- Room ids are global and `smoke_rooms` validates `rooms/dev/` too; a dev room is never an exit target of a real room. Nothing under `scripts/` outside `dev/` may name a dev room or DevTools (lint `dev_ref`).

### Project Context Rules (that apply here)

- **Headless tests can't judge feel.** Report what sonlm said, in sonlm's words; never "feels better", never a verdict of the agent's.
- **Human gates:** any AC that names sonlm, a playtest or a devlog. HALT and ask; never fill in, assume or mark one done.
- **Every question to sonlm goes through the option picker**, in plain words, each standing on its own; commit offers too.
- **Change a value → the GDD first.** `Tuning` consts keep their `##` unit, intent and "was X". **Never loosen a threshold to pass**; a guarantee is compared with `tests/spec.gd`.
- **Pillar 2 guarantees are not tunable here:** the telegraph never under `Spec.TELEGRAPH_MIN`; landing, Snuff or a cling in time always saves; a predator damages only while the player is its target.
- **Effects:** every flashing, shaking, pulsing or easing effect reads its setting through `Fx`'s gate and has an `Fx.EFFECTS` row; anything a hit plays at the player stays inside the burst's `if loud`; the caps in D9.
- **HUD:** colours only from `Palettes` by role (lint `raw_colour`); a part draws through `shapes()`; nothing in the HUD moves a node or writes `modulate`; a redrawn icon is a grid in `HudArt`, shown to sonlm on a sheet before it is built.
- **Sprites and art:** grids and the pipeline only; never a hand-made PNG.
- **Debug tools** live in `dev/`, are added only in debug builds, and nothing outside `dev/` and `tests/` names them. A bad option is a warning, never an error.
- **Saves:** nothing here changes `SlotState` or the slot format. A DevTools session that changes the play loads and saves no slot.
- **Probe any claim about the engine on 4.7.2** before building on it, and write the result down.
- **Before handing over steps about keys:** run those exact steps with real key events in the real web build; write every condition a step needs; name a thing by where it is on screen.
- **Death lines** are not touched here. A changed line needs sonlm's approval and goes into `strings.csv` and `strings_check.DEATH_TEXTS` together.
- **Every deferred item needs an owner**; the agent assigns it (`→ **Owner: …** — why`), no "(proposed)".
- **Do git yourself**; commit or push only when sonlm says so, with the attribution line. Never commit `.env`.
- **Every run:** `cd game && ./run_tests.sh` → `== ALL GREEN` before calling a change done.

### Previous story intelligence

- **1.29 and its looks (2026-12-22, 2026-12-23).** Two hand-overs went wrong in the same way: steps that were not tried in the real build ("Up, then Z or X" could not close the card), and a line that named a thing loosely ("the hollow ember icons should fill again" was read as the numbers). Both are in the memory note "Hand-over: one list, plain words". This story's Task 6 exists because of them.
- **A key event is not an action press.** `Input.action_press()` presses one action; a real key may carry two (the Up arrow is `move_up` and `jump`). Anything about keys is driven with real key events.
- **The death card** stays 5 s, closes on a fresh Z or X after 0.6 s (after 1.5 s without a pause first), and a test that needs the next life calls `Respawn.skip(world)`. A scripted run in the browser can wait the card out or press X after 1.5 s.
- **1.27's look (2026-12-17):** the edge eye "Did not notice"; the cost stripes "Saw them, unclear" (left to Story 4.10); the whole screen "too dark always" (default now 3). The alert eye in the right side bar was removed that day: the alert is the frame alone.
- **1.26's look (2026-12-10):** one list A to H, each answered "k" or "c", worked. Long lists with jargon did not: answers went missing.
- **1.25's looks (2026-12-09, 2026-12-10):** sonlm's taste for the side bars: nothing disappears, idle motion stays tiny, 8 px is unreadable at Deck size, an icon that can be read as a digit will be.
- **The palettes changed on 2026-12-21** (teal at the top down to clear blue; kept 2026-12-22). Every earlier look at the HUD was on the old violet.
- **1.15 (the CP1 gate)** is the pattern for the record and the devlog. Its commands name an old server path; do not copy them.
- **Experiments since 1.24** that the kit carries: "Down in the air means down" (fast fall 270 px/s), the hit burst's rate cap, crawlers take two hits with a link per hit (the bot's best chain went from 8 to 20, the cap).

### Git intelligence

```
b4b0b39 docs: story 1.29, sonlm's look at the new closing rule: "It work normally now"
c0c995c docs: story 1.29, the look after the code review: the closing rule gets an end at 1.5 s
336c0cf fix: the death card takes a fresh Jump or Attack from 1.5 s on with no pause first (story 1.29, sonlm's look)
0db1b9b docs: story 1.29 code review, done: 2 decisions, 14 patches, 2 deferred
71dc403 fix: story 1.29 code review, the ember icons keep one clock and the Up arrow no longer closes the death card
```

The pattern in this repo: a `feat:` or `fix:` commit for code with its tests, a `docs:` commit for the story record and the planning documents, each asked for through the picker.

### Latest tech notes (Godot 4.7.2; no new library)

- Nothing here needs a new engine feature. `--tune` is plain GDScript in `dev/`; the floor fix is one call of `TileMapLayer.update_internals()`.
- Probed on 4.7.2 for this story (2026-12-23): a `TileMapLayer` added to the tree has no collision until its batched update runs, and at a real start the first physics tick comes first (a body on its floor: `test_move` 2 px down is not blocked in the call that added the room; blocked with `update_internals()` called in the room's `_ready()`). `Array[Dictionary] + Array[Dictionary]` stays typed, and an untyped array handed to a typed parameter is a script error.
- Probed earlier on 4.7.2 and still true: a key event sent with `Input.parse_input_event()` reaches the game 1 physics tick later (3 to 7 after a slow frame); `Input.action_press()` is "just pressed" on the tick after the one it is made in; a node spawned inside a physics tick first ticks on the next one; an `Area2D` lists a teleported body two physics frames later.
- Probed the same day: `String.is_valid_float()` is true for `1e999`, `1e-400`, `1.`, `.5`, `+3` and a 20-digit number, and false for `inf`, `nan`, `0x10`, a leading or trailing space and `1,5`. `to_float("1e999")` prints an engine `WARNING: Exponent too high` (a warning, so the runner passes) and returns `inf`; `to_float()` of an invalid text returns its leading number or 0 with no message. So `--tune`'s parser checks the characters itself and never hands `to_float()` an exponent.

### Cross-story context

- **1.31–1.39 (CP3):** the UI kit, menus, Options, the gamepad, the slot picker. A change to a default made here is "fixed before CP3".
- **1.40:** reviews D2, D5–D7, D9, D10, D12–D15 in the CP3 build.
- **1.41:** closes E1 and needs this record and CP3's in `playtests/`.
- **E2 (the Weaver prototype)** builds on the kit: a "no" here, or a "yes" on Snuff, is a fix story before 2.1.
- **3.4:** the stir's sound, the edge eye's partner; nothing here judges sound.
- **4.10:** teaches the flare and the cost stripes. **4.13:** the first play of real rooms. **4.24:** the full-layer bot. **7.4:** the large HUD. **7.8:** HUD polish (FR80). **7.14:** the Steam Deck pass on a real Deck.

### References

- `_bmad-output/planning-artifacts/epics.md` → Story 1.30 (l.2109–2135); rules for every epic (l.1246–1251); story types, human gates, tune after play, playtest records (l.1255–1260); Epic 1 checkpoints and question (l.1272–1276); UX-DR106, UX-DR107 (l.832–849); UX-DR125, UX-DR126 (l.923–931); Story 1.40 (l.2358).
- GDD (`planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/gdd.md`) → Healing (l.204), Stirs (l.210), Ember Cache glow (l.530), the epic table (l.721), Risks: Snuff weakens greed (l.783), the assumption index (l.818–826); `decision-log.md` beside it for every look named above.
- UX (`planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/`) → `EXPERIENCE.md`: J2 and J3 (l.383–410), reduce flashing's table and the hit flash note (l.289–300), E1 defaults to review (l.493–512), O20 (l.571); `DESIGN.md`: the tag lines listed above.
- `_bmad-output/game-architecture.md` → State Management, DevTools (AR54), Lighting, the death flow.
- `_bmad-output/implementation-artifacts/deferred-work.md` → the 21 items, at the lines in the table above.
- `_bmad-output/implementation-artifacts/1-15-cp1-gate-feel-check-and-performance-verdict.md` and `playtests/1-15-cp1-gate-feel-check-and-performance-verdict.md` (the pattern); `1-25-…`, `1-26-…`, `1-27-…`, `1-29-…` (the looks); `m1-playtest-findings.md` (what M1 found: the chain is tempting once it pays, deaths are fair once the escape works, pogo feel "not yet great; revisit with audio").
- `docs/rooms.md` (the legend, the in-wall lurker rule, the validator's errors), `docs/build.md`, `docs/development-guide.md` (the lint table, DevTools), `docs/devlog/cp1.md`.

## Dev Agent Record

### Agent Model Used

Claude Fable 5.2 (`claude-fable-5-2`), effort max, one session on 2026-12-23 (story creation, validation and Tasks 1 to 6).

### Debug Log References

Scratch only, outside the repo. The scripts are kept in `builds/cp2-tryout/` (git-ignored; its `README.txt` lists them), their outputs were in the session's scratchpad, and everything the story needs from them is written into the record `playtests/1-30-cp2-gate-the-kit-playtest.md`:

- Full suite runs: the baseline on a clean worktree of `b4b0b39` (4425 `ok`), and on snapshots of the working tree after Task 2 (4429), Tasks 3 and 4 (4526), Task 5 (4526) and Task 6 (4526): each `== ALL GREEN (45 tests)`, 0 `FAIL`.
- `smoke_bot` 20 at once, each with its own `XDG_DATA_HOME`: 20 of 20 `SMOKE PASS`.
- Headless scratch scripts on the real `World` scene (loaded through `tests/runner.tscn` by absolute path): the two spot rooms (`SPOT PASS`), round 5's route and the faster-lurker candidates (`ROUTE PASS`), the busiest second (`BUSY PASS` per case), round 1's lantern post and pile (`POSTS PASS`).
- Playwright scripts against the served build, real key events, the canvas read per frame: rounds 1 to 5 (`STEPS PASS` where a script checks), the `?tune=` addresses, page A against a scratch page B.
- `tools/export.sh` from the working tree: `== BUILD OK builds/20261223-b4b0b39-dirty` (try-out only).
- `tests/screenshot.gd` under `xvfb-run`: `PASS`, 51 pictures. Its one `ERROR: Condition "status < 0"` line is the ALSA audio driver under xvfb (no sound device), not the tool.

### Completion Notes List

**Tasks 1 to 6 are done (the agent's part before the play).** Task 7's commit question went to sonlm through the picker on 2026-12-23; the answer, verbatim: "Commit and push (Recommended)". The option said: three commits on `feat/m2-e1` and a push, one more notes commit with the build's test numbers after the build, also pushed, and one local-only branch for the comparison page, never pushed or merged.

- **Task 1, the baseline.** Clean `b4b0b39`: ALL GREEN, 4425 `ok`. The bot on `m1_shaft`: `frame 2462, best 20, exit down, y=105, hp 3/4`, closest two pogo hits 0.800 s over 38. Twenty loaded runs: 20 of 20 pass with the same result (end frame 2461 to 2465; closest gap 0.800 s on 17, 0.783 s on 3).
- **Task 2, a fresh start stands on its floor.** `Room._ready()` forces the `TileMapLayer`'s batched update (`walls.update_internals()`). Red first: `smoke_world` (World's first build and a swap) and `smoke_moves` (`test_solid_at_every_build()`, a room built by the harness) said "not blocked"; green with the call. In the real web debug build `?room=m1_shaft&chain=10&hp=2` now starts with two hearts and the chain at 0, and Z lands a chain of 10 (before: three hearts, 0 and 55 embers on the first picture). `project-context.md` has the rule.
- **Task 3, `--tune=<key>:<value>`.** Pure statics `tune_value_of()`, `is_plain_number()` and `tune_values()` in `dev_tools.gd`; the `tune` row after `set`; `_apply_tune()` hands `Game.tuning.apply_gear()` typed arrays with one `set` row per key under `DevTools.TUNE_ID`. A bad key or value is one warning and the game starts; a key given twice keeps the last with one warning; the session loads and saves no slot. `test_dev_args` (the parser and its three pins), `smoke_dev_tools` (applied before the first room, the slot detached, a tuned `cache_radius` is the cache's radius, a tuned `bank_heal_min` moves the heal) and `smoke_dev_boot` (a tuned number outlives the boot) hold it. Nothing under `rules/` changed. One item deferred: the day gear rebuilds `Game.tuning`, the tuned rows must go in with it (ledger, owner Story 5.10).
- **Task 4, the spot rooms.** `rooms/dev/cp2_eye.txt` (22 × 23; the lurker below the view, the eye in the bottom right corner) and `cp2_side.txt` (32 × 17; three lurkers in the right wall, the eye at the right edge). On the real `World` with the addresses' own options: the eye is drawn on 360 of 360 ticks of standing in both rooms, half-open from tick 0 and open from tick 21; `cp2_side` shows one, two and three eyes at 80, 120 and 160. `smoke_rooms` validates both files.
  - **A correction to Dev Notes D5:** a spike touch at 2 HP puts the diver back 64 px away in both final layouts (D5 says 1 px, measured on a first layout). The finding it supports is unchanged: the view moved 0 px, the red frame showed on 0 of the next 120 ticks and no lurker telegraphed.
- **Task 5, the picture.** `tests/screenshot.gd` writes `hud_alert_dim_<zone>_x2.png` / `_x3.png`: the real World's telegraph view on the tick the frame's own alpha is `Fx.ALERT_DIM`. The docs' lists of the tool's pictures name it.
- **Task 6, the try-out.** Every round's steps ran in the real web build with real key events; what was measured is in the record under "What was tried before the hand-over".
  - **Five steps did not do what their line in Dev Notes → The rounds says.** Dev Notes are not the dev agent's to edit, so the record's section "The steps as handed over" is the wording that is used, and it replaces the round steps above wherever they differ: round 3 step 1 (holding → from the start flies into the spikes and they put the diver back on the start ledge: the crawler comes first, then a walk into the spikes); round 4 steps 1 and 3 (→ and Z together get over the low wall; let go of → as the second fall starts, or the pile is taken before the lurker has come out); round 5 steps 1 and 4 (the fall must be steered to the left wall, straight down a hoverer breaks the chain and no eye opens; "land at once" is not possible there, doing nothing lands in time). Round 5 has four steps now.
  - **Round 3's `<N>` is 5** (three bursts, the white flash and the blink's dark run in one second, made by hammering X and touching a hoverer in the shaft), and 3 on the bot's own line and in `hit_row`. No single effect passed its own cap in any run.
  - **The lurker candidates** 120 / 300 and 150 / 450, and a lose-track time of 0.8 s, pass `smoke_rooms`' lurker guarantees with each set as the `Tuning` consts on a scratch copy; 1.0 s sits exactly on M1's bound.
  - **Round 1's steps 3 and 4** were tried on the debug page with `?chain=9` (the real game has no quick way to embers): the first lantern post is lit by landing on it and is where the diver wakes; the pile lies where the diver last stood and is taken by a touch. Seen on the way: a crawler pushes a diver that stands still about 7 px with every hit and can push it off its floor's end; and with `?chain=` every life pays the chain again, so its embers reach the carried number by themselves (in the spot rooms too: 90 after the pile is fetched).
  - **Page B against page A** was measured on a scratch copy with only the two numbers changed: the wall's edge stands off its place by up to 2 px on 25 of 229 frames on B, by 1 px on 6 of 234 on A; the diver's narrowest width on a bounce is 6 px on B and 7 px on A. Task 7 measures the page that is handed over.
  - **No fault of the game** was found by the try-out beyond Task 2's.
- **Task 7, the builds that are handed over.**
  - **Build A is `builds/20261223-722e07e`**, exported from the clean tree at `722e07e` after the gate: `== ALL GREEN (45 tests)`, 4526 `ok`, 0 `FAIL`; `== BUILD OK …, web download 11.1 MB (gzip; raw 40.9 MB), …, 122 s`; web smoke `7 passed`. Pushed to `origin/feat/m2-e1` before the export.
  - **Page B** is `builds/20261223-722e07e/web_debug_b/`, the debug page of `builds/20261223-45e09e1`, exported from the local branch `exp/cp2-feel-b` (`45e09e1`): `CameraRig.POGO_SHAKE` 4.5, the pogo stretch `Vector2(0.65, 1.45)` and its ease at 8/s, and nothing else (three lines of two files). The branch is not pushed and not merged, and the suite is not held on it.
  - **The picture page** is `builds/20261223-722e07e/sheet/` (`index.html` and seven pictures written by `tests/screenshot.gd` on `722e07e`): nearest-neighbour scaling, a slider for the width of the two Deck-size pictures, the 11.3 cm note from Story 1.18's Task 9. It loads through the build server (`SHEET PASS`).
  - **Every step script ran again on build A and page B**; the record has both versions ("Build A and page B: the same steps again", and the second line of each cell in round 3's A/B table). All rounds pass on build A.
  - **Two of the scripts were wrong and were corrected, not the game.** Round 2's read the helper's per-frame rows in an older shape (it printed a meter of 0 and no heart time; its end states were right). Round 1's lantern-post script (a) lost its diver in its first run on build A, pushed off the floor's end by the crawler, the case the try-out saw in two of fifteen runs, and (b) could not tell the pile's embers from a second death, since both change the lower number. Its route now lands well inside the floor and it reads the hearts with every change of the number: five of five runs pass, and four end pictures show the number at 90. In 23 of 24 runs on build A the diver woke at the lantern post with four hearts (the 24th is the lost diver).
  - **The standing subtask** ("a later fix means a new commit and a new build folder…") has nothing to do today; its recipe is in the record ("The builds on the laptop" → "If a fix lands during the play") and it is followed at every later fix.
  - **Round 1's wording gained four conditions** found while preparing the hand-over (the record's "The steps as handed over" has them): a death wakes the diver at the lowest post touched since the last rest (`World.offer_respawn()`: only a lower row replaces the point); the rest comes last, because it is the only save in this build and D11 reads the save; on the Windows exe an older save may start the diver on the station, so the station is named by its look and place, not by steps from the start; and an eye opens only with the big number at 4 or more (`Sensing.NOTICE_MIN_RADIUS` 80 px is the light of 4 links), which the real game, with no `?chain=`, reaches only by bouncing.
- **Task 8, round 1 (sonlm's play, 2026-12-23).** Handed over with the lines for the laptop and five lettered steps. sonlm answered "go"; the agent read that as "played, ask" and checked it with the first question. Played in the browser, so there is no save text: the deaths were asked (D11): "3 to 5", most by "Things from the wall". The seven answers, each the option picked: "Always mine", "Once or twice", "Kept falling past it", "No, each has its use", "Too easy", "Easy, nothing in the way", "Still a bit boring". They are in the record word for word. What follows from them: no Snuff fix story (AC 8); round 5 hands out the faster-lurker addresses and asks its last question; "Still a bit boring" is a follow-up for the close-out (AC 12, AC 16), not a change in this story.
- **Task 9, round 2 (sonlm's play, 2026-12-23).** Reaching 10 is "Too easy", embers pile up "Too fast", the landing with reduce flashing is "Clear". The heart-number links (12 and 15) were handed out; the answer, typed: "Highest. Also in hard mode. It will not give back". Asked back, each with options: the number is "20, the full chain"; on Hard a landed chain never gives a heart back ("Yes, never on Hard"); that rule is a "Follow-up after the playtest (Recommended)". So Task 15 sets `bank_heal_min` to 20 (the GDD first; `smoke_flare`'s `test_no_bank_heal` needs its rewrite, since 2 × the number is over the cap), and the Hard rule and "embers too fast" go to the close-out. sonlm has not played at 20 yet: the link was offered with round 3, and the second look (Task 16) shows it in a build.
- **Task 10, round 3 (sonlm's play, 2026-12-23).** The white flash when hurt: typed, "Could be stronger with sound effect"; asked back: "A sound and a stronger flash". The blink: "Clearly". The dim under reduce flashing: "Clear". The camera kick: "Stronger than B's". The stretch: "Can't see either". The flashing with many hits: "No"; one limit for all: "Leave it as it is". So three things need a version sonlm has seen before Task 15 can apply a value: a kick over 4.5 px, a stronger hurt flash, and a stretch that can be seen at all. The hurt sound is Epic 3's.
- **Pages C and D (built while round 4 was played).** Round 3 left three things that need a version sonlm has seen, so two more scratch pages stand beside page A: C (kick 7 px, stretch (0.55, 1.6) at 6/s, the white diver for 8 ticks) and D (kick 10 px, stretch (0.45, 1.8) at 4/s, 8 ticks, and a hurt also freezes the game and kicks the camera). They come from a scratch worktree at `722e07e` with uncommitted edits, through `tools/export.sh` (`BUILD OK` twice, the web check `7 passed` on each); nothing was committed and no branch was made. Measured before the hand-over, in the record: the wall stood off by up to 5 px (C) and 9 px (D) against 1 px (A) and 3 px (B); the white diver on 2 drawn frames against 1; on D one hurt sets the camera's shake to 10.0 and the time scale to 0.05 (headless probe; `bind(x).unbind(2)` on a two-argument signal probed on 4.7.2).
- **Task 11, round 4 (sonlm's play, 2026-12-23).** The small red eye at the edge: "Never saw it", told where to look; "Too small and too faint"; in time: "Can't say"; its place: "It should be elsewhere", asked back: "In the side bar, big". The agent looked at its own run's pictures before asking on: the eye is drawn, 7 × 5 px of the view. The whole death-and-pile run: "All worked". The pile with a thing beside it: "Too safe". The glow's width: "As now", so `cache_radius` stays 80. Two follow-ups for the close-out: the off-screen warning as a big eye in the side bar, and a pile that is too safe to take back.
- **Correction, 2026-12-23, 16:2x: rounds 1 to 4 were not played, and Tasks 8 to 11 are unticked again.** After round 4 the agent found a page server started at 16:14:38, one minute after sonlm's "done", serving `builds/20261222-dd0f008-dirty`, and no tunnel session in the server's login list (`last`) between 02:04 and 16:14. Asked how the rounds were played, sonlm picked "I did not really play" ("I answered from what I remember of the game."); what got in the way: "I know the game already"; what now: "Later" ("I stop here and keep everything ready. Nothing is changed in the game. You tell me when you want to play."). So the four notes above ("Task 8" to "Task 11") describe answers from memory, not a play: none closes a gate, the consequences drawn in them do not hold, and nothing is applied (`bank_heal_min` stays 10, `cache_radius` 80, no default changes). The record says so in "What happened on 2026-12-23" and beside every affected row. The agent's mistake: it took "go", "ok", "Done" and "done" as "played", ticked sonlm's tasks, and twice saw no page server without asking. From now on it checks the login list and the running server's `BUILD_DIR` before a round's questions.
- **The design talk (2026-12-23, after the correction; outside this story's tasks, kept in the record's section of that name).** sonlm: "It feels too easy and simple to play" (nothing threatens, too few things to do, the shaft always the same, nothing to gain or lose, "No stress"), and the normal game should be "Harder than that" (than Hollow Knight). Sixteen ideas were shown with the games they come from; sonlm picked "Can't outrun it" and "All" of the other three groups, to be tried in stages, and "Stage 1 now". Stage 1 is numbers only on build A's unchanged web debug page (`?hp=2`, the hunt at 330 px/s with accel 900, `bank_heal_min` 20; a second address at 450 and 1500): measured headless (`ROUTE PASS`) and in the real page (`STEPS PASS`, `LINKS PASS`): a diver who keeps falling past the first eye is caught 1.6 s after the red frame and dies, and falling fast to the ledge, hanging on, going dark and a flare all still save it. No file under `game/` changed, no test ran with these numbers, nothing is kept: a kept change is GDD first and goes through `gds-correct-course`.
- **Stage 1 was played, and the hard room is the next try (2026-12-24; outside this story's tasks, in the record under "The design talk").** The play was checked on the server before any question: a new tunnel at 09:55:28 on `builds/20261223-722e07e`, two openings of the game page, `hard2.html` first read at 09:57:45. sonlm: "Still pretty easy even on hard2"; by picker: caught "Once or twice"; at the red frame "Drop fast with ↓, Go dark or flare (V)"; why it is still easy: "I always get away, Getting away is free, Nothing comes at me, I know the shaft by heart", and typed: "No stakes, also no special moveset by enemies that make the game interesting. Even with basic moveset, a combination attack is more dangerous"; next: "A hard room (Recommended)". The room is one dev room file, `hard_1`, built outside the repository on the game as committed (`3eee262`) and opened by `http://localhost:8060/room1.html`: four spike pits, one under the other, with a wake-up post before the second, third and fourth and the Lift Station at the end; nothing in it can be killed; no rule and no code changed. A test diver in the real `World` crosses it in real time (21.0 s, no death), comes back at the right post after a death at each problem, and dies at every problem when it plays without the room's technique; the slack of each key press is in the record. The page passed its check with real keys in a browser.
  - **The link gives one heart, not the two the option promised.** With two, a walk off a ledge into a pit took both: the return to "safe ground" puts the diver past the ledge's edge and they fall in again (with `--hp=4`: dead in 2.9 s, at three of the room's four start ledges; a fall that starts with a jump costs one heart, as designed). A fault of the game, found by this try-out, not fixed here: `deferred-work.md`, owner E4, beside Story 1.19's two return-rule items.
  - **A second finding is in the ledger (owner E4):** a floater in open air is no hazard to a diver who keeps pressing Attack; it hurts for certain only right under a ceiling. The room's second and third problem were rebuilt on that.
  - **Feel is not judged:** the room needs sonlm's five minutes on the laptop.
- **The look came up (2026-12-24; in the record under "A side question on the look").** sonlm asked whether sprites made in 3D and rendered as pixel art would be better; by picker: "The game looks too plain", "Things barely move", and typed "Feels different compare to normal pixel art" ("Both": this game looks unlike normal pixel art, and the 3D-made look interests them). A try-out sheet: "Later, with the art (Recommended)"; the idea is in the ledger (owner Story 4.6). Nothing was made and no build was looked at. The two complaints are kept for the close-out: the diver is one frame today and its animations are Story 7.9's.
- **The hard room was played (2026-12-24; in the record under "After the play of the hard room").** Checked on the server first: a new tunnel at 17:32:27, the room's page first read at 17:32:33, one opening, "done" before 17:34. sonlm reached the lift station with "1 to 5" deaths, in about a minute. Typed: "Still easy, a bit dull even. More exciting than old. Also this feels more like a platformer and metroid. Can you explain me the differences. Also can you search on reddit and youtube (Looks at video and image)", and on whether this is the kind of hard wanted: "Somewhat but feels like a normal NES, platformer". The agent's reading: neither numbers (stage 1) nor layout (this room) was the lever, and the room used nothing of the game's own (no chain worth keeping, nothing to lose). The explanation and the search sonlm asked for follow outside this story's tasks.
- **The other games were read, and three tries were picked (2026-12-24; in the record under "What the other games do").** Reddit (through archive copies), talks, videos and pictures, on a private page outside the repository. In short: the Metroid half sits between rooms, so one hard room can only feel like a platformer; Downwell's maker dropped the same kind of build for open space and enemies that chase; a loss needs a use to be felt, and embers buy nothing before Epic 5; the bounce targets are drawn in the walls' own blue (ledger, owner Story 4.6). sonlm on what to try next: "The three above", read as enemies that attack together, then the chain as a gamble, then a loop of three rooms. Nothing of it is built yet, and nothing under `game/` changed.
- **The loop gate comes before this story (2026-12-26; `planning-artifacts/sprint-change-proposal-2026-12-26.md`).** Story 1.42 asks "one more bounce, and is it scary?" and needs sonlm's yes on two different days. The rounds here follow it.
- **Still sonlm's:** Tasks 8 to 14, 16 and 17. The play is "Later" (sonlm, 2026-12-23); build A, pages B, C and D, the picture page and every step script stay ready.

### File List

New:

- `_bmad-output/implementation-artifacts/1-30-cp2-gate-the-kit-playtest.md` (this story)
- `_bmad-output/implementation-artifacts/playtests/1-30-cp2-gate-the-kit-playtest.md` (the record)
- `game/rooms/dev/cp2_eye.txt`
- `game/rooms/dev/cp2_side.txt`

Changed:

- `game/scripts/world/room.gd` (`_ready()`: the forced collision update)
- `game/scripts/dev/dev_tools.gd` (`--tune`)
- `game/tests/smoke_world.gd`, `game/tests/smoke_moves.gd` (a room is solid in the call that built it)
- `game/tests/test_dev_args.gd`, `game/tests/smoke_dev_tools.gd`, `game/tests/smoke_dev_boot.gd` (`--tune`)
- `game/tests/screenshot.gd` (the dim alert picture)
- `docs/development-guide.md`, `docs/architecture.md`, `docs/component-inventory.md`, `docs/rooms.md`, `docs/source-tree-analysis.md`
- `_bmad-output/game-architecture.md`, `_bmad-output/project-context.md`
- `_bmad-output/implementation-artifacts/deferred-work.md` (one new item, owner Story 5.10; two from the hard room try-out of 2026-12-24, owner E4; one from sonlm's question on 3D-made pixel art and one on the bounce targets' colour the same day, owner Story 4.6)
- `_bmad-output/implementation-artifacts/sprint-status.yaml` (this story `in-progress`)

Not in the repo: `builds/` (the try-out build and, from Task 7, build A with `web_debug_b/` and `sheet/`; since 2026-12-24 also `room1/` and `room1.html`, the hard room's page), the scratch scripts, the room file `hard_1.txt` and its generator (`builds/cp2-tryout/rooms/`).

## Change Log

- 2026-12-26: this story waits for a new one. sonlm, on the list of gates: "Where is the core gameplay loop. That is the most important ones"; by picker "Yes, put it first (Recommended)", then "Yes, write it in (Recommended)". Story 1.42 (the loop gate) comes first; Tasks 8 to 18 stay as they are and are checked against the new loop before the play. Nine more stages and a wider search of other games were handed over on 2026-12-25 (in the record). Nothing under `game/` changed.
- 2026-12-23: Tasks 1 to 6 done (the agent's part before the play): the baseline; the first tick's floor (`Room._ready()`); DevTools `--tune`; the rooms `cp2_eye` and `cp2_side`; the dim alert picture; every round's steps tried with real keys in the web build and the record created. Five round steps reworded in the record ("The steps as handed over"); D5's spike return is 64 px, not 1 px; round 3's `<N>` is 5.
- 2026-12-23: Task 7 begun. sonlm on the commit question: "Commit and push (Recommended)". Committed as `727178b` (the floor fix), `0cdfc19` (`--tune`, the look rooms, the dim alert picture) and the notes commit that carries this line.
- 2026-12-23: Task 7 done. Gate on `722e07e`: ALL GREEN (45 tests, 4526 `ok`), `BUILD OK builds/20261223-722e07e`. Page B built from the local branch `exp/cp2-feel-b` (`45e09e1`) and copied to `web_debug_b/`; the picture page in `sheet/`; every step script run again on both, the record has the lines. Round 1 is handed over next (Task 8, sonlm's).
- 2026-12-23: Task 8, round 1, played by sonlm in the browser; ten picker answers recorded word for word in the record (three on where and the deaths, seven on the round). Round 2 is handed over next.
- 2026-12-23: Task 9, round 2, played by sonlm. `bank_heal_min` is to be 20, the full chain (sonlm; applied in Task 15). New follow-up: on Hard no heart back from a landed chain (sonlm: after the playtest). Round 3 is handed over next.
- 2026-12-23: Task 10, round 3, played by sonlm on pages A and B. Wanted: a camera kick stronger than B's, a stronger flash when hurt (and a sound, Epic 3's); the stretch was seen on neither page. Round 4 is handed over next.
- 2026-12-23: pages C and D built in a scratch worktree and measured (a stronger camera kick, a bigger stretch, a longer white flash; D also freezes and kicks on a hurt). Task 11, round 4, played by sonlm: the edge eye was never seen (wanted: in the side bar, big), the pile is too safe, `cache_radius` stays 80. The comparison of pages C and D is handed over next, then round 5.
- 2026-12-23: correction. Rounds 1 to 4 were answered from memory and not played (sonlm: "I did not really play"; "I know the game already"); Tasks 8 to 11 unticked, nothing applied. The play is "Later" (sonlm). The record marks every answer of that day as from memory.
- 2026-12-23: the design talk after "It feels too easy and simple to play" (sonlm): sixteen ideas shown, to be tried in stages; stage 1 (numbers only: faster hunters, two hearts, a heart back at 20) measured and handed over as two addresses on build A's page. Nothing under `game/` changed.
- 2026-12-24: stage 1 played (checked on the server first); sonlm: "Still pretty easy even on hard2", and typed what is missing: stakes, and enemies with moves of their own or dangerous together. Next try, sonlm's pick: a hard room. Built as one dev room file outside the repository, measured with a test diver in the real `World` and with real keys on its web debug page, handed over as one address with one heart. Two findings added to `deferred-work.md` (owner E4): a walk off a ledge into a spike pit takes every heart; a floater in open air is no hazard while Attack is hammered. Nothing under `game/` changed.
- 2026-12-24: a side question on the look (sonlm: would sprites made in 3D and rendered as pixel art be better). sonlm: "The game looks too plain", "Things barely move"; a try-out sheet is "Later, with the art". One ledger item (owner Story 4.6); the two complaints are kept for the close-out. Nothing made, no build looked at.
- 2026-12-24: the hard room played (checked on the server first): the lift station reached in about a minute with "1 to 5" deaths. sonlm: "Still easy, a bit dull even. More exciting than old", "feels like a normal NES, platformer"; asked for the differences between a platformer and a Metroid game and for a search on Reddit and YouTube. Nothing applied, no code changed.
- 2026-12-24: the search done and shown on a private page; findings in the record. sonlm's pick for the next try-outs: "The three above" (read as: enemies that attack together, the chain as a gamble, a loop of three rooms, one at a time). One ledger item added (the bounce targets' colour, owner Story 4.6). Nothing under `game/` changed.
- 2026-12-23: Validated by a fresh-context review and by trying steps in the real web debug build, before any dev work. Added: AC 3 and Task 2 (a fresh start has no floor on its first tick, so `--chain` was banked on the start ledge; found in the browser, probed, fixed on a copy); the two rooms' proven layouts in D5 (a low wall before the spikes, three lurkers in `cp2_side` so the `cache_radius` links differ, the eye band corrected to 135–231 px); the try-out on a working build before the commit (Tasks 6 and 7); the questions reworked so each stands on its own, in calls of at most four, with a step that shows each thing asked about; the probed facts for `--tune` (typed arrays, the parser's own number check, the three pins in `test_dev_args`). Corrected: the camera kick is a `ONCE` row, the double-`set` assert is in `apply_gear()`, `health.gd` does not read the heal threshold, the dim frame was on a mock sheet before.
- 2026-12-23: Story created (gds-create-story). Ultimate context engine analysis completed - comprehensive developer guide created. D1–D14 are the story author's calls. No "decide before dev" question was open: the epics give this story none, and what the play needs is asked at the play. The earlier answers in "What sonlm already answered" were collected from the story files, the ledger and the decision log the same day.
