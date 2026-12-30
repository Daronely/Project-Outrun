extends CharacterBody3D
var yaw=0.
var pitch=0.
var first=false
var look=[2,1,1,2,2,0]
const OPTIONS=["Face","Build","Height","Skin","Jacket","Hair"]
const SIZES=[5,4,4,5,10,6]
var colors=[]
func customize():
	var crew=get_parent().traffic.crowd
	colors=crew.catalog[look[4]].duplicate()
	for j in [1,16,17]:colors[j]=crew.catalog[look[3]][1]
	for j in [2,9,22]:colors[j]=crew.catalog[look[5]][2]
	for i in colors.size():avatar.multimesh.set_instance_color(i,colors[i])
	avatar.scale=Vector3(.88+.08*look[1],.94+.04*look[2],.91+.06*look[1])
var gait=0.
var avatar=MultiMeshInstance3D.new()
var capsule=CollisionShape3D.new()

func _ready():
	process_mode=Node.PROCESS_MODE_PAUSABLE
	collision_layer=8
	collision_mask=23
	capsule.shape=CapsuleShape3D.new()
	capsule.shape.radius=.31
	capsule.shape.height=1.8
	capsule.position.y=.9
	add_child(capsule)
	floor_snap_length=.28
	add_child(avatar)
	avatar.multimesh=MultiMesh.new()
	avatar.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	avatar.multimesh.use_colors=true
	avatar.multimesh.mesh=get_parent().traffic.crowd.batch.multimesh.mesh
	avatar.multimesh.instance_count=get_parent().traffic.crowd.PARTS
	customize()
	park()

func end_fall():
	if is_instance_valid(trunk):trunk.get_parent().queue_free()
	trunk=null
	avatar.show()

var kmh:float:
	get:return velocity.length()*3.6
var speed:float:
	get:return velocity.length()
var stunned=0.
var threat_timer=0.
func park():
	stunned=0.
	armed=false
	end_fall()
	cancel_approach()
	strike=0.
	hurt=false
	roll=0.
	entry=0.
	boarding=false
	crouch=false
	hide()
	capsule.set_deferred("disabled",true)
	velocity=Vector3.ZERO

func exit_car(car):
	first=get_parent().rig.inside
	customize()
	if car.basis.y.y<.45:return false
	var space=get_world_3d().direct_space_state
	for side in [-1,1]:
		var door=car.position+car.basis.x*side*1.72
		var floor_hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(door+Vector3.UP*.5,door-Vector3.UP*2,1))
		if not floor_hit or floor_hit.normal.y<.78:continue
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(car.position,door,1)):continue
		var query=PhysicsShapeQueryParameters3D.new()
		query.shape=capsule.shape
		query.transform=Transform3D(Basis.IDENTITY,floor_hit.position+Vector3.UP*.95)
		query.collision_mask=23
		if space.intersect_shape(query,1):continue
		position=floor_hit.position+Vector3.UP*.05
		yaw=car.rotation.y
		pitch=0
		rotation.y=yaw
		car.hand=car.kmh<3
		car.brake=1. if car.hand else 0.
		car.gas=0
		car.steer=0
		car.pedal=false
		car.shell.cockpit(false)
		car.shell.open_door(side)
		entry=.66
		exit_side=side
		if car.linear_velocity.length()>2.:tumble(car.linear_velocity+car.basis.x*side*1.6)
		show()
		capsule.set_deferred("disabled",false)
		reset_physics_interpolation()
		return true
	return false

func turn(delta):
	yaw-=delta.x*.002
	pitch=clampf(pitch-delta.y*.002,-1.15,.85)

var roll=0.
var entry=0.
var exit_side=-1
var boarding=false
var crouch=false
var jump=false
var bounce=0.
var blend=0.
var motion=0.
var trail_time=0.
var hurt=false
var speed_blend=0.

var approach=null
var armed=false
var strike=0.
var trunk=null

func nearest_ride():
	var game=get_parent()
	var best=4.6
	var ride=null
	if game.car.kmh<4 and game.car.basis.y.y>.75:
		best=minf(best,position.distance_to(game.car.position))
		if best<4.6:ride=game.car
	for c in game.traffic.fleet:
		if not c.active or c.wreck>0 or c.speed>1 :continue
		var distance=position.distance_to(c.node.position)
		if distance<best:
			best=distance
			ride=c
	return ride

func cancel_approach():
	if approach is Dictionary:approach.reserved=false
	approach=null

func board(car):
	if stunned>0 or roll>0 or boarding or entry>0 or not is_on_floor():return
	cancel_approach()
	approach=nearest_ride()
	if approach==null:return
	var target=car if approach is Node3D else approach.node
	if approach is Dictionary:
		approach.reserved=true
		if approach.model>=30 and not approach.empty:get_parent().traffic.dismount(approach)
		approach.speed=0.
	exit_side=1 if target.to_local(position).x>0 else -1
	timeout=6.
	crouch=false

var timeout=0.
func toward_door(car,dt):
	timeout-=dt
	if timeout<=0 or (approach is Dictionary and (not is_instance_valid(approach.node) or not approach.active or approach.wreck>0)) or (approach is Node3D and car.kmh>4):
		cancel_approach()
		return Vector3.ZERO
	var target=car if approach is Node3D else approach.node
	var bike=car.bike if approach is Node3D else approach.model>=30
	var local=target.to_local(position)
	var side=exit_side*(.95 if bike else maxf(1.72,target.get_child(0).shape.size.x*.5+.58 if target==car else target.get_child(3).shape.size.x*.5+.65))
	var id=car.borrowed if approach is Node3D else approach.model
	var along=.14
	if id>=0 and not bike:
		var spec=get_parent().traffic.models.SPECS[id]
		along=spec[7]*spec[3]+.45
	var goal=Vector3(side,local.y,along)
	if absf(local.x)<absf(side)-.09 and absf(local.z)>1.05:goal.z=local.z
	var step=target.basis*(goal-local)
	step.y=0.
	if step.length()>.12:return step.normalized()
	var from=position+Vector3.UP
	var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,target.position+Vector3.UP*.43,23))
	if hit and hit.collider!=target:
		cancel_approach()
		return Vector3.ZERO
	var broken_window=false
	if approach is Dictionary:
		var c=approach
		broken_window=c.get("broken",false)
		c.active=false
		c.node.hide()
		c.node.collision_layer=0
		if c.bar:
			get_parent().traffic.police.escalate(2)
			get_parent().traffic.police.recovery_grace=4.
		car.choose_vehicle(0,c.model)
		car.spawn(target.position,target.rotation.y)
		car.box.running=false
		car.hand=true
		car.brake=1.
	cancel_approach()
	rotation.y=car.rotation.y
	if car.bike:car.shell.cockpit(true);car.shell.instrument.hide()
	else:
		if car.borrowed>=0 and broken_window:car.shell.glass.hide()
		car.shell.open_door(exit_side)
	boarding=true
	entry=.66
	return Vector3.ZERO

func attack(cam):
	if stunned>0 or entry>0 or strike>0 or roll>0 or boarding or approach!=null:return
	strike=.34 if armed else .46
	var crowd=get_parent().traffic.crowd
	var start=position+Vector3.UP*(1.36-.49*blend)
	var aim=-cam.global_basis.z
	if armed and not first:
		var sight=cam.global_position+aim*40.
		var stop=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position,sight,23))
		aim=((stop.position if stop else sight)-start).normalized()
	var reach=64. if armed else 1.65
	# Aim from the camera, with a second visibility check at the hand.
	if armed and first and cam.global_position.distance_to(position)<2.2:start=cam.global_position
	var best=-1
	var bone=0
	var ray=PhysicsRayQueryParameters3D.create(start,start+aim*reach,23)
	var wall=get_world_3d().direct_space_state.intersect_ray(ray)
	if wall:reach=start.distance_to(wall.position)
	for i in crowd.people.size():
		var p=crowd.people[i]
		if p[7]>crowd.clock:continue
		var delta=p[8]+Vector3.UP-start
		var along=delta.dot(aim)
		if along<0 or along>reach:continue
		var miss=delta-aim*along
		if absf(miss.y)>.92 or Vector2(miss.x,miss.z).length()>(.4 if armed else .72):continue
		if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start,start+delta,23)):continue
		best=i
		bone=1 if miss.y<-.42 else (5 if miss.y>.32 else 0)
		reach=along
	get_parent().audio.effect(3 if armed else 2)
	if armed and get_parent().traffic.police.hit_officer(start,aim,reach):pass
	elif best>=0:crowd.fall(best,aim*(9 if armed else 4),Vector3.ZERO,bone)
	elif armed and wall:get_parent().traffic.bullet(wall,aim)
	if armed:
		crowd.alarm(position,48.)
		get_parent().traffic.police.gunshot(position)

func tumble(v):
	cancel_approach()
	boarding=false
	velocity=v.limit_length(26)
	velocity.y=1.7
	roll=1.45+minf(1.,v.length()*.041)
	entry=0.
	bounce=.09
	hurt=v.length()>7
	if hurt:
		avatar.multimesh.set_instance_color(0,Color("713036"))
		trunk=get_parent().traffic.crowd.player_fall(self,v)
		avatar.hide()

func stain():
	get_parent().traffic.crowd.ground_mark(position,.105)

func step_curb(dt):
	var motion_xz=Vector3(velocity.x,0,velocity.z)*dt
	if motion_xz.length_squared()<.000001:return
	var high=global_transform.translated(Vector3.UP*.21)
	if test_move(global_transform,Vector3.UP*.21) or test_move(high,motion_xz):return
	var foot=position+motion_xz.normalized()*.342
	var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.205,foot-Vector3.UP*.04,1))
	if hit and hit.normal.y>.94 and hit.position.y>position.y+.035:
		position.y=hit.position.y+.003

func walk(dt,axis):
	stunned=maxf(0,stunned-dt)
	if stunned>0:
		axis=Vector2.ZERO
		jump=false
		armed=false
	threat_timer-=dt
	if armed and threat_timer<=0:
		get_parent().traffic.crowd.alarm(position,14.,-get_parent().rig.global_basis.z)
		threat_timer=.24
	if is_instance_valid(trunk):
		roll=maxf(.01,roll-dt)
		var floor_hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(trunk.position+Vector3.UP*.1,trunk.position-Vector3.UP*2.,1))
		position=trunk.position-Vector3.UP*.3
		velocity=Vector3.ZERO
		if roll>.44 or not floor_hit:
			if position.y< -4:get_parent().recover()
			return
		position=floor_hit.position+Vector3.UP*.025
		stain()
		end_fall()
	entry=maxf(0,entry-dt)
	if boarding and entry<=0:
		get_parent().rig.inside=first
		park()
		return
	var dir=Basis(Vector3.UP,yaw)*Vector3(axis.x,0,axis.y).limit_length(1)
	if roll<=0 and not boarding and (dir.length_squared()>.01 or first or armed or strike>0):
		rotation.y=lerp_angle(rotation.y,yaw if first or armed or strike>0 else atan2(-dir.x,-dir.z),1.-exp(-dt*14))
	strike=maxf(0,strike-dt)
	var routing=approach!=null
	if routing:
		if axis.length_squared()>.1:cancel_approach()
		else:dir=toward_door(get_parent().car,dt)
	var sprint=Input.is_physical_key_pressed(KEY_SHIFT)
	if sprint:crouch=false
	var low=not sprint and (crouch or Input.is_physical_key_pressed(KEY_CTRL))
	var height=1.14 if low or roll>.32 else 1.8
	if height>capsule.shape.height:
		var head=position+Vector3.UP
		if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(head,head+Vector3.UP*.84,23)):
			height=1.14
			low=true
	capsule.shape.height=height
	capsule.position.y=height*.5
	blend=move_toward(blend,1. if low else 0.,dt*5.2)
	bounce=move_toward(bounce,0.,dt*.38)
	var landed=is_on_floor()
	if roll>0:
		roll=maxf(0,roll-dt)
		var slide=Vector3(velocity.x,0,velocity.z).move_toward(Vector3.ZERO,dt*(12. if landed else 1.))
		velocity.x=slide.x
		velocity.z=slide.z
		trail_time-=dt
		if landed and hurt and trail_time<=0 and slide.length()>1.4:
			trail_time=.135
			stain()
	else:
		var pace=.92 if low else (5.7 if sprint else 1.65)
		if routing:pace=2.2
		if boarding or entry>.24:
			pace=0.
			velocity.x=0.
			velocity.z=0.
		velocity.x=move_toward(velocity.x,dir.x*pace,dt*29.)
		velocity.z=move_toward(velocity.z,dir.z*pace,dt*29.)
		if jump and landed and not low and not boarding and not routing:
			velocity.y=5.86
			bounce=.055
	jump=false
	velocity.y-=dt*18.
	if landed and roll<=0 and velocity.y<=0:step_curb(dt)
	var prior=velocity
	move_and_slide()
	if not landed and is_on_floor():
		bounce=.078
		if prior.y< -10 and roll<=0:tumble(prior)
	if is_on_wall() and -prior.dot(get_wall_normal())>8. and roll<=0:
		tumble(get_wall_normal()*2.)
		hurt=true
		avatar.multimesh.set_instance_color(0,Color("713036"))
		stain()
	for i in get_slide_collision_count():
		var hit=get_slide_collision(i)
		if roll<=0 and hit.get_collider_velocity().dot(hit.get_normal())>4:
			tumble(hit.get_collider_velocity()*.55+hit.get_normal()*2.)
	var speed=Vector2(velocity.x,velocity.z).length()
	speed_blend=lerpf(speed_blend,speed,1.-exp(-12*dt))
	gait+=dt*minf(11.,speed_blend*3.86)
	var crowd=get_parent().traffic.crowd
	var lean=smoothstep(0,.47,roll)
	var pose=Transform3D.IDENTITY
	var boarding_mix=smoothstep(.10,.61,.66-entry if boarding else entry)
	pose.origin.x=-exit_side*boarding_mix*(.94 if get_parent().car.bike else 1.27)
	pose.origin.y=.35*lean+.24*boarding_mix+.12*sin(PI*boarding_mix)
	pose.basis=Basis(Vector3.RIGHT,lean*(-PI*.5+TAU*smoothstep(.52,1.66,roll)))*Basis(Vector3.UP,.27*sin(roll*5.)*lean)
	pose.basis=pose.basis.scaled_local(Vector3(1.,1.-.25*boarding_mix,1.))
	var stride=sin(gait)*minf(1.,speed_blend*.68)
	var air=not is_on_floor() or roll>.55
	crowd.pose_person(0,pose,look[0],19 if speed_blend>3. else 1,stride,gait,avatar.multimesh,air,maxf(blend,boarding_mix*.86))
	if (armed or strike>0) and roll<=0 and not boarding:
		var extension=(.49 if first else .64) if armed else .34+.34*sin(PI*strike/.46)
		var rot=Basis(Vector3.UP,yaw-rotation.y)*Basis(Vector3.RIGHT,pitch)
		var shoulder=Vector3(.176,1.39-.56*blend,0)
		if first:
			shoulder=Vector3(0,1.60-.59*blend,-.21)+rot*Vector3(.148,-.17,0)
			shoulder.x/=avatar.scale.x
		var fist=shoulder+rot*Vector3(0,.03,-extension)
		for j in [4,27,17]:
			var length=.12 if j==17 else extension*.51
			var fraction=1. if j==17 else (.25 if j==4 else .75)
			avatar.multimesh.set_instance_transform(j,Transform3D(rot.scaled_local(Vector3(.11,.12,length)),shoulder.lerp(fist,fraction)))
		for j in [18,19]:
			var size=Vector3(.062,.079,.26) if j==18 else Vector3(.052,.15,.062)
			var at=fist+rot*(Vector3(0,.083,-.075) if j==18 else Vector3(0,.02,0))
			avatar.multimesh.set_instance_transform(j,Transform3D(rot.scaled_local(size if armed else Vector3.ZERO),at))
			avatar.multimesh.set_instance_color(j,Color("282b30"))
	if first and roll<=0:
		for i in [0,1,2,9,10,11,12,13,14,21,22,23]:
			avatar.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),Vector3.ZERO))

func follow(cam):
	cam.set_cull_mask_value(3,true)
	avatar.visible=not is_instance_valid(trunk)
	var bob=sin(gait*2)*minf(.042,speed_blend*.008)
	var head=get_global_transform_interpolated().origin+Vector3.UP*((1.63-.59*blend)*avatar.scale.y+bob-bounce-.73*smoothstep(0,.5,roll))
	var rot=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
	cam.fov=lerpf(cam.fov,(74. if first else 66.)+minf(6,speed_blend),.16)
	var pos=head-Basis(Vector3.UP,yaw).z*.21
	if entry>0 and not first:
		var factor=smoothstep(.04,.65,.66-entry if boarding else entry)
		head.y-=.33*factor
		head-=basis.x*exit_side*factor*.85
	if not first or roll>0:
		var offset=rot*Vector3(.34,.52,3.54)
		var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(head,head+offset,23))
		pos=head+offset if not hit else hit.position+hit.normal*.18
	if entry>0:
		var t=smoothstep(.02,.66,.66-entry if boarding else entry)
		var car=get_parent().car
		var anchor=car.get_global_transform_interpolated()
		pos=pos.lerp(anchor*Vector3(-.386,.65,.19) if first else anchor*Vector3(0,2.1,6.1),t)
		rot=rot.slerp(anchor.basis.orthonormalized()*Basis(Vector3.RIGHT,-.21),t)
	cam.global_transform=Transform3D(rot,pos)
