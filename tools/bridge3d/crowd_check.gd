# Run with the compatibility renderer. The dummy driver cannot read pixels.
extends SceneTree
const Game=preload("res://src/main.gd")

func _init(): call_deferred("run")

func run():
 var game=Game.new()
 root.add_child(game)
 game.set_process(false)
 game.set_physics_process(false)
 var scene=game.battlefield
 var b=game.b
 b.threats.resize(2048)
 b.threats.fill(390.0)
 b.recruits=256
 game.formation.follow(270,256)
 for wave in [0,1,2,0]:
  b.stage=wave
  scene.sync_swarm(b)
  scene.sync_allies(b,game.formation,0.0)
  assert(scene.swarm.visible_instance_count==2048 and scene.allies.visible_instance_count==scene.ALLIES_SHOWN)
  assert(is_equal_approx(scene.buffers[0][5],scene.ENEMY_FORMS[wave][1]))
  assert(is_equal_approx(scene.buffers[1][5],scene.ALLY_FORMS[wave][1]))
  assert(scene.ally_muzzle_world(0).is_finite())
 # Distinct color per row makes an incorrect UV or a reshuffle visible.
 var view:=SubViewport.new()
 view.size=Vector2i(300,100)
 view.own_world_3d=true
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var camera:=Camera3D.new()
 camera.set_orthogonal(1,.1,10)
 camera.position=Vector3(0,.4,3)
 view.add_child(camera)
 var node:=MultiMeshInstance3D.new()
 view.add_child(node)
 var batch:=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.instance_count=3
 node.multimesh=batch
 for i in 3: batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(i-1,0,0)))
 for rows in [1,2,3]:
  var atlas:=Image.create(192,32*rows,false,Image.FORMAT_RGBA8)
  for i in rows: atlas.fill_rect(Rect2i(0,i*32,192,32),[Color.RED,Color.GREEN,Color.BLUE][i])
  batch.mesh=scene.soldier(false,ImageTexture.create_from_image(atlas),rows)
  for newest in [8,9]:
   batch.mesh.surface_get_material(0).set_shader_parameter("newest",newest)
   await RenderingServer.frame_post_draw
   var pixels:=view.get_texture().get_image()
   for i in 3:
    var color:=pixels.get_pixel(50+i*100,50)
    assert(color[(newest-i)%rows]>.8)
 print("Verified wave changes, full counts, and stable body rows on 1/2/3-row atlases.")
 quit()
