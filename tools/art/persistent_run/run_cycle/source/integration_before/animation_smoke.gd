extends SceneTree
## Visual state must remain finite through frame spikes, recoil, reversals and a new life.
const Motion = preload("res://game/visuals/secondary_motion.gd")
const NativePose = preload("res://game/visuals/native_actor_pose.gd")
const Hero = preload("res://game/visuals/reference_hero.gd")
const Run = preload("res://game/visuals/reference_run.gd")
func _initialize() -> void:
	var actor := Node2D.new()
	root.add_child(actor)
	var pose: Dictionary = {"state":"run", "animation_time":0.0, "cycle":0.0, "movement_speed":220.0,
		"velocity":Vector2(220,0), "facing":1.0, "recoil":0.0}
	var largest: float = 0.0
	for tick: int in range(900):
		pose.animation_time = tick / 60.0
		pose.cycle = fposmod(tick / 20.0, 1.0)
		pose.velocity = Vector2(220 if tick % 60 < 30 else -220, 0)
		pose.recoil = 1.0 if tick % 8 == 0 else 0.0
		pose.state = "land" if tick % 45 == 0 else "run"
		var sampled: Dictionary = Motion.sample(actor,pose)
		for value: Variant in sampled.values():
			assert(is_finite(float(value)), "Visual spring diverged")
			largest = maxf(largest,absf(float(value)))
	assert(largest < 20.0, "Visual displacement exceeded the silhouette budget")
	pose.animation_time = 0.0
	pose.velocity = Vector2.ZERO
	pose.movement_speed = 0.0
	pose.state = "idle"
	pose.recoil = 0.0
	var reset: Dictionary = Motion.sample(actor,pose)
	assert(absf(float(reset.hair)) < 1.0, "A new life retained the old hair momentum")
	for kind: String in ["recruit","scout","chacal"]:
		for frame: int in range(40):
			var joints: Dictionary = NativePose.describe(kind,frame)
			assert((joints.head as Vector2).is_finite())
			assert((joints.shoulder as Vector2).is_finite())
			assert((joints.front as Vector2).y <= 0.0, "Authored feet passed through the floor")
	# The imported cycle is thirty complete poses, at the user-authorized30 FPS
	# at normal movement speed. Phase boundaries must not round into the next
	# pose or skip the final frame before the loop wraps.
	assert(Run.FRAMES==30)
	assert(is_equal_approx(150.0/Run.STRIDE*Run.FRAMES,30.0), "Imported run cadence differs from the authorized30FPS")
	for index: int in range(Run.FRAMES):
		assert(Run.frame({"cycle":float(index)/Run.FRAMES})==index, "Run pose order changed")
		assert(Run.frame({"cycle":float(index)/Run.FRAMES+(1.0/Run.FRAMES)-0.000001})==index, "Run frame advances before its interval ends")
	assert(Run.frame({"cycle":1.0})==0 and Run.frame({"cycle":-0.001})==Run.FRAMES-1, "Run loop/reverse phase does not wrap")
	var run_full := Image.new()
	var run_bodies := Image.new()
	var run_arms := Image.new()
	for entry: Array in [[run_full,"hero-run-reference.png"],[run_bodies,"hero-run-reference-body.png"],[run_arms,"hero-run-reference-arms.png"]]:
		var image: Image = entry[0]
		assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/reference/"+str(entry[1])))==OK)
		assert(image.get_size()==Vector2i(Run.COLUMNS,Run.ROWS)*256, "Imported run layers do not share the 6 by 5 cell grid")
	var body_hashes: Dictionary = {}
	var min_bottom: int = 256
	var max_bottom: int = 0
	for index: int in range(Run.FRAMES):
		var cell_at := Vector2i(index%Run.COLUMNS,index/Run.COLUMNS)*256
		var full: Image = run_full.get_region(Rect2i(cell_at,Vector2i(256,256)))
		var body: Image = run_bodies.get_region(Rect2i(cell_at,Vector2i(256,256)))
		var bounds: Rect2i = full.get_used_rect()
		assert(bounds.has_area(), "Imported run contains an empty frame")
		assert(bounds.end.y<=int(Run.ORIGIN.y)+1, "Imported run foot passes through its common floor anchor")
		min_bottom=mini(min_bottom,bounds.end.y)
		max_bottom=maxi(max_bottom,bounds.end.y)
		body_hashes[hash(body.get_data())]=true
		var data: Dictionary = Run.frame_data(index)
		var tip := Vector2i(Vector2(data.muzzle).floor())
		var found: bool = false
		for y: int in range(maxi(0,tip.y-2),mini(256,tip.y+3)):
			for x: int in range(maxi(0,tip.x-2),mini(256,tip.x+3)):
				var at: Vector2i = cell_at+Vector2i(x,y)
				if run_arms.get_pixelv(at).a>0.5:
					found=true
					assert(run_bodies.get_pixelv(at).a<0.01, "Imported run leaves a duplicate barrel attached to the body")
		assert(found, "Imported arm layer lost its audited barrel endpoint")
		# The upper rail sits above the muzzle in the new supplied art. It
		# must leave the torso with the arm, including its antialiased edge.
		for y: int in range(maxi(0,tip.y-14),mini(256,tip.y+3)):
			for x: int in range(maxi(0,tip.x-2),mini(256,tip.x+3)):
				var at: Vector2i = cell_at+Vector2i(x,y)
				if run_full.get_pixelv(at).a>0.05:
					assert(run_bodies.get_pixelv(at).a<0.01, "Original upper rail remained fixed on the running torso")

		# Pivots belong to each complete body pose, not to an old global
		# shoulder. Raising/reloading may move the arm around this attachment.
		for facing: float in [-1.0,1.0]:
			for weight: float in [0.0,0.5,1.0]:
				for action: String in ["neutral","reload"]:
					var moving: Dictionary = {"state":"run","cycle":float(index)/Run.FRAMES,"facing":facing,"aim":Vector2(facing,-1).normalized(),"fire_pose":weight,"action":action,"action_progress":0.6}
					var attachment: Dictionary = Run.layout(moving)
					assert(Vector2(attachment.pivot).is_equal_approx((Vector2(data.pivot)-Run.ORIGIN)*Run.SCALE), "Imported arm no longer attaches to its authored body pivot")
					assert(Vector2(attachment.arm_origin).is_finite())
					assert(is_finite(float(attachment.rotation)) and is_finite(float(attachment.angle)), "Imported arm rotation became non-finite")
	assert(body_hashes.size()==Run.FRAMES, "Run body reverted to one static bust or duplicate complete poses")
	assert(max_bottom-min_bottom>=3, "Per-frame floor alignment erased the supplied flight poses")
	# Physical muzzle must advance with the displayed extension at every aim
	# direction; recoil must pull both weapon types back by the same distance.
	for facing: float in [-1.0,1.0]:
		for direction: Vector2 in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2(1,-1).normalized()]:
			for state: String in ["idle","run","crouch"]:
				var weapon_pose: Dictionary = {"state":state,"facing":facing,"aim":direction,"weapon":"pistol","cycle":0.25,"recoil":0.0}
				var pistol: Dictionary = Hero.weapon_geometry(weapon_pose)
				weapon_pose.weapon = "shotgun"
				var shotgun: Dictionary = Hero.weapon_geometry(weapon_pose)
				assert((shotgun.origin as Vector2).is_equal_approx(pistol.origin), "Weapon attachment moved the hands")
				var muzzle_delta: Vector2 = shotgun.origin+shotgun.direction*shotgun.length-pistol.origin-pistol.direction*pistol.length
				assert(muzzle_delta.is_equal_approx(direction*Hero.SHOTGUN_EXTENSION*Hero.SCALE), "Shotgun muzzle is detached from its forward barrel")
				weapon_pose.recoil = 1.0
				var kicked: Dictionary = Hero.weapon_geometry(weapon_pose)
				assert(float(kicked.length) < float(shotgun.length), "Shotgun recoil failed to pull its muzzle back")
	# The cursor must stay on the gun's line while shoulders follow the body,
	# including reverse-facing motion and every imported frame.
	for sprint: bool in [false,true]:
		for index: int in range(Run.FRAMES):
			for facing: float in [-1.0,1.0]:
				var moving: Dictionary = {"state":"run","sprint":sprint,"cycle":float(index)/Run.FRAMES,"facing":facing,"weapon":"shotgun","aim":Vector2(facing,0)}
				var target := Vector2(facing*140,-100)
				moving.aim = Hero.aim_at(moving,target)
				var aimed: Dictionary = Hero.weapon_geometry(moving)
				assert((target-Vector2(aimed.origin)).normalized().is_equal_approx(aimed.direction), "Whole-body motion pulled the muzzle away from mouse aim")
	# Every accepted shot must use the tip of the transformed imported arm,
	# including facing reflection, recoil and the shotgun's forward extension.
	for index: int in range(Run.FRAMES):
		for facing: float in [-1.0,1.0]:
			for direction: Vector2 in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2(1,-1).normalized()]:
				for weapon: String in ["pistol","shotgun"]:
					var firing: Dictionary = {"state":"run","cycle":float(index)/Run.FRAMES,"facing":facing,"aim":direction,"fire_pose":1.0,"weapon":weapon,"recoil":0.75}
					var extension: float = Hero.SHOTGUN_EXTENSION if weapon=="shotgun" else 0.0
					var rendered_tip: Vector2 = Run.rendered_tip(firing,extension)
					rendered_tip.x*=facing
					var physical: Dictionary = Hero.weapon_geometry(firing)
					var physical_tip: Vector2 = physical.origin+physical.direction*physical.length
					assert(rendered_tip.is_equal_approx(physical_tip), "Running shot originated away from the imported visible barrel")
	# Regression for the source poses whose generic importer markers missed
	# the barrel by 15–19 source pixels. With horizontal aim the idle/crouch
	# physical muzzle must end at the audited source endpoint exactly.
	for state: String in ["idle","crouch","jump","apex","fall","land"]:
		var audited_pose: Dictionary = {"state":state,"facing":1.0,"aim":Vector2.RIGHT,"weapon":"pistol","cycle":0.0,"recoil":0.0}
		var geometry: Dictionary = Hero.weapon_geometry(audited_pose)
		var frame: int = Hero.frame_for_pose(audited_pose)
		# Y origin for airborne crops is read below from imported metadata so
		# adding padding does not invalidate an otherwise correct source tip.
		var metadata: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/reference/hero-poses.json"))
		var origin_values: Array = metadata.frames[frame].origin
		var source_origin := Vector2(float(origin_values[0]),float(origin_values[1]))
		var expected: Vector2 = (Hero.MUZZLES[frame]-source_origin)*Hero.SCALE+Hero.floor_shift(audited_pose)
		var endpoint: Vector2 = geometry.origin+geometry.direction*geometry.length
		assert(endpoint.is_equal_approx(expected), "Physical barrel missed the audited source tip in "+state)
		for facing: float in [-1.0,1.0]:
			for target: Vector2 in [Vector2(-120,-90),Vector2(130,-110),Vector2(5,-150),Vector2(30,90)]:
				audited_pose.facing = facing
				audited_pose.aim = Hero.aim_at(audited_pose,target)
				var aimed: Dictionary = Hero.weapon_geometry(audited_pose)
				assert((target-Vector2(aimed.origin)).normalized().is_equal_approx(aimed.direction), "Mouse aim missed cursor after pose-dependent barrel offset")
	# Airborne barrel tips must belong to the articulated arm rather than
	# leaving a fixed fragment on the torso when the weapon is aimed upward.
	var arms := Image.new()
	var bodies := Image.new()
	assert(arms.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/reference/hero-arms.png")) == OK)
	assert(bodies.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/reference/hero-bodies.png")) == OK)
	for frame: int in [16,17,18]:
		var tip := Vector2i(Hero.MUZZLES[frame].floor())
		var cell_at := Vector2i(frame % 8, frame / 8) * 256
		var found: bool = false
		for y: int in range(tip.y-1,tip.y+2):
			for x: int in range(tip.x-1,tip.x+2):
				var at := cell_at + Vector2i(x,y)
				if arms.get_pixelv(at).a > 0.5:
					found = true
					assert(bodies.get_pixelv(at).a < 0.01, "Airborne barrel fragment remained attached to the torso")
		assert(found, "Airborne arm mask lost the source barrel tip")
	actor.free()
	print("ANIMATION_SMOKE_OK springs_imported_run_phase_layers_attachment_and_physical_barrel")
	quit()
