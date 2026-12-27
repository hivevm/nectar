//! The check scripts that build Nectar, which `nuc gate` runs side by side.
//!
//! Verifies: OPS-nuc-gates-timed-tests-alone

use std::fs;
use std::path::Path;

/// `cargo run -p nectar` and `cargo build -p nectar` resolve other features than `cargo test
/// --workspace`, so they replace `target/debug/nectar` while a test beside them starts it.
#[test]
fn no_check_script_builds_nectar_by_itself() {
    let scripts = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../scripts");
    let mut read = 0;
    for entry in fs::read_dir(scripts).unwrap() {
        let path = entry.unwrap().path();
        let name = path.file_name().unwrap().to_string_lossy().into_owned();
        if !name.starts_with("check-") || !name.ends_with(".sh") {
            continue;
        }
        read += 1;
        let script = fs::read_to_string(&path).unwrap();
        for line in script.lines().filter(|l| !l.trim_start().starts_with('#')) {
            let words: Vec<_> = line.split_whitespace().collect();
            assert!(
                !words.windows(2).any(|pair| pair == ["-p", "nectar"]),
                "{name} builds nectar with features of its own: {line}"
            );
        }
    }
    assert!(read > 0, "no check script was read");
}

/// `nuc gate` runs a check whose table sets `alone = true` after every other check, with nothing
/// beside it, so the timed tests get the machine to themselves; the tests of nuc-tools hold what
/// the key does, this one that the table of the timed tests sets it.
#[test]
fn the_table_of_the_timed_tests_runs_them_alone() {
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../nuc.toml");
    let config: toml::Table = fs::read_to_string(path).unwrap().parse().unwrap();
    let checks = config["check"].as_array().unwrap();
    let timed: Vec<_> = checks
        .iter()
        .filter(|check| {
            let run: Vec<_> = check["run"]
                .as_array()
                .unwrap()
                .iter()
                .map(|a| a.as_str())
                .collect();
            run == [Some("bash"), Some("scripts/check-timed.sh")]
        })
        .collect();
    assert_eq!(timed.len(), 1, "one table runs scripts/check-timed.sh");
    assert_eq!(
        timed[0].get("alone").and_then(toml::Value::as_bool),
        Some(true),
        "the table of the timed tests sets alone = true"
    );
}

/// A timed test that lost its ignore attribute runs among the parallel tests again, and
/// check-timed.sh would pass on nothing; it fails where no timed test ran.
#[cfg(unix)]
#[test]
fn the_timed_tests_fail_where_none_ran() {
    use std::os::unix::fs::PermissionsExt;
    use std::process::Command;

    let dir = Path::new(env!("CARGO_TARGET_TMPDIR")).join("timed-tests-none");
    let _ = fs::remove_dir_all(&dir);
    let bin = dir.join("bin");
    fs::create_dir_all(&bin).unwrap();
    let cargo = bin.join("cargo");
    fs::write(
        &cargo,
        "#!/bin/sh\necho 'test result: ok. 0 passed; 0 failed; 0 ignored'\n",
    )
    .unwrap();
    fs::set_permissions(&cargo, fs::Permissions::from_mode(0o755)).unwrap();
    let script = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../scripts/check-timed.sh");
    let mut path = std::ffi::OsString::from(&bin);
    path.push(":");
    path.push(std::env::var_os("PATH").unwrap());
    let output = Command::new("bash")
        .arg(script)
        .env("PATH", path)
        .output()
        .unwrap();
    assert_eq!(output.status.code(), Some(1), "{output:?}");
    assert!(
        String::from_utf8_lossy(&output.stderr).contains("no test ran"),
        "{output:?}"
    );
}
