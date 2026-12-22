---
baseline_commit: 7afcd77290aa56e7492b6d1c9bd631466455c23b
---

# Story 1.28: Death-card voice anchors

Status: done

**Type:** designer (sonlm decides; the agent drafts, checks and records) · **Epic:** 1, Kit v2: Fair Deaths, Full Move Set · **Checkpoint:** CP2 Kit (1.16–1.30) · **Branch:** `feat/m2-e1`

**Human gate:** Task 3. The agent HALTs there. It never picks, edits or approves a line for sonlm.

## Story

As the designer,
I want to approve three anchor lines for the death card before any death line is written,
so that the first story text testers read has the voice I want.

## Acceptance Criteria

1. **Candidates.** The agent drafts at least 8 candidate death lines, 2 or more for each of the four E1 causes: `crawler_walker`, `crawler_hoverer`, `lurker`, `spikes`. (The epic asks for at least 6.) A candidate is a **pair**: a LINE (what killed you) and a TIP (how to avoid it). [epics 1.28 AC1; NR1, NR21, NR22]
2. **Every candidate passes before sonlm sees it:**
   - the script in **The line checker** reports no `BAD` and no `OVER 328`;
   - each pair is 15 words or fewer (aim for 12);
   - each LINE and TIP is true in the game as built (**What kills you, and what saves you**);
   - each follows **The voice, in one list**.
3. **sonlm picks and edits 3 pairs as the death-card anchors.** Human gate. sonlm's words are recorded as written. [epics 1.28 AC1]
4. **The anchors are recorded** in `_bmad-output/narrative-design.md` → Dialogue Framework, in a new `### Voice Anchors` section, with the date. [epics 1.28 AC2]
5. **The E1 cause list is fixed** in the same section: the four ids, the name the player reads and the two string keys for each. It says that later epics add their own causes with their content (E2: `spiderling`, `weaver_bite`), within ≈ 8 causes and ≈ 120 words for M2. [epics 1.28 AC2; NR4]
6. **No `DEATH_*` string exists before the approval, and this story adds none.** Story 1.29 writes them. `git diff --stat <start commit> -- game` is empty at the end, and this prints nothing:
   ```bash
   grep -rnE "DEATH_[A-Z0-9_]+_(LINE|TIP)" game/text game/scripts game/scenes
   ```
7. **The documents agree with the approval** (**Docs to change**), and the test suite is green.

## Tasks / Subtasks

- [x] **Task 1: Draft (AC: 1)**
  - [x] 1.1 Read **The voice, in one list** and **What kills you, and what saves you**. Read `narrative-design.md` → Dialogue Style and Death card lines.
  - [x] 1.2 Draft at least 2 pairs per cause: one plain field note, and one whose LINE carries island idiom. **Starter lines** are measured and fact-checked; keep, improve or replace them.
  - [x] 1.3 The `lurker` options include the UX sample pair, so sonlm decides whether it stays (D4).
- [x] **Task 2: Check (AC: 2, 6)**
  - [x] 2.1 Run the line checker on every LINE and TIP. Redraft anything it flags.
  - [x] 2.2 Check each pair against the facts table. A TIP that would not have saved the player is redrafted, however good it sounds.
  - [x] 2.3 Run the grep in AC6. It prints nothing.
- [x] **Task 3: sonlm picks (AC: 3): HALT, human gate**
  - [x] 3.1 Open with two plain sentences: when you die, the game will show one line saying what killed you and one saying how to avoid it. Three sample lines, picked now, set the voice, and every later death line has to sound like them.
  - [x] 3.2 Ask with `AskUserQuestion`: one question per cause (four in one call). Each option's description holds the **whole pair**, because sonlm may see only the dialog. "Other" is for sonlm's own wording.
  - [x] 3.3 Then ask which three of the four picks are the samples (multi-select), and whether to change any word in them.
  - [x] 3.4 Run the checker on anything sonlm wrote or edited. If it flags something, or the line is not true in the game, say so and ask. Never change sonlm's wording silently.
  - [x] 3.5 If sonlm likes none for a cause, draft new ones from what sonlm said and ask again.
- [x] **Task 4: Record (AC: 4, 5)**
  - [x] 4.1 Add `### Voice Anchors` to `narrative-design.md` from the **Record template**.
  - [x] 4.2 In this file's Completion Notes, record every candidate shown, each question as asked and sonlm's answers verbatim. If a short answer needs reading (sonlm types with a Vietnamese input method: "yé" is "yes"), label the reading as yours.
- [x] **Task 5: Documents (AC: 7)**
  - [x] 5.1 Make the changes in **Docs to change**.
  - [x] 5.2 Add the reading-time item to `deferred-work.md`, owned by Story 1.29 (**For Story 1.29**, item 1).
- [x] **Task 6: Close**
  - [x] 6.1 Run the full suite (**Running the suite faster**): 44 tests, 0 failed, 4,130 `ok` lines, as at story creation.
  - [x] 6.2 Run both checks in AC6.
  - [x] 6.3 Update this file (File List, Change Log, Status `review`) and `sprint-status.yaml`. One docs commit; push only when sonlm asks.

### Review Findings

Code review 2026-12-22 of this story (`7afcd77..6fc113b`) and, at sonlm's choice, of the Layer 1 palettes (merge `a3ab904` with its closing docs commit `a8f0c6e`), which have no story file and had no code review. Three independent layers, all three reported. On the tree reviewed: 44 tests, 0 failed, 4,130 `ok` lines; the 29 sprite tool tests pass; every PNG rebuilds byte for byte.

- [x] [Review][Decision] The lurker's red wall glow is no longer red (palettes) — the glow is a light, so it multiplies the wall's colour, and the new blues hold almost no red. Rendered before and after with the lurker telegraphing: the wall within 24 px of its eyes averaged (62, 33, 69) on violet and averages (25, 45, 99) on blue. GDD Lurker (Telegraph), FR19 and M1's playtest finding ask for red light on the wall. Not asked at the 2026-12-22 look, whose question C was about the eyes. A glow the light budget demotes is an additive sprite and does draw red (81, 53, 95), so a swap now also changes its hue. [game/scripts/actors/lurker.gd:300, tools/sprites/palette_edge.txt] → **sonlm: "Bring the red back".** Fixed: the red sprite shows with the lit light at `Lurker.GLOW_HALO` 0.25 (`BudgetLight.halo`); the same wall now averages (77, 62, 113). sonlm's look at `20261222-81f0022`: "A. b / B. a" (read as: too weak, more red; the lurker is easy to see). Now `GLOW_HALO` 1.15 at `GLOW_ENERGY` 0.65, under the lurker's body and the player: about (119, 71, 115). Second look at `20261222-afdc1fe`: "A1, B1" (good, keep it; the body is better than before). Closed.
- [x] [Review][Decision] The approved lurker pair points the wrong way — the LINE ("It waits where the light is dim") says what this file's own table forbids ("That darkness is where the danger is: a bright light wakes it"), and AC2 asks for a true LINE; sonlm was told the TIP's weak point only. The TIP is weaker than was said: probed at 12 links, the edge eye shows on 0 of 54 telegraph ticks on screen and on 0 of 20 hunting ticks off screen. [_bmad-output/narrative-design.md:580] → **sonlm: "A bright lamp".** The pair is L3 now, in every document that quoted L1 as the example.
- [x] [Review][Decision] Four samples are recorded where the question asked for exactly three — sonlm ticked all four, the agent read that as four approvals and did not ask again; `narrative-design.md` states it without the "agent's reading" label, and AC3 and D6 still say three. [_bmad-output/narrative-design.md:583] → **sonlm: "Yes, all four".** Recorded here, in `narrative-design.md` and in the decision log; AC3 and D6 keep their text, with the outcome noted under D6.
- [x] [Review][Patch] No test ties the world's colours to the palette: `BACKDROP`, `LEDGE_RIM` and `AMBIENT_TINT` set back to violet pass every test [game/scripts/world/room_loader.gd:16, game/scripts/world/world.gd:56, game/tests/test_palettes.gd]
- [x] [Review][Patch] `floor_errors()` is no longer proved on the gutter: a version that skips the gutter passes `test_palettes` [game/tests/test_palettes.gd:236]
- [x] [Review][Patch] Two comments keep the old glow-to-eye ratio, 1.2 : 1; it is 1.35 to 1.43 now, and DESIGN says 1.4 [game/scripts/core/fx.gd:114, game/scripts/ui/hud/hud_edge_cue.gd:16]
- [x] [Review][Patch] The palette keys are still "greys/violets" [docs/architecture.md:231]
- [x] [Review][Patch] NR11 and NR8 still give a death line about one row; it is two, the cause and the tip, each within 328 px [_bmad-output/planning-artifacts/epics.md:1101, :1098]
- [x] [Review][Patch] Story 4.5 owns the rename of the zone ids, and its criteria don't mention it [_bmad-output/planning-artifacts/epics.md:2969]
- [x] [Review][Patch] Voice Anchors: "13 to 15 words" reads as a minimum (the rule is 15 at most, 12 the aim); "starts with a verb" refuses the ledger's own spare tip; it doesn't say that the eight strings go back to sonlm in Story 1.29, or that the line for a death with no cause is that story's too [_bmad-output/narrative-design.md:585]
- [x] [Review][Patch] The records say teal is seen only in a top-zone room's HUD until Story 4.5, but menus outside play use the top zone (D13), so Story 1.33's web gate and title come first; the ledger item needs that and an owner for the look [_bmad-output/implementation-artifacts/deferred-work.md:460]
- [x] [Review][Defer] The edge eye is under the 3 : 1 shape floor on the wall's bricks: 2.71 : 1 at brightness 3, 3.40 on violet [game/scripts/ui/hud/hud_edge_cue.gd] — deferred: from the palettes, not older; Story 1.30 already judges the eye's size and place
- [x] [Review][Defer] Three approved tips miss a way to die: a hoverer touched from the side or from below, spikes under a wall you hold (a cling slides down), a walker struck once (it takes two hits) [_bmad-output/narrative-design.md:578] — deferred: the words are sonlm's, and Story 1.29 brings all eight strings back

Red-checked in scratch copies, each caught by its new check: the halo off in `lurker.gd` and off in `budget_light.gd`; `BACKDROP`, `LEDGE_RIM` and `AMBIENT_TINT` set back to violet; `floor_errors()` skipping the gutter. After the fixes: 44 tests, 0 failed, 4,142 `ok` lines. Dismissed as noise: 4 (the 120-word budget's citation; the parallel script, whose runner does fail on engine errors; the middle zone's rounding, whose exact hexes stand beside it; the tint comment, whose 0.94 holds).

## Dev Notes

### What this story is (and isn't)

It is a writing and approval story. It changes documents only: no string, code, scene, test or build.

**Not here:**
- The `DEATH_*` strings, the card, its timing and the `death_log`: Story 1.29.
- The tier lines ("Embers left below. Once.") and the cache-gone line: Story 1.29.
- The line for a death with no cause (`&""`): Story 1.29 (ledger).
- The spiderling and Weaver bite lines: Story 2.10.
- Voices for the NPCs, Oda and the documents: Stories 4.3 and 4.25.

These anchors reach further than E1: Story 2.10's death lines and E5's creature entries must match them too.

### Decisions (the story author's; sonlm can veto any)

- **D1. A candidate is a pair.** Story 1.29 gives each cause two keys, `DEATH_<CAUSE>_LINE` and `DEATH_<CAUSE>_TIP`, each on its own row. Judging a LINE without its TIP would hide how they read together.
- **D2. The names the player reads are Crawler, Hoverer, Lurker and Spikes.** This is the first text that names the creatures. The names follow `narrative-design.md` (Layer 1 inhabitants: "crawlers, hoverers, lurkers"). The walker is just "Crawler". A walker and a hoverer need different tips, so they need different names. sonlm approves the names by approving lines that hold them.
- **D3. The LINE starts with the name.** FR37 wants the killer named, the GDD's metric is that testers can name what killed them in 80% of deaths, and both UX examples open that way.
- **D4. The UX sample for the lurker is one option, with its weakness said.** "Watch the edge for an opening eye." is in the UX documents as the example. The edge eye shows only for a lurker that is off screen, it is rare in the shipped shaft, and sonlm did not notice it at Story 1.27's look (2026-12-17). It tells you where a lurker is, not how to get away. The other lurker options say what saves you.
- **D5. 15 words a pair at most, 12 as the aim.** NR4 gives ≈ 120 words for ≈ 8 causes. The card also shows a tier line and moves on after about 3 s. Width is not the limit: 328 px holds about 75 characters.
- **D6. The fourth pick is kept, not approved.** sonlm picks one pair per cause and three become anchors. The fourth is recorded as a draft for Story 1.29, where all eight strings still need sonlm's approval. *Outcome (2026-12-22): sonlm picked four and, asked again at the code review, confirmed all four as samples. No draft was left over.*

### The voice, in one list

From `narrative-design.md` (Dialogue Style, Death card lines), which wins for story text, and EXPERIENCE.md (Voice and Tone):

- **A diver's field note:** short, factual, matter-of-fact, kind. A little ominous is fine. Never mocking, never jokey (humour is for the hub only), never a tutorial, never "You died".
- **The LINE may carry island idiom:** words from rope, iron, boilers, lamps, shifts and depth. **The TIP is always plain words**, because every death teaches and that beats voice.
- **Dialect is word choice and rhythm**, never spelling: no "goin'", no "o' the". It must read clearly to a non-native English player.
- **Shapes, never colours** (eye, glow, frame). The checker catches colour words.
- **No key names and no "press"**: keys can be changed.
- **The player is "you" or nobody.** Glim is never named or gendered here.
- **No clues.** Layer 1 has exactly three pointed clues and none is a death line: nothing about home, luck, coming back, or the creatures knowing you. "Hungry" is fine; "hateful" is not.
- **Nothing borrowed** from another game or story, no modern slang, no swearing, no "roguelike", no percentages.
- **Plain ASCII punctuation**, no exclamation marks.

### What kills you, and what saves you

Read from the code on 2026-12-22 (`crawler.gd`, `lurker.gd`, `player.gd`, `world.gd`, `sensing.gd`, `tuning.gd`). The card names only the **last** hit; earlier HP may have gone to something else.

| Cause id | What it does | True ways to avoid it | Don't claim |
|---|---|---|---|
| `crawler_walker` | Walks its ledge at 25 px/s and turns at walls and edges. It never sees or chases you. Touching any side costs 1 HP. | Hit it first: a slash reaches about 20 px further than its touch. Hit it from above in the air. Stay off its ledge: it never leaves it. | That one hit kills it: it takes 2, and is harmless for 0.3 s after the first. |
| `crawler_hoverer` | Hangs in the open shaft and drifts 10 px side to side over 2.4 s. It never chases. Any touch costs 1 HP. | Come down on top of it and attack just before you touch it: you bounce. Or fall well clear of its drift. | That it follows or dives at you. |
| `lurker` | Hides in the walls. It wakes when your light is big (a chain of 4 or more) and near. Its eyes open for 0.9 s, then it flies at you through walls. A touch costs 2 HP. | Make your light small once its eyes open: land, hold a wall, or put the light out (Snuff). In time, this **always** saves you, and it is harmless at once. A flare tossed at 4 or more links draws it off. | That you can hit or outfight it: nothing hurts it. That darkness is where the danger is: a bright light wakes it. |
| `spikes` | Fixed to a floor. A touch costs 1 HP and puts you back on the last safe ground. | Don't land on them: steer to a clear ledge, or hold a wall. | That you can hit them or bounce off them: you can't. |

No shipped room has spikes yet (only `rooms/dev/spikes.txt`), and E4 decides their final look, so don't describe their art in detail.

### Starter lines (measured, fact-checked, not approved)

| Cause | LINE | px | TIP | px | Words |
|---|---|---|---|---|---|
| walker, plain | Crawler. It never looks up. | 114 | Strike from above, or before it reaches you. | 186 | 13 |
| walker, idiom | Crawler. Walks its shift, stops for no one. | 183 | Strike first, or leave its ledge. | 138 | 14 |
| hoverer, plain | Hoverer. It drifts and does not look. | 154 | Come down on top of it and strike. | 148 | 15 |
| hoverer, idiom | Hoverer. It swings like a loose hook. | 156 | Strike before your feet touch it. | 138 | 13 |
| lurker, UX sample | Lurker. It waits where the light is dim. | 172 | Watch the edge for an opening eye. | 144 | 15 |
| lurker, plain | Lurker. It saw how bright you were. | 151 | When its eyes open, land or go dark. | 153 | 15 |
| lurker, idiom | Lurker. A bright lamp wakes the wall. | 160 | When its eyes open, land or go dark. | 153 | 15 |
| spikes, plain | Spikes. Nothing there to bounce on. | 147 | Look for a clear ledge before you drop. | 163 | 14 |
| spikes, idiom | Spikes. Old iron keeps its edge. | 135 | Steer for a clear ledge, or hold the wall. | 179 | 15 |

### The line checker

Not committed. Save it in your scratchpad with one LINE or TIP per row in a text file. It uses the game's font and the repo's own copy checks (`game/tests/strings_check.gd`), and takes under a second.

```gdscript
extends SceneTree
const StringsCheck := preload("res://tests/strings_check.gd")
func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ)
	var font: Font = load("res://fonts/fusion-pixel-8px-proportional-latin.otf")
	var rows: Array = [PackedStringArray(["keys", "en"])]
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "":
			continue
		var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		print("%3d px  %2d words  %s%s" % [int(ceilf(w)), line.split(" ", false).size(), line, "   <-- OVER 328" if w > 328 else ""])
		rows.append(PackedStringArray(["DEATH_X%d_LINE" % rows.size(), line]))
	for e in StringsCheck.check_glyphs(rows, font) + StringsCheck.check_copy(rows) + StringsCheck.check_formats(rows, {}):
		print("BAD  ", e)
	quit()
```

```bash
godot --headless --path game --script <scratchpad>/measure.gd -- <scratchpad>/lines.txt
```

A `BAD` line's "row N" counts from 2, since row 1 is the header. `--script` works here because nothing in it touches the `Game` autoload.

### Record template (`narrative-design.md`, right before `### Repeat Visits`)

```markdown
### Voice Anchors

Approved sample lines. Every later line for the same speaker must sound like them.

#### Death card (approved by sonlm, <date>; Story 1.28)

| Cause | LINE (what killed you) | TIP (how to avoid it) |
|---|---|---|
| <name> | <line> | <tip> |
| <name> | <line> | <tip> |
| <name> | <line> | <tip> |

What they share (the agent's reading, not sonlm's words): <2 to 4 short rules a later writer can follow>

**The E1 causes (fixed <date>):** ids are `Health.CAUSES` and save data, never renamed.

| Cause id | The player reads | String keys (written in Story 1.29) |
|---|---|---|
| `crawler_walker` | Crawler | `DEATH_CRAWLER_WALKER_LINE` / `_TIP` |
| `crawler_hoverer` | Hoverer | `DEATH_CRAWLER_HOVERER_LINE` / `_TIP` |
| `lurker` | Lurker | `DEATH_LURKER_LINE` / `_TIP` |
| `spikes` | Spikes | `DEATH_SPIKES_LINE` / `_TIP` |

Later epics add their causes with their content (E2: `spiderling`, `weaver_bite`), within ≈ 8 causes and ≈ 120 words for M2.
```

If sonlm changes a name, the second column follows. The ids never do.

### Docs to change

Line numbers are from 2026-12-22.

| File | Change |
|---|---|
| `narrative-design.md` | The new section. Voice-anchor gate (l.545): "Approved so far: the death card, <date> (Voice Anchors)." Death card lines, Format (l.639): two rows, the cause then the tip, each within 328 px; point to Voice Anchors. |
| `project-context.md` | Story text rule (l.81): the death card's anchors are approved (date, where); every other speaker is still gated. Add to "Last Updated". |
| GDD `gdd.md` (l.667) | "No NPC or death-card lines are written until…": the death card's anchors are approved (date). |
| GDD `decision-log.md` | A dated entry: the questions as asked, sonlm's answers as written, the three anchors. |
| `epics.md` | NR1 (l.1088): death card approved (date). UX-DR86 (l.730): its example becomes the approved lurker pair, or an approved anchor if the lurker is not one. |
| `EXPERIENCE.md` | The same replacement in Voice and Tone, "Death line" (l.170), and in J3 step 2 (l.397, a lurker death, so use the lurker pick). Update the front matter date. |
| `docs/development-guide.md` (l.179) | The death card has its anchors; where they are. |
| `deferred-work.md` | The reading-time item. |
| `sprint-status.yaml` | This story's status and `last_updated`. |

If sonlm picks the UX sample, the `epics.md` example and the two `EXPERIENCE.md` lines stay as they are.

**Leave alone:** the copy-rule example (`EXPERIENCE.md` l.177, `epics.md` UX-DR55), which shows how to name a shape and stays true; the mocks; the UX `review-*`, `validation-report.*` and `.decision-log.md` files, which are records.

### For Story 1.29 (pass these on)

1. **Reading time.** The card moves on after "about 3 s". The UX sample pair is 15 words, the tier line adds 4 and the cache-gone line 4 more. Record the longest approved pair's word count in the ledger item. Story 1.29 then checks on the laptop that the whole card can be read before it moves on, or lengthens the wait (UX-DR85 first).
2. A comma in a line means the CSV cell needs quotes.
3. Keys are never composed (`tr("DEATH_%s_LINE" % cause)` fails `test_strings`): use a table of whole literals.
4. `test_strings` checks colour words, glyphs and conversions, but not width. NR8's length check for death lines does not exist yet.

### Running the suite faster

`game/run_tests.sh` runs one test at a time and took 7 min 48 s here, most of it waiting on real time. The script below runs the same tests through the same runner, 6 at a time. Tried on 2026-12-22 on this 8-core server: the same 44 tests and 4,130 `ok` lines, 0 failed, in 1 min 37 s. Each test gets its own data folder, so saves and settings never collide.

```bash
#!/usr/bin/env bash
# usage: par_tests.sh <scratchpad folder>
set -u
cd /home/sonlm/project/2d/game; OUT=$(mktemp -d "$1/run.XXXX")
godot --headless --path . --import >/dev/null 2>&1
one() { t=$(basename "$1" .gd); mkdir -p "$OUT/$t.home"
  XDG_DATA_HOME="$OUT/$t.home" timeout 150 godot --headless --path . res://tests/runner.tscn -- "res://tests/$t.gd" >"$OUT/$t.log" 2>&1
  echo "$t $?" >>"$OUT/rc"; }
export -f one; export OUT
ls tests/test_*.gd tests/smoke_*.gd | xargs -P 6 -I{} bash -c 'one {}'
echo "tests: $(wc -l <"$OUT/rc")  failed: $(awk '$2!=0{print $1}' "$OUT/rc" | tr '\n' ' ')  ok lines: $(cat "$OUT"/*.log | grep -c '^ok')"
```

It skips one check that `run_tests.sh` makes (a stale committed `.translation`), which can't apply here because no CSV changes. If a test fails, run it again alone before reading anything into it.

### Lessons from earlier stories

- **1.26 and 1.27 looks:** long lists and project words got unreadable or missing answers. Keep the questions short, in plain words, with options. Don't say "anchor", "cause id" or "gutter" to sonlm.
- **1.27:** the edge eye went unnoticed in play. A tip that leans on it may teach nothing (D4).
- **1.17:** sonlm approves copy before it is committed, and an unused string key fails the suite. That is the second reason not to add keys here.

### Project Structure Notes

- Documents only, all in existing files. The checker and the test script stay in the scratchpad.
- One variance from the documents: `narrative-design.md` and NR11 say a death line is "about one row"; Story 1.29's criteria give the cause and the tip one row each. The epic is newer, and this story brings the narrative document in line.

### Project Context Rules

- Story text follows `narrative-design.md`: dialect in word choice, never phonetic spelling; Glim never gendered; exactly three pointed clues in Layer 1. No line is written before sonlm approves 3 anchors for that speaker.
- Copy names shapes, never colours. Keys are UPPER_SNAKE with a listed prefix (`DEATH` is listed).
- `Health.CAUSES` ids are save data and are never renamed.
- Every deferred item gets an owner from the agent that defers it (`→ **Owner: Story X** — why`); `test_deferred_owners` checks it.
- Before calling the story done, the suite is green.
- Godot 4.7.2, GDScript only, no addons. No library or engine research was needed: nothing here depends on one.

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.28, #Story 1.29, #Story 2.10; FR37; NR1–NR4, NR8, NR11, NR21, NR22; UX-DR55, UX-DR81–UX-DR86; "Story types and human gates"]
- [Source: _bmad-output/narrative-design.md#Dialogue Style, #M2 Clue Budget, #Death card lines, #Writing Scope, #Writing Workflow]
- [Source: _bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/EXPERIENCE.md#Voice and Tone, #Death card by difficulty, J3; DESIGN.md → Death card]
- [Source: _bmad-output/planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/gdd.md → Health and damage, Predators: Lurker, Enemies in Layer 1, success metric 2]
- [Source: game/scripts/rules/health.gd (`CAUSES`), game/tests/test_health.gd (`_test_causes`), game/tests/strings_check.gd, game/scripts/core/text_style.gd]
- [Source: _bmad-output/implementation-artifacts/deferred-work.md → "The death card has no line for a death with no cause", "The edge eye was not noticed in play", "body lines are readable but 'quite hard'"]
- [Source: docs/development-guide.md#Player-facing text]

## Dev Agent Record

### Agent Model Used

Claude Opus 5.6 (`claude-opus-5-6`)

### Debug Log References

- Line checker on the eight recorded rows, read back out of `narrative-design.md`: 135 to 188 px, no `BAD`, no `OVER 328`.
- Full suite: 44 tests, 0 failed, 4,130 `ok` lines, no `FAIL` and no engine error line, in 1 min 36 s (6 at a time); the same result in a second run at the close (1 min 24 s, the slowest tests first, 8 at a time).
- AC6: `git diff --stat 7afcd77 -- game` is empty; the `DEATH_*` grep prints nothing.

### Completion Notes List

**Candidates shown to sonlm (Tasks 1 and 2).** Nine pairs. The line checker reported no `BAD` and no `OVER 328` (widest: 188 px); its negative control (a colour word and a lone `%`) was flagged. Each pair is 15 words or fewer, and each was checked against the facts table and the code.

| # | Cause | LINE | TIP | Words |
|---|---|---|---|---|
| W1 | `crawler_walker` | Crawler. It never looks up. | Strike from above, or before it reaches you. | 13 |
| W2 | `crawler_walker` | Crawler. It walks its shift and sees no one. | Strike first, or leave its ledge. | 15 |
| H1 | `crawler_hoverer` | Hoverer. It drifts and does not look. | Strike just before you land on it. | 14 |
| H2 | `crawler_hoverer` | Hoverer. It swings like a loose hook. | Strike before your feet touch it. | 13 |
| L1 | `lurker` | Lurker. It waits where the light is dim. | Watch the edge for an opening eye. | 15 |
| L2 | `lurker` | Lurker. It saw how bright you were. | When its eyes open, land or go dark. | 15 |
| L3 | `lurker` | Lurker. A bright lamp wakes the wall. | When its eyes open, land or go dark. | 15 |
| S1 | `spikes` | Spikes. Nothing there to bounce on. | Look for a clear ledge before you drop. | 14 |
| S2 | `spikes` | Spikes. Old iron keeps its edge. | Steer for a clear ledge, or hold the wall. | 15 |

Two starter lines were changed: W2 was "Walks its shift, stops for no one", which is not true (a walker stands still for 0.3 s after a hit it survives); H1's tip was "Come down on top of it and strike", which leaves out the timing that saves you. L1 is the UX sample, unchanged.

**The questions as asked, and sonlm's answers verbatim (Task 3, 2026-12-22).** Each option showed its whole pair and what kind of line it is.

1. "When you die, the game shows two short lines: what killed you, then how to avoid it. Which pair do you like for the crawler that walks on a ledge?" (W1 "It never looks up"; W2 "It walks its shift") → "It walks its shift"
2. "Which pair do you like for the enemy that floats in the open shaft? (The name "Hoverer" is new to players. If you want another name, write it in Other.)" (H1 "It drifts"; H2 "Like a loose hook") → "Like a loose hook"
3. "Which pair do you like for the lurker, the creature in the wall that wakes when your light is big?" (L1 "Where the light is dim", its weak point said; L2 "How bright you were"; L3 "A bright lamp") → "Where the light is dim"
4. "Which pair do you like for spikes?" (S1 "Nothing to bounce on"; S2 "Old iron", with "the final spike art would have to be iron too") → "Old iron"
5. "Pick exactly three of your four lines as the samples. Every later death line has to sound like these three. The one you leave out is kept as a draft, and you approve it later with the final text." → "Crawler, Hoverer, Lurker, Spikes"
6. "Do you want to change any word in the four lines? This includes the names Crawler, Hoverer, Lurker and Spikes." ("Keep them as they are"; "Change the lurker tip", to L2's; "Change something else") → "Keep them as they are"

**Read as (the agent's reading):** all four pairs (W2, H2, L1, S2) are approved samples. The story and the gate ask for three, and D6 expected a fourth kept as a draft; sonlm picked four, and leaving one out would have been the agent's choice. Story 1.29 still brings all eight strings to sonlm before they are committed.

**Changed by the code review (2026-12-22):** L1's LINE makes the claim the facts table forbids ("That darkness is where the danger is"), so "each was checked against the facts table" above was not true of L1, and sonlm had been told its tip's weak point only. Asked again with both said, sonlm took L3. Asked whether all four are samples: "Yes, all four".

**What followed from the picks (as they stood before the review):**
- L1 was picked, so `EXPERIENCE.md` (l.170, l.397) and UX-DR86's example in `epics.md` stay as they are, as **Docs to change** says.
- L1's tip was kept with its weakness said twice (in question 3, and as an offered change in question 6).
- Two ledger items beyond the one Task 5.2 names, both from the picks: the lurker tip leans on the edge eye (owner Story 1.30), and the final spike art has to read as iron (owner E4).
- Longest approved pair: 15 words. The fullest card is 23 words with the tier line and the cache-gone line (ledger, owner Story 1.29).

### File List

- `_bmad-output/narrative-design.md` (new section Voice Anchors; the gate; Death card lines, Format)
- `_bmad-output/project-context.md` (story text rule; Last Updated)
- `_bmad-output/planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/gdd.md` (Narrative design)
- `_bmad-output/planning-artifacts/gdds/gdd-pixel_art_game-2026-11-10/decision-log.md` (entry of 2026-12-22)
- `_bmad-output/planning-artifacts/epics.md` (NR1)
- `docs/development-guide.md` (Player-facing text, Workflow)
- `_bmad-output/implementation-artifacts/deferred-work.md` (three items: Stories 1.29 and 1.30, E4)
- `_bmad-output/implementation-artifacts/sprint-status.yaml`
- `_bmad-output/implementation-artifacts/1-28-death-card-voice-anchors.md` (this file)

Changed by the code review (story and palettes):
- `game/scripts/core/budget_light.gd` (`halo`), `game/scripts/actors/lurker.gd` (`GLOW_HALO`)
- `game/scripts/core/fx.gd`, `game/scripts/ui/hud/hud_edge_cue.gd` (comments)
- `game/tests/test_palettes.gd`, `game/tests/test_light_budget.gd`, `game/tests/smoke_lurker.gd`
- `docs/architecture.md`, `docs/component-inventory.md`, `_bmad-output/game-architecture.md`
- `_bmad-output/planning-artifacts/ux-designs/ux-pixel_art_game-2026-11-10/EXPERIENCE.md` (the death line example, J3)
- and again: `narrative-design.md`, `epics.md`, `gdd.md`, `decision-log.md`, `project-context.md`, `deferred-work.md`, `sprint-status.yaml`

## Change Log

- 2026-12-22: sonlm's two looks at the red wall glow: "A. b / B. a" at `20261222-81f0022` (too weak, made stronger and drawn under the lurker's body), then "A1, B1" at `20261222-afdc1fe`: kept. The review has nothing open.
- 2026-12-22: Code review, with the Layer 1 palettes: 3 decisions (sonlm), 8 patches, 2 deferred, 4 dismissed. The lurker's pair is L3; all four pairs are confirmed samples; the lurker's red wall glow is back. The palette half changes `game/`; the story's own commit does not (AC6 is about that range). Status `done`.
- 2026-12-22: Story file created (`gds-create-story`), ready-for-dev. No question for sonlm was needed before the dev session: the choices are Task 3's.
- 2026-12-22: Nine candidate pairs drafted and checked; sonlm picked four as the death card's samples, no word changed. Recorded in `narrative-design.md` → Voice Anchors with the E1 cause list; documents and ledger brought in line. No string and no code. Status `review`.
