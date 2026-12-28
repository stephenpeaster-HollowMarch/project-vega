extends SceneTree

# Isolated development experiment. One localhost connection and one game process.
const Game=preload("res://src/main.gd")
var listener:=TCPServer.new()
var client:=WebSocketPeer.new()
var connected:=false
var sent:=0
var last_ack:=0
var game
var start:=Time.get_ticks_msec()
var active:=false

func _init():
 client.outbound_buffer_size=4194304
 if listener.listen(19761,"127.0.0.1")!=OK:
  quit(1)
  return
 process_frame.connect(pump)
 RenderingServer.frame_post_draw.connect(output)

func pump():
 if Time.get_ticks_msec()-start>90000:
  quit()
  return
 if not connected:
  if listener.is_connection_available():
   var conn=listener.take_connection()
   conn.set_no_delay(true)
   if client.accept_stream(conn)==OK:
    connected=true
    listener.stop()
  return
 client.poll()
 if client.get_ready_state()==WebSocketPeer.STATE_CLOSED:
  quit()
  return
 if client.get_ready_state()!=WebSocketPeer.STATE_OPEN:return
 if not active:
  game=Game.new()
  root.add_child(game)
  game.menu.deploy.emit()
  if "--crowded" in OS.get_cmdline_user_args():
   game.b.recruits=256
   for i in 2048: game.b.threats.append(695.0-i*0.28)
  active=true
 while client.get_available_packet_count():
  var msg:=client.get_packet().get_string_from_utf8()
  if msg.begins_with("ack:"):
   last_ack=clampi(msg.substr(4).to_int(),last_ack,sent)
  elif msg in ["0","1","2"]:
   game.steer(Vector2(90+180*msg.to_int(),400),true)
  elif msg=="skill":
   game.steer(Vector2(270,913),true)

func output():
 if not active or client.get_ready_state()!=WebSocketPeer.STATE_OPEN or sent-last_ack>=2:return
 var img:=root.get_texture().get_image()
 var packet:PackedByteArray
 if "--raw" in OS.get_cmdline_user_args():
  img.convert(Image.FORMAT_RGB8)
  packet=img.get_data()
 else:
  packet=img.save_jpg_to_buffer(.92)
 if client.send(packet)==OK: sent+=1
