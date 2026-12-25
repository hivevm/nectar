# Conventions — Nectar

> How this project writes code and tests **where no check decides it**: the judgement calls. What
> a module may know, what a test asserts and never does, the shape of an error, how a thing is
> named when the glossary has no word for it. What an entry holds, who adds it when, and where a
> convention belongs instead is [NUC-documents-are-fixed §6](adr/NUC-documents-are-fixed.md).

The why of an entry tells a convention from a habit. What the golden path already shows needs
none. Few entries that hold beat many that are skimmed; which go is
[`AGENTS.md` §5](../AGENTS.md#5-quality-bar--definition-of-done).

- **A port is as narrow as its one caller.** It carries what the host must provide and nothing
  it could decide: the `Fetcher` returns bytes and a media type, while whether that is an image,
  the cache and `--offline` stay in the core. So every host behaves alike, and a new adapter is
  small.
- **A rule changes everywhere it is stated** — a change to a rule, a step, or a name searches
  the tree for its old wording and for every citation of its anchor, and corrects them in the
  same change. A link check sees the anchor, never a sentence that restates it.
- **A self-test asserts what it builds** — it takes its fixtures from the tree it copies or writes
  them itself, never from the template's own ADRs, scripts, or numbers, so it holds in a derived
  project and after a normalization.
- **A font whose licence reserves its name is bundled unmodified,** as its foundry publishes it:
  the SIL Open Font License withholds a Reserved Font Name from a modified version, and a subset
  or a conversion is one, as the Latin subset of IBM Plex Mono was. Its line in the nearest
  `NOTICE` points to its licence text with `see <path>`.
- **A check's cases are a table** — a new or changed case goes into the table before the code
  that meets it. A case expects a key, a rule identifier and a reason word that the message ends
  in, such as `[docs/adr-index:twice]`, and the data of the finding, never its wording, so that
  rewording a message breaks no port. That a check has a table and its self-test reads it is the
  rule `docs/check-tables`.
- **A self-test decides by what it sees, never by the clock** — a case asserts an output, a file,
  or a process, since a case timed in seconds breaks on a loaded runner, as one of the runner's did
  (hivevm/nuc#78). A time bound only fails a run that hangs.
- **A skill points at the gate's sensor line** — a skill reads a sensor from its line in
  `nuc gate --verbose`, and names `nuc sense <name>` only to pass another option, to run it on
  instruction, to read its report apart from the gate's, as the plain-rules sensor is
  (hivevm/nuc#104), or to read it in a loop where a run of the gate costs many times the sensor's,
  as the dispatcher reads the frontier once per wave.
- **A check fails where it finds nothing to judge** — it counts what it read and fails when the
  count is zero, since the check of the citation styles passed where it found no style
  ([OUT-citation-styles-by-sa](adr/OUT-citation-styles-by-sa.md)).
- **A check reads what it judges from the source** — never from the report of the tool it checks,
  since `check_crate_notices` of `scripts/release.sh` passed on an empty list of packages and
  without the `NOTICE` of a real crate while it read the records of cargo-about
  ([OPS-crate-notices-by-cargo-about](adr/OPS-crate-notices-by-cargo-about.md)).
