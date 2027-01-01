# DEV-image-with-features: The Dev Container is a base image with Features and a setup script, and the work needs no containers

- **Status:** 🟢 accepted
- **Date:** 2026-10-25
- **Deciders:** Markus Brigl
- **Applies to:** `.devcontainer/`, and every change that would have the work start or reach a container

## Context

Nectar is built, tested and run with Cargo, and its tests need no database and start no
containers; Graphviz and PlantUML are installed for the process engine of the command line, and
strace for the Q-5 test. The Dev Container ships as `mcr.microsoft.com/devcontainers/base:debian`
with Features for Java, the runtime of PlantUML, for Rust with the WebAssembly target, and for
`nuc`; `.devcontainer/setup.sh` installs the system packages, the GitHub CLI, and PlantUML,
cargo-deny and cargo-about pinned by checksum.
[NUC-container-hides-host-daemon](NUC-container-hides-host-daemon.md) keeps the host engine out of
its reach.

## Decision

We will keep the Dev Container as a base image with Features and `.devcontainer/setup.sh`, without
a `Dockerfile` or Compose, and give the work no access to any container engine.

**Out of scope:** which packages the setup script installs; the Dev Container Feature that
installs `nectar` for other projects, which the specification names and `hivevm/features` ships.

## Latitude

None.

## Alternatives considered

- **A `Dockerfile`** — everything in one place, but one more file to maintain for what the image,
  the Features and the script already give.
- **An engine inside the container or a remote one** — the catalogue's *Container access*; not
  needed while no test starts a container.

## Sources / Prior art

- Dev Container specification — <https://containers.dev/implementors/json_reference/>.

## Consequences

- Positive: nothing to maintain beyond what ships; no container engine for an agent to reach.
- Negative / trade-offs: a test that needs a container cannot be written until this is superseded.
- Follow-ups: none.

## Enforcement

**Not mechanically decidable:** that the work needs no container is a statement about the tests to
come, not about a file. What holds mechanically is already checked:
the rules `devcontainer/socket` and `devcontainer/lock` of `nuc gate` fail on a mounted host
socket and an unlocked Feature
([NUC-container-hides-host-daemon](NUC-container-hides-host-daemon.md)).
