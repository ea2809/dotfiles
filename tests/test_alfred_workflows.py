"""Test Alfred installation and compare real WebKit output with the site."""
import os
from pathlib import Path
import platform
import plistlib
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
WORKFLOW = ROOT / 'alfred/clipboard-markdown'
BUNDLE_ID = 'local.enrique.clipboard-markdown'


@unittest.skipUnless(platform.system() == 'Darwin', 'macOS only')
class AlfredWorkflowsTests(unittest.TestCase):
    def test_alfred_launch_commands_with_linked_workflows(self):
        with tempfile.TemporaryDirectory() as tmp:
            prefs = Path(tmp) / 'Alfred.alfredpreferences'
            folder = prefs / 'workflows'
            folder.mkdir(parents=True)
            for name, executable in [('clipboard-markdown', 'ClipboardMarkdown'),
                                     ('markdown-linkedin', 'linkedin-format')]:
                source = ROOT / 'alfred' / name
                uid = 'user.workflow.test-' + name
                (folder / uid).symlink_to(source, target_is_directory=True)
                data = plistlib.loads((source / 'info.plist').read_bytes())
                script = next(obj['config']['script'] for obj in data['objects']
                              if obj.get('type') == 'alfred.workflow.action.script')
                shim = Path(tmp) / (name + '-launch')
                shim.write_text('#!/bin/bash\n' + script + ' "$@"\n')
                shim.chmod(0o755)
                env = dict(os.environ, alfred_preferences=str(prefs), alfred_workflow_uid=uid)
                if name == 'clipboard-markdown':
                    result = subprocess.run([str(shim), '--html-stdin'], input=b'<h1>Hello</h1>',
                                            capture_output=True, env=env, check=True, timeout=45)
                    self.assertEqual(result.stdout, b'Hello\n=====')
                else:
                    result = subprocess.run([str(shim), '--stdin'], input=b'**Hello**',
                                            capture_output=True, env=env, check=True, timeout=45)
                    self.assertEqual(result.stdout.decode(), '𝗛𝗲𝗹𝗹𝗼')

    def test_installer_links_both_workflows_with_alfred_6(self):
        with tempfile.TemporaryDirectory() as tmp:
            area = Path(tmp)
            app = area / 'Alfred 6.app'
            app.mkdir()
            prefs = area / 'prefs'
            env = dict(os.environ, ALFRED_APP_PATH=str(app),
                       ALFRED_PREFERENCES_DIR=str(prefs), DOTFILES_DIR=str(ROOT))
            cmd = ['bash', str(ROOT / 'scripts/mac/install-alfred-workflows.sh')]
            for _ in range(2):
                subprocess.run(cmd, env=env, check=True, capture_output=True)
            folder = prefs / 'workflows'
            for bundle, source in [('com.dotfiles.restart-bluetooth', 'restart-bluetooth'),
                                   (BUNDLE_ID, 'clipboard-markdown'),
                                   ('local.enrique.markdown.linkedin', 'markdown-linkedin')]:
                link = folder / f'user.workflow.{bundle}'
                self.assertTrue(link.is_symlink())
                self.assertEqual(link.resolve(), ROOT / 'alfred' / source)
            # An Alfred import uses a generated directory name; do not add a duplicate.
            (folder / f'user.workflow.{BUNDLE_ID}').unlink()
            imported = folder / 'user.workflow.random'
            imported.mkdir()
            (imported / 'info.plist').write_bytes(plistlib.dumps({'bundleid': BUNDLE_ID}))
            subprocess.run(cmd, env=env, check=True, capture_output=True)
            self.assertEqual(len(list(folder.iterdir())), 3)
            self.assertTrue(imported.is_dir())

    def test_updates_only_the_named_test_clipboard(self):
        subprocess.run(['/usr/bin/swift', str(ROOT / 'tests/alfred_clipboard_fixture.swift'),
                        str(WORKFLOW / 'ClipboardMarkdown')],
                       check=True, capture_output=True, timeout=45)

    def test_matches_live_site_fixtures(self):
        # Expected bytes captured from the live site after injecting the identical HTML
        # into its #pastebin and invoking its paste handler. No real clipboard used.
        samples = [
            ('<h1>Título</h1><h2>Sección</h2><p>“Curvas”… <em>énfasis</em><br>salto</p><ul><li>uno</li></ul>',
             'Título\n======\n\nSección\n-------\n\n"Curvas"... *énfasis*\\\nsalto\n\n-   uno'),
            ('<table><thead><tr><th>A</th><th>B</th></tr></thead><tbody><tr><td>1</td><td>2</td></tr></tbody></table><pre><code class="language-js">a &lt; b\n</code></pre><p>x<sup>2</sup> y<sub>0</sub></p>',
             '| A | B |\n| --- | --- |\n| 1 | 2 |\n\n```\na < b\n\n```\n\nx^2^ y~0~'),
            ('<p><a title="Nota" href="https://example.test">enlace</a> <s>tachado</s> <code>a &amp; b</code></p><ol start="4"><li>uno</li><li>dos</li></ol>',
             '[enlace](https://example.test "Nota") ~~tachado~~ `a & b`\n\n1.  uno\n2.  dos'),
        ]
        for html, expected in samples:
            with self.subTest(html=html):
                result = subprocess.run([str(WORKFLOW / 'ClipboardMarkdown'), '--html-stdin'],
                                        input=html.encode(), capture_output=True, timeout=45)
                self.assertEqual(result.returncode, 0, result.stderr.decode())
                self.assertEqual(result.stdout, expected.encode())
