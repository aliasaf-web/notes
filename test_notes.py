import os
import runpy
import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

app = runpy.run_path(str(Path(__file__).with_name("notes")), run_name="notes_app")
Window = app["NotesWindow"]


class NotesTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.path = self.root / "Test.md"
        self.path.write_bytes(b"# Test\n\nold\n")
        w = self.w = Mock()
        w.notes_dir = str(self.root)
        w._note_rows = {}
        w.editor_text.return_value = "local"
        w.title_entry.get_text.return_value = "Test"
        w.is_dirty = lambda: Window.is_dirty(w)
        w.save_current = lambda **kw: Window.save_current(w, **kw)
        Window.load_note(w, str(self.path))

    def test_external_delete(self):
        self.path.unlink()
        Window._deferred_refresh(self.w)
        self.w.clear_editor.assert_not_called()
        self.assertTrue(self.w.save_current())
        self.assertFalse(self.path.exists())
        self.assertEqual(Path(self.w.current_path).read_text(), "# Test\n\nlocal\n")

    def test_external_change(self):
        self.path.write_text("external")
        self.assertTrue(self.w.save_current())
        self.assertEqual(self.path.read_text(), "external")
        self.assertIn("local", Path(self.w.current_path).read_text())
        self.w.show_error.assert_called_once()

    def test_clean_reload(self):
        self.w.editor_text.return_value = "old"
        self.path.write_text("external")
        Window._deferred_refresh(self.w)
        self.w.load_note.assert_called_once_with(str(self.path), select=False)

    def test_save_failure_blocks_close(self):
        with patch("os.replace", side_effect=OSError("disk full")):
            self.assertTrue(Window.on_close(self.w))
        self.assertTrue(self.w.is_dirty())
        self.assertEqual(self.path.read_text(), "# Test\n\nold\n")
        self.assertEqual(list(self.root.iterdir()), [self.path])

    def test_collision(self):
        target = app["unique_path"](str(self.root), "New")
        Path(target).write_text("other")
        with self.assertRaises(FileExistsError):
            app["atomic_write"](target, "mine")
        self.assertEqual(Path(target).read_text(), "other")

    def test_private_storage(self):
        with patch.dict(os.environ, XDG_DOCUMENTS_DIR=str(self.root)):
            folder = Path(app["notes_directory"]())
        self.assertEqual(folder.stat().st_mode & 0o777, 0o700)
        self.assertFalse(Window.on_close(self.w))
        self.assertEqual(self.path.stat().st_mode & 0o777, 0o600)

    def test_invalid_import(self):
        self.path.write_bytes(b"\xff")
        self.assertIsNone(Window.import_file(self.w, str(self.path)))
        self.w.show_error.assert_called_once()
        self.assertEqual(list(self.root.iterdir()), [self.path])

    def test_rename(self):
        self.w.title_entry.get_text.return_value = "New"
        self.assertTrue(self.w.save_current())
        self.assertFalse(self.path.exists())
        self.assertEqual((self.root / "New.md").read_text(), "# New\n\nlocal\n")

    def test_failed_trash(self):
        self.w._save_timer = None
        with patch.dict(Window.delete_note.__globals__, trash_path=lambda path: False):
            Window.delete_note(self.w)
        self.assertEqual(self.w.current_path, str(self.path))
        self.assertTrue(self.path.exists())
