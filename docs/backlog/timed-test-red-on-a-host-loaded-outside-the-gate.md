# The timed test goes red on a host loaded outside the gate

Observed: under `nuc gate`, after `scripts/check-timed.sh` waited for the other checks,
`a_one_line_edit_of_the_guide_rebuilds_in_under_200_ms` failed once on a loaded host (hand-off
6e17dd5, *Unsure*). The gate waits only for its own checks.

Where: `crates/cli/tests/serve.rs`, `scripts/check-timed.sh`.
