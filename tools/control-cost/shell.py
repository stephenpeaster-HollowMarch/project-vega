"""Use the game's screen and video interfaces with a single local PCK."""
import base64
from pathlib import Path
import sys

root = Path('tools/bridge3d')
html = Path(sys.argv[1])
page = html.read_text()
notes = (root / 'notes.html').read_text()
assert page.count('</body>') == notes.count('PIXELFONT') == 1 and 'window.belleScreen' not in page
notes = notes.replace('PIXELFONT', base64.b64encode((root / 'pixel.woff').read_bytes()).decode())
html.write_text(page.replace('</body>', notes + '\n</body>'))
