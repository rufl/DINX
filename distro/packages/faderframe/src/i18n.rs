//! Embedded shared FaderFrame UI catalogs with English source fallback.
use std::borrow::Cow;
use std::collections::HashMap;
use std::sync::LazyLock;

#[derive(Clone, Copy, Debug, Eq, Hash, PartialEq)]
pub enum Language {
    English,
    PortugueseBrazil,
    PortuguesePortugal,
    Spanish,
}

static LANGUAGE: LazyLock<Language> = LazyLock::new(|| {
    let requested = std::env::var("DINX_FIRST_RUN_LANGUAGE")
        .ok()
        .filter(|value| !value.trim().is_empty())
        .or_else(|| std::env::var("LC_ALL").ok())
        .or_else(|| std::env::var("LC_MESSAGES").ok())
        .or_else(|| std::env::var("LANG").ok())
        .unwrap_or_default();
    parse_language(&requested)
});

static CATALOGS: LazyLock<HashMap<Language, HashMap<String, String>>> = LazyLock::new(|| {
    [
        (
            Language::PortugueseBrazil,
            include_str!("../locales/pt_BR.json"),
        ),
        (
            Language::PortuguesePortugal,
            include_str!("../locales/pt_PT.json"),
        ),
        (Language::Spanish, include_str!("../locales/es.json")),
    ]
    .into_iter()
    .filter_map(|(language, contents)| {
        let entries: HashMap<String, String> = serde_json::from_str(contents).ok()?;
        let normalized = entries
            .into_iter()
            .map(|(key, value)| (canonical_key(&key).into_owned(), value))
            .collect();
        Some((language, normalized))
    })
    .collect()
});

pub fn language() -> Language {
    *LANGUAGE
}

pub fn parse_language(value: &str) -> Language {
    let normalized = value
        .split(['.', '@'])
        .next()
        .unwrap_or_default()
        .replace('-', "_")
        .to_ascii_lowercase();
    match normalized.as_str() {
        "pt_br" => Language::PortugueseBrazil,
        "pt" | "pt_pt" => Language::PortuguesePortugal,
        "es" | "es_es" | "es_mx" | "es_ar" | "es_419" => Language::Spanish,
        _ => Language::English,
    }
}

fn canonical_key(message: &str) -> Cow<'_, str> {
    const CONTINUATION: &str = "\\\n";
    let mut parts = message.split(CONTINUATION);
    let Some(first) = parts.next() else {
        return Cow::Borrowed(message);
    };
    let Some(second) = parts.next() else {
        return Cow::Borrowed(message);
    };
    let mut normalized = String::with_capacity(message.len());
    normalized.push_str(first);
    normalized.push_str(second.trim_start());
    for part in parts {
        normalized.push_str(part.trim_start());
    }
    Cow::Owned(normalized)
}

pub fn tr(message: &str) -> &str {
    let key = canonical_key(message);
    CATALOGS
        .get(&language())
        .and_then(|catalog| catalog.get(key.as_ref()))
        .map(String::as_str)
        .unwrap_or(message)
}

include!(concat!(env!("OUT_DIR"), "/tr_format.rs"));

#[cfg(test)]
mod tests {
    use super::{parse_language, Language};

    #[test]
    fn locale_selection_normalizes_tags() {
        assert_eq!(parse_language("pt_BR.UTF-8"), Language::PortugueseBrazil);
        assert_eq!(parse_language("pt-PT"), Language::PortuguesePortugal);
        assert_eq!(parse_language("es_MX.UTF-8"), Language::Spanish);
        assert_eq!(parse_language("fr_FR.UTF-8"), Language::English);
    }
    #[test]
    fn formatted_ui_template_keeps_dynamic_values() {
        let rendered = crate::i18n::tr_format!("Added {} — {}", "one", "two");
        assert!(rendered.contains("one"));
        assert!(rendered.contains("two"));
        assert!(!rendered.contains("{}"));

        let from = "input";
        let to = "output";
        let named = crate::i18n::tr_format!("{from} → {to}", from = from, to = to);
        assert!(named.contains(from));
        assert!(named.contains(to));
        assert!(!named.contains("{from}"));
    }
}
