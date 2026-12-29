extends RefCounted
# Per-machine steering lock, peak lateral acceleration, power and fork rate.
const TUNE=[
	[31,8.5,1.10,19500],[27,6.6,.89,16800],[34,5.9,.71,16200],
	[39,6.2,.60,15200],[33,7.8,.96,18400],[30,8.2,1.06,19700],
	[36,6.9,.76,16600],[28,6.5,.80,17900],[32,7.4,.95,18200],[35,7.6,.92,17300]]
var lean=0.
func step(c,dt,space):
	var spec=preload("res://src/models.gd").SPECS[c.borrowed]
	var tune=TUNE[c.borrowed-30]
	var forward=-c.basis.z.slide(Vector3.UP).normalized()
	var side=forward.cross(Vector3.UP)
	var wheelbase=spec[3]*(spec[12]-spec[11])
	var v=c.linear_velocity.dot(forward)
	var drive=c.box.step(dt,v,v/spec[10],c.gas,c.brake,c.pedal)
	c.rack=move_toward(c.rack,deg_to_rad(tune[0])*c.steer/(1.+v*v*.038),dt*1.6)
	var yaw=-clampf(v*tan(c.rack)/wheelbase,-tune[1]/maxf(5,absf(v)),tune[1]/maxf(5,absf(v)))
	lean=lerpf(lean,atan(yaw*v/9.81),1.-exp(-5.*dt))
	c.contact=0
	c.squeal=0.
	for i in 2:
		var arm=c.basis.z*spec[3]*spec[11+i]
		var mount=c.position+arm
		c.ray.from=mount+Vector3.UP*.13
		c.ray.to=mount-Vector3.UP*.68
		var h=space.intersect_ray(c.ray)
		var k=i*2
		c.spin[k]=fmod(c.spin[k]+v*dt/spec[10],TAU)
		c.travel[k]=0.
		if h.is_empty() or h.normal.y<.46:continue
		c.contact+=1
		var depth=.51-(mount.y-h.position.y)
		var rate=(c.linear_velocity+c.angular_velocity.cross(arm)).dot(h.normal)
		var force=clampf(c.mass*4.905+depth*tune[3]-rate*1580.,0,c.mass*22)
		c.travel[k]=clampf(depth,-.09,.12)
		c.hit[k]=h.position
		c.apply_force(h.normal*force,arm)
	if c.contact:
		var drag=clampf(v/dt,-.35,.35)+v*absf(v)*.002
		var brake=clampf(v/dt,-11.,11.)*(1. if c.hand else c.box.brake)
		var thrust=clampf(drive*.0022*tune[2],-5.,8.)
		var lat=clampf(-v*yaw-c.linear_velocity.dot(side)*8.,-10.,10.)
		c.apply_central_force(c.mass*(forward*(thrust-brake-drag)+side*lat))
		c.apply_torque(Vector3.UP*135.*(yaw-c.angular_velocity.y)*11.)
		var target=Vector3.UP*cos(lean)-side*sin(lean)
		c.apply_torque(forward*(c.basis.y.cross(target).dot(forward)*1950.-c.angular_velocity.dot(forward)*390.))
		c.apply_torque(-side*c.angular_velocity.dot(side)*110.)
