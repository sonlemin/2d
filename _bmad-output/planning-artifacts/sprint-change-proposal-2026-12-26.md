# Sprint Change Proposal: a gate for the core loop, and it comes first

**Date:** 2026-12-26 · **Trigger:** Story 1.30 (CP2 gate, paused) · **Status:** approved by sonlm, 2026-12-26 ("Yes, write it in (Recommended)"), and written in · **Scope:** moderate (one new story, a new order, no code)

## 1. The issue

No gate in the plan asks whether the core loop is fun. sonlm, on the list of gates, 2026-12-26: "Where is the core gameplay loop. That is the most important ones". By picker, the same day: "Yes, put it first (Recommended)".

- **It was asked once.** M1, 2026-11-10: "does a long chain feel tempting and dangerous?" Yes. Four days later: "a bit boring" (2026-11-14).
- **It has not held.** "It feels too easy and simple to play", "No stress" (2026-12-23); "Still pretty easy even on hard2", "No stakes" (2026-12-24); the hard room: "Still easy, a bit dull even" (2026-12-24).
- **The plan relies on it.** The GDD's risk "The loop stops being fun" is answered with "each epic carries one playtest question", but none of the seven questions is about the loop. Story 1.30 asks only whether deaths are fair.
- **The weakest step is known.** GDD, step 4: "Decide when to cash out". In the build a landing, Snuff, a cling that runs out and a hit all bank every held ember; only death loses them. So there is little to decide (`chain_state.gd`, checked 2026-12-24).

Type of issue: a gap in the original plan, found by playing.

## 2. Impact

| Where | Effect |
|---|---|
| Epic 1 | Can be finished as planned, with one more story. New story 1.42, placed before 1.30. No story is renumbered |
| Story 1.30 | Stays paused. Its six rounds come after the loop gate; steps the new loop changes are reworded then |
| Stories 1.31–1.40 (menus) | Not blocked: menus do not build on this answer |
| Story 1.41 (save format frozen) | Waits: a changed loop may change what is saved |
| Epics 2, 4, 5, 6, 7 | Wait for the yes: the boss and the Layer 1 rooms are built on the loop |
| Epic 3 (sound) | No new rule: it already waits for Epic 2 |
| GDD | Dependencies, the "no" rule, one risk row, the E1 row |
| Architecture, UX, narrative | No change now. A kept try-out brings its own |
| Code, tests, builds | None. The try-outs stay outside `game/` |

**Milestone 2's scope does not change.** Its order does.

## 3. The way forward

**Chosen: direct adjustment** (one story and a new order). Effort low, risk low. The cost is time before Epic 2, as long as the try-outs take.

- **Rollback:** not useful. The kit works; nothing in it has to go for the question to be asked.
- **A smaller milestone:** not needed. If the answer stays no after all three try-outs, the GDD's loop is reopened (below).

## 4. The changes

### 4.1 `epics.md`: a new story, placed before Story 1.30

> ### Story 1.42: The loop gate: one more bounce
>
> *(Played before Story 1.30. It has the next free number so that no story is renumbered; sprint change 2026-12-26.)*
>
> **Type:** playtest
>
> As the designer,
> I want to know that the core loop is tempting and scary before anything is built on it,
> So that the boss, Layer 1 and the hub stand on a loop I want to play again.
>
> **Acceptance Criteria:**
>
> **Given** the three try-outs sonlm picked on 2026-12-24 (enemies that attack, the chain as a gamble, a loop of three rooms), built one at a time outside `game/`
> **When** sonlm plays one, and the server shows that its page was opened
> **Then** the record says, in sonlm's words, how each step of the loop did: burn bright, be hunted, cash out or risk it, go again
>
> **Given** a try-out sonlm has played
> **When** the gate question is asked: "Did you want one more bounce when you could have stopped safely, and were you scared of what it could cost?"
> **Then** the answer is recorded as yes, no or mixed; a yes closes the gate only when it is given again after a second play on another day (M1's yes lasted four days)
>
> **Given** the yes
> **When** the gate closes
> **Then** what sonlm keeps goes into the GDD first, then becomes dev stories in Epic 1 placed before Story 1.30, and 1.30's rounds are checked against the new loop
>
> **Given** a no or a mixed answer
> **When** try-outs are left
> **Then** the next one is built from what was learned; when all three are played and the answer is still not yes, the GDD's Core Gameplay Loop is reopened with sonlm before any other design work
>
> **Given** the gate is open
> **When** the next story is picked
> **Then** no story of Epics 2 and 4–7 starts, and Stories 1.30 and 1.41 wait; the menu stories 1.31–1.40 may go on

### 4.2 `epics.md`: order and rules

- **E1 checkpoints.** OLD: "CP1 Foundations (1.1–1.15) → CP2 Kit (1.16–1.30) → CP3 Menus and meta (1.31–1.41)". NEW: "CP1 Foundations (1.1–1.15) → **Loop gate (1.42)** → CP2 Kit (1.16–1.30) → CP3 Menus and meta (1.31–1.41)", with the note that CP2's stories 1.16–1.29 were done before the gate was added.
- **E1 playtest question.** OLD: "do HP and Flare Toss keep deaths fair?" NEW: "first, do you want one more bounce, and is it scary? (Loop gate, 1.42) Then, do HP and Flare Toss keep deaths fair? (1.30)"
- **Dependencies.** ADD: "Loop gate (1.42) → 1.30, 1.41, E2, E4 and everything after them".
- **Rules for every epic.** ADD: "**Every epic's playtest also asks the loop question** ('do you still want one more bounce?'). A no reopens the loop gate."
- **Story 1.30.** OLD: "**Given** CP2 is complete (Stories 1.16–1.29)". NEW: "**Given** the loop gate is closed with a yes (Story 1.42) and CP2 is complete (Stories 1.16–1.29, and the stories the loop gate added)".

### 4.3 GDD (`gdd.md`, its `epics.md`, the decision log)

- **Development Epics, E1's question** and **Dependencies:** as in 4.2.
- **Risks, "The loop stops being fun".** OLD: "each epic carries one playtest question; a 'no' blocks the epics that build on it until it is fixed". NEW: "the loop has its own gate before anything is built on it (Story 1.42), and every later playtest asks its question again; a 'no' reopens the gate".
- **Decision log:** an entry with sonlm's words and the date.
- **The Core Gameplay Loop section is not touched.** Nothing about the loop itself is decided here.

### 4.4 `sprint-status.yaml`, Story 1.30, the playtest record

- `1-42-the-loop-gate-one-more-bounce: backlog` on the line before 1.30, so it is the next story picked. 1.30 stays `in-progress` (paused).
- Story 1.30's Change Log and notes, and the record: one entry each. Tasks 8–18 stay as they are.

## 5. Who does what

- **sonlm:** plays the try-outs, answers, says what is kept.
- **The agent:** writes the changes above; builds the try-outs one at a time; checks that each was played before asking; writes what is kept into the GDD before any code.
- **Done when:** the documents above agree, the next backlog story is 1.42, and the tests that read these files are green.

## Checklist

1.1–1.3 done · 2.1–2.5 done · 3.1 action (GDD) · 3.2–3.3 N/A · 3.4 action (sprint status) · 4.1 viable, chosen · 4.2 not viable · 4.3 not needed · 4.4 done · 5.1–5.5 done · 6.1–6.2 done · 6.3–6.5 done (approved and written in, 2026-12-26)
