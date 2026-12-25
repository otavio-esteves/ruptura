extends SceneTree
## Recover all30 complete sprites from the atlas; nominal188px slicing clips legs.
const INPUT: String = "res://references/run-30fps/ruptura_corrida_30_frames_transparente.png"
const OUTPUT: String = "res://assets/art/reference/hero-run-reference"
const COLUMNS: int = 6
const ROWS: int = 5
const CELL := Vector2i(256,256)
const FACE_X: float = 152.0
const ALPHA_THRESHOLD: float = 100.0/255.0
var labels := PackedInt32Array()
func _components(image: Image) -> Array[Dictionary]:
	var width: int = image.get_width()
	var height: int = image.get_height()
	labels.resize(width*height)
	labels.fill(0)
	var found: Array[Dictionary] = []
	var serial: int = 0
	for start: int in range(width*height):
		if labels[start]!=0 or image.get_pixel(start%width,start/width).a<ALPHA_THRESHOLD: continue
		serial+=1
		labels[start]=serial
		var pending: Array[int] = [start]
		var points := PackedInt32Array()
		var low := Vector2i(start%width,start/width)
		var high: Vector2i = low
		while not pending.is_empty():
			var at: int = pending.pop_back()
			points.append(at)
			var position := Vector2i(at%width,at/width)
			low=low.min(position); high=high.max(position)
			for delta: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var next: Vector2i = position+delta
				if next.x<0 or next.y<0 or next.x>=width or next.y>=height: continue
				var index: int = next.y*width+next.x
				if labels[index]!=0 or image.get_pixelv(next).a<ALPHA_THRESHOLD: continue
				labels[index]=serial
				pending.append(index)
		if points.size()>300: found.append({"id":serial,"points":points,"bounds":Rect2i(low,high-low+Vector2i.ONE)})
	found.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var ar: int = a.bounds.position.y/212
		var br: int = b.bounds.position.y/212
		return a.bounds.position.x<b.bounds.position.x if ar==br else ar<br)
	return found
func _initialize() -> void:
	var source := Image.new()
	assert(source.load_png_from_buffer(FileAccess.get_file_as_bytes(INPUT))==OK)
	assert(source.get_size()==Vector2i(1880,636))
	var components: Array[Dictionary] = _components(source)
	assert(components.size()==30,"Source atlas must contain30 complete body components")
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/run30_recipe.json"))
	var full := Image.create(1536,1280,false,Image.FORMAT_RGBA8)
	var body := Image.create(1536,1280,false,Image.FORMAT_RGBA8)
	var arms := Image.create(1536,1280,false,Image.FORMAT_RGBA8)
	full.fill(Color.TRANSPARENT); body.fill(Color.TRANSPARENT); arms.fill(Color.TRANSPARENT)
	var frames: Array[Dictionary] = []
	for index: int in range(30):
		var component: Dictionary = components[index]
		var markers: Dictionary = recipe.components[index]
		var expected: Array = markers.bounds
		assert(component.bounds==Rect2i(expected[0],expected[1],expected[2]-expected[0],expected[3]-expected[1]),"Source/marker recipe mismatch")
		var offset := Vector2i(roundi(FACE_X-float(markers.face[0])),224-(int(markers.row)+1)*212)
		var image := Image.create(256,256,false,Image.FORMAT_RGBA8)
		image.fill(Color.TRANSPARENT)
		# Keep original RGBA pixels plus their one-pixel antialiased halo.
		# Exclude other characters even where their bounding boxes overlap.
		for encoded: int in component.points:
			var position := Vector2i(encoded%source.get_width(),encoded/source.get_width())
			for oy: int in range(-1,2):
				for ox: int in range(-1,2):
					var sample: Vector2i = position+Vector2i(ox,oy)
					if sample.x<0 or sample.y<0 or sample.x>=source.get_width() or sample.y>=source.get_height(): continue
					var label: int = labels[sample.y*source.get_width()+sample.x]
					if label!=0 and label!=int(component.id): continue
					var target: Vector2i = sample+offset
					assert(Rect2i(Vector2i.ZERO,CELL).has_point(target),"Recovered sprite exceeds its padded cell")
					image.set_pixelv(target,source.get_pixelv(sample))
		var pivot := Vector2(markers.pivot[0],markers.pivot[1])+Vector2(offset)
		var wrist := Vector2(markers.wrist[0],markers.wrist[1])+Vector2(offset)
		var tip := Vector2(markers.muzzle[0],markers.muzzle[1])+Vector2(offset)
		var angle: float = markers.angle
		var elbow: Vector2 = pivot+Vector2(-2,25)
		var direction := Vector2.from_angle(angle)
		var side := Vector2(-direction.y,direction.x)
		var gun_back: float = clampf((tip-wrist).dot(direction)-6.0,44.0,66.0)
		var fore := (wrist-elbow).normalized()
		var fore_side := Vector2(-fore.y,fore.x)*11.0
		var masks: Array[PackedVector2Array] = [
			PackedVector2Array([pivot+Vector2(-16,-16),pivot+Vector2(14,-14),elbow+Vector2(16,4),elbow+Vector2(-17,10),pivot+Vector2(-27,15)]),
			PackedVector2Array([elbow-fore*5.0+fore_side,wrist+fore*10.0+fore_side,wrist+fore*10.0-fore_side,elbow-fore*5.0-fore_side]),
			PackedVector2Array([tip-direction*gun_back-side*12.0,tip+direction*4.0-side*12.0,tip+direction*4.0+side*22.0,tip-direction*gun_back+side*22.0])]
		var core := image.duplicate() as Image
		var arm := Image.create(256,256,false,Image.FORMAT_RGBA8)
		arm.fill(Color.TRANSPARENT)
		var cloth := PackedVector2Array([pivot+Vector2(-8,10),pivot+Vector2(30,9),pivot+Vector2(29,57),pivot+Vector2(9,64),pivot+Vector2(-14,46)])
		for y: int in range(256):
			for x: int in range(256):
				var point := Vector2(x+0.5,y+0.5)
				var extracted: bool = false
				for mask: PackedVector2Array in masks:
					if Geometry2D.is_point_in_polygon(point,mask):
						extracted=true
						break
				if not extracted: continue
				arm.set_pixel(x,y,image.get_pixel(x,y))
				core.set_pixel(x,y,Color("29232c") if Geometry2D.is_point_in_polygon(point,cloth) else Color.TRANSPARENT)
		var at := Vector2i(index%COLUMNS,index/COLUMNS)*CELL
		full.blit_rect(image,Rect2i(Vector2i.ZERO,CELL),at)
		body.blit_rect(core,Rect2i(Vector2i.ZERO,CELL),at)
		arms.blit_rect(arm,Rect2i(Vector2i.ZERO,CELL),at)
		frames.append({"pivot":[pivot.x,pivot.y],"muzzle":[tip.x,tip.y],"angle":angle,"offset":[offset.x,offset.y],"source_bounds":expected})
	assert(full.save_png(OUTPUT+".png")==OK)
	assert(body.save_png(OUTPUT+"-body.png")==OK)
	assert(arms.save_png(OUTPUT+"-arms.png")==OK)
	var file := FileAccess.open(OUTPUT+".json",FileAccess.WRITE)
	assert(file!=null)
	file.store_string(JSON.stringify({"frames":frames,"columns":COLUMNS,"rows":ROWS,"fps_at_walk_speed":30.0,"source":"references/run-30fps","source_frame_ms":70,"playback_fps_authorized":30,"source_scale":1.0,"origin":[128,224],"component_count":components.size(),"authorship":"supplied RGBA components recovered from full atlas; hidden cloth adaptation for aim"},"\t"))
	file.close()
	print("REFERENCE_RUN_IMPORTED frames=30 fps=30 recovered_complete_components=30 atlas=1536x1280")
	quit()
