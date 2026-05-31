use std::path::{Path, PathBuf};
use std::process::Command;

/// Recursively collect all `.asm` files under `dir`, excluding `boot.asm`
/// (which is assembled as a raw flat binary by run.sh, not linked into the ELF).
fn find_asm_files(dir: &Path, out: &mut Vec<PathBuf>) {
    if let Ok(entries) = std::fs::read_dir(dir) {
        for entry in entries.flatten() {
            let path = entry.path();
            if path.is_dir() {
                find_asm_files(&path, out);
            } else if path.extension().and_then(|e| e.to_str()) == Some("asm")
                && path.file_name().and_then(|n| n.to_str()) != Some("boot.asm")
            {
                out.push(path);
            }
        }
    }
}

fn main() {
    let out_dir = std::env::var("OUT_DIR").unwrap();

    let mut asm_files = Vec::new();
    find_asm_files(Path::new("src"), &mut asm_files);

    for asm_path in &asm_files {
        println!("cargo:rerun-if-changed={}", asm_path.display());

        let stem = asm_path.file_stem().unwrap().to_str().unwrap();
        let obj_path = PathBuf::from(&out_dir).join(format!("{stem}.o"));

        let status = Command::new("nasm")
            .args(["-f", "elf64"])
            .arg(asm_path)
            .arg("-o")
            .arg(&obj_path)
            .status()
            .expect("Failed to execute NASM. Is it installed and in your PATH?");

        if !status.success() {
            panic!("NASM failed to compile {}", asm_path.display());
        }

        // Pass the object file directly to the linker.
        println!("cargo:rustc-link-arg={}", obj_path.display());
    }

    println!("cargo:rerun-if-changed=src/main.rs");
    println!("cargo:rerun-if-changed=linker.ld");
}