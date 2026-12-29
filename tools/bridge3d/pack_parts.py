"""Skip two unused texture imports in the disposable Dreadnought copy."""
from hashlib import sha256
import json
from pathlib import Path
import struct
import sys


def pack(stage):
    asset = stage / "dreadnought_parts.glb"
    if asset.samefile(Path(__file__).with_name(asset.name)):
        raise ValueError("Expected a separate build copy")
    raw = asset.read_bytes()
    # Only this reviewed GLB uses image/texture slot zero for the color map
    # and has no other consumers of the two discarded bindings.
    if sha256(raw).hexdigest() != "5e2ac630cb5e140a83258ee0fb926107c179a8935146f8b9e9635f422d945b04":
        return
    bridge = (stage / "bridge.gd").read_text()
    setup = bridge.partition("func dreadnought()")[2].partition("var groups:")[0]
    if not all(line in setup.splitlines() for line in (
        " skin.normal_enabled=false", " skin.metallic_texture=null", " skin.roughness_texture=null"
    )):
        return
    size, = struct.unpack_from("<I", raw, 12)
    doc = json.loads(raw[20:20+size])
    material = doc["materials"][0]
    del material["normalTexture"]
    del material["pbrMetallicRoughness"]["metallicRoughnessTexture"]
    doc["textures"] = doc["textures"][:1]
    doc["images"] = doc["images"][:1]
    # Keep the entire BIN chunk and all offsets unchanged. Only declared
    # images are imported and shipped by Godot.
    chunk = json.dumps(doc, separators=(",", ":")).encode()
    chunk += b" " * (-len(chunk) % 4)
    binary = raw[20+size:]
    header = struct.pack("<4sIII4s", b"glTF", 2, 20+len(chunk)+len(binary), len(chunk), b"JSON")
    asset.write_bytes(header+chunk+binary)


if __name__ == "__main__":
    pack(Path(sys.argv[1]))
