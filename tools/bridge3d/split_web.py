"""Create an opt-in split build alongside an unmodified Godot Web export."""
import hashlib
import shutil
import sys
from pathlib import Path
from wave_packs import split


def build(web, out):
    source = web / "index.pck"
    html = (web / "index.html").read_text()
    size = f'"index.pck":{source.stat().st_size}'
    if size not in html or "</head>" not in html:
        raise ValueError("Unrecognized Web shell")
    split(source, out)
    for path in web.glob("index.*"):
        if path.name not in ("index.html", "index.pck") and path.is_file():
            shutil.copyfile(path, out / path.name)
    core = out / "core.pck"
    html = html.replace(size, f'"index.pck":{core.stat().st_size}')
    core.rename(out / "index.pck")
    for wave in (2, 3):
        pack = out / f"wave{wave}.pck"
        digest = hashlib.sha256(pack.read_bytes()).hexdigest()
        pack.rename(out / f"wave{wave}-{digest}.pck")
        html = html.replace("</head>", f'<script>window.belleWave{wave}="{digest}"</script>\n</head>')
    (out / "index.html").write_text(html)


if __name__ == "__main__":
    build(Path(sys.argv[1]), Path(sys.argv[2]))
