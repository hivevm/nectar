//! The check scripts that build Nectar, which scripts/check-all.sh runs side by side.
//!
//! Verifies: OPS-nuc-gates-linux-platforms-report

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

/// `nuc gate`, which the git hooks run, starts the timed tests beside the checks still running, and
/// the wait of scripts/check-all.sh is none of its own. The stand-in for the gate has one other
/// check, which ends only once check-timed.sh has looked for it or has started cargo.
#[cfg(unix)]
#[test]
fn the_timed_tests_wait_for_every_other_check_of_the_gate() {
    use std::os::unix::fs::PermissionsExt;
    use std::process::Command;

    let dir = Path::new(env!("CARGO_TARGET_TMPDIR")).join("timed-tests-wait");
    let _ = fs::remove_dir_all(&dir);
    let bin = dir.join("bin");
    fs::create_dir_all(&bin).unwrap();
    for (name, body) in [
        (
            "ps",
            r#"touch "$DIR/looked"; PATH="$REAL_PATH" exec ps "$@""#,
        ),
        (
            "cargo",
            r#"[ -e "$DIR/ended" ] || touch "$DIR/beside"; touch "$DIR/looked"; echo "1 passed; 0 failed""#,
        ),
    ] {
        let path = bin.join(name);
        fs::write(&path, format!("#!/bin/sh\n{body}\n")).unwrap();
        fs::set_permissions(&path, fs::Permissions::from_mode(0o755)).unwrap();
    }
    let gate = r#"
        (until [ -e "$DIR/looked" ]; do sleep 0.1; done; touch "$DIR/ended") &
        NUC_GATE_LOCK_HOLDER=1 PATH="$DIR/bin:$PATH" bash "$SCRIPT"
        code=$?
        touch "$DIR/looked"
        wait
        exit "$code"
    "#;
    let script = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../scripts/check-timed.sh");
    let output = Command::new("bash")
        .args(["-c", gate])
        .env("DIR", &dir)
        .env("SCRIPT", script)
        .env("REAL_PATH", std::env::var_os("PATH").unwrap())
        .output()
        .unwrap();
    assert!(output.status.success(), "{output:?}");
    assert!(dir.join("ended").exists());
    assert!(
        !dir.join("beside").exists(),
        "cargo started while another check of the gate ran"
    );
}
