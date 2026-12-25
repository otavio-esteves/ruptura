extends RefCounted
## Baked persistent anatomical rig; authoring and validation in tools/art/persistent_run.
const Definition = preload("res://assets/art/persistent_run/hero-run-config.gd")
const FRAMES: int = Definition.FRAMES
const BASE_FPS: float = Definition.FRAMES / Definition.DURATION
const COLUMNS: int = Definition.COLUMNS
const ROWS: int = Definition.ROWS
const STRIDE: float = Definition.STRIDE # Native stride converted to world units.
const SCALE: float = 0.1875
const ORIGIN := Vector2(128,224)
const CELL := Vector2(256,256)
const ROOT: String = "res://assets/art/persistent_run/hero-run"
static var _frames: Array[Dictionary] = []
static var textures: Dictionary = {}
static func ready() -> bool:
	if not _frames.is_empty(): return true
	if not FileAccess.file_exists(ROOT+".json") or not ResourceLoader.exists(ROOT+".png"): return false
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT+".json"))
	for values: Dictionary in data.frames:
		_frames.append({"pivot":Vector2(values.pivot[0],values.pivot[1]),"muzzle":Vector2(values.muzzle[0],values.muzzle[1]),"angle":float(values.angle)})
	for name: String in ["full","body","arms"]:
		textures[name]=load(ROOT+("" if name=="full" else "-"+name)+".png")
	return _frames.size()==FRAMES
static func frame(pose: Dictionary) -> int:
	return posmod(floori(float(pose.get("cycle",0.0))*FRAMES+0.00001),FRAMES)
static func frame_data(index: int) -> Dictionary:
	assert(ready())
	return _frames[posmod(index,FRAMES)]
static func region(index: int) -> Rect2:
	return Rect2(Vector2(posmod(index,COLUMNS),posmod(index,FRAMES)/COLUMNS)*CELL,CELL)
static func layout(pose: Dictionary) -> Dictionary:
	var index: int = frame(pose)
	var data: Dictionary = frame_data(index)
	var facing: float = -1.0 if float(pose.get("facing",1.0))<0 else 1.0
	var direction: Vector2 = pose.get("aim",Vector2(facing,0))
	direction=Vector2(direction.x*facing,direction.y).normalized()
	if direction.length_squared()<0.001: direction=Vector2.RIGHT
	var weight: float = clampf(float(pose.get("fire_pose",1.0)),0,1)
	var rotation: float = lerp_angle(0,direction.angle()-float(data.angle),weight)
	var progress: float = clampf(float(pose.get("action_progress",0.0)),0,1)
	var reload: bool = str(pose.get("action","neutral"))=="reload"
	if reload:
		weight=0
		rotation=lerp_angle(0,-0.55-float(data.angle),smoothstep(0,0.15,progress)*(1-smoothstep(0.85,1,progress)))
	var pivot: Vector2 = (Vector2(data.pivot)-ORIGIN)*SCALE
	var kick: float = clampf(float(pose.get("recoil",0.0)),0,1)*4.0*SCALE*weight
	return {"frame":index,"pivot":pivot,"arm_origin":pivot-direction*kick,"rotation":rotation,
		"angle":float(data.angle)+rotation,"weight":weight,"kick":kick,"reload":reload,"progress":progress}
static func rendered_tip(pose: Dictionary, extension: float = 0.0) -> Vector2:
	var arms: Dictionary = layout(pose)
	var data: Dictionary = frame_data(arms.frame)
	return Vector2(arms.arm_origin)+(Vector2(data.muzzle)-Vector2(data.pivot)+Vector2.from_angle(data.angle)*extension).rotated(arms.rotation)*SCALE
static func weapon_geometry(pose: Dictionary, extension: float = 0.0) -> Dictionary:
	var arms: Dictionary = layout(pose)
	var data: Dictionary = frame_data(arms.frame)
	var facing: float = -1.0 if float(pose.get("facing",1.0))<0 else 1.0
	var direction: Vector2 = pose.get("aim",Vector2(facing,0))
	direction=direction.normalized() if direction.length_squared()>0.001 else Vector2(facing,0)
	var local_tip: Vector2 = (Vector2(data.muzzle)-Vector2(data.pivot)).rotated(-float(data.angle))*SCALE
	var pivot: Vector2 = arms.pivot
	pivot.x*=facing
	var lateral: float = local_tip.y*facing
	return {"pivot":pivot,"origin":pivot+Vector2(-direction.y,direction.x)*lateral,"direction":direction,
		"lateral_offset":lateral,"length":local_tip.x+extension*SCALE-float(arms.kick)}
