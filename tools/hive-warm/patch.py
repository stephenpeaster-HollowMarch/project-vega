from pathlib import Path
import sys

root=Path(sys.argv[1])
assert root.name.startswith('bridge.') and (root/'warm-probe').exists()
p=root/'src/main.gd'
code=p.read_text()
start=code.index('   if not JavaScriptBridge.eval("window.wavePacks.stage')
end=code.index('   gate_sheet=',start)
code=code[:start]+'   if stage!=1 or not hive_mounted:\n'+''.join(' '+s for s in code[start:end].splitlines(True))+code[end:]
code=code.replace('func trace_frame():','var warm_enabled:=false\nfunc trace_frame():')
code=code.replace(' trace_last=now',' trace_last=now\n if warm_enabled: warm_hive()')
code=code.replace('func _ready():','func _ready():\n warm_enabled=JavaScriptBridge.eval("window.earlyHive===true")')
code=code.replace('   battlefield.prepare_wave(stage)', '''   battlefield.prepare_wave(stage)
   if stage==1 and warm_enabled:
    if hive_assets.size()!=2 or battlefield.hive.get_script()!=hive_assets[1] or battlefield.hive.node.material_override.get_shader_parameter("sheet")!=hive_assets[0]:
     push_error("Hive reuse failed")
    else: print("BBREUSE true")
    hive_assets.clear()''')
assert code.count('warm_hive()')==1 and code.count('warm_enabled=JavaScriptBridge')==1
p.write_text(code+'\n'+Path(__file__).with_name('warm.gd.inc').read_text())
