extends RefCounted
## Source-space shoulder chain, shared by the moving sprite and its actual muzzle.
const Gait = preload("res://tools/art/experiments/eight_gait.gd")
const SCALE: float = 0.1875
const CELL := Vector2(256,256)
const PART_ORIGIN := Vector2(64,128)
const SHOULDER_REAR := Vector2(32,63)
const SHOULDER_FRONT := Vector2(82,72)
const SOURCE_ELBOW := Vector2(36,94)
const SOURCE_HAND := Vector2(76,94)
const GRIP := Vector2(114,97)
const UPPER_LENGTH: float = 31.0
const FORE_LENGTH: float = 40.0
const LOW_GUN_ANGLE: float = 0.38

static func fire_weight(pose: Dictionary) -> float:
	if str(pose.get("action","neutral")) == "reload": return 0.0
	return clampf(float(pose.get("fire_pose",1.0)),0.0,1.0)

static func source_point(gait: Dictionary, point: Vector2) -> Vector2:
	return Vector2(gait.pelvis)+(point-Gait.BIND_SOURCE).rotated(float(gait.torso_angle))

static func elbow_for(shoulder: Vector2, hand: Vector2) -> Vector2:
	var offset: Vector2 = hand-shoulder
	var distance: float = clampf(offset.length(),absf(UPPER_LENGTH-FORE_LENGTH)+0.01,UPPER_LENGTH+FORE_LENGTH-0.01)
	var direction: Vector2 = offset.normalized() if offset.length_squared()>0.001 else Vector2.DOWN
	var along: float = (UPPER_LENGTH*UPPER_LENGTH-FORE_LENGTH*FORE_LENGTH+distance*distance)/(2.0*distance)
	var bend: float = sqrt(maxf(0.0,UPPER_LENGTH*UPPER_LENGTH-along*along))
	return shoulder+direction*along+Vector2(-direction.y,direction.x)*bend

static func layout(pose: Dictionary) -> Dictionary:
	var gait: Dictionary = Gait.describe(Gait.frame(pose),Gait.sprinting(pose))
	var facing: float = -1.0 if float(pose.get("facing",1.0))<0 else 1.0
	var direction: Vector2 = pose.get("aim",Vector2(facing,0))
	direction = Vector2(direction.x*facing,direction.y).normalized()
	if direction.length_squared()<0.001: direction = Vector2.RIGHT
	var side := Vector2(-direction.y,direction.x)
	var swing: float = cos(float(gait.cycle)*TAU)
	var rear: Vector2 = source_point(gait,SHOULDER_REAR)
	var front: Vector2 = source_point(gait,SHOULDER_FRONT)
	var rear_angle: float = 1.50-swing*0.80
	var rear_elbow: Vector2 = rear+Vector2.from_angle(rear_angle)*UPPER_LENGTH
	var rear_hand: Vector2 = rear_elbow+Vector2.from_angle(rear_angle-1.00)*FORE_LENGTH
	var front_angle: float = 1.60+swing*0.65
	var front_elbow: Vector2 = front+Vector2.from_angle(front_angle)*UPPER_LENGTH
	var low_hand: Vector2 = front_elbow+Vector2.from_angle(front_angle-0.70)*FORE_LENGTH
	var weight: float = fire_weight(pose)
	var kick: float = clampf(float(pose.get("recoil",0.0)),0,1)*4.0
	var hand: Vector2 = low_hand.lerp(front+direction*(32.0-kick)+side*25.0,weight)
	var gun_angle: float = lerp_angle(LOW_GUN_ANGLE,direction.angle(),weight)
	var reload: bool = str(pose.get("action","neutral")) == "reload"
	var progress: float = clampf(float(pose.get("action_progress",0.0)),0,1)
	var magazine: bool = false
	if reload:
		hand = source_point(gait,Vector2(87,105))
		gun_angle = -0.55
		var at_gun: Vector2 = hand+Vector2(-5,5).rotated(gun_angle)
		var belt: Vector2 = source_point(gait,Vector2(49,123))
		var task: Vector2 = at_gun
		if progress>=0.20 and progress<0.43: task=at_gun.lerp(belt,smoothstep(0.20,0.43,progress))
		elif progress>=0.43 and progress<0.60: task=belt
		elif progress>=0.60 and progress<0.85: task=belt.lerp(at_gun,smoothstep(0.60,0.85,progress))
		var engage: float = smoothstep(0.0,0.13,progress)*(1.0-smoothstep(0.88,1.0,progress))
		rear_hand=rear_hand.lerp(task,engage)
		var reach: Vector2 = rear_hand-rear
		if reach.length()>UPPER_LENGTH+FORE_LENGTH-0.1: rear_hand=rear+reach.normalized()*(UPPER_LENGTH+FORE_LENGTH-0.1)
		rear_elbow=elbow_for(rear,rear_hand)
		magazine=progress>=0.25 and progress<0.84
	front_elbow=elbow_for(front,hand)
	return {"rear_shoulder":rear*SCALE,"rear_elbow":rear_elbow*SCALE,"rear_hand":rear_hand*SCALE,
		"front_shoulder":front*SCALE,"front_elbow":front_elbow*SCALE,"front_hand":hand*SCALE,
		"low_hand":low_hand*SCALE,"gun_angle":gun_angle,"weight":weight,"magazine":magazine,
		"direction":direction,"kick":kick*SCALE}

static func weapon_geometry(pose: Dictionary, muzzle: Vector2, extension: float) -> Dictionary:
	var arms: Dictionary = layout(pose)
	var facing: float = -1.0 if float(pose.get("facing",1.0))<0 else 1.0
	var weight: float = arms.weight
	var joint: Vector2 = Vector2(arms.low_hand).lerp(arms.front_shoulder,weight)
	joint.x *= facing
	var direction: Vector2 = pose.get("aim",Vector2(facing,0))
	direction=direction.normalized() if direction.length_squared()>0.001 else Vector2(facing,0)
	var lateral: float = (25.0*weight+muzzle.y-GRIP.y)*SCALE*facing
	return {"pivot":joint,"origin":joint+Vector2(-direction.y,direction.x)*lateral,
		"direction":direction,"lateral_offset":lateral,
		"length":(32.0*weight+muzzle.x-GRIP.x+extension)*SCALE-float(arms.kick)*weight}

static func draw_limb(canvas: CanvasItem, texture: Texture2D, part: int, a: Vector2, b: Vector2, facing: float, tint: Color) -> void:
	var source_length: float = SHOULDER_REAR.distance_to(SOURCE_ELBOW) if part==0 else SOURCE_ELBOW.distance_to(SOURCE_HAND)
	var stretch: float = a.distance_to(b)/(source_length*SCALE)
	canvas.draw_set_transform(Vector2(a.x*facing,a.y),(b-a).angle()*facing,Vector2(facing*stretch,1))
	canvas.draw_texture_rect_region(texture,Rect2(-PART_ORIGIN*SCALE,CELL*SCALE),Rect2(Vector2(part*256,0),CELL),tint)
