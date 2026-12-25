extends SceneTree
class Actor:
	extends Node2D
	var pose: Dictionary
	func _draw() -> void:
		preload("res://tools/art/experiments/eight_renderer.gd").draw_actor(self,pose)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(2048,256)
	viewport.disable_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(viewport)
	for index: int in range(8):
		var actor := Actor.new()
		actor.position = Vector2(index*256+128,224)
		actor.scale = Vector2.ONE*(16.0/3.0)
		actor.pose={"kind":"spectre","state":"run","cycle":index/8.0,"aim":Vector2.RIGHT,"facing":1.0,"sprint":true,"movement_speed":220.0,"velocity":Vector2(220,0),"grounded":true,"animation_time":index*0.07,"stride_length":78.0,"fire_pose":0.0}
		viewport.add_child(actor)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var path: String = "res://reports/run-eight-authored"
	DirAccess.make_dir_recursive_absolute(path)
	var strip: Image = viewport.get_texture().get_image()
	assert(strip.save_png(path+"/strip.png")==OK)
	for index: int in range(8):
		assert(strip.get_region(Rect2i(index*256,0,256,256)).save_png(path+"/frame_%02d.png"%index)==OK)
	print("RUN_EIGHT_RENDER_OK")
	quit()
