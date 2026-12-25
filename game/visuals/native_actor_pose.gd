extends RefCounted
## Uma única receita de juntas, em pixels de autoria2×, para atlas e rig em runtime.
const RUN_X: Array[int] = [17, 11, 1, -10, -17, -9, 4, 14]
const RUN_Y: Array[int] = [0, 0, -1, -4, -10, -14, -10, -4]
const RUN_KNEE: Array[int] = [11, 10, 6, 0, -5, -10, -2, 8]
const WALK_X: Array[int] = [13, 8, 1, -7, -13, -8, 0, 9]
const WALK_Y: Array[int] = [0, 0, 0, -1, -3, -6, -5, -2]
const WALK_KNEE: Array[int] = [9, 8, 5, 0, -5, -6, 0, 7]

static func describe(kind: String, frame: int) -> Dictionary:
	var large: bool = kind.begins_with("chacal")
	var hero: bool = kind == "spectre"
	var walking: bool = frame >= 32 and frame <= 39
	var stride: int = frame - 32 if walking else (frame - 4 if frame >= 4 and frame <= 11 else -1)
	var crouched: bool = frame >= 12 and frame <= 16
	var dodge: bool = frame >= 22 and frame <= 25
	var hip := Vector2(0, -23 if not large else -29)
	var lean: float = 0.0
	var bob: float = -1.0 if frame in [2, 3] else 0.0
	var front := Vector2(6, 0)
	var rear := Vector2(-7, 0)
	var front_knee: float = 2.0
	var rear_knee: float = -3.0
	if stride >= 0:
		var xs: Array[int] = WALK_X if walking else RUN_X
		var ys: Array[int] = WALK_Y if walking else RUN_Y
		var knees: Array[int] = WALK_KNEE if walking else RUN_KNEE
		bob = (-1.0 if walking else -3.0) if stride in [1, 2, 5, 6] else 0.0
		lean = (2.0 if walking else 7.0) + (1.0 if stride in [1, 5] else 0.0)
		front = Vector2(xs[stride], ys[stride])
		rear = Vector2(xs[(stride + 4) % 8], ys[(stride + 4) % 8])
		front_knee = knees[stride]
		rear_knee = knees[(stride + 4) % 8] - 2
	if hero and frame in [0, 1, 2, 3, 29, 30, 31]:
		lean = 2
		bob += 2
		front = Vector2(10, 0)
		rear = Vector2(-10, 0)
		front_knee = 7
		rear_knee = -6
	if hero and frame == 30:
		lean += 1
		bob += 1
	if crouched:
		hip.y = -12 if not large else -18
		lean = 5
		front = Vector2(12, 0)
		rear = Vector2(-11, 0)
		front_knee = 13
		rear_knee = -6
		if frame >= 13:
			var crawl: int = (frame - 13) * 2
			front.x = WALK_X[crawl]
			rear.x = WALK_X[(crawl + 4) % 8]
			front_knee = front.x * 0.5 + 5
			rear_knee = rear.x * 0.5 - 2
	if frame in [17, 18, 19]:
		match frame:
			17:
				front = Vector2(12, -14); rear = Vector2(-12, -6)
				front_knee = 11; rear_knee = -10
			18:
				front = Vector2(9, -6); rear = Vector2(-11, -12)
				front_knee = 12; rear_knee = -10
			19:
				front = Vector2(6, 0); rear = Vector2(-7, -8)
				front_knee = 4; rear_knee = -8
		lean = 4 if frame != 19 else 0
	if frame in [20, 21]:
		bob = 6 if frame == 20 else 2
		front.x = 12; rear.x = -11
		front_knee = 9; rear_knee = -8
		lean = 3
	if dodge:
		var rise: float = 10.0 if frame == 25 else 0.0
		hip.y = (-22 if large else -12) - rise * 0.5
		lean = 18 if frame in [23, 24] else (10 if frame == 22 else 5)
		front = Vector2(18, 0); rear = Vector2(-15, -4)
		front_knee = 9; rear_knee = -14
	if frame == 26:
		lean = -5; bob = 2
	if large:
		front.x *= 1.3; rear.x *= 1.3
		front_knee *= 1.3; rear_knee *= 1.3
	hip += Vector2(lean * 0.35, bob)
	var torso_top: float = hip.y - (26.0 if large else 22.0)
	if crouched: torso_top = hip.y - (20.0 if large else 14.0)
	elif dodge: torso_top = hip.y - (24.0 if large else 18.0)
	var head := Vector2(lean + (1.0 if hero else 0.0), torso_top - (18.0 if not large else 20.0))
	if dodge and frame in [23, 24]: head.x = lean - (2 if not large else 0)
	return {"large": large, "hero": hero, "walking": walking, "stride": stride, "crouched": crouched, "dodge": dodge,
		"hip": hip, "lean": lean, "front": front, "rear": rear, "front_knee": front_knee, "rear_knee": rear_knee,
		"torso_top": torso_top, "head": head, "shoulder": Vector2(lean - 2.0, torso_top + 8.0)}
