"""Add a late mount and a direct-start path to the disposable fixture."""
from pathlib import Path
import sys

path = Path(sys.argv[1])
src = path.read_text().replace('for wave in 2:', 'for wave in (0 if mode==2 else 2):')
src = src.replace(' await sample("transition")', ''' var request := HTTPRequest.new()
 add_child(request)
 var url:String = JavaScriptBridge.eval("new URL('index.train.dat', location.href).href")
 if request.request(url)!=OK:
  print("BBFAIL request")
  return
 var result = await request.request_completed
 if result[0]!=HTTPRequest.RESULT_SUCCESS or result[1]!=200:
  print("BBFAIL download")
  return
 var file := FileAccess.open("/tmp/train.pck",FileAccess.WRITE)
 file.store_buffer(result[3])
 file.close()
 if not ProjectSettings.load_resource_pack("/tmp/train.pck",false):
  print("BBFAIL mount")
  return
 var horn = load("res://assets/audio/h_train.ogg")
 var warning = load("res://assets/audio/warning.ogg")
 if not horn or not warning or horn.get_length()<=0 or warning.get_length()<=0:
  print("BBFAIL audio")
  return
 await sample("transition")''')
path.write_text(src)
