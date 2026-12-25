extends RefCounted
## Supplied full-body run cycle; legacy source poses for other movement states.
const ROOT: String = "res://assets/art/reference/"
const SCALE: float = 0.1875
const SHOTGUN_EXTENSION: float = 18.0
# These authored endpoints follow the source gun while the hands reload it.
# Aim/muzzle collision remains disabled by WeaponController during reload.
const RELOAD_MUZZLES: Array[Vector2] = [Vector2(128,57),Vector2(120,60),Vector2(133,34.5),Vector2(137,74)]
# Audited opaque barrel tips, in cropped source pixels. Importer muzzle values
# were estimates from crop width/arm_top, visibly missing crouch/jump barrels.
# Shared by the rendered extension and the actual collision/muzzle geometry.
const MUZZLES: Array[Vector2] = [
	Vector2(141,82.5),Vector2(124,99.5),Vector2(124,92.5),Vector2(129,93.5),
	Vector2(130,78.5),Vector2(130,79.5),Vector2(129,78.5),Vector2(124,77),Vector2(129,76.5),
	Vector2(149,72.5),Vector2(151,74),Vector2(141,74.5),Vector2(156,72.5),Vector2(158,76.5),
	Vector2(136,81),Vector2(126,67),Vector2(125,63.5),Vector2(127,68.5),Vector2(130,87.5),Vector2(128,94)]
const RELOAD_ANGLES: Array[float] = [-0.79,-0.40,-0.73,0.0]
static var _weapon_palette: Array[Color] = []
const Motion = preload("res://game/visuals/secondary_motion.gd")
const ReferenceRun = preload("res://game/visuals/reference_run.gd")
const WALK_ENDS: Array[float] = [0.22, 0.40, 0.55, 0.80, 1.0]
const RUN_ENDS: Array[float] = [0.18, 0.36, 0.56, 0.78, 1.0]
static var _metadata: Array = []
static var _textures: Dictionary = {}
static var _layered: bool = false
static var _secondary_cell := Vector2(160, 96)

static func _load_assets() -> void:
	if not _metadata.is_empty(): return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "hero-poses.json"))
	_metadata = data.frames
	for index: int in range(mini(MUZZLES.size(),_metadata.size())):
		_metadata[index].muzzle = [MUZZLES[index].x,MUZZLES[index].y]
	_layered = bool(data.get("layered", false))
	var cell: Array = data.get("secondary_cell", [160, 96])
	_secondary_cell = Vector2(float(cell[0]), float(cell[1]))
	for name: String in ["poses", "bodies", "arms"]:
		_textures[name] = load(ROOT + "hero-" + name + ".png")
	_sample_weapon_palette()
	if _layered:
		for name: String in ["legs", "hair", "ties"]:
			var path: String = ROOT + "hero-" + name + ".png"
			if ResourceLoader.exists(path): _textures[name] = load(path)
			else: _layered = false
		if not _layered and ResourceLoader.exists(ROOT + "hero-literal.png"):
			_textures.poses = load(ROOT + "hero-literal.png")

static func _phase(cycle: float, ends: Array[float]) -> int:
	for index: int in range(ends.size()):
		if cycle < ends[index]: return index
	return ends.size() - 1

static func _sprinting(pose: Dictionary) -> bool:
	return bool(pose.get("sprint", false)) or absf(float(pose.get("movement_speed", 150.0))) > 185.0

static func frame_for_pose(pose: Dictionary) -> int:
	var state: String = str(pose.get("state", "idle"))
	var cycle: float = clampf(float(pose.get("cycle", 0.0)), 0.0, 0.9999)
	var action: String = str(pose.get("action", "neutral"))
	if state == "dead": return 23 + mini(3, int(cycle * 4.0))
	if state == "hurt": return 21 + mini(1, int(cycle * 2.0))
	if state == "dodge": return [14, 20, 15, 14][mini(3, int(cycle * 4.0))]
	if action == "melee": return 31 + mini(3, int(float(pose.get("action_progress", 0.0)) * 4.0))
	if action == "reload" and state != "crouch" and state != "run":
		return 27 + mini(3, int(float(pose.get("action_progress", 0.0)) * 4.0))
	match state:
		"run":
			if ReferenceRun.ready(): return 0
			return 9 + _phase(cycle, RUN_ENDS) if _sprinting(pose) else 4 + _phase(cycle, WALK_ENDS)
		"crouch": return 14 + mini(1, int(cycle * 2.0)) if bool(pose.get("crouch_moving", false)) else 14
		"jump": return 16
		"apex": return 17
		"fall": return 18
		"land": return 19
	return mini(3, int(cycle * 4.0))

static func floor_shift(pose: Dictionary) -> Vector2:
	if _metadata.is_empty(): _load_assets()
	var state: String = str(pose.get("state","idle"))
	var frame: int = 0 if state == "idle" else (14 if state == "crouch" else (19 if state == "land" else -1))
	if frame < 0: return Vector2.ZERO
	var data: Dictionary = _metadata[frame]
	return Vector2(0,-maxf(float(data.left_foot[1]),float(data.right_foot[1]))*SCALE)

static func _upper_shift(pose: Dictionary) -> Vector2:
	var state: String = str(pose.get("state", "idle"))
	var action: String = str(pose.get("action", "neutral"))
	if ReferenceRun.ready() and state == "run" and action != "melee":
		return Vector2.ZERO # The imported run pose already contains the complete body.
	var settle: Vector2 = floor_shift(pose)
	if action != "neutral" or state in ["dead", "hurt", "dodge"]: return settle
	var time: float = float(pose.get("animation_time", 0.0))
	if state == "idle": return settle+Vector2(0, sin(time * 2.7) * 0.18)
	if state == "crouch": return settle+Vector2(0, sin(time * 2.7) * 0.11)
	return settle

static func _arm_joint(pose: Dictionary, data: Dictionary) -> Vector2:
	var origin := Vector2(float(data.origin[0]),float(data.origin[1]))
	var pivot := Vector2(float(data.pivot[0]),float(data.pivot[1]))
	return (pivot-origin)*SCALE+(_upper_shift(pose) if _layered else Vector2.ZERO)

static func draw_actor(canvas: CanvasItem, pose: Dictionary) -> void:
	_load_assets()
	if ReferenceRun.ready() and str(pose.get("state","idle")) == "run" and str(pose.get("action","neutral")) != "melee":
		_draw_locomotion(canvas,pose)
		return
	var frame: int = frame_for_pose(pose)
	var data: Dictionary = _metadata[frame]
	var origin := Vector2(float(data.origin[0]), float(data.origin[1]))
	var pivot := Vector2(float(data.pivot[0]), float(data.pivot[1]))
	var facing: float = -1.0 if float(pose.get("facing", 1.0)) < 0.0 else 1.0
	var aim: Vector2 = pose.get("aim", Vector2.RIGHT)
	if aim.length_squared() < 0.001: aim = Vector2(facing, 0)
	var angle: float = Vector2(aim.x * facing, aim.y).angle()
	var state: String = str(pose.get("state", "idle"))
	var action: String = str(pose.get("action", "neutral"))
	var cell := Vector2(256, 256)
	var region := Rect2(Vector2(frame % 8, frame / 8) * cell, cell)
	var destination := Rect2(-origin * SCALE, cell * SCALE)
	var tint: Color = Color(1.18, 1.08, 1.0) if bool(pose.get("flash", false)) else Color.WHITE
	var upper: Vector2 = _upper_shift(pose) if _layered else Vector2.ZERO
	var motion: Dictionary = Motion.sample(canvas, pose)
	canvas.draw_set_transform(floor_shift(pose), 0.0, Vector2(facing, 1))
	if _layered: _draw_legs(canvas, data, region, tint)
	canvas.draw_set_transform(Vector2(upper.x * facing, upper.y), 0.0, Vector2(facing, 1))
	var articulated: bool = not state in ["dead", "hurt", "dodge"] and not action in ["reload", "melee"]
	if not _layered: articulated = articulated and absf(angle) > 0.10
	var moving_reload: bool = action == "reload" and state in ["crouch", "run"]
	canvas.draw_texture_rect_region(_textures.bodies if articulated or moving_reload else _textures.poses, destination, region, tint)
	if _layered:
		_draw_secondary(canvas, pose, frame, data, origin, motion, tint, false)
		_draw_secondary(canvas, pose, frame, data, origin, motion, tint, true)
	if moving_reload:
		var reload_frame: int = 27 + mini(3, int(float(pose.get("action_progress", 0.0)) * 4.0))
		var reload_data: Dictionary = _metadata[reload_frame]
		var reload_pivot := Vector2(float(reload_data.pivot[0]), float(reload_data.pivot[1]))
		var reload_region := Rect2(Vector2(reload_frame % 8, reload_frame / 8) * cell, cell)
		var joint: Vector2 = _arm_joint(pose,data)
		canvas.draw_set_transform(Vector2(joint.x*facing,joint.y),0.0,Vector2(facing,1))
		canvas.draw_texture_rect_region(_textures.arms, Rect2(-reload_pivot * SCALE, cell * SCALE), reload_region, tint)
		if str(pose.get("weapon","pistol")) == "shotgun":
			var reload_index: int = reload_frame-27
			_draw_shotgun_extension(canvas,(RELOAD_MUZZLES[reload_index]-reload_pivot)*SCALE,RELOAD_ANGLES[reload_index],tint)
	elif articulated:
		var joint: Vector2 = _arm_joint(pose,data)
		canvas.draw_set_transform(Vector2(joint.x * facing, joint.y), angle * facing, Vector2(facing, 1))
		if _layered:
			var elbow: float = float(motion.elbow)
			_draw_arms(canvas, pose, data, region, pivot, elbow, tint)
		else: canvas.draw_texture_rect_region(_textures.arms, Rect2(-pivot * SCALE, cell * SCALE), region, tint)
	if action == "reload" and frame >= 27 and frame <= 30 and not moving_reload and str(pose.get("weapon","pistol")) == "shotgun":
		var reload_index: int = clampi(frame-27,0,3)
		_draw_shotgun_extension(canvas,(RELOAD_MUZZLES[reload_index]-origin)*SCALE,RELOAD_ANGLES[reload_index],tint)
	canvas.draw_set_transform(Vector2.ZERO)

static func _draw_locomotion(canvas: CanvasItem, pose: Dictionary) -> void:
	var arms: Dictionary = ReferenceRun.layout(pose)
	var data: Dictionary = ReferenceRun.frame_data(arms.frame)
	var facing: float = -1.0 if float(pose.get("facing",1.0))<0 else 1.0
	var tint: Color = Color(1.18,1.08,1.0) if bool(pose.get("flash",false)) else Color.WHITE
	var region: Rect2 = ReferenceRun.region(arms.frame)
	var destination := Rect2(-ReferenceRun.ORIGIN*SCALE,ReferenceRun.CELL*SCALE)
	canvas.draw_set_transform(Vector2.ZERO,0,Vector2(facing,1))
	var original_pose: bool = absf(float(arms.rotation))<0.0001 and is_zero_approx(float(arms.kick))
	canvas.draw_texture_rect_region(ReferenceRun.textures.full if original_pose else ReferenceRun.textures.body,destination,region,tint)
	var origin: Vector2 = arms.arm_origin
	canvas.draw_set_transform(Vector2(origin.x*facing,origin.y),float(arms.rotation)*facing,Vector2(facing,1))
	if not original_pose:
		canvas.draw_texture_rect_region(ReferenceRun.textures.arms,Rect2(-Vector2(data.pivot)*SCALE,ReferenceRun.CELL*SCALE),region,tint)
	if str(pose.get("weapon","pistol"))=="shotgun":
		_draw_shotgun_extension(canvas,(Vector2(data.muzzle)-Vector2(data.pivot))*SCALE,float(data.angle),tint)
	if bool(arms.reload) and float(arms.progress)>0.20 and float(arms.progress)<0.85:
		var direction := Vector2.from_angle(float(data.angle))
		var magazine: Vector2 = (Vector2(data.muzzle)-Vector2(data.pivot)-direction*34.0+Vector2(-direction.y,direction.x)*(10+sin(float(arms.progress)*PI)*12))*SCALE
		var magazine_origin: Vector2 = origin+magazine.rotated(float(arms.rotation))
		canvas.draw_set_transform(Vector2(magazine_origin.x*facing,magazine_origin.y),(float(arms.rotation)+float(data.angle))*facing,Vector2(facing,1))
		canvas.draw_rect(Rect2(Vector2.ZERO,Vector2(5,12)*SCALE),Color("393943")*tint)
		canvas.draw_rect(Rect2(Vector2(1,1)*SCALE,Vector2(2,9)*SCALE),Color("92909a")*tint)
	canvas.draw_set_transform(Vector2.ZERO)

static func _draw_secondary(canvas: CanvasItem, pose: Dictionary, frame: int, data: Dictionary, origin: Vector2,
		motion: Dictionary, tint: Color, hair: bool) -> void:
	var key: String = "hair" if hair else "tie"
	var values: Array = data.get(key, [0, 0, 0, 0])
	var bounds := Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))
	if not bounds.has_area(): return
	var source := Rect2(Vector2(frame % 8, frame / 8) * _secondary_cell, bounds.size)
	var at: Vector2 = (bounds.position - origin) * SCALE
	Motion.draw_flexible(canvas, _textures.hair if hair else _textures.ties, source, at, SCALE,
		float(motion.hair) if hair else float(motion.cloth), float(motion.hair_y) if hair else 0.0, hair, tint)

static func _draw_arms(canvas: CanvasItem, pose: Dictionary, data: Dictionary, region: Rect2,
		pivot: Vector2, elbow: float, tint: Color) -> void:
	var texture: Texture2D = _textures.arms
	var texture_size: Vector2 = texture.get_size()
	var width: float = float(data.source[2])
	var height: float = float(data.source[3])
	var wrist_x: float = minf(width - 20.0, pivot.x + 50.0)
	var kick: float = clampf(float(pose.get("recoil", 0.0)), 0.0, 1.0) * 4.0
	var xs: Array[float] = [0.0, maxf(0.0, pivot.x), lerpf(maxf(0.0, pivot.x), wrist_x, 0.52), wrist_x, width]
	for index: int in range(xs.size() - 1):
		var x0: float = xs[index]
		var x1: float = xs[index + 1]
		var delta0: Vector2 = _arm_delta(x0, pivot.x, wrist_x, elbow, kick)
		var delta1: Vector2 = _arm_delta(x1, pivot.x, wrist_x, elbow, kick)
		var a: Vector2 = (Vector2(x0, 0) - pivot + delta0) * SCALE
		var b: Vector2 = (Vector2(x1, 0) - pivot + delta1) * SCALE
		var c: Vector2 = (Vector2(x1, height) - pivot + delta1) * SCALE
		var d: Vector2 = (Vector2(x0, height) - pivot + delta0) * SCALE
		var uv0: Vector2 = (region.position + Vector2(x0, 0)) / texture_size
		var uv1: Vector2 = (region.position + Vector2(x1, 0)) / texture_size
		var uv2: Vector2 = (region.position + Vector2(x1, height)) / texture_size
		var uv3: Vector2 = (region.position + Vector2(x0, height)) / texture_size
		canvas.draw_polygon(PackedVector2Array([a,b,c,d]), PackedColorArray([tint]), PackedVector2Array([uv0,uv1,uv2,uv3]), texture)

	if str(pose.get("weapon","pistol")) == "shotgun":
		var muzzle := Vector2(float(data.muzzle[0]),float(data.muzzle[1]))
		_draw_shotgun_extension(canvas,(muzzle-pivot+_arm_delta(muzzle.x,pivot.x,wrist_x,elbow,kick))*SCALE,0.0,tint)

static func _sample_weapon_palette() -> void:
	if not _weapon_palette.is_empty(): return
	var image: Image = (_textures.arms as Texture2D).get_image()
	# Select actual steel/outline pixels of the supplied gun, once at load.
	for brightness: float in [0.04,0.16,0.32]:
		var nearest: float = INF
		var chosen := Color("28272c")
		for y: int in range(59,86):
			for x: int in range(108,143):
				var color: Color = image.get_pixel(x,y)
				if color.a < 0.8 or maxf(color.r,maxf(color.g,color.b))-minf(color.r,minf(color.g,color.b)) > 0.10: continue
				var distance: float = absf(color.v-brightness)
				if distance < nearest:
					nearest = distance
					chosen = Color(color.r,color.g,color.b,1.0)
		_weapon_palette.append(chosen)

static func _draw_shotgun_extension(canvas: CanvasItem, muzzle: Vector2, angle: float, tint: Color) -> void:
	# Forward-only assembly: both source hands and the source receiver remain
	# untouched. A tube, ribbed fore-end and longer muzzle identify shotgun.
	var pieces: Array[Rect2] = [Rect2(-5,-3,23,6),Rect2(-5,-2,22,3),Rect2(-2,-2,17,1),
		Rect2(-17,3,31,6),Rect2(-15,4,27,3),Rect2(-17,3,17,7),Rect2(-15,4,13,4)]
	var colors: Array[int] = [0,1,2,0,1,0,1]
	for index: int in range(pieces.size()):
		var rect: Rect2 = pieces[index]
		var points := PackedVector2Array()
		for corner: Vector2 in [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]:
			points.append(muzzle+corner.rotated(angle)*SCALE)
		canvas.draw_colored_polygon(points,_weapon_palette[colors[index]]*tint)
	for rib: int in range(3):
		var a: Vector2 = muzzle+Vector2(-13+rib*4,4).rotated(angle)*SCALE
		var b: Vector2 = muzzle+Vector2(-13+rib*4,8).rotated(angle)*SCALE
		canvas.draw_line(a,b,_weapon_palette[0]*tint,SCALE)

static func _arm_delta(x: float, joint_x: float, wrist_x: float, elbow: float, kick: float) -> Vector2:
	var t: float = clampf((x - joint_x) / maxf(1.0, wrist_x - joint_x), 0.0, 1.0)
	return Vector2(-kick * smoothstep(0.0, 1.0, t), sin(t * PI) * elbow)

static func _draw_legs(canvas: CanvasItem, data: Dictionary, region: Rect2, tint: Color) -> void:
	# Non-locomotion states retain their complete source lower body.
	var origin := Vector2(float(data.origin[0]), float(data.origin[1]))
	canvas.draw_texture_rect_region(_textures.legs,
		Rect2(-origin * SCALE, region.size * SCALE), region, tint)

static func weapon_geometry(pose: Dictionary) -> Dictionary:
	_load_assets()
	if ReferenceRun.ready() and str(pose.get("state","idle")) == "run" and str(pose.get("action","neutral")) != "melee":
		return ReferenceRun.weapon_geometry(pose,SHOTGUN_EXTENSION if str(pose.get("weapon","pistol")) == "shotgun" else 0.0)
	var data: Dictionary = _metadata[frame_for_pose(pose)]
	var origin := Vector2(float(data.origin[0]), float(data.origin[1]))
	var pivot := Vector2(float(data.pivot[0]), float(data.pivot[1]))
	var muzzle := Vector2(float(data.muzzle[0]), float(data.muzzle[1]))
	var facing: float = -1.0 if float(pose.get("facing", 1.0)) < 0.0 else 1.0
	var aim: Vector2 = pose.get("aim", Vector2.RIGHT)
	if aim.length_squared() < 0.001: aim = Vector2(facing, 0)
	aim = aim.normalized()
	var joint: Vector2 = _arm_joint(pose,data)
	joint.x *= facing
	var side := Vector2(-aim.y, aim.x) * facing
	var kick: float = clampf(float(pose.get("recoil", 0.0)), 0.0, 1.0) * 4.0 * SCALE if _layered else 0.0
	return {"origin": joint + side * (muzzle.y - pivot.y) * SCALE, "direction": aim,
		"pivot": joint, "lateral_offset": (muzzle.y - pivot.y) * SCALE * facing,
		"length": maxf(1.0, (muzzle.x - pivot.x + (SHOTGUN_EXTENSION if str(pose.get("weapon","pistol")) == "shotgun" else 0.0)) * SCALE - kick)}

static func aim_at(pose: Dictionary, target: Vector2) -> Vector2:
	var geometry: Dictionary = weapon_geometry(pose)
	var delta: Vector2 = target - Vector2(geometry.pivot)
	var distance: float = delta.length()
	var offset: float = float(geometry.lateral_offset)
	# A arma é deslocada lateralmente do ombro em algumas poses da folha.
	# Resolver o ângulo evita mirar com a origem do quadro anterior, que faria
	# o cursor escapar da linha do cano ao agachar/saltar ou trocar de lado.
	if distance <= maxf(2.0, absf(offset)): return geometry.direction
	return Vector2.from_angle(delta.angle() - asin(clampf(offset / distance, -1.0, 1.0)))
