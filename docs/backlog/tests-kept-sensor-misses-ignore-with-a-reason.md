# The tests-kept sensor misses an #[ignore] that gives a reason

Observed: the Q-4 test in `crates/cli/tests/serve.rs` gained `#[ignore = "timed: …"]`, and the
tests-kept sensor did not report it; it reported the deleted backlog entry on the timing test as a
deleted test file instead, since its name holds "test". Its marker for Rust reads only the bare
`#[ignore]`, so the form with a reason, which Clippy and the Rust reference both offer, and
`#[cfg_attr(…, ignore)]` pass unreported. OPS-nuc-gates-linux-platforms-report says the sensor
reports added `#[ignore]` markers; for these forms it does not. Since template release v0.15.0
the sensor is nuc's port, `nuc sense tests-kept`, so the fix belongs upstream in
hivevm/nuc-tools and reaches Nectar with a nuc release.

Where: the marker for `rs` of the tests-kept sensor in hivevm/nuc-tools, which ported the MARKERS
table of the template's `scripts/sensor-tests-kept.sh` of v0.14.5.

Reported upstream as <https://github.com/hivevm/nuc-tools/issues/219>, filed on 2026-12-25.
