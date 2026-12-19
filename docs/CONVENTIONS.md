# Conventions — Nectar

> How this project writes code and tests **where no check decides it**: the judgement calls. What
> a module may know, what a test asserts and never does, the shape of an error, how a thing is
> named when the glossary has no word for it. Whoever settles a convention updates this file
> inline, an agent included, in the same change as the review or code that settled it. The
> reviewer always has it ([NUC-documents-are-fixed §6](adr/NUC-documents-are-fixed.md)).

An entry says in a sentence or two what is done and why; the why tells a convention from a habit.
A convention a check can decide is the check, not an entry. One that constrains future choices is
an ADR. What the golden path already shows needs none. Few entries that hold beat many that are
skimmed. The design revision drops what prevented nothing
([`AGENTS.md` §5](../AGENTS.md#5-quality-bar--definition-of-done)).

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
  rule `docs/check-tables` of `scripts/check-docs.sh`.
- **A self-test decides by what it sees, never by the clock** — a case asserts an output, a file,
  or a process, since a case timed in seconds breaks on a loaded runner, as one of the runner's did
  (#78). A time bound only fails a run that hangs.
- **A skill points at the runner's sensor line** — a skill reads a sensor from its line in
  `scripts/check-all.sh --verbose`, and names its script only to pass another option, to run it on
  instruction, to read its report apart from the runner's, as the plain-rules sensor is (#104), or
  to read it in a loop where a run of the runner costs many times the sensor's, as the dispatcher
  reads the frontier once per wave.
