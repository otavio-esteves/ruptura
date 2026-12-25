extends SceneTree
## Prancha de8poses por ciclo, desenhadas pelo renderer real. Sem saves.
const Gait = preload("res://game/visuals/reference_run.gd")
class Pose:
	extends Node2D
	var pose: Dictionary
	func _draw() -> void:
		preload("res://game/visuals/pixel_actor.gd").draw_actor(self,pose)
class Sheet:
	extends Node2D
	func _draw() -> void:
		draw_rect(Rect2(0,0,1280,1120),Color("151b22"))
		var font: Font = ThemeDB.fallback_font
		for mode: int in range(2):
			draw_string(font,Vector2(18,32+mode*560),"DESLOCAMENTO / 8 AMOSTRAS DOS30 QUADROS" if mode==0 else "SPRINT / 8 AMOSTRAS DOS30 QUADROS",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("dfc9a3"))
			for frame: int in range(8):
				var x: float = (frame%4)*320+160
				var y: float = mode*560+(frame/4)*260+274
				draw_line(Vector2(x-140,y),Vector2(x+140,y),Color("495455"),1)
				draw_string(font,Vector2(x-140,y-220),"%02d / %.3f" % [frame,frame/8.0],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("999f9b"))
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("A prancha requer renderização gráfica.")
		quit(1)
		return
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280,1120)
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(viewport)
	var sheet := Sheet.new()
	viewport.add_child(sheet)
	for mode: int in range(2):
		for frame: int in range(8):
			var actor := Pose.new()
			actor.position = Vector2((frame%4)*320+160,mode*560+(frame/4)*260+274)
			actor.scale = Vector2.ONE*(16.0/3.0)
			var stride: float = Gait.STRIDE
			actor.pose = {"kind":"spectre","state":"run","cycle":frame/8.0,"aim":Vector2.RIGHT,"facing":1.0,
				"movement_speed":150.0 if mode==0 else 220.0,"velocity":Vector2(150 if mode==0 else 220,0),
				"sprint":mode==1,"grounded":true,"animation_time":frame/8.0*stride/(150.0 if mode==0 else 220.0),
				"stride_length":stride,"fire_pose":0.0}
			sheet.add_child(actor)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://reports/locomotion-048")
	assert(viewport.get_texture().get_image().save_png("res://reports/locomotion-048/8-pose-sheet.png")==OK)
	print("LOCOMOTION_SHEET=",ProjectSettings.globalize_path("res://reports/locomotion-048/8-pose-sheet.png"))
	quit()
