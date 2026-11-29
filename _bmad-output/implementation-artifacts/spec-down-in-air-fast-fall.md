---
title: 'Experiment: Down in the air means down (fast fall; the short pogo bounce removed 2026-11-29)'
type: 'feature'
created: '2026-11-28'
status: 'done'
baseline_commit: '49b12522a731a83e4834ad5fd5afa1e3de2fc839'
context:
  - '{project-root}/_bmad-output/project-context.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Every pogo hit throws the player up about 50 px and the fall is floaty, so it takes about 0.8 s to get back to the height of the hit. In a game about descending the player has no way to choose speed (sonlm, 2026-11-28).

**Approach:** Holding Down in the air means "down" (option 1, chosen by sonlm): a fall with Down held uses full gravity and a higher top speed. With Down released everything is exactly as today. It is an experiment on its own branch, judged by a laptop feel check. *Renegotiated by sonlm at the feel check, 2026-11-29:* the first build also bounced a pogo hit about half as high with Down held; that is removed (too short to steer, and in the way of a Down held by habit), and the top speed is 270 px/s, not 330 (what comes up from below was hard to dodge).

## Boundaries & Constraints

**Always:**
- Down not held: every M1 movement and pogo number is unchanged, and the tests that pin them pass untouched.
- A new `PlayerInput` intent with a firm tilt threshold (0.6, as interact), never `down_held` (0.2): a stick leaning less than about 37° below level must not fast-fall. A full diagonal reads 0.71 on ↓ and counts as Down; the pad rule is tuned when pads arrive, Story 1.37 (sonlm, 2026-11-28, after the review).
- One new `Tuning` key, read through `Game.tuning.f()`: the Down-held top fall speed (the Down-held bounce was a second key until 2026-11-29). The GDD table changes with it, marked as an experiment.
- A pogo hit is the same with Down held or not: the M1 bounce, a link, the dash and the cling grace refilled, the same hitstop and effects (sonlm, 2026-11-29).
- Flash cap (NFR8): Down brings no second counted hit closer than the game has without it, shown by a test: from a hit to the top of its bounce, which is later than `Spec.POGO_GAP_MIN`, every tick is the same with Down held. (The re-arm delay and the bounce floor went with the short bounce, sonlm 2026-11-29. The game without Down does not hold the cap in one measured case, a late, deep hit at a capped chain: ledger, Story 1.30.)
- Releasing Down in a fast fall slows to the normal top speed over a few ticks, never in one tick.

**Ask First:**
- The flash-gap test fails at the chosen bounce and raising the bounce does not fix it.
- Any change to an existing tuning value, a `Spec` threshold, `smoke_bot`, the camera or the lurker.

**Never:**
- No new key, button or chord; no visual or sound effect; no tutorial text.
- No change to the lurker, the camera lead, room files or `Spec`.
- Not merged into `feat/m2-e1` before sonlm's feel check; Story 1.24's laptop look stays on build `20261127-673dc56`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fast fall | falling, Down ≥ 0.6 | gravity ×1.0 (no ×0.6 float), top speed 270 px/s (330 until 2026-11-29); below 0.6 the M1 fall (×0.6, 210) | N/A |
| Release mid-fall | at 270 px/s, Down released | speed drops by gravity each tick to 210, then stays | N/A |
| Pogo with Down held | pogo hit, Down held on that tick | the M1 bounce, −300 px/s, +1 link, dash refilled, exactly as without Down (the −210 short bounce was removed 2026-11-29) | N/A |
| Rising | Down held or pressed during a jump or a bounce | the rise is unchanged; fast fall starts at the apex | N/A |
| Floor | Down held on the floor, or still held when landing on a station | no movement change; no rest (the existing arm rule) | N/A |
| Wall | Down + Jump at a wall | no cling, as today (Down drops off a wall) | N/A |
| Dash / lock | Down held in a dash; `lock()` | the dash still ignores gravity; a locked intent is false | N/A |

</frozen-after-approval>

## Code Map

- `game/scripts/actors/player_input.gd` -- intents; add `fast_fall_held` (sampled, cleared in `_clear()`)
- `game/scripts/actors/player.gd` -- `_handle_vertical()` (gravity + fall cap), `_on_pogo_hit()` (bounce)
- `game/scripts/rules/tuning.gd` -- consts + `BASE`; add `fast_fall_max` (and `short_pogo_velocity`, removed 2026-11-29)
- `game/tests/test_tuning.gd` -- pins `BASE` at 40 keys and `M2_KEYS`; home of the bounce floor
- `game/tests/smoke_player_input.gd` -- the all-intents-off check after `lock()` (line 651)
- `game/tests/smoke_moves.gd`, `room_harness.gd`, `spec.gd` -- patterns for the new smoke test; `POGO_GAP_MIN` (read only)
- GDD `gdd.md` (Movement table, pogo bullets, Controls "Move" row), `epics.md` FR1 / FR4, `docs/component-inventory.md`, `project-context.md` -- the written rule

## Tasks & Acceptance

**Execution:**
- [x] `game/scripts/rules/tuning.gd` -- add `FAST_FALL_MAX := 330.0` and `SHORT_POGO_VELOCITY := -210.0` with unit + intent comments, list both in `BASE` -- the two values the feel check tunes
- [x] `game/scripts/actors/player_input.gd` -- add `fast_fall_held` (↓ raw strength ≥ a new `FAST_FALL_TILT := 0.6`), cleared by `_clear()` -- firm threshold, lock-safe
- [x] `game/scripts/actors/player.gd` -- fall: with the intent, full gravity and the `fast_fall_max` cap; above the current cap, slow by gravity per tick instead of clamping; hit: `short_pogo_velocity` when the intent is held -- the mechanic
- [x] `game/tests/smoke_fast_fall.gd` (+ a test room under `game/tests/rooms/` if needed) -- one case per matrix row, plus the flash-gap case: two hoverers on one row, Down held, Attack pressed every tick, at chain 0 and at a high chain, gap ≥ `Spec.POGO_GAP_MIN` -- the proof
- [x] `game/tests/test_tuning.gd` -- 42 keys, both in `M2_KEYS`, `fast_fall_max` > `max_fall`, the short bounce smaller than the full one, and the floor: 2 × |short bounce| / gravity ≥ `Spec.POGO_GAP_MIN` -- a later tuning can't break the flash cap
- [x] `game/tests/smoke_player_input.gd` -- the threshold (0.59 no, 0.6 yes) and the all-off check after `lock()` -- the intent's contract
- [x] GDD, `epics.md` FR1 / FR4, `docs/component-inventory.md`, `project-context.md` -- the new rows and rule, marked "experiment, 2026-11-28, feel check pending" -- change a value → update the GDD
- [x] `game/scripts/actors/player.gd` + `game/tests/smoke_fast_fall.gd` -- the re-arm delay (20 real ticks after a Down-held hit before a swing can start) and its tests: the late, deep hit at a capped chain that measured 19 frames now gives 20 or more; a normal bounce re-arms as before -- review loop 1
- [x] code comments, GDD, decision log, `epics.md`, `docs/`, `project-context.md` -- the re-arm rule and the corrected stick wording -- review loop 1
- [x] `tuning.gd`, `player.gd`, `player_input.gd`, `test_tuning.gd`, `smoke_fast_fall.gd`, GDD, decision log, `epics.md`, UX, `docs/`, `project-context.md` -- the feel check's tune (sonlm, 2026-11-29): `SHORT_POGO_VELOCITY`, the re-arm and the rebound floor removed, `FAST_FALL_MAX` 270; the test compares the rise tick for tick with and without Down and the next swing's start -- feel check 1
- [x] `tools/export.sh` -- build from the branch for the laptop -- the feel check needs a build (done: `builds/20261128-5e95664`, BUILD OK, from commit 5e95664, the build for the feel check; `builds/20261128-c84c458` was the build before the review of the fix)
- [x] `tools/export.sh` -- the build for the second feel check, after the 2026-11-29 tune (done: `builds/20261129-4ed97c2`, BUILD OK, from commit 4ed97c2; the suite ran `== ALL GREEN (39 tests)`, 3252 ok, on e32e9a4, and the merge after it changed only the ledger)

**Acceptance Criteria:**
- Given the full suite, when `./run_tests.sh` runs, then it ends `== ALL GREEN` with no existing test edited except the key count and the all-off list.
- Given a build from `exp/down-in-air`, when sonlm plays it, then the feel-check questions in Design Notes get an answer and the branch is merged, tuned or dropped by sonlm's call.

## Spec Change Log

- **2026-11-28, review loop 1.** *Finding (all three reviewers; confirmed by a probe):* the flash-gap test and the `2 × |bounce| / gravity` floor both assumed a first-contact hit. At a capped chain the pogo box (43 px of reach) stays in the row for the whole 24 px bounce, so a late hit and a timed step to a neighbour gave two counted hits 19 frames apart (floor 20); the full bounce gave 25 or more. Raising the bounce cannot fix it short of the full bounce: the spec's Ask First. *Amended:* sonlm chose a re-arm delay (20 real ticks after a Down-held hit before the next swing can start); the frozen flash-cap line and the stick line were updated on sonlm's answers, two tasks added. *Avoids:* a guarantee that held only on the test's own trajectory. *KEEP:* everything already built (the intent, the two tuning keys, the fall and brake rule, the short bounce read on the hit tick, the cling-start fix, every existing test case and doc row); the floor in `test_tuning` stays, described as a floor on the rebound, never as the guarantee.
- **2026-11-28, after review loop 1.** The first acceptance line ("no existing test edited except the key count and the all-off list") is no longer exact: `smoke_player_input.gd`'s lock case also presses and releases ↓ so its all-off read means something, and it gained the tilt case; `test_tuning.gd` gained two gear floors. No existing assertion was loosened or removed. Status stays `in-review`, not `done`, until sonlm's feel check answers the second acceptance line (suite `== ALL GREEN (39 tests)`, 3262 ok, on 5e95664).
- **2026-11-28, review of the fix.** *Finding (one fresh reviewer on the loop-1 delta):* the docs said the re-arm costs "about 3 ticks more than the cooldown already allows"; it costs about 2 to 15, by how late in its swing the hit landed, and a press in about its first 13 ticks is dropped. It also held back a slash on the floor, which can never be a counted hit. *Amended:* the numbers in every doc and comment; the delay holds back air swings only; the sweep now asserts its premises and that it binds (smallest gap 20 frames); a coyote jump beside a wall with Down held is pinned. *KEEP:* the 20 real ticks from the hit, local to `player.gd`.

- **2026-11-29, sonlm's feel check (build `20261128-5e95664`), the intent renegotiated.** *Answers:* Down gives the control asked for; the short bounce is too short to steer and gets in the way of a Down held by habit; Down after the hit not cutting the rise is fine; at 330 px/s what comes up from below is hard to dodge (sonlm confirmed the reading); the flare left behind is not a problem; the question about a swallowed press was not understood. *Chosen by sonlm from option lists:* remove the short bounce; fast fall 270 px/s. *Amended:* the frozen block's Approach, key count, pogo, flash-cap and matrix lines, each marked 2026-11-29; `short_pogo_velocity`, `Player.SHORT_BOUNCE_REARM_TICKS` and `rebound_errors()` are gone; `smoke_fast_fall` lost the re-arm and short-bounce cases and the deep-hit sweep, and gained the tick-for-tick rise comparison and the swing-to-swing check. *Found on the way, deferred with an owner:* the deep-hit sweep with the full bounce and Down never pressed gives two counted hits 18 frames apart at a capped chain, so the hole is the base game's (ledger, Story 1.30); Down makes the late press that reaches it easier to get and adds no closer hit. *KEEP:* the firm 0.6 threshold, the brake on release, no cling with Down held, `fall_cap_errors()`, the experiment marks in the docs until the second feel check.

- **2026-11-29, sonlm's second feel check (build `20261129-4ed97c2`): kept.** 270 px/s is fast enough to hold Down for, what comes up can be dodged, and the full bounce feels right with Down held by habit. Merged into `feat/m2-e1` (299eab4); the ledger's merge item is done in the commit after it (`Spec.FAST_FALL_MAX`, the comments, the marks). The flash cap's hole is closed on the base game by the hit burst's rate cap (sonlm chose to limit the effects; decision log 2026-11-29, `smoke_burst`), which also makes this spec's flash-cap line hold for every hit. Status `done`.

## Design Notes

- **Values.** 270 px/s is halfway between the M1 fall (210) and the fall M1 had before its playtest (330), which the first build used and the feel check found hard to dodge at. A pogo's bounce is M1's with Down held or not; with Down held all the way the player is back at the hit's height 43 ticks (0.72 s) after it, against about 0.8 s without.
- **Cost of speed.** The camera trails a faster faller: about 171 px visible below the player at 270 px/s (0.63 s of warning) against 179 px at 210 (0.85 s). Pillar 1: speed is the player's risk to take.
- **Lurker.** A normal fall (210) already outruns a hunt (95 px/s); the fast fall widens that margin. No rule changes; a feel-check question.
- **Flash cap.** Down changes nothing from a hit to the top of its bounce (24 ticks, longer than the cap's 20), so it brings no second counted hit closer than the game has without it. The game without Down has one measured hole (a late, deep hit at a capped chain: 18 frames; ledger, Story 1.30), and at 270 px/s the late press that reaches it is easier to get.
- **Feel-check questions (second check, after the 2026-11-29 tune):** (1) Does Down still give real control of the descent at 270 px/s, or is it now too little to be worth holding? (2) Can what comes up from below be dodged at 270? (3) With Down held by habit, does the full bounce now feel right? The first check answered the rest: Down after the hit not cutting the rise is fine, and the flare left behind is not a problem.

## Verification

**Commands:**
- `cd game && ./run_tests.sh` -- expected: `== ALL GREEN`
- `godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_fast_fall.gd` -- expected: `PASS`
- `tools/export.sh` -- expected: `BUILD OK`

**Manual checks (if no CLI):**
- sonlm's laptop feel check on the branch build, against the five questions above.

## Suggested Review Order

**The mechanic (after the 2026-11-29 tune)**

- The fall: Down trades the float for full gravity and a higher cap; a release brakes.
  [`player.gd:290`](../../game/scripts/actors/player.gd#L290)

- The bounce: the same with Down held or not; the short one and its delay are gone.
  [`player.gd:340`](../../game/scripts/actors/player.gd#L340)

- The intent: its own firm threshold, never the 0.2 wall-drop one.
  [`player_input.gd:15`](../../game/scripts/actors/player_input.gd#L15)

- The one value left to tune, 270, with why it is no longer 330.
  [`tuning.gd:26`](../../game/scripts/rules/tuning.gd#L26)

**The flash cap**

- From a hit to the top of its bounce, Down changes no tick: compared run against run.
  [`smoke_fast_fall.gd:306`](../../game/tests/smoke_fast_fall.gd#L306)

- The next swing starts on the cooldown with Down as without: no delay is left.
  [`smoke_fast_fall.gd:684`](../../game/tests/smoke_fast_fall.gd#L684)

- First contact on one row, at a fresh and at a capped chain.
  [`smoke_fast_fall.gd:592`](../../game/tests/smoke_fast_fall.gd#L592)

- The hole found on the way, which the game has without Down: 18 frames, owner Story 1.30.
  [`decision-log.md:343`](../planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/decision-log.md#L343)

**A fix the mechanic made necessary**

- Down beside a wall no longer starts a cling that ate the waiting Jump.
  [`player.gd:241`](../../game/scripts/actors/player.gd#L241)

- Its test, which fails without the fix.
  [`smoke_fast_fall.gd:471`](../../game/tests/smoke_fast_fall.gd#L471)

**The written rule**

- GDD: the Fast fall row.
  [`gdd.md:124`](../planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/gdd.md#L124)

- The first build's story: the numbers, the review findings, sonlm's answers.
  [`decision-log.md:327`](../planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/decision-log.md#L327)

- Ledger items with owners (Story 1.30, Story 1.37, the merge).
  [`deferred-work.md:351`](deferred-work.md#L351)

**Tests and pins**

- Fall speeds and the release brake, tick by tick, against GDD literals.
  [`smoke_fast_fall.gd:171`](../../game/tests/smoke_fast_fall.gd#L171)

- Gear can't turn Down into a brake.
  [`test_tuning.gd:240`](../../game/tests/test_tuning.gd#L240)
