extends CharacterBody3D
var yaw=0.
var pitch=0.
var first=false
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
	for i in avatar.multimesh.instance_count:avatar.multimesh.set_instance_color(i,get_parent().traffic.crowd.catalog[2][i])
	park()

func park():
	roll=0.
	entry=0.
	boarding=false
	crouch=false
	hide()
	capsule.set_deferred("disabled",true)
	velocity=Vector3.ZERO

func exit_car(car):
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

func board(car):
	if roll>0 or car.kmh>4 or boarding:return
	exit_side=signf(car.to_local(position).x)
	car.shell.open_door(exit_side)
	boarding=true
	entry=.66

func tumble(v):
	velocity=v.limit_length(26)
	velocity.y=1.7
	roll=1.45+minf(1.,v.length()*.041)
	entry=0.
	bounce=.09
	hurt=v.length()>7
	if hurt:avatar.multimesh.set_instance_color(0,Color("713036"))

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
	entry=maxf(0,entry-dt)
	if boarding and entry<=0:
		park()
		return
	var dir=Basis(Vector3.UP,yaw)*Vector3(axis.x,0,axis.y).limit_length(1)
	if roll<=0 and not boarding and (dir.length_squared()>.01 or first):
		rotation.y=lerp_angle(rotation.y,yaw if first else atan2(-dir.x,-dir.z),1.-exp(-dt*14))
	var sprint=Input.is_physical_key_pressed(KEY_SHIFT)
	var low=crouch or Input.is_physical_key_pressed(KEY_CTRL)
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
		if boarding or entry>.24:pace=0.
		velocity.x=move_toward(velocity.x,dir.x*pace,dt*29.)
		velocity.z=move_toward(velocity.z,dir.z*pace,dt*29.)
		if jump and landed and not low:
			velocity.y=5.86
			bounce=.055
	jump=false
	velocity.y-=dt*18.
	if landed and roll<=0 and velocity.y<=0:step_curb(dt)
	var prior=velocity
	move_and_slide()
	if not landed and is_on_floor():bounce=.078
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
	var boarding_mix=smoothstep(.15,.64,.66-entry if boarding else entry)
	pose.origin.x=-exit_side*boarding_mix*1.27
	pose.origin.y=.35*lean
	pose.basis=Basis(Vector3.RIGHT,-lean*PI*.5)*Basis(Vector3.UP,roll*6.*lean)
	pose.basis=pose.basis.scaled_local(Vector3(1.,1.-.36*blend-.25*boarding_mix,1.))
	var stride=sin(gait)*minf(1.,speed_blend*.68)
	var air=not is_on_floor() and roll==0
	crowd.pose_person(0,pose,2,19 if speed_blend>3. else 1,stride,gait,avatar.multimesh,air)
	if first and roll<=0:
		for i in [0,1,2,9,10,11,12,13,14,21,22,23]:
			avatar.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),Vector3.ZERO))

func follow(cam):
	cam.set_cull_mask_value(3,true)
	avatar.visible=true
	var bob=sin(gait*2)*minf(.042,speed_blend*.008)
	var head=get_global_transform_interpolated().origin+Vector3.UP*(1.63-.59*blend+bob-bounce-.73*smoothstep(0,.5,roll))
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
