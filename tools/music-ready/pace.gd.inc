var slices
var decoder:AudioStreamPlayback
var remaining:=0
var prepared_hero:=-1

func prepare_battle():
 var stream=players.battle.stream
 if stream and not AudioServer.is_stream_registered_as_sample(stream):
  AudioServer.register_stream_as_sample(stream)
 slices=JavaScriptBridge.get_interface("bbSlices")

func prepare_ability(hero:int):
 if prepared_hero==hero: return
 prepared_hero=hero
 var name:="overdrive" if hero==Battle.Hero.VEGA else "well"
 var stream=players[name].stream
 if not AudioServer.is_stream_registered_as_sample(stream):
  AudioServer.register_stream_as_sample(stream)
 var other=players["well" if name=="overdrive" else "overdrive"]
 if not other.playing: slices.release(str(other.stream.get_instance_id()))

func boss_slice():
 var stream:AudioStream=players.boss.stream
 if AudioServer.is_stream_registered_as_sample(stream):
  if decoder:
   slices.cancel()
   decoder=null
  return
 var start:=Time.get_ticks_usec()
 if not decoder:
  decoder=stream.instantiate_playback()
  decoder.start()
  remaining=int(AudioServer.get_mix_rate()*stream.get_length())
  slices.begin(remaining)
 var count:=mini(32768,remaining)
 var chunk:=decoder.mix_audio(1.0,count)
 if chunk.size()!=count:
  slices.cancel()
  decoder=null
  slices=null
  return
 var file:=FileAccess.open("/tmp/bb-slice",FileAccess.WRITE)
 file.store_buffer(chunk.to_byte_array())
 file.close()
 slices.append()
 remaining-=count
 if remaining==0:
  slices.finish(str(stream.get_instance_id()),int(stream.loop_offset))
  decoder=null
 print("BBSLICE ",remaining," ",Time.get_ticks_usec()-start)
