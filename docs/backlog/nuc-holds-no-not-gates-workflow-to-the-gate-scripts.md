# nuc holds no workflow under not_gates to the scripts the gate runs

Observed: the runner's `# Not a gate:` lines let the check of the GitHub adapter hold that every
script such a workflow runs is one the runner runs too. nuc 0.13.0 reads `not_gates` in nuc.toml in
their place. Its ADR on that key leaves the scripts of such a workflow out of scope. So
OPS-nuc-gates-linux-platforms-report §6 rests on review: `platforms.yml` must run no script that
`nuc gate` does not run. The same holds for `nectar-release.yml`, which runs `scripts/release.sh`.
A check could decide that. The ADR names it as a follow-up, a finding to
send upstream to hivevm/nuc-tools.

Where: the rule `github/check-lists` of hivevm/nuc-tools, which reads `not_gates`.

Reported upstream as <https://github.com/hivevm/nuc-tools/issues/220>, filed on 2026-12-25.
