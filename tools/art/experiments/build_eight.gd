extends SceneTree
## Bake coherent whole-body cycles: continuous authored cloth, source boots,
## pelvis/chest/head transforms. Adaptations, never literal source poses.
const Gait = preload("res://tools/art/experiments/eight_gait.gd")
const Rig = preload("res://tools/art/experiments/eight_rig.gd")
const PARTS_OUTPUT: String = "res://reports/run-eight-authored/hero-motion-parts.png"
const UPPER_MASK = [Vector2(13,54),Vector2(31,49),Vector2(44,56),Vector2(50,74),Vector2(46,91),Vector2(35,101),Vector2(22,93),Vector2(17,79)]
const FORE_MASK = [Vector2(34,86),Vector2(76,85),Vector2(84,89),Vector2(84,98),Vector2(72,101),Vector2(35,100),Vector2(29,94)]
const GUN_MASK = [Vector2(79,74),Vector2(128,72),Vector2(134,77),Vector2(143,77),Vector2(143,87),Vector2(126,88),Vector2(126,105),Vector2(113,109),Vector2(105,100),Vector2(86,103),Vector2(84,90)]
const FRONT_ARM_MASK = [Vector2(75,67),Vector2(92,70),Vector2(99,89),Vector2(123,89),Vector2(130,101),Vector2(115,114),Vector2(89,111),Vector2(80,97)]
const OUTPUT: String = "res://reports/run-eight-authored/hero-gait.png"
const UPPER_OUTPUT: String = "res://reports/run-eight-authored/hero-gait-upper.png"
const PROFILE_OUTPUT: String = "res://reports/run-eight-authored/hero-gait.json"
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://reports/run-eight-authored")
	var source := Image.new()
	assert(source.load_png_from_buffer(FileAccess.get_file_as_bytes("res://references/Retro Pixel Action Hero Sprite Sheet.png"))==OK)
	source = source.get_region(Rect2i(20,25,145,200))
	var front_profile: PackedVector2Array = _boot_profile(source,true)
	var rear_profile: PackedVector2Array = _boot_profile(source,false)
	Gait.configure_boot_profiles(front_profile,rear_profile)
	var profiles: Dictionary = {"frames":Gait.FRAMES,"front":[],"rear":[],"authorship":"whole-body cycles, fixed bones and continuous authored trouser silhouettes"}
	for point: Vector2 in front_profile: profiles.front.append([point.x,point.y])
	for point: Vector2 in rear_profile: profiles.rear.append([point.x,point.y])
	var profile_file := FileAccess.open(PROFILE_OUTPUT,FileAccess.WRITE)
	assert(profile_file != null)
	profile_file.store_string(JSON.stringify(profiles,"\t"))
	profile_file.close()
	_build_parts(source)
	var upper: Image = _build_upper(source)
	var atlas := Image.create(Gait.CELL.x*Gait.COLUMNS,Gait.CELL.y*Gait.ROWS_PER_MODE*2,false,Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	for mode: int in range(2):
		for index: int in range(Gait.FRAMES):
			var gait: Dictionary = Gait.describe(index,mode==1)
			var cell := Image.create(Gait.CELL.x,Gait.CELL.y,false,Image.FORMAT_RGBA8)
			cell.fill(Color.TRANSPARENT)
			_draw_leg(cell,source,gait.rear,false)
			_draw_leg(cell,source,gait.front,true)
			_draw_waist(cell,gait)
			cell.blend_rect(upper,Rect2i(Gait.atlas_region(index,mode==1)),Vector2i.ZERO)
			atlas.blit_rect(cell,Rect2i(Vector2i.ZERO,Gait.CELL),Vector2i(Gait.atlas_region(index,mode==1).position))
	assert(atlas.save_png(OUTPUT)==OK)
	print("HERO_GAIT_AUTHORED samples_per_mode=8 shared_contact_poses=true whole_body=true shoulder_arms=true output=",OUTPUT)
	quit()

func _boot_profile(source: Image, front: bool) -> PackedVector2Array:
	var corners := PackedVector2Array()
	var mask: PackedVector2Array = Gait.boot_mask(front)
	for y: int in range(170,194):
		for x: int in range(0,source.get_width()):
			if source.get_pixel(x,y).a < 0.10 or not Geometry2D.is_point_in_polygon(Vector2(x+0.5,y+0.5),mask): continue
			corners.append(Vector2(x,y)); corners.append(Vector2(x+1,y))
			corners.append(Vector2(x+1,y+1)); corners.append(Vector2(x,y+1))
	assert(not corners.is_empty())
	if not front:
		for index: int in range(corners.size()): corners[index].x=2.0*Gait.source_ankle(false).x-corners[index].x
	return Geometry2D.convex_hull(corners)

func _build_upper(source: Image) -> Image:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/reference/hero-poses.json"))
	var core: Image = _make_core(source)
	var upper := Image.create(Gait.CELL.x*Gait.COLUMNS,Gait.CELL.y*Gait.ROWS_PER_MODE*2,false,Image.FORMAT_RGBA8)
	upper.fill(Color.TRANSPARENT)
	for mode: int in range(2):
		var source_index: int = 0 # One anatomy/perspective for the entire moving body.
		var cell: Image = core
		var frame_data: Dictionary = data.frames[source_index]
		var origin := Vector2(frame_data.origin[0],frame_data.origin[1])
		var hair_bounds: Array = frame_data.hair
		var neck_y: float = 61.0
		for frame: int in range(Gait.FRAMES):
			var gait: Dictionary = Gait.describe(frame,mode==1)
			var output := Image.create(256,256,false,Image.FORMAT_RGBA8)
			output.fill(Color.TRANSPARENT)
			for head: bool in [false,true]:
				var inverse: Transform2D = Gait.body_transform(gait,origin,mode==1,head).affine_inverse()
				for y: int in range(256):
					for x: int in range(256):
						var sample: Vector2 = inverse*((Vector2(x+0.5,y+0.5)-Gait.ORIGIN)*Gait.PIXEL_SCALE)/Gait.PIXEL_SCALE+origin
						var at := Vector2i(sample.floor())
						if at.x<0 or at.y<0 or at.x>=256 or at.y>=256: continue
						var in_head: bool = sample.x >= float(hair_bounds[0])-3 and sample.x < float(hair_bounds[0])+float(hair_bounds[2])+3 and sample.y < neck_y+3
						if head and not in_head: continue
						if not head and in_head and sample.y < neck_y-3: continue
						var color: Color = cell.get_pixelv(at)
						if color.a > 0.04: output.set_pixel(x,y,color)
			upper.blit_rect(output,Rect2i(0,0,256,256),Vector2i(Gait.atlas_region(frame,mode==1).position))
	assert(upper.save_png(UPPER_OUTPUT)==OK)
	return upper

func _build_parts(source: Image) -> void:
	var atlas := Image.create(768,256,false,Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	var masks: Array = [UPPER_MASK,FORE_MASK,GUN_MASK]
	var anchors: Array[Vector2] = [Rig.SHOULDER_REAR,Rig.SOURCE_ELBOW,Rig.GRIP]
	var axes: Array[Vector2] = [(Rig.SOURCE_ELBOW-Rig.SHOULDER_REAR).normalized(),Vector2.RIGHT,Vector2.RIGHT]
	for part: int in range(3):
		var axis: Vector2 = axes[part]
		var normal := Vector2(-axis.y,axis.x)
		var mask := PackedVector2Array(masks[part])
		for y: int in range(256):
			for x: int in range(256):
				var local: Vector2 = Vector2(x+0.5,y+0.5)-Rig.PART_ORIGIN
				var at: Vector2 = anchors[part]+axis*local.x+normal*local.y
				var pixel := Vector2i(at.floor())
				if pixel.x<0 or pixel.y<0 or pixel.x>=source.get_width() or pixel.y>=source.get_height(): continue
				if Geometry2D.is_point_in_polygon(at,mask): atlas.set_pixel(part*256+x,y,source.get_pixelv(pixel))
	assert(atlas.save_png(PARTS_OUTPUT)==OK)

func _make_core(source: Image) -> Image:
	var core := Image.create(256,256,false,Image.FORMAT_RGBA8)
	core.fill(Color.TRANSPARENT)
	# Reconstruct only the clothing hidden by the two original arms. A source
	# elbow is not a shoulder: no original upper arm remains stuck in the bust.
	_source_fill(core,PackedVector2Array([Vector2(44,56),Vector2(64,54),Vector2(82,67),Vector2(89,104),Vector2(83,125),Vector2(40,125),Vector2(29,110),Vector2(37,78)]),Color("242029"))
	_source_fill(core,PackedVector2Array([Vector2(64,58),Vector2(77,63),Vector2(81,115),Vector2(61,121),Vector2(55,92)]),Color("d1c5b4"))
	_source_fill(core,PackedVector2Array([Vector2(58,69),Vector2(64,61),Vector2(63,114),Vector2(55,105)]),Color("8f7c73"))
	var hair := Image.new()
	var tie := Image.new()
	assert(hair.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/reference/hero-hair.png"))==OK)
	assert(tie.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/reference/hero-ties.png"))==OK)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/reference/hero-poses.json"))
	var masks: Array = [UPPER_MASK,FORE_MASK,GUN_MASK,FRONT_ARM_MASK]
	for y: int in range(source.get_height()):
		for x: int in range(source.get_width()):
			if y>=125 and not (x<39 and y<133): continue
			var at := Vector2(x+0.5,y+0.5)
			var arm: bool = false
			for values: Array in masks:
				if Geometry2D.is_point_in_polygon(at,PackedVector2Array(values)):
					arm=true
					break
			if arm: continue
			var accessory: bool = false
			for name: String in ["hair","tie"]:
				var bounds: Array = data.frames[0][name]
				var pixel := Vector2i(x-int(bounds[0]),y-int(bounds[1]))
				if pixel.x>=0 and pixel.y>=0 and pixel.x<int(bounds[2]) and pixel.y<int(bounds[3]):
					if (hair if name=="hair" else tie).get_pixelv(pixel).a>0.03: accessory=true
			if accessory: continue
			var color: Color = source.get_pixel(x,y)
			if color.a>0.03: core.set_pixel(x,y,color)
	_keep_body_component(core)
	return core

func _keep_body_component(image: Image) -> void:
	# Mask boundaries can leave isolated scraps of the old horizontal arm.
	# Keep the connected face/neck/coat, never those floating gun pixels.
	var pending: Array[Vector2i] = [Vector2i(65,70)]
	var visited: Dictionary = {}
	while not pending.is_empty():
		var at: Vector2i = pending.pop_back()
		if at.x<0 or at.y<0 or at.x>=256 or at.y>=256 or visited.has(at): continue
		if image.get_pixelv(at).a<0.03: continue
		visited[at]=true
		for delta: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]: pending.append(at+delta)
	for y: int in range(256):
		for x: int in range(256):
			if not visited.has(Vector2i(x,y)): image.set_pixel(x,y,Color.TRANSPARENT)

func _source_fill(image: Image, points: PackedVector2Array, color: Color) -> void:
	var local := PackedVector2Array()
	for point: Vector2 in points: local.append(point-Gait.ORIGIN)
	_fill(image,local,color)

func _draw_waist(image: Image, gait: Dictionary) -> void:
	var outline := PackedVector2Array()
	var inner := PackedVector2Array()
	for point: Vector2 in [Vector2(-24,-5),Vector2(24,-5),Vector2(22,5),Vector2(10,8),Vector2(-11,8),Vector2(-24,5)]: outline.append(Vector2(gait.pelvis)+point.rotated(gait.torso_angle))
	for point: Vector2 in [Vector2(-21,-3),Vector2(21,-3),Vector2(19,4),Vector2(9,6),Vector2(-9,6),Vector2(-21,4)]: inner.append(Vector2(gait.pelvis)+point.rotated(gait.torso_angle))
	_fill(image,outline,Color("15131b"))
	_fill(image,inner,Color("302b34"))

func _draw_leg(image: Image, source: Image, leg: Dictionary, front: bool) -> void:
	# Continuous cloth covers the knee/hip joins. Only rigid boots are cut
	# from the sheet: rotating torn thigh/shin cutouts left transparent cracks.
	var layer := Image.create(256,256,false,Image.FORMAT_RGBA8)
	layer.fill(Color.TRANSPARENT)
	var hip: Vector2 = leg.hip
	var knee: Vector2 = leg.knee
	var ankle: Vector2 = leg.ankle
	var a: Vector2 = (knee-hip).normalized()
	var b: Vector2 = (ankle-knee).normalized()
	var na := Vector2(-a.y,a.x)
	var nb := Vector2(-b.y,b.x)
	var middle: Vector2 = (na+nb).normalized()
	var widths := Vector3(10.0,8.0,7.0) if front else Vector3(9.0,7.0,6.0)
	var outline := PackedVector2Array([hip+na*widths.x,knee+middle*widths.y,ankle+b*4+nb*widths.z,
		ankle+b*4-nb*widths.z,knee-middle*widths.y,hip-na*widths.x])
	var inner := PackedVector2Array([hip+na*(widths.x-2),knee+middle*(widths.y-2),ankle+b*2+nb*(widths.z-2),
		ankle+b*2-nb*(widths.z-2),knee-middle*(widths.y-2),hip-na*(widths.x-2)])
	_fill(layer,outline,Color("15131b"))
	_disc(layer,knee,widths.y,Color("15131b"))
	_fill(layer,inner,Color("363039") if front else Color("25232b"))
	_disc(layer,knee,widths.y-2,Color("363039") if front else Color("25232b"))
	# The source's cloth/creases are laid over the continuous silhouette.
	# Transparent source tears cannot punch gaps into the joint underneath.
	var source_hip := Vector2(77,128) if front else Vector2(54,130)
	var source_knee := Vector2(98,151) if front else Vector2(30,154)
	var source_ankle: Vector2 = Gait.source_ankle(front)
	var thigh := PackedVector2Array([Vector2(65,119),Vector2(86,120),Vector2(103,134),Vector2(110,151),Vector2(105,161),Vector2(84,159),Vector2(77,145)]) if front else PackedVector2Array([Vector2(42,119),Vector2(62,124),Vector2(56,145),Vector2(43,160),Vector2(20,160),Vector2(19,153),Vector2(29,140)])
	var shin := PackedVector2Array([Vector2(85,145),Vector2(109,146),Vector2(113,172),Vector2(111,183),Vector2(91,183),Vector2(85,165)]) if front else PackedVector2Array([Vector2(19,151),Vector2(44,157),Vector2(36,176),Vector2(33,184),Vector2(9,184),Vector2(9,172)])
	_stamp(layer,source,thigh,source_hip,source_knee,hip,knee,true)
	_stamp(layer,source,shin,source_knee,source_ankle,knee,ankle,true)
	# Long side seams and short folds describe volume in clusters, following
	# the bones instead of changing noise at every output pixel.
	_fill(layer,PackedVector2Array([hip-na*7,knee-middle*6,knee-middle*3,hip-na*4]),Color("51414a") if front else Color("39313b"))
	_fill(layer,PackedVector2Array([knee+middle*5,ankle+nb*4,ankle+nb*6,knee+middle*7]),Color("211e27"))
	for fold: int in range(2):
		var at: Vector2 = knee+b*(6+fold*6)
		_fill(layer,PackedVector2Array([at-nb*5,at+nb*4,at+nb*1+b*2,at-nb*4+b*2]),Color("51414a") if front else Color("39313b"))
	if front:
		_fill(layer,PackedVector2Array([knee+Vector2(-6,-5),knee+Vector2(3,-6),knee+Vector2(6,0),knee+Vector2(2,6),knee+Vector2(-5,3)]),Color("211b24"))
		_fill(layer,PackedVector2Array([knee+Vector2(-3,-3),knee+Vector2(2,-3),knee+Vector2(3,1),knee+Vector2(-1,4),knee+Vector2(-4,0)]),Color("c4774e"))
		_fill(layer,PackedVector2Array([knee+Vector2(-2,-2),knee+Vector2(1,-2),knee+Vector2(1,1),knee+Vector2(-2,1)]),Color("efa064"))
	_stamp(layer,source,Gait.boot_mask(front),source_ankle,source_ankle+Vector2(20,0),ankle,ankle+Vector2.from_angle(leg.pitch)*20.0,false,true,not front)

	image.blend_rect(layer,Rect2i(0,0,256,256),Vector2i.ZERO)

func _disc(image: Image, center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for step: int in range(12): points.append(center+Vector2.from_angle(step*TAU/12.0)*radius)
	_fill(image,points,color)

func _fill(image: Image, points: PackedVector2Array, color: Color) -> void:
	var bounds := Rect2(points[0],Vector2.ZERO)
	for point: Vector2 in points: bounds=bounds.expand(point)
	var rect := Rect2i(Vector2i((bounds.position+Gait.ORIGIN).floor()),Vector2i(bounds.size.ceil())+Vector2i(2,2)).intersection(Rect2i(0,0,256,256))
	for y: int in range(rect.position.y,rect.end.y):
		for x: int in range(rect.position.x,rect.end.x):
			if Geometry2D.is_point_in_polygon(Vector2(x+0.5,y+0.5)-Gait.ORIGIN,points): image.set_pixel(x,y,color)

func _stamp(image: Image, source: Image, mask: PackedVector2Array, from_a: Vector2, from_b: Vector2,
		to_a: Vector2, to_b: Vector2, clip: bool = false, boot: bool = false, mirror: bool = false) -> void:
	var src_axis: Vector2 = (from_b-from_a).normalized()
	var src_normal := Vector2(-src_axis.y,src_axis.x)
	var dst_axis: Vector2 = (to_b-to_a).normalized()
	var dst_normal := Vector2(-dst_axis.y,dst_axis.x)
	var scale_along: float = (to_b-to_a).length()/maxf(0.001,(from_b-from_a).length())
	if mirror: scale_along = -scale_along
	var mapped := PackedVector2Array()
	for point: Vector2 in mask:
		var local: Vector2 = point-from_a
		mapped.append(Gait.ORIGIN+to_a+dst_axis*local.dot(src_axis)*scale_along+dst_normal*local.dot(src_normal))
	var bounds := Rect2(mapped[0],Vector2.ZERO)
	for point: Vector2 in mapped: bounds=bounds.expand(point)
	var area := Rect2i(Vector2i(bounds.position.floor()),Vector2i(bounds.size.ceil())+Vector2i(2,2)).intersection(Rect2i(Vector2i.ZERO,image.get_size()))
	for y: int in range(area.position.y,area.end.y):
		for x: int in range(area.position.x,area.end.x):
			var local: Vector2 = Vector2(x+0.5,y+0.5)-Gait.ORIGIN-to_a
			var at: Vector2 = from_a+src_axis*local.dot(dst_axis)/scale_along+src_normal*local.dot(dst_normal)
			if not Geometry2D.is_point_in_polygon(at,mask): continue
			var sample := Vector2i(at.floor())
			if not Rect2i(Vector2i.ZERO,source.get_size()).has_point(sample): continue
			if clip and (image.get_pixel(x,y).a < 0.5 or image.get_pixel(x,y) == Color("15131b")): continue
			var color: Color = source.get_pixelv(sample)
			var skin: bool = color.r > 0.35 and color.r > color.g*1.35
			if clip and skin: continue
			if boot and skin: color = Color("302731")
			if color.a > 0.04: image.set_pixel(x,y,color)
