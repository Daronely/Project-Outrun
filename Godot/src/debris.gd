extends RefCounted

static func body(world,pose,size,weight,velocity,life=9.):
	var r=RigidBody3D.new()
	r.process_mode=Node.PROCESS_MODE_PAUSABLE
	r.mass=weight
	r.collision_layer=16
	r.collision_mask=1
	r.continuous_cd=true
	var hit=CollisionShape3D.new()
	hit.shape=BoxShape3D.new()
	hit.shape.size=size
	r.add_child(hit)
	world.add_child(r)
	r.global_transform=pose
	r.linear_velocity=velocity
	r.angular_velocity=Vector3(randf_range(-4,4),randf_range(-2,2),randf_range(-4,4))
	if life>0:world.get_tree().create_timer(life,false).timeout.connect(r.queue_free)
	return r

static func block(r,pose,col):
	var m=MeshInstance3D.new()
	m.mesh=BoxMesh.new()
	m.material_override=StandardMaterial3D.new()
	m.material_override.albedo_color=col
	r.add_child(m)
	m.global_transform=pose
