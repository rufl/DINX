"""Focused source-shape checks for GTK localization rewrites."""
import importlib.util
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

spec = importlib.util.spec_from_file_location("localize_source", Path(__file__).with_name("localize_source.py"))
localize = importlib.util.module_from_spec(spec)
spec.loader.exec_module(localize)


class LocalizeSourceTests(unittest.TestCase):
    def transform(self, source):
        for marker, optional in (
            ("gtk::Label::new(", True),
            (".title(", False),
            (".set_title(", True),
            (".set_label(", False),
            (".set_tooltip_text(", True),
            (".set_text(", True),
        ):
            source, _ = localize.wrap_calls(source, marker, optional)
        return source

    def test_literal_and_option_signatures(self):
        source = 'gtk::Label::new(Some("Welcome")); dialog.title("Open"); label.set_text(Some("Loading")); widget.set_title(Some(&title)); label.set_text(&name); gtk::Label::new(None);'
        result = self.transform(source)
        self.assertIn('gtk::Label::new(Some(crate::i18n::tr("Welcome")))', result)
        self.assertIn('dialog.title(crate::i18n::tr("Open"))', result)
        self.assertIn('label.set_text(Some(crate::i18n::tr("Loading")))', result)
        self.assertIn('widget.set_title(Some(&title))', result)
        self.assertIn('label.set_text(&name)', result)
        self.assertIn('gtk::Label::new(None)', result)
        self.assertEqual(self.transform(result), result)

    def test_formats_translate_before_interpolation_and_capture_names(self):
        source = 'label.set_text(&format!("{from} → {to}")); label.set_tooltip_text(Some(&format!("{item:.width$} {{literal}} {item}", width = 3))); dialog.title(format!("{} — {heading}", name));'
        result = self.transform(source)
        self.assertIn('crate::i18n::tr_format!("{from} → {to}", from = from, to = to)', result)
        self.assertIn('Some(&crate::i18n::tr_format!("{item:.width$} {{literal}} {item}", width = 3, item = item))', result)
        self.assertIn('dialog.title(crate::i18n::tr_format!("{} — {heading}", name, heading = heading))', result)
        self.assertNotIn('crate::i18n::tr(&format!', result)
        self.assertEqual(self.transform(result), result)

    def test_trailing_comma_and_explicit_capture(self):
        source = 'label.set_text(&format!("{count} / {total}", count = visible.len(),));'
        result = self.transform(source)
        self.assertIn('crate::i18n::tr_format!("{count} / {total}", count = visible.len(), total = total,)', result)
        self.assertEqual(self.transform(result), result)

    def test_nested_format_and_static_match_branches(self):
        source = 'label.set_text(&match status { Some(e) => format!("Error: {e}"), None => "Ready".into(), }); dialog.title(if apply { "Apply" } else { "New" }); label.set_text(&format!("Outer {}", format!("inner {value}")));'
        result = self.transform(source)
        self.assertIn('Some(e) => crate::i18n::tr_format!("Error: {e}", e = e)', result)
        self.assertIn('None => crate::i18n::tr("Ready").into()', result)
        self.assertIn('if apply { crate::i18n::tr("Apply") } else { crate::i18n::tr("New") }', result)
        self.assertIn('crate::i18n::tr_format!("Outer {}", crate::i18n::tr_format!("inner {value}", value = value))', result)
        self.assertEqual(self.transform(result), result)

    def test_start_window_translates_text_passed_through_helpers(self):
        start = '''
fn heading(text: &str) { gtk::Label::new(Some(text)); }
fn choice(title: &str, detail: &str) {
    gtk::Label::new(Some(title));
    gtk::Label::new(Some(detail));
}
let detail = match item {
    0 => "New Project starts here".to_string(),
    1 => format!("New Project starts here · saved {ago}"),
    2 => "Tracks, routing and devices".to_string(),
    _ => format!("Saved {ago}"),
};
'''
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "start.rs"
            path.write_text(start)
            localize.localize_start_helpers(path)
            patched = path.read_text()
            self.assertIn('gtk::Label::new(Some(crate::i18n::tr(text)))', patched)
            self.assertIn('gtk::Label::new(Some(crate::i18n::tr(title)))', patched)
            self.assertIn('gtk::Label::new(Some(crate::i18n::tr(detail)))', patched)
            self.assertIn('crate::i18n::tr_format!("Saved {ago}", ago = ago)', patched)
            localize.localize_start_helpers(path)
            self.assertEqual(path.read_text(), patched)


class RuntimeLocaleTests(unittest.TestCase):
    def test_embedded_catalog_lookup_for_wizard_languages(self):
        package = Path(__file__).resolve().parent
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "src").mkdir()
            (root / "locales").mkdir()
            shutil.copyfile(package / "src/i18n.rs", root / "src/i18n.rs")
            shutil.copyfile(package / "src/build.rs", root / "build.rs")
            for locale in ("pt_BR", "pt_PT", "es"):
                shutil.copyfile(package / f"catalogs/{locale}.json", root / f"locales/{locale}.json")
            (root / "Cargo.toml").write_text(
                '[package]\nname = "faderframe-locale-test"\nversion = "0.1.0"\nedition = "2024"\n'
                '[dependencies]\nserde_json = "1"\n[build-dependencies]\nserde_json = "1"\n'
            )
            (root / "src/main.rs").write_text(
                'mod i18n;\n'
                'fn main() {\n'
                '    let ago = "yesterday";\n'
                '    println!("{}|{}|{}|{}", i18n::tr("Empty Project"),\n'
                '        i18n::tr("Projects you open or save are listed here."),\n'
                '        i18n::tr_format!("Saved {ago}", ago = ago),\n'
                '        i18n::tr("Uncatalogued text"));\n'
                '}\n'
            )
            cases = {
                "pt-BR": ("Projeto vazio", "Os projetos que você abre ou salva são listados aqui.", "Salvo yesterday"),
                "pt-PT": ("Projeto vazio", "Os projetos que abrir ou guardar aparecem aqui.", "Guardado yesterday"),
                "es": ("Proyecto vacío", "Aquí se muestran los proyectos que abras o guardes.", "Guardado yesterday"),
            }
            for language, expected in cases.items():
                with self.subTest(language=language):
                    env = os.environ.copy()
                    env.update(DINX_FIRST_RUN_LANGUAGE=language, LC_ALL="C", LC_MESSAGES="C", LANG="C")
                    result = subprocess.run(
                        ["cargo", "run", "--offline", "--quiet", "--manifest-path", str(root / "Cargo.toml")],
                        env=env, capture_output=True, text=True, check=True,
                    )
                    self.assertEqual(result.stdout.strip().split("|"), [*expected, "Uncatalogued text"])


if __name__ == "__main__":
    unittest.main()
