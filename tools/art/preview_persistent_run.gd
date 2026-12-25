extends SceneTree
class Actor:
	extends Node2D
	var pose: Dictionary
	func _draw() -> void:
		preload("res://game/visuals/pixel_actor.gd").draw_actor(self,pose)
class Background:
	extends Node2D
	func _draw() -> void:
		draw_rect(Rect2(0,0,2048,1152),Color("17212b"))
		var titles: Array[String] = ["CORRIDA / 16POSES / RIG / 8AMOSTRAS","TIRO HORIZONTAL / CANO AUDITADO","TIRO DIAGONAL / BRACO PELO OMBRO","RECARGA / PROGRESSO REAL 0..1"]
		for row: int in range(4):
			draw_string(ThemeDB.fallback_font,Vector2(16,row*288+24),titles[row],HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("e4cba2"))
			draw_line(Vector2(0,row*288+256),Vector2(2048,row*288+256),Color("526270"),1)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var viewport := SubViewport.new()
	viewport.size=Vector2i(2048,1152)
	viewport.disable_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(viewport)
	viewport.add_child(Background.new())
	for row: int in range(4):
		for index: int in range(8):
			var actor := Actor.new()
			actor.position=Vector2(index*256+128,row*288+256)
			actor.scale=Vector2.ONE*(16.0/3.0)
			actor.pose={"kind":"spectre","state":"run","cycle":index/8.0,"aim":Vector2(1,-1).normalized() if row==2 else Vector2.RIGHT,"facing":1.0,"movement_speed":150.0,"velocity":Vector2(150,0),"fire_pose":0.0 if row==0 else 1.0,"action":"reload" if row==3 else "neutral","action_progress":index/7.0,"animation_time":index/8.0}
			viewport.add_child(actor)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://reports/persistent-run")
	assert(viewport.get_texture().get_image().save_png("res://reports/persistent-run/aim-contact-sheet.png")==OK)
	print("REFERENCE_RUN_AIM_SHEET_OK")
	quit()
