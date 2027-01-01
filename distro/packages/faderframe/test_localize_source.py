"""Focused source-shape checks for GTK localization rewrites."""
import importlib.util
from pathlib import Path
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


if __name__ == "__main__":
    unittest.main()
