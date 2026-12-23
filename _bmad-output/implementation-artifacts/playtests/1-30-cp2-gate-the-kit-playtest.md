# Playtest: CP2 gate, the kit (Story 1.30)

**Build:** A `20261223-722e07e` (commit `722e07e` on `feat/m2-e1`; the candidate) · B `20261223-45e09e1` (commit `45e09e1` on the local branch `exp/cp2-feel-b`: camera kick 4.5 px, squash (0.65, 1.45) at 8/s; never merged, never pushed), its debug page copied to `builds/20261223-722e07e/web_debug_b/` · C and D (after round 3; `722e07e` with uncommitted edits in a scratch worktree, `20261223-722e07e-dirty`, never committed): `web_debug_c/` and `web_debug_d/` beside it, see "Pages C and D" · **Dates:** 2026-12-23: rounds 1 to 4 were handed over and **answered from memory, not played** (see "What happened on 2026-12-23"); the play itself: <each session> · **Played by:** sonlm (not blind) · **Machines:** <when it is played>

Everything under "What was tried before the hand-over" ran on `20261223-b4b0b39-dirty`: the working tree before the commit, exported for the try-out only and never handed over. The same scripts ran again on build A and on page B; their lines are under "Build A and page B: the same steps again".

## Questions

1. Do HP, Flare Toss and lantern anchors keep deaths fair?
2. Does tap against hold on Light feel overwhelming mid-chain?
3. Does an instant mid-air Snuff become a free bank every time an eye opens?
4. The defaults D1, D3, D4, D8, D11, the hit flash and the bank burst: keep or change?
5. The bank-heal threshold (A1) and the Ember Cache glow radius (A8): confirm or retune?
6. Do J2 and J3 play end to end?

## Automated gate

The gate, on the clean tree at `722e07e`, the commit build A is exported from (2026-12-23):

- `cd game && ./run_tests.sh`: `== ALL GREEN (45 tests)`, 4526 `ok`, 0 `FAIL`, exit 0 (9 min 43 s). The tree was still clean after it.
- `smoke_bot` alone: `bot m1_shaft: frame 2462, best 20, exit down, y=105, hp 3/4`; `m1_shaft: on the bot's line two pogo hits are never under 0.333 s of real time apart (Spec.POGO_GAP_MIN, NFR8; closest 0.800 s over 38 hits)`.
- `tools/export.sh`: `== BUILD OK builds/20261223-722e07e, web download 11.1 MB (gzip; raw 40.9 MB), licences in 4 folders, PCK files windows 148 / linux 148 / web 148 / web_debug 159, 122 s`; web smoke `7 passed (1.1m)`; the Linux release build was still running after 5 s with no error.
- Page B's build, from `45e09e1`: `== BUILD OK builds/20261223-45e09e1, …, 125 s`; web smoke `7 passed (1.0m)`. The test suite is not held on that branch (`test_tuning` pins the kick's 2.5 px and `smoke_burst` the stretch); it differs from `722e07e` in three lines of two files.

Before it, on 2026-12-23:

- **Baseline, a clean copy of `b4b0b39`** (before this story changed anything): `== ALL GREEN (45 tests)`, 4425 `ok`, 0 `FAIL`. `smoke_bot` alone: `bot m1_shaft: frame 2462, best 20, exit down, y=105, hp 3/4`; `m1_shaft: on the bot's line two pogo hits are never under 0.333 s of real time apart (Spec.POGO_GAP_MIN, NFR8; closest 0.800 s over 38 hits)`.
- **`smoke_bot` 20 times at once** (each with its own `user://`): 20 of 20 `SMOKE PASS`, every one `best 20, exit down, y=105, hp 3/4`. End frame 2461 (4 runs), 2462 (14), 2464 (1), 2465 (1); closest two pogo hits 0.800 s (17 runs), 0.783 s (3).
- **The working tree with this story's changes** (the floor fix, `--tune`, the two rooms, the picture tool): `== ALL GREEN (45 tests)`, 4526 `ok`, 0 `FAIL`. The bot's lines are the baseline's.
- **`tools/export.sh` from the working tree:** `== BUILD OK builds/20261223-b4b0b39-dirty, web download 11.1 MB (gzip; raw 40.9 MB), licences in 4 folders, PCK files windows 148 / linux 148 / web 148 / web_debug 159, 114 s`; web smoke `7 passed (55.6s)`.

## Found before the play

**A fresh start had no floor on its first tick** (found 2026-12-23 while trying round 2's first step in the real web debug build; Story 1.30 AC 3).

- What sonlm would have seen: `?room=m1_shaft&chain=10&hp=2` started with **three** hearts, the big number at 0 and 55 in the lower number on the left, and a jump gave nothing. The chain the address promises had been paid and banked on the start ledge before anything was drawn. Every `?chain=` address since Story 1.11 did this at a real start.
- Why: the engine builds a room's wall collision in a batched update from its message queue, and at a real start the first physics tick comes before that queue is first emptied (probed on 4.7.2). On tick 0 the diver had no floor, fell 0.25 px, and DevTools paid `--chain` as for a take-off; the landing one tick later banked it, with the heal. A test builds its room a frame before its first tick, and a respawn or a room swap is built in a deferred call, so only a real start differed and no test saw it.
- The fix: `Room._ready()` calls `walls.update_internals()`, so a room is solid in the call that adds it to the tree. `smoke_world` and `smoke_moves` hold it for World's first build, a swap and a room loaded standalone (red before the fix: all three "not blocked").
- After the fix, in the web debug build with real keys: two hearts and the number at 0 at the start; Z once: 10 in the air, three hearts 0.56 s after the press.
- The real game without `?chain=` was not changed by the fault in any way a player could see: on a copy, every creature of `m1_shaft` is in the same place after 240 ticks of a real start with and without the fix.

Nothing else the try-out found is a fault of the game. Five steps did not do what their first wording said, or lacked a condition; they are reworded below (round 3 step 1, round 4 steps 1 and 3, round 5 steps 1 and 4).

## What was tried before the hand-over (measured in the web debug build)

**How.** The build is served with `tools/web_smoke/serve.js` and opened in headless Chromium at 960 × 540 through Playwright. Keys are real key events (`keyboard.down` / `up`). An in-page wrapper around `requestAnimationFrame` reads the canvas right after the game's own frame, at one sample per view pixel (480 × 270), and counts: the lit pixels of each heart, the lit segments of the chain meter, the red frame's pixels against the same pixels at the start, red pixels in the edge eye's columns, the diver's white pixels, the lantern's box, the lower number's box. Headless Chromium draws 24 to 28 frames a second, so times are wall clock and are good to about 40 ms. The scratch scripts are not in the repo; each prints `ok` / `FAIL` lines.

Where a rule could be read tick by tick, the same steps also ran headless on the real `World` scene with the address's own options (scratch scripts, not tests): those numbers are in ticks (60 a second).

### Round 1: just play

Steps 3, 4 and 5 were tried; steps 1 and 2 are free play (the ways out at an eye are round 5's steps, tried there in the same shaft).

- **Step 5, the rest, in the release web build (the real game, no debug option):** four hearts, no lantern at the start. ↓ where the diver starts, beside the station: nothing. Two steps to the right, on the station, ↓: the small lantern at the bottom of the left side bar showed 106 ms after the press and stayed 982 ms. ↓ again: it showed again. Nothing on the page's console. After a reload of the page: four hearts again.
- **Steps 3 and 4, the first lantern post and the pile** (web debug page with `?chain=9`, only so that one hop on the start ledge puts 45 in the lower number; the first half fifteen times, the whole of it three times, the last as a script that ends `STEPS PASS`):
  - Z once on the start ledge: the lower number in the left side bar goes from 0 to 45.
  - → held, Z pressed near the ledge's end and held to the top of the jump, → held on: the diver lands on the short ledge of the right wall, on the lantern post, with four hearts (2.2 s after the jump). The post is lit and is the new place to wake up.
  - ← for half a second (off the ledge), then no key: the diver falls to the floor below. A floating thing touches it on the way in most runs (three hearts). A crawler walks on that floor: it hurts a diver that stands still about every 0.6 s and pushes it about 7 px each time. Dead after 3 to 12 s; when the pushes leave the diver on the very end of the floor the crawler needs a whole walk to come back. In two runs the pushes moved the diver off the floor's left end: it fell on, and the card named the floating thing and showed the second lantern post's ledge, far below.
  - The card, then X after two seconds: awake **at the lantern post**, four hearts, the lower number 0.
  - ← off the ledge again: on the floor below the lower number goes back up as the pile is touched. The pile lies where the diver last **stood**, not where it died in the air.
  - On this debug page the chain option pays its 9 links again in every life, and those 45 embers reach the lower number by themselves (a hit breaks the chain into it, or the landing banks it): the number ends at 90, 45 of them the pile's. The real game of round 1 has no such option.

### Round 2: the chain and the heart you earn

- **Step 1, `?room=m1_shaft&chain=10&hp=2`:** two hearts and the meter at 0 at the start. Z once: the meter shows 10 in the air; the third heart is back 0.56 to 0.72 s after the press; the text `x10 +55` shows over the diver.
- **Step 2, the same with `&set=reduce_flashing:true`:** the heart is back after 0.72 s, the same text. Frame by frame: with the setting off, a ring of light swells around the diver for a moment and many small sparks fly; with it on there is no ring and only a few faint sparks. The five large dots that fly to the left side bar are the same in both.
- **Step 3, `?hp=2`:** two hearts at the start; a hop gives nothing.
- **The three addresses for the heart number** (`?hp=2&tune=bank_heal_min:8`, `:12`, `:15`), each with a chain of the given length landed by a hop: at 8, a chain of 7 gives no heart and a chain of 8 gives one; at 12, chains of 10 and 11 give none and 12 gives one; at 15, 14 gives none and 15 gives one. With no `tune`, a chain of 8 gives none.
- What DevTools printed for each address is its own line, for example `[room] dev: tune bank_heal_min=12.0, hp 2, no slot loaded or saved`. A wrong key or value is one warning and the game starts with the number unchanged (`?tune=nothing:3`, `?tune=lurker_hunt_speed:fast`).

### Round 3: being hit, and hitting

- **Step 1 as first written did not work.** "Walk right off the ledge into the spikes" with → held from the start flies the diver into the spikes, and they put it back on the start ledge (the last place it stood); held on, the hearts go 4, 3, 2, 1, 0 at about 1.1, 1.9, 2.7 and 3.4 s. **As handed over:** tap → to step off the ledge and steer back ← under it: you land on the ledge below, where the crawler walks. Then walk → off that ledge to the floor and into the spikes, and let go when you are hurt.
  - Tried as one run, `STEPS PASS`: → for 0.38 s, then ←: hurt by the crawler 0.37 s later (three hearts). Then → held: hurt by the spikes 0.57 s later (two hearts); keys let go: alive, put back on the clean floor just left of the spikes.
  - On the frame of the first hit the whole diver is white (199 white pixels against 34 at rest); the second hit, 0.69 s after the first, shows no white (the white flash plays at most once a second, sonlm's rule of 2026-11-22). After each hit the diver is not drawn for one run of about 0.1 to 0.15 s (1016 to 1103 ms and 1665 to 1797 ms in that run), then it is drawn again: one dark run per hit.
- **Step 2, with `&set=reduce_flashing:true`:** the same two hits; no white frame; the diver is dimmed for about 0.1 s and then half-transparent to the end of its 0.6 s.
- **Step 3, `?room=hit_row&chain=15`:** the meter shows 15 as the diver leaves the ledge, then 16, 17, 18, 19, 20 with X pressed above the floating things.
- **Page B against page A**, the same keys on both for 9 s of bouncing (B here is a scratch copy of the working tree with only the two numbers changed; the page that is handed over is built in Task 7 and measured again):

  | | Page A (kick 2.5 px, stretch 0.75 × 1.3, back at 12/s) | Page B (kick 4.5 px, stretch 0.65 × 1.45, back at 8/s) |
  |---|---|---|
  | Frames in which the left wall's edge stood off its place (the kick, sideways) | 6 of 234, never more than 1 px<br>build A: 8 of 167, never more than 1 px | 25 of 229: 17 by 1 px, 8 by 2 px<br>the handed-over page B: 17 of 180: 12 by 1 px, 3 by 2 px, 2 by 3 px |
  | How long a kick lasts, by its rule (it fades at 20 px a second) | 0.125 s | 0.225 s |
  | The diver's white part, 9 × 20 px at rest: narrowest on a bounce | 7 px (on 9 frames)<br>build A: 7 px (on 6 frames) | 6 px (on 10 frames), 7 px on 11 more<br>the handed-over page B: 6 px (on 9 frames), 7 px on 5 more |
  | Frames with the diver 27 px tall or more | 5, each a single stray height | 15, among them 27 px on 7 and 29 px on 4 |

  The first line of each cell is the try-out (page B a scratch copy), the second the builds that are handed over. The two pages differ as their numbers say. Both kicks are small on screen: at most 1 px of the 480 px view on page A and 2 to 3 px on page B in the frames read (the browser drew about 25 frames a second, so a kick's first ticks can fall between two frames). The height row was not counted again on the handed-over builds: other white things near the diver (the slash, a creature's sparks) get into the box and make it taller on both pages (up to 40 px on A, 37 px on B in that run), so only the try-out's count is given, and the narrowest width is the cleaner sign of the stretch.
- **The busiest second** (the round's last question; measured headless on the game's own counters: a burst is a change of `Player.last_burst_frame`, a white flash a change of `last_white_frame`, a blink's dark run the sprite's alpha falling under a half; every window of 60 ticks was counted):

  | Run | Counted hits | Bursts (sparks, light, camera) | White flashes | Blink dark runs | The busiest second |
  |---|---|---|---|---|---|
  | The test bot's own line down the shaft (41.0 s) | 38, closest two 48 ticks apart | 41, closest two 20 ticks apart | 1 | 1 | 1 + 1 + 1 = **3** |
  | `hit_row`, chain 15, the bot's way of playing | 10 | 13 | 1 | 1 | 1 + 1 + 1 = **3** |
  | `hit_row`, chain 15, staying in each row until it is empty | 36, closest two 46 apart | 37 | 0 | 0 | 2 bursts = **2** |
  | `hit_row`, chain 15, X pressed every 14 ticks in the air | 43, closest two 29 apart | 44 | 0 | 0 | 3 bursts = **3** |
  | The shaft, X pressed every 14 ticks in the air | 68, closest two 18 apart | 66, closest two 22 apart | 0 | 0 | 3 bursts = **3** |
  | The shaft, X every 14 ticks and steering a little off the mark, so a floating thing is touched | 20 | 20, closest two 20 apart | 1 | 1 | 3 + 1 + 1 = **5** |

  No single effect passed its own limit in any run: at most 3 bursts, 1 white flash and 1 dark run in a second. Together they reached **5** in the busiest second that could be made (three bursts, the white flash and the blink's dark run, when a hit is taken in the middle of fast bouncing), and 3 on a clean run. The rules allow 6 at the very most: 3 bursts, 1 white flash and 2 dark runs (a second hit 0.6 s after the first).

### Round 4: the eye at the edge, and the ember pile

Both rooms were played to the end with real keys for each address; each run ends `STEPS PASS`. The same was run headless on the real `World`, in ticks.

- **`?room=cp2_eye&chain=9&hp=1`.**
  - → held: off the ledge, down, and a low wall stops the diver (tick 132). With → **and** Z held the diver goes over the wall, hangs on the far wall for a moment and drops into the spikes: dead about 2.6 s after Z goes down (tick 183, 3.0 s after the start). The red frame shows for about half a second during the first fall (33 ticks).
  - The pile: 45 embers at the foot of the low wall, 24 px from the thing in the floor.
  - Awake on the start ledge, standing still: one small red eye in the **bottom right corner** of the play area (rows 257 to 261 of 270), on every frame for 6 s (headless: on 360 of 360 ticks; half-open from tick 0, open from tick 21).
  - Off the ledge again with → let go as the fall starts: the red frame shows for 0.9 to 1.5 s, the eyes of the thing in the floor pulse, it comes out to the pile and stays on it. Walking right then takes the pile: the lower number changes. After 9 s of → held the diver is alive at the low wall.
  - With → held all the way the pile is taken 10 ticks after the landing, before the thing has come out: so the step says to let go and watch first.
- **`?room=cp2_side&chain=9&hp=1`.**
  - → held: a longer walk with a small drop, the low wall stops the diver (tick 220); → and Z held: spikes, dead (tick 271, 4.5 s). No red frame in this first life.
  - The pile: 45 embers at the foot of the low wall; the three things in the wall beside it are 94, 157 and 220 px away.
  - Awake, standing still: one eye at the right edge, **a little below the middle** (rows 148 to 152), on every frame for 6 s (360 of 360 ticks, half-open from tick 0, open from tick 21).
  - Walking right: after the drop the thing that feels the pile shows the red frame, flies to the pile and goes home when it is taken (about 3.2 s into the walk). Alive after 10 s of → held.
- **`&tune=cache_radius:120` and `:160`:** two eyes at the right edge (rows 84 to 88 and 148 to 152), then three (rows 20 to 24 as well), each on every frame for 6 s. On the walk, each thing that feels the pile comes out to it: one, two and three.
- **Two measurements for the ledger, in the same headless runs:**
  - A spike touch with 2 hearts: the diver is put back 64 px away, at the foot of the low wall where it last stood (`cp2_eye` (331, 317) → (267, 324); `cp2_side` (491, 237) → (427, 244)). In the 120 ticks after it the view moved 0 px, the red frame showed on 0 ticks and no thing in the wall started to open its eye. (The story's note said 1 px: that was a first layout of the room.)
  - The eye is drawn from the tick the diver wakes and is open 21 ticks later; a diver that stands still gets no late eye.

### Round 5: the red frame and the ways out

- **Step 1 as first written did not work.** "Step off the ledge and fall to the first eye" straight down touches a floating thing at row 26: the number drops to 0 and the eye closes. **As handed over:** hold → until you drop off the ledge, then at once hold ← so that you fall close to the left wall.
- **Headless on the real `World`, `--room=m1_shaft --chain=15`, the left lane:** the eye opens on tick 105, 1.1 s into the fall, with the thing low on the screen in the left wall; it leaves the wall on tick 159.
  - Nothing pressed: the thing chases for 84 ticks and gets no closer than 36 px; the diver lands on tick 207 and banks 15 links, 120 embers; not hurt by it. A crawler walks on that floor and hurts a diver that stays.
  - ← and Z held (hanging on the left wall): hanging from tick 115; the thing gives up on tick 116; the red frame shows 24 ticks; the chain is banked after 59 ticks on the wall, when the hang runs out.
  - V tapped: the number goes 15 → 7 on tick 109; the thing turns to the flare on tick 110 and follows it until it burns out (tick 350); it can never hurt the diver.
  - V held: banked on tick 113; the red frame shows 24 ticks.
  - ↓ held (the fast fall): lands on tick 185; the thing gets no closer than 79 px.
  - With `--hp=2`: the landing gives the third heart back.
- **The same with real keys in the web debug build, `STEPS PASS`:** one red frame each time: 0.88 s with nothing pressed, 0.37 s hanging on the wall, 0.88 s with a flare (the meter 15 → 7), 0.36 s going dark. The embers are kept each time.
- **Step 4 as first written did not work:** "land at once" cannot be done there (the next floor is 22 rows down). **As handed over:** do nothing the first time: you land before the thing reaches you.
- **`?room=perf_worst&chain=15`:** several eyes open one after another and the red frame stays on as one frame for 1.47 s; small eyes show in both top corners. The room is crowded: the diver was hit three times in 5 s.
- **The addresses for faster things in the wall** (handed out only if round 1 says "too easy"): the room checks' lurker guarantees pass with each candidate set as the game's own numbers (`smoke_rooms` on a scratch copy: 109 `ok`, 0 `FAIL`) for speed / acceleration 120 / 300 and 150 / 450, for a lose-track time of 0.8 s, and for 150 / 450 with 0.8 s; 1.0 s sits exactly on M1's bound. On the route above, when the diver lands the thing is 53, 69 and 91 px from its hole at 95, 120 and 150 px/s, and still 134, 118 and 96 px from the diver. Hanging on the wall and going dark are unchanged. DevTools prints, for example, `[room] dev: tune lurker_hunt_speed=150.0,lurker_hunt_accel=450.0, no slot loaded or saved`.

### Round 6: the look

`tests/screenshot.gd` gained the picture of the red frame at its weakest: the real game's view on the tick the frame's own alpha is 0.4 (`hud_alert_dim_<zone>_x2.png` / `_x3.png`). The tool printed `PASS` and wrote 51 pictures; the six the round names are among them. The page that shows them is made in Task 7.

One reading from the pixel checks, for the ledger's "The dim alert frame is two colours": at its weakest, the frame over a side bar's own blue line is a purple, not a red. A check for "red" read the frame as several short runs; it had to compare each pixel with the same pixel before the frame.

## Build A and page B: the same steps again (2026-12-23)

Every step script ran again against `builds/20261223-722e07e` and its `web_debug_b/` (real keys, headless Chromium; `builds/cp2-tryout/run_all.sh`, outputs kept in `builds/cp2-tryout/runA-20261223-722e07e/`). Nothing under `game/` differs between the try-out build and build A, so this is the same game played once more: the numbers differ only as two runs with real-time key presses differ.

| Round | What was run | On build A |
|---|---|---|
| 1 | The rest, on the release page (the real game) | `STEPS PASS`. ↓ beside the station: nothing. On the station, ↓: the lantern showed 135 ms after the press and stayed 978 ms; ↓ again: again. Four hearts after a reload; nothing on the console |
| 1 | The lantern post and the pile, `?chain=9` | `STEPS PASS` five times in a row with the script's last version; see below |
| 1 | Step 2's condition: the fall along the left wall past the first thing in it, with `?chain=3` and with `?chain=4` | `STEPS PASS`. With the big number at 3: no red frame in 61 frames. At 4: the red frame from 2.06 to 2.77 s into the run. A thing in the wall wakes only for a light of 4 links or more |
| 2 | `?room=m1_shaft&chain=10&hp=2`, Z once | The meter at 10 in the air; the third heart back 0.61 s after the press. With `&set=reduce_flashing:true`: 0.67 s |
| 2 | The heart numbers through `?tune=bank_heal_min:` | At 8: a chain of 7 gives no heart, 8 gives one. At 12: 10 and 11 none, 12 one. At 15: 14 none, 15 one. No `tune`, chain 8: none |
| 2 | The heart at a full chain, `&tune=bank_heal_min:20` (tried after sonlm's choice in round 2) | `STEPS PASS`. A landed chain of 19 gives no heart, 20 gives one |
| 3 | The crawler, then the spikes | `STEPS PASS`. Hurt by the crawler 0.39 s after ←, by the spikes 0.43 s after →; alive with two hearts, put back on the clean floor. The whole diver white on the first hit's frame only (199 px against 34); one dark run after each hit (993 to 1117 ms, 1689 to 1810 ms) |
| 3 | The same with `&set=reduce_flashing:true` | `STEPS PASS`. The same two hits; no white frame |
| 3 | `?room=hit_row&chain=15` on both pages | Page A: the meter 15, 16, 17, 18, 19, 20. Page B: the same |
| 3 | Page A against page B | In round 3's table above, second line of each cell |
| 4 | `?room=cp2_eye&chain=9&hp=1` | `STEPS PASS`. Awake and standing still: one eye in the bottom right corner (rows 257 to 261) on 107 of 107 frames. The pile taken on the walk; alive after 9 s of → |
| 4 | `?room=cp2_side&chain=9&hp=1`, then `&tune=cache_radius:120` and `:160` | `STEPS PASS` three times. One eye at the right edge (rows 148 to 152) on 95 of 95 frames; two (rows 84 to 88 as well) on 85 of 85; three (rows 20 to 24 as well) on 92 of 92 |
| 5 | The fall to the first eye, four ways | `STEPS PASS`. One red frame each time: 0.84 s doing nothing, 0.37 s hanging on the wall, 0.77 s with a flare (the meter 15 to 7), 0.35 s going dark; the embers kept each time |
| 5 | `?room=perf_worst&chain=15` | The red frame stayed on as one frame for 1.72 s; hit twice in 3.4 s |
| 5 | Every `?tune=` address of the sheet | Each prints its own DevTools line; `?tune=lurker_hunt_speed:fast` and `?tune=nothing:3` are one warning each and the game starts with four hearts |
| 6 | The picture page `sheet/` | `SHEET PASS`: seven pictures, each loaded at its own size; the slider sets the width of pictures 2 and 6. Six of the seven are the try-out's files byte for byte; in the seventh (`hud_dusk_x2`) the upper ember dot is in the other picture of its idle flicker |

**The lantern post and the pile on build A (round 1, steps 3 and 4).** 24 runs in all; no error on the page's console in any.

- In 23 of the 24 the diver, left standing on the crawler's floor below the first lantern post, was dead 2.7 to 5.9 s after the last key was let go, and after X it woke **at the lantern post** with four hearts.
- The one other run was the first, with the try-out's route (step off to the left, nothing else): the diver landed at the very end of the floor, two hits pushed it 8 px further left, off the floor, and with two hearts left nothing killed it in the 25 s the script waits. The try-out had seen the same in two of fifteen runs, with pictures: the diver falls on from there. The script's route now steers back under the ledge while falling, so the diver lands well inside the floor.
- The pile: the script's first way of checking ("the lower number changed twice") could not tell the pile from a second death, because the crawler kills a diver that stays on its floor again within seconds and a death counts the number down. Its last version walks to the pile by sight and reads the hearts with every change of the number: the pile was taken when the number rose while a full heart was shown. With that, five of five runs: the number rose with one to three hearts left (in two runs the landing itself touched the pile; in three it took 2 to 4 short steps towards it). The pictures at the end of four runs show the lower number at **90**; in the fifth the crawler killed the diver again right after the pile, and the number counted down to 0.
- Two scripts were wrong, not the game: this one's check, and round 2's, which read the helper's per-frame rows in an older shape and printed a meter of 0 and no heart time (its end states were right). Both were corrected and run again; the lines above are from the corrected runs.

## Pages C and D (2026-12-23, after round 3)

Round 3's answers (from memory, as it turned out: neither page had been opened) asked for a camera kick "Stronger than B's" and "a stronger flash" when hurt, and said the stretch was seen on neither page. A value is applied only after sonlm has seen it, so two more scratch pages were built while round 4 was out: the game at `722e07e` with only these lines changed (each page keeps its own `CHANGES.diff`; `builds/cp2-tryout/make_feel_pages.sh` makes both, through `tools/export.sh`, whose web check passed on each: `7 passed`).

| | Page A (the game) | Page B | Page C | Page D |
|---|---|---|---|---|
| Camera kick on a bounce (`CameraRig.POGO_SHAKE`; it dies down at 20 px/s on every page) | 2.5 px | 4.5 px | 7 px | 10 px |
| The stretch on a bounce (`player.gd`) | (0.75, 1.3), easing at 12/s | (0.65, 1.45) at 8/s | (0.55, 1.6) at 6/s | (0.45, 1.8) at 4/s |
| The white diver when hurt (`Fx.HIT_FLASH_TICKS`) | 4 ticks (67 ms) | 4 ticks | 8 ticks (133 ms) | 8 ticks |
| When hurt, the game also freezes as on a bounce and the camera kicks | no | no | no | yes (`_freeze_frame()` in `Player.hurt()`; `health.damaged` → `CameraRig.kick`) |

Measured in the web build with real keys (`r3_ab.js`, `r3_hurt.js`; headless Chromium draws about 15 frames a second, so times are coarse) and, for page D's hurt, with a headless run on the scratch tree (`scripts/hurt_probe.gd`):

| | Page A | Page B | Page C | Page D |
|---|---|---|---|---|
| The rows of floating things, 9 s of bouncing: frames in which the left wall stood off its place, and the furthest | 8 of 167, 1 px | 17 of 180, 3 px | 30 of 149, 5 px | 62 of 137, 9 px |
| The same run: the diver's narrowest drawn width (9 px at rest) | 7 px (6 frames) | 6 px (9 frames) | 6 px (12 frames) | 5 px (7 frames) |
| Hurt by the crawler: drawn frames with the whole diver white (199 px against 34) | 1 | (as A) | 2, 62 to 76 ms apart | 2, 72 ms apart |
| One hurt, headless: the white material on the sprite; the game frozen; the camera shaking | 4 ticks; 0; 0 | (as A) | (8 ticks by the const) | 8 ticks; 4 ticks (time scale 0.05 right after the hurt); 30 ticks, largest offset 10.4 px |
| Both hurts of round 3's step 1 came; error or warning lines on the console | yes; none | | yes; none | yes; none |

- Probed on 4.7.2 by page D's run: `callable.bind(x).unbind(2)` connected to a signal with two arguments calls the function with `x` alone (the camera's shake is 10.0 right after `Player.hurt()`).
- The agent's note for the choice, reasoned and not yet held by a test: `World.play_rect()` leaves the shake out, and a thing in the wall is "noticed" only inside the play area less 8 px. A kick over 8 px can therefore draw a thing that the rules count as on screen up to 2 px outside the play area for a few ticks (page D's 10 px). Up to 8 px the margin covers it.
- Not handed over yet. They stay beside page A for the play: with A and B they show four sizes of the kick and the stretch and two lengths of the white diver.

## The builds on the laptop

- The lines to type are the memory note's ("Laptop build-look commands", the forms of 2026-11-25), with `builds/20261223-722e07e` and the folder name `uc-1.30`; they are in the hand-over message of each round, not here.
- One tunnel serves everything from build A's folder: `http://localhost:8060/embed.html?build=web` (the real game at the size itch.io shows it), `/web_debug/index.html?…` (the debug page), `/web_debug_b/index.html?…` (page B), `/web_debug_c/…` and `/web_debug_d/…` (pages C and D, from after round 3 on) and `/sheet/` (the picture page).
- The Windows exe keeps its save between builds (`%APPDATA%\Godot\app_userdata\The Unbroken Chain (M1 prototype)\slot_1.json`): an older look's lit lantern posts, deposited embers and death log are still in it. The game writes that file only at a rest.
- **If a fix lands during the play:** a new commit and `tools/export.sh` (a new folder `builds/<date>-<sha>`); page B again from `exp/cp2-feel-b` moved onto the new commit, exported, its `web_debug/` copied to the new folder's `web_debug_b/`; the pictures again (`tests/screenshot.gd`, then `python3 builds/cp2-tryout/make_sheet.py <pictures> <new folder>`); and `builds/cp2-tryout/run_all.sh <new folder> <out folder>` before the next hand-over.

## The steps as handed over

Controls, at the top of every round: arrows move · Z jump (hold it against a wall to hang on) · X attack (in the air: bounce on what is below) · C dash · V tap = throw a flare (the big number on the right must be 2 or more) · V hold = go dark · ↓ on the lift station = rest. The side bars are the two dark bars left and right of the play area. `<A>` is `http://localhost:8060`.

**Round 1** (the real game: the Windows exe, or `<A>/embed.html?build=web`)

1. Play down the shaft as you like. The hole at the left end of the bottom floor brings you out at the top again.
2. When an eye opens in the wall (a thin red frame shows around both side bars), try each way out at least once: hold V, tap V, hang on a wall (hold Z against it), or just land. The things in the wall only wake while your light is big: the big number on the right must be 4 or more (bounce on four floating things in a row, X in the air above each, without landing).
3. Touch both lantern posts: they stand on the two short ledges of the right wall, the first about one screen below the start ledge, the second about four screens down. Then die once somewhere below a post: you wake up at the lowest post you have touched.
4. Die once while the lower number in the left side bar is above 0, then go back down to the glowing pile and touch it. It lies where you last stood.
5. Last of all, just before you quit: get back to the top (through the hole in the bottom floor), stand on the lift station (the frame with a ring on the ledge where the game starts; in a fresh game it is two steps to the right of the diver), press ↓, and watch the bottom of the left side bar. It is the only moment the game saves, and it brings back the creatures you killed.

In the hand-over message these five are lettered A to E (one list, no second numbering), with the lines for the laptop above them and, for the Windows exe, the line that prints the save's text before and after the session.

**Round 2** (debug page)

1. `<A>/web_debug/index.html?room=m1_shaft&chain=10&hp=2`: two hearts, the big number at 0. Press Z once.
2. The same address with `&set=reduce_flashing:true` at its end. Press Z once.
3. `<A>/web_debug/index.html?hp=2`: play, and build chains by bouncing.

**Round 3** (debug page)

1. `<A>/web_debug/index.html?room=spikes`. Tap → to step off the ledge and steer back ← under it: you land beside a crawler; let it touch you. Then walk → off that ledge, down to the floor and into the spikes; let go when you are hurt. Watch the diver each time. (Holding → from the very start flies you into the spikes and they put you back on the start ledge.)
2. The same address with `&set=reduce_flashing:true` at its end.
3. `<A>/web_debug/index.html?room=hit_row&chain=15`: bounce along the rows of floating things (X in the air above one). Then the same room at `<A>/web_debug_b/index.html?room=hit_row&chain=15`.

**Round 4** (debug page; you have one heart)

1. `<A>/web_debug/index.html?room=cp2_eye&chain=9&hp=1`. Hold →: you walk off the ledge, land, and a low wall stops you. Keep → held and hold Z as well: you go over the wall, drop into spikes and die.
2. When you wake up on the ledge, do not move. Look at the bottom right corner of the play area.
3. Walk off the ledge again and let go of → as you start to fall. Watch the floor at the right for a moment. Then walk right and touch the glowing pile. The low wall keeps you out of the spikes.
4. `<A>/web_debug/index.html?room=cp2_side&chain=9&hp=1`: the same (→ to the low wall, → and Z over it, die). When you wake, stand still and look at the right edge of the play area, a little below the middle. Then walk right to the pile.
5. The same address with `&tune=cache_radius:120` at its end, then with `&tune=cache_radius:160`. Each time, count the small red eyes at the right edge when you wake up.

**Round 5** (debug page)

1. `<A>/web_debug/index.html?room=m1_shaft&chain=15`. Hold → until you drop off the ledge (the big number jumps to 15), then at once hold ← so that you fall close to the left wall. After about a second of falling an eye opens low in the left wall and the red frame shows. Do nothing: you land before the thing reaches you. (If you fall straight down instead, a floating thing breaks the chain and no eye opens: reload the page.)
2. Reload. The same fall; when the red frame shows, keep ← held and hold Z: you hang on the wall. Watch the small bar beside the diver and the thin bar in the right side bar.
3. Reload. The same fall; when the red frame shows, tap V.
4. `<A>/web_debug/index.html?room=perf_worst&chain=15`: a crowded room where several eyes open one after another. Watch the red frame; you will be hit.

**Round 6:** the picture page `<A>/sheet/` and the game.

## What happened on 2026-12-23: answered from memory, not played

**The playtest has not been played yet.** Rounds 1 to 4 were handed over one by one, sonlm replied "go", "go", "ok", "Done" and "done", and answered every question with the option picker. After round 4 the agent found that no build had been opened, and asked.

- **What the server shows.** Its login list (`last`) has no tunnel session between 02:04 and 16:14:39: none during rounds 1 to 4 (handed over at 12:42, 13:09, 13:40 and 15:41; "done" for round 4 at 16:13:35). The two times the agent looked between rounds (about 13:08 and 15:40) no page server was running; it took that for a tunnel closed after the round and did not ask. The page server found at 16:20 had been started at 16:14:38, one minute after that "done", with `BUILD_DIR=builds/20261222-dd0f008-dirty`: the build of the evening before, which has no page B, no `tune` links and neither of round 4's two rooms.
- **Asked:** "How did you play rounds 1 to 4?" (I did not really play / On an older page / From a copy on my laptop / Through the tunnel). **sonlm: "I did not really play"** (the option's text: "I answered from what I remember of the game.").
- **Asked:** "What got in the way of playing? Pick every one that fits." (The tunnel line is a hassle / Too long, too many steps / No time right now / I know the game already). **sonlm: "I know the game already"** (the option's text: "I have played it for weeks; I did not expect to learn anything new.").
- **Asked:** "The playtest of Story 1.30 has not been played yet. What do you want to do now?" (Short version now / Later / Full sheet now / Close it without playing). **sonlm: "Later"** (the option's text: "I stop here and keep everything ready. Nothing is changed in the game. You tell me when you want to play.").

**What this makes of the tables below.** Every answer under rounds 1 to 4 is what sonlm said that day from memory of earlier builds, word for word as picked or typed. None is a played answer, none closes a gate of this story, and **nothing in the game is changed from them**. What exists only in today's build was never seen: page B, pages C and D, every `tune` link (the heart at 8, 12, 15 and 20, the pile's glow at 120 and 160), the two rooms of round 4, the picture page. So "Stronger than B's", "Can't see either", "Highest" / "20, the full chain", "Never saw it", "All worked", "Too safe" and "As now" say nothing about those; the notes beside the answers that draw a consequence ("round 5 therefore hands out…", "applied after the play") were written before this was known and do not hold until the round is played. What sonlm said about the game as known from earlier looks ("Still a bit boring", the things in the wall "Too easy", "Once or twice" the wrong one on V, "Always mine") is an opinion worth keeping, marked as from memory.

**The agent's mistake, and the rule from it.** It took a one-word reply for "played" and ticked sonlm's Tasks 8 to 11; they are unticked again. Before a round's questions the agent now checks the login list and the running page server's build folder, and asks how the round was played when they do not show it.

**Ready for the play:** build A with its pages B, C and D and the picture page (`builds/20261223-722e07e`), the steps below, every step script. The tunnel that was open at 16:20 serves the older build and must be closed before the play.

## Round 1: just play

**From memory, not played (see above).** Handed over 2026-12-23 for the browser. sonlm's message after the hand-over was "go"; the agent read it as "played, ask" and checked with the first question ("Round 1 of the playtest …: where did you play it?": "Browser"). All answers below are the option sonlm picked, word for word; no free text was typed.

| Question | sonlm's answer, verbatim | Notes |
|---|---|---|
| Think of each time you died. Whose fault was it? | "Always mine" | 2026-12-23 |
| V does two things: a tap throws a flare, a hold makes you go dark. In the middle of a chain, did you get the wrong one? | "Once or twice" | Asked as "in the middle of a chain of bounces". The other options were Never / Often / I avoided V |
| When an eye opened in the wall, what did you mostly do? | "Kept falling past it" | The option's text: "Did nothing special and tried to outrun it." |
| Going dark in mid-air keeps your embers at once, and with the big number at 10 or more it also gives a heart back. Is it so safe that the other ways out are pointless? | "No, each has its use" | From memory. AC 8 stays open until it is played |
| The eyes in the wall: how hard are they to get away from? | "Too easy" | The option's text: "They never really threaten me." From memory. Whether round 5 hands out the two addresses with faster things in the wall is decided by the played answer |
| You died with embers and went back for the glowing pile. Getting it back was… | "Easy, nothing in the way" | The option's text: "I just walked or fell to it and took it." Round 4 asks about the pile with a thing beside it |
| With hearts, flares, lantern posts and the ember pile in, how is the dive? | "Still a bit boring" | The option's text: "The same as when I said so in November." (2026-11-14: "a bit boring".) AC 12's direct question; a follow-up for the close-out, not a change in this story |

The agent's reading, not sonlm's words: the things from the wall killed most (see Evidence) and are still "too easy", and every death was sonlm's own: the three fit if those deaths came from falling on past an open eye on purpose ("kept falling past it"), which sonlm counts as a choice, not as being caught. It was not asked; round 5 looks at the ways out one by one.

## Round 2: the chain and the heart you earn

**From memory, not played (see above).** Handed over 2026-12-23 for the debug page (no page server was running after round 1; the agent took that for a closed tunnel and gave the line again). sonlm's message after the hand-over was "go", read as "played, ask" as in round 1. Each answer is the option picked.

| Question | sonlm's answer, verbatim | Notes |
|---|---|---|
| A landed chain of 10 gives one heart back. Reaching 10 is… | "Too easy" | 2026-12-23. The option's text: "I get the heart back almost every time I try." So the addresses for the heart at 12 and at 15 were handed out and the last question of this round is asked |
| Embers: how fast do they pile up? | "Too fast" | The option's text: "The numbers get big with little effort." ("Can't tell yet, nothing to buy" was offered and not picked.) Not one of this story's two numbers: a follow-up for the close-out |
| With "reduce flashing" on, a landing shows fewer sparks and no ring of light. Still clear enough that you banked? | "Clear" | Asked in plain words: "Is it still clear that the landing kept your embers?" The option's text: "The text over the diver and the dots flying to the left bar are enough." |
| (only if reaching 10 was not "about right") Which number should give the heart back: 8, 10, 12 or 15? | Typed under Other: "Highest. Also in hard mode. It will not give back" | The links for 12 and 15 had been handed out (8 named as easier still), with what a number over 10 costs: one flare from a full chain leaves 10. sonlm's message after them was "ok", read as "tried, ask"; the question said to pick Other if not |
| Asked back: "For the number of links that gives a heart back, you typed 'Highest'. Which number do you mean?" (15 / 20, the full chain / 12) | "20, the full chain" | The option's text: "The highest a chain can go. A heart comes back only when you land a full chain; one flare (20 becomes 10) loses it." **Not played at 20 yet:** `?hp=2&tune=bank_heal_min:20` was offered with round 3, and the second look shows it in a build |
| Asked back: "Do I read it right: on the Hard difficulty, landing a chain never gives a heart back, whatever its length?" | "Yes, never on Hard" | A new rule: the GDD says the three difficulties "change *only* what death costs you … They never change damage, telegraph times or chain rules" (Difficulty Curve) |
| "When should I build the Hard rule?" (follow-up after the playtest / now, in this story / drop it) | "Follow-up after the playtest (Recommended)" | See Decisions and follow-ups |

## Round 3: being hit, and hitting

**From memory, not played (see above): neither page was opened.** Handed over 2026-12-23 for the debug pages A and B. The three steps were handed over as five lettered ones (A the crawler, B the spikes, C both again with reduce flashing, D page A's rows of floating things, E page B's). sonlm's message after them: "Done". Seven questions in two calls, and one asked back; each answer is the option picked unless the row says it was typed.

| Question | sonlm's answer, verbatim | Notes |
|---|---|---|
| When you are hurt, the diver turns white for an instant. Is it clear that you were hit? | Typed under Other: "Could be stronger with sound effect" | 2026-12-23. The options were Clear / Could be stronger / Easy to miss |
| Asked back: "About the white flash when you are hurt you wrote 'Could be stronger with sound effect'. What is missing?" (Only a sound / A sound and a stronger flash / Something else) | "A sound and a stronger flash" | The option's text: "The flash should also show more, for example last a little longer." Today a hurt is: the diver white for 4 ticks (67 ms, at most once a second), the knock-back, the blink; no freeze, no camera kick, no sound |
| After a hit the diver blinks for about half a second and cannot be hurt. Did you notice the blinking? | "Clearly" | Asked as it was measured: "After a hit the diver cannot be hurt for about half a second, and in that time it disappears once for a moment (a blink). Did you notice the blink?" The option's text: "I saw the diver blink after each hit." |
| With "reduce flashing" on, the diver dims for a moment instead of turning white. Clear enough? | "Clear" | The option's text: "I can still tell that I was hit." |
| Page A against page B: which camera kick? | "Stronger than B's" | The option's text: "Even page B's kick is too small." Page A is 2.5 px, page B 4.5 px. No stronger value has been shown yet |
| Page A against page B: which stretch of the diver? | "Can't see either" | The option's text: "I did not notice the diver changing shape on either page." Page A is (0.75, 1.3) easing at 12/s, page B (0.65, 1.45) at 8/s |
| With many hits in a row, did the flashing on screen ever bother you? | "No" | The option's text: "It never bothered me." |
| Each flashing effect is held to 3 a second by itself. Together they reached 5 in the busiest second that could be made (3 on a clean run). Should they be limited together? | "Leave it as it is" | The option's text: "Each effect keeps its own limit; together they may reach 5 or 6 in a second." |

## Round 4: the eye at the edge, and the ember pile

**From memory, not played (see above): the two rooms exist only in today's build and were not opened.** Handed over 2026-12-23 for the debug page, the five steps lettered A to E. sonlm's message after them: "done". After the first four answers the agent looked at the pictures of its own run before asking on: the eye is drawn, and it is very small. Seven questions in two calls and one asked back; each answer is the option picked.

| Question | sonlm's answer, verbatim | Notes |
|---|---|---|
| The small red eye at the edge of the play area: did you see it without searching? | "Never saw it" | 2026-12-23. The option's text: "I did not find a red eye at the edge." Steps B and D had said where to look. The eye was drawn in the try-out of the same build (107 of 107 and 95 of 95 frames): a thin red outline, 7 × 5 px of the view, 14 × 10 on the 960 × 540 page (`builds/cp2-tryout/r4_cp2_eye_eye.png`, `r4_cp2_side_eye.png`) |
| Is the small red eye big and bright enough, also where it stands over the wall's bricks? | "Too small and too faint" | The option's text: "It needs both." |
| The eye shows half-open at once and fully open a third of a second later. Does that warning come in time? | "Can't say" | The option's text: "I did not notice the two steps." (The eye was never seen.) |
| In the first room the eye sat in the bottom corner, in the second at the side. Is that the right place for it? | "It should be elsewhere" | |
| Asked back: "The small red eye is a thin red outline about as big as one heart, at the edge of the play area right beside the side bar. It means: a dark thing is awake just off screen, on this side. You never saw it and said it should be elsewhere. Where should that warning be?" (In the side bar, big / Same edge, much bigger / Beside the diver / No warning needed) | "In the side bar, big" | The option's text: "A large eye in the dark side bar on the side where the thing is." |
| Did the whole run work: you die, the card says what you lost, you wake up, the pile glows, you touch it and the embers are back? | "All worked" | The option's text: "Every part happened as described." Said without the rooms having been opened: J3 is still to be played |
| When you went for the pile, the thing beside it came out and went to the pile, not to you. That made getting the pile back… | "Too safe" | The option's text: "It never came for me, so there was nothing to fear." With round 1's "Easy, nothing in the way" |
| How wide should the pile's glow be? | "As now" | Asked with what could be seen without the eyes: "in the second room one of the three woke, then two (the link ending in 120), then all three (the link ending in 160)". The option's text: "The first link: the glow wakes only a thing that is close." "It should work differently" was offered and not picked |

## Round 5: the red frame and the ways out

| Question | sonlm's answer, verbatim | Notes |
|---|---|---|
| When an eye opened in the wall, a thin red frame showed around both side bars. Did you see it, and was it clear that it warns you? | | |
| Which ways out worked for you when an eye opened? | | |
| When you get away at once, the red frame shows only for a moment (0.4 s). Did you notice it then? | | |
| With several eyes opening one after another, the red frame stays on as one frame. Is that right? | | |
| Did the red frame ever show with nothing coming, or did something reach you from off screen with no warning? | | |
| You kept these in December, before the colours changed (the big number's sizes and hop; the landing's sparks, text and flying embers; the two bars for hanging on). Change any now? | | |
| (only if round 1 said "too easy") Which speed should the things in the wall have? | | |

## Round 6: the look

| Question | sonlm's answer, verbatim | Notes |
|---|---|---|
| You called the side bars "very basic" twice. What is it about? | | |
| The small drawings in the side bars (hearts, joined links, ember dots, lantern). Change any? | | |
| The two ember numbers on the left have no small heading picture above them. Add one? | | |
| The lantern at the bottom left shows for one second each time the game saves. Is that right? | | |
| The darkness of the game, with everything in: | | |
| At Steam Deck size: can you read the small numbers and see the small drawings? | | |
| The red frame at its weakest (picture 4): is it still clearly a red line? | | |

## The verdict

| Question | sonlm's answer, verbatim | Notes |
|---|---|---|
| After everything: do hearts, the flare and the lantern posts keep deaths fair? | | |

## Answers

| Question | Answer | Answered in |
|---|---|---|
| 1. Do HP, Flare Toss and lantern anchors keep deaths fair? | | |
| 2. Tap against hold on Light, mid-chain | From memory, not played: got the wrong one "Once or twice" (not "Often", not "I avoided V"). Open until played | 2026-12-23, from memory |
| 3. An instant mid-air Snuff as a free bank | From memory, not played: "No, each has its use" to "Is it so safe that the other ways out are pointless?". Open until played | 2026-12-23, from memory |
| 4. The defaults | see Defaults | |
| 5. The two numbers | see The two numbers | |
| 6. J2 and J3 end to end | Open: not played. Said from memory on 2026-12-23, without the rooms having been opened: J3 "All worked"; getting the pile back "Too safe" and "Easy, nothing in the way" | |

## Defaults

| Default | Said before (date, words) | At the gate (date, words) | Keep or change | Done in |
|---|---|---|---|---|
| D1 chain number steps and pop | art sheet, 2026-12-10: the four sizes approved ("1a"); laptop list, 2026-12-10: "A. k"; at Deck size: "H. yes" | | | |
| D3 cling cue and grace bar | 2026-12-10: "F. k", "G. k"; the colour never asked alone | | | |
| D4 icon art | heart: changed at sonlm's word, 2026-12-10, then "1. yé"; link: "2a"; eye: "b. keep" (2026-12-16). Never asked: the lantern, the ember dot, the missing heading icon | | | |
| D8 alert hold | pulse: "A. Ok"; reduce-flashing run: "H. Ok" (2026-12-17). The 0.4 s minimum: "Fine, leave it (Recommended)" picked without having seen it. Never asked: the overlap rule. The frame at its weakest: never shown in a picture of the game | | | |
| D11 autosave icon | 2026-12-10: "6. yes" to a step that showed it; never put as keep or change | | | |
| Hit flash | 2026-11-22: a crawler hit reads: "yes"; the dim: "I can tell that i got hit"; the once-a-second cap is sonlm's choice | Not played. From memory, 2026-12-23: "Could be stronger with sound effect"; asked back: "A sound and a stronger flash" | open until played (pages C and D show a longer white, D also a freeze and a kick); the hurt sound is Epic 3's | |
| Hit flash, reduce flashing | (with the row above) | Not played. From memory, 2026-12-23: "Clear" | open until played | |
| Bank burst | 2026-12-10: "zD. k", "B. k", "E. k"; both settings runs: "Ia" | | | |
| Bank burst, reduce flashing | (with the row above) | Not played. From memory, 2026-12-23: "Clear" (that the landing kept the embers, with fewer sparks and no ring of light) | open until played | |

## The two numbers

| Key | Was | Tried | sonlm's choice | GDD line changed | Commit |
|---|---|---|---|---|---|
| `bank_heal_min` (A1) | 10 | 8, 12, 15 through `?tune=` (each moves the heal as its address says); none of them opened by sonlm yet | Open. Said from memory on 2026-12-23, with none of the links opened: 10 is "Too easy"; "Highest.", then "20, the full chain". **Not applied:** the number is confirmed or retuned after playing (AC 10); the link for 20 is tried and ready (`?hp=2&tune=bank_heal_min:20`) | | |
| `cache_radius` (A8) | 80 px | 120, 160 through `?tune=` (one, two and three eyes in `cp2_side`) | Open. Said from memory on 2026-12-23, with the room not opened: "As now". Not a confirmation yet (AC 10) | | |

## Evidence

- **Nothing played yet, so there is no evidence of deaths.** On 2026-12-23 sonlm answered from memory: where played: "Browser"; "About how many times did you die in round 1?": "3 to 5"; "What killed you most in round 1?": "Things from the wall". These are not counts of a session.

<later rounds; anything sonlm named>

## Ledger

The 21 items `deferred-work.md` gives to Story 1.30. "Agent" rows carry what was measured so far; no item is closed before the play ends. **Every entry below that begins "Round N, 2026-12-23" is an answer from memory, not from play** (see "What happened on 2026-12-23"); the item stays open for the play.

| Item | Route | So far |
|---|---|---|
| The pogo shake is barely visible | round 3, page A against page B | Round 3, 2026-12-23: "Stronger than B's" (B is 4.5 px). A stronger value has to be shown before one is applied |
| The bot's HP margin on `m1_shaft` | agent | Today: `hp 3/4`, best 20, frame 2462, the same on the baseline and with this story's changes, and on 20 of 20 runs under load |
| `smoke_bot` failed once | agent | Not seen again: 20 of 20 loaded runs passed, and 5 full runs of the suite on 2026-12-23 were green. The bot counts physics frames already |
| Lurkers are "way too easy to dodge" | round 1; the faster addresses in round 5 if "too easy" | The two faster pairs and the 0.8 s lose-track time pass the room checks' lurker guarantees. Round 1, 2026-12-23: "Too easy"; yet they killed most ("Things from the wall"), and sonlm mostly "kept falling past it" |
| The pogo squash is hard to notice | round 3, page A against page B | Round 3, 2026-12-23: "Can't see either" (A's and B's). Measured in the web build: the diver's narrowest drawn width is 7 px on A and 6 px on B, for 6 and 9 frames |
| The stir step, 0.35 s | round 4 | The eye is half-open from the tick the diver wakes and open 21 ticks later. Round 4, 2026-12-23: "Can't say" (the eye was never seen) |
| A cache is a decoy that never burns out | round 4 | In the spot the thing sits on the pile and leaves when it is taken; on foot it never turns on the diver. Round 4, 2026-12-23: "Too safe"; the glow's width stays "As now" |
| The cap is held effect by effect | round 3 | 5 in the busiest second that could be made, 3 on a clean run; no effect over its own limit. Round 3, 2026-12-23: the flashing bothered "No"; limit them together: "Leave it as it is" |
| A slash's sparks silencing a pogo's burst is not a test case | agent, after round 3's answer | |
| The chain economy was set for one link per crawler | round 2 | Round 2, 2026-12-23: reaching 10 is "Too easy" and embers pile up "Too fast" |
| The invulnerability blink is one short dark run | round 3 | One dark run of 0.1 to 0.15 s per hit in the web build. Round 3, 2026-12-23: noticed "Clearly" |
| The HUD reads as "very basic UI" | round 6 | |
| A lurker that hunts off screen has no edge cue | round 5 | |
| A lurker reads the play rect one tick late | agent; round 5 still asks for a false alarm | A spike return at 2 hearts in both spot rooms: put back 64 px, the view moved 0 px, no red frame in the 120 ticks after |
| The alert frame starts at its peak | round 5 | The frame shows 0.36 to 0.37 s when the diver gets away at once |
| The game is too dark | round 6 | |
| The edge eye was not noticed in play | round 4 | The eye stays for as long as the diver stands: 6 s of 6 s in both places. Round 4, 2026-12-23: "Never saw it", told where to look; "Too small and too faint"; wanted "In the side bar, big" |
| The new palettes at Deck size | round 6 | |
| The edge cue's 21-tick step holds back a due cue | round 4, with the measurement | Drawn from tick 0 in the spot; a diver that stands still gets no late eye. Round 4, 2026-12-23: "Can't say" |
| The dim alert frame is two colours | round 6, picture 4 | Over the side bar's blue line the weakest frame is a purple (pixel read) |
| The edge eye is under the shape floor on the bricks | round 4 | Round 4, 2026-12-23: "Too small and too faint", over the bricks (the corner) and over the dark (the side) alike: it was seen in neither place |

## Decisions and follow-ups

**Nothing is decided yet: the play has not happened.** What follows is what sonlm said on 2026-12-23 from memory. Nothing of it is applied until it is played, or until sonlm says to apply it without playing.

- The heart a landed chain gives back: "Highest.", then "20, the full chain" (`bank_heal_min` 10 → 20), said with none of the links opened.

**Wishes and opinions said from memory, kept for the close-out (`gds-correct-course` with sonlm; the agent writes no story by itself):**

- **On Hard, a landed chain never gives a heart back** (sonlm, round 2, 2026-12-23: "Also in hard mode. It will not give back", confirmed: "Yes, never on Hard"; when: "Follow-up after the playtest (Recommended)"). It changes the GDD's rule that difficulty changes only the death cost, so the GDD comes first; today `SlotState.apply_death()` is the only reader of the tier (FR25).
- **Embers pile up "Too fast"** (round 2). No number of this story sets that; the ember curve and the prices are E5's.
- **The dive is "Still a bit boring"** (round 1), with the wall things "Too easy" and the pile "Easy, nothing in the way".

**From round 3's answers (2026-12-23, from memory; page B was not opened), to be asked again at the play, where pages C and D stand ready:**

- **The camera kick on a bounce: "Stronger than B's"** (B is 4.5 px; the game has 2.5).
- **The white flash when hurt: "A sound and a stronger flash".** The stronger flash is this story's (a default, DESIGN and EXPERIENCE first); the hurt sound belongs to the sound work, Epic 3.
- **The diver's stretch on a bounce: "Can't see either"** (A's and B's): shown once more at a size that cannot be missed, then kept, changed or left.

**From round 4's answers (2026-12-23, from memory; the rooms were not opened), to be asked again at the play:**

- **The warning for a thing that is awake off screen: "In the side bar, big".** "Never saw it" and "Too small and too faint" were said without the rooms having been opened; that the eye went unnoticed in earlier play is sonlm's own word of 2026-12-17. A new place and size for it is a change of DESIGN and EXPERIENCE (the edge cue, `HudEdgeCue`, its art and its tests) and not a small one: a follow-up for `gds-correct-course`.
- **Getting the ember pile back is "Too safe"** (round 4; round 1: "Easy, nothing in the way"): the thing beside the pile goes to the pile and never to the diver. The glow's width is not the lever (sonlm: "As now"). The GDD wants the recovery to be "itself a daring move" (Pillar 1): a follow-up, GDD first.

<later rounds>

## Devlog / private build

<docs/devlog/cp2.md, drafted by the agent, approved by sonlm>
