"""Create a disposable instrumented project, leaving shipping scripts untouched."""
from pathlib import Path
import subprocess
import shutil

root = Path(__file__).resolve().parents[2]
stage = Path(subprocess.check_output(["bash","tools/bridge3d/prepare.sh"],cwd=root,text=True).strip())
print(stage,flush=True)
shutil.copy(Path(__file__).with_name("compare.gd"),stage)
(stage/"compare.tscn").write_text('[gd_scene format=3]\n[ext_resource path="res://compare.gd" type="Script" id="1"]\n[node name="CPU" type="Node"]\nscript = ExtResource("1")\n')
project=stage/"project.godot"
project.write_text("".join('run/main_scene="res://compare.tscn"\n' if line.startswith("run/main_scene=") else line for line in project.read_text().splitlines(True)))

def instrument(source, calls, target):
    lines=source.splitlines()
    for name, prefix in calls.items():
        i, = [n for n,line in enumerate(lines) if line.startswith(prefix)]
        indent=" "*(len(prefix)-len(prefix.lstrip()))
        lines[i]=f"{indent}var start_{name}:=Time.get_ticks_usec()\n{lines[i]}\n{indent}{target}times.{name}=Time.get_ticks_usec()-start_{name}"
    return "\n".join(lines)+"\n"

bridge=stage/"stage/bridge.gd"
old=subprocess.check_output(["git","show","1b32e4d:tools/bridge3d/bridge.gd"],cwd=root,text=True)
old=old[old.index("func sync_swarm("):old.index("func boss_target(")].replace("func sync_swarm(","func previous_swarm(")
s=bridge.read_text().replace(" sync_swarm(b)\n"," if original: previous_swarm(b)\n else: sync_swarm(b)\n")
s=s.replace(" if original: previous_swarm(b)"," var start_swarm:=Time.get_ticks_usec()\n if original: previous_swarm(b)").replace(" else: sync_swarm(b)"," else: sync_swarm(b)\n times.swarm=Time.get_ticks_usec()-start_swarm")
bridge.write_text(instrument(s,dict(allies=" sync_allies(b,formation,t)",brace=" brace_squad(t)",belt=" scroll_supplies(t,drain,b.belt)",wrecks=" wrecks.scan(",threats=" sync_threats(b)",joins=" joiners.sync(",marks=" mark_dangers(b)"),"")+"\nvar original:=false\nvar times:={}\n"+old)
main=stage/"src/main.gd"
main.write_text(instrument(main.read_text(),dict(hud=" sync_hud()",storm="  storm.show_at(",embers="  embers.tick(",well="  well.show_for(",buttons="  draw_buttons()",volley="  reactions.volley("),"battlefield."))
for action in [["--import"],["--export-release","Web"]]:
    with (stage/(action[0]+".log")).open("w") as log:
        subprocess.run(["godot","--headless","--path",str(stage),*action],stdout=log,stderr=subprocess.STDOUT,check=True)
