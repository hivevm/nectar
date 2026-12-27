#!/usr/bin/env bash
#
# Builds and packages the Nectar command line, and sums its archives, for a tag nectar-v*.
#
# The one script behind .github/workflows/nectar-release.yml, a workflow that publishes rather than
# checks, by the host's CLI in a step of its own (NUC-host-is-an-adapter §2), and that
# nuc.toml names under not_gates; nuc gate still runs this script by its table in nuc.toml, so
# what the release packs is checked before a tag is pushed. The release itself is the
# maintainer's (DEV-one-agent-human-reviews): the workflow runs it on a pushed tag, never this
# repository's hooks.
#
# - without a command, the check nuc gate runs: the files every archive carries are
#   there — LICENSE, at least one NOTICE under crates/ — and the package nectar is the command line;
#   release/install-nectar.sh installs an archive packed as package packs it, refuses one altered
#   after its checksum, and refuses a target SHA256SUMS does not name; the glibc
#   floor package enforces refuses a binary that needs more than glibc 2.35, in package too, which
#   writes no archive then; and every font, script and image a crate embeds with include_bytes! or
#   include_str! is named in the nearest NOTICE, and an archive's NOTICE carries every NOTICE of
#   the crates, the theme's included, with the licence texts they point to
#   (Verifies: OPS-release-archives-attested); cargo-about writes the notices of the crates of all
#   targets, with no placeholder for a copyright line, under the licences deny.toml allows, and
#   package refuses a target without its notices (Verifies: OPS-crate-notices-by-cargo-about); an
#   archive's NOTICE names the CSL project and the licence of its citation styles, which hayagriva
#   packs, each style names that licence, and the NOTICE of hayagriva is the one that decision read
#   (Verifies: OUT-citation-styles-by-sa);
# - notices writes target/notices/<target>.txt for every target: the notices of the crates its
#   binary compiles in, which package appends to the NOTICE of the archive. It runs on Linux, where
#   cargo-about has a published binary, for the targets of every host;
# - package <target> builds nectar for the Rust target in release mode with the locked versions,
#   fails for a Linux target whose binary needs a glibc newer than 2.35, and packs the binary,
#   LICENSE, and the NOTICE files of the crates as one NOTICE with the licence texts they cite and
#   the target's notices of target/notices/, into
#   nectar-<version>-<target>.tar.gz, or .zip for Windows, the version taken from GITHUB_REF_NAME;
#   the archive's name goes to GITHUB_ENV as ARCHIVE where that is set, and to stdout;
# - sums <directory> writes SHA256SUMS of the archives in the directory.
#
# What the workflow itself has to hold, .github/scripts/check-release-workflow.sh checks.
#
# Usage:
#     scripts/release.sh [notices | package <target> | sums <directory>]
# Exit code 0 on success, 1 when a step fails, 2 on an unknown command.

set -euo pipefail

# The newest glibc a Linux archive may need: that of ubuntu-22.04, where it is built.
GLIBC_FLOOR=2.35

# The targets a release has an archive for, as nectar-release.yml builds them.
TARGETS=(x86_64-unknown-linux-gnu aarch64-unknown-linux-gnu x86_64-apple-darwin
  aarch64-apple-darwin x86_64-pc-windows-msvc)

# The NOTICE of hayagriva that OUT-citation-styles-by-sa read, by its SHA-256. Where an update of
# hayagriva changes it, read which works and licences it names before this sum follows.
STYLES_NOTICE_SHA256=c55d71b6d0b06bd6df5c0be804707430b8317550a6ec8ad8b140f2a0d0d798bc

# shellcheck source-path=SCRIPTDIR source=../.agents/lib/bash.sh
source "$(dirname "${BASH_SOURCE[0]}")/../.agents/lib/bash.sh"

# shellcheck source-path=SCRIPTDIR source=../.agents/lib/root.sh
source "$(dirname "${BASH_SOURCE[0]}")/../.agents/lib/root.sh"
usage="scripts/release.sh [--root <dir>] [notices | package <target> | sums <directory>]"
enter_root "${BASH_SOURCE[0]}" "$usage" "$@"
set -- "${ARGS[@]}"
rest_args "${BASH_SOURCE[0]}" "$usage" 2 "$@"

# check — what every archive carries is in the tree.
check() {
  local errors=0 notices=(crates/*/NOTICE)
  [[ -f LICENSE ]] || { echo "LICENSE is missing, which every archive carries" >&2; errors=1; }
  [[ -f "${notices[0]}" ]] \
    || { echo "no crates/*/NOTICE, the first of the NOTICEs every archive carries" >&2; errors=1; }
  grep -qx 'name = "nectar"' crates/cli/Cargo.toml \
    || { echo "crates/cli/Cargo.toml does not name the package nectar, which the release builds" >&2; errors=1; }
  check_glibc || errors=1
  check_notices || errors=1
  check_crate_notices || errors=1
  check_installer || errors=1
  ((errors == 0)) || { echo "Release check FAILED." >&2; return 1; }
  echo "Release check passed."
}

# check_glibc — the floor package enforces: versions up to GLIBC_FLOOR pass, newer ones fail, and
# on a Linux host the versions a binary of the host needs are read.
check_glibc() {
  local errors=0 version
  for version in 2.2.5 2.17 2.34 2.35; do
    glibc_within_floor "$version" || { echo "the glibc floor refuses $version" >&2; errors=1; }
  done
  for version in 2.36 2.39 2.43 3.0; do
    ! glibc_within_floor "$version" || { echo "the glibc floor allows $version" >&2; errors=1; }
  done
  if [[ "$(uname -s)" == Linux ]] && command -v objdump > /dev/null 2>&1; then
    version="$(glibc_needed "$(command -v ls)")"
    [[ "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]] \
      || { echo "no glibc version read from $(command -v ls): '$version'" >&2; errors=1; }
  fi
  check_package_floor || errors=1
  return "$errors"
}

# check_package_floor — package itself, with stand-ins for cargo and objdump: a binary that needs
# glibc 2.43 fails and leaves no archive, one that needs 2.35 is packed.
check_package_floor() {
  local work errors=0 target=x86_64-floorcheck-linux-gnu out
  local archive=nectar-9.9.9-x86_64-floorcheck-linux-gnu.tar.gz
  work="$(mktemp -d)"
  # shellcheck disable=SC2064 # the paths are fixed now
  trap "rm -rf '$work' 'target/$target' 'target/notices/$target.txt' '$archive'" RETURN
  printf '#!/bin/sh\nmkdir -p "target/%s/release" && echo stand-in > "target/%s/release/nectar"\n' \
    "$target" "$target" > "$work/cargo"
  # shellcheck disable=SC2016 # $NEEDED expands in the stand-in, not here
  printf '#!/bin/sh\necho "0000000000000000 DF *UND* 0000000000000000 (GLIBC_$NEEDED) memcpy"\n' \
    > "$work/objdump"
  chmod 755 "$work/cargo" "$work/objdump"
  try_package() {
    NEEDED="$1" PATH="$work:$PATH" GITHUB_REF_NAME=nectar-v9.9.9 GITHUB_ENV='' \
      bash scripts/release.sh package "$target" 2>&1
  }
  if out="$(try_package 2.35)" || [[ -e "$archive" ]] || [[ "$out" != *"has no notices"* ]]; then
    echo "package did not refuse a target without the notices of its crates: $out" >&2; errors=1
  fi
  mkdir -p target/notices
  echo "stand-in notices" > "target/notices/$target.txt"
  if out="$(try_package 2.43)" || [[ -e "$archive" ]] || [[ "$out" != *"needs glibc 2.43"* ]]; then
    echo "package did not refuse a binary that needs glibc 2.43: $out" >&2; errors=1
  fi
  if ! out="$(try_package 2.35)" || [[ ! -e "$archive" ]]; then
    echo "package did not pack a binary that needs glibc 2.35: $out" >&2; errors=1
  elif ! grep -qx "stand-in notices" <<< "$(tar xzOf "$archive" "${archive%.tar.gz}/NOTICE")"; then
    echo "the packed NOTICE lacks the notices of the target's crates" >&2; errors=1
  fi
  return "$errors"
}

# glibc_needed <binary> — the newest GLIBC_ symbol version the binary needs, empty for none; fails
# when objdump cannot read the binary.
glibc_needed() {
  local symbols
  symbols="$(objdump -T "$1")" || return 1
  grep -o 'GLIBC_[0-9][0-9.]*' <<< "$symbols" | sed 's/^GLIBC_//' | sort -uV | tail -n 1 || true
}

# glibc_within_floor <version> — whether a glibc version is GLIBC_FLOOR or older.
glibc_within_floor() {
  [[ "$(printf '%s\n%s\n' "$1" "$GLIBC_FLOOR" | sort -V | tail -n 1)" == "$GLIBC_FLOOR" ]]
}

# check_installer — release/install-nectar.sh against archives packed and summed by the functions
# package and sums use, served from a file:// base; the binary is a stand-in, so no release
# build is needed.
check_installer() {
  local work errors=0 target=x86_64-unknown-linux-gnu version=9.9.9 archive out
  work="$(mktemp -d)"
  # shellcheck disable=SC2064 # the directory is fixed now
  trap "rm -rf '$work'" RETURN
  mkdir -p "$work/base/nectar-v$version"
  printf '#!/bin/sh\necho "nectar %s"\n' "$version" > "$work/nectar"
  chmod 755 "$work/nectar"
  echo "stand-in notices" > "$work/notices"
  archive="$(pack "$target" "$version" "$work/nectar" "$work/notices" "$work/base/nectar-v$version")"
  sums "$work/base/nectar-v$version"
  cp "$work/base/nectar-v$version/SHA256SUMS" "$work/SHA256SUMS"
  echo "$version" > "$work/VERSION"
  try_install() {
    NECTAR_RELEASE_BASE="file://$work/base" NECTAR_TARGET="$1" \
      sh release/install-nectar.sh "$work/SHA256SUMS" "$work/VERSION" "$2" 2>&1
  }

  if ! out="$(try_install "$target" "$work/ok")" || [[ "$(sh "$work/ok/nectar")" != "nectar $version" ]]; then
    echo "install-nectar.sh did not install a matching archive: $out" >&2; errors=1
  fi
  # Where the host is the one the archive serves, the installer finds the target itself.
  if [[ "$(uname -s)/$(uname -m)" == Linux/x86_64 && -e /lib64/ld-linux-x86-64.so.2 ]]; then
    if ! out="$(try_install "" "$work/detected")" || [[ ! -x "$work/detected/nectar" ]]; then
      echo "install-nectar.sh did not find the target of this host: $out" >&2; errors=1
    fi
  fi
  if out="$(try_install aarch64-apple-darwin "$work/other")" || [[ "$out" != *"names no"* ]]; then
    echo "install-nectar.sh did not refuse a target SHA256SUMS does not name: $out" >&2; errors=1
  fi
  # A VERSION that is not X.Y.Z: a leading zero, a part missing, a suffix, empty.
  local bad
  for bad in 09.9.9 9.9 9.9.9x ''; do
    printf '%s\n' "$bad" > "$work/VERSION"
    if out="$(try_install "$target" "$work/bad")" || [[ "$out" != *"not X.Y.Z"* ]]; then
      echo "install-nectar.sh did not refuse VERSION '$bad': $out" >&2; errors=1
    fi
  done
  echo "$version" > "$work/VERSION"
  # A valid archive with another binary, under the checksum of the first.
  printf '#!/bin/sh\necho "replaced"\n' > "$work/nectar"
  rm "$work/base/nectar-v$version/$archive"
  pack "$target" "$version" "$work/nectar" "$work/notices" "$work/base/nectar-v$version" > /dev/null
  if out="$(try_install "$target" "$work/altered")" || [[ -e "$work/altered/nectar" ]] \
    || [[ "$out" != *"checksum"* ]]; then
    echo "install-nectar.sh installed an archive altered after its checksum: $out" >&2; errors=1
  fi
  return "$errors"
}

# notices <crates directory> — every NOTICE under it, the theme's included, in a fixed order.
notices() {
  find "$1" -name NOTICE -not -path '*/target/*' | LC_ALL=C sort
}

# cited <notice> — the licence texts the NOTICE points to with "see <path>", each path taken
# relative to the NOTICE's directory. Every "see" names a file.
cited() {
  local dir path
  dir="$(dirname "$1")"
  grep -oE 'see [^ ;,]+' "$1" | while read -r _ path; do
    echo "$dir/$path"
  done
}

# archive_notice <crates directory> <file> — writes the NOTICE of an archive: every NOTICE of the
# crates in turn, each "see <path>" turned into "see <name> below", then each licence text they
# cite once, under a line "---- <name> ----". A missing text, or two different texts of one name,
# fail it.
archive_notice() {
  local crates="$1" out="$2" notice text base names=() texts=() i known
  : > "$out"
  while read -r notice; do
    if [[ -s "$out" ]]; then echo >> "$out"; fi
    sed -E 's#see ([^ ;,]+/)?([^/ ;,]+)#see \2 below#g' "$notice" >> "$out"
    while read -r text; do
      [[ -f "$text" ]] || { echo "$notice points to $text, which is missing" >&2; return 1; }
      base="$(basename "$text")"
      known=0
      for i in "${!names[@]}"; do
        [[ "${names[$i]}" == "$base" ]] || continue
        known=1
        cmp -s "$text" "${texts[$i]}" \
          || { echo "two licence texts named $base differ: ${texts[$i]} and $text" >&2; return 1; }
      done
      if ((!known)); then names+=("$base"); texts+=("$text"); fi
    done < <(cited "$notice")
  done < <(notices "$crates")
  for i in "${!names[@]}"; do
    printf '\n---- %s ----\n\n' "${names[$i]}" >> "$out"
    cat "${texts[$i]}" >> "$out"
  done
}

# unnamed_bundles <crates directory> — every font, script or image a crate's source embeds with
# include_bytes! or include_str! that the nearest NOTICE above it does not name, by a path or a
# glob relative to that NOTICE, one per line.
unnamed_bundles() {
  local crates source include file dir rel pattern named
  crates="$(realpath "$1")"
  while IFS= read -r source; do
    include="${source#*:}"
    source="${source%%:*}"
    include="${include#*\"}"
    include="${include%\"*}"
    file="$(realpath -m "$(dirname "$source")/$include")"
    dir="$(dirname "$file")"
    while [[ "$dir" == "$crates"/* && ! -f "$dir/NOTICE" ]]; do dir="$(dirname "$dir")"; done
    named=0
    if [[ -f "$dir/NOTICE" ]]; then
      rel="${file#"$dir"/}"
      while read -r pattern; do
        # shellcheck disable=SC2053 # the pattern is a glob
        if [[ "$rel" == $pattern ]]; then named=1; fi
      done < <(grep -oE '[A-Za-z0-9_.*/-]+\.(ttf|otf|woff2?|js|png|jpe?g|gif|svg)' "$dir/NOTICE")
    fi
    ((named)) || echo "${file#"$crates"/}"
  done < <(grep -roE --include='*.rs' \
    'include_(bytes|str)!\("[^"]+\.(ttf|otf|woff2?|js|png|jpe?g|gif|svg)"\)' "$crates"/*/src \
    | LC_ALL=C sort -u)
}

# check_notices — every font, script and image the crates embed is named in a NOTICE, and the
# NOTICE of an archive carries every NOTICE of the crates with the licence texts they cite; both
# rules held on fixtures first.
check_notices() {
  local errors=0 unnamed work notice first name file
  work="$(mktemp -d)"
  # shellcheck disable=SC2064 # the directory is fixed now
  trap "rm -rf '$work'" RETURN

  # Fixtures: a font with no NOTICE line is named, with one it is not; a missing text and two
  # different texts of one name fail the archive's NOTICE, one text cited twice is carried once.
  mkdir -p "$work/crates/x/src" "$work/crates/x/fonts" "$work/crates/y"
  printf 'static F: &[u8] = include_bytes!("../fonts/New-Regular.ttf");\n' > "$work/crates/x/src/lib.rs"
  printf 'Old (fonts/Old-*.ttf); see fonts/OFL.txt\n' > "$work/crates/x/NOTICE"
  echo "OFL" > "$work/crates/x/fonts/OFL.txt"
  [[ "$(unnamed_bundles "$work/crates")" == "x/fonts/New-Regular.ttf" ]] \
    || { echo "unnamed_bundles does not name a font no NOTICE names" >&2; errors=1; }
  printf 'New (fonts/New-*.ttf); see fonts/OFL.txt\n' >> "$work/crates/x/NOTICE"
  [[ -z "$(unnamed_bundles "$work/crates")" ]] \
    || { echo "unnamed_bundles names a font its NOTICE names" >&2; errors=1; }
  if ! archive_notice "$work/crates" "$work/NOTICE" 2> /dev/null \
    || [[ "$(grep -c '^---- OFL.txt ----$' "$work/NOTICE")" != 1 ]] \
    || [[ "$(grep -c 'see OFL.txt below' "$work/NOTICE")" != 2 ]]; then
    echo "archive_notice does not carry a text cited twice once" >&2; errors=1
  fi
  printf 'Y; see OFL.txt\n' > "$work/crates/y/NOTICE"
  echo "another OFL" > "$work/crates/y/OFL.txt"
  ! archive_notice "$work/crates" "$work/NOTICE" 2> /dev/null \
    || { echo "archive_notice accepts two different texts of one name" >&2; errors=1; }
  printf 'Y; see LICENSE\n' > "$work/crates/y/NOTICE"
  ! archive_notice "$work/crates" "$work/NOTICE" 2> /dev/null \
    || { echo "archive_notice accepts a missing text" >&2; errors=1; }

  # The tree.
  unnamed="$(unnamed_bundles crates)"
  if [[ -n "$unnamed" ]]; then
    echo "a crate embeds files no NOTICE names:" >&2
    while read -r file; do echo "  $file" >&2; done <<< "$unnamed"
    errors=1
  fi
  if archive_notice crates "$work/archive-NOTICE"; then
    while read -r notice; do
      first="$(head -n 1 "$notice")"
      grep -qxF "$first" "$work/archive-NOTICE" \
        || { echo "the archive's NOTICE lacks $notice" >&2; errors=1; }
    done < <(notices crates)
    while read -r name; do
      grep -qxF -- "---- $name ----" "$work/archive-NOTICE" \
        || { echo "the archive's NOTICE points to $name, whose text it lacks" >&2; errors=1; }
    done < <(grep -oE 'see [^ ;,]+ below' "$work/archive-NOTICE" | sed -E 's/^see (.*) below$/\1/')
  else
    errors=1
  fi
  return "$errors"
}

# crate_notices <file> <target>... — writes the notices of the crates the targets compile in.
crate_notices() {
  local out="$1" raw target args=() status=0
  shift
  command -v cargo-about > /dev/null 2>&1 \
    || { echo "cargo-about is not on the PATH; .devcontainer/setup.sh installs it" >&2; return 1; }
  for target in "$@"; do args+=(--target "$target"); done
  # Every crate is fetched first, so that cargo-about reads the same texts with and without network.
  cargo fetch --quiet --locked || return 1
  raw="$(mktemp)"
  cargo-about generate --offline --locked --fail -c release/about.toml -m crates/cli/Cargo.toml \
    "${args[@]}" -o "$raw" release/notices.hbs \
    && join_notices "$raw" release/crates > "$out" || status=1
  rm -f "$raw"
  return "$status"
}

# join_notices <records> <texts> — the notices from the records release/notices.hbs makes of
# cargo-about: the crates of each licence text with the text, then each NOTICE a crate ships or
# <texts>/<crate>-<version>/ holds. A crate without a source is one of this repository and is left
# out. Where cargo-about found no text and took the standard one of the licence, a copyright line in
# it is a placeholder, however it is written, but for the one of Unicode, which names its owner, and
# the one in the appendix of Apache, which shows how to write a notice and is none. A crate with a
# placeholder takes <texts>/<crate>-<version>/LICENSE instead, and fails without it.
join_notices() {
  awk -F '\t' -v texts="$2" '
    function slurp(file,    line, all, found) {
      found = 0; all = ""
      while ((getline line < file) > 0) { found = 1; sub(/\r$/, "", line); all = all line "\n" }
      close(file)
      return found ? all : ""
    }
    # A text that differs from an earlier one only in blank lines at its ends joins its crates.
    function block(names, body) {
      sub(/^([ \t]*\n)+/, "", body); sub(/[ \t\n]+$/, "", body)
      if (!((licence, body) in at)) {
        at[licence, body] = ++blocks; title[blocks] = licence; texts_of[blocks] = body
      }
      names_of[at[licence, body]] = names_of[at[licence, body]] names
    }
    function flush(    i, names, own) {
      if (licence !~ /^Apache/ \
        && (tolower(text) ~ /[[<{](year|yyyy|owner|full ?name|copyright holders?)[]>}]/ \
          || (standard && text ~ /(^|\n)Copyright/ && licence !~ /^Unicode/))) {
        for (i = 1; i <= n; i++) {
          own = slurp(texts "/" id[i] "/LICENSE")
          if (own == "") {
            print id[i] ": its licence text has a placeholder for the copyright line; name its" \
              " licence file in release/about.toml or add " texts "/" id[i] "/LICENSE" > "/dev/stderr"
            bad = 1
          } else block(named[i], own)
        }
      } else if (n > 0) {
        names = ""
        for (i = 1; i <= n; i++) names = names named[i]
        block(names, text)
      }
      n = 0; text = ""
    }
    !intext && /^@@crate / {
      sub(/^@@crate /, "")
      if ($3 == "") next
      n++
      id[n] = $1 "-" $2
      named[n] = $1 " " $2 ($4 == "" ? "" : ", " $4) "\n"
      if (!(id[n] in seen)) {
        seen[id[n]] = 1; crates[++count] = id[n]
        dir[count] = $5; sub(/[^\/\\]*$/, "", dir[count])
      }
      next
    }
    /^@@licence / { flush(); intext = 0; licence = substr($0, 11); next }
    /^@@(text|standard)$/ { intext = 1; standard = /standard/; next }
    { sub(/\r$/, ""); text = text $0 "\n" }
    BEGIN {
      print "The binary compiles in the Rust crates below, each under the licence it is listed with."
      print "The source of each is at the address beside it and on https://crates.io."
    }
    END {
      flush()
      for (i = 1; i <= blocks; i++)
        printf "\n---- %s ----\n\n%s\n%s\n", title[i], names_of[i], texts_of[i]
      for (i = 1; i <= count; i++) {
        own = slurp(dir[i] "NOTICE") slurp(texts "/" crates[i] "/NOTICE")
        if (own != "") printf "\n---- NOTICE of %s ----\n\n%s", crates[i], own
      }
      exit bad
    }' "$1"
}

# licences <file> — the licences deny.toml allows or release/about.toml accepts, one per line, those
# of one crate only as '<crate> <licence>'.
licences() {
  awk '
    /^[[:space:]]*#/ { next }
    /^\[/ { crate = $0; gsub(/[][]/, "", crate); if (crate == "licenses") crate = "" }
    /crate = "[^"]+", allow = \[/ {
      split($0, part, "\""); one = part[2]; rest = $0; sub(/.*allow = \[/, "", rest)
      while (match(rest, /"[^"]+"/)) {
        print one " " substr(rest, RSTART + 1, RLENGTH - 2); rest = substr(rest, RSTART + RLENGTH)
      }
      next
    }
    /^(allow|accepted) = \[/ { list = 1; next }
    /^\]/ { list = 0 }
    list && match($0, /"[^"]+"/) {
      print (crate == "" ? "" : crate " ") substr($0, RSTART + 1, RLENGTH - 2)
    }' "$1" | LC_ALL=C sort
}

# noticed <notices> — the crates the notices list under a licence, one <crate>-<version> per line.
noticed() {
  awk '
    /^---- NOTICE of / { exit }
    /^---- .* ----$/ { state = 1; next }
    $0 == "" { state = (state == 1 ? 2 : 0); next }
    state == 2 { sub(/,$/, "", $2); print $1 "-" $2 }' "$1"
}

# stale_texts <texts> <notices> — each directory of <texts> whose crate and version the notices do
# not name, one per line.
stale_texts() {
  local dir id ids
  ids="$(noticed "$2")"
  for dir in "$1"/*/; do
    id="$(basename "$dir")"
    grep -qxF -- "$id" <<< "$ids" || echo "$id"
  done
}

# missing_notices <notices> <package>... — each crate the notices list without its NOTICE, one per
# line: one whose package directory holds a NOTICE, and Typst, whose NOTICE no package holds.
missing_notices() {
  local written="$1" ids dir id
  shift
  ids="$(noticed "$written")"
  {
    grep -E '^typst-[0-9]' <<< "$ids" || echo "typst"
    for dir in "$@"; do
      id="$(basename "$dir")"
      if [[ -f "$dir/NOTICE" ]] && grep -qxF -- "$id" <<< "$ids"; then echo "$id"; fi
    done
  } | while IFS= read -r id; do
    grep -qxF -- "---- NOTICE of $id ----" "$written" || echo "$id"
  done
}

# styles_noticed <notice> <sha256> <package>... — whether the notice names the CSL project, its
# repositories and the licence of its styles, and the packages are one hayagriva whose NOTICE has
# that sum and whose styles and locales each name that licence, but for alphanumeric, a work of
# Typst.
styles_noticed() {
  local notice="$1" sum="$2" address other errors=0
  shift 2
  for address in https://citationstyles.org/ https://creativecommons.org/licenses/by-sa/3.0/ \
    https://github.com/citation-style-language/{styles,locales}; do
    grep -qF "$address" "$notice" \
      || { echo "the archive's NOTICE does not name $address for the citation styles" >&2; errors=1; }
  done
  if [[ $# -ne 1 ]] || ! sha256sum -c --status <<< "$sum  $1/NOTICE" 2> /dev/null; then
    echo "the NOTICE of hayagriva is not the one OUT-citation-styles-by-sa read: ${*:-none}" >&2
    return 1
  fi
  grep -raq 'creativecommons.org/licenses/by-sa/3.0' "$1/archive" 2> /dev/null \
    || { echo "$1/archive holds no work under CC BY-SA 3.0, where the styles were" >&2; return 1; }
  other="$(grep -raL 'creativecommons.org/licenses/by-sa/3.0' "$1/archive" \
    | grep -v '/styles/alphanumeric\.cbor$')"
  [[ -z "$other" ]] \
    || { echo "hayagriva packs works that do not name CC BY-SA 3.0: $other" >&2; errors=1; }
  return "$errors"
}

# check_crate_notices — the rules of join_notices, licences, stale_texts, missing_notices and
# styles_noticed on fixtures, then the notices of the crates of all targets together.
check_crate_notices() {
  local work errors=0 out stale missing metadata packages styles sum gone
  work="$(mktemp -d)"
  # shellcheck disable=SC2064 # the directory is fixed now
  trap "rm -rf '$work'" RETURN

  mkdir -p "$work/a" "$work/texts"
  echo "NOTICE of a" > "$work/a/NOTICE"
  {
    printf '@@licence Apache (Apache-2.0)\n@@crate a\t1.0.0\tregistry\thttps://a\t%s/a/Cargo.toml\n' "$work"
    printf '@@crate own\t1.0.0\t\t\t/own/Cargo.toml\n@@standard\nApache text\nCopyright [yyyy] [name of copyright owner]\n'
    printf '@@licence MIT (MIT)\n@@crate b\t2.0.0\tregistry\thttps://b\t/b/Cargo.toml\n@@text\n'
    printf 'Copyright (c) <year> <copyright holders>\n'
    printf '@@licence MIT (MIT)\n@@crate c\t1.0.0-rc.1\tregistry\thttps://c\t/c/Cargo.toml\n@@text\n'
    printf '\nCopyright (c) B\n\n'
  } > "$work/raw"
  sed -e 's/^Copyright.*/Copyright (C) YEAR by AUTHOR/' -e 's/^@@text$/@@standard/' "$work/raw" \
    > "$work/raw-standard"
  sed 's/^Copyright (c).*/Copyright (c) [year] [fullname]/' "$work/raw" > "$work/raw-own"
  local raw
  for raw in "$work/raw" "$work/raw-standard" "$work/raw-own"; do
    if out="$(join_notices "$raw" "$work/texts" 2>&1)" || [[ "$out" != *"b-2.0.0: its licence"* ]]; then
      echo "join_notices does not refuse a placeholder for a copyright line: $out" >&2; errors=1
    fi
  done
  mkdir -p "$work/texts/b-2.0.0" "$work/texts/b-1.0.0" "$work/texts/c-1.0.0-rc.1"
  echo "Copyright (c) B" > "$work/texts/b-2.0.0/LICENSE"
  echo "NOTICE of b" > "$work/texts/b-2.0.0/NOTICE"
  if ! join_notices "$work/raw" "$work/texts" > "$work/out" || grep -q '<year>\|^own ' "$work/out" \
    || [[ "$(grep -cxE 'a 1\.0\.0, https://a|Apache text|b 2\.0\.0, https://b|c 1\.0\.0-rc\.1, https://c|Copyright \(c\) B|NOTICE of [ab]' \
      "$work/out")" != 7 ]]; then
    echo "join_notices does not carry each crate, text and NOTICE once:" >&2
    cat "$work/out" >&2; errors=1
  fi
  [[ "$(stale_texts "$work/texts" "$work/out")" == b-1.0.0 ]] \
    || { echo "stale_texts does not name a text of a version no target compiles in" >&2; errors=1; }
  mkdir -p "$work/packages/a-1.0.0" "$work/packages/c-1.0.0-rc.1" "$work/packages/d-1.0.0"
  touch "$work/packages"/{a-1.0.0,c-1.0.0-rc.1,d-1.0.0}/NOTICE
  [[ "$(missing_notices "$work/out" "$work/packages"/*)" == $'typst\nc-1.0.0-rc.1' ]] \
    || { echo "missing_notices does not name Typst and the crate whose NOTICE is missing" >&2; errors=1; }
  printf '%s\n' https://citationstyles.org/ https://creativecommons.org/licenses/by-sa/3.0/ \
    https://github.com/citation-style-language/{styles,locales} > "$work/styles"
  mkdir -p "$work/a/archive/styles"
  echo "http://creativecommons.org/licenses/by-sa/3.0/" > "$work/a/archive/styles/one.cbor"
  echo "MIT" > "$work/a/archive/styles/alphanumeric.cbor"
  sum="$(sha256sum "$work/a/NOTICE" | cut -d ' ' -f 1)"
  styles_noticed "$work/styles" "$sum" "$work/a" \
    || { echo "styles_noticed refuses a notice that names project and licence" >&2; errors=1; }
  for gone in citationstyles.org by-sa/3.0 language/styles language/locales; do
    sed "s#$gone##" "$work/styles" > "$work/styles-gone"
    ! styles_noticed "$work/styles-gone" "$sum" "$work/a" 2> /dev/null \
      || { echo "styles_noticed accepts a notice without $gone" >&2; errors=1; }
  done
  ! styles_noticed "$work/styles" "${sum//[0-9]/0}" "$work/a" 2> /dev/null \
    || { echo "styles_noticed accepts another NOTICE of hayagriva" >&2; errors=1; }
  ! styles_noticed "$work/styles" "$sum" "$work/a" "$work/a" 2> /dev/null \
    || { echo "styles_noticed accepts two versions of hayagriva" >&2; errors=1; }
  ! styles_noticed "$work/styles" "$sum" 2> /dev/null \
    || { echo "styles_noticed accepts a missing hayagriva" >&2; errors=1; }
  mkdir -p "$work/empty/archive"
  cp "$work/a/NOTICE" "$work/empty/"
  ! styles_noticed "$work/styles" "$sum" "$work/empty" 2> /dev/null \
    || { echo "styles_noticed accepts a hayagriva without styles" >&2; errors=1; }
  echo "MIT" > "$work/a/archive/styles/two.cbor"
  ! styles_noticed "$work/styles" "$sum" "$work/a" 2> /dev/null \
    || { echo "styles_noticed accepts a style under another licence" >&2; errors=1; }
  [[ "$(licences release/about.toml | grep -c .)" -gt 1 ]] \
    || { echo "licences reads none from release/about.toml" >&2; errors=1; }
  if ! out="$(diff <(licences deny.toml) <(licences release/about.toml))"; then
    echo "deny.toml (<) and release/about.toml (>) differ in the licences they allow:" >&2
    echo "$out" >&2; errors=1
  fi

  if crate_notices "$work/all" "${TARGETS[@]}"; then
    stale="$(stale_texts release/crates "$work/all")"
    [[ -z "$stale" ]] \
      || { echo "release/crates holds texts of crates no target compiles in: $stale" >&2; errors=1; }
    # The packages themselves say which NOTICE files there are, not the records of cargo-about.
    metadata="$(cargo metadata --offline --locked --format-version 1)" || errors=1
    mapfile -t packages < <(grep -oE '"manifest_path":"[^"]+"' <<< "$metadata" \
      | sed -E 's/.*:"(.*)\/Cargo\.toml"$/\1/')
    ((${#packages[@]})) || { echo "cargo metadata names no package" >&2; errors=1; }
    missing="$(missing_notices "$work/all" "${packages[@]}")"
    [[ -z "$missing" ]] \
      || { echo "the notices lack the NOTICE of: ${missing//$'\n'/, }" >&2; errors=1; }
    mapfile -t styles < <(printf '%s\n' "${packages[@]}" | grep '/hayagriva-[0-9][^/]*$')
    archive_notice crates "$work/archive-NOTICE" \
      && styles_noticed "$work/archive-NOTICE" "$STYLES_NOTICE_SHA256" "${styles[@]}" || errors=1
  else
    errors=1
  fi
  return "$errors"
}

# write_notices — target/notices/<target>.txt for every target. A run that fails leaves no
# file of an earlier one, which package would take for its own.
write_notices() {
  local target
  mkdir -p target/notices
  rm -f target/notices/*.txt
  for target in "${TARGETS[@]}"; do
    crate_notices "target/notices/$target.partial" "$target"
    mv "target/notices/$target.partial" "target/notices/$target.txt"
    echo "target/notices/$target.txt"
  done
}

# pack <target> <version> <binary> <crates notice> <directory> — packs the binary, LICENSE and the
# NOTICE of an archive, which carries the licence texts the crates' NOTICEs cite and then the
# notices of the crates compiled in, as nectar-<version>-<target>/ into
# nectar-<version>-<target>.tar.gz, or .zip for Windows, in the directory, and prints the archive's
# name.
pack() {
  local target="$1" version="$2" binary="$3" crates_notice="$4" dir="$5" name archive stage
  name="nectar-$version-$target"
  stage="$(mktemp -d)"
  mkdir "$stage/$name"
  cp LICENSE "$stage/$name/"
  # A command substitution runs pack without set -e, so a refusal returns by hand.
  archive_notice crates "$stage/$name/NOTICE" || { rm -rf "$stage"; return 1; }
  { echo; cat "$crates_notice"; } >> "$stage/$name/NOTICE" || { rm -rf "$stage"; return 1; }
  if [[ "$target" == *windows* ]]; then
    cp "$binary" "$stage/$name/nectar.exe"
    archive="$name.zip"
    (cd "$stage" && 7z a "$archive" "$name" > /dev/null)
  else
    cp "$binary" "$stage/$name/nectar"
    archive="$name.tar.gz"
    tar czf "$stage/$archive" -C "$stage" "$name"
  fi
  mv "$stage/$archive" "$dir/"
  rm -rf "$stage"
  echo "$archive"
}

# sums <directory> — writes SHA256SUMS of the archives in the directory, one line
# '<sha256>  <archive>' each.
sums() {
  (
    cd "$1"
    if command -v sha256sum > /dev/null 2>&1; then
      sha256sum -- nectar-*
    else
      shasum -a 256 -- nectar-*
    fi
  ) > "$1/SHA256SUMS.partial"
  mv "$1/SHA256SUMS.partial" "$1/SHA256SUMS"
}

# package <target> — the archive of one target.
package() {
  local target="$1" ref="${GITHUB_REF_NAME:?the tag nectar-v* names the version}" binary archive
  local crates_notice="target/notices/$target.txt"
  [[ -s "$crates_notice" ]] \
    || { echo "$target has no notices of its crates: scripts/release.sh notices writes $crates_notice" >&2; return 1; }
  cargo build --release --locked -p nectar --target "$target"
  binary="target/$target/release/nectar"
  [[ "$target" == *windows* ]] && binary="$binary.exe"
  if [[ "$target" == *-linux-gnu ]]; then
    local needed
    needed="$(glibc_needed "$binary")" \
      || { echo "objdump cannot read the glibc versions $binary needs" >&2; return 1; }
    glibc_within_floor "${needed:-0}" \
      || { echo "$binary needs glibc $needed, newer than the floor $GLIBC_FLOOR" >&2; return 1; }
  fi
  archive="$(pack "$target" "${ref#nectar-v}" "$binary" "$crates_notice" .)"
  [[ -n "${GITHUB_ENV:-}" ]] && echo "ARCHIVE=$archive" >> "$GITHUB_ENV"
  echo "$archive"
}

case "${1:-}" in
  "") check ;;
  notices) [[ $# -eq 1 ]] || { echo "usage: $0 notices" >&2; exit 2; }; write_notices ;;
  package) [[ $# -eq 2 ]] || { echo "usage: $0 package <target>" >&2; exit 2; }; package "$2" ;;
  sums) [[ $# -eq 2 ]] || { echo "usage: $0 sums <directory>" >&2; exit 2; }; sums "$2" ;;
  *) echo "usage: $0 [notices | package <target> | sums <directory>]" >&2; exit 2 ;;
esac
