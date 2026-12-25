extends RefCounted
## Whole-body gait: fixed bones, weight transfer and shared authoring/runtime transforms.
const FRAMES: int = 8
const COLUMNS: int = 8
const ROWS_PER_MODE: int = 1
const CELL := Vector2i(256, 256)
const ORIGIN := Vector2(128, 224)
const PIXEL_SCALE: float = 0.1875
const JOG_STRIDE: float = 56.0
const SPRINT_STRIDE: float = 78.0
static var _boot_profiles: Dictionary = {}
static var _profile_loaded: bool = false
static var _gaits: Dictionary = {} # Read-only authored samples, shared across draw/aim calls.

static func atlas_region(index: int, sprint: bool) -> Rect2:
	var cell := Vector2i(posmod(index,FRAMES)%COLUMNS,posmod(index,FRAMES)/COLUMNS+(ROWS_PER_MODE if sprint else 0))
	return Rect2(Vector2(cell*CELL),Vector2(CELL))

static func sprinting(pose: Dictionary) -> bool:
	return bool(pose.get("sprint",false)) or absf(float(pose.get("movement_speed",150.0))) > 185.0

static func frame(pose: Dictionary) -> int:
	return posmod(roundi(float(pose.get("cycle",0.0)) * FRAMES), FRAMES)

# All joints are authored in source pixels around the feet. No limb stretching.
const THIGH_LENGTH: float = 32.0
const SHIN_LENGTH: float = 31.0

const BIND_SOURCE := Vector2(65,125)

static func _step_track(phase: float, support: float, values: Array[float]) -> float:
	var times: Array[float] = [0.0,support*0.45,support,(support+1.0)*0.5,1.0]
	for index: int in range(times.size()-1):
		if phase <= times[index+1]:
			return lerpf(values[index],values[index+1],smoothstep(times[index],times[index+1],phase))
	return values.back()

# Eight authored keys, not eight samples of the old low recovery arc.
const FOOT_X: Array[float] = [38,0,-32,-34,-15,4,28,32]
const FOOT_FLOOR: Array[float] = [0,0,0,-32,-30,-12,-4,-1]
const FOOT_PITCH: Array[float] = [-0.08,0.0,0.48,0.95,0.80,0.50,0.10,-0.08]
const HIP_HEIGHT: Array[float] = [-62,-58,-65,-70,-62,-58,-65,-70]
const CHEST_PITCH: Array[float] = [0.18,0.23,0.20,0.16,0.18,0.23,0.20,0.16]
static func describe(index: int, _sprint: bool) -> Dictionary:
	var key: int = posmod(index,FRAMES)
	if _gaits.has(key): return _gaits[key]
	var pelvis := Vector2(0,HIP_HEIGHT[key])
	var angle: float = CHEST_PITCH[key]
	var front: Dictionary = _key_leg(key,true,pelvis+Vector2(6,3).rotated(angle))
	var rear: Dictionary = _key_leg(posmod(key+4,8),false,pelvis+Vector2(-6,4).rotated(angle))
	var gait: Dictionary = {"front":front,"rear":rear,"cycle":key/8.0,"pelvis":pelvis,
		"torso_angle":angle,"head_angle":-angle*0.55,"elbow":0.0,"support_phase":0.75}
	_gaits[key]=gait
	return gait

static func _key_leg(key: int, front: bool, hip: Vector2) -> Dictionary:
	var pitch: float = FOOT_PITCH[key]
	var ankle := Vector2(FOOT_X[key]+(6.0 if front else -6.0),FOOT_FLOOR[key]-_boot_bottom(front,pitch))
	var delta: Vector2 = ankle-hip
	var distance: float = delta.length()
	assert(distance < THIGH_LENGTH+SHIN_LENGTH,"Eight-pose target exceeds leg reach: %s %s %.3f"%[key,front,distance])
	var direction: Vector2 = delta/distance
	var along: float = (THIGH_LENGTH*THIGH_LENGTH-SHIN_LENGTH*SHIN_LENGTH+distance*distance)/(2.0*distance)
	var bend: float = sqrt(maxf(0,THIGH_LENGTH*THIGH_LENGTH-along*along))
	var knee: Vector2 = hip+direction*along+Vector2(direction.y,-direction.x)*bend
	return {"hip":hip,"knee":knee,"ankle":ankle,"pitch":pitch,"support":key<=2,"floor":FOOT_FLOOR[key],"phase":key/8.0}

static func body_transform(gait: Dictionary, origin: Vector2, _sprint: bool, head: bool = false) -> Transform2D:
	var bind: Vector2 = BIND_SOURCE-origin
	var angle: float = gait.torso_angle
	var transform := Transform2D(angle,(Vector2(gait.pelvis)-bind.rotated(angle))*PIXEL_SCALE)
	if head:
		var neck: Vector2 = Vector2(70,61)-origin
		var head_angle: float = gait.head_angle
		transform=transform*Transform2D(head_angle,(neck-neck.rotated(head_angle))*PIXEL_SCALE)
	return transform

static func _leg(phase: float, front: bool, sprint: bool, hip: Vector2) -> Dictionary:
	var duty: float = 0.212 if sprint else 0.275
	var stride: float = (SPRINT_STRIDE if sprint else JOG_STRIDE) / PIXEL_SCALE
	var span: float = stride * duty
	var foot_x: float
	var lift: float = 0.0
	var pitch: float
	var support: bool = phase < duty
	if support:
		var t: float = phase / duty
		foot_x = lerpf(span*0.5,-span*0.5,t)
		pitch = lerpf(-0.10,0.0,t/0.30) if t < 0.30 else lerpf(0.0,0.30,(t-0.30)/0.70)
	else:
		var t: float = (phase-duty)/(1.0-duty)
		if t<0.25:
			foot_x=-span*0.5-sin(t/0.25*PI)*(8.0 if sprint else 6.0)
		elif t<0.60:
			foot_x=lerpf(-span*0.5,span*0.1,smoothstep(0.25,0.60,t))
		else:
			foot_x=lerpf(span*0.1,span*0.5,smoothstep(0.60,1.0,t))
		lift = sin(t*PI) * (20.0 if sprint else 14.0)
		pitch = lerpf(0.30,0.55,t/0.25) if t < 0.25 else lerpf(0.55,-0.10,smoothstep(0.25,1.0,t))
	var ankle := Vector2(foot_x+(6.0 if front else -6.0),-lift-_boot_bottom(front,pitch))
	var delta: Vector2 = ankle-hip
	var distance: float = maxf(0.01,delta.length())
	assert(distance < THIGH_LENGTH+SHIN_LENGTH, "Authored foot exceeds fixed leg reach")
	var direction: Vector2 = delta/distance
	var along: float = (THIGH_LENGTH*THIGH_LENGTH-SHIN_LENGTH*SHIN_LENGTH+distance*distance)/(2.0*distance)
	var bend: float = sqrt(maxf(0.0,THIGH_LENGTH*THIGH_LENGTH-along*along))
	var knee: Vector2 = hip+direction*along+Vector2(direction.y,-direction.x)*bend
	return {"hip":hip,"knee":knee,"ankle":ankle,"pitch":pitch,"support":support,
		"floor":-lift,"phase":phase}

static func boot_mask(front: bool) -> PackedVector2Array:
	return PackedVector2Array([Vector2(91,173),Vector2(111,173),Vector2(118,180),Vector2(129,184),Vector2(129,192),Vector2(91,192)]) if front else PackedVector2Array([Vector2(7,173),Vector2(33,173),Vector2(39,185),Vector2(39,192),Vector2(6,192),Vector2(6,184)])

static func source_ankle(front: bool) -> Vector2:
	return Vector2(103,180) if front else Vector2(22,180)

static func configure_boot_profiles(front: PackedVector2Array, rear: PackedVector2Array) -> void:
	_gaits.clear()
	_boot_profiles = {true:front,false:rear}
	_profile_loaded = true

static func _load_boot_profiles() -> void:
	if _profile_loaded: return
	_profile_loaded = true
	var path: String = "res://reports/run-eight-authored/hero-gait.json"
	if not FileAccess.file_exists(path): return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for front: bool in [false,true]:
		var points := PackedVector2Array()
		for point: Array in data.get("front" if front else "rear",[]):
			points.append(Vector2(float(point[0]),float(point[1])))
		if not points.is_empty(): _boot_profiles[front]=points

static func _boot_bottom(front: bool, pitch: float) -> float:
	_load_boot_profiles()
	var bottom: float = -INF
	var outline: PackedVector2Array = _boot_profiles.get(front,boot_mask(front))
	for point: Vector2 in outline:
		bottom = maxf(bottom,(point-source_ankle(front)).rotated(pitch).y)
	return bottom
