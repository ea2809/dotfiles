import os, pathlib, subprocess, unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
BIN = pathlib.Path(os.environ.get('LINKEDIN_BIN', ROOT / 'alfred/markdown-linkedin/linkedin-format'))

def run(*args, text=''):
    return subprocess.run([str(BIN), *args], input=text, text=True, capture_output=True, check=True).stdout

@unittest.skipUnless(__import__('platform').system() == 'Darwin', 'macOS only')
class Tests(unittest.TestCase):
    def test_post(self):
        md = '# Hola\n\n- **Café 123** y *hola*\n- ~~no~~ [Web](https://example.com)\n7. `a*b`\n> Cita\n\n```js\n**literal**\n```\n'
        expected = '𝗛𝗼𝗹𝗮\n\n● 𝗖𝗮𝗳𝗲́ 𝟭𝟮𝟯 y 𝘩𝘰𝘭𝘢\n● n̶o̶ Web (https://example.com)\n7. a*b\n❝ Cita\n\n**literal**\n'
        self.assertEqual(run('--stdin', text=md), expected)

    def test_plain_and_nested(self):
        self.assertEqual(run('--stdin', text='Texto 😀\r\n  - ***Hola***\r\n'), 'Texto 😀\n  ● 𝙃𝙤𝙡𝙖\n')

    def test_keeps_single_line_break_and_link(self):
        self.assertEqual(run('--stdin', text='**Uno\ndos**\n[https://example.com](https://example.com)'), '𝗨𝗻𝗼\n𝗱𝗼𝘀\nhttps://example.com')

    def test_pipe_table(self):
        self.assertEqual(run('--stdin', text='| Nombre | Valor |\n| --- | ---: |\n| **Uno** | 10 |'), '𝗡𝗼𝗺𝗯𝗿𝗲 · 𝗩𝗮𝗹𝗼𝗿\n𝗨𝗻𝗼 · 10')

    def test_native_clipboard(self):
        self.assertEqual(run('--test-pasteboard'), 'OK\n')

if __name__ == '__main__':
    unittest.main()
