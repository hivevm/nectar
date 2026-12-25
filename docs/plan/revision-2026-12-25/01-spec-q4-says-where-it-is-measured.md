# Ticket: Q-4 says where the gate measures it (drafted specification change)

## What to build

Q-4 is measured "in under 200 ms on a developer machine". The test that verifies it,
`a_one_line_edit_of_the_guide_rebuilds_in_under_200_ms` in `crates/cli/tests/serve.rs`, decides
something else: the median of nine warm rebuilds of a debug build, on every host that runs it:
under `nuc gate` locally and on the hosted runner of `checks.yml`, and on the macOS and Windows
runners of `platforms.yml`, which only report. So the criterion does not say what the test decides.

Keeping the test inside the gate has cost the work since the last revision:

- three reworks of the same bound: a1fa342 runs the timed tests alone after every other check,
  9ca28ce decides on the median of nine, and def04d1 makes `scripts/check-timed.sh` wait for the
  other checks of `nuc gate` by reading the process table;
- a test of that wait, `the_timed_tests_wait_for_every_other_check_of_the_gate` in
  `crates/cli/tests/scripts.rs`, with stand-ins for `ps` and `cargo`;
- one red run under the gate on a loaded host after the wait was in place (the hand-off 6e17dd5,
  *Unsure*);
- the timed tests take about 5 s alone and finished last, at 101 s, in one run of the gate on this
  host, since they wait for every other check.

Two drafts for `docs/SPECIFICATION.md`, for the human to choose from or to reject:

- **A. The text says what the test decides.**

  > **Q-4** — Responsiveness while writing: an edit shows up in the browser before the writer
  > looks over. Measured as the median of nine rebuilds of the user guide in a debug build, each
  > after a one-line edit, with the engine cache warm, in under 200 ms, while no other check of the
  > gate runs.

  Draft A leaves the red run on a loaded host unsolved: the gate waits only for its own checks.

- **B. The bound is reported, not gated.** The text stays as it is. The timed test leaves the
  gate and becomes a measure that the gate prints and that fails nothing, in the manner of a
  sensor ([NUC-checks-are-bash §4](../../adr/NUC-checks-are-bash.md)).

Accepted ADRs whose basis this moves, for the human to judge
([`AGENTS.md` §3](../../../AGENTS.md#3-adr-rules), rule 7):

- [OPS-nuc-gates-linux-platforms-report §4](../../adr/OPS-nuc-gates-linux-platforms-report.md),
  which has `scripts/check-timed.sh` wait until no other check of the gate runs.
- [OPS-nuc-gates-linux-platforms-report §6](../../adr/OPS-nuc-gates-linux-platforms-report.md),
  which runs it on macOS and Windows.
- [NUC-decisions-cite-tests §5](../../adr/NUC-decisions-cite-tests.md), since under draft B no test
  decides Q-4 any more.

Draft A leaves all three clauses standing. Draft B needs an ADR that supersedes
OPS-nuc-gates-linux-platforms-report, through the `propose-adr` skill. Since under draft B no test
decides Q-4, that ADR must also narrow NUC-decisions-cite-tests §5 for Q-4
([NUC-documents-are-fixed §2](../../adr/NUC-documents-are-fixed.md)).

The revision found no other accepted ADR that either draft contradicts. That is a claim for the
human to check.

## Acceptance criteria

- [ ] Given the human's decision, when the change lands, then Q-4 names the measure the gate
      decides (draft A), or the gate reports the bound and the superseding ADR is accepted
      (draft B), or the ticket closes with the reason for neither.
- [ ] Given draft A, when the traceability check runs, then the timed test still cites Q-4 and
      passes alone under `nuc gate`.
- [ ] Given draft B, when `nuc gate` runs, then the median of the rebuilds is printed, a median of
      200 ms or more fails nothing, and the superseding ADR is accepted before the code lands.

## Read first

- Touches: `docs/SPECIFICATION.md`, `crates/cli/tests/serve.rs`, `scripts/check-timed.sh`,
  `crates/cli/tests/scripts.rs`, `nuc.toml`, `.github/workflows/platforms.yml`
- OPS-nuc-gates-linux-platforms-report, *Decision* clauses 4 and 6.
- The hand-offs 7178d0f and 6e17dd5 (`git log -1 <commit>`), *Doubts*.

## Blocked by

- None (can start immediately)

## Mode

with the human: a change to the specification is the human's decision
([NUC-documents-are-fixed §2](../../adr/NUC-documents-are-fixed.md)), and
[DEV-one-agent-human-reviews](../../adr/DEV-one-agent-human-reviews.md) lets no work run unattended.
