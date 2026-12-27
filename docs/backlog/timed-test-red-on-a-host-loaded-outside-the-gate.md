# The timed test goes red on a host loaded outside the gate

Observed: `a_one_line_edit_of_the_guide_rebuilds_in_under_200_ms` failed once on a loaded host
under `nuc gate`, back when `scripts/check-timed.sh` still waited for the other checks itself
(hand-off 6e17dd5, *Unsure*). Today `nuc gate` runs the timed tests after its other checks. The
gate waits only for its own checks.

Where: `crates/cli/tests/serve.rs`, `scripts/check-timed.sh`.
