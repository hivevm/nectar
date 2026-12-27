# The timed test goes red on a host loaded outside the gate

Observed: `a_one_line_edit_of_the_guide_rebuilds_in_under_200_ms` failed once on a loaded host
under `nuc gate`, back when `scripts/check-timed.sh` still waited for the other checks itself
(hand-off 6e17dd5, *Unsure*). Today `nuc gate` runs the timed tests after its other checks. The
gate waits only for its own checks.

Reproduced on 2026-12-27 in the Dev Container, with 24 cores: under 24 busy loops beside it, at a
load of 15, the test passed three times. Under 120 busy loops, at a load of 47 to 100, it failed
each of four times, with medians of 245 to 320 ms. Without the loops it passed. nuc 0.15.0 cannot
wait for such load: a check takes `label`, `run`, `files`, `sensor`, and `alone`. The test names
the host's load in its failure, so that a red run shows whether the machine was busy.

Where: `crates/cli/tests/serve.rs`, `scripts/check-timed.sh`.
