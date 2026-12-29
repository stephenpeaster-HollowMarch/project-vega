"""Drop only the texture slots disabled by bridge.gd's dreadnought()."""
import json
import struct
import sys
from pathlib import Path


def stage(source, target):
    raw = source.read_bytes()
    magic, version, total, size, tag = struct.unpack_from("<4sIII4s", raw)
    if (magic, version, total, tag) != (b"glTF", 2, len(raw), b"JSON"):
        raise ValueError("Expected GLB 2.0")
    scene = json.loads(raw[20:20+size])
    material, = scene["materials"]
    pbr = material["pbrMetallicRoughness"]
    # Fail closed if a future model introduces other texture users.
    if (scene.get("extensionsUsed") or
            set(material) != {"name", "normalTexture", "pbrMetallicRoughness"} or
            set(pbr) != {"baseColorTexture", "metallicRoughnessTexture"} or
            pbr["baseColorTexture"]["index"] != 0 or scene["textures"][0]["source"] != 0):
        raise ValueError("Review the new Dreadnought material before stripping maps")
    del material["normalTexture"], pbr["metallicRoughnessTexture"]
    scene["textures"] = scene["textures"][:1]
    scene["images"] = scene["images"][:1]
    # Preserve the full binary chunk and every mesh/UV offset. Godot imports
    # only the referenced image, so unused views never reach the Web pack.
    data = json.dumps(scene, separators=(",", ":")).encode()
    data += b" " * (-len(data) % 4)
    body = raw[20+size:]
    target.write_bytes(struct.pack("<4sIII4s", magic, version, 20+len(data)+len(body),
                                   len(data), tag) + data + body)


if __name__ == "__main__":
    stage(Path(__file__).with_name("dreadnought_parts.glb"), Path(sys.argv[1]) / "stage/dreadnought_parts.glb")
