---
title: 'Experiment: Down in the air means down (short pogo bounce + fast fall)'
type: 'feature'
created: '2026-11-28'
status: 'in-review'
baseline_commit: '49b12522a731a83e4834ad5fd5afa1e3de2fc839'
context:
  - '{project-root}/_bmad-output/project-context.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Every pogo hit throws the player up about 50 px and the fall is floaty, so it takes about 0.8 s to get back to the height of the hit. In a game about descending the player has no way to choose speed (sonlm, 2026-11-28).

**Approach:** Holding Down in the air means "down" (option 1, chosen by sonlm): a pogo hit taken with Down held bounces about half as high, and a fall with Down held uses full gravity and a higher top speed. With Down released everything is exactly as today. It is an experiment on its own branch, judged by a laptop feel check.

## Boundaries & Constraints

**Always:**
- Down not held: every M1 movement and pogo number is unchanged, and the tests that pin them pass untouched.
- A new `PlayerInput` intent with a firm tilt threshold (0.6, as interact), never `down_held` (0.2): a stick leaning less than about 37° below level must not fast-fall. A full diagonal reads 0.71 on ↓ and counts as Down; the pad rule is tuned when pads arrive, Story 1.37 (sonlm, 2026-11-28, after the review).
- Two new `Tuning` keys, read through `Game.tuning.f()`: the Down-held bounce and the Down-held top fall speed. The GDD tables change with them, marked as an experiment.
- The short bounce still adds a link, refills the dash and the cling grace, and plays the same hitstop and effects as any pogo hit.
- Flash cap (NFR8): with Down held, bouncing between two targets on one row keeps hits at least `Spec.POGO_GAP_MIN` apart in real time, shown by a test; the bounce value has a floor in `test_tuning`. Held by a re-arm delay: after a hit taken with Down held, the next attack cannot start for 20 ticks (1/3 s of real time), so the cap holds by construction (sonlm, 2026-11-28, after the review).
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
| Fast fall | falling, Down ≥ 0.6 | gravity ×1.0 (no ×0.6 float), top speed 330 px/s; below 0.6 the M1 fall (×0.6, 210) | N/A |
| Release mid-fall | at 330 px/s, Down released | speed drops by gravity each tick to 210, then stays | N/A |
| Short bounce | pogo hit, Down held on that tick | bounce −210 px/s (apex ≈ 24 px), +1 link, dash refilled; not held: −300 (M1) | N/A |
| Rising | Down held or pressed during a jump or a bounce | the rise is unchanged; fast fall starts at the apex | N/A |
| Floor | Down held on the floor, or still held when landing on a station | no movement change; no rest (the existing arm rule) | N/A |
| Wall | Down + Jump at a wall | no cling, as today (Down drops off a wall) | N/A |
| Dash / lock | Down held in a dash; `lock()` | the dash still ignores gravity; a locked intent is false | N/A |

</frozen-after-approval>

## Code Map

- `game/scripts/actors/player_input.gd` -- intents; add `fast_fall_held` (sampled, cleared in `_clear()`)
- `game/scripts/actors/player.gd` -- `_handle_vertical()` (gravity + fall cap), `_on_pogo_hit()` (bounce)
- `game/scripts/rules/tuning.gd` -- consts + `BASE`; add `fast_fall_max`, `short_pogo_velocity`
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
- [ ] `tools/export.sh` -- build from the branch for the laptop -- the feel check needs a build

**Acceptance Criteria:**
- Given the full suite, when `./run_tests.sh` runs, then it ends `== ALL GREEN` with no existing test edited except the key count and the all-off list.
- Given a build from `exp/down-in-air`, when sonlm plays it, then the feel-check questions in Design Notes get an answer and the branch is merged, tuned or dropped by sonlm's call.

## Spec Change Log

- **2026-11-28, review loop 1.** *Finding (all three reviewers; confirmed by a probe):* the flash-gap test and the `2 × |bounce| / gravity` floor both assumed a first-contact hit. At a capped chain the pogo box (43 px of reach) stays in the row for the whole 24 px bounce, so a late hit and a timed step to a neighbour gave two counted hits 19 frames apart (floor 20); the full bounce gave 25 or more. Raising the bounce cannot fix it short of the full bounce: the spec's Ask First. *Amended:* sonlm chose a re-arm delay (20 real ticks after a Down-held hit before the next swing can start); the frozen flash-cap line and the stick line were updated on sonlm's answers, two tasks added. *Avoids:* a guarantee that held only on the test's own trajectory. *KEEP:* everything already built (the intent, the two tuning keys, the fall and brake rule, the short bounce read on the hit tick, the cling-start fix, every existing test case and doc row); the floor in `test_tuning` stays, described as a floor on the rebound, never as the guarantee.

## Design Notes

- **Values.** −210 px/s is an apex of about 24 px (half of 50); back at the hit's height in 0.47 s of game time instead of 0.76 s (measured: 32 frames, 0.53 s of real time with the hitstop). 330 px/s is the fall speed M1 had before the playtest slowed it to 210 "so a dive reads"; here it is opt-in.
- **Cost of speed.** The camera trails a faster faller: about 164 px visible below the player at 330 px/s (0.5 s of warning) against 179 px at 210 (0.85 s). Pillar 1: speed is the player's risk to take.
- **Lurker.** A normal fall (210) already outruns a hunt (95 px/s); the fast fall widens that margin. No rule changes; a feel-check question.
- **Flash cap.** The cooldown alone allows hits 0.29 s apart; the full bounce keeps them apart by lifting the pogo box out of the row (`fx.gd`). The short bounce does not once Blade Bloom has grown the box, so the cap is held by the re-arm delay (20 real ticks after a Down-held hit before a swing can start; review loop 1). The floor in `test_tuning` only keeps the bounce a real bounce.
- **Feel-check questions:** (1) Does Down give real control of the descent? (2) Is the short bounce still high enough to steer to the next target? (3) Players who hold ↓ + Attack by habit always get the short bounce: help or trap? (4) Should Down pressed after the hit also cut the rise? (5) Does outrunning a lurker by fast fall feel too safe? (6) A flare thrown in a fast fall is left behind (it caps at 210 px/s): good (it lures upward) or wrong?

## Verification

**Commands:**
- `cd game && ./run_tests.sh` -- expected: `== ALL GREEN`
- `godot --headless --path game res://tests/runner.tscn -- res://tests/smoke_fast_fall.gd` -- expected: `PASS`
- `tools/export.sh` -- expected: `BUILD OK`

**Manual checks (if no CLI):**
- sonlm's laptop feel check on the branch build, against the five questions above.

## Suggested Review Order

**The mechanic**

- The fall: Down trades the float for full gravity and a higher cap; a release brakes.
  [`player.gd:291`](../../game/scripts/actors/player.gd#L291)

- The bounce: read on the tick of the hit; the short one arms the re-arm delay.
  [`player.gd:349`](../../game/scripts/actors/player.gd#L349)

- The intent: its own firm threshold, never the 0.2 wall-drop one.
  [`player_input.gd:15`](../../game/scripts/actors/player_input.gd#L15)

- The two values the feel check tunes.
  [`tuning.gd:26`](../../game/scripts/rules/tuning.gd#L26)

**The flash cap (review loop 1)**

- Why 20 real ticks, and why it is local and not a tuning key.
  [`player.gd:30`](../../game/scripts/actors/player.gd#L30)

- Where a waiting Attack press is held back.
  [`player.gd:321`](../../game/scripts/actors/player.gd#L321)

- The late, deep hit that measured 18 and 19 frames without the delay.
  [`smoke_fast_fall.gd:664`](../../game/tests/smoke_fast_fall.gd#L664)

- The delay itself, with a normal-bounce control.
  [`smoke_fast_fall.gd:575`](../../game/tests/smoke_fast_fall.gd#L575)

**A fix the mechanic made necessary**

- Down beside a wall no longer starts a cling that ate the waiting Jump.
  [`player.gd:252`](../../game/scripts/actors/player.gd#L252)

- Its test, which fails without the fix.
  [`smoke_fast_fall.gd:423`](../../game/tests/smoke_fast_fall.gd#L423)

**The written rule**

- GDD: the Fast fall row, then the Short bounce bullet ten lines down.
  [`gdd.md:124`](../planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/gdd.md#L124)

- The decision log: the numbers, the review finding, sonlm's two answers, the feel-check questions.
  [`decision-log.md:327`](../planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/decision-log.md#L327)

- Three ledger items with owners (Story 1.30, Story 1.37, the merge).
  [`deferred-work.md:351`](deferred-work.md#L351)

**Tests and pins**

- Fall speeds and the release brake, tick by tick, against GDD literals.
  [`smoke_fast_fall.gd:156`](../../game/tests/smoke_fast_fall.gd#L156)

- Gear can't push the bounce under its floor or turn Down into a brake.
  [`test_tuning.gd:247`](../../game/tests/test_tuning.gd#L247)
