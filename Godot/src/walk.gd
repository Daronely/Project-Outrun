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
	collision_mask=7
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
	avatar.multimesh.instance_count=24
	for i in 24:avatar.multimesh.set_instance_color(i,get_parent().traffic.crowd.catalog[2][i])
	park()

func park():
	hide()
	capsule.set_deferred("disabled",true)
	velocity=Vector3.ZERO

func exit_car(car):
	if car.linear_velocity.length()>.8 or car.basis.y.y<.8:return false
	var space=get_world_3d().direct_space_state
	for side in [-1,1]:
		var door=car.position+car.basis.x*side*1.72
		var floor_hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(door+Vector3.UP*.5,door-Vector3.UP*2,1))
		if not floor_hit or floor_hit.normal.y<.78:continue
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(car.position,door,1)):continue
		var query=PhysicsShapeQueryParameters3D.new()
		query.shape=capsule.shape
		query.transform=Transform3D(Basis.IDENTITY,floor_hit.position+Vector3.UP*.95)
		query.collision_mask=7
		if space.intersect_shape(query,1):continue
		position=floor_hit.position+Vector3.UP*.05
		yaw=car.rotation.y
		pitch=0
		rotation.y=yaw
		car.hand=true
		car.brake=1.
		car.gas=0
		car.steer=0
		car.pedal=false
		car.shell.cockpit(false)
		show()
		capsule.set_deferred("disabled",false)
		reset_physics_interpolation()
		return true
	return false

func turn(delta):
	yaw-=delta.x*.002
	pitch=clampf(pitch-delta.y*.002,-1.15,.85)

func walk(dt,axis):
	rotation.y=yaw
	var dir=basis*Vector3(axis.x,0,axis.y).limit_length(1)
	velocity.x=dir.x*1.65
	velocity.z=dir.z*1.65
	velocity.y-=dt*18.
	move_and_slide()
	gait+=dt*dir.length()*6.2
	var crowd=get_parent().traffic.crowd
	crowd.pose_person(0,Transform3D.IDENTITY,2,1,sin(gait)*dir.length(),gait,avatar.multimesh)

func follow(cam):
	avatar.visible=not first
	var head=get_global_transform_interpolated().origin+Vector3.UP*1.63
	var rot=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
	cam.fov=74 if first else 66
	var pos=head
	if not first:
		var offset=rot*Vector3(.34,.52,3.54)
		var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(head,head+offset,7))
		pos=head+offset if not hit else hit.position+hit.normal*.18
	cam.global_transform=Transform3D(rot,pos)
