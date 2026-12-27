# Ticket: Decide with the human whether a successor of the toolchain ADR settles two findings

## What to build

The design revision of 2026-12-27 found two things about
[OPS-nuc-gates-timed-tests-alone](../../adr/OPS-nuc-gates-timed-tests-alone.md), the ADR in the
role `toolchain`. Each is a decision, so only the human settles it. Where the human wants a
change, the session proposes one successor through the `propose-adr` skill, and it interrogates
the human as that skill asks. The revision proposed no ADR itself, since that skill asks the human
before the first line.

1. **A merge before the result.** Clause 6 says that the maintainer must read the result of the
   workflow on macOS and Windows before merging a pull request, and must not merge while it is
   red. Since the design revision of 2026-12-25, five pull requests merged while their run still
   waited for macOS: #58, #63, #65, #66 and #72. For #63, #65 and #72, GitHub cancelled the macOS
   job later, after 15 minutes with no step run, while Windows passed. The run on `main` after the
   merge was red for the same reason on 7 of the 20 merges: #54, #55, #56, #59, #63, #64 and #66.
   Clause 6 says nothing of a job that got no runner. The maintainer works by the agreement that
   an unavailable macOS runner does not block a merge, against "read its result before merging".
   Candidates for the human:
   - a job that got no runner is no result, and the maintainer may merge on the other system's
     green result;
   - the clause stays, and the maintainer reruns the job until a runner takes it;
   - the clause stays, and the practice changes.
2. **A successor per release of nuc.** The role ADR got a successor three times in three days:
   - #48, for the gate of nuc 0.13.0 and its key `not_gates`;
   - #67, for the step form the rule `github/check-lists` reads;
   - #69, for the key `alone`, which made the ADR in force today.

   Each followed a release of `nuc` that changed one mechanic the *Decision* names. Each cost two
   rounds of review, one of them a repeat, and between 96632 + 3963101 cached and 189571 +
   8798281 cached tokens. #67 and #69 each moved the citations in 12 files outside `docs/`
   (27295b0, af8e763), 2 of the 24 changes this revision counted. The title grew from 22 words
   to 35.
   Candidates for the human:
   - the successor states what the gate must hold, and leaves how `nuc` spells it, such as a key
     or the form of a step, to `nuc.toml` and the test that reads it;
   - clauses 4 to 6 move into an ADR of their own, so that a mechanic of `nuc` supersedes the
     smaller ADR and leaves the citations of the role ADR in place;
   - the ADR stays, and the cost is accepted.

Ticket 05 may move the *Enforcement* line "The tests that cite Q-2, Q-3 and Q-4 build
`docs/guide/`" (its draft B). One successor carries both where the human decides both, since each
supersession costs a cycle of its own. Where ticket 05 is still open, the session asks the human
to decide it first.

## Acceptance criteria

- [ ] Given each of the two findings, when the session ends, then the hand-off names the human's
      decision on it, by the candidate chosen or the reason none was.
- [ ] Given a decision to change the ADR, when the change lands, then a successor proposed through
      `propose-adr` carries it, and the citations move by the skill's map.
- [ ] Given no decision to change it, when the ticket closes, then its deletion names the reason.
- [ ] Given the change, when `nuc gate` runs, then it passes.

## Read first

- Touches: `docs/adr/`, `nuc.toml`, `.github/workflows/platforms.yml`,
  `crates/cli/tests/scripts.rs`
- [OPS-nuc-gates-timed-tests-alone](../../adr/OPS-nuc-gates-timed-tests-alone.md), whole.
- `.agents/skills/propose-adr/SKILL.md`, and the entry `toolchain` of its catalogue.
- docs/plan/revision-2026-12-27/05-spec-q2-says-what-its-tests-measure.md, for draft B.
- The runs of the workflow Platforms on `main`: `gh run list --branch main --workflow Platforms`.

## Blocked by

- None (can start immediately)

## Mode

with the human: each finding is a decision, and
[DEV-one-agent-human-reviews](../../adr/DEV-one-agent-human-reviews.md) keeps the ADR record
with the maintainer.
