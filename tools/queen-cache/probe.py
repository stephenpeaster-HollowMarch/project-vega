"""Generate a second constructor and comparison scene in the isolated stage."""
from pathlib import Path
import sys

root = Path(sys.argv[1])
assert (root/'stage/queen_cache.res').is_file()
source = (root/'stage/queen.gd').read_text()
start = source.index(' var source:Node3D=')
end = source.index(' mesh.surface_set_material',start)
# The mesh is immutable. Override its material per body for independent poses.
cached = source[:start]+''' var mesh:ArrayMesh=preload("res://stage/queen_cache.res")
 paint.shader=preload("res://stage/queen.gdshader")
 paint.set_shader_parameter("skin",mesh.get_meta("skin"))
 paint.set_shader_parameter("unit",mesh.get_meta("unit"))
 body.material_override=paint
'''+source[source.index(' body.mesh=mesh',end):].replace(' source.free()\n','')
if '--campaign' in sys.argv:
    (root/'stage/queen.gd').write_text(cached)
    sys.exit(0)
(root/'stage/queen_cached.gd').write_text(cached)
skin, = (root/'stage').glob('queen_Color_*.jpg')
(root/'check.gd').write_text(Path(__file__).with_name('check.gd').read_text().replace('QUEEN_TEXTURE',skin.name))
(root/'check.tscn').write_text('''[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://check.gd" id="1"]

[node name="Check" type="Node3D"]
script = ExtResource("1")
''')
project=root/'project.godot'
lines=project.read_text().splitlines()
assert sum(line.startswith('run/main_scene=') for line in lines)==1
project.write_text('\n'.join('run/main_scene="res://check.tscn"' if line.startswith('run/main_scene=') else line for line in lines)+'\n')
