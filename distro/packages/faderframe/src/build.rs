use std::collections::BTreeMap;
use std::env;
use std::fs;
use std::path::PathBuf;

fn rust_string(value: &str) -> String {
    serde_json::to_string(value).expect("serialize Rust string literal")
}

fn main() {
    let manifest = PathBuf::from(env::var_os("CARGO_MANIFEST_DIR").expect("manifest dir"));
    let locales = manifest.join("locales");
    let specs = [
        ("pt_BR.json", "PortugueseBrazil"),
        ("pt_PT.json", "PortuguesePortugal"),
        ("es.json", "Spanish"),
    ];
    let mut catalogs = Vec::new();
    for (filename, language) in specs {
        println!(
            "cargo:rerun-if-changed={}",
            locales.join(filename).display()
        );
        let source = fs::read_to_string(locales.join(filename)).expect("localization catalog");
        let catalog: BTreeMap<String, String> =
            serde_json::from_str(&source).expect("valid localization catalog");
        catalogs.push((language, catalog));
    }

    let mut generated = String::from("macro_rules! tr_format {\n");
    for (source, _) in catalogs[0]
        .1
        .iter()
        .filter(|(source, _)| source.contains('{'))
    {
        generated.push_str("    (");
        generated.push_str(&rust_string(source));
        generated.push_str(" $($args:tt)*) => {{\n");
        generated.push_str("        match $crate::i18n::language() {\n");
        for (language, catalog) in &catalogs {
            if let Some(target) = catalog.get(source) {
                generated.push_str(&format!(
                    "            $crate::i18n::Language::{} => format!({} $($args)*),\n",
                    language,
                    rust_string(target)
                ));
            }
        }
        generated.push_str("            _ => format!(");
        generated.push_str(&rust_string(source));
        generated.push_str(" $($args)*),\n        }\n    }};\n");
    }
    generated.push_str(
        "    ($template:literal $($args:tt)*) => { format!($template $($args)*) };\n}\npub(crate) use tr_format;\n",
    );
    let out = PathBuf::from(env::var_os("OUT_DIR").expect("Cargo OUT_DIR"));
    fs::write(out.join("tr_format.rs"), generated).expect("write generated format macro");
}
