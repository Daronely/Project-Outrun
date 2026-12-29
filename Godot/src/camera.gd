extends Camera3D
const MODES=["Smooth","Balanced","Sport"]
var response=1
var sway=0.
var roll=0.
var car
var inside=false
var orbit=0.
var pitch=0.
var previous=false
var wait=0.
var yaw=0.
var cut=true
var dist=5.45
var cockpit_fov=74.
var head=Vector3.ZERO
var ray=PhysicsRayQueryParameters3D.new()

func _ready():
	near=.045
	far=980
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	ray.collision_mask=1

func turn(v):
	orbit-=v.x
	pitch=clampf(pitch-v.y,-.32,.42)
	if inside: orbit=clampf(orbit,-2.62,2.62)
	wait=1.25

func reset():
	cut=true
	orbit=0
	pitch=0
	head=Vector3.ZERO
	sway=0.
	roll=0.

func follow(dt,behind):
	var stick=Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
	if stick.length()>.14:turn(stick*dt*2.7)
	wait-=dt
	if wait<0:
		orbit=lerp_angle(orbit,0,1-exp(-5*dt))
		pitch=lerpf(pitch,0,1-exp(-5*dt))
	var t=car.get_global_transform_interpolated()
	var u=t.origin
	var a=car.accel.limit_length(16)
	var k=clampf(car.kmh/230,0,1)
	var jolt=sin(Time.get_ticks_msec()*.061)*(.003*k+.036*car.shock)
	car.shell.cockpit(inside and not behind)
	set_cull_mask_value(3,not car.shell.interior)
	if behind!=previous:cut=true
	previous=behind
	if inside and not behind:
		head=head.lerp(-a*.0024,1-exp(-10*dt))
		global_position=t*((Vector3(0,1.06,.14) if car.bike else Vector3(-.386,.654,.199))+head+Vector3.UP*jolt*.5)
		var heading=Basis.looking_at(-t.basis.z) if absf(t.basis.z.y)<.98 else t.basis
		global_basis=t.basis.orthonormalized().slerp(heading,.36)*Basis(Vector3.UP,orbit)*Basis(Vector3.RIGHT,pitch-(.323 if car.bike else .206))
		fov=cockpit_fov
		return
	var f=-t.basis.z
	# Use chassis heading and bounded road-relative slip, never keyboard steer.
	var facing=atan2(-f.x,-f.z) if f.length_squared()-f.y*f.y>.04 else yaw
	var velocity=car.linear_velocity
	var slip=wrapf(atan2(-velocity.x,-velocity.z)-facing,-PI,PI)
	var goal=facing+clampf(slip,-.48,.48)*.26*smoothstep(4,17,car.speed)
	var rate= [4.5,6.0,8.5][response]
	var error=wrapf(goal-yaw,-PI,PI)
	yaw=goal if cut else yaw+clampf(error*(1-exp(-rate*dt)),-2.8*dt,2.8*dt)
	sway=lerpf(sway,clampf(-a.x*.019,-.2,.2),1-exp(-5*dt))
	roll=lerpf(roll,clampf(t.basis.x.y*.22-a.x*.0018,-.049,.049),1-exp(-4*dt))
	var rot=Basis(Vector3.UP,yaw+orbit+(PI if behind else 0.))*Basis(Vector3.RIGHT,pitch)
	var anchor=u+Vector3.UP*.54
	var target=6.05+k*1.52-a.z*.034
	ray.from=anchor
	ray.to=anchor+rot*Vector3(sway,1.37,target+.42)
	var obstacle=get_world_3d().direct_space_state.intersect_ray(ray)
	if obstacle:
		target=minf(target,maxf(.53,anchor.distance_to(obstacle.position)-.46))
	dist=target if cut or target<dist else lerpf(dist,target,1-exp(-4.2*dt))
	var pos=anchor+rot*Vector3(sway,1.64*minf(1,dist/4.),dist)+Vector3.UP*jolt
	global_position=pos if cut or obstacle else global_position.lerp(pos,1-exp(-23*dt))
	var aim=anchor+rot*Vector3(-sway*.46,.03,-2.38-k*1.35)
	look_at(aim)
	rotate_object_local(Vector3.BACK,roll)
	fov=lerpf(fov,62+18*smoothstep(0,1,k)+minf(absf(sway)*11,2.),1-exp(-6*dt))
	cut=false
