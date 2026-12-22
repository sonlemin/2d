---
baseline_commit: eec7e4ee05c4e7e573eb97d1807f63a8db036825
---

# Story 1.29: Death card and the Field Journal death line

Status: done

**Type:** dev, content · **Epic:** 1, Kit v2: Fair Deaths, Full Move Set · **Checkpoint:** CP2 Kit (1.16–1.30) · **Branch:** `feat/m2-e1`

**Human gates:** Task 6 (sonlm approves every string; **nothing holding a `DEATH_` string is committed before that**) and Task 9 (the laptop look). The agent HALTs at both and never fills in an answer.

## Story

As a player,
I want each death to tell me what killed me and how to avoid it,
so that every death teaches.

## Acceptance Criteria

1. **The card opens at every death.** On the tick the player dies, `ScreenRouter` opens `DeathCard` (`scripts/ui/screens/death_card.gd`). Over `FADE_TICKS` 12 (0.2 s) it fades in whole: the play area (x 60–419, y 0–269) dims to the zone surface at 70%, with the text over it. The gutters are never covered. It closes when the next life spawns. *(Amended at the code review, 2026-12-23: as built since the first laptop look, `ScreenRouter` puts `RespawnReveal` in the card's place on that tick, the circle of light of half a second, and closes that when it has opened.)* [epics 1.29 AC1; FR37, UX-DR81]
2. **The rows.** Centred on x 240 in a 328 px box, 12 px apart, the block centred vertically, each with the 1 px surface outline: the cause LINE in the HP colour, then the TIP, the tier line and the cache-gone line in the LABEL colour. A row that does not apply is left out and the block centres again. Cap tops are in **Numbers**. [UX-DR81, UX-DR82; mock `key-death-card.html`]
3. **The strings.** Each cause in `Health.CAUSES` has `DEATH_<CAUSE>_LINE` and `DEATH_<CAUSE>_TIP`; the keys and drafts are in **The strings**. A death with no cause shows `DEATH_UNKNOWN_LINE` and no tip. Every `DEATH_` row fits 328 px at 8 px, and `test_strings` fails one that does not, so `tools/export.sh` refuses the build. sonlm approves all of them before commit. [epics 1.29 AC2; NR2, NR3, NR8, NR11]
4. **The tier line and the cache-gone line** come from World's death report, never from `Game.slot.difficulty`:
   - Normal, when this death dropped a cache (`carried_cached > 0`): "Embers left below. Once."
   - Hard: "Nothing left below."
   - Easy, and Normal with nothing dropped: no line (D5; sonlm, 2026-12-22).
   - Any tier, when this death destroyed an earlier cache (`cache_destroyed > 0`): the cache-gone line, last. [epics 1.29 AC3 as corrected by sonlm, 2026-11-26; UX-DR82, UX-DR83]
5. **The ember rows count.** On a death the held and carried rows count from what was on screen to their new values over `COUNT_TICKS` 30 (500 ms), and end exactly on them. A row that counted down to 0 because embers were lost then shows its icon as a 1 px outline until the next life. On Easy nothing is outlined. Under reduced motion the values and the outlines show at once. [UX-DR84]
6. **Timing.** Counted in physics ticks from the death, only while the tree is not paused, and the same under any time scale:
   - before tick 36 (0.6 s) nothing skips the card;
   - from tick 36 a **fresh** press of any gameplay action skips it. A button held since the death, or first pressed before tick 36, does nothing until it is released and pressed again; *(Amended at the code review, 2026-12-23: this was the first rule. sonlm changed it at the first laptop look, 2026-12-22: only a fresh Jump or Attack closes the card, once every gameplay button has been up together for 0.4 s (24 ticks), and the arrows never do. Since the code review that holds for the Up arrow too, which is bound to Jump as well: a close press on the tick a move action goes down is not one.)* *(Amended after sonlm's look of 2026-12-23, build `20261223-0db1b9b`: the 0.4 s is asked for only in the card's first 1.5 s. From tick 90 a fresh Jump or Attack closes the card whatever the hands are doing. Keys pressed quickly in a row had never left 0.4 s of quiet, so the card ignored Z and X until it went by itself: "I dont think Z and X close it".)*
   - at tick 300 (5 s; sonlm, 2026-12-22, was about 3 s) it moves on by itself. [UX-DR85 as changed, UX-DR132]
7. **The skip press does not act in the new life:** no jump, swing, dash or rest comes from it. (A button still held afterwards acts as any held button does at a respawn today.)
8. **World owns the wait.** The respawn comes at tick 300 even if no card is open. Everything the respawn does today stays: the Clock cleared, the respawn point, the rebuilt room, `player_spawned` then `room_entered`, the flash and burst gaps carried over. [AR25]
9. **The death log.** Each death with a cause appends `{"cause": <id>, "room": <id>}` to `SlotState.death_log`, oldest first; `deaths` still counts every death. A death with no cause is counted and not logged (D7). The log is saved in the slot, survives a round trip through JSON, and is not a `RESUME_KEYS` key. `Migrations.VERSION` stays 1. [epics 1.29 AC4; AR14, UX-DR86]
10. **Effects are declared.** `Fx.EFFECTS` has rows `death_card` and `ember_count`. No accessibility key is read outside `Fx`. *(Amended at the code review, 2026-12-23: and the row `respawn_reveal`, three in all, since the first laptop look.)* [NFR8, AR57]
11. **The five ledger items this story owns are closed or given a new owner** (**Ledger**), the documents agree with what was built (**Docs to change**), and the full suite is green.

## Tasks / Subtasks

- [x] **Task 1: The death log (AC: 9)**
  - [x] 1.1 `SlotState.record_death(cause: StringName = &"", room_id: StringName = &"")` and `death_log` (**Code shape**). Update the class header, which says the log is "not here yet".
  - [x] 1.2 `to_dict()` / `from_dict()` / `reset()` / `_assign()`. `to_dict()` returns a **deep copy** with Strings.
  - [x] 1.3 `test_state`, `test_saves`, `smoke_dev_boot`, `smoke_dev_tools`: the exact key list and every planted slot JSON (**Tests that change**).
- [x] **Task 2: World owns the wait (AC: 6, 8)**
  - [x] 2.0 Documents first: 5 s instead of about 3 s in all ten places: `epics.md` l.445, 727 (UX-DR85), 843, 1101 (NR11), 2106 (1.29's AC4); `EXPERIENCE.md` l.235, 265, 397; `narrative-design.md` l.596, 682. DESIGN, the GDD and the architecture don't state it.
  - [x] 2.1 `DEATH_LOCK_TICKS`, `DEATH_CARD_TICKS`, `signal player_died(cause, cost)`, `death_ticks()`, `skip_death()`; delete `RESPAWN_DELAY` and the timer (**Code shape**).
  - [x] 2.2 `tests/respawn.gd`, the one helper that skips a death, and every waiting test moved to it. Suite green before Task 3.
- [x] **Task 3: The strings, uncommitted (AC: 3)**
  - [x] 3.1 Add the rows to `game/text/strings.csv`, re-import. Cells with a comma need quotes.
  - [x] 3.2 `StringsCheck.check_death_rows(rows, font)`: every `DEATH_` row ≤ 328 px at size 8, with a firing sample (329 px or more) and a near-miss (328 px or just under). `test_strings` runs it on the real table.
- [x] **Task 4: The card (AC: 1, 2, 4, 6, 7, 10)**
  - [x] 4.1 `scripts/ui/kit/fresh_press.gd` (`FreshPress`), the first file of the UI kit.
  - [x] 4.2 `scripts/ui/screens/death_card.gd` (`DeathCard`).
  - [x] 4.3 `ScreenRouter`: `_world = owner as World`; open on `player_died`, close on `player_spawned`. Update its header, which says no screens exist. *(Amended at the code review, 2026-12-23: as built, on `player_spawned` it opens `RespawnReveal` in a death card's place and closes that on `finished`.)*
  - [x] 4.4 The `death_card` row in `Fx.EFFECTS`.
- [x] **Task 5: The ember count (AC: 5, 10)**
  - [x] 5.1 DESIGN first: the empty ember's grid in Shapes; then `HudArt.EMBER_EMPTY`.
  - [x] 5.2 `HudEmbers.show_death(cost, now)` and `Gutters`' one session-long connection to `World.player_died`; the end of the count and the outlines in `bind_player()`.
  - [x] 5.3 The `ember_count` row in `Fx.EFFECTS`.
- [x] **Task 6: sonlm approves the strings (AC: 3): HALT, human gate**
  - [x] 6.1 Ask as written in **Asking sonlm**. Record questions and answers verbatim in the Completion Notes.
  - [x] 6.2 Apply sonlm's words. If a new line breaks a rule or is not true in the game, say so and ask; never change it silently.
  - [x] 6.3 Only now commit.
- [x] **Task 7: Tests (all ACs)**
  - [x] 7.1 `tests/smoke_death_card.gd` (**New test cases**), and the red-checks listed there.
  - [x] 7.2 `tests/screenshot.gd`: `death_card_<case>_x2.png` and `_x3.png` for Normal dropped, Normal dropped + gone, Easy, Hard and no cause in violet, and the fullest card in dusk and umber.
- [x] **Task 8: Documents, ledger, build (AC: 11)**
  - [x] 8.1 **Docs to change**, **Ledger**.
  - [x] 8.2 Full suite green; `tools/export.sh` → BUILD OK.
- [x] **Task 9: The laptop look: HALT, human gate**
  - [x] 9.1 Ask as written in **Asking sonlm**. Then Status `review`, File List, Change Log, `sprint-status.yaml`.

### Review Findings

Code review 2026-12-22 of `eec7e4e..0b42e15` (52 files, 3,697 diff lines; the tree was clean). **All three layers ran as independent reviewers and all three reported.** The Blind Hunter read the diff alone (scripts, tests and a word-level view of the documents, no project access): 14 findings and 9 things it could not settle from the diff. The Edge Case Hunter traced the scripts and tests against the tree and checked the five commit messages' claims: 7 findings, no deletion finding, no claim finding. The Acceptance Auditor walked AC1 to AC11 against the diff, this file and the planning documents: 8 findings (AC1, 2, 4, 7, 8, 9, 10 met; AC6 met against sonlm's later rule; AC3, AC5 and AC11 partly). The reviewing session read every changed script itself and ran the suite on the committed tree before anything else: `== ALL GREEN (45 tests)`, 4,360 `ok` lines, no `FAIL`, no error line.

Measured by the reviewing session on a scratch copy of `game/` (4.7.2, headless; the working tree never touched):

- **The Up arrow closes the card (patch 1).** `project.godot` binds Up to `move_up` and to `jump`. A real key event (taken from the InputMap, pressed with quiet hands 60 ticks after a death): Up makes `jump` and `move_up` "just pressed" on the same tick and the card closed; Z closed it; Left did not.
- **The held ember's icon around a death (the first decision).** Restarted at the earliest tick, a death right after a flicker change: the icon changed at ticks 21, 41, 72 and 78 (ember, flicker frame, outline, ember: gaps 20, 31, 6), four changes inside 60 ticks. Under reduced motion: 445, 465, 466, 502 (gaps 20, 1, 36), four inside 60 ticks. A death 10 ticks after a flicker change: three in both settings. DESIGN's cap for this icon is one change per 20 ticks, 3 a second.
- **A circle that stays where the diver spawned passes the whole test (patch 5).** `RespawnReveal.shapes()` changed to keep its first centre: `smoke_death_card` `SMOKE PASS`. The check "stays in its middle" has an escape (`or left == at.x - 60`) that is true once the circle reaches the play area's left edge, which it has by the tick the test reads.
- **A slow frame moves the test's first reading (patch 6).** After a 60 ms frame one loop iteration ran three physics steps: waiting on `process_frame` returned with the reveal 2 ticks old (6 after 120 ms); waiting on `physics_frame` returned at 0 ticks every time. Not seen in 68 loaded runs of the test (36 at 12 at once, 32 at 32 at once, 8 cores): all passed.
- **Behind a diver who jumps at once the dark comes back for a moment (patch 10).** Standing or walking: no pixel went from clear to dark. Jumping right on the first tick: 215, 131, 118 and 72 pixels went dark again on ticks 2 to 5 (536 pixels of the 97,200), then cleared as the circle grew past them.
- **Screens.** `screenshot.gd` rendered all 14 `death_card_<case>` shots; the full card at ×3 and the Easy card at ×2 were looked at: rows centred, first row in the HP colour, gutters uncovered, the emptied icons as outlines.

**Decisions (both resolved by sonlm through the option picker, 2026-12-22; the questions and answers word for word are in the decision log, "The code review")**

- [x] [Review][Decision] The ember icons change shape faster than the cap when a death is restarted at once — DESIGN's Ember counter allows the held ember's icon one change per 20 ticks, 3 a second. Two cases broke it, both measured (above): (a) the outline appeared 30 ticks after the death and the next life's ember replaced it at the earliest restart 6 ticks later; with the flicker's two changes before the death that was four changes inside one second; (b) under reduced motion (with reduce flashing off) there is no count, so the outline came on the death's own tick, 1 to 19 ticks after a flicker change. The Completion Notes named (a) as an exception; it had not been put to sonlm, and no test covered either case. Sources: blind, edge, auditor. **sonlm: "Fix it (Recommended)"** (the option's text: "The icons never change shape more than three times a second. After a very fast restart the hollow icons stay about a quarter of a second longer.").
  - **Fixed:** `HudEmbers._tick_icons(now)` is the one clock for every change of the two icons' pictures (the flicker's frame, an outline coming, the ember coming back): none sooner than `Fx.FLICKER_TICKS` after the last, both rows together, and only `tick()` runs it, so every change is made on a physics tick and stamped with it. After the earliest restart the outlines stay 14 ticks into the next life (20 after they came); under reduced motion they come up to 19 ticks after the death; a number never waits. DESIGN (Ember counter, Death card), the `ember_count` row and the header say so.
  - **Tests:** `smoke_death_card` `test_icon_clock` restarts 6, 19, 20 and 40 ticks after the outlines (the embers are back 20, 20, 21 and 41 ticks after them, both rows together, and the new life's rows read `+0` and `5` on its first tick), and dies under reduced motion 3 ticks after a flicker change (both outlines 20 ticks after that change). The old check "reduced motion: ... the outlines on the death's own tick" is now two: with the ember still, and with nothing held. `smoke_hud` `test_flicker`: the watch's exception is gone (`closest()` takes no frame to skip), it now watches two deaths with the earliest respawn, one under reduced motion, and a new `most(60)` holds "never more than 3 changes inside one second".
- [x] [Review][Decision] Three first rows are final only by the agent's reading (AC3) — Task 6's questions quoted the Crawler's, the Hoverer's and the Spikes' first row and asked only about the tip; the question "keep all four pairs, or change one?" from **Asking sonlm** was not asked. `project-context.md`, `narrative-design.md`, `docs/development-guide.md` and commit `61a127f` said sonlm approved all 12 strings. The three rows are sonlm's approved samples from Story 1.28. Source: auditor. Asked: "... Are they final?" ("Yes, all three are final (Recommended)"; "I want to change one"). **sonlm typed: "Definitely might change later but keep them for now".**
  - **Read as (the agent's reading):** the three rows stay in the build exactly as they are, and they are not final. The four tips, the Lurker's row, the two tier lines, the cache-gone line and the no-cause line stay final, as sonlm answered in Task 6.
  - **Done:** `narrative-design.md` (Voice Anchors: "As built", with sonlm's words), `project-context.md` (the Story 1.29 sentence and the story-text rule), `docs/development-guide.md` and the decision log say nine final and three kept for now. Nothing in the game changed. A new wording for one of the three goes into `strings.csv` and `DEATH_TEXTS` (patch 9) together.

**Patches (all 14 applied on 2026-12-23; sonlm: "Fix them all now (Recommended)")**

- [x] [Review][Patch] 1. The Up arrow closes the death card: Up is bound to Jump as well as to `move_up`, and the rule sonlm chose is "The arrows never close it. Z or X closes it" (measured above). `test_fresh_press` presses actions, never keys, so it cannot see a key that two actions share. [`game/scripts/ui/kit/fresh_press.gd:26`, `game/tests/smoke_death_card.gd`] — **Fixed:** `FreshPress.MOVES`: a close press does not count on a tick a move action goes down too, so the rule holds per press, whatever a key is bound to. New `test_arrow_keys` sends real key events built from the InputMap (no `KEY_*`): the Up arrow and Left leave the card up, Jump's own key and Attack's close it, and Jump with a move action on one tick (by action) does not.
- [x] [Review][Patch] 2. `World.skip_death()` respawns in a paused tree: the count stops with the tree, but the command does not refuse, and only the card's own check stands between a press and a respawn. "World owns the wait" (D1). [`game/scripts/world/world.gd` `skip_death()`] — **Fixed:** `skip_death()` returns false in a paused tree. `test_skip_command` asks at tick 36 with the tree paused (refused, the count unchanged), then unpaused (taken).
- [x] [Review][Patch] 3. A loaded `death_log` longer than the death count loads clean: `record_death()` keeps `deaths >= death_log.size()`, and `from_dict()` does not hold a damaged or hand-edited file to it. [`game/scripts/rules/slot_state.gd:275`] — **Fixed:** `from_dict()` raises `deaths` to the log's length and loads unclean; no entry is dropped. Three new checks in `test_state` (a log of 3 with 1 counted; a log as long as the count; a count above the log).
- [x] [Review][Patch] 4. `RespawnReveal.shapes()` reads the reduced-motion setting on every draw: a change inside its 30 ticks (a pause and Options, from Stories 1.34 and 1.36) swaps the circle for the fade mid-way, and pixels already clear go dark again. [`game/scripts/ui/screens/respawn_reveal.gd:48`] — **Fixed:** `RespawnReveal._fade` is read once, in `setup()`. Two new checks switch the setting 8 ticks into the reveal, each way: the circle stays a circle that grows, the fade stays whole.
- [x] [Review][Patch] 5. "...and stays in its middle" passes for a circle that never follows the diver (measured above). [`game/tests/smoke_death_card.gd:535`] — **Fixed:** the check reads 8 ticks in, with a premise that the play area's edge cuts the circle on neither side, and asks for the diver in the middle to 2 px (no escape clause).
- [x] [Review][Patch] 6. `_new_life_built()` waits on `process_frame`: after a slow frame the reveal has ticked before the test's first reading (measured above). [`game/tests/smoke_death_card.gd:515`] — **Fixed:** `_new_life_built()` waits on `physics_frame`.
- [x] [Review][Patch] 7. The reveal's dark is never held to its colour or its strength: `_dark()` keeps only the alpha, `test_reveal` asks for "one alpha", and the reduced-motion case for more than 0.5. DESIGN and the decision log say the zone's surface at 90%. [`game/tests/smoke_death_card.gd:476`, `:498`, `:569`] — **Fixed:** `_dark()` keeps the colour; `test_reveal` holds it to the zone's surface at 0.9 by hex (`07142be6` in the deep zone) on every tick, and the fade's first alpha to 0.9. The loop now also reads the last tick (all 97,200 px clear).
- [x] [Review][Patch] 8. "the carried row on that tick reads what was on screen" reads its wanted text from the row one line before the death; it proves nothing if the row already read the end value. [`game/tests/smoke_hud_chain.gd:1584`] — **Fixed:** a premise before the death: the row's text is not already the value it counts down to.
- [x] [Review][Patch] 9. No test holds the 12 approved `DEATH_` texts: the card's rows are compared with the same table the card reads, so two swapped rows in `strings.csv`, or a changed line, pass. [`game/tests/test_strings.gd`] — **Fixed:** `DEATH_TEXTS` in `tests/strings_check.gd` is the test's own copy of the twelve texts, and `check_death_texts()` fails a `DEATH_` row that is reworded, new or gone; `test_strings` runs it on the real table after a near-miss and four firing samples.
- [x] [Review][Patch] 10. The `respawn_reveal` row says "every pixel turns from dark to the room once"; behind a diver who jumps at once the dark comes back for a few ticks (measured above). The circle follows the diver, as sonlm chose; the row's reason must say what happens. [`game/scripts/core/fx.gd:155`] — **Fixed:** the row's `why` says what happens: the dark is the zone surface at 90%, the circle follows the diver, and behind a diver who jumps away at once the dark comes back for a few ticks (the measured 536 pixels).
- [x] [Review][Patch] 11. Comments that are no longer true: "the gutter's rows show it at once" (`world.gd:490`; they count over 30 ticks); "two to four centred rows" (`death_card.gd:3`; a death with no cause shows one); the header's list of session-long connections lacks `World.player_died` (`gutters.gd:9`), and so does `HudEmbers`' routing sentence (`hud_embers.gd:27`); `show_carried()`'s "a death's cost ... shows the count" (`hud_embers.gd:85`; `show_death()` then counts it); "stays as dark as the card left it" (`respawn_reveal.gd:5`; 90% against the card's 70%); "Game keeps this dictionary as its resume snapshot" (`slot_state.gd` `to_dict()`; `Game` keeps only the resume keys' part, and `death_log` is not one); "D12's other half" (`test_state.gd:303`; D12 is the cap). — **Fixed:** all eight comments corrected in place (`world.gd`, `death_card.gd`, `gutters.gd`, `hud_embers.gd` twice, `respawn_reveal.gd`, `slot_state.gd`, `test_state.gd`).
- [x] [Review][Patch] 12. This file still states the first closing rule and does not name the reveal: AC6 ("a fresh press of any gameplay action"), D3 ("`is_action_just_pressed()` is the whole freshness rule"), Code shape (`FreshPress.any()`), New test cases ("for each of the eight actions: skips"), the Ledger note; AC1 and Task 4.3 ("closes when the next life spawns"); AC10 (two rows; there are three); Project Structure Notes (no `respawn_reveal.gd`); Completion Notes ("moves 12 tests": 12 preload `tests/respawn.gd`, 11 call it). [this file] — **Fixed:** dated notes "Amended at the code review" beside AC1, AC6, AC10, Task 4.3, D3, the code shape, the new test cases, the ledger note and two Completion Notes; `respawn_reveal.gd` is in Project Structure Notes. The first text is kept beside each note.
- [x] [Review][Patch] 13. Planning documents that lag the build (AC11): EXPERIENCE's J3 step ("After 0.6 s a fresh press could skip it": no Jump or Attack, no 0.4 s); the death card mock (the old lurker pair, "The cache went dark.", "~3 s auto-advance"); the decision log's "A fresh press still skips it from 0.6 s on" (superseded further down); DESIGN's Death card row has neither the reveal's 90% dark nor its reduced-motion fade; and seven places say every death is logged, where D7 logs only a death with a cause (`epics.md` AR25, UX-DR86 and 1.29's AC; EXPERIENCE State Patterns, Death; `game-architecture.md` twice; `narrative-design.md`, Death card lines). [`_bmad-output/planning-artifacts/`, `_bmad-output/game-architecture.md`, `_bmad-output/narrative-design.md`] — **Fixed:** EXPERIENCE J3 and State Patterns (Jump or Attack, the 0.4 s, the Up arrow; a death with a known cause is kept for the log); the mock's words (the lurker pair, "The old cache went dark.", 5 s; a note that it draws no reveal); the decision log's pointer; DESIGN's Death card row (the 90% dark, the reduced-motion fade, the icons' clock) and Ember counter; "each death with a known cause" in `epics.md` (AR25, UX-DR86, 1.29's AC), `game-architecture.md` (twice) and `narrative-design.md`.
- [x] [Review][Patch] 14. Rows missing from the codebase documents: `respawn_reveal` in `game-architecture.md`'s `screens/` line; `smoke_death_card.gd` in `docs/architecture.md`'s test table and in `docs/development-guide.md`'s command list; and `docs/architecture.md`'s World sentence, edited by this story, still says "`pogo_hit` → `CameraRig.kick()`" (it is `hit_burst`) and "There is no HUD until the gutter HUD". `smoke_hud_alert.gd` preloads `tests/respawn.gd` and never calls it. [`docs/`, `_bmad-output/game-architecture.md`, `game/tests/smoke_hud_alert.gd:18`] — **Fixed:** `respawn_reveal` in the architecture's `screens/` line; a `smoke_death_card.gd` row in `docs/architecture.md`'s test table and a line in `docs/development-guide.md`'s command list; `docs/architecture.md`'s World sentence says `hit_burst` and no longer "There is no HUD"; the unused preload is gone from `smoke_hud_alert.gd`. `docs/component-inventory.md` describes the changed parts too.

**Red-checks of the fixes** (each fix removed again in a throwaway copy of the patched tree, one at a time; the test named must fail):

- The icons' clock removed (`_tick_icons()` changes at once): `smoke_hud` 2 FAIL ("closest 1", "most 4" inside one second), `smoke_death_card` 2 FAIL (embers back 7 ticks after the outlines; outlines 3 ticks after a flicker change).
- An icon changed in `clear_death()` instead of on the next tick (the fix's first version, below): `smoke_death_card` 6 FAIL, among them "outlines at 30, embers at 49".
- `FreshPress` without the move-action guard: 2 FAIL (the Up arrow closes the card; Jump with a move action on one tick closes it).
- `skip_death()` without the pause refusal: 2 FAIL. `RespawnReveal` reading the setting on every draw: 2 FAIL. `from_dict()` without the log guard: `test_state` 1 FAIL.
- Two `DEATH_` rows swapped in the CSV: `death texts` 2 errors; one row reworded: 1 error.
- The reveal's tests, before they were applied: a circle left where the diver spawned, 1 FAIL ("57 px clear to the left, 37 to the right"); `DARK` 0.8, 2 FAIL; the dark in the gutter's colour, 1 FAIL.

**Found while fixing** (each probed on 4.7.2):

- **A key event sent by a test can arrive late.** `Input.parse_input_event()` hands the event over between two iterations of the main loop: 1 physics tick after it is sent, 3 after a 60 ms frame, 7 after 120 ms. The first version of `test_arrow_keys` waited 3 ticks, and under load one red-check run failed a check its change could not touch. `_keys_seen()` now waits for the hand-over and one whole tick after it. `project-context.md` has the rule (a key rule is tested with key events, built from the InputMap).
- **A picture changed in a deferred call is on screen one frame before the tick it is stamped with.** The fix's first version put the embers back inside `clear_death()`, stamped with the next tick: a restart 19 ticks after the outlines showed them 19 frames after the outlines came. `_tick_icons()` is now called by `tick()` alone, and `test_icon_clock`'s "one tick before" case holds it.
- **With the Up arrow held, Jump's own key reports no press** (an action reports one only for its first key), so Z does not close the card then; X does. Left as it is, the same as a jump in play; noted on the ledger's line for Story 1.31.

**After the patches (2026-12-23)**

- **The suite:** `cd game && ./run_tests.sh` → `== ALL GREEN (45 tests)`, 4,409 `ok` lines (4,360 before the review: 49 new checks), no `FAIL`, no error line.
- **Under load:** the final `smoke_death_card` passed 36 of 36 runs (12, then 24 at once, on 8 cores), and 56 of 56 before its last test was extended. `smoke_hud` passed 12 of 12 at once with a data folder each; with one shared `user://` folder 4 of 12 failed one premise, because another run's clean-up wiped the save file between a save and its check (`run_tests.sh` runs one test at a time).
- **Screens:** `screenshot.gd` passes and renders the 14 `death_card_<case>` shots again; the full card at ×3 was looked at (four rows, both ember icons as outlines).
- **The build:** `tools/export.sh` → `== BUILD OK builds/20261223-0b42e15-dirty` (nothing was committed when it ran), web download 11.1 MB, the web smoke 7 passed.
- **Not judged here (headless): two things a player can see changed, for a laptop look.** The Up arrow no longer closes the death card; and after the fastest possible restart the two hollow ember icons stay about a quarter of a second into the new life.

**Deferred**

- [x] [Review][Defer] The wait for quiet hands was built and checked with keys only [`game/scripts/ui/kit/fresh_press.gd`] — deferred, Owner: Story 1.37 (the pad story): a stick that rests past an action's deadzone would count as a hand on a button for good (the card then closes only by itself, after 5 s), and a button that ends a disconnect pause must not also close the card. In `deferred-work.md`. *(2026-12-23: no longer for good. From 1.5 s a fresh Jump or Attack closes the card whatever else reads as down; the ledger line says so.)*
- [x] [Review][Defer] The three first rows that are kept for now [`game/text/strings.csv`] — deferred, Owner: Story 2.10 (it writes the Weaver's and the spiderling's death lines and has sonlm approve them): show the three in the same round and ask whether they stay. In `deferred-work.md`.

**Dismissed (10), each with its reason**

- A Jump or Attack pressed between 0.4 s and 0.6 s is refused and not remembered (blind): that is World's lock, AC6; the next press closes the card.
- A save written before this story loads with one warning (blind): written into this file (Risks and traps; "until [1.41] a new key needs no version bump"), as for the cache in 1.22.
- `_read_ids()` dropping a duplicate would index out of bounds (blind): it drops nothing; read.
- The test's "every gameplay action" guard will fire when `menu_*` actions arrive (blind): meant to, and the ledger's line for Story 1.31 says so.
- `check_death_rows()` measures one language (blind): M2 ships English only (AR41), and every check in `strings_check.gd` reads that one column.
- The death report is one Dictionary for every listener (blind): both listeners only read it, and World's own record is a copy.
- The log has no cap and a death does not save (blind): D12, and saves are a rest's; the death count has always behaved so.
- A death while the circle opens cuts from the dark to the card's fade (blind): it needs 4 HP lost inside half a second of a spawn, which the room rules and the invulnerability rule out; only `--hp=1` can show it.
- On Easy the two rows can read one ember too many for one tick of the count (edge): a rounding of a rolling number, gone on the next tick.
- Above 2,147,483,647 carried the count would start from a wrapped number (edge): not reachable in play; a hand-edited file would show a wrong number for half a second.

## Dev Notes

### What this story is (and isn't)

It replaces the bare 0.6 s wait after a death with a card, counts the embers in the gutter, and starts the death log.

**Not here, each with its owner:** Pause while the card is up (1.34); `menu_confirm` (1.31); the Journal that reads the log (E7); map marks at the death point (E4); a death or spike sound (E3); the spiderling and Weaver lines (2.10); a save at a death (a death is no save trigger). No new `Tuning` key, no PNG, no `.tscn`, no autoload.

### This design was tried first

On 2026-12-22 a throwaway copy of the game (nothing committed) ran a working version of Tasks 2 and 4 on Godot 4.7.2, with the auto-advance still at the plan's 3 s (180 ticks; sonlm chose 5 s, 300 ticks, afterwards). Results:

| Question | Result |
|---|---|
| Earliest next life | 37 ticks after the death when `skip_death()` is called every tick |
| No press | next life at tick 180, 2,999 ms |
| A press during a 220-tick pause | the count stood still at 50, nothing skipped, and it went on after |
| Pressed at tick 20, held to 120, time scale 0.05 | never skipped; the count read 120 |
| Card closed early by hand | World respawned at 180 all the same |
| Skip with each of the 8 actions, released after 2 ticks or held 30 | no jump, attack, dash or interact in the new life. **Light** released after 2 ticks reads as a Light tap: a toss with 0 links, which does nothing. Light held becomes a Snuff, as in M1 |
| Text position | the first row's cap tops drew at y 113 (4 rows) and y 119 (3 rows): the mock's numbers |
| The existing suite against it | 11 tests fail, all from waiting too short a time (list below); lint and `test_strings` passed |

### What exists today (read before editing)

- **`scripts/world/world.gd`**: `_on_player_died()` applies the cost, calls `record_death()` and starts a 0.6 s `SceneTreeTimer` → `_respawn()`. `_physics_process` returns early while the player is dead. `last_death_cost()` hands out a **copy** of `{tier, held_lost, held_carried, carried_cached, carried_lost, cache_destroyed}`. `enter_room()`, `rest()` and `offer_respawn()` refuse while the player is dead. Preserve all of it.
- **`scripts/ui/screen_router.gd`**: `open(screen)` (unparented; replaces), `close()`, `current()`. No World binding yet. It is `UI`'s second child, drawn over the gutters; tests pin exactly two children.
- **`scripts/ui/gutters.gd`**: session-long connections once in `_ready()`, World through `owner`; per-life ones in `bind_player()`.
- **`scripts/ui/hud/hud_embers.gd`**: both rows jump to a new value at once. Order at a death: `chain.lose()` emits `held_changed(0)` inside `Player.die()`, then `apply_death()` moves carried, then World's new signal. All three land on one tick, before anything is drawn.
- **`scripts/rules/slot_state.gd`**: `record_death()` takes nothing. A missing or bad field makes `from_dict()` return false and `Game` warns once.
- **`scripts/actors/player.gd`**: `death_cause` holds the `Health.CAUSES` id, or `&""` from World's backstops and tests. It is the id `damaged(amount, cause)` carried. No change needed.
- **`scripts/core/text_style.gd`**: `play_text(color, outline)` is size 8, 12 px pitch, outlined, cached. A size-8 Label's cap top is `CAP_TOP` 3 px under its top.
- **`text/strings.csv`**: one key, `POPUP_BANK`. `DEATH` is already a listed prefix.

### Decisions

These are this story file's, not sonlm's, unless one says so. sonlm can change any of them.

- **D1. World counts; the card shows.** `world/` may not name `ui/`, so World emits `player_died` and the UI answers with the command `skip_death()`. World holds the 36-tick lock itself: `test_fx`'s flash-cap simulation rests on "no life starts sooner than 36 ticks after a death". World stops with a paused tree, which is what Story 1.34 needs. A missing card can never strand the player.
- **D2. One clock.** The card reads `World.death_ticks()` for its fade and keeps none of its own.
- **D3. `FreshPress` lives in `ui/kit/`.** Lint `raw_input` refuses `Input` in `ui/screens/`, and the kit is where AR35 puts it. It holds the eight gameplay actions by name: never `ui_*`, never `dev_overlay`. `is_action_just_pressed()` is the whole freshness rule. Story 1.31 replaces it with `menu_confirm` (ledger line). *(Amended at the code review, 2026-12-23: no longer the whole rule. As built it is `FreshPress.poll()`, one object per screen: a fresh Jump or Attack (`CLOSE`), once all eight actions (`PLAY`) have been up together for `QUIET_TICKS` 24, and never on a tick a move action (`MOVES`) goes down.)* *(Since sonlm's look of 2026-12-23: or with no quiet before it, once the screen has polled `OPEN_TICKS` 90 times. That count is the screen's own age; the card does not poll in a pause, so it stands still there, like World's wait.)*
- **D4. Text fades in with the dim**, not after it, so reading starts at once and a death reads at once even when the killing blow shows no flash.
- **D5. "Embers left below. Once." shows only when embers were left.** The epic says Normal always adds it. A Normal death with nothing carried drops no cache, and the line would send the player back for nothing. **sonlm, 2026-12-22: "Nothing more"** (Questions, 1).
- **D6. Cache-gone on any tier.** The epic and UX-DR83 say Normal only; sonlm decided on 2026-11-26 (EXPERIENCE, Cache lost) that any tier's death destroys an earlier cache. Correct both.
- **D7. A death with no cause is not logged.** It is a backstop, not a hit; the Journal groups by cause and would need a name for it. No new cause id.
- **D8. A loaded entry with an unknown cause is kept.** A later build adds causes; dropping them would lose data. Only entries that are not two non-empty strings are skipped (and make the load unclean).
- **D9. The count starts from what was on screen**, not from the report. A bank on the death tick or embers still in the air would otherwise make a row jump up before it counts down. `HudEmbers.tick()` remembers the two numbers it last showed.
- **D10. Outline rule:** a row is outlined when it counted from above 0 to 0 and `held_lost + carried_cached + carried_lost > 0`. So Easy never outlines, and a row that had nothing keeps its solid icon.
- **D11. `DEATH_TIER_NORMAL` / `DEATH_TIER_HARD`, not `TIER_…`.** Every row of the card then shares one prefix, which the width check reads; `TIER_NORMAL` stays free for the tier's name (1.36, 1.38).
- **D12. The log has no cap.** An entry is about 70 bytes in the file; a thousand deaths are about 70 KB.

### Code shape

World (the parts that change):

```gdscript
signal player_died(cause: StringName, cost: Dictionary)  # after the death cost and the log
const DEATH_LOCK_TICKS := 36   ## UX-DR85: 0.6 s
const DEATH_CARD_TICKS := 300  ## UX-DR85: 5 s (sonlm, 2026-12-22; was about 3 s)
var _death_ticks := -1  # ticks since the death; -1: alive, or the respawn is on its way

func _physics_process(_delta):
	if _death_ticks >= 0:
		_death_ticks += 1
		if _death_ticks >= DEATH_CARD_TICKS:
			_respawn()
		return
	...  # as today

func _on_player_died():
	...  # apply_death() as today
	Game.slot.record_death(_player.death_cause, _room.id)
	_death_ticks = 0
	player_died.emit(_player.death_cause, last_death_cost())

func skip_death() -> bool:  # false before the lock ends, while alive, or once the respawn is on its way
	if _death_ticks < DEATH_LOCK_TICKS: return false
	_respawn()
	return true
# _respawn() sets _death_ticks = -1 first; the rest of it stays.
```

`DeathCard.setup(world, cause, cost)` builds a `ColorRect` (`Color(surface, 0.7)`: alpha on a palette colour passes lint `raw_colour`) and one Label per row. `_physics_process`: return while the tree is paused; `modulate.a` from `death_ticks()`; `if FreshPress.any(): _world.skip_death()` *(Amended at the code review, 2026-12-23: as built, `if _press.poll(): _world.skip_death()`, with `_press` a `FreshPress` made in `setup()`)*. Every Control ignores the mouse. Keys sit in a `const` table of whole literals (`tr("DEATH_%s_LINE" % cause)` fails `test_strings`). Colours are read once: no zone change can be drawn while a card is up.

`SlotState`: `death_log: Array[Dictionary]`, entries `{"cause": String, "room": String}`. `record_death()` asserts a non-empty cause is in `Health.CAUSES`, sets both fields, then emits `records_changed` **once**.

### Numbers

| What | Value |
|---|---|
| Dim | x 60–419, y 0–269, surface at 0.7 |
| Text box | x 76–403 (328 px), centred |
| Cap top of row `i` of `n` | `(270 - (12 * n - 4)) / 2 + 12 * i` |
| 1 / 2 / 3 / 4 rows, first cap top | y 131 / 125 / 119 / 113 |
| Label `position.y` | cap top − 3 (`TextStyle.CAP_TOP`) |
| Fade / count / lock / auto-advance | 12 / 30 / 36 / 300 ticks |
| `EMBER_EMPTY` | `.XXX.` `X...X` `X...X` `X...X` `.XXX.` (from the mock) |

### The strings

Widths measured in the game's font; all pass the glyph and copy checks. The first eight are approved samples (2026-12-22) and still go back to sonlm. **The rest are new to sonlm, or never confirmed.**

| Key | Text | px |
|---|---|---|
| `DEATH_CRAWLER_WALKER_LINE` | Crawler. It walks its shift and sees no one. | 188 |
| `DEATH_CRAWLER_WALKER_TIP` | Strike first, or leave its ledge. | 138 |
| `DEATH_CRAWLER_HOVERER_LINE` | Hoverer. It swings like a loose hook. | 156 |
| `DEATH_CRAWLER_HOVERER_TIP` | Strike before your feet touch it. | 138 |
| `DEATH_LURKER_LINE` | Lurker. A bright lamp wakes the wall. | 160 |
| `DEATH_LURKER_TIP` | When its eyes open, land or go dark. | 153 |
| `DEATH_SPIKES_LINE` | Spikes. Old iron keeps its edge. | 135 |
| `DEATH_SPIKES_TIP` | Steer for a clear ledge, or hold the wall. | 179 |
| `DEATH_TIER_NORMAL` | Embers left below. Once. (decided 2026-11-11) | 104 |
| `DEATH_TIER_HARD` | Nothing left below. (decided 2026-11-11) | 80 |
| `DEATH_CACHE_GONE` | The old cache went dark. **or** The cache went dark. | 104 / 87 |
| `DEATH_UNKNOWN_LINE` | The pit. It leaves no mark. **or** The pit. It keeps no record. | 117 / 119 |

Why "old": on Normal the row sits right under "Embers left below. Once.", so "The cache went dark." can read as if the embers just left are gone too.

### Asking sonlm

**Every question goes through the AskUserQuestion picker, never as a list typed in a message** (sonlm, 2026-12-22: "Always give me option next time. Don't make me type it out"). Plain words, options for every question, the whole text inside the option. Never "cause id", "anchor", "tier" or "gutter". sonlm types with a Vietnamese input method ("yé" = yes); label any reading of a short answer as yours.

**Task 6, the strings.** Open with: "These are the exact words the game will show when you die. Nothing is saved until you say yes." Then:
1. The four pairs, as they stand: keep them all, or change one?
2. Three of the tips do not cover every way to die. Say them plainly, then ask whether to keep the tip or change it:
   - Hoverer: touching it from the side or from below also hurts, and a strike in the air only reaches below you.
   - Spikes: if you hold a wall too long you slide down it, onto spikes if they are at the bottom.
   - Crawler: it takes two hits, so one strike is not always enough.
3. The line for when you die again before picking up your dropped embers: the two versions.
4. The line for a death the game cannot explain (a bug, almost never seen): the two versions.

**Task 9, the look.** `?room=spikes&hp=1&chain=8` on the Web debug build: spikes, a walker and a lurker in one room, 1 HP and 8 links on every life. Add `&difficulty=easy` or `hard` for those. Hoverers are in `m1_shaft`. **The route to the fullest card** (played by a bot on 2026-12-22; walking straight off the ledge lands on the spikes with nothing banked, so no embers drop):
- First life: run right, jump at the edge, land to the right of the spikes, then walk left into them. The card has three rows.
- Second life: step off the ledge and let go, land to the left of the spikes, then walk right into them. The card has all four rows.

Then ask:
1. When you died, did you know at once that you were dead? (yes / a moment late / no)
2. Could you read the whole card before it went away? (yes / only the first lines / no)
3. On the small picture (`_x2.png` viewed 11.3 cm wide): are the lines easy to read, hard but readable, or unreadable?
4. Did you see the ember numbers count and the two icons turn hollow? (yes / no)
5. Anything that felt wrong?

If question 3 says hard, the ledger asks for 16 px lines next. **Two rows do not fit at 16 px**: the Crawler line is 376 px and the Spikes tip 358 px, against 328 (and the play area is 360). Those two would need wrapping or shorter words. Tell sonlm that before offering it. A font change stays sonlm's call.

### Tests that change

`tests/respawn.gd` (a helper: no `test_` prefix, no `class_name`): `static func skip(world: World) -> bool` calls `world.skip_death()` once per physics frame until it is true or 60 frames pass. It drives World's real command. A test calls from the `physics_frame` signal, so its respawn comes one frame after the real card's could (37 measured, not 36).

**Fail without it (seen against the prototype):** `smoke_world`, `smoke_palettes`, `smoke_dev_tools`, `smoke_room_swap`, `smoke_anchors`, `smoke_flare`, `smoke_embers`, `smoke_health`, `smoke_hud`, `smoke_hud_chain`, `smoke_hud_alert`.

**Passed only by luck at 3 s, fail at 5 s, and must be moved too:**
- `smoke_dev_tools.gd:962` and `smoke_perf.gd:301` wait "< 3000 ms" for a respawn that took 2,999 at 3 s and takes about 5,000 now. Neither names `RESPAWN_DELAY`, so a grep for it misses them.
- `smoke_hud.gd`'s `_await_respawn()` waits 180 frames for a respawn at 300.

**Label searches.** `smoke_hud._labels()`, `smoke_hud_chain._carried_text()`, `smoke_hud_alert.gd:820` and `screenshot.gd:112` search all of `UI` for Labels. The card's Labels are there while the player is dead, so search `UI/Gutters` instead. `smoke_hud:595` ("the only Labels under the UI layer are the two counts") stays as it is: it runs on a living player.

**Values at a death:**
- `smoke_hud.test_tiers()`, `smoke_hud_chain`'s `test_snap()`, `test_bank_on_death_tick()` and the "a death" row near l.1580 read the rows on the death tick. They now see the count's start and the true value 30 ticks later. Rewrite the expectation, not the check's purpose.
- `smoke_health`: "the new life's hit under 60 ticks after the lethal white shows no white" needs the early skip: at 300 ticks the gap is long over.
- `smoke_world.test_death_and_respawn()`: the Clock request made "during the delay" must still be cleared by the respawn.
- `smoke_hud_chain:1466` counts on embers in the air on the tick before the respawn: start that bank late enough.

**`RESPAWN_TICKS := 36`** in `test_fx`, `smoke_hud`, `smoke_hud_alert`, `smoke_hud_chain`: the value stays (the earliest next life). Change the comments that name `World.RESPAWN_DELAY`.

**The slot format:** `test_state.gd` (`_filled_slot()`, `_same_slot()`, `_slot_dict()`, the exact key list at l.350, `_test_slot_fallbacks()`), and planted JSON in `test_saves.gd` (18, 291, 570, 577, 683, 753), `smoke_dev_boot.gd:18`, `smoke_dev_tools.gd:295`. A planted slot without `death_log` is unclean and prints a warning the test does not expect.

### New test cases (`smoke_death_card.gd`)

Write the wanted values as the test's own constants, never read from the code under test.

- Each cause: the two rows' text, order, colour, box and cap tops. No cause: one row, still centred. The card's table and `Health.CAUSES` match in both directions.
- The four reports that decide the rows: Normal dropped; Normal with nothing carried (two rows); Hard; Easy; and `cache_destroyed > 0` on Easy, Normal and Hard.
- The dim's rect and colour in all three zones; no part of the card covers x < 60 or x ≥ 420.
- Fade at ticks 0, 6, 12. Under reduced motion the same.
- Held since the death; pressed at tick 20 and held; pressed and released before 36; fresh at 36; fresh at 35 (nothing). For each of the eight actions: skips, and nothing acts in the new life. *(Amended at the code review, 2026-12-23: as built, Jump and Attack skip and the other six never do; the leftover-press cases and the arrow keys as real key events are `test_leftover_presses` and `test_arrow_keys`.)* *(Since 2026-12-23: a mash of Jump and Attack that is ignored on ticks 2, 34 and 66 and closes the card with its next press; the 1.5 s one tick short and exact (a fresh Attack on tick 89 and on tick 90, a move key held since the death); a pause that is no time on the card; the six other actions past 1.5 s; and, as real key events, the Left arrow held since before the death, then Up (the card stays), then Z or X (it closes).)*
- No press: tick 300. A pause at tick 50: the count stands still and a press during it does nothing. Time scale 0.05: still 300 ticks. The router closed by hand: World still respawns.
- `dev_overlay` does not skip. `FreshPress`' list equals the project's actions less `ui_*` and `dev_*`, so a new action cannot be forgotten.
- `skip_death()` is false while alive and on a second call in one frame; only one new Player spawns.
- The rows count: values at ticks 0, 15, 30 per tier, in both ember layouts; the outlines and when they go; a death with embers in the air; reduced motion.
- The log: one entry per caused death, in order, with the room of the death; none for no cause while `deaths` rises. In `test_state`: changing the Dictionary `to_dict()` returned changes nothing in the slot; an unknown cause loads; a bad entry is skipped and unclean.

**Red-checks to run and record:** the lock at 0; `is_action_pressed` instead of just-pressed; the count left running in a pause; `to_dict()` without the deep copy; the tier line keyed on the tier alone; cache-gone keyed on Normal; the outline shown on Easy; the width check with its limit removed.

### Risks and traps

- **`skip_death()` is called from the UI's tick**, after World's own in the same frame. When World's tick has just reached 300, `_death_ticks` is already −1, so the call is refused. Keep that order: `_respawn()` sets −1 first.
- **Both new callers of `_respawn()` run inside a physics tick**, where a room must never be built. It is safe only because `_respawn()` defers (`_swap_room.call_deferred`): keep the defer.
- **The room stays alive for 5 s now**, not 0.6. The dead player's light is out, so nothing hunts it, but a burning flare or a cache can still draw a lurker and pulse the alert frame. That is the 1.27 rule; do not suppress it here.
- **`Game._resume` keeps the Dictionary `to_dict()` returned.** Without the deep copy a later death would edit the snapshot.
- **sonlm's current save has no `death_log`.** The first load warns once ("missing or bad values") and keeps everything else. Say so at the look.
- **`record_death()` is called with no arguments by tests.** The defaults keep them valid: counted, not logged.
- **A scaffold key is not dead text only while something names it.** `test_strings` fails a key nothing in `scripts/` holds, so Tasks 3 and 4 go green together.
- **Do not write a node's position in a tick.** The card is placed once, in `setup()`.
- **No warm-up is needed:** the card uses the font and the `LabelSettings` the bank popup already warms, and one flat rect.

### Ledger (`deferred-work.md`)

| Item | How it closes |
|---|---|
| Body lines "quite hard" at Deck size (l.238) | Task 9, question 3 |
| No line for a death with no cause (l.256) | AC3, D7 |
| A killing blow inside the flash gap shows nothing (l.290) | Task 9, question 1; `RESPAWN_TICKS` stays 36 because the lock does |
| Can the card be read in time (l.477) | sonlm chose 5 s (2026-12-22); confirmed by Task 9, question 2 |
| Three tips miss a way to die (l.488) | Task 6, question 2. If sonlm keeps the spikes tip, the room rule stays with 4.5/4.6 |
| "Field Journal death line" (l.5, Owner E1) | closed by this story |

Add: the card skips on any action until the menu actions exist → **Owner: Story 1.31**. Pause and focus loss while the card is up are already in 1.34's ACs. *(Amended at the code review, 2026-12-23: as built the ledger line says Jump or Attack, with the wait for quiet hands kept, and 1.31 puts `menu_confirm` in their place; the review added the pad's line, Owner Story 1.37.)*

### Docs to change

1. **DESIGN.md:** Shapes (the empty ember's grid); Components, Death card ("On Normal, the 'cache gone' line" → any tier; when the Normal line shows); drop the `[ASSUMPTION]` tags sonlm settles.
2. **EXPERIENCE.md:** Death card by difficulty; Voice and Tone (the approved cache-gone text); State Patterns, Death.
3. **`epics.md`:** UX-DR82, UX-DR83 and 1.29's AC3 as built; the 5 s is done in Task 2.0.
4. **`narrative-design.md`:** Voice Anchors' "Still open, for Story 1.29" note: closed, with the final texts.
5. **`decision-log.md` (GDD):** sonlm's answers, verbatim.
6. **`game-architecture.md`:** the death flow (l.1122–1132), `ui/kit/` and `ui/screens/` as built.
7. **`project-context.md`:** Current State; the rule that World owns the death's wait and tests use `tests/respawn.gd`; the `death_log` format; the footer.
8. **`docs/`:** `architecture.md` (Death and respawn; the signal table), `component-inventory.md` (World, ScreenRouter, HudEmbers, SlotState, the new files), `development-guide.md` (the width check), `source-tree-analysis.md`.

### From earlier stories

- **1.28:** the voice, for any redraft: the LINE is a name, a full stop, then one short present-tense sentence, never "you", never blame; the TIP is one plain order; 15 words a pair at most. The line checker script is in its file (l.150).
- **1.26:** a `Label` grows with a wide text and never shrinks: set the ember box again with every counted value (`HudEmbers._show()` already does).
- **1.25:** a HUD timer is physics-frame differences handed in by `Gutters`; `bind_player()` clears what the last life left.
- **1.27:** every new picture needs an explicit end. Here: the count and the outlines end in `bind_player()`, the card on `player_spawned`.
- **1.27's hand-over:** long lists and project words got unreadable answers.
- **Speed:** 1.28's `par_tests.sh` (l.237) runs the suite 6 at a time; it took 1 min 37 s here on 2026-12-22. Run `./run_tests.sh` once at the end: it alone checks for a stale committed `.translation`, and this story changes the CSV.
- **Build:** `tools/export.sh` needs nvm's Node 24 on PATH (`$HOME/.nvm/versions/node/v24.22.3/bin`).
- **Commits:** the last ones follow `feat:` / `fix:` / `docs: story 1.2x …`. Push only when sonlm asks.

### Project Structure Notes

- New: `game/scripts/ui/kit/fresh_press.gd`, `game/scripts/ui/screens/death_card.gd`, `game/scripts/ui/screens/respawn_reveal.gd` (added after the first laptop look), `game/tests/respawn.gd`, `game/tests/smoke_death_card.gd`, each with its `.gd.uid`.
- Changed: `world/world.gd`, `ui/screen_router.gd`, `ui/gutters.gd`, `ui/hud/hud_art.gd`, `ui/hud/hud_embers.gd`, `rules/slot_state.gd`, `core/fx.gd`, `text/strings.csv` + `strings.en.translation`, `tests/strings_check.gd`, `tests/test_strings.gd`, `tests/screenshot.gd`, and the tests above.
- Not changed: `actors/player.gd`, `actors/player_input.gd`, `rules/health.gd`, `core/game.gd`, `rules/migrations.gd`, `scenes/world/world.tscn`, `project.godot`, `export_presets.cfg`, every room.
- No new library and no web research: Godot 4.7.2 Controls and `Input` only, probed above.

### Project Context Rules

- Dependencies: `rules/ ← core/ ← world, actors ← ui`. UI changes gameplay only through `Game` / `World` commands. State is written only through rule methods that emit.
- UI colours come from `Game.palette.color(Palettes.Role.X)`; no colour literal under `ui/`.
- Player text goes through `tr()` with whole literal keys; commit the `.translation` with the CSV; copy names shapes, never colours or keys.
- Effects ask `Fx`'s gate and have an `EFFECTS` row; at most 3 flashes a second.
- Never `free()`, `print()`, raw `Input` outside its allowed homes, randomness, a new autoload or a `.tres`.
- Save format: the key names freeze at Story 1.41, which also checks a `death_log` entry's shape. Until then a new key needs no version bump (as in 1.22 and 1.24).
- Tests: names match the glob, `ok` / `FAIL` lines, no engine `ERROR:`; never loosen a threshold; report "tests green; needs a look on the laptop".
- A deferred item gets its owner from the agent that defers it.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.29] FR37; UX-DR81–86, 127, 132; NR2, NR3, NR8, NR11; AR14, AR25, AR35, AR40, AR57; neighbours 1.30, 1.31, 1.34, 1.41
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/DESIGN.md#Components] Death card, Ember counter; [EXPERIENCE.md#State Patterns] Death, Cache lost, Death card by difficulty; [mockups/key-death-card.html]
- [Source: _bmad-output/narrative-design.md#Voice Anchors]
- [Source: _bmad-output/game-architecture.md] death flow; saves; UI
- [Source: _bmad-output/implementation-artifacts/deferred-work.md] l.5, 238, 256, 290, 477, 488
- [Source: _bmad-output/implementation-artifacts/1-28-death-card-voice-anchors.md]; [1-22-three-ember-stages-the-ember-cache-and-difficulty-tiers.md] Q1, the death report

## Questions for sonlm (answered 2026-12-22, through the option picker)

1. **You die on Normal while carrying no embers, so nothing is left behind. What should the death card say after the tip?** Options: nothing more / "Nothing left below." / "Embers left below. Once."
   **sonlm: "Nothing more (Recommended)"** (AC4, D5).
2. **How long should the death card stay before it closes by itself?** A button press can always close it after 0.6 seconds. Options: 5 seconds / 3 seconds / until a button press. (The question gave 13 to 19 words for most cards, 24 for the longest, and 4 to 6 seconds to read as an estimate.)
   **sonlm: "5 seconds (Recommended)"** (AC6: 300 ticks; UX-DR85 changes first).

## Dev Agent Record

### Agent Model Used

Claude Opus 5.6 (claude-opus-5-6)

### Debug Log References

### Completion Notes List

- Ultimate context engine analysis completed - comprehensive developer guide created (2026-12-22).
- **Tasks 1, 2 (World's wait, the death log).** `World` counts the wait in physics ticks and respawns with or without a card; `RESPAWN_DELAY` and its timer are gone. `tests/respawn.gd` moves 12 tests off the old 0.6 s wait. *(Amended at the code review, 2026-12-23: 11 tests call it. A twelfth, `smoke_hud_alert`, preloaded it and never called it; the preload is removed.)*
- **Tasks 3, 4 (the card).** As designed. `DeathCard` keeps no clock: it reads `World.death_ticks()`.
- **Task 5 (the ember count).** Not in the design, found by `smoke_hud`'s flicker watch: the held ember's flicker could change the icon 2 ticks before it became an outline. The flicker now stands still while a death is counted and starts over, `FLICKER_TICKS` later at the earliest, after the outline appears and after the next life's ember replaces it. The one change under 20 ticks left is the next life's ember over the last one's outline when a skip comes early: a cut of the whole room, not a flicker. *(Amended at the code review, 2026-12-23: that exception is gone. sonlm chose the fix at the review, and every change of the two icons now waits 20 ticks after the last, so the outlines stay 14 ticks into a life restarted at the earliest tick.)* Easy's carried row (30 to 36) rounds to 36 a few ticks before tick 30.
- **Task 6, sonlm's answers (2026-12-22, through the option picker), as asked and as answered.** The opening sentence from **Asking sonlm** was left out by mistake; each question carried its own context.
  - **The Crawler's tip.** "Killed by a Crawler, the card says: "Crawler. It walks its shift and sees no one." and then the tip "Strike first, or leave its ledge." A Crawler now takes two hits, so one strike is not always enough. Which tip should the game show?" ("Strike twice (Recommended)": "Strike twice, or leave its ledge."; "Keep it"): "Strike twice (Recommended)".
  - **The Hoverer's tip.** "Killed by a Hoverer, the card says: "Hoverer. It swings like a loose hook." and then the tip "Strike before your feet touch it." But touching it from the side or from below also hurts, and a strike in the air only reaches below you. Which tip should the game show?" ("Stay above it (Recommended)": "Stay above it, and strike down."; "Keep it"): "Stay above it (Recommended)".
  - **The Spikes' tip.** "Killed by spikes, the card says: "Spikes. Old iron keeps its edge." and then the tip "Steer for a clear ledge, or hold the wall." But if you hold a wall too long you slide down it, onto the spikes if they are at the bottom. Which tip should the game show?" ("Only the ledge (Recommended)": "Steer for a clear ledge."; "Look first": "Look below, then steer for a clear ledge."; "Keep it"): "Only the ledge (Recommended)".
  - **The texts settled before.** "These texts were settled earlier. Lurker: "Lurker. A bright lamp wakes the wall." / "When its eyes open, land or go dark." Normal, when embers were dropped: "Embers left below. Once." Hard: "Nothing left below." Are they final?" ("Yes, all final (Recommended)"; "Change the Lurker card"; "Change the Normal or Hard line"): "Yes, all final (Recommended)".
  - **The cache-gone line.** "You drop your embers, then die again before picking them up. The old ones are gone for good. On Normal this line stands right under "Embers left below. Once." What should it say?" ("The old cache went dark. (Recommended)"; "The cache went dark."): "The old cache went dark. (Recommended)".
  - **A death with no cause.** "If the game ever kills you without knowing why (a bug, almost never seen), the card shows one line and no tip. What should it say?" ("The pit. It leaves no mark. (Recommended)"; "The pit. It keeps no record."): "The pit. It leaves no mark. (Recommended)".
  - Read as (the agent's reading): the four LINEs are final as well. *(Amended at the code review, 2026-12-23: put to sonlm at the review. The Lurker's LINE was confirmed above; the Crawler's, the Hoverer's and the Spikes' are kept for now and are not final, in sonlm's words "Definitely might change later but keep them for now". See Review Findings.)*
- **Task 7, the red-checks: 13 rules broken one at a time in throwaway copies, all 13 caught** (red lines in brackets). `smoke_death_card`: the lock at 0 (11); `is_action_pressed` (8); World's count running in a pause (3); a press skipping in a pause (2); the tier line keyed on the tier alone (10); cache-gone on Normal only (2); the outline on Easy (2); the count started from the true values (23); the count under reduced motion (1); the outline kept in the next life (4). `test_state`: `to_dict()` without the deep copy (4). `smoke_hud`: the flicker running through the count (1). `test_strings`: no width limit (2).
- **Task 7, the shots:** 14 `death_card_<case>_x2/_x3.png` (seven cases); `screenshot.gd` fails one with the wrong number of rows.
- **Task 8.** All 45 tests green, 4,340 checks: every test `run_tests.sh` finds, after the same import, run several at a time instead of one after another. `tools/export.sh`: `== BUILD OK builds/20261222-dd0f008`, web download 11.1 MB. Committed `61a127f`, `dd0f008` and pushed (sonlm: "Commit and push (Recommended)"). The route in **Asking sonlm** was replayed by a bot on the finished code: three rows, then four, on Normal; three and three on Hard; two and two on Easy.
- **Task 9, the laptop look, first round (2026-12-22, build `20261222-dd0f008`), as asked and as answered:**
  - **Dying.** "When you died, did you know at once that you were dead?": "Yes, at once".
  - **Reading time.** "Could you read them all before the card closed by itself after 5 seconds?" (the four-line card): "Yes, all of it". The 5 s stays.
  - **Small screen.** "How easy were the lines on the death card to read at that size?" (Steam Deck size, set with a bank card): "Hard, but readable". Letters twice as big are shown at the next look; the size is not decided.
  - **Ember numbers.** "Did you notice that?" (the count to 0 and the empty rings): "Yes, and it was clear".
  - **Anything wrong?** "Coming back felt wrong", "Closing it felt wrong". Asked what happened: closing: "It closed by accident" ("You were still pressing the arrows or jump from playing, and the card went away before you wanted it to."); coming back: "Too sudden" and "I did not know where I was".
  - **How should closing it work?** ("Z or X, after letting go (Recommended)"; "Any button, but later"; "Hold a button"; "It only closes by itself"): "Z or X, after letting go (Recommended)", the option's text: "The arrows never close it. Z or X closes it, but only after you have let go of all buttons for a short moment (0.4 seconds). Leftover presses from playing do nothing, and you can still restart fast."
  - **How should the new life start?** ("Light opens from the diver (Recommended)"; "The room fades in"; "The diver's lamp flares up"): "Light opens from the diver (Recommended)", the option's text: "The text goes, the picture stays dark, and a circle of light opens from the diver until you see the whole room, in about half a second. Your eye goes straight to where you are. You can already move while it opens."
- **Built after the first round; AC6 and D3 are changed by it** (the new rule is in `epics.md` UX-DR85 and 1.29's AC, and in EXPERIENCE):
  - `FreshPress` is one object per screen: only Jump and Attack close the card, once all eight gameplay actions have been up together for 24 ticks.
  - New `RespawnReveal` (`ui/screens/`), opened by `ScreenRouter` in the card's place; `World.player_view_position()`; the `respawn_reveal` row in `Fx.EFFECTS`.
  - Measured first: the cut to the new life changes the play area's mean brightness from 0.075 to 0.077, so "too sudden" is the picture and the diver's place, not a flash.
  - Eight new rules broken one at a time in throwaway copies, all eight caught by `smoke_death_card`: a move key closing the card, no wait for quiet hands, the wait one tick short, only Jump and Attack counting as hands on, the circle at the screen's middle, the circle running on in a pause, a circle under reduced motion, a reveal never closed. All 45 tests green.
- **Task 9, the laptop look, second round (2026-12-22, build `20261222-dd0f008-dirty`, the web page), as asked and as answered:**
  - **Closing.** "Closing the death card: it now closes only with Z or X, after you let go of all buttons for a moment. How did it feel?" ("Good now"; "Still closes by accident"; "Too slow or ignores me"; "I'm not sure"): "Good now", the option's text: "It stayed until I wanted it gone, and it closed when I pressed Z or X."
  - **Coming back.** "Coming back after a death: a circle of light now opens from the diver in half a second. Did you know at once where you were?" ("Yes, it feels right"; "Better, but too fast"; "Better, but too slow"; "Still felt wrong"): "Yes, it feels right", the option's text: "The light showed me the diver, and I could go on playing at once. Keep it."
  - **The letters.** "The letters on the death card: which size do you want?" (small and big compared side by side at Steam Deck size) ("Big, Crawler on two rows"; "Big, shorter Crawler line": "Crawler. It walks its shift."; "Small, as it is now"): "Small, as it is now", the option's text: "Keep the letters in the game now. You said they were "Hard, but readable" at the small screen size. Nothing changes."
  - So the 8 px lines stay, and nothing changes in the game after this look. Saving: "Commit and push (Recommended)".
- **The look after the code review (2026-12-23, build `20261223-0db1b9b`, the web page): the closing rule gets an end.**
  - **Asked to look at** (the hand-over's words): "1. Die, then press the Up arrow. The card should stay; Z or X closes it. 2. Die and restart as fast as you can. The hollow ember icons should fill again a moment later, without flicker."
  - **sonlm's words:** "I dont think Z and X close it" and "How can it fill, and i die and restart, it automaticlaly bring everything to zero".
  - **Measured before anything was changed**, on the build sonlm looked at: its web debug page in headless Chromium with real key events, a death on the dev spikes room (`?room=spikes&hp=1`), every time taken on the page's own clock from the frame the card is first seen to dim the play area (2 to 5 ticks after the death at the 22 to 26 frames a second of that browser). Hands off for 1 s, then Z: the next life at 1.19 s; then X: 1.13 s; the Up arrow at 1.13 s (the card stays) and Z at 1.63 s: 1.68 s. Keys one after another from the death, never 0.4 s apart: Up, then Z and X in turn, 13 presses of the two: all ignored, the next life at 4.94 s; the Right arrow never let go, Z and X in turn, 9 presses: 4.90 s; Z alone, 15 presses: 4.92 s. So Z and X work, and the card ignores them for its whole 5 s while keys keep coming. The second look's build (`20261222-dd0f008-dirty`, where closing was "Good now") does the same (a first, coarser run: 4.40, 4.68 and 4.89 s): it is the rule of the first look, not a change of the code review. The hand-over's first item made it show: Up, then Z, then X, with no pause between them.
  - **Probed on 4.7.2 for the fix:** a held key's repeat events are no new press. 30 repeat ("echo") events of the Left arrow, and 30 of the Up arrow, made no action "just pressed" again, and Attack's key pressed meanwhile reported its press. So an arrow that is held never takes a close press away through the guard on a move action's tick.
  - **Asked and answered** (three option questions):
    - "When Z and X did not close the death card, how were you pressing the keys?" ("Keys quickly in a row"; "A key stayed held down"; "One press after a pause"; "I'm not sure"): "Keys quickly in a row", the option's text: "For example the Up arrow, then Z, then X, one after another without a real pause. Or Z tapped several times."
    - "Today Z or X closes the death card only after all keys have been up for 0.4 seconds. If you keep tapping Z, or keep an arrow held down, the card never closes early and waits out its 5 seconds. I measured this on the real web build; yesterday's build did the same. Should I change the rule?" ("Z or X always works after 1.5 s (Recommended)"; "Keep it as it is"; "Remove the pause"): "Z or X always works after 1.5 s (Recommended)", the option's text: "The 0.4-second pause is only needed in the first 1.5 seconds after a death, when leftover presses from the fight happen. After that, any new press of Z or X closes the card, even while tapping or holding an arrow. The arrows still never close it."
    - "The two small ember icons in the left bar (next to +0 and 0): after a death that takes your embers they become empty rings. In the new life the numbers stay at 0 and the rings turn back into solid dots. Did that look right to you?" ("Yes, it looks fine"; "I did not notice"; "Something looked wrong"): "Yes, it looks fine", the option's text: "Rings after the death, solid dots again in the new life." The hand-over's "fill again" had meant the two icons, not the numbers; nothing changes there.
  - **Built:** `FreshPress.OPEN_TICKS` 90. A fresh Jump or Attack counts once the hands were off for 0.4 s, as before, or from the screen's 90th tick on with no quiet before it. The screen's age is its own count of polls; the card does not poll in a pause, so the age stands still there. The guard on a move action's tick stays in both cases: the arrows never close the card. Nothing else changed: the lock of 0.6 s, the 5 s, a held button is no press.
  - **Tests** (`smoke_death_card`, 216 checks, 16 new): Jump and Attack mashed from the death on are ignored on ticks 2, 34 and 66 and the next press closes the card; a fresh Attack with a move key held since the death leaves the card up on tick 89 and closes it on tick 90; a pause of 40 ticks is no time on the card; the six other actions pressed past 1.5 s close nothing; with real key events, Left held since before the death, the Up arrow past 1.5 s leaves the card up and Z, then X in a second run, closes it. The old check "Jump and Attack mashed for 128 ticks: the card stays" was the rule sonlm changed, and is gone.
  - **Red-checks, each in a throwaway copy:** the new rule removed: 5 FAIL; one tick early (89): 1 FAIL; one tick late (91): 1 FAIL; the age counted in engine ticks, which run on in a pause: 2 FAIL; the arrows' guard skipped past 1.5 s: 2 FAIL; a held button counted past 1.5 s: 10 FAIL; any gameplay button past 1.5 s: 1 FAIL.
  - **After it:** `./run_tests.sh` `== ALL GREEN (45 tests)`, 4,425 checks (4,409 before), 0 FAIL, no error line. `tools/export.sh` `== BUILD OK builds/20261223-0db1b9b-dirty` (web smoke 7 passed). The same browser run on that build: keys one after another from the death: Z at 1.38 s still ignored, X at 1.69 s closes it, the next life at 1.77 s; the Right arrow never let go: Z at 1.54 s closes it, 1.61 s; Z alone: the press at 1.49 s on that clock closes it, 1.55 s (the clock starts 2 to 5 ticks after the death, so that press is past tick 90, which the headless test holds to the tick); the Up arrow tapped 14 times in 4.4 s closes nothing, the next life by itself at 4.93 s; hands off for 1 s, then Z or X: 1.16 and 1.13 s, as before.
  - **Saving:** "Should I save this?" ("Commit and push (Recommended)"; "Commit only"; "Not yet"): "Commit and push (Recommended)".
  - **The clean build, the same browser run** (`builds/20261223-c0c995c`, from the pushed commit `c0c995c`): keys one after another from the death: X at 1.66 s closes it, the next life at 1.77 s; the Right arrow never let go: Z at 1.53 s, 1.63 s; Z alone: 1.58 s; hands off for 1 s, then Z or X: 1.17 and 1.07 s; the Up arrow tapped 14 times: nothing, the next life by itself at 5.02 s. With the Up arrow held down, Z did nothing and X closed the card: the ledger's note for Story 1.31 (an action reports a press only for its first key).
  - **sonlm's look at it (2026-12-23, build `20261223-c0c995c`).** Handed over as three things to try: A, die and keep tapping Z or X without stopping (the card should close about a second and a half after the death); B, die, hands off for a moment, then Z once (it should close at once); C, die and tap the Up arrow a few times (the card should stay). The one leftover was named too: Z does nothing while the Up arrow is held down. sonlm's words: "It work normally now". Read as (the agent's reading): Z and X close the card as sonlm expects, and nothing looked wrong; no answer was given item by item, so C is held by the tests and the browser run, not by this look. The look is closed.

### File List

New:
- `game/scripts/ui/kit/fresh_press.gd`
- `game/scripts/ui/kit/fresh_press.gd.uid`
- `game/scripts/ui/screens/death_card.gd`
- `game/scripts/ui/screens/death_card.gd.uid`
- `game/scripts/ui/screens/respawn_reveal.gd`
- `game/scripts/ui/screens/respawn_reveal.gd.uid`
- `game/tests/respawn.gd`
- `game/tests/respawn.gd.uid`
- `game/tests/smoke_death_card.gd`
- `game/tests/smoke_death_card.gd.uid`

Changed:
- `_bmad-output/game-architecture.md`
- `_bmad-output/implementation-artifacts/1-29-death-card-and-the-field-journal-death-line.md`
- `_bmad-output/implementation-artifacts/deferred-work.md`
- `_bmad-output/implementation-artifacts/sprint-status.yaml`
- `_bmad-output/narrative-design.md`
- `_bmad-output/planning-artifacts/epics.md`
- `_bmad-output/planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/decision-log.md`
- `_bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/DESIGN.md`
- `_bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/EXPERIENCE.md`
- `_bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/mockups/key-death-card.html` (code review)
- `_bmad-output/project-context.md`
- `docs/architecture.md`
- `docs/component-inventory.md`
- `docs/development-guide.md`
- `docs/source-tree-analysis.md`
- `game/scripts/core/fx.gd`
- `game/scripts/rules/slot_state.gd`
- `game/scripts/ui/gutters.gd`
- `game/scripts/ui/hud/hud_art.gd`
- `game/scripts/ui/hud/hud_embers.gd`
- `game/scripts/ui/screen_router.gd`
- `game/scripts/world/world.gd`
- `game/tests/screenshot.gd`
- `game/tests/smoke_anchors.gd`
- `game/tests/smoke_dev_boot.gd`
- `game/tests/smoke_dev_tools.gd`
- `game/tests/smoke_embers.gd`
- `game/tests/smoke_flare.gd`
- `game/tests/smoke_health.gd`
- `game/tests/smoke_hud.gd`
- `game/tests/smoke_hud_alert.gd`
- `game/tests/smoke_hud_chain.gd`
- `game/tests/smoke_palettes.gd`
- `game/tests/smoke_perf.gd`
- `game/tests/smoke_room_swap.gd`
- `game/tests/smoke_world.gd`
- `game/tests/strings_check.gd`
- `game/tests/test_fx.gd`
- `game/tests/test_saves.gd`
- `game/tests/test_state.gd`
- `game/tests/test_strings.gd`
- `game/text/strings.csv`
- `game/text/strings.en.translation`

## Change Log

- 2026-12-22: Story file created (`gds-create-story`), ready-for-dev. Tasks 2 and 4 were tried in a throwaway copy of the game first; nothing from it is in the repo. sonlm answered both open questions the same day: no extra line when nothing was dropped, and the card stays 5 s, not about 3 s.
- 2026-12-22: Built (Tasks 1–8): the death card, World's wait, the death log, the ember rows' count, the 12 `DEATH_` strings as sonlm approved them. `61a127f`, `dd0f008`.
- 2026-12-22: Changed after sonlm's first laptop look: only Jump or Attack closes the card, once every gameplay button has been up for 0.4 s (AC6, D3), and the next life opens as a circle of light from the diver (new `RespawnReveal`).
- 2026-12-22: The second laptop look passed: closing and coming back feel right, and the letters stay at 8 px. Status review.
- 2026-12-22: Code review (three layers; 2 decisions, 14 patches, 1 deferred, 10 dismissed; Review Findings). sonlm decided both the same evening: the ember icons are fixed, and the Crawler's, the Hoverer's and the Spikes' first rows are kept for now ("Definitely might change later but keep them for now").
- 2026-12-23: All 14 patches and the icon fix applied and red-checked. Visible changes: the Up arrow no longer closes the death card (it is bound to Jump as well), and the emptied ember icons keep the icons' 20-tick clock, so they stay 14 ticks into a life restarted at the earliest tick. Also: `World.skip_death()` refuses in a paused tree, a loaded death log is held to the death count, the reveal picks its picture once, `DEATH_TEXTS` holds the card's words, the reveal's tests can now fail, and the documents agree with the build. A second ledger line: the three kept rows, Owner Story 2.10. Suite `== ALL GREEN (45 tests)`, 4,409 checks; `== BUILD OK builds/20261223-0b42e15-dirty`. Status done; a laptop look at the two visible changes is open.
- 2026-12-23: sonlm's look at build `20261223-0db1b9b`: "I dont think Z and X close it". Measured on the web build: keys pressed quickly in a row never left the 0.4 s of quiet, so the card ignored every Z and X for its 5 s (the second look's build did the same). sonlm chose "Z or X always works after 1.5 s": `FreshPress.OPEN_TICKS` 90, a fresh Jump or Attack needs no quiet before it from the card's tick 90 on; the arrows still never close it. The ember icons: "Yes, it looks fine". Suite `== ALL GREEN (45 tests)`, 4,425 checks; `== BUILD OK builds/20261223-0db1b9b-dirty`. Status stays done; sonlm's look at the new rule is open.
- 2026-12-23: sonlm's look at the new rule, build `20261223-c0c995c`: "It work normally now". Closed; nothing changed in the game after it.
