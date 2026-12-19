//! The check scripts that build Nectar, which scripts/check-all.sh runs side by side.
//!
//! Verifies: OPS-linux-gates-platforms-report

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
